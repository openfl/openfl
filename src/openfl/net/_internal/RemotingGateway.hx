package openfl.net._internal;

#if !flash
import haxe.Constraints.Function;
import haxe.Timer;
import openfl.Lib;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.net.NetConnection;
import openfl.net.ObjectEncoding;
import openfl.net.Responder;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.net.URLRequestMethod;
import openfl.utils.ByteArray;

/**
	The server that a NetConnection calls over HTTP. What it does was asked of
	AIR 32.

	A call has no connection of its own, so those that were made before the
	NetConnection was closed are still sent, and answered.
**/
@:access(openfl.display.Stage)
@:access(openfl.events.UncaughtErrorEvents)
@:access(openfl.net.NetConnection)
@:access(openfl.net.Responder)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class RemotingGateway
{
	/**
		How many requests have no answer yet.
	**/
	public var requestCount(default, null):Int = 0;

	public var uri(default, null):String;

	@:noCompletion private var __connection:NetConnection;
	@:noCompletion private var __encoding:ObjectEncoding;
	@:noCompletion private var __headerNames:Array<String> = [];
	@:noCompletion private var __headers:Array<ByteArray> = [];
	@:noCompletion private var __lastID:Int = 0;
	@:noCompletion private var __messages:Array<ByteArray> = [];
	@:noCompletion private var __responders:Map<String, Responder> = new Map();

	public function new(connection:NetConnection, uri:String, encoding:ObjectEncoding)
	{
		__connection = connection;
		this.uri = uri;
		__encoding = encoding;
	}

	public function addHeader(name:String, mustUnderstand:Bool, value:Dynamic):Void
	{
		if (name == null || name == "") return;

		var header = RemotingPacket.encodeHeader(__encoding, name, mustUnderstand, value);
		var key = name.toLowerCase();
		var index = __headerNames.indexOf(key);
		if (index == -1)
		{
			index = __headerNames.length;
			__headerNames.push(key);
		}
		__headers[index] = header;
	}

	public function call(command:String, responder:Responder, args:Array<Dynamic>):Void
	{
		if (command == null) command = "null";
		var id = responder != null ? Std.string(__lastID + 1) : "";
		var message = RemotingPacket.encodeCall(__encoding, command, id, args);

		if (responder != null)
		{
			__lastID++;
			__responders.set(id, responder);
		}
		// all calls of a frame are one request
		if (__messages.push(message) == 1) Timer.delay(__send, 1);
	}

	/**
		The address to send requests to, or null for one that takes none. Lime
		would read a file there, also when the protocol is in capitals.
	**/
	@:noCompletion private static function __getAddress(uri:String):String
	{
		var address = StringTools.ltrim(uri);
		#if (js && html5)
		return address;
		#else
		var index = address.indexOf(":");
		var protocol = address.substring(0, index).toLowerCase();
		return protocol == "http" || protocol == "https" ? protocol + address.substr(index) : null;
		#end
	}

	@:noCompletion private function __send():Void
	{
		var responders = __responders;
		var data = __takeCalls();

		var address = __getAddress(uri);
		if (address == null)
		{
			__receive(0, null, responders);
			return;
		}

		var request = new URLRequest(address);
		request.method = URLRequestMethod.POST;
		request.contentType = "application/x-amf";
		request.data = data;
		var idleTimeout = __connection.__httpIdleTimeout;
		if (idleTimeout > 0) request.idleTimeout = Math.min(idleTimeout, 0x7FFFFFFF);

		var status = 0;
		var loader = new URLLoader();
		loader.dataFormat = URLLoaderDataFormat.BINARY;
		loader.addEventListener(HTTPStatusEvent.HTTP_STATUS, function(event:HTTPStatusEvent) status = event.status);
		loader.addEventListener(Event.COMPLETE, function(_) __receive(status, loader.data, responders));
		loader.addEventListener(IOErrorEvent.IO_ERROR, function(_) __receive(status, null, responders));
		loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(_) __receive(status, null, responders));
		loader.load(request);
	}

	/**
		The packet of all calls that were not sent yet, which is under way from
		here on.
	**/
	@:noCompletion private function __takeCalls():ByteArray
	{
		var data = RemotingPacket.join(__encoding, __headers, __messages);
		__messages = [];
		__responders = new Map();
		requestCount++;
		return data;
	}

	/**
		Takes the answer to a request.

		@param data The bytes of a packet, or null if there are none because of
					an error.
	**/
	@:noCompletion private function __receive(status:Int, data:ByteArray, responders:Map<String, Responder>):Void
	{
		requestCount--;

		if (data == null || status >= 400)
		{
			var uri = __connection.uri;
			__connection.__dispatchCallStatus("NetConnection.Call.Failed", "error", "HTTP: " + (status >= 400 ? "Status " + status : "Failed"),
				uri != null ? uri : "");
			return;
		}
		// AIR says nothing of the other answers without a packet
		if (status < 200 || status > 299) return;

		var reply = RemotingPacket.decode(data, __encoding);
		for (header in reply.headers)
		{
			__connection.__callClient(header.name, header.value, header.mustUnderstand);
		}
		for (message in reply.messages)
		{
			__answer(message.name, message.value, responders);
		}
		if (reply.error != null) __connection.__dispatchCallStatus(reply.error, "error", "", "");
	}

	/**
		Gives a message to what its target names: `/1/onResult` is the first
		call, and a name without a slash is a method of the client.
	**/
	@:noCompletion private function __answer(target:String, value:Dynamic, responders:Map<String, Responder>):Void
	{
		var names = target.split("/");
		var method = names.pop();
		if (names.length == 0)
		{
			__connection.__callClient(method, value, false);
			return;
		}

		var responder = responders.get(names.pop());
		if (responder == null) return;
		if (method == "onResult")
		{
			__respond(responder.__result, value);
		}
		else if (method == "onStatus")
		{
			__respond(responder.__status, value);
		}
	}

	@:noCompletion private static function __respond(method:Function, value:Dynamic):Void
	{
		if (method == null) return;

		if (Lib.current != null && Lib.current.stage != null && Lib.current.stage.__uncaughtErrorEvents.__enabled)
		{
			try
			{
				Reflect.callMethod(null, method, [value]);
			}
			catch (e:Dynamic)
			{
				Lib.current.stage.__handleError(e);
			}
		}
		else
		{
			Reflect.callMethod(null, method, [value]);
		}
	}
}
#end

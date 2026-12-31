package openfl.net;

#if !flash
import haxe.io.Bytes;
import openfl.errors.IOError;
import openfl.errors.SecurityError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.utils.ByteArray;
import openfl.Lib;
#if (js && html5)
import js.Browser;
#end
#if (!openfl_doc_gen && lime >= "8.4.0")
import lime.net.WebSocket as LimeWebSocket;
#end

/**
	The WebSocket class is a Socket that speaks the WebSocket protocol, RFC 6455,
	over its connection. It is not part of the Flash API.

	In browsers, a Socket object connects to WebSocket servers alone, since a
	page has no other sockets; elsewhere it opens a plain TCP connection. A
	WebSocket object connects to a WebSocket server on every target, so that one
	server can serve a program's web and native builds.

	It is used as a Socket object is. What is written is sent by `flush()`, or
	with the next frame, as one binary message. What arrives, text or binary, is
	added to what can be read, and a `socketData` event is dispatched for each
	message: a program that needs to know where a message begins reads it there,
	or sends its length first. A native target takes messages of up to one
	megabyte, and closes the connection for a greater one, so more is sent by
	several calls of `flush()`.

	WebSocket objects need Lime 8.4.0 or later. Without it, `isSupported` is
	`false`, and `connect()` ends with an `ioError` event.

	@event close      Dispatched when the server, or the network, has closed the
					  connection. It is not dispatched for a call of `close()`.
	@event connect    Dispatched when the connection is made, and the server
					  has accepted it.
	@event ioError    Dispatched when the connection cannot be made, or when it
					  is given up because the server no longer answers or no
					  longer takes what is sent. A `close` event follows only
					  if there was a connection.
	@event socketData Dispatched for each message that arrives.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.ServerWebSocket)
class WebSocket extends Socket
{
	/**
		Whether WebSocket objects are supported on the current target.
	**/
	public static var isSupported(get, never):Bool;

	#if (!openfl_doc_gen && lime >= "8.4.0")
	@:noCompletion private var __webSocket:LimeWebSocket;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(WebSocket, "isSupported", {get: function() return WebSocket.get_isSupported()});
	}
	#end

	/**
		Creates a WebSocket object. If a host and a port are given, it connects
		to them.

		@param host The name or the URL of the server, as for `connect()`.
		@param port The port of the server.
	**/
	public function new(host:String = null, port:Int = 0)
	{
		super(host, port);
	}

	/**
		Connects to a server. A `connect` event is dispatched when the server has
		accepted the connection, or an `ioError` event if it does not within
		`timeout` milliseconds. If the object has a connection, it is closed
		first.

		@param host The name or the IP address of the server, or a URL that
					begins with `ws://`, or with `wss://` for an encrypted
					connection, and can have a path: `wss://example.com/chat`.
					Without `wss://`, the `secure` property says whether the
					connection is encrypted.
		@param port The port of the server, from 0 to 65535.
		@throws SecurityError The port is not valid.
	**/
	public override function connect(host:String, port:Int):Void
	{
		if (__socket != null)
		{
			close();
		}

		if (port < 0 || port > 65535)
		{
			throw new SecurityError("Error #2003: Invalid socket port number specified.", 2003);
		}

		#if (!openfl_doc_gen && lime >= "8.4.0")
		var parts = ~/^(?:(wss?):\/\/)?(\[[^\]]+\]|[^\/:]+)(\/.*)?$/i;
		if (host == null || !parts.match(host))
		{
			dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, true, false, "Invalid host"));
			return;
		}
		#if (js && html5)
		// A page that came encrypted may make no other connection
		if (Browser.location.protocol == "https:") secure = true;
		#end
		var scheme = parts.matched(1);
		if (scheme == null) scheme = secure ? "wss" : "ws";
		var path = parts.matched(3);
		if (path == null) path = "/";

		var webSocket = new LimeWebSocket();
		__attach(webSocket);
		webSocket.connect(scheme + "://" + parts.matched(2) + ":" + port + path, null, __timeout);
		#else
		dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, true, false, "WebSockets are not supported on this target"));
		#end
	}

	/**
		Sends what has been written as one binary message. Before the connection
		is made, it waits for that.

		@throws IOError The object has no connection.
	**/
	public override function flush():Void
	{
		if (__socket == null)
		{
			throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
		}

		#if (!openfl_doc_gen && lime >= "8.4.0")
		if (!__connected || __output.length == 0) return;
		var bytes:Bytes = __output;
		var length = __output.length;
		__output = new ByteArray();
		__output.endian = __endian;
		__webSocket.send(bytes, 0, length);
		#end
	}

	/**
		Sends a text message, after what has been written before.

		@param text The text of the message.
		@throws IOError The object has no connection, or it is not made yet.
	**/
	public function sendText(text:String):Void
	{
		if (!__connected)
		{
			throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
		}

		#if (!openfl_doc_gen && lime >= "8.4.0")
		flush();
		// The connection is closed if too much waits that the server does not take
		if (__connected) __webSocket.sendText(text);
		#end
	}

	#if (!openfl_doc_gen && lime >= "8.4.0")
	/**
		Uses a connection of Lime's, which is made already or about to be.
	**/
	@:noCompletion private function __attach(webSocket:LimeWebSocket):Void
	{
		__webSocket = webSocket;
		#if !macro // whose sys.net.Socket is another
		__socket = #if sys new WebSocketHandle(webSocket) #else webSocket #end;
		#end
		__connected = webSocket.connected;
		__output = new ByteArray();
		__output.endian = __endian;
		__input = new ByteArray();
		__input.endian = __endian;

		webSocket.onClose.add(webSocket_onClose);
		webSocket.onConnect.add(webSocket_onConnect);
		webSocket.onData.add(webSocket_onData);
		webSocket.onError.add(webSocket_onError);
		webSocket.onText.add(webSocket_onText);
		Lib.current.addEventListener(Event.ENTER_FRAME, this_onEnterFrame);
	}

	@:noCompletion private override function __cleanSocket():Void
	{
		// Nothing more is heard of it, as of a Socket object that is closed
		__webSocket.onClose.remove(webSocket_onClose);
		__webSocket.onConnect.remove(webSocket_onConnect);
		__webSocket.onData.remove(webSocket_onData);
		__webSocket.onError.remove(webSocket_onError);
		__webSocket.onText.remove(webSocket_onText);
		__webSocket = null;
		super.__cleanSocket();
	}

	@:noCompletion private function __receive(data:Bytes):Void
	{
		// What has not been read yet stays before it
		if (__input.bytesAvailable == 0) __input.clear();
		var position = __input.position;
		__input.position = __input.length;
		__input.writeBytes(data, 0, data.length);
		__input.position = position;
		dispatchEvent(new ProgressEvent(ProgressEvent.SOCKET_DATA, false, false, data.length, 0));
	}

	// Event Handlers
	@:noCompletion private override function this_onEnterFrame(event:Event):Void
	{
		flush();
	}

	@:noCompletion private function webSocket_onClose(code:Int, reason:String):Void
	{
		__cleanSocket();
		socket_onClose(null);
	}

	@:noCompletion private function webSocket_onConnect():Void
	{
		socket_onOpen(null);
	}

	@:noCompletion private function webSocket_onData(data:Bytes):Void
	{
		__receive(data);
	}

	@:noCompletion private function webSocket_onError(error:Int, message:String):Void
	{
		// If there was a connection, its end follows
		if (!__connected) __cleanSocket();
		dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, true, false, message));
	}

	@:noCompletion private function webSocket_onText(text:String):Void
	{
		__receive(Bytes.ofString(text));
	}

	// Get & Set Methods
	#if sys
	@:noCompletion private override function get_localAddress():String
	{
		// Lime does not tell
		return null;
	}

	@:noCompletion private override function get_localPort():Int
	{
		return 0;
	}

	@:noCompletion private override function get_remoteAddress():String
	{
		return __connected ? __webSocket.remoteAddress : null;
	}

	@:noCompletion private override function get_remotePort():Int
	{
		return __connected ? __webSocket.remotePort : 0;
	}
	#end
	#end

	@:noCompletion private static function get_isSupported():Bool
	{
		return #if (!openfl_doc_gen && lime >= "8.4.0") LimeWebSocket.isSupported #else false #end;
	}
}

#if (sys && !macro && !openfl_doc_gen && lime >= "8.4.0")
/**
	What a WebSocket object has where a Socket object has a socket of Haxe's: it
	opens none of its own.
**/
@:noCompletion private class WebSocketHandle extends sys.net.Socket
{
	private var __webSocket:LimeWebSocket;

	public function new(webSocket:LimeWebSocket)
	{
		super();
		__webSocket = webSocket;
	}

	private override function init():Void {}

	public override function close():Void
	{
		__webSocket.close();
	}
}
#end
#end

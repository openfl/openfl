package;

#if !js
import openfl.events.Event;
import openfl.events.ProgressEvent;
import openfl.events.ServerSocketConnectEvent;
import openfl.net.ServerSocket;
import openfl.net.Socket;
import openfl.utils.ByteArray;
#end

/**
	A server for the requests of a test. A browser cannot open one, so its request
	object is replaced there.
**/
#if js
class LocalServer
{
	public var body:String;
	public var headers:Map<String, String> = new Map();
	public var requests:Array<String> = [];
	public var url:String;

	private static var original:Dynamic;
	private static var count:Int = 0;
	private static var servers:Array<LocalServer> = [];

	private var challenge:String;
	private var login:String;
	private var status:Int;
	private var text:String;

	public function new()
	{
		url = "http://127.0.0.1:" + (++count) + "/upload";
		servers.push(this);
		if (servers.length > 1) return;
		original = js.Syntax.code("window.XMLHttpRequest");
		js.Syntax.code("window.XMLHttpRequest = function() { return {0}(); }", createRequest);
	}

	public function answer(status:String, text:String):Void
	{
		this.status = Std.parseInt(status);
		this.text = text;
	}

	/**
		Answers with status 401 and this challenge if a request comes without the login.
	**/
	public function protect(challenge:String, login:String):Void
	{
		this.challenge = challenge;
		this.login = login;
	}

	private function isRefused():Bool
	{
		return login != null && headers.get("authorization") != login;
	}

	public function close():Void
	{
		servers.remove(this);
		if (servers.length == 0) js.Syntax.code("window.XMLHttpRequest = {0}", original);
	}

	private static function createRequest():Dynamic
	{
		var request:Dynamic = {readyState: 0, status: 0, response: null, responseText: "", responseType: ""};
		var line = "";
		var aborted = false;
		var server:LocalServer = null;
		var sent = new Map<String, String>();
		request.open = function(method:String, url:String)
		{
			line = method + " /" + url.split("/").pop();
			for (other in servers)
			{
				if (url.split("?")[0] == other.url) server = other;
			}
		};
		request.setRequestHeader = function(name:String, value:String) sent.set(name.toLowerCase(), value);
		request.getAllResponseHeaders = function() return "";
		request.getResponseHeader = function(name:String) return null;
		request.addEventListener = function() {};
		request.abort = function() aborted = true;
		request.send = function(data:Dynamic)
		{
			haxe.Timer.delay(function()
			{
				if (aborted) return;
				request.readyState = 4;
				if (server != null)
				{
					server.requests.push(line);
					server.headers = sent;
					server.body = js.Syntax.code("typeof {0} == 'string' ? {0} : new TextDecoder().decode({0} || new Uint8Array(0))", data);
					var text = server.text;
					request.status = server.isRefused() ? 401 : server.status;
					request.response = request.responseType == "arraybuffer" ? js.Syntax.code("new TextEncoder().encode({0}).buffer", text) : text;
					if (request.responseType != "arraybuffer") request.responseText = text;
				}
				// Others may be left from another test. They end as if there was no server, as Lime has a limited number at a time
				if (request.onreadystatechange != null) request.onreadystatechange(null);
			}, 10);
		};
		return request;
	}
}
#else
class LocalServer
{
	public var body:String;
	public var headers:Map<String, String> = new Map();
	public var requests:Array<String> = [];
	public var url:String;

	private var server:ServerSocket;
	private var sockets:Array<Socket> = [];
	private var challenge:String;
	private var login:String;
	private var status:String;
	private var text:String;
	private var bytes:ByteArray;
	private var sized:Bool = true;

	public function new()
	{
		server = new ServerSocket();
		server.bind(0, "127.0.0.1");
		server.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent) accept(event.socket));
		server.listen();
		url = "http://127.0.0.1:" + server.localPort + "/upload";
	}

	public function answer(status:String, text:String):Void
	{
		this.status = status;
		this.text = text;
	}

	/**
		Answers with these bytes. The length that an answer has is not told if `sized` is `false`.
	**/
	public function answerBytes(bytes:ByteArray, sized:Bool = true):Void
	{
		answer("200 OK", "");
		this.bytes = bytes;
		this.sized = sized;
	}

	/**
		Answers with status 401 and this challenge if a request comes without the login.
	**/
	public function protect(challenge:String, login:String):Void
	{
		this.challenge = challenge;
		this.login = login;
	}

	private function isRefused():Bool
	{
		return login != null && headers.get("authorization") != login;
	}

	public function close():Void
	{
		server.close();
	}

	private function accept(socket:Socket):Void
	{
		// AIR frees a socket that nothing holds
		sockets.push(socket);
		var input = "";
		socket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:Event)
		{
			while ((socket.bytesAvailable : Int) > 0)
			{
				input += String.fromCharCode(socket.readUnsignedByte());
			}
			var end = input.indexOf("\r\n\r\n");
			if (end == -1) return;
			var lines = input.substr(0, end).split("\r\n");
			var received = new Map<String, String>();
			for (line in lines.slice(1))
			{
				var colon = line.indexOf(":");
				received.set(line.substr(0, colon).toLowerCase(), StringTools.trim(line.substr(colon + 1)));
			}
			var length = received.exists("content-length") ? Std.parseInt(received.get("content-length")) : 0;
			if (input.length < end + 4 + length) return;

			body = input.substr(end + 4);
			headers = received;
			requests.push(lines[0].split(" ").slice(0, 2).join(" "));
			var size = sized ? "\r\nContent-Length: " + (bytes == null ? text.length : (bytes.length : Int)) : "";
			socket.writeUTFBytes("HTTP/1.1 " + (isRefused() ? "401 Unauthorized\r\nWWW-Authenticate: " + challenge : status) + size + "\r\nConnection: close\r\n\r\n" + text);
			if (bytes != null) socket.writeBytes(bytes);
			socket.flush();
			socket.close();
		});
	}
}
#end

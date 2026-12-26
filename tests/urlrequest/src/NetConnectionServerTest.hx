package;

#if !js
import openfl.errors.Error;
import openfl.events.AsyncErrorEvent;
import openfl.events.Event;
import openfl.events.NetStatusEvent;
import openfl.events.ProgressEvent;
import openfl.events.ServerSocketConnectEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.net.NetConnection;
import openfl.net.ObjectEncoding;
import openfl.net.Responder;
import openfl.net.ServerSocket;
import openfl.net.Socket;
import openfl.net.URLRequestDefaults;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Calls a Flash Remoting gateway over HTTP, which is a server socket of the
	test, so that a browser cannot run this. Nothing is loaded without an
	application, so the tests pass there without a check.

	Expected values are what Adobe AIR 32 gives.
**/
class NetConnectionServerTest extends Test
{
	private var connection:NetConnection;
	private var gateway:Gateway;
	private var log:Array<String>;

	public function setup():Void
	{
		log = [];
		connection = new NetConnection();
		connection.objectEncoding = ObjectEncoding.AMF0;
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			log.push(event.info.code + " " + event.info.level + " " + event.info.description);
		});
	}

	public function teardown():Void
	{
		if (gateway != null) gateway.close();
		gateway = null;
	}

	private function start(async:Async):Bool
	{
		#if !flash
		if (openfl.Lib.application == null)
		{
			async.done();
			Assert.pass();
			return false;
		}
		#end
		gateway = new Gateway();
		return true;
	}

	private function respond(name:String, async:Async = null, check:Void->Void = null):Responder
	{
		return new Responder(function(value:Dynamic)
		{
			log.push(name + " " + Std.string(value));
			if (check != null) finish(async, check);
		});
	}

	// after what else the answer brings
	private function finish(async:Async, check:Void->Void):Void
	{
		openfl.Lib.setTimeout(function()
		{
			check();
			async.done();
		}, 100);
	}

	@:timeout(60000)
	public function test_call(async:Async)
	{
		if (!start(async)) return;
		connection.connect(gateway.uri);
		connection.addHeader("h", true, "v");
		connection.call("svc.m", respond("A"), 1, "x");
		connection.call("svc.m2", respond("B", async, function()
		{
			Assert.equals("A one,B two", log.join(","));
			Assert.equals(1, gateway.requests.length);
			Assert.equals("POST /gateway HTTP/1.1", gateway.requests[0]);
			Assert.equals("application/x-amf", gateway.contentType);
			Assert.equals("0000" + "0001" + "0001680100000004" + "02000176" + "0002" + "00057376632e6d00022f31000000120a00000002" + "003ff0000000000000"
				+ "02000178" + "00067376632e6d3200022f32000000050a00000000", gateway.body);
		}));
		gateway.answer("200 OK", "0000" + "0000" + "0002" + "000b2f312f6f6e526573756c7400046e756c6c00000006" + "0200036f6e65" + "000b2f322f6f6e526573756c7400046e756c6c00000006"
			+ "02000374776f");
	}

	@:timeout(60000)
	public function test_call_from_result(async:Async)
	{
		if (!start(async)) return;
		connection.objectEncoding = ObjectEncoding.AMF3;
		connection.connect(gateway.uri);
		gateway.answer("200 OK", "0003" + "0000" + "0001" + "000b2f312f6f6e526573756c7400046e756c6cffffffff" + "110405");
		connection.call("a", new Responder(function(value:Dynamic)
		{
			log.push("A " + value);
			gateway.answer("200 OK", "0000" + "0000" + "0001" + "000b2f322f6f6e526573756c7400046e756c6cffffffff" + "110406");
			connection.call("b", respond("B", async, function()
			{
				Assert.equals("A 5,B 6", log.join(","));
				Assert.equals(2, gateway.requests.length);
				Assert.equals("00030000000100016200022f32000000050a00000000", gateway.body);
			}));
		}));
	}

	@:timeout(60000)
	public function test_address_in_capitals(async:Async)
	{
		if (!start(async)) return;
		var uri = StringTools.replace(gateway.uri, "http:", " HTTP:");
		connection.connect(uri);
		Assert.equals(uri, connection.uri);
		gateway.answer("200 OK", "0000" + "0000" + "0001" + "000b2f312f6f6e526573756c7400046e756c6c00000001" + "05");
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(_) finish(async, function() Assert.fail(log.join(","))));
		connection.call("a", respond("A", async, function()
		{
			Assert.equals("A null", log.join(","));
			Assert.equals("POST /gateway HTTP/1.1", gateway.requests[0]);
		}));
	}

	@:timeout(60000)
	public function test_result_error(async:Async)
	{
		if (!start(async)) return;
		var error = new Error("mine");
		var events = openfl.Lib.current.loaderInfo.uncaughtErrorEvents;
		var listener = function(event:UncaughtErrorEvent)
		{
			log.push("uncaught " + (event.error == error));
			event.preventDefault();
		};
		events.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, listener);
		gateway.answer("200 OK", "0000" + "0000" + "0002" + "000b2f312f6f6e526573756c7400046e756c6c00000001" + "05" + "000b2f322f6f6e526573756c7400046e756c6c00000001" + "05");
		connection.connect(gateway.uri);
		connection.call("a", new Responder(function(value:Dynamic) throw error));
		connection.call("b", respond("B", async, function()
		{
			Assert.equals("uncaught true,B null", log.join(","));
			events.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, listener);
		}));
	}

	/** The headers a, which must be understood, b, and c, which must be and is missing. **/
	private static inline var HEADERS:String = "0003" + "0001610100000001" + "05" + "0001620000000001" + "05" + "0001630100000001" + "05";

	private function checkClient(async:Async, client:Dynamic, expected:String):Void
	{
		connection.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event:AsyncErrorEvent)
		{
			var error:Error = event.error;
			log.push(event.text + " " + error.errorID);
		});
		connection.client = client;
		connection.connect(gateway.uri);
		gateway.answer("200 OK", "0000" + HEADERS + "0002" + "00016200046e756c6c00000001" + "05" + "000b2f312f6f6e526573756c7400046e756c6c00000001" + "05");
		connection.call("m", respond("result", async, function() Assert.equals(expected, log.join(","))));
	}

	@:timeout(60000)
	public function test_client(async:Async)
	{
		if (!start(async)) return;
		checkClient(async, {a: function(value:Dynamic) log.push("a"), b: function(value:Dynamic) log.push("b")}, "a,b,b,result null");
	}

	@:timeout(60000)
	public function test_client_of_a_class(async:Async)
	{
		if (!start(async)) return;
		checkClient(async, new ServerTestClient(log), "a,Error #2095: flash.net.NetConnection was unable to invoke callback c. 1069,result null");
	}

	private function checkEvent(async:Async, expected:String):Void
	{
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			finish(async, function() Assert.equals(expected, log.join(",")));
		});
		connection.connect(gateway.uri);
		connection.call("a", respond("A"));
	}

	@:timeout(60000)
	public function test_not_found(async:Async)
	{
		if (!start(async)) return;
		gateway.answer("404 Not Found", "3c68746d6c3e");
		checkEvent(async, "NetConnection.Call.Failed error HTTP: Status 404");
	}

	@:timeout(60000)
	public function test_forbidden(async:Async)
	{
		if (!start(async)) return;
		gateway.answer("403 Forbidden", "3c68746d6c3e");
		checkEvent(async, "NetConnection.Call.Failed error HTTP: Status 403");
	}

	@:timeout(60000)
	public function test_not_amf(async:Async)
	{
		if (!start(async)) return;
		gateway.answer("200 OK", "3c68746d6c3e68693c2f68746d6c3e");
		checkEvent(async, "NetConnection.Call.BadVersion error ");
	}

	@:timeout(60000)
	public function test_cut(async:Async)
	{
		if (!start(async)) return;
		gateway.answer("200 OK", "0000" + "0000" + "0001" + "000b2f312f6f6e526573756c7400046e756c6c00000006" + "0200036f6e");
		checkEvent(async, "Client.Data.UnderFlow error ");
	}

	#if (flash || lime >= "8.4.0")
	// Lime before 8.4 measures the time for the connection only
	@:timeout(60000)
	public function test_httpIdleTimeout(async:Async)
	{
		if (!start(async)) return;
		connection.connect(gateway.uri);
		connection.httpIdleTimeout = 500;
		gateway.isSilent = true;
		var time = haxe.Timer.stamp();
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(_)
		{
			time = haxe.Timer.stamp() - time;
			finish(async, function()
			{
				Assert.equals(1, log.length);
				Assert.isTrue(StringTools.startsWith(log[0], "NetConnection.Call.Failed error HTTP: "), log[0]);
				Assert.equals(1, gateway.requests.length);
				// The default is much longer
				Assert.isTrue(time > 0.3 && time < 5, Std.string(time));
			});
		});
		connection.call("a", respond("A"));
	}
	#end

	#if (!flash && lime >= "8.4.0")
	// AIR waits longer, and Lime before 8.4 measures the time for the connection only
	@:timeout(60000)
	public function test_httpIdleTimeout_notSet(async:Async)
	{
		if (!start(async)) return;
		var idleTimeout = URLRequestDefaults.idleTimeout;
		URLRequestDefaults.idleTimeout = 500;
		gateway.isSilent = true;
		connection.connect(gateway.uri);
		var time = haxe.Timer.stamp();
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(_)
		{
			time = haxe.Timer.stamp() - time;
			finish(async, function()
			{
				URLRequestDefaults.idleTimeout = idleTimeout;
				Assert.isTrue(StringTools.startsWith(log.join(","), "NetConnection.Call.Failed error HTTP: "), log.join(","));
				Assert.isTrue(time > 0.3 && time < 5, Std.string(time));
			});
		});
		connection.call("a", respond("A"));
	}
	#end

	@:timeout(15000)
	public function test_no_server(async:Async)
	{
		if (!start(async)) return;
		gateway.close();
		checkEvent(async, "NetConnection.Call.Failed error HTTP: Failed");
	}

	@:timeout(60000)
	public function test_no_http(async:Async)
	{
		if (!start(async)) return;
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			finish(async, function()
			{
				Assert.equals("NetConnection.Call.Failed error HTTP: Failed", log.join(","));
				Assert.equals("ftp://127.0.0.1/x", event.info.details);
			});
		});
		connection.connect("ftp://127.0.0.1/x");
		connection.call("a", respond("A"));
	}

	@:timeout(15000)
	public function test_rtmp(async:Async)
	{
		if (!start(async)) return;
		// no server is there
		var uri = StringTools.replace(gateway.uri, "http:", "rtmp:");
		gateway.close();
		connection.addEventListener(NetStatusEvent.NET_STATUS, function(event:NetStatusEvent)
		{
			Assert.equals("NetConnection.Connect.Failed", event.info.code);
			Assert.equals("error", event.info.level);
			Assert.isFalse(connection.connected);
			Assert.equals(uri, connection.uri);
			finish(async, function()
			{
				Assert.equals(1, log.length);
				// there is nothing to close
				connection.close();
				Assert.equals(1, log.length);
			});
		});
		connection.connect(uri);
		Assert.equals(uri, connection.uri);
		connection.call("a", respond("A"));
		Assert.equals(0, log.length);
	}
}

@:keep
class ServerTestClient
{
	private var log:Array<String>;

	public function new(log:Array<String>)
	{
		this.log = log;
	}

	public function a(value:Dynamic):Void
	{
		log.push("a");
	}

	public function b(value:Dynamic):Void
	{
		log.push("b");
	}
}

/** Takes one request on each connection, and gives the bytes that it was told to. **/
private class Gateway
{
	public var body:String;
	public var contentType:String;
	public var isSilent:Bool = false;
	public var requests:Array<String> = [];
	public var uri:String;

	private var hex:String;
	private var server:ServerSocket;
	private var sockets:Array<Socket> = [];
	private var status:String;

	public function new()
	{
		server = new ServerSocket();
		server.bind(0, "127.0.0.1");
		server.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent) accept(event.socket));
		server.listen();
		uri = "http://127.0.0.1:" + server.localPort + "/gateway";
	}

	public function answer(status:String, hex:String):Void
	{
		this.status = status;
		this.hex = hex;
	}

	public function close():Void
	{
		if (server != null) server.close();
		server = null;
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
			var length = 0;
			for (line in lines)
			{
				var value = StringTools.trim(line.substr(line.indexOf(":") + 1));
				if (StringTools.startsWith(line.toLowerCase(), "content-length:")) length = Std.parseInt(value);
				if (StringTools.startsWith(line.toLowerCase(), "content-type:")) contentType = value;
			}
			if (input.length < end + 4 + length) return;

			var text = new StringBuf();
			for (i in end + 4...input.length)
			{
				text.add(StringTools.hex(input.charCodeAt(i), 2).toLowerCase());
			}
			body = text.toString();
			requests.push(lines[0]);
			if (isSilent) return;
			socket.writeUTFBytes("HTTP/1.1 " + status + "\r\nContent-Type: application/x-amf\r\nContent-Length: " + (hex.length >> 1)
				+ "\r\nConnection: close\r\n\r\n");
			for (i in 0...hex.length >> 1)
			{
				socket.writeByte(Std.parseInt("0x" + hex.substr(i * 2, 2)));
			}
			socket.flush();
		});
	}
}
#end

package;

#if !flash
import openfl.errors.IOError;
import openfl.errors.RangeError;
import openfl.errors.SecurityError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.ServerSocketConnectEvent;
import openfl.net.ServerWebSocket;
#if !html5
import openfl.net.ServerSocket;
#end
import openfl.net.Socket;
import openfl.net.WebSocket;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	These classes are not part of the Flash API: what is expected is what their
	documentation says, and what Socket and ServerSocket do.
**/
class WebSocketTest extends Test
{
	private var client:WebSocket;
	private var log:Array<String>;
	private var server:ServerWebSocket;

	public function setup():Void
	{
		client = new WebSocket();
		log = [];
		server = new ServerWebSocket();
	}

	public function teardown():Void
	{
		if (client.connected) client.close();
		server.close();
	}

	public function test_new():Void
	{
		Assert.isTrue((client is Socket));
		Assert.isFalse(client.connected);
		Assert.isFalse(server.bound);
		Assert.isFalse(server.listening);
		Assert.isNull(server.localAddress);
		Assert.equals(0, server.localPort);
	}

	public function test_isSupported():Void
	{
		#if ((cpp || neko || hl) && lime >= "8.4.0")
		Assert.isTrue(WebSocket.isSupported);
		Assert.isTrue(ServerWebSocket.isSupported);
		#elseif (lime >= "8.4.0")
		Assert.isTrue(WebSocket.isSupported);
		Assert.isFalse(ServerWebSocket.isSupported);
		#else
		Assert.isFalse(WebSocket.isSupported);
		Assert.isFalse(ServerWebSocket.isSupported);
		#end
	}

	public function test_without_connection():Void
	{
		Assert.raises(function() client.flush(), IOError);
		Assert.raises(function() client.sendText("a"), IOError);
		Assert.raises(function() client.writeByte(1), IOError);
		Assert.raises(function() client.readByte(), IOError);
		Assert.raises(function() client.close(), IOError);
	}

	public function test_connect_port():Void
	{
		Assert.raises(function() client.connect("127.0.0.1", -1), SecurityError);
		Assert.raises(function() client.connect("127.0.0.1", 65536), SecurityError);
		Assert.raises(function() client.flush(), IOError);
		// the first and the last port there are
		client.connect("127.0.0.1", 0);
		client.connect("127.0.0.1", 65535);
		client.connect(null, 80);
		Assert.raises(function() client.flush(), IOError);
	}

	public function test_connect_host():Void
	{
		client.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			log.push(event.type);
			Assert.isTrue(event.bubbles);
			Assert.isFalse(event.cancelable);
		});
		client.connect(null, 80);
		client.connect("", 80);
		client.connect("ws://", 80);
		// the port is the other argument
		client.connect("ws://127.0.0.1:81/", 80);
		client.connect("http://127.0.0.1", 80);
		Assert.equals("ioError,ioError,ioError,ioError,ioError", log.join(","));
		Assert.isFalse(client.connected);
		Assert.raises(function() client.flush(), IOError);
	}

	@:timeout(20000)
	public function test_connect_to_nobody(async:Async):Void
	{
		client.addEventListener(Event.CONNECT, __log);
		client.addEventListener(Event.CLOSE, __log);
		client.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			Assert.isFalse(client.connected);
			Assert.notEquals("", event.text);
			Assert.isTrue(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.raises(function() client.flush(), IOError);
			// a close event would come now
			haxe.Timer.delay(function()
			{
				Assert.equals("", log.join(","));
				async.done();
			}, 100);
		});
		// nothing on this machine listens on port 1
		client.connect("127.0.0.1", 1);
		Assert.isFalse(client.connected);
	}

	public function test_server_errors():Void
	{
		Assert.raises(function() server.listen(), IOError);
		Assert.raises(function() server.bind(-1, "127.0.0.1"), RangeError);
		Assert.raises(function() server.bind(65536, "127.0.0.1"), RangeError);
		Assert.isFalse(server.bound);
		// the last port there is: only another program can have it
		var other = new ServerWebSocket();
		try
		{
			other.bind(65535, "127.0.0.1");
		}
		catch (e:RangeError)
		{
			Assert.fail(e.message);
		}
		catch (e:IOError) {}
		other.close();
		// an address for documentation, which no device has
		Assert.raises(function() server.bind(0, "203.0.113.1"), IOError);
		Assert.isFalse(server.bound);
		Assert.isNull(server.localAddress);
		server.close();
		Assert.raises(function() server.bind(0, "127.0.0.1"), IOError);
		Assert.raises(function() server.listen(), IOError);
	}

	#if ((cpp || neko || hl) && lime >= "8.4.0")
	public function test_server_state():Void
	{
		server.bind(0, "127.0.0.1");
		Assert.isTrue(server.bound);
		Assert.isFalse(server.listening);
		Assert.equals("127.0.0.1", server.localAddress);
		Assert.isTrue(server.localPort > 0);
		Assert.raises(function() server.bind(0, "127.0.0.1"), IOError);
		var other = new ServerWebSocket();
		Assert.raises(function() other.bind(server.localPort, "127.0.0.1"), IOError);
		server.listen();
		Assert.isTrue(server.listening);
		server.close();
		Assert.isFalse(server.bound);
		Assert.isFalse(server.listening);
		server.close();

		// the port is free again
		other.bind(server.localPort, "127.0.0.1");
		Assert.equals(server.localPort, other.localPort);
		other.close();
	}

	@:timeout(20000)
	public function test_messages(async:Async):Void
	{
		__connect(function(peer)
		{
			Assert.isTrue(peer.connected);
			Assert.equals("127.0.0.1", client.remoteAddress);
			Assert.equals(server.localPort, client.remotePort);
			Assert.equals("127.0.0.1", peer.remoteAddress);
			Assert.isTrue(peer.remotePort > 0);
			Assert.isNull(client.localAddress);
			Assert.equals(0, client.localPort);

			var sizes = [];
			peer.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent)
			{
				Assert.isFalse(event.bubbles);
				Assert.isFalse(event.cancelable);
				sizes.push(Std.int(event.bytesLoaded));
				switch (sizes.length)
				{
					case 1:
						Assert.equals(4, peer.bytesAvailable);
						Assert.equals(0x0102, peer.readUnsignedShort());
					case 2:
						// what was left of the first message is before it
						Assert.equals(5, peer.bytesAvailable);
						Assert.equals(0x0304, peer.readUnsignedShort());
						Assert.equals("h\u00e9", peer.readUTFBytes(3));
						Assert.equals(0, peer.bytesAvailable);
					case 3:
						Assert.equals(200000, peer.bytesAvailable);
						// what has been read is not kept
						Assert.equals(200000, @:privateAccess peer.__input.length);
						var bytes = new ByteArray();
						peer.readBytes(bytes);
						Assert.equals(200000, bytes.length);
						Assert.equals(7, bytes[0]);
						Assert.equals(9, bytes[199999]);
						peer.endian = Endian.LITTLE_ENDIAN;
						peer.writeInt(0x01020304);
						Assert.equals(4, peer.bytesPending);
						// sent with the next frame
				}
			});
			client.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent)
			{
				Assert.equals(4, event.bytesLoaded);
				Assert.equals(0, peer.bytesPending);
				Assert.equals(0x04030201, client.readInt());
				Assert.equals("4,3,200000", sizes.join(","));
				async.done();
			});

			client.writeInt(0x01020304);
			client.flush();
			Assert.equals(0, client.bytesPending);
			// nothing to send
			client.flush();
			client.sendText("h\u00e9");
			var bytes = new ByteArray();
			bytes.length = 200000;
			bytes[0] = 7;
			bytes[199999] = 9;
			client.writeBytes(bytes);
			client.flush();
		});
	}

	@:timeout(20000)
	public function test_sendText_after_what_was_written(async:Async):Void
	{
		__connect(function(peer)
		{
			client.writeUTFBytes("a");
			client.sendText("b");
			client.writeUTFBytes("c");
			client.sendText("");
			client.sendText("d");
			peer.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent)
			{
				log.push(Std.string(event.bytesLoaded));
				if (log.length < 5) return;
				Assert.equals("1,1,1,0,1", log.join(","));
				Assert.equals("abcd", peer.readUTFBytes(peer.bytesAvailable));
				async.done();
			});
		});
	}

	@:timeout(20000)
	public function test_write_before_connect_event(async:Async):Void
	{
		__listen(function(peer)
		{
			peer.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent)
			{
				Assert.equals("early", peer.readUTFBytes(5));
				async.done();
			});
		});
		client.connect("127.0.0.1", server.localPort);
		client.writeUTFBytes("early");
		client.flush();
		Assert.equals(5, client.bytesPending);
		Assert.raises(function() client.sendText("a"), IOError);
	}

	@:timeout(20000)
	public function test_close_by_client(async:Async):Void
	{
		__connect(function(peer)
		{
			client.addEventListener(Event.CLOSE, __log);
			client.addEventListener(ProgressEvent.SOCKET_DATA, __log);
			peer.addEventListener(Event.CLOSE, function(_)
			{
				Assert.isFalse(peer.connected);
				Assert.isNull(peer.remoteAddress);
				Assert.equals(0, peer.remotePort);
				Assert.raises(function() peer.writeByte(1), IOError);
				haxe.Timer.delay(function()
				{
					Assert.equals("", log.join(","));
					async.done();
				}, 100);
			});
			peer.sendText("on its way");
			client.close();
			Assert.isFalse(client.connected);
			Assert.raises(function() client.writeByte(1), IOError);
			Assert.raises(function() client.close(), IOError);
		});
	}

	@:timeout(20000)
	public function test_close_by_server(async:Async):Void
	{
		__connect(function(peer)
		{
			client.addEventListener(IOErrorEvent.IO_ERROR, __log);
			client.addEventListener(Event.CLOSE, function(_)
			{
				Assert.isFalse(client.connected);
				Assert.raises(function() client.readByte(), IOError);
				Assert.equals("", log.join(","));
				async.done();
			});
			// the connection does not end with the server
			server.close();
			Assert.isTrue(peer.connected);
			peer.close();
		});
	}

	/**
		More was written than may wait for a server that does not take it: the
		connection is closed, and the text after it goes nowhere.
	**/
	@:timeout(20000)
	public function test_sendText_when_flush_closes(async:Async):Void
	{
		__connect(function(peer)
		{
			client.addEventListener(IOErrorEvent.IO_ERROR, __log);
			client.addEventListener(Event.CLOSE, __log);
			@:privateAccess client.__webSocket.maxQueuedBytes = 1000;
			var bytes = new ByteArray();
			bytes.length = 1000000;
			client.writeBytes(bytes);
			client.sendText("a");
			Assert.equals("ioError,close", log.join(","));
			Assert.isFalse(client.connected);
			async.done();
		});
	}

	/**
		A server that accepts the connection, and then breaks the protocol.
	**/
	@:timeout(20000)
	public function test_broken_protocol(async:Async):Void
	{
		var plain = new ServerSocket();
		plain.bind(0, "127.0.0.1");
		var sockets = [];
		plain.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent)
		{
			var socket = event.socket;
			sockets.push(socket);
			var request = "";
			var key = ~/Sec-WebSocket-Key: *([^\r\n]+)\r\n/i;
			socket.addEventListener(ProgressEvent.SOCKET_DATA, function(_)
			{
				if (log.length > 0) return;
				request += socket.readUTFBytes(socket.bytesAvailable);
				if (request.indexOf("\r\n\r\n") == -1 || !key.match(request)) return;
				var hash = haxe.crypto.Sha1.make(haxe.io.Bytes.ofString(key.matched(1) + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"));
				socket.writeUTFBytes("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: "
					+ haxe.crypto.Base64.encode(hash) + "\r\n\r\n");
				socket.flush();
			});
			client.addEventListener(Event.CONNECT, function(_)
			{
				log.push("connect");
				// a frame of a kind that there is not
				socket.writeByte(0x83);
				socket.writeByte(0);
				socket.flush();
			});
		});
		plain.listen();
		client.addEventListener(IOErrorEvent.IO_ERROR, __log);
		client.addEventListener(Event.CLOSE, function(_)
		{
			Assert.equals("connect", log.join(","));
			Assert.isFalse(client.connected);
			plain.close();
			async.done();
		});
		client.connect("127.0.0.1", plain.localPort);
	}

	@:timeout(20000)
	public function test_connect_again(async:Async):Void
	{
		var peers = [];
		__listen(function(peer)
		{
			peers.push(peer);
			if (peers.length > 1) return;
			peer.addEventListener(Event.CLOSE, function(_)
			{
				Assert.isTrue(client == null || !peer.connected);
				__waitFor(function() return client.connected && peers.length == 2, function()
				{
					Assert.isTrue(peers[1].connected);
					async.done();
				});
			});
			__waitFor(function() return client.connected, function() client.connect("127.0.0.1", server.localPort));
		});
		client.connect("127.0.0.1", server.localPort);
	}

	@:timeout(20000)
	public function test_client_before_listen(async:Async):Void
	{
		server.bind(0, "127.0.0.1");
		server.addEventListener(ServerSocketConnectEvent.CONNECT, __log);
		client.addEventListener(Event.CLOSE, function(_)
		{
			Assert.equals("", log.join(","));
			async.done();
		});
		client.connect("127.0.0.1", server.localPort);
	}

	@:timeout(20000)
	public function test_constructor_connects(async:Async):Void
	{
		__listen(function(peer)
		{
			Assert.isTrue(peer.connected);
			async.done();
		});
		client = new WebSocket("127.0.0.1", server.localPort);
	}

	/**
		A server that is no WebSocket server sees the URL, and does not accept.
	**/
	@:timeout(20000)
	public function test_url_and_refusal(async:Async):Void
	{
		var hosts = ["127.0.0.1", "ws://127.0.0.1", "WS://127.0.0.1/", "ws://127.0.0.1/chat/a?b=c", "127.0.0.1/d"];
		var plain = new ServerSocket();
		plain.bind(0, "127.0.0.1");
		var sockets = [];
		plain.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent)
		{
			var socket = event.socket;
			sockets.push(socket);
			socket.addEventListener(ProgressEvent.SOCKET_DATA, function(_)
			{
				log.push(socket.readUTFBytes(socket.bytesAvailable).split("\r\n")[0]);
				socket.writeUTFBytes("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n");
				socket.flush();
			});
		});
		plain.listen();
		client.addEventListener(Event.CONNECT, __log);
		client.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			log.push("ioError");
			hosts.shift();
			if (hosts.length > 0)
			{
				client.connect(hosts[0], plain.localPort);
				return;
			}
			var ends = ["/", "/", "/", "/chat/a?b=c", "/d"];
			Assert.equals([for (path in ends) "GET " + path + " HTTP/1.1,ioError"].join(","), log.join(","));
			plain.close();
			async.done();
		});
		client.connect(hosts[0], plain.localPort);
	}

	@:timeout(20000)
	public function test_secure(async:Async):Void
	{
		// the first byte of an encrypted connection's greeting
		var plain = new ServerSocket();
		plain.bind(0, "127.0.0.1");
		var sockets = [];
		plain.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent)
		{
			var socket = event.socket;
			sockets.push(socket);
			socket.addEventListener(ProgressEvent.SOCKET_DATA, function(_)
			{
				log.push(Std.string(socket.readUnsignedByte()));
				socket.close();
			});
		});
		plain.listen();
		client.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			if (log.length == 1)
			{
				client.secure = true;
				client.connect("127.0.0.1", plain.localPort);
				return;
			}
			Assert.equals("22,22", log.join(","));
			plain.close();
			async.done();
		});
		client.connect("wss://127.0.0.1", plain.localPort);
	}

	@:timeout(20000)
	public function test_timeout(async:Async):Void
	{
		var plain = new ServerSocket();
		plain.bind(0, "127.0.0.1");
		plain.listen();
		var start = haxe.Timer.stamp();
		client.timeout = 300;
		client.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			var time = haxe.Timer.stamp() - start;
			Assert.isTrue(time > 0.2 && time < 10);
			plain.close();
			async.done();
		});
		client.connect("127.0.0.1", plain.localPort);
	}

	/**
		Connects `client` to `server`, and calls `run` with the server's end when
		both have been told.
	**/
	private function __connect(run:WebSocket->Void):Void
	{
		var peer:WebSocket = null;
		var isConnected = false;
		__listen(function(socket)
		{
			peer = socket;
			if (isConnected) run(peer);
		});
		client.addEventListener(Event.CONNECT, function(_)
		{
			Assert.isTrue(client.connected);
			isConnected = true;
			if (peer != null) run(peer);
		});
		client.connect("127.0.0.1", server.localPort);
	}

	private function __listen(accept:WebSocket->Void):Void
	{
		server.bind(0, "127.0.0.1");
		server.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			accept(cast event.socket);
		});
		server.listen();
	}

	private function __waitFor(condition:Void->Bool, run:Void->Void):Void
	{
		if (condition()) run();
		else haxe.Timer.delay(function() __waitFor(condition, run), 10);
	}
	#else
	public function test_unsupported_server():Void
	{
		Assert.raises(function() server.bind(0, "127.0.0.1"), IOError);
		Assert.isFalse(server.bound);
	}
	#end

	private function __log(event:Event):Void
	{
		log.push(event.type);
	}
}
#end

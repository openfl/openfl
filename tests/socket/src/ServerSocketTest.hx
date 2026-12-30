package;

import openfl.errors.Error;
import openfl.events.Event;
#if (sys || air)
import openfl.events.ProgressEvent;
import openfl.events.ServerSocketConnectEvent;
import openfl.net.ServerSocket;
import openfl.net.Socket;
import openfl.utils.ByteArray;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

class ServerSocketTest extends Test
{
	#if (sys || air)
	private var serverSocket:ServerSocket;
	private var clientSocket:Socket;

	public function teardown()
	{
		if (clientSocket != null && clientSocket.connected)
		{
			clientSocket.close();
		}
		clientSocket = null;
		if (serverSocket != null && serverSocket.bound)
		{
			serverSocket.close();
		}
		serverSocket = null;
	}

	public function test_bind():Void
	{
		serverSocket = new ServerSocket();
		Assert.isFalse(serverSocket.bound);
		serverSocket.bind();
		Assert.isTrue(serverSocket.bound);
		Assert.notNull(serverSocket.localAddress);
		Assert.isTrue(serverSocket.localAddress.length > 0);
		Assert.isTrue(serverSocket.localPort > 0);
		serverSocket.close();
		Assert.isFalse(serverSocket.bound);
	}

	public function test_new():Void
	{
		var server = new ServerSocket();
		Assert.isFalse(server.bound);
		Assert.isFalse(server.listening);
		Assert.isNull(server.localAddress);
		Assert.equals(0, server.localPort);

		server.bind(0, "127.0.0.1");
		Assert.equals("127.0.0.1", server.localAddress);
		Assert.isTrue(server.localPort > 0);
		server.close();
		Assert.isFalse(server.bound);
		Assert.isNull(server.localAddress);
		Assert.equals(0, server.localPort);
	}

	#if !flash
	/**
		A socket that nobody is connected to is what is left when who connects
		breaks off at once.
	**/
	@:timeout(10000)
	public function test_connect_brokenOff(async:Async):Void
	{
		serverSocket = new ServerSocket();
		var socket = @:privateAccess serverSocket.__fromSocket(new sys.net.Socket());
		Assert.isNull(socket.remoteAddress);
		Assert.equals(0, socket.remotePort);
		socket.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			Assert.isFalse(socket.connected);
			async.done();
		});
	}
	#end

	public function test_errors():Void
	{
		var port = "RangeError 2003 Error #2003: Invalid socket port number specified.";
		var invalid = "IOError 2002 Error #2002: Operation attempted on invalid socket.";
		Assert.equals(port, errorOf(function() new ServerSocket().bind(-1)));
		Assert.equals(port, errorOf(function() new ServerSocket().bind(65536)));

		// Linux and macOS take the next free port for it
		#if sys
		if (Sys.systemName() == "Windows")
		#end
		Assert.equals(invalid, errorOf(function() new ServerSocket().listen()));

		serverSocket = new ServerSocket();
		serverSocket.bind(0, "127.0.0.1");
		Assert.equals("RangeError 2006 Error #2006: The supplied index is out of bounds.", errorOf(function() serverSocket.listen(-1)));
		serverSocket.close();
		Assert.equals(invalid, errorOf(function() serverSocket.listen()));
	}

	private function errorOf(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (error:Error)
		{
			return Type.getClassName(Type.getClass(error)).split(".").pop() + " " + error.errorID + " " + error.message;
		}
		return null;
	}

	public function test_listen():Void
	{
		serverSocket = new ServerSocket();
		Assert.isFalse(serverSocket.bound);
		serverSocket.bind();
		Assert.isTrue(serverSocket.bound);
		Assert.notNull(serverSocket.localAddress);
		Assert.isTrue(serverSocket.localAddress.length > 0);
		Assert.isTrue(serverSocket.localPort > 0);
		serverSocket.listen();
		serverSocket.close();
		Assert.isFalse(serverSocket.bound);
	}

	/**
		The data fills the buffer of a socket to its end, so that the end of the
		connection is read together with it.
	**/
	@:timeout(10000)
	public function test_dataBeforeClose(async:Async):Void
	{
		var log = [];
		var length = 0;
		serverSocket = new ServerSocket();
		serverSocket.bind(0, "127.0.0.1");
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			var bytes = new ByteArray();
			for (i in 0...2048)
				bytes.writeInt(i);
			event.socket.writeBytes(bytes);
			event.socket.flush();
			event.socket.close();
		});
		serverSocket.listen();
		clientSocket = new Socket();
		clientSocket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent):Void
		{
			if (log[log.length - 1] != "data") log.push("data");
			var bytes = new ByteArray();
			clientSocket.readBytes(bytes);
			length += bytes.length;
		});
		clientSocket.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			log.push("close");
			if (async.timedOut) return;
			haxe.Timer.delay(function()
			{
				Assert.equals("data, close", log.join(", "));
				Assert.equals(8192, length);
				async.done();
			}, 100);
		});
		clientSocket.connect("127.0.0.1", serverSocket.localPort);
	}

	@:timeout(4000)
	public function test_connect(async:Async):Void
	{
		var serverConnected = false;
		var clientConnected = false;
		serverSocket = new ServerSocket();
		Assert.isFalse(serverSocket.bound);
		#if (air || hl) // where nothing connects to 0.0.0.0 on Windows
		serverSocket.bind(0, "127.0.0.1");
		#else
		serverSocket.bind();
		#end
		Assert.isTrue(serverSocket.bound);
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			var serverClientSocket = event.socket;
			if (async.timedOut)
			{
				return;
			}
			Assert.notNull(serverClientSocket);
			Assert.isTrue(serverClientSocket.connected);
			serverConnected = true;
			if (serverConnected && clientConnected)
			{
				serverClientSocket.close();
				serverSocket.close();
				Assert.isFalse(serverSocket.bound);
				async.done();
			}
		});
		serverSocket.listen();
		var clientSocket = new Socket();
		clientSocket.addEventListener(Event.CONNECT, function(event:Event):Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.isTrue(clientSocket.connected);
			clientConnected = true;
			if (serverConnected && clientConnected)
			{
				clientSocket.close();
				serverSocket.close();
				async.done();
			}
		});
		Assert.isFalse(clientSocket.connected);
		clientSocket.connect(serverSocket.localAddress, serverSocket.localPort);
	}

	@:timeout(4000)
	public function test_sendDataToClient(async:Async):Void
	{
		serverSocket = new ServerSocket();
		Assert.isFalse(serverSocket.bound);
		#if (air || hl) // where nothing connects to 0.0.0.0 on Windows
		serverSocket.bind(0, "127.0.0.1");
		#else
		serverSocket.bind();
		#end
		Assert.isTrue(serverSocket.bound);
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			if (async.timedOut)
			{
				return;
			}
			var serverClientSocket = event.socket;
			Assert.notNull(serverClientSocket);
			Assert.isTrue(serverClientSocket.connected);
			serverClientSocket.writeUTFBytes("PING\r\n");
			serverClientSocket.flush();
		});
		serverSocket.listen();
		var loadedData = "";
		var clientSocket = new Socket();
		clientSocket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent):Void
		{
			if (async.timedOut)
			{
				return;
			}
			loadedData += clientSocket.readUTFBytes(Std.int(event.bytesLoaded));
			if (loadedData == "PING\r\n")
			{
				clientSocket.close();
				Assert.isFalse(clientSocket.connected);
				serverSocket.close();
				Assert.isFalse(serverSocket.bound);
				async.done();
			}
		});
		Assert.isFalse(clientSocket.connected);
		clientSocket.connect(serverSocket.localAddress, serverSocket.localPort);
	}

	@:timeout(4000)
	public function test_sendMultiByteToClient(async:Async):Void
	{
		serverSocket = new ServerSocket();
		#if (air || hl) // where nothing connects to 0.0.0.0 on Windows
		serverSocket.bind(0, "127.0.0.1");
		#else
		serverSocket.bind();
		#end
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			if (async.timedOut) return;
			event.socket.writeMultiByte("é", "iso-8859-1");
			event.socket.writeMultiByte("é", "unicode");
			event.socket.writeMultiByte("é", "utf-8");
			event.socket.flush();
		});
		serverSocket.listen();
		var loaded:Array<Int> = [];
		var clientSocket = new Socket();
		clientSocket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent):Void
		{
			if (async.timedOut) return;
			while (clientSocket.bytesAvailable > 0)
			{
				loaded.push(clientSocket.readUnsignedByte());
			}
			if (loaded.length < 5) return;
			Assert.same([0xE9, 0xE9, 0, 0xC3, 0xA9], loaded);
			clientSocket.close();
			serverSocket.close();
			async.done();
		});
		clientSocket.connect(serverSocket.localAddress, serverSocket.localPort);
	}

	@:timeout(4000)
	public function test_sendDataToServer(async:Async):Void
	{
		serverSocket = new ServerSocket();
		Assert.isFalse(serverSocket.bound);
		#if (air || hl) // where nothing connects to 0.0.0.0 on Windows
		serverSocket.bind(0, "127.0.0.1");
		#else
		serverSocket.bind();
		#end
		Assert.isTrue(serverSocket.bound);
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			if (async.timedOut)
			{
				return;
			}
			var serverClientSocket = event.socket;
			Assert.notNull(serverClientSocket);
			Assert.isTrue(serverClientSocket.connected);
			var loadedData = "";
			serverClientSocket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent):Void
			{
				if (async.timedOut)
				{
					return;
				}
				loadedData += serverClientSocket.readUTFBytes(Std.int(event.bytesLoaded));
				if (loadedData == "PING\r\n")
				{
					serverClientSocket.close();
					Assert.isFalse(serverClientSocket.connected);
					serverSocket.close();
					Assert.isFalse(serverSocket.bound);
					async.done();
				}
			});
		});
		serverSocket.listen();
		var clientSocket = new Socket();
		clientSocket.addEventListener(Event.CONNECT, function(event:Event):Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.isTrue(clientSocket.connected);
			clientSocket.writeUTFBytes("PING\r\n");
			clientSocket.flush();
		});
		Assert.isFalse(clientSocket.connected);
		clientSocket.connect(serverSocket.localAddress, serverSocket.localPort);
	}

	@:timeout(4000)
	public function test_sendObjects(async:Async):Void
	{
		serverSocket = new ServerSocket();
		serverSocket.bind(0, "127.0.0.1");
		serverSocket.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent):Void
		{
			// each takes as many bytes as AIR 32 writes for it
			var serverClientSocket = event.socket;
			serverClientSocket.objectEncoding = AMF3;
			serverClientSocket.writeObject({a: 1.5});
			serverClientSocket.objectEncoding = AMF0;
			serverClientSocket.writeObject("abc");
			serverClientSocket.writeByte(7);
			serverClientSocket.flush();
		});
		serverSocket.listen();
		clientSocket = new Socket();
		clientSocket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:ProgressEvent):Void
		{
			if (async.timedOut || clientSocket.bytesAvailable < 22)
			{
				return;
			}
			Assert.equals(15 + 6 + 1, (clientSocket.bytesAvailable : Int));
			clientSocket.objectEncoding = AMF3;
			Assert.equals(1.5, clientSocket.readObject().a);
			clientSocket.objectEncoding = AMF0;
			Assert.equals("abc", clientSocket.readObject());
			Assert.equals(7, clientSocket.readByte());
			async.done();
		});
		clientSocket.connect("127.0.0.1", serverSocket.localPort);
	}

	public function test_objects_not_connected():Void
	{
		var socket = new Socket();
		#if flash
		Assert.raises(function() socket.writeObject(1), openfl.errors.IOError);
		Assert.raises(function() socket.readObject(), openfl.errors.IOError);
		#else
		// OpenFL writes nothing and reads null, as it always has
		for (encoding in ([socket.objectEncoding, AMF0, AMF3, HXSF, JSON] : Array<openfl.net.ObjectEncoding>))
		{
			socket.objectEncoding = encoding;
			socket.writeObject(1);
			Assert.isNull(socket.readObject());
		}
		Assert.isFalse(socket.connected);
		// the others are errors as before
		Assert.raises(function() socket.writeByte(1), openfl.errors.IOError);
		Assert.raises(function() socket.readByte(), openfl.errors.IOError);
		#end
	}
	#else
	public function test_test()
	{
		Assert.pass();
	}
	#end
}

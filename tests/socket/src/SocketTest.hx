package;

import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
#if (sys || air)
import openfl.net.SecureSocket;
#end
import openfl.net.Socket;
#if (sys || air)
import openfl.net.ServerSocket;
#end
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives, on Windows.
**/
#if !flash
@:access(openfl.net.Socket)
#end
class SocketTest extends Test
{
	public function test_timeout():Void
	{
		var socket = new Socket();
		Assert.equals(20000, (socket.timeout : Int));
		for (value in [251, 300, 20000, 0x7FFFFFFF])
		{
			socket.timeout = value;
			Assert.equals(value, (socket.timeout : Int));
		}
		// The shortest is a quarter of a second
		for (value in [0, 1, 249, 250])
		{
			socket.timeout = 1000;
			socket.timeout = value;
			Assert.equals(250, (socket.timeout : Int));
		}
		// The number is unsigned: this is the longest
		socket.timeout = -1;
		Assert.equals(-1, (socket.timeout : Int));

		#if openfljs
		// What a program in JavaScript or TypeScript sets and reads
		Reflect.setField(socket, "timeout", 100);
		Assert.equals(250, socket.timeout);
		Assert.equals(250, Reflect.field(socket, "timeout"));
		#end
	}

	#if (!flash || haxe_ver >= 4.3)
	public function test_timeout_overridden():Void
	{
		var socket = new OwnSocket();
		// The constructor sets nothing that a subclass has to take
		Assert.equals("", socket.log.join(" "));

		socket.timeout = 700;
		Assert.equals("timeout=700", socket.log.join(" "));
		Assert.equals(701, (socket.timeout : Int));

		var base:Socket = socket;
		base.timeout = 800;
		Assert.equals("timeout=700 timeout=800", socket.log.join(" "));
		Assert.equals(801, (base.timeout : Int));
	}

	public function test_endian_overridden():Void
	{
		var socket = new OwnSocket();
		Assert.equals(Endian.BIG_ENDIAN, socket.endian);
		socket.endian = Endian.LITTLE_ENDIAN;
		Assert.equals("endian=littleEndian", socket.log.join(" "));
		Assert.equals(Endian.LITTLE_ENDIAN, socket.endian);
	}
	#end

	#if (sys && !flash)
	public function test_notConnected_errors():Void
	{
		var bytes = new ByteArray();
		var socket = new Socket();
		var calls:Array<Void->Void> = [
			function() socket.bytesAvailable,
			function() socket.bytesPending,
			function() socket.close(),
			function() socket.flush(),
			function() socket.readBoolean(),
			function() socket.readByte(),
			function() socket.readBytes(bytes),
			function() socket.readDouble(),
			function() socket.readFloat(),
			function() socket.readInt(),
			function() socket.readMultiByte(1, "utf-8"),
			function() socket.readShort(),
			function() socket.readUnsignedByte(),
			function() socket.readUnsignedInt(),
			function() socket.readUnsignedShort(),
			function() socket.readUTF(),
			function() socket.readUTFBytes(1),
			function() socket.writeBoolean(true),
			function() socket.writeByte(1),
			function() socket.writeBytes(bytes),
			function() socket.writeDouble(1),
			function() socket.writeFloat(1),
			function() socket.writeInt(1),
			function() socket.writeMultiByte("a", "utf-8"),
			function() socket.writeShort(1),
			function() socket.writeUnsignedInt(1),
			function() socket.writeUTF("a"),
			function() socket.writeUTFBytes("a")
		];
		for (i in 0...calls.length)
		{
			Assert.equals("IOError 2002 Error #2002: Operation attempted on invalid socket.", errorOf(calls[i]), "call " + i);
		}
	}

	public function test_connect_errors():Void
	{
		for (port in [-1, 65536])
		{
			Assert.equals("SecurityError 2003 Error #2003: Invalid socket port number specified.",
				errorOf(function() new Socket().connect("127.0.0.1", port)), "port " + port);
		}
	}

	/**
		A computer that takes no connection at a port says so, long before the
		`timeout` of 20 seconds. If a program does listen there, that will do too.
	**/
	@:timeout(15000)
	public function test_connect_refused(async:Async):Void
	{
		var socket = new Socket();
		expectEnd(socket, async);
		socket.connect("127.0.0.1", 65534);
	}

	@:timeout(15000)
	public function test_new_highestPort(async:Async):Void
	{
		expectEnd(new Socket("127.0.0.1", 65535), async);
	}

	private function expectEnd(socket:Socket, async:Async):Void
	{
		var ended = false;
		function onEnd(event:Event):Void
		{
			if (ended || async.timedOut) return;
			ended = true;
			Assert.notNull(event);
			async.done();
		}
		socket.addEventListener(Event.CONNECT, onEnd);
		socket.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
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

	/**
		Where a system says of a refused connection only that it can be written
		to, this tells it from one that is still being made.
	**/
	public function test_isRefused():Void
	{
		var server = new sys.net.Socket();
		server.bind(new sys.net.Host("127.0.0.1"), 0);
		server.listen(1);
		var socket = new Socket();
		socket.__socket = new sys.net.Socket();
		Assert.isNull(Socket.__getPeer(socket.__socket));
		socket.__socket.setBlocking(false);
		Assert.isTrue(socket.__isRefused());
		socket.__socket.close();

		socket.__socket = new sys.net.Socket();
		socket.__socket.connect(new sys.net.Host("127.0.0.1"), server.host().port);
		socket.__socket.setBlocking(false);
		Assert.notNull(Socket.__getPeer(socket.__socket));
		// It blocks, as nothing was sent
		Assert.isFalse(socket.__isRefused());
		socket.__socket.close();
		socket.__socket = null;
		server.close();
	}

	public function test_isTimedOut():Void
	{
		var socket = new Socket();
		socket.timeout = 5000;
		socket.__timestamp = Sys.time();
		Assert.isFalse(socket.__isTimedOut());
		socket.__timestamp = Sys.time() - 4;
		Assert.isFalse(socket.__isTimedOut());
		socket.__timestamp = Sys.time() - 6;
		Assert.isTrue(socket.__isTimedOut());

		socket.timeout = -1;
		Assert.isFalse(socket.__isTimedOut());
		socket.__timestamp = Sys.time() - 4294966;
		Assert.isFalse(socket.__isTimedOut());
		socket.__timestamp = Sys.time() - 4294969;
		Assert.isTrue(socket.__isTimedOut());

		// What a subclass says does not count, only what the object has
		var own = new OwnSocket();
		own.timeout = 5000;
		own.answer = 0;
		Assert.equals(0, (own.timeout : Int));
		own.__timestamp = Sys.time() - 4;
		Assert.isFalse(own.__isTimedOut());
	}
	#end

	#if (js && html5)
	public function test_onError():Void
	{
		// what a browser calls when there is no connection
		var log = [];
		var socket = new Socket();
		socket.__host = "localhost";
		socket.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push(event.text + " " + event.errorID));
		socket.socket_onError(null);
		Assert.equals("Error #2031: Socket Error. URL: localhost 2031", log.join(", "));
	}
	#end

	#if (sys || air)
	/**
		The text and the number are the same whatever the reason is. A host that is
		not found is said after the call, so that a program that gives it to the
		constructor hears of it too.
	**/
	@:timeout(30000)
	public function test_connect_ioError(async:Async):Void
	{
		var server = new ServerSocket();
		server.bind(0, "127.0.0.1");
		var port = server.localPort;
		server.close();

		var hosts = ["no host", "no host", "127.0.0.1", "no host", "127.0.0.1"];
		var sockets = [new Socket("no host", 80), new Socket(), new Socket(), new SecureSocket(), new SecureSocket()];
		var log = [];
		for (i in 0...hosts.length)
		{
			if (i > 0) sockets[i].connect(hosts[i], hosts[i] == "no host" ? 80 : port);
			Assert.isFalse(sockets[i].connected);
			Assert.equals(0, (sockets[i].bytesAvailable : Int));
			sockets[i].addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
			{
				if (async.timedOut) return;
				Assert.equals("[IOErrorEvent type=\"ioError\" bubbles=false cancelable=false eventPhase=2 text=\"Error #2031: Socket Error. URL: "
					+ hosts[i] + "\" errorID=2031]", event.toString());
				log.push(i);
				if (log.length == hosts.length) async.done();
			});
		}
		Assert.equals(0, log.length);
	}

	/**
		Nothing listens at the port, which a system may say at once, after a
		while or not at all: the socket gives up in any case.
	**/
	@:timeout(20000)
	public function test_connect_timeout(async:Async):Void
	{
		var server = new ServerSocket();
		server.bind(0, "127.0.0.1");
		var port = server.localPort;
		server.close();

		var socket = new Socket();
		socket.timeout = 250;
		var start = haxe.Timer.stamp();
		socket.addEventListener(Event.CONNECT, function(_) Assert.fail("connected"));
		socket.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			Assert.isTrue(haxe.Timer.stamp() - start < 10);
			Assert.isFalse(socket.connected);
			async.done();
		});
		socket.connect("127.0.0.1", port);
	}
	#end
}

#if (!flash || haxe_ver >= 4.3)
private typedef Milliseconds = #if flash UInt #else Int #end;

private class OwnSocket extends Socket
{
	public var log:Array<String>;
	public var answer:Null<Int>;

	public function new()
	{
		log = [];
		super();
	}

	private override function get_timeout():Milliseconds
	{
		return answer != null ? answer : super.timeout + 1;
	}

	private override function set_timeout(value:Milliseconds):Milliseconds
	{
		log.push("timeout=" + value);
		return #if flash super.timeout = value #else super.set_timeout(value) #end;
	}

	private override function get_endian():Endian
	{
		return super.endian;
	}

	private override function set_endian(value:Endian):Endian
	{
		log.push("endian=" + value);
		return #if flash super.endian = value #else super.set_endian(value) #end;
	}
}
#end

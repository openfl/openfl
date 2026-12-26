package;

import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.Socket;
#if (sys || air)
import openfl.net.ServerSocket;
#end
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

	#if (sys || air)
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

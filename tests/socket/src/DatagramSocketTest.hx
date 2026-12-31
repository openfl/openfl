package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.events.DatagramSocketDataEvent;
import openfl.net.DatagramSocket;
#if (sys || air)
import openfl.utils.ByteArray;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

/**
 *  UDP unit-tests for openfl.net.DatagramSocket
 *  Requires a desktop/AIR target (`hl`, `neko`, `cpp`, `air`).
 */
class DatagramSocketTest extends Test
{
	#if (sys || air)
	var sockA:DatagramSocket; // “server” conceptually
	var sockB:DatagramSocket; // “client”

	/* ---------- helpers ---------- */
	inline function makeSocket():DatagramSocket
	{
		var s = new DatagramSocket();
		#if air
		s.bind(0, "127.0.0.1");
		#else
		s.bind(); // auto address/port
		#end
		s.receive(); // start listening immediately
		return s;
	}

	inline function close(s:DatagramSocket):Void
	{
		if (s != null && s.bound) s.close();
	}

	/* ---------- teardown ---------- */
	public function teardown()
	{
		close(sockA);
		close(sockB);
		sockA = sockB = null;
	}

	/* ---------- tests ---------- */
	public function test_eventCanBeChanged()
	{
		var event = new DatagramSocketDataEvent(DatagramSocketDataEvent.DATA);
		event.srcAddress = "127.0.0.1";
		event.srcPort = 5;
		event.dstAddress = "127.0.0.2";
		event.dstPort = 6;
		event.data = new ByteArray();

		var copy:DatagramSocketDataEvent = cast event.clone();
		Assert.equals("127.0.0.1 5 127.0.0.2 6", copy.srcAddress + " " + copy.srcPort + " " + copy.dstAddress + " " + copy.dstPort);
		Assert.isTrue(copy.data == event.data);
	}

	public function test_bind()
	{
		sockA = makeSocket();
		Assert.isTrue(sockA.bound);
		Assert.notNull(sockA.localAddress);
		Assert.isTrue(sockA.localPort > 0);
		close(sockA);
		Assert.isFalse(sockA.bound);
	}

	@:timeout(4000)
	public function test_sendReceive(async:Async)
	{
		sockA = makeSocket();
		sockB = makeSocket();

		var payload = "PING";
		var bytes = new ByteArray();
		bytes.writeUTFBytes(payload);

		// B receives
		sockB.addEventListener(DatagramSocketDataEvent.DATA, function(e)
		{
			if (async.timedOut) return;

			Assert.equals(payload, e.data.toString());
			async.done();
		});

		sockA.send(bytes, 0, 0, sockB.localAddress, sockB.localPort);
	}

	/**
		Each event has data of its own, which a program may keep
	**/
	@:timeout(5000)
	public function test_dataOfEachEvent(async:Async)
	{
		sockA = makeSocket();
		sockB = makeSocket();

		var kept:Array<ByteArray> = [];
		sockB.addEventListener(DatagramSocketDataEvent.DATA, function(e:DatagramSocketDataEvent)
		{
			if (async.timedOut) return;

			Assert.equals(0, e.data.position);
			kept.push(e.data);
			if (kept.length < 3) return;

			Assert.equals(4, kept[0].length);
			Assert.equals("PING", kept[0].toString());
			Assert.equals(1, kept[1].length);
			Assert.equals("2", kept[1].toString());
			// More than the 4096 bytes that a socket took before
			Assert.equals(9000, kept[2].length);
			Assert.equals("yz", kept[2].toString().substr(8998));
			async.done();
		});

		for (text in ["PING", "2", StringTools.rpad("", "x", 8998) + "yz"])
		{
			var bytes = new ByteArray();
			bytes.writeUTFBytes(text);
			sockA.send(bytes, 0, 0, sockB.localAddress, sockB.localPort);
		}
	}

	@:timeout(4000)
	public function test_bidirectionalEcho(async:Async)
	{
		sockA = makeSocket();
		sockB = makeSocket();

		var aMsg = "HELLO";
		var bMsg = "WORLD";

		var aBytes = new ByteArray();
		aBytes.writeUTFBytes(aMsg);
		var bBytes = new ByteArray();
		bBytes.writeUTFBytes(bMsg);

		var gotA = false;
		var gotB = false;

		function check()
			if (gotA && gotB && !async.timedOut) async.done();

		sockA.addEventListener(DatagramSocketDataEvent.DATA, function(e)
		{
			if (async.timedOut) return;
			Assert.equals(bMsg, e.data.toString());
			gotA = true;
			check();
		});

		sockB.addEventListener(DatagramSocketDataEvent.DATA, function(e)
		{
			if (async.timedOut) return;
			Assert.equals(aMsg, e.data.toString());
			gotB = true;
			check();
		});

		sockA.send(aBytes, 0, 0, sockB.localAddress, sockB.localPort);
		sockB.send(bBytes, 0, 0, sockA.localAddress, sockA.localPort);
	}

	public function test_new()
	{
		var socket = new DatagramSocket();
		Assert.isFalse(socket.bound);
		Assert.isFalse(socket.connected);
		Assert.isNull(socket.localAddress);
		Assert.equals(0, socket.localPort);
		Assert.equals(0, socket.remotePort);
	}

	public function test_localAddress()
	{
		// The system binds a socket that connects or sends
		sockA = new DatagramSocket();
		sockA.connect("127.0.0.1", 9);
		Assert.isTrue(sockA.bound);
		Assert.equals("127.0.0.1", sockA.localAddress);
		Assert.isTrue(sockA.localPort > 0);

		sockB = new DatagramSocket();
		var bytes = new ByteArray();
		bytes.writeByte(1);
		sockB.send(bytes, 0, 0, "127.0.0.1", 9);
		Assert.isTrue(sockB.bound);
		Assert.isFalse(sockB.connected);
		Assert.equals("0.0.0.0", sockB.localAddress);
		Assert.isTrue(sockB.localPort > 0);

		for (socket in [sockA, sockB])
		{
			socket.close();
			Assert.isFalse(socket.bound);
			Assert.isNull(socket.localAddress);
			Assert.equals(0, socket.localPort);
		}
	}

	public function test_bind_errors()
	{
		var port = "RangeError 2003 Error #2003: Invalid socket port number specified.";
		Assert.equals(port, errorOf(function() new DatagramSocket().bind(-1)));
		Assert.equals(port, errorOf(function() new DatagramSocket().bind(65536)));
		var argument = "ArgumentError 2004 Error #2004: One of the parameters is invalid.";
		Assert.equals(argument, errorOf(function() new DatagramSocket().bind(0, "not an address")));

		// an address of the documentation, which this computer does not have
		#if !cpp // dispatches "close" there
		Assert.equals("IOError 2002 Error #2002: Operation attempted on invalid socket.", errorOf(function() new DatagramSocket().bind(0, "192.0.2.1")));
		#end
	}

	public function test_send_outOfBounds()
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("HELLO");
		var bounds = "RangeError 2006 Error #2006: The supplied index is out of bounds.";
		sockA = new DatagramSocket();
		// Without a length it is what is left, if anything
		for (offset in [4, 5, 6, -1])
			Assert.isNull(errorOf(function() sockA.send(bytes, offset, 0, "127.0.0.1", 9)));
		for (range in [[4, 2], [5, 1], [6, 1], [6, -1], [1, -1], [-1, 2], [-1, 7], [0, 6]])
			Assert.equals(bounds, errorOf(function() sockA.send(bytes, range[0], range[1], "127.0.0.1", 9)));
		Assert.isNull(errorOf(function() sockA.send(bytes, 4, 1, "127.0.0.1", 9)));
	}

	public function test_send_errors()
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("HELLO");
		var argument = "ArgumentError 2004 Error #2004: One of the parameters is invalid.";
		var port = "RangeError 2003 Error #2003: Invalid socket port number specified.";
		var connected = "IllegalOperationError 3225 Error #3225: Cannot send data to a location when connected.";

		sockA = new DatagramSocket();
		Assert.equals("TypeError 2007 Error #2007: Parameter bytes must be non-null.", errorOf(function() sockA.send(null, 0, 0, "127.0.0.1", 9)));
		Assert.equals(port, errorOf(function() sockA.send(bytes, 0, 0, "127.0.0.1", -1)));
		Assert.equals(port, errorOf(function() sockA.send(bytes, 0, 0, "127.0.0.1", 65536)));
		Assert.equals("RangeError 2006 Error #2006: The supplied index is out of bounds.", errorOf(function() sockA.send(bytes, 1, 5, "127.0.0.1", 9)));
		Assert.equals(argument, errorOf(function() sockA.send(bytes)));
		Assert.equals(argument, errorOf(function() sockA.send(bytes, 0, 0, null, 9)));
		Assert.equals(argument, errorOf(function() sockA.send(bytes, 0, 0, "not an address", 9)));

		sockA.bind(0, "127.0.0.1");
		sockA.connect("127.0.0.1", 9);
		Assert.equals(connected, errorOf(function() sockA.send(bytes, 0, 0, "127.0.0.1", 9)));
		Assert.equals(connected, errorOf(function() sockA.send(bytes, 0, 0, "127.0.0.1")));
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

	#if !air
	private function broadcastError(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (error:Dynamic)
		{
			return Type.getClassName(Type.getClass(error)).split(".").pop();
		}
		return null;
	}

	public function test_broadcast_errors()
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("HELLO");

		Assert.equals("ArgumentError", broadcastError(function() DatagramSocket.broadcast(null, 0, 0, "127.255.255.255", 9)));
		Assert.equals("ArgumentError", broadcastError(function() DatagramSocket.broadcast(bytes, 0, 0, "not an address", 9)));
		// The port has to be given, though it has a default value
		Assert.equals("RangeError", broadcastError(function() DatagramSocket.broadcast(bytes)));
		Assert.equals("RangeError", broadcastError(function() DatagramSocket.broadcast(bytes, 0, 0, "127.255.255.255", 65536)));
		Assert.equals("RangeError", broadcastError(function() DatagramSocket.broadcast(bytes, 6, 0, "127.255.255.255", 9)));
		Assert.equals("RangeError", broadcastError(function() DatagramSocket.broadcast(bytes, 2, 4, "127.255.255.255", 9)));
	}

	#if (haxe_ver >= 4.0)
	// To the broadcast address of this computer's own network, so that nothing goes out on another
	@:timeout(4000)
	public function test_broadcast(async:Async)
	{
		if (Sys.systemName() == "Mac")
		{
			// The network of the computer itself has no broadcast address there, so nothing would arrive
			var bytes = new ByteArray();
			bytes.writeUTFBytes("HELLO");
			DatagramSocket.broadcast(bytes, 0, 0, "127.255.255.255", 9);
			Assert.pass();
			async.done();
			return;
		}

		sockA = makeSocket();
		var received:Array<String> = [];

		sockA.addEventListener(DatagramSocketDataEvent.DATA, function(e)
		{
			if (async.timedOut) return;
			received.push(e.data.toString());
			if (received.length < 2) return;
			Assert.same(["HELLO", "ELL"], received);
			async.done();
		});

		var bytes = new ByteArray();
		bytes.writeUTFBytes("HELLO");
		DatagramSocket.broadcast(bytes, 0, 0, "127.255.255.255", sockA.localPort);
		DatagramSocket.broadcast(bytes, 1, 3, "127.255.255.255", sockA.localPort);
	}
	#end
	#end
	#else
	/*  Non-sys targets (html5, mobile) – DatagramSocket unavailable. */
	public function test_placeholder()
	{
		Assert.pass();
	}
	#end
}

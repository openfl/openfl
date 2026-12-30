package;

import openfl.errors.ArgumentError;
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

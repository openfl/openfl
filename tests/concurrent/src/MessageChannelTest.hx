package;

import haxe.Timer;
import openfl.Lib;
import openfl.Vector;
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.events.Event;
import openfl.system.MessageChannel;
import openfl.system.MessageChannelState;
import openfl.system.Worker;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import openfl.errors.ScriptTimeoutError;
#end

/**
	Expected values are what Adobe AIR 32 gives for a channel from a worker to
	itself, except where a test says otherwise. It gives the same in adl's `tv`
	profile, which does not support workers.
**/
@:access(openfl.system.MessageChannel)
class MessageChannelTest extends Test
{
	// AIR 51 on macOS has given events of a channel that was gone already to a new one, which nobody had sent anything on.
	// While they are all kept, no new one takes the place of another.
	private var channels:Array<MessageChannel> = [];
	private var channel:MessageChannel;
	private var log:Array<String>;

	public function setup():Void
	{
		log = [];
		channel = createChannel();
	}

	// With a name, its events are logged
	private function createChannel(name:String = null):MessageChannel
	{
		var channel = Worker.current.createMessageChannel(Worker.current);
		channels.push(channel);

		if (name == null) return channel;

		channel.addEventListener(Event.CHANNEL_MESSAGE, function(event:Event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.isTrue(event.target == channel);
			log.push(name + " message " + channel.state + " " + channel.messageAvailable);
		});

		channel.addEventListener(Event.CHANNEL_STATE, function(event:Event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.isTrue(event.target == channel);
			log.push(name + " state " + channel.state + " " + channel.messageAvailable);
		});

		return channel;
	}

	private function assertClosed(call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail();
		}
		catch (e:IOError)
		{
			Assert.equals("Error #3738: MessageChannel is closed.", (e : Error).message);
			Assert.equals(3738, e.errorID);
		}
	}

	public function testConstants():Void
	{
		Assert.equals("closed", MessageChannelState.CLOSED);
		Assert.equals("closing", MessageChannelState.CLOSING);
		Assert.equals("open", MessageChannelState.OPEN);
		Assert.equals("channelMessage", Event.CHANNEL_MESSAGE);
		Assert.equals("channelState", Event.CHANNEL_STATE);
	}

	public function testSendAndReceive():Void
	{
		Assert.equals("open", channel.state);
		Assert.isFalse(channel.messageAvailable);
		Assert.isNull(channel.receive());

		var value:Dynamic = {x: 1};
		channel.send(1);
		Assert.isTrue(channel.messageAvailable);
		channel.send(value);
		channel.send(null);
		value.x = 2;

		Assert.equals(1, channel.receive());
		Assert.equals(1, channel.receive().x);
		Assert.isTrue(channel.messageAvailable);
		Assert.isNull(channel.receive());
		Assert.isFalse(channel.messageAvailable);

		channel.send(5);
		Assert.equals(5, channel.receive(true));
		Assert.equals("open", channel.state);
	}

	public function testSendSharesObjects():Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("abc");
		channel.send(bytes);
		bytes[0] = 65;
		var received:ByteArray = cast channel.receive();
		Assert.isTrue(received == bytes);
		Assert.equals("Abc", received.toString());

		channel.send(channel);
		Assert.isTrue(channel.receive() == channel);
		channel.send(Worker.current);
		Assert.isTrue(channel.receive() == Worker.current);
	}

	public function testSendCopiesVectorsAndTypedObjects():Void
	{
		// what AIR 32 gives back
		Lib.registerClassAlias("test.WorkerTestObject", WorkerTest.WorkerTestObject);
		var object = new WorkerTest.WorkerTestObject();
		object.name = "n";
		object.next = object;
		var ints = new Vector<Int>();
		ints.push(4);
		ints.push(5);

		channel.send(ints);
		channel.send(object);
		var copiedInts:Vector<Int> = channel.receive();
		var copy:Dynamic = channel.receive();
		Assert.isFalse(copiedInts == ints);
		Assert.equals("4,5", copiedInts.join(","));
		Assert.isTrue(Type.getClass(copy) == WorkerTest.WorkerTestObject);
		Assert.isFalse(copy == object);
		Assert.equals("n", copy.name);
		Assert.isTrue(copy.next == copy);
	}

	public function testQueueLimit():Void
	{
		channel.send(1, 1);
		channel.send(2, 2);
		channel.send(3, -2);
		Assert.equals(1, channel.receive());
		channel.send(4, 3);
		Assert.equals(2, channel.receive());
		Assert.equals(3, channel.receive());
		Assert.equals(4, channel.receive());
		Assert.isFalse(channel.messageAvailable);
	}

	#if !flash
	// AIR waits forever in these cases, and Flash Player for 15 seconds, before it throws this error
	public function testEndlessWait():Void
	{
		assertTimeout(function() channel.receive(true));
		assertTimeout(function() channel.send(1, 0));
		Assert.isFalse(channel.messageAvailable);
		channel.send(1);
		assertTimeout(function() channel.send(2, 1));
		channel.send(2);
		assertTimeout(function() channel.send(3, 1));
		assertTimeout(function() channel.send(3, 2));
		Assert.equals(1, channel.receive());
		Assert.equals(2, channel.receive());
		Assert.isFalse(channel.messageAvailable);
	}

	private function assertTimeout(call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail();
		}
		catch (e:ScriptTimeoutError)
		{
			Assert.equals("Error #1502: A script has executed for longer than the default timeout period of 15 seconds.", (e : Error).message);
			Assert.equals(1502, e.errorID);
		}
	}
	#end

	public function testClose():Void
	{
		channel.close();
		Assert.equals("closed", channel.state);
		Assert.isFalse(channel.messageAvailable);
		assertClosed(function() channel.send(1));
		assertClosed(function() channel.receive());
		assertClosed(function() channel.receive(true));

		channel.close();
		Assert.equals("closed", channel.state);
	}

	public function testCloseWithMessages():Void
	{
		channel.send(1);
		channel.send(2);
		channel.close();
		Assert.equals("closing", channel.state);
		channel.close();
		Assert.equals("closing", channel.state);
		assertClosed(function() channel.send(3));

		Assert.isTrue(channel.messageAvailable);
		Assert.equals(1, channel.receive());
		Assert.equals("closing", channel.state);
		Assert.equals(2, channel.receive());
		Assert.equals("closed", channel.state);
		assertClosed(function() channel.receive());
	}

	@:timeout(5000)
	public function testEvents(async:Async):Void
	{
		channel = createChannel("a");
		channel.send(1);
		channel.send(2);
		channel.receive();

		var other = createChannel("b");
		other.close();

		channel.receive();
		channel.send(3);
		log.push("end");

		Timer.delay(function()
		{
			// One for each message, though two have been received
			Assert.equals("end,a message open true,a message open true,b state closed false,a message open true", log.join(","));
			log = [];
			channel.receive();

			Timer.delay(function()
			{
				Assert.equals("", log.join(","));
				async.done();
			}, 50);
		}, 50);
	}

	@:timeout(5000)
	public function testStateEvents(async:Async):Void
	{
		channel = createChannel("a");
		channel.send(1);
		channel.close();

		var other = createChannel("b");
		other.send(1);
		other.close();
		other.receive();

		Timer.delay(function()
		{
			// The second channel changed twice, but has one event
			Assert.equals("a message closing true,a state closing true,b message closed false,b state closed false", log.join(","));
			log = [];
			channel.receive();
			Assert.equals("", log.join(","));

			Timer.delay(function()
			{
				Assert.equals("a state closed false", log.join(","));
				async.done();
			}, 50);
		}, 50);
	}

	@:timeout(3000)
	public function testStateEventAfterMessageEvents(async:Async):Void
	{
		channel = createChannel("a");
		channel.send(1);

		Timer.delay(function()
		{
			channel.close();

			Timer.delay(function()
			{
				channel.receive();

				Timer.delay(function()
				{
					Assert.equals("a message open true,a state closing true,a state closed false", log.join(","));
					// It is closed already
					channel.close();

					Timer.delay(function()
					{
						Assert.equals("a message open true,a state closing true,a state closed false", log.join(","));
						async.done();
					}, 50);
				}, 50);
			}, 50);
		}, 50);
	}

	@:timeout(5000)
	public function testStateChangesInMessageListener(async:Async):Void
	{
		channel = createChannel("a");
		channel.addEventListener(Event.CHANNEL_MESSAGE, function(_) channel.receive());
		channel.send(1);
		channel.close();

		Timer.delay(function()
		{
			// It was closing when the message's event came, and closed before that of the state did
			Assert.equals("a message closing true,a state closed false", log.join(","));
			async.done();
		}, 50);
	}

	@:timeout(5000)
	public function testSendFromListener(async:Async):Void
	{
		var received:Array<Int> = [];
		async.setTimeout(2000);

		channel.addEventListener(Event.CHANNEL_MESSAGE, function(_)
		{
			var value:Int = channel.receive();
			received.push(value);

			if (value < 4)
			{
				channel.send(value + 1);
				return;
			}

			// each may take a frame
			Timer.delay(function()
			{
				Assert.equals("1,2,3,4", received.join(","));
				async.done();
			}, 100);
		});

		channel.send(1);
	}

	#if !flash
	@:timeout(5000)
	public function testListenerThrows(async:Async):Void
	{
		channel = createChannel("a");
		channel.addEventListener(Event.CHANNEL_MESSAGE, function(_)
		{
			if (channel.receive() == "bad") throw "listener";
		});

		channel.send("bad");
		channel.send("good");
		createChannel("b").close();

		// AIR goes on with the next event at once. Here the error leaves the function that dispatches them.
		try
		{
			MessageChannel.__dispatchEvents();
			Assert.fail();
		}
		catch (e:String)
		{
			Assert.equals("listener", e);
		}

		Assert.equals("a message open true", log.join(","));

		Timer.delay(function()
		{
			Assert.equals("a message open true,a message open true,b state closed false", log.join(","));
			Assert.isNull(MessageChannel.__eventsTimer);
			async.done();
		}, 50);
	}

	public function testOneTimerForAllEvents():Void
	{
		channel.send(1);
		var timer = MessageChannel.__eventsTimer;
		Assert.notNull(timer);
		channel.send(2);
		Assert.isTrue(MessageChannel.__eventsTimer == timer);
		MessageChannel.__dispatchEvents();
		Assert.isNull(MessageChannel.__eventsTimer);
	}

	// AIR may let other code run between them too, but not after each. Here a listener that always answers cannot stop it.
	public function testListenerAlwaysSends():Void
	{
		var count = 0;

		channel.addEventListener(Event.CHANNEL_MESSAGE, function(_)
		{
			count++;
			channel.receive();
			if (count < 1000) channel.send(1);
		});

		channel.send(1);
		channel.send(1);
		MessageChannel.__dispatchEvents();
		Assert.equals(2, count);

		count = 1000;
		MessageChannel.__dispatchEvents();
		Assert.equals(1002, count);
		Assert.isNull(MessageChannel.__eventsTimer);
	}
	#end
}

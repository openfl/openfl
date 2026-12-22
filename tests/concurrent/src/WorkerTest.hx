package;

import haxe.Timer;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.system.Worker;
import openfl.system.WorkerDomain;
import openfl.system.WorkerState;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (flash || (haxe4 && sys))
import openfl.concurrent.Condition;
import openfl.concurrent.Mutex;
#end

/**
	Expected values are what Adobe AIR 32 gives. Those for OpenFL's own targets
	that differ are what it gives in adl's `tv` profile, which does not support
	workers.
**/
class WorkerTest extends Test
{
	private var worker:Worker;

	public function setup():Void
	{
		worker = Worker.current;
	}

	public function teardown():Void
	{
		worker.setSharedProperty("test", null);
	}

	public function testCurrent():Void
	{
		Assert.notNull(worker);
		Assert.equals(worker, Worker.current);
		Assert.isTrue(worker.isPrimordial);
		Assert.equals("running", worker.state);
		Assert.notNull(WorkerDomain.current);
		Assert.equals(WorkerDomain.current, WorkerDomain.current);
	}

	public function testConstants():Void
	{
		Assert.equals("new", WorkerState.NEW);
		Assert.equals("running", WorkerState.RUNNING);
		Assert.equals("terminated", WorkerState.TERMINATED);
		Assert.equals("workerState", Event.WORKER_STATE);
	}

	public function testStart():Void
	{
		assertIllegal(1511, "Worker is already started.", worker.start);
	}

	public function testTerminate():Void
	{
		assertIllegal(3732, "Worker.terminate is only available for background workers.", function() worker.terminate());
		Assert.equals("running", worker.state);
	}

	private function assertIllegal(id:Int, message:String, call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail();
		}
		catch (e:IllegalOperationError)
		{
			Assert.equals("Error #" + id + ": " + message, (e : Error).message);
			Assert.equals(id, e.errorID);
		}
	}

	public function testCreateMessageChannelWithoutReceiver():Void
	{
		try
		{
			worker.createMessageChannel(null);
			Assert.fail();
		}
		catch (e:TypeError)
		{
			Assert.equals("Error #2007: Parameter receiver must be non-null.", (e : Error).message);
			Assert.equals(2007, e.errorID);
		}
	}

	#if flash
	public function testWorkerDomain():Void
	{
		Assert.isTrue(Worker.isSupported);
		Assert.isTrue(WorkerDomain.isSupported);
		Assert.equals(1, WorkerDomain.current.listWorkers().length);
	}
	#else
	public function testWorkerDomain():Void
	{
		Assert.isFalse(Worker.isSupported);
		Assert.isFalse(WorkerDomain.isSupported);
		Assert.isNull(WorkerDomain.current.createWorker(null));
		Assert.isNull(WorkerDomain.current.createWorker(new ByteArray(), true));
		Assert.isNull(WorkerDomain.current.listWorkers());
	}
	#end

	public function testSharedProperty():Void
	{
		Assert.isNull(worker.getSharedProperty("test"));

		var values:Array<Dynamic> = [true, false, 0, 5, -7, 0x7FFFFFFF, 1.5, 4294967295.0, "", "abc"];

		for (value in values)
		{
			worker.setSharedProperty("test", value);
			Assert.equals(value, worker.getSharedProperty("test"));
		}

		worker.setSharedProperty("test", null);
		Assert.isNull(worker.getSharedProperty("test"));

		worker.setSharedProperty("test", 1);
		worker.setSharedProperty("test", function() {});
		Assert.isNull(worker.getSharedProperty("test"));
	}

	public function testSharedPropertyNames():Void
	{
		worker.setSharedProperty(null, "none");
		Assert.equals("none", worker.getSharedProperty(null));
		Assert.equals("none", worker.getSharedProperty(""));
		Assert.isNull(worker.getSharedProperty("null"));

		worker.setSharedProperty("", "empty");
		Assert.equals("empty", worker.getSharedProperty(null));
		worker.setSharedProperty("", null);

		// Names that JavaScript objects have by themselves
		for (name in ["toString", "hasOwnProperty", "__proto__"])
		{
			Assert.isNull(worker.getSharedProperty(name));
			worker.setSharedProperty(name, 1);
			Assert.equals(1, worker.getSharedProperty(name));
			worker.setSharedProperty(name, null);
		}
	}

	public function testSharedPropertyCopies():Void
	{
		var value:Dynamic = {number: 1, list: ([1, "two", {three: 3}] : Array<Dynamic>)};
		worker.setSharedProperty("test", value);
		value.number = 2;

		var copy:Dynamic = worker.getSharedProperty("test");
		Assert.equals(1, copy.number);
		Assert.equals(3, copy.list.length);
		Assert.equals(1, copy.list[0]);
		Assert.equals("two", copy.list[1]);
		Assert.equals(3, copy.list[2].three);

		copy.number = 9;
		Assert.equals(1, worker.getSharedProperty("test").number);
	}

	public function testSharedPropertySharesByteArray():Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("hello");
		bytes.position = 2;
		worker.setSharedProperty("test", bytes);
		bytes[0] = 65;

		// On the same worker, whether it is shareable or not
		var shared:ByteArray = worker.getSharedProperty("test");
		Assert.isTrue(shared == bytes);
		Assert.equals("Aello", shared.toString());
		Assert.equals(2, shared.position);

		worker.setSharedProperty("test", [bytes]);
		bytes[0] = 66;
		shared = worker.getSharedProperty("test")[0];
		Assert.isFalse(shared == bytes);
		Assert.equals("Aello", shared.toString());
	}

	public function testSharedPropertySharesObjects():Void
	{
		var values:Array<Dynamic> = [worker, worker.createMessageChannel(worker)];

		#if (flash || (haxe4 && sys))
		var mutex = new Mutex();
		values.push(mutex);
		values.push(new Condition(mutex));
		#end

		for (value in values)
		{
			worker.setSharedProperty("test", value);
			Assert.isTrue(worker.getSharedProperty("test") == value);
		}
	}

	#if !flash
	public function testNoWorkerStateEvent(async:Async):Void
	{
		var count = 0;
		var listener = function(event:Event) count++;
		worker.addEventListener(Event.WORKER_STATE, listener);

		Timer.delay(function()
		{
			worker.removeEventListener(Event.WORKER_STATE, listener);
			Assert.equals(0, count);
			async.done();
		}, 20);
	}
	#end
}

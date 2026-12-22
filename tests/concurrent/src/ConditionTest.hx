package;

import haxe.Timer;
import openfl.concurrent.Condition;
import openfl.concurrent.Mutex;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import utest.Assert;
import utest.Test;
#if target.threaded
import sys.thread.Lock;
import sys.thread.Thread;
#end

/**
	Expected values are what Adobe AIR 32 gives, where the threads are workers.
	Those for targets without threads are what it gives in adl's `tv` profile,
	which does not support workers.
**/
@:access(openfl.concurrent.Condition)
@:access(openfl.concurrent.Mutex)
class ConditionTest extends Test
{
	#if (flash || (haxe4 && sys))
	public function testIsSupported():Void
	{
		Assert.isTrue(Condition.isSupported);
	}

	public function testMutex():Void
	{
		var mutex = new Mutex();
		Assert.equals(mutex, new Condition(mutex).mutex);

		try
		{
			new Condition(null);
			Assert.fail();
		}
		catch (e:ArgumentError)
		{
			Assert.equals("Error #2007: Parameter mutex must be non-null.", (e : Error).message);
			Assert.equals(2007, e.errorID);
		}
	}

	public function testMutexNotOwned():Void
	{
		var condition = new Condition(new Mutex());

		assertIllegal(1516, "Condition cannot notify if associated mutex is not owned.", condition.notify);
		assertIllegal(1517, "Condition cannot notifyAll if associated mutex is not owned.", condition.notifyAll);
		assertIllegal(1518, "Condition cannot wait if associated mutex is not owned.", function() condition.wait());
		assertIllegal(1518, "Condition cannot wait if associated mutex is not owned.", function() condition.wait(1));
	}

	public function testNotifyNobody():Void
	{
		var condition = new Condition(new Mutex());
		condition.mutex.lock();
		condition.notify();
		// Nobody waits for the mutex because of it
		Assert.isTrue(condition.mutex.tryLock());
		condition.mutex.unlock();
		condition.notifyAll();
		// Nobody waited, so it is lost
		Assert.isTrue(condition.wait(1));
		condition.mutex.unlock();
	}

	public function testWaitInvalidTimeout():Void
	{
		var condition = new Condition(new Mutex());

		for (isOwned in [false, true])
		{
			if (isOwned) condition.mutex.lock();

			for (timeout in [-2, -0.5, -1.5, Math.NEGATIVE_INFINITY])
			{
				try
				{
					condition.wait(timeout);
					Assert.fail();
				}
				catch (e:ArgumentError)
				{
					// The message lacks the value in AIR too
					Assert.equals("Error #1515: Invalid condition timeout value: .", (e : Error).message);
					Assert.equals(1515, e.errorID);
				}
			}
		}

		condition.mutex.unlock();
	}

	public function testWaitTimeUp():Void
	{
		var mutex = new Mutex();
		var condition = new Condition(mutex);
		mutex.lock();
		mutex.lock();
		mutex.lock();

		Assert.isTrue(condition.wait(0));
		Assert.isTrue(condition.wait(0.5));

		var start = Timer.stamp();
		Assert.isTrue(condition.wait(100));
		var time = Timer.stamp() - start;
		Assert.isTrue(time > 0.08 && time < 5, "waited " + time);

		// It has it locked as many times as before
		for (i in 0...3)
		{
			mutex.unlock();
		}

		assertIllegal(1514, "unlock() with no preceding matching lock().", mutex.unlock);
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
	#else
	public function testIsNotSupported():Void
	{
		Assert.isFalse(Condition.isSupported);

		try
		{
			new Condition(null);
			Assert.fail();
		}
		catch (e:Error)
		{
			Assert.equals("Error #1519: Condition cannot be initialized.", e.message);
			Assert.equals(1519, e.errorID);
		}
	}
	#end

	#if target.threaded
	private var condition:Condition;
	private var done:Lock;
	private var log:Array<String>;
	private var mutex:Mutex;

	public function setup():Void
	{
		mutex = new Mutex();
		condition = new Condition(mutex);
		done = new Lock();
		log = [];
	}

	// Starts a thread that waits for the condition, and returns when it does
	private function startWaiting(name:String, timeout:Float = -1, lockCount:Int = 1):Void
	{
		var waiting = condition.__requests.length;

		Thread.create(function()
		{
			for (i in 0...lockCount)
			{
				mutex.lock();
			}

			log.push(name + " " + condition.wait(timeout));

			for (i in 0...lockCount)
			{
				mutex.unlock();
			}

			// One too many
			try
			{
				mutex.unlock();
				log.push(name + " unlocked again");
			}
			catch (e:Dynamic) {}

			done.release();
		});

		ThreadTools.waitUntil(function() return condition.__requests.length > waiting);
	}

	private function assertLog(expected:String, threads:Int):Void
	{
		for (i in 0...threads)
		{
			Assert.isTrue(done.wait(5));
		}

		Assert.equals(expected, log.join(","));
	}

	public function testNotify():Void
	{
		startWaiting("A");
		startWaiting("B");

		mutex.lock();
		condition.notify();
		log.push("main");
		mutex.unlock();
		assertLog("main,A false", 1);

		mutex.lock();
		condition.notify();
		mutex.unlock();
		assertLog("main,A false,B false", 1);
	}

	public function testNotifyAll():Void
	{
		startWaiting("A");
		startWaiting("B");
		startWaiting("C");

		mutex.lock();
		condition.notifyAll();

		Thread.create(function()
		{
			mutex.lock();
			log.push("D");
			mutex.unlock();
			done.release();
		});
		ThreadTools.waitUntil(function() return mutex.__requests.length == 4);

		log.push("main");
		mutex.unlock();

		assertLog("main,A false,B false,C false,D", 4);
	}

	public function testNotifyWhileAnotherOwns():Void
	{
		var owned = new Lock();
		var goOn = new Lock();

		Thread.create(function()
		{
			mutex.lock();
			owned.release();
			goOn.wait(5);
			mutex.unlock();
			done.release();
		});

		Assert.isTrue(owned.wait(5));
		assertIllegal(1516, "Condition cannot notify if associated mutex is not owned.", condition.notify);
		assertIllegal(1517, "Condition cannot notifyAll if associated mutex is not owned.", condition.notifyAll);
		assertIllegal(1518, "Condition cannot wait if associated mutex is not owned.", function() condition.wait());
		goOn.release();
		assertLog("", 1);
	}

	public function testWaitGivesUpAllLocks():Void
	{
		startWaiting("A", -1, 3);

		// Though it has locked it three times
		Assert.isTrue(mutex.tryLock());
		condition.notify();
		Assert.isFalse(mutex.tryLock());
		mutex.unlock();

		assertLog("A false", 1);
	}

	public function testWaitHandsMutexOn():Void
	{
		mutex.lock();

		Thread.create(function()
		{
			mutex.lock();
			log.push("A");
			condition.notify();
			mutex.unlock();
			done.release();
		});
		ThreadTools.waitUntil(function() return mutex.__requests.length == 1);

		log.push("main " + condition.wait(5000));
		mutex.unlock();
		assertLog("A,main false", 1);
	}

	public function testWaitNotifiedBeforeTimeIsUp():Void
	{
		startWaiting("A", 500);

		mutex.lock();
		condition.notify();
		// It goes on only when it owns the mutex, long after its time
		Sys.sleep(0.6);
		log.push("main");
		mutex.unlock();

		assertLog("main,A false", 1);
	}

	public function testWaitTimeUpWhileAnotherOwns():Void
	{
		startWaiting("A", 20);
		mutex.lock();
		ThreadTools.waitUntil(function() return mutex.__requests.length == 1);
		startWaitingLater("B");

		// Too late for A, and B does not wait for the condition yet
		condition.notify();
		log.push("main");
		mutex.unlock();
		assertLog("main,A true", 1);

		ThreadTools.waitUntil(function() return condition.__requests.length == 1);
		mutex.lock();
		condition.notify();
		mutex.unlock();
		assertLog("main,A true,B false", 1);
	}

	private function startWaitingLater(name:String):Void
	{
		var waiting = mutex.__requests.length;

		Thread.create(function()
		{
			mutex.lock();
			log.push(name + " " + condition.wait());
			mutex.unlock();
			done.release();
		});

		ThreadTools.waitUntil(function() return mutex.__requests.length > waiting);
	}

	public function testWaitWithoutLimit():Void
	{
		var timeouts:Array<Float> = [-1, Math.NaN, Math.POSITIVE_INFINITY, 3000000000.0, 2147483647];

		for (timeout in timeouts)
		{
			startWaiting("A", timeout);
			Sys.sleep(0.02);
			mutex.lock();
			Assert.equals(1, condition.__requests.length);
			condition.notify();
			mutex.unlock();
			assertLog("A false", 1);
			log = [];
		}
	}
	#end
}

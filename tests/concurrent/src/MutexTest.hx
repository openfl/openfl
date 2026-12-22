package;

import openfl.concurrent.Mutex;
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
@:access(openfl.concurrent.Mutex)
class MutexTest extends Test
{
	#if (flash || (haxe4 && sys))
	public function testIsSupported():Void
	{
		Assert.isTrue(Mutex.isSupported);
	}

	public function testLockAgain():Void
	{
		var mutex = new Mutex();
		mutex.lock();
		mutex.lock();
		Assert.isTrue(mutex.tryLock());

		for (i in 0...3)
		{
			mutex.unlock();
		}

		assertNotOwned(mutex);
	}

	public function testTryLock():Void
	{
		var mutex = new Mutex();
		Assert.isTrue(mutex.tryLock());
		mutex.unlock();
		assertNotOwned(mutex);
	}

	public function testUnlockNew():Void
	{
		assertNotOwned(new Mutex());
	}

	private function assertNotOwned(mutex:Mutex):Void
	{
		try
		{
			mutex.unlock();
			Assert.fail();
		}
		catch (e:IllegalOperationError)
		{
			Assert.equals("Error #1514: unlock() with no preceding matching lock().", (e : Error).message);
			Assert.equals(1514, e.errorID);
		}
	}
	#else
	public function testIsNotSupported():Void
	{
		Assert.isFalse(Mutex.isSupported);

		try
		{
			new Mutex();
			Assert.fail();
		}
		catch (e:Error)
		{
			Assert.equals("Error #1520: Mutex cannot be initialized.", e.message);
			Assert.equals(1520, e.errorID);
		}
	}
	#end

	#if target.threaded
	public function testLockWaitsInOrder():Void
	{
		var mutex = new Mutex();
		var log:Array<String> = [];
		var done = new Lock();
		mutex.lock();
		mutex.lock();

		for (name in ["A", "B", "C"])
		{
			var waiting = mutex.__requests.length;

			Thread.create(function()
			{
				mutex.lock();
				log.push(name);
				Sys.sleep(0.01);
				log.push(name);
				mutex.unlock();
				done.release();
			});

			ThreadTools.waitUntil(function() return mutex.__requests.length > waiting);
		}

		mutex.unlock();
		log.push("main");
		Sys.sleep(0.01);
		log.push("main");
		mutex.unlock();

		for (i in 0...3)
		{
			Assert.isTrue(done.wait(5));
		}

		Assert.equals("main,main,A,A,B,B,C,C", log.join(","));
		// Nobody has it now
		Assert.isTrue(mutex.tryLock());
		mutex.unlock();
		assertNotOwned(mutex);
	}

	public function testOneThreadAtATime():Void
	{
		var mutex = new Mutex();
		var done = new Lock();
		var total = 0;

		for (i in 0...4)
		{
			Thread.create(function()
			{
				for (j in 0...1000)
				{
					mutex.lock();
					var before = total;
					if (j % 100 == 0) Sys.sleep(0.001);
					total = before + 1;
					mutex.unlock();
				}

				done.release();
			});
		}

		for (i in 0...4)
		{
			Assert.isTrue(done.wait(20));
		}

		Assert.equals(4000, total);
	}

	public function testOtherThreadOwns():Void
	{
		var mutex = new Mutex();
		var owned = new Lock();
		var goOn = new Lock();
		var done = new Lock();

		Thread.create(function()
		{
			mutex.lock();
			mutex.lock();
			owned.release();
			goOn.wait(5);
			mutex.unlock();
			owned.release();
			goOn.wait(5);
			mutex.unlock();
			done.release();
		});

		Assert.isTrue(owned.wait(5));
		Assert.isFalse(mutex.tryLock());
		assertNotOwned(mutex);

		goOn.release();
		Assert.isTrue(owned.wait(5));
		// It has locked it twice, and unlocked it once
		Assert.isFalse(mutex.tryLock());
		assertNotOwned(mutex);

		goOn.release();
		Assert.isTrue(done.wait(5));
		Assert.isTrue(mutex.tryLock());
		mutex.unlock();
	}

	public function testTryLockWhileAnotherWaits():Void
	{
		var mutex = new Mutex();
		var done = new Lock();
		mutex.lock();

		Thread.create(function()
		{
			mutex.lock();
			mutex.unlock();
			done.release();
		});

		ThreadTools.waitUntil(function() return mutex.__requests.length == 1);

		// Not even for the owner
		Assert.isFalse(mutex.tryLock());
		mutex.lock();
		mutex.unlock();
		mutex.unlock();
		Assert.isTrue(done.wait(5));
		assertNotOwned(mutex);
	}
	#end
}

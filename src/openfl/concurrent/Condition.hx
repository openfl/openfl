package openfl.concurrent;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
#if target.threaded
import openfl.concurrent.Mutex.MutexRequest;
import sys.thread.Thread;
#end

/**
	The Condition class lets a thread that owns a Mutex wait until another
	thread tells it that something has happened, such as that there is new data
	to work on.

	A thread that finds nothing to do calls `wait()`, which gives up ownership
	of the mutex and pauses the thread. Another thread then locks the mutex,
	changes what is shared, calls `notify()` or `notifyAll()`, and unlocks the
	mutex. The first thread now owns the mutex again, and goes on after its call
	of `wait()`.

	```haxe
	var condition = new Condition(new Mutex());
	var tasks = [];

	sys.thread.Thread.create(function()
	{
		condition.mutex.lock();
		while (tasks.length == 0) condition.wait();
		trace("got " + tasks.shift());
		condition.mutex.unlock();
	});

	condition.mutex.lock();
	tasks.push("a task");
	condition.notify();
	condition.mutex.unlock();
	```

	In Flash Player and Adobe AIR, it is workers that share a condition. On
	OpenFL's targets it is the threads that a program starts itself, as for a
	Mutex.

	_OpenFL target support:_ This feature is supported on all native targets
	with Haxe 4 or newer. It is not supported on HTML5, which has no threads.
	`Condition.isSupported` says whether it is.

	@see `openfl.concurrent.Mutex`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.concurrent.Mutex)
@:final class Condition
{
	/**
		Whether the Condition class is supported on the current platform. Where
		it is not, `new Condition()` throws an error.
	**/
	public static var isSupported(default, never):Bool = #if target.threaded true #else false #end;

	/**
		The mutex that a thread must own to call the methods of this object.
	**/
	public var mutex(default, null):Mutex;

	#if target.threaded
	// The threads that wait to be notified, the one that has waited longest first
	@:noCompletion private var __requests:List<MutexRequest>;
	#end

	/**
		Creates a new Condition object.

		@param mutex The mutex that a thread must own to wait for the condition
					 or to notify others of it. Several conditions may use the
					 same mutex.
		@throws Error         Conditions are not supported on the current
							  platform.
		@throws ArgumentError The mutex is `null`.
	**/
	public function new(mutex:Mutex)
	{
		#if target.threaded
		if (mutex == null)
		{
			throw new ArgumentError("Error #2007: Parameter mutex must be non-null.", 2007);
		}

		this.mutex = mutex;
		__requests = new List();
		#else
		throw new Error("Error #1519: Condition cannot be initialized.", 1519);
		#end
	}

	/**
		Lets the thread that has waited for this condition longest go on, if
		there is one. It does once it owns the mutex again, so the current
		thread must unlock the mutex, or call `wait()`, after this call.

		@throws IllegalOperationError The current thread does not own the
									  mutex.
	**/
	public function notify():Void
	{
		#if target.threaded
		if (!__notify(1))
		{
			throw new IllegalOperationError("Error #1516: Condition cannot notify if associated mutex is not owned.", 1516);
		}
		#end
	}

	/**
		Lets all threads that wait for this condition go on. Each does once it
		owns the mutex again, one after the other, in the order in which they
		called `wait()`. The current thread must unlock the mutex, or call
		`wait()`, after this call.

		@throws IllegalOperationError The current thread does not own the
									  mutex.
	**/
	public function notifyAll():Void
	{
		#if target.threaded
		if (!__notify(__requests.length))
		{
			throw new IllegalOperationError("Error #1517: Condition cannot notifyAll if associated mutex is not owned.", 1517);
		}
		#end
	}

	/**
		Gives up ownership of the mutex, however many times the current thread
		has locked it, and pauses the thread until another one calls `notify()`
		or `notifyAll()`, or the time is up. When this method returns, the
		thread owns the mutex again, locked as many times as before.

		@param timeout The longest time to wait to be notified, in
					   milliseconds. With -1, the default, there is no limit.
					   Owning the mutex again may take longer.
		@return `true` if the time was up before the thread was notified, and
				`false` if it was notified.
		@throws ArgumentError         The time is negative, but not -1.
		@throws IllegalOperationError The current thread does not own the
									  mutex.
	**/
	public function wait(timeout:Float = -1):Bool
	{
		#if target.threaded
		if (timeout < 0 && timeout != -1)
		{
			// AIR leaves the value out of the message too
			throw new ArgumentError("Error #1515: Invalid condition timeout value: .", 1515);
		}

		mutex.__guard.acquire();

		if (mutex.__owner != Thread.current())
		{
			mutex.__guard.release();
			throw new IllegalOperationError("Error #1518: Condition cannot wait if associated mutex is not owned.", 1518);
		}

		var request = new MutexRequest(mutex.__owner, mutex.__lockCount);
		__requests.add(request);
		mutex.__passOn();
		mutex.__guard.release();

		// As in AIR, there is no limit either if the time is NaN, or takes more than 31 bits
		if (!(timeout >= 0 && timeout <= 0x7FFFFFFF))
		{
			request.lock.wait();
			return false;
		}

		if (request.lock.wait(timeout / 1000)) return false;

		mutex.__guard.acquire();

		// Another thread may have notified this one, and still own the mutex
		var isTimeUp = __requests.remove(request);

		if (isTimeUp)
		{
			mutex.__requests.add(request);

			if (mutex.__owner == null) mutex.__passOn();
		}

		mutex.__guard.release();
		request.lock.wait();

		return isTimeUp;
		#else
		return false;
		#end
	}

	#if target.threaded
	// Returns false, and does nothing, if the current thread does not own the mutex
	@:noCompletion private function __notify(count:Int):Bool
	{
		mutex.__guard.acquire();

		var isOwned = mutex.__owner == Thread.current();

		while (isOwned && count > 0 && __requests.length > 0)
		{
			// The current thread owns the mutex, so from here on they wait for that
			mutex.__requests.add(__requests.pop());
			count--;
		}

		mutex.__guard.release();

		return isOwned;
	}
	#end
}
#else
typedef Condition = flash.concurrent.Condition;
#end

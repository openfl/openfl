package openfl.concurrent;

#if !flash
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
#if target.threaded
import sys.thread.Lock;
import sys.thread.Mutex as ThreadMutex;
import sys.thread.Thread;
#end

/**
	The Mutex class (short for "mutual exclusion") makes sure that only one
	thread at a time works with something that several threads share, such as a
	ByteArray.

	At any time at most one thread owns a mutex. A thread calls `lock()` or
	`tryLock()` to own it, works with what is shared, and then calls `unlock()`.
	As long as every thread does so, no two of them can get in each other's way.

	```haxe
	var mutex = new Mutex();
	var total = 0;

	sys.thread.Thread.create(function()
	{
		mutex.lock();
		total++;
		mutex.unlock();
	});
	```

	In Flash Player and Adobe AIR, it is workers that share a mutex. OpenFL's
	targets have no workers (see `openfl.system.Worker`), so on them a mutex is
	for the threads that a program starts itself, with `sys.thread.Thread` for
	example.

	_OpenFL target support:_ This feature is supported on all native targets
	with Haxe 4 or newer. It is not supported on HTML5, which has no threads.
	`Mutex.isSupported` says whether it is.

	@see `openfl.concurrent.Condition`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Mutex
{
	/**
		Whether the Mutex class is supported on the current platform. Where it
		is not, `new Mutex()` throws an error.
	**/
	public static var isSupported(default, never):Bool = #if target.threaded true #else false #end;

	#if target.threaded
	// Held only for as long as it takes to read or change the fields below, and those of a Condition
	@:noCompletion private var __guard:ThreadMutex;
	@:noCompletion private var __lockCount:Int;
	@:noCompletion private var __owner:Null<Thread>;
	// The threads that wait for this mutex, the one that has waited longest first. None waits when it has no owner.
	@:noCompletion private var __requests:List<MutexRequest>;
	#end

	/**
		Creates a new Mutex object, which no thread owns.

		@throws Error Mutexes are not supported on the current platform.
	**/
	public function new()
	{
		#if target.threaded
		__guard = new ThreadMutex();
		__lockCount = 0;
		__owner = null;
		__requests = new List();
		#else
		throw new Error("Error #1520: Mutex cannot be initialized.", 1520);
		#end
	}

	/**
		Waits until no other thread owns this mutex, and then takes ownership
		of it. Threads that wait get it in the order in which they called this
		method.

		A thread that owns the mutex already may lock it again, and goes on at
		once. It must call `unlock()` as many times as it locked the mutex
		before another thread can own it.
	**/
	public function lock():Void
	{
		#if target.threaded
		var thread = Thread.current();

		__guard.acquire();

		if (__owner == null || __owner == thread)
		{
			__owner = thread;
			__lockCount++;
			__guard.release();
			return;
		}

		var request = new MutexRequest(thread, 1);
		__requests.add(request);
		__guard.release();

		request.lock.wait();
		#end
	}

	/**
		Takes ownership of this mutex if that is possible without waiting. It
		is not while another thread owns the mutex, or while one waits for it.

		@return Whether the mutex was locked. If it was, `unlock()` must be
				called for it as it must for `lock()`.
	**/
	public function tryLock():Bool
	{
		#if target.threaded
		var thread = Thread.current();

		__guard.acquire();

		// As in AIR, one that waits goes before even the owner
		var isAvailable = __requests.length == 0 && (__owner == null || __owner == thread);

		if (isAvailable)
		{
			__owner = thread;
			__lockCount++;
		}

		__guard.release();

		return isAvailable;
		#else
		return false;
		#end
	}

	/**
		Gives up ownership of this mutex, once it has been called as many times
		as the thread has locked the mutex. The thread that has waited longest
		for the mutex then owns it.

		@throws IllegalOperationError The current thread does not own the
									  mutex.
	**/
	public function unlock():Void
	{
		#if target.threaded
		__guard.acquire();

		var isOwned = __owner == Thread.current();

		if (isOwned)
		{
			__lockCount--;

			if (__lockCount == 0) __passOn();
		}

		__guard.release();

		if (!isOwned)
		{
			throw new IllegalOperationError("Error #1514: unlock() with no preceding matching lock().", 1514);
		}
		#end
	}

	#if target.threaded
	// Hands this mutex to the thread that has waited longest, if there is one. The caller holds the guard.
	@:noCompletion private function __passOn():Void
	{
		var request = __requests.pop();

		if (request == null)
		{
			__owner = null;
			__lockCount = 0;
			return;
		}

		__owner = request.thread;
		__lockCount = request.lockCount;
		request.lock.release();
	}
	#end
}

#if target.threaded
/**
	A thread that waits for a Mutex, or for a Condition and then for its Mutex.
**/
@:dox(hide) @:noCompletion class MutexRequest
{
	// Released when the thread owns the mutex
	public var lock:Lock;
	// How many times the thread has the mutex locked once it owns it
	public var lockCount:Int;
	public var thread:Thread;

	public function new(thread:Thread, lockCount:Int)
	{
		this.thread = thread;
		this.lockCount = lockCount;
		lock = new Lock();
	}
}
#end
#else
typedef Mutex = flash.concurrent.Mutex;
#end

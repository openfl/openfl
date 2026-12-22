package openfl.system;

#if !flash
import openfl.concurrent.Condition;
import openfl.concurrent.Mutex;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;

/**
	A Worker object stands for a worker: a program of its own that runs at the
	same time as the others of the same application.

	The worker that runs the application's own code is the _primordial_ worker.
	`Worker.current` is the worker whose code calls it. A program cannot create
	a Worker object with `new`; where workers are supported,
	`WorkerDomain.createWorker()` does.

	_OpenFL target support:_ Other workers than the primordial one are supported
	by the Flash and AIR targets only. There a worker is made from the bytes of
	a SWF file and has its own copy of every class and static variable, which
	other targets cannot give it. On them `Worker.isSupported` is `false`, and
	`Worker.current` is the only worker, as in Adobe AIR on devices that do not
	support workers. Its shared properties, and message channels from it to
	itself, work.

	To do work beside the main thread on native targets, use
	`sys.thread.Thread` with `openfl.concurrent.Mutex` and
	`openfl.concurrent.Condition`, or Lime's `lime.system.ThreadPool`. The
	methods of this class are for the main thread only.

	@event workerState Dispatched when the state of a worker changes. That of
					   the primordial worker never does.

	@see `openfl.system.MessageChannel`
	@see `openfl.system.WorkerDomain`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.system.MessageChannel)
@:final class Worker extends EventDispatcher
{
	/**
		The worker that runs the code which reads this property.
	**/
	public static var current(default, null):Worker = new Worker();

	/**
		Whether workers other than the primordial one are supported on the
		current platform.
	**/
	public static var isSupported(default, never):Bool = false;

	/**
		Whether this is the worker that runs the application's own code.
	**/
	public var isPrimordial(default, null):Bool;

	/**
		Whether the worker is new, runs, or was terminated. The value is one of
		those that WorkerState provides.
	**/
	public var state(default, null):WorkerState;

	@:noCompletion private var __sharedProperties:Map<String, Void->Dynamic>;

	@:noCompletion private function new()
	{
		super();

		isPrimordial = true;
		state = WorkerState.RUNNING;
		__sharedProperties = new Map();
	}

	/**
		Creates a channel that takes messages from this worker to another one,
		or to this worker itself.

		@param receiver The worker that receives the messages.
		@return The new channel.
		@throws TypeError The receiver is `null`.
	**/
	public function createMessageChannel(receiver:Worker):MessageChannel
	{
		if (receiver == null)
		{
			throw new TypeError("Error #2007: Parameter receiver must be non-null.", 2007);
		}

		return new MessageChannel();
	}

	/**
		Gets a value that `setSharedProperty()` has set.

		@param key The name of the property.
		@return A new copy of the value, or the object itself if it is one that
				`setSharedProperty()` does not copy. `null` if there is no
				value with that name.
	**/
	public function getSharedProperty(key:String):Dynamic
	{
		var getValue = __sharedProperties.get(__getKey(key));
		return getValue != null ? getValue() : null;
	}

	/**
		Sets a value that the code of every worker can get from this worker with
		`getSharedProperty()`.

		The value is copied, as `ByteArray.writeObject()` and `readObject()` do
		with AMF3, so a later change to it does not change the shared property.
		These are not copied, but shared:

		* ByteArray objects
		* Condition objects
		* MessageChannel objects
		* Mutex objects
		* Worker objects

		@param key   The name of the property.
		@param value The value, or `null` to take the property away.
	**/
	public function setSharedProperty(key:String, value:Dynamic):Void
	{
		__sharedProperties.set(__getKey(key), __share(value));
	}

	/**
		Starts a worker that `WorkerDomain.createWorker()` has created.

		@throws IllegalOperationError The worker runs already, as the primordial
									  worker always does.
	**/
	public function start():Void
	{
		throw new IllegalOperationError("Error #1511: Worker is already started.", 1511);
	}

	/**
		Stops a worker other than the primordial one.

		@return Whether the worker was stopped by this call.
		@throws IllegalOperationError This is the primordial worker.
	**/
	public function terminate():Bool
	{
		throw new IllegalOperationError("Error #3732: Worker.terminate is only available for background workers.", 3732);
	}

	// AIR takes null for an empty name
	@:noCompletion private static function __getKey(key:String):String
	{
		return key != null ? key : "";
	}

	// Takes a value as it is now, and returns a function that gives what the other end gets of it
	@:noCompletion private static function __share(value:Dynamic):Void->Dynamic
	{
		if (value == null || (value is Bool) || (value is Float) || (value is String) || (value is ByteArrayData) || (value is Condition)
			|| (value is MessageChannel) || (value is Mutex) || (value is Worker))
		{
			return function() return value;
		}

		var bytes = new ByteArray();
		bytes.objectEncoding = ObjectEncoding.AMF3;
		bytes.writeObject(value);

		return function():Dynamic
		{
			bytes.position = 0;
			return bytes.readObject();
		}
	}
}
#else
typedef Worker = flash.system.Worker;
#end

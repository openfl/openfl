package openfl.system;

#if !flash
/**
	The WorkerState class provides values for the `state` property of a Worker
	object.

	@see `openfl.system.Worker.state`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract WorkerState(String) from String to String
{
	/**
		The worker has been created, but none of its code has run yet.
	**/
	public var NEW = "new";

	/**
		The worker runs.
	**/
	public var RUNNING = "running";

	/**
		The worker has been stopped by a call of `Worker.terminate()`.
	**/
	public var TERMINATED = "terminated";
}
#else
typedef WorkerState = flash.system.WorkerState;
#end

package openfl.system;

#if !flash
import openfl.utils.ByteArray;

/**
	The WorkerDomain class creates workers, and knows those that run.

	A program cannot create a WorkerDomain object. The only one is
	`WorkerDomain.current`.

	_OpenFL target support:_ This feature is supported by the Flash and AIR
	targets only. There a worker is made from the bytes of a SWF file and has
	its own copy of every class and static variable, which other targets cannot
	give it. On them `WorkerDomain.isSupported` is `false`, and the methods
	return `null`, as they do in Adobe AIR on devices that do not support
	workers.

	@see `openfl.system.Worker`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class WorkerDomain
{
	/**
		The WorkerDomain object of the program.
	**/
	public static var current(default, null):WorkerDomain = new WorkerDomain();

	/**
		Whether workers can be created on the current platform.
	**/
	public static var isSupported(default, never):Bool = false;

	@:noCompletion private function new() {}

	/**
		Creates a new worker from the bytes of a SWF file. The worker runs once
		its `start()` method has been called.

		@param swf               The bytes of a SWF file.
		@param giveAppPrivileges Whether the worker may use what only an AIR
								 application may use.
		@return The new worker, or `null` if workers are not supported.
		@throws TypeError Workers are supported, and `swf` is `null`.
	**/
	public function createWorker(swf:ByteArray, giveAppPrivileges:Bool = false):Worker
	{
		return null;
	}

	/**
		Lists the workers that run.

		@return A new Vector with a Worker object for each worker whose state is
				`WorkerState.RUNNING`, or `null` if workers are not supported.
	**/
	public function listWorkers():Vector<Worker>
	{
		return null;
	}
}
#else
typedef WorkerDomain = flash.system.WorkerDomain;
#end

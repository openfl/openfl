package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))
#if (cpp || neko)
#if haxe4
import sys.thread.Deque;
import sys.thread.Thread;
#elseif cpp
import cpp.vm.Deque;
import cpp.vm.Thread;
#else
import neko.vm.Deque;
import neko.vm.Thread;
#end
#end

/**
	The thread of a connection opened by `SQLConnection.openAsync()`. It does the
	tasks one after the other, and hands each back for the main thread.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLWorker
{
	#if (cpp || neko)
	private var __database:SQLDatabase;
	private var __finished:Deque<SQLTask>;
	private var __waiting:Deque<SQLTask>;
	#end

	public function new(database:SQLDatabase)
	{
		#if (cpp || neko)
		__database = database;
		__finished = new Deque();
		__waiting = new Deque();
		Thread.create(__runTasks);
		#end
	}

	public function add(task:SQLTask):Void
	{
		#if (cpp || neko)
		__waiting.add(task);
		#end
	}

	/**
		The next task that is done, or `null` if there is none yet.
	**/
	public function getFinished():SQLTask
	{
		#if (cpp || neko)
		return __finished.pop(false);
		#else
		return null;
		#end
	}

	/**
		Ends the thread after the tasks that it has.
	**/
	public function stop():Void
	{
		add(null);
	}

	#if (cpp || neko)
	private function __runTasks():Void
	{
		while (true)
		{
			var task = __waiting.pop(true);
			if (task == null) return;
			task.run(__database);
			__finished.add(task);
		}
	}
	#end
}
#end

package openfl.data._internal;

#if !flash
import openfl.errors.SQLError;

/**
	One operation of a connection: the work, which may be done on another
	thread, and what the main thread does with its result.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLTask
{
	public var error(default, null):SQLError;

	/**
		The state of the database when the work was done.
	**/
	public var isInTransaction(default, null):Bool;

	public var isLocked(default, null):Bool;
	public var lastInsertRowID(default, null):Float;
	public var operation(default, null):String;
	public var result(default, null):Dynamic;
	public var totalChanges(default, null):Float;

	public var fail(default, null):SQLError->Void;
	public var succeed(default, null):Dynamic->Void;

	private var __work:Void->Dynamic;

	public function new(operation:String, work:Void->Dynamic, succeed:Dynamic->Void, fail:SQLError->Void)
	{
		this.operation = operation;
		__work = work;
		this.succeed = succeed;
		this.fail = fail;
	}

	public function run(database:SQLDatabase):Void
	{
		try
		{
			result = __work();
		}
		catch (e:SQLFailure)
		{
			error = e.toError(operation);
		}
		isInTransaction = database.isInTransaction;
		isLocked = database.isLocked;
		lastInsertRowID = database.lastInsertRowID;
		totalChanges = database.totalChanges;
	}
}
#end

package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	One execution of a statement: what it gave, and where its next rows are.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLCursor
{
	/**
		The rows that the statement changed.
	**/
	public var changes:Array<SQLChange>;

	public var columnCount:Int;
	public var columns:Array<SQLResultColumn>;

	/**
		The error that came when the rest of the rows were read for another
		statement, or `null`.
	**/
	public var failure:SQLFailure;

	/**
		Whether the application has cancelled the statement. Set by the main
		thread while another one may read the rows.
	**/
	public var isCancelled:Bool;

	public var isComplete:Bool;
	public var lastInsertRowID:Float;

	/**
		The result of `sys.db`, or `null` when all of its rows are read.
	**/
	public var results:Dynamic;

	/**
		The rows of the last call.
	**/
	public var rows:Array<Array<Dynamic>>;

	public var rowsAffected:Float;

	/**
		The rows that had to be read before they were asked for.
	**/
	public var unread:Array<Array<Dynamic>>;

	/**
		Whether the rows are those of a table, which is locked until they are
		all read.
	**/
	public var usesTable:Bool;

	private var __hasFailed:Bool;

	public function new()
	{
		changes = [];
		columnCount = 0;
		columns = [];
		isCancelled = false;
		isComplete = true;
		lastInsertRowID = 0;
		rows = [];
		rowsAffected = 0;
		unread = [];
		__hasFailed = false;
	}

	/**
		Throws the error for a statement that was cancelled. As in AIR, only
		the first call that was waiting is said to be aborted.
	**/
	public function check():Void
	{
		if (!isCancelled) return;
		var errorID = __hasFailed ? 3133 : 3118;
		__hasFailed = true;
		throw SQLFailure.createPlain(errorID);
	}

	/**
		What the last call gave, apart from the cursor, which the next one may
		change before the main thread has seen it.
	**/
	public function takeResult():SQLCursorResult
	{
		var result = {
			changes: changes,
			isComplete: isComplete,
			lastInsertRowID: lastInsertRowID,
			rows: rows,
			rowsAffected: rowsAffected
		};
		changes = [];
		return result;
	}
}

@:noCompletion typedef SQLCursorResult =
{
	var changes:Array<SQLChange>;
	var isComplete:Bool;
	var lastInsertRowID:Float;
	var rows:Array<Array<Dynamic>>;
	var rowsAffected:Float;
}

@:noCompletion typedef SQLChange =
{
	var kind:String;
	var table:String;
	var rowID:Float;
}

/**
	A column of the rows that a statement gives. `isRaw` is for a cast to
	`ByteArray`, which gives a blob's bytes and not what they stand for.
**/
@:noCompletion typedef SQLResultColumn =
{
	var name:String;
	var affinity:Int;
	var isRaw:Bool;
}
#end

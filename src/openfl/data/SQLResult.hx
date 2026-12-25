package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLResult object holds what a SQL statement gave: the rows of a `SELECT`
	statement, or what an `INSERT`, `UPDATE` or `DELETE` statement changed. It is
	returned by `SQLStatement.getResult()`, or passed to the Responder object
	that was given to `SQLStatement.execute()` or `SQLStatement.next()`.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLResult
{
	/**
		Whether the statement is done. It is `false` when a call of
		`SQLStatement.execute()` or `SQLStatement.next()` asked for a number
		of rows and got as many: there may be more, which `next()` gives.
	**/
	public var complete(default, null):Bool;

	/**
		The rows of a `SELECT` statement, or `null` if there are none. Each is
		an object with a property for each column of the statement, or an
		instance of the class in `SQLStatement.itemClass`.
	**/
	public var data(default, null):Array<Dynamic>;

	/**
		The row id of the last row that an `INSERT` statement added, or 0
		for another statement. The row id is the value of the table's `INTEGER
		PRIMARY KEY` column, if it has one.
	**/
	public var lastInsertRowID(default, null):Float;

	/**
		How many rows an `INSERT`, `UPDATE` or `DELETE` statement changed
		itself, without those changed by a trigger, or 0 for another statement.
	**/
	public var rowsAffected(default, null):Float;

	/**
		Creates a SQLResult object. An application has no need to: the objects
		are created by the SQLStatement class.

		@param data         The rows of the result.
		@param rowsAffected How many rows the statement changed.
		@param complete     Whether the statement is done.
		@param rowID        The row id of the last row that was added.
	**/
	public function new(data:Array<Dynamic> = null, rowsAffected:Float = 0, complete:Bool = true, rowID:Float = 0)
	{
		this.data = data;
		this.rowsAffected = rowsAffected;
		this.complete = complete;
		lastInsertRowID = rowID;
	}
}
#else
#if air
typedef SQLResult = flash.data.SQLResult;
#end
#end

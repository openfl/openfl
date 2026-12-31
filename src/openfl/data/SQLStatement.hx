package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.data._internal.SQLCursor;
import openfl.data._internal.SQLDatabase;
import openfl.data._internal.SQLValue;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.ReferenceError;
import openfl.errors.SQLError;
import openfl.errors.SQLErrorOperation;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.events.SQLEvent;
import openfl.net.Responder;
import openfl.utils.Object;

/**
	A SQLStatement object runs a SQL statement on a database that is open on a
	SQLConnection object.

	The `text` property holds the statement, and `sqlConnection` the connection.
	`execute()` runs it, and `getResult()` returns what it gave. The same object
	can run its statement again, with other values for its parameters.

	Values are not to be written into the text, but given as parameters. A
	parameter is a `?` in the statement, or a name that begins with `:` or `@`.
	Its value is a property of the `parameters` object, under its place, counted
	from 0, or its name with the first character:

	```
	statement.text = "INSERT INTO employees (name, salary) VALUES (:name, :salary)";
	statement.parameters[":name"] = "Smith";
	statement.parameters[":salary"] = 5000;
	statement.execute();
	```

	A statement holds one SQL statement; what follows its semicolon is not run.
	Statements that a method of the SQLConnection class stands for, such as
	`BEGIN` and `ATTACH`, are refused, and so is `PRAGMA`.

	@event error  Dispatched when the statement failed, on a connection that was
				  opened by `SQLConnection.openAsync()`.
	@event result Dispatched when the statement gave a result.

	@see `openfl.data.SQLConnection`
	@see `openfl.data.SQLResult`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.data.SQLConnection)
@:access(openfl.net.Responder)
class SQLStatement extends EventDispatcher
{
	/**
		Whether the statement is not done: its result is not there yet, or
		`next()` can read further rows of it.
	**/
	public var executing(default, null):Bool;

	/**
		The class of the objects in the `data` property of the results, one for
		each row, or `null` for plain objects. Its constructor is called without
		arguments. The class must have a property that can be set for each
		column of the statement.

		In AIR the value for plain objects is the class `Object`, which Haxe
		does not have.
	**/
	public var itemClass:Class<Dynamic>;

	/**
		The values of the statement's parameters. A property's name is the name
		of a parameter with its first character, such as `":name"`, or the place
		of a parameter without a name, counted from 0.
	**/
	public var parameters(default, null):Object;

	/**
		The connection that has the statement's database. Another one is used
		from the next call of `execute()` on.
	**/
	public var sqlConnection:SQLConnection;

	/**
		The SQL statement. The default is an empty string.

		@throws IllegalOperationError The property is changed while the
									  statement is running.
	**/
	public var text(get, set):String;

	@:noCompletion private var __connection:SQLConnection;
	@:noCompletion private var __cursor:SQLCursor;
	@:noCompletion private var __pending:Int;
	@:noCompletion private var __readsTable:Bool;
	@:noCompletion private var __results:Array<SQLResult>;
	@:noCompletion private var __text:String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(SQLStatement.prototype, {
			"text": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_text (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_text (v); }")
			}
		});
	}
	#end

	/**
		Creates a SQLStatement object.
	**/
	public function new()
	{
		super();

		executing = false;
		parameters = {};
		__pending = 0;
		__readsTable = false;
		__results = [];
		__text = "";
	}

	/**
		Aborts the statement. If it waits for its result, it dispatches an
		`error` event, or calls the `status` function of its Responder object.
		Rows that `next()` has not read yet are dropped. A statement that changes
		rows is either aborted before it begins or done to its end.
	**/
	public function cancel():Void
	{
		if (!executing) return;
		var cursor = __cursor;
		var database = __connection.__database;
		cursor.isCancelled = true;
		if (__pending > 0) return;
		__stop();
		__connection.__start(SQLErrorOperation.EXECUTE, function():Dynamic
		{
			database.release(cursor);
			return null;
		}, function(_) {}, function(_) {});
	}

	/**
		Removes all the values of the parameters: `parameters` is a new object
		then.
	**/
	public function clearParameters():Void
	{
		parameters = {};
	}

	/**
		Runs the statement. When it is done, `getResult()` returns its result.

		@param prefetch  How many rows to read at most, or -1 for all. Further
						 rows are read by `next()`; until it has read the last,
						 the statement is not done.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed: `result` with a SQLResult
						 object, which `getResult()` does not return then, and
						 `status` with a SQLError object.
		@throws IllegalOperationError The text is empty, there is no open
									  connection, or the statement is running.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event result Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function execute(prefetch:Int = -1, responder:Responder = null):Void
	{
		if (__text == "") throw new IllegalOperationError("Error #3108: Operation is not permitted when the SQLStatement.text property is not set.", 3108);
		if (sqlConnection == null)
		{
			throw new IllegalOperationError("Error #3109: Operation is not permitted when the SQLStatement.sqlConnection property is not set.", 3109);
		}
		sqlConnection.__check();
		if (executing) throw new IllegalOperationError("Error #3110: Operation cannot be performed while SQLStatement.executing is true.", 3110);

		executing = true;
		__connection = sqlConnection;
		__connection.__statements.push(this);
		var cursor = new SQLCursor();
		__cursor = cursor;
		var values:Array<SQLParameter> = [];
		for (name in Reflect.fields(parameters))
		{
			values.push({name: name, value: SQLValue.fromParameter(Reflect.field(parameters, name))});
		}
		var database = __connection.__database;
		var source = __text;
		var logsChanges = __connection.__hasUpdateListener();
		__fetch(cursor, function() database.execute(cursor, source, values, prefetch, logsChanges), responder);
	}

	/**
		Returns what the statement gave, or `null` if there is nothing. Each
		result is returned once, the newest first.

		@return The result of a call of `execute()` or `next()`.
	**/
	public function getResult():SQLResult
	{
		return __results.pop();
	}

	/**
		Reads further rows of a statement that is not done, which are the next
		result.

		@param prefetch  How many rows to read at most, or -1 for all.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed: `result` with a SQLResult
						 object, which `getResult()` does not return then, and
						 `status` with a SQLError object.
		@throws IllegalOperationError The statement is not running.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event result Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function next(prefetch:Int = -1, responder:Responder = null):Void
	{
		if (!executing) throw new IllegalOperationError("Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.", 3107);
		var cursor = __cursor;
		var database = __connection.__database;
		__fetch(cursor, function() database.fetch(cursor, prefetch), responder);
	}

	/**
		The object for a row, of the class in `itemClass`.
	**/
	@:noCompletion private function __createItem(columns:Array<SQLResultColumn>, row:Array<Dynamic>):Dynamic
	{
		var item:Dynamic = itemClass == null ? {} : Type.createInstance(itemClass, []);
		for (i in 0...columns.length)
		{
			var name = columns[i].name;
			var value = SQLValue.toResult(row[i], columns[i].affinity, columns[i].isRaw);
			if (itemClass == null)
			{
				Reflect.setField(item, name, value);
				continue;
			}
			var fields = Type.getInstanceFields(itemClass);
			if (!Reflect.hasField(item, name) && fields.indexOf(name) == -1 && fields.indexOf("set_" + name) == -1)
			{
				throw new ReferenceError("Error #1056: Cannot create property " + name + " on " + Type.getClassName(itemClass) + ".", 1056);
			}
			Reflect.setProperty(item, name, value);
		}
		return item;
	}

	@:noCompletion private function __fetch(cursor:SQLCursor, work:Void->Void, responder:Responder):Void
	{
		__pending++;
		__connection.__start(SQLErrorOperation.EXECUTE, function():Dynamic
		{
			work();
			return cursor.takeResult();
		}, function(result:SQLCursorResult)
		{
			__pending--;
			if (result.isComplete) __stop();
			else __readsTable = cursor.usesTable;
			var data = result.rows.length == 0 ? null : [for (row in result.rows) __createItem(cursor.columns, row)];
			var sqlResult = new SQLResult(data, result.rowsAffected, result.isComplete, result.lastInsertRowID);
			__connection.__dispatchChanges(result.changes);
			if (responder != null)
			{
				__connection.__call(responder.__result, sqlResult);
				return;
			}
			__results.push(sqlResult);
			dispatchEvent(new SQLEvent(SQLEvent.RESULT));
		}, function(error:SQLError)
		{
			__pending--;
			__stop();
			__connection.__fail(error, responder, this);
		});
	}

	@:noCompletion private function __stop():Void
	{
		executing = false;
		__readsTable = false;
		__connection.__statements.remove(this);
	}

	// Get & Set Methods
	@:noCompletion private function get_text():String
	{
		return __text;
	}

	@:noCompletion private function set_text(value:String):String
	{
		if (value == null) throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		if (executing && value != __text) throw new IllegalOperationError("Error #3106: Property cannot be changed while SQLStatement.executing is true.", 3106);
		return __text = value;
	}
}
#else
#if air
typedef SQLStatement = flash.data.SQLStatement;
#end
#end

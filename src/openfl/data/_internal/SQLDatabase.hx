package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.data._internal.SQLCursor;
import openfl.data._internal.SQLText;
#if sys
import sys.FileSystem;
#end

#if (cpp || neko)
private typedef NativeConnection = sys.db.Connection;
private typedef NativeResultSet = sys.db.ResultSet;
#else
private typedef NativeConnection = Dynamic;
private typedef NativeResultSet = Dynamic;
#end

/**
	A connection of Haxe's `sys.db.Sqlite`, and what AIR's SQLite does and the
	usual one does not. It has no part in events: the SQLConnection class calls
	it on the main thread or on one of its own, never on two at a time.

	`sys.db` runs a text and gives rows, and no more. It has one result at a
	time, no parameters, no list of the columns, and its errors are texts. So
	parameters become literals (`SQLValue`), the columns of a statement are read
	from a temporary view made of it, the rest of a result is read before the
	next request, and errors are told by their text (`SQLFailure`).
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLDatabase
{
	/**
		What begins the name of everything that is put into the temporary
		database, none of which is visible to an application.
	**/
	private static inline var PREFIX:String = "_openfl_";

	private static inline var MAX_CACHED:Int = 200;

	/**
		Calls that always fail, each with a message of its own: the only way
		for a SQL expression to refuse a value. Their last argument is still
		open, for `__convert()` to end it.
	**/
	private static inline var FAIL_FRACTION:String = "abs(-9223372036854775808";

	private static inline var FAIL_TEXT:String = "like('a', 'b', 'xx'";
	private static inline var FAIL_DATE:String = "zeroblob(2999999999";

	public static var isSupported(get, never):Bool;

	/**
		Whether a transaction is open.
	**/
	public var isInTransaction(default, null):Bool;

	/**
		Whether the open transaction has locked the database.
	**/
	public var isLocked(default, null):Bool;

	/**
		Whether SQLite keeps the database file as small as it can be, which is
		fixed when the file is made.
	**/
	public var isAutoCompact(default, null):Bool;

	public var lastInsertRowID(default, null):Float;
	public var pageSize(default, null):Int;
	public var totalChanges(default, null):Float;

	private var __attached:Array<String>;
	private var __canCreate:Bool;
	private var __columnNameStyle:SQLColumnNameStyle;
	private var __connection:NativeConnection;
	private var __cursor:SQLCursor;
	private var __hasBegun:Bool;
	private var __hasLog:Bool;
	private var __isReadOnly:Bool;
	private var __logsChanges:Bool;
	private var __ownChanges:Float;
	private var __queries:Map<String, Array<SQLResultColumn>>;
	private var __queryCount:Int;

	/**
		The statements that have rows left.
	**/
	private var __readers:Array<SQLCursor>;

	/**
		The savepoints, the oldest first. In SQLite each has the name of its
		place here.
	**/
	private var __savepoints:Array<SQLSavepoint>;
	private var __tables:Map<String, Array<SQLTableColumn>>;

	/**
		The number that SQLite gives the schema of each database in a file, which
		another connection can change.
	**/
	private var __versions:Map<String, Int>;

	public function new()
	{
		isInTransaction = false;
		isLocked = false;
		lastInsertRowID = 0;
		pageSize = 0;
		totalChanges = 0;
		__attached = ["main", "temp"];
		__hasBegun = false;
		__hasLog = false;
		__ownChanges = 0;
		__readers = [];
		__savepoints = [];
		__versions = new Map();
		__clearCache();
	}

	/**
		Opens the database file at `path`, or a database in memory if it is
		`null`.
	**/
	public function open(path:String, openMode:SQLMode, autoCompact:Bool, pageSize:Int, hasKey:Bool):Void
	{
		var exists = false;
		var isNew = true;
		#if sys
		if (path != null)
		{
			exists = FileSystem.exists(path);
			if (exists ? FileSystem.isDirectory(path) : openMode != SQLMode.CREATE) throw __getOpenFailure();
			isNew = !exists || FileSystem.stat(path).size == 0;
		}
		#end
		__openFile(path);
		try
		{
			// SQLite opens any file, and reads it only now
			__request("SELECT count(*) AS n FROM sqlite_master");
			if (hasKey)
			{
				throw SQLFailure.create("An encryption key cannot be specified when the database is not encrypted.", 1011, null, 3125);
			}
			__setUp();
			if (isNew)
			{
				__request("PRAGMA page_size = " + pageSize);
				__request("PRAGMA encoding = 'UTF-16le'");
				if (autoCompact) __request("PRAGMA auto_vacuum = 1");
				// AIR makes the file at once, and leaves an empty one as it is
				if (!exists) __request("PRAGMA user_version = 0");
			}
			var row:Dynamic = __request("PRAGMA page_size").next();
			this.pageSize = row.page_size;
			row = __request("PRAGMA auto_vacuum").next();
			isAutoCompact = row.auto_vacuum == 1;
			if (openMode != SQLMode.READ && __addSuffixes("main"))
			{
				// SQLite reads the schema again
				close();
				__openFile(path);
				__setUp();
			}
		}
		catch (e:Dynamic)
		{
			close();
			throw e;
		}
		if (path != null) __versions["main"] = -1;
		__canCreate = openMode == SQLMode.CREATE;
		__isReadOnly = openMode == SQLMode.READ;
		if (__isReadOnly) __request("PRAGMA query_only = 1");
	}

	public function close():Void
	{
		__cursor = null;
		if (__connection != null)
		{
			var connection = __connection;
			__connection = null;
			try
			{
				connection.close();
			}
			catch (e:Dynamic)
			{
				throw SQLFailure.fromMessage(Std.string(e));
			}
		}
	}

	public function attach(name:String, path:String):Void
	{
		if (__attached.indexOf(name.toLowerCase()) != -1)
		{
			throw SQLFailure.create("database '" + name + "' is already in use", 2106, [name], 3125);
		}
		#if sys
		if (path != null && !__canCreate && !FileSystem.exists(path))
		{
			throw SQLFailure.create("unable to open database: '" + path + "'", 2201, [path], 3125);
		}
		#end
		var attach = "ATTACH " + SQLValue.fromString(path == null ? ":memory:" : path) + " AS " + __quote(name);
		__request(attach, 3125);
		if (!__isReadOnly && __addSuffixes(name))
		{
			__request("DETACH " + __quote(name));
			__request(attach, 3125);
		}
		__attached.push(name.toLowerCase());
		if (path != null) __versions[name.toLowerCase()] = -1;
		__clearCache();
	}

	public function detach(name:String):Void
	{
		var index = __attached.indexOf(name.toLowerCase());
		// "temp" is one of the connection's own, of which AIR says so only for "main"
		if (index == 1) throw SQLFailure.create("no such database: '" + name + "'", 2408, [name]);
		__request("DETACH " + __quote(name));
		__attached.splice(index, 1);
		__versions.remove(name.toLowerCase());
		__clearCache();
	}

	public function begin(option:SQLTransactionLockType):Void
	{
		if (isInTransaction) throw SQLFailure.create("cannot start a transaction within a transaction", 2509);
		var locks = option == SQLTransactionLockType.IMMEDIATE || option == SQLTransactionLockType.EXCLUSIVE;
		__request(locks ? "BEGIN " + (option : String).toUpperCase() : "BEGIN");
		isInTransaction = true;
		isLocked = locks;
		__hasBegun = true;
	}

	public function commit():Void
	{
		if (!isInTransaction) throw SQLFailure.create("cannot commit - no transaction is active", 2511);
		__request("COMMIT");
		__endTransaction();
	}

	public function rollback():Void
	{
		if (!isInTransaction) throw SQLFailure.create("cannot rollback - no transaction is active", 2510);
		if (__readers.length > 0)
		{
			throw SQLFailure.create("cannot rollback transaction - SQL statements in progress", 2303, null, 3119);
		}
		__request("ROLLBACK");
		__endTransaction();
		__clearCache();
	}

	/**
		Sets a savepoint. One without a name goes on a stack of its own, as in
		AIR, where the other two methods find it without a name.
	**/
	public function setSavepoint(name:String):Void
	{
		__request("SAVEPOINT " + PREFIX + __savepoints.length);
		__savepoints.push({name: name, isUsed: true});
		isInTransaction = true;
	}

	public function releaseSavepoint(name:String):Void
	{
		var index = __findSavepoint(name);
		__request("RELEASE " + PREFIX + index);
		__savepoints.splice(index, __savepoints.length - index);
		// The first savepoint outside of a transaction began one, which it ends
		if (index == 0 && !__hasBegun) __endTransaction();
	}

	public function rollbackToSavepoint(name:String):Void
	{
		var index = __findSavepoint(name);
		__request("ROLLBACK TO " + PREFIX + index);
		__savepoints.splice(index + 1, __savepoints.length - index - 1);
		__savepoints[index].isUsed = false;
		__clearCache();
	}

	public function analyze(name:String):Void
	{
		__request(name == null || name == "" ? "ANALYZE" : "ANALYZE " + [for (part in name.split(".")) __quote(part)].join("."));
		if (isInTransaction) isLocked = true;
	}

	public function deanalyze():Void
	{
		for (database in __attached)
		{
			// like AIR, it leaves the tables
			for (row in __select("SELECT name FROM " + __getMaster(database) + " WHERE name LIKE 'sqlite_stat%'", 1))
			{
				__request("DELETE FROM " + __quote(database) + "." + __quote(row[0]));
			}
		}
	}

	public function compact():Void
	{
		if (isInTransaction || __readers.length > 0) throw SQLFailure.createPlain(3115);
		__request("VACUUM");
	}

	public function setCacheSize(value:Int):Void
	{
		__request("PRAGMA cache_size = " + value);
	}

	/**
		How `execute()` names the columns; `null` until the application has
		chosen a style.
	**/
	public function setColumnNameStyle(value:SQLColumnNameStyle):Void
	{
		__columnNameStyle = value;
		__clearCache();
	}

	/**
		Runs a statement and reads up to `prefetch` of its rows into `cursor`,
		all of them for -1.
	**/
	public function execute(cursor:SQLCursor, source:String, parameters:Array<SQLParameter>, prefetch:Int, logsChanges:Bool):Void
	{
		cursor.check();
		var text = new SQLText(source);
		text.check();
		__checkSchema();
		var values = __bind(text, parameters);
		try
		{
			if (text.kind == "SELECT" || text.kind == "VALUES")
			{
				cursor.columns = __describe(text);
				cursor.columnCount = cursor.columns.length;
				var replace = __getReplacer(text, values);
				cursor.results = __runText(text, __getReadText(text.render(replace), [for (column in cursor.columns) column.affinity]));
				cursor.isComplete = false;
				cursor.usesTable = text.usesTable();
				__cursor = cursor;
				__readers.push(cursor);
				fetch(cursor, prefetch);
			}
			else
			{
				__change(cursor, text, values, logsChanges);
			}
		}
		catch (e:Dynamic)
		{
			release(cursor);
			__checkTransaction();
			throw e;
		}
		if (isInTransaction && text.usesTable()) isLocked = true;
	}

	/**
		Reads up to `prefetch` further rows of a statement.
	**/
	public function fetch(cursor:SQLCursor, prefetch:Int):Void
	{
		cursor.rows = [];
		try
		{
			cursor.check();
			// asked for before it was known that there is nothing left
			if (cursor.isComplete) throw SQLFailure.createPlain(3133);
			while (prefetch == -1 || cursor.rows.length < prefetch)
			{
				cursor.check();
				var row = cursor.unread.length > 0 ? cursor.unread.shift() : __readRow(cursor);
				if (row == null && cursor.failure != null) throw cursor.failure;
				if (row == null) break;
				cursor.rows.push(row);
			}
		}
		catch (e:Dynamic)
		{
			// Its other rows would keep a transaction from being rolled back
			release(cursor);
			throw e;
		}
		cursor.isComplete = prefetch < 1 || cursor.rows.length < prefetch;
		if (cursor.isComplete) release(cursor);
	}

	/**
		Lets go of the rows of a statement that were not read.
	**/
	public function release(cursor:SQLCursor):Void
	{
		cursor.isComplete = true;
		cursor.unread = [];
		__readers.remove(cursor);
		if (cursor.results == null) return;
		// SQLite holds its lock until the next request closes the statement
		cursor.results = null;
		__request("SELECT 1 AS n");
	}

	/**
		Describes the tables, views, indices and triggers of a database.
	**/
	public function loadSchema(type:String, name:String, database:String, includeColumns:Bool):SQLSchemaResult
	{
		var types = {
			table: [],
			view: [],
			index: [],
			trigger: []
		};
		var isEmpty = true;
		if (__attached.indexOf(database.toLowerCase()) != -1)
		{
			for (row in __select("SELECT type, name, tbl_name, sql FROM " + __getMaster(database), 4))
			{
				var objectType:String = row[0];
				var objectName:String = row[1];
				if (type != null && type != objectType) continue;
				// the name of a table is that of its indices and triggers too
				if (name != null && name != objectName && name != row[2]) continue;
				if (StringTools.startsWith(objectName, PREFIX)) continue;
				// AIR shows SQLite's own tables and indices only to one who asks for them
				if (StringTools.startsWith(objectName, "sqlite_") && (type == null || name == null)) continue;
				isEmpty = false;
				var sql:String = row[3] == null ? null : __restoreTypes(row[3]);
				switch (objectType)
				{
					case "table":
						types.table.push(new SQLTableSchema(database, objectName, sql, includeColumns ? __getColumnSchemas(database, objectName, sql) : []));
					case "view":
						types.view.push(new SQLViewSchema(database, objectName, sql, includeColumns ? __getViewColumns(database, objectName) : []));
					case "index":
						types.index.push(new SQLIndexSchema(database, objectName, sql, row[2]));
					default:
						types.trigger.push(new SQLTriggerSchema(database, objectName, sql, row[2]));
				}
			}
		}
		if (isEmpty)
		{
			if (type == null && name == null) throw SQLFailure.create("No schema objects in database '" + database + "' were found.", 1010, [database]);
			if (name == null)
			{
				throw SQLFailure.create("No schema objects with type '" + type + "' in database '" + database + "' were found.", 1009, [type, database]);
			}
			if (type == null)
			{
				throw SQLFailure.create("The schema object with name '" + name + "' in database '" + database + "' was not found.", 1008, [name, database]);
			}
			throw SQLFailure.create("The schema object with name '" + name + "' of type '" + type + "' in database '" + database + "' was not found.", 1007,
				[name, type, database]);
		}
		if (isInTransaction) isLocked = true;
		return new SQLSchemaResult(types.table, types.view, types.index, types.trigger);
	}

	/**
		Gives the columns of tables that AIR has made the types that
		`__getChangeText()` gives those of new tables: for SQLite, a column
		declared `String` holds numbers, and the text "007" would be 7 in it.
		It changes the declarations alone, whose meaning for AIR is the same.
	**/
	private function __addSuffixes(database:String):Bool
	{
		var changes:Array<String> = [];
		for (row in __select("SELECT rowid, sql, name FROM " + __getMaster(database) + " WHERE type = 'table' AND sql IS NOT NULL", 3))
		{
			var text = new SQLText(row[1]);
			var sql:String = __getChangeText(text, []);
			if (sql == row[1]) continue;
			// Another program's table can have numbers in a column for text, which
			// SQLite would then report as damage
			var condition = "0";
			for (column in text.getColumns())
			{
				if (SQLAffinity.fromType(column.type) == SQLAffinity.TEXT) condition += " OR typeof(" + __quote(column.name) + ") IN ('integer', 'real')";
			}
			if (__select("SELECT 1 FROM " + __quote(database) + "." + __quote(row[2]) + " WHERE " + condition + " LIMIT 1", 1).length > 0) continue;
			// SQLite looks at the text only when it opens the file again, and
			// opens none that has one it cannot read
			if (!__canRun(sql)) continue;
			changes.push("UPDATE " + __getMaster(database) + " SET sql = " + SQLValue.fromString(sql) + " WHERE rowid = " + row[0]);
		}
		if (changes.length == 0) return false;
		__request("PRAGMA writable_schema = 1");
		try
		{
			__request("BEGIN IMMEDIATE");
			var version:Dynamic = __request("PRAGMA " + __quote(database) + ".schema_version").next();
			for (change in changes)
			{
				__request(change);
			}
			__request("PRAGMA " + __quote(database) + ".schema_version = " + (version.schema_version + 1));
			__request("COMMIT");
		}
		catch (e:SQLFailure)
		{
			// Another connection has locked the file, or it is read only
			try
			{
				__request("ROLLBACK");
			}
			catch (e:SQLFailure) {}
		}
		__request("PRAGMA writable_schema = 0");
		return true;
	}

	/**
		Whether SQLite takes the text of a new table, which is made in a
		database of its own that is thrown away.
	**/
	private function __canRun(sql:String):Bool
	{
		#if (cpp || neko)
		var other = sys.db.Sqlite.open(":memory:");
		var result = true;
		try
		{
			other.request(sql);
		}
		catch (e:Dynamic)
		{
			result = false;
		}
		try
		{
			other.close();
		}
		catch (e:Dynamic) {}
		return result;
		#else
		return false;
		#end
	}

	/**
		Runs a statement that gives no rows.
	**/
	private function __change(cursor:SQLCursor, text:SQLText, values:Array<SQLValue>, logsChanges:Bool):Void
	{
		if (!__isReadOnly)
		{
			__runChange(cursor, text, values, logsChanges);
			return;
		}
		__explain(text);
		if (__writesFile(__getChangeText(text, values))) throw SQLFailure.createPlain(3122);
		__request("PRAGMA query_only = 0");
		try
		{
			__runChange(cursor, text, values, logsChanges);
		}
		catch (e:Dynamic)
		{
			__request("PRAGMA query_only = 1");
			throw e;
		}
		__request("PRAGMA query_only = 1");
	}

	private function __runChange(cursor:SQLCursor, text:SQLText, values:Array<SQLValue>, logsChanges:Bool):Void
	{
		var isSchemaChange = false;
		switch (text.kind)
		{
			case "INSERT", "REPLACE", "UPDATE", "DELETE":
				__setLogging(logsChanges);
			default:
				isSchemaChange = true;
				// SQLite takes no parameters there, and would take the values that stand for them
				__explain(text);
		}
		var view = text.getView();
		var isNew = view != null && __select("SELECT 1 FROM " + __getMaster(view.database) + " WHERE name = " + SQLValue.fromString(view.table)
			+ " COLLATE NOCASE", 1).length == 0;
		__runText(text, __getChangeText(text, values));
		if (isNew)
		{
			try
			{
				__readTable(view.database, view.table);
			}
			catch (e:SQLFailure)
			{
				// SQLite takes any view that it can read, and AIR none that does not work
				__request("DROP VIEW " + __quote(view.database) + "." + __quote(view.table));
				throw e;
			}
		}

		var counts = __select("SELECT changes(), total_changes(), last_insert_rowid()", 3)[0];
		totalChanges = counts[1] - __ownChanges;
		if (__logsChanges && !isSchemaChange) __readLog(cursor, text);
		if (isSchemaChange)
		{
			__clearCache();
			return;
		}
		cursor.rowsAffected = counts[0];
		if (text.kind == "INSERT" || text.kind == "REPLACE")
		{
			lastInsertRowID = counts[2];
			cursor.lastInsertRowID = lastInsertRowID;
		}
	}

	/**
		Forgets what is known of the tables if another connection has changed
		them.
	**/
	private function __checkSchema():Void
	{
		for (database in __versions.keys())
		{
			var version = -1;
			try
			{
				var row:Dynamic = __request("PRAGMA " + __quote(database) + ".schema_version").next();
				version = row.schema_version;
			}
			catch (e:SQLFailure)
			{
				// The database is locked, which the statement finds out if it uses it
			}
			if (version == __versions[database]) continue;
			__versions[database] = version;
			__clearCache();
			try
			{
				// SQLite sees it only as a statement runs, which fails for it
				__select("SELECT count(*) FROM " + __getMaster(database), 1);
			}
			catch (e:SQLFailure) {}
		}
	}

	/**
		An error can end the transaction, which SQLite does not say: a new one
		can begin only then.
	**/
	private function __checkTransaction():Void
	{
		try
		{
			__request("BEGIN");
		}
		catch (e:SQLFailure)
		{
			return;
		}
		__request("COMMIT");
		__endTransaction();
		__clearCache();
	}

	private function __clearCache():Void
	{
		__queries = new Map();
		__queryCount = 0;
		__tables = new Map();
		__logsChanges = false;
	}

	/**
		The expression that stores `value` in a column with the affinity as AIR
		does, or `null` if SQLite does so by itself. `value` is the name of a
		column, since the expression has it several times.
	**/
	private function __convert(value:String, affinity:Int):String
	{
		var number = "CAST(" + value + " AS NUMERIC)";
		// Older versions of SQLite call a function that has only constants before the statement runs, needed or not
		var isNull = "(" + value + " IS NULL))";
		var failFraction = FAIL_FRACTION + " + " + isNull;
		var failText = FAIL_TEXT + " || " + isNull;
		return switch (affinity)
		{
			case SQLAffinity.INTEGER:
				var toInteger = function(value:String) return "CASE WHEN " + value + " = CAST(" + value + " AS INTEGER) THEN CAST(" + value
					+ " AS INTEGER) ELSE " + failFraction + " END";
				"CASE typeof(" + value + ") WHEN 'null' THEN NULL WHEN 'integer' THEN " + value + " WHEN 'real' THEN " + toInteger(value)
				+ " WHEN 'text' THEN CASE WHEN " + number + " = " + value + " THEN " + toInteger(number) + " ELSE " + failText + " END ELSE " + failText
				+ " END";
			case SQLAffinity.NUMERIC, SQLAffinity.REAL:
				"CASE typeof(" + value + ") WHEN 'text' THEN CASE WHEN " + number + " = " + value + " THEN " + value + " ELSE " + failText
				+ " END WHEN 'blob' THEN " + failText + " ELSE " + value + " END";
			case SQLAffinity.BOOLEAN:
				"CASE typeof(" + value + ") WHEN 'null' THEN NULL WHEN 'blob' THEN " + value + " WHEN 'text' THEN " + value + " <> '' ELSE " + value
				+ " <> 0 END";
			case SQLAffinity.DATE:
				"CASE typeof("
				+ value
				+ ") WHEN 'text' THEN CASE WHEN julianday("
				+ value
				+ ") IS NULL THEN "
				+ FAIL_DATE
				+ " + "
				+ isNull
				+ " ELSE julianday("
				+ value
				+ ") END ELSE "
				+ value
				+ " END";
			default: null;
		}
	}

	private function __endTransaction():Void
	{
		isInTransaction = false;
		isLocked = false;
		__hasBegun = false;
		__savepoints = [];
	}

	private function __findSavepoint(name:String):Int
	{
		var i = __savepoints.length;
		while (i-- > 0)
		{
			var savepoint = __savepoints[i];
			if (name == null ? savepoint.name == null && savepoint.isUsed : savepoint.name != null
				&& savepoint.name.toLowerCase() == name.toLowerCase()) return i;
		}
		if (name == null) name = "";
		throw SQLFailure.create("no such savepoint: '" + name + "'", 2508, [name]);
	}

	/**
		The text to run for a statement that changes something, with its values,
		and the conversions that AIR's types need.
	**/
	private function __getChangeText(text:SQLText, values:Array<SQLValue>):String
	{
		var replace = __getReplacer(text, values);
		var columns = text.getColumns();
		if (columns.length > 0)
		{
			var types:Map<Int, String> = new Map();
			for (column in columns)
			{
				if (column.typeToken == -1) continue;
				if (column.lengthToken != -1)
				{
					types[column.lengthToken] = SQLAffinity.getSuffix(column.type) + "(";
				}
				else
				{
					var last = text.tokens[column.typeToken].text;
					var end = column.isTypeQuoted ? last.length - 1 : last.length;
					types[column.typeToken] = last.substr(0, end) + SQLAffinity.getSuffix(column.type) + last.substr(end);
				}
				var value = text.kind == "ALTER" ? __getConstantDefault(text, column) : null;
				if (value == null) continue;
				for (i in column.defaultValue.start...column.defaultValue.end)
				{
					types[i] = "";
				}
				types[column.defaultValue.start] = value;
			}
			return text.render(function(i) return types.exists(i) ? types[i] : replace(i));
		}

		var assignments = text.getAssignments();
		var result = assignments == null ? null : __getConverted(text, assignments, values, replace);
		return result == null ? text.render(replace) : result;
	}

	/**
		The default of a column that is added to a table, as AIR stores it, or
		`null` if SQLite does so by itself: the rows that are there get it too.
	**/
	private function __getConstantDefault(text:SQLText, column:SQLColumnText):String
	{
		if (column.defaultValue == null) return null;
		var value = text.render(function(_) return null, column.defaultValue.start, column.defaultValue.end);
		// SQLite refuses what is not constant
		var converted = ~/^\(|^current_/i.match(value) ? null : __getDefault(value, SQLAffinity.fromType(column.type));
		return converted == null ? null : __select("SELECT quote(" + converted + ")", 1)[0][0];
	}

	/**
		The expression that gives the default of a column as AIR stores it, or
		`null` if SQLite does so by itself.
	**/
	private function __getDefault(value:String, affinity:Int):String
	{
		if (value == null || ~/^([-+]?[0-9.]+|null)$/i.match(value) && (affinity != SQLAffinity.BOOLEAN || ~/^([01]|null)$/i.match(value))) return null;
		var conversion = switch (affinity)
		{
			case SQLAffinity.BOOLEAN: __convert("v", affinity);
			// AIR refuses to store text that is no date, and only then
			case SQLAffinity.DATE: "CASE typeof(v) WHEN 'text' THEN coalesce(julianday(v), v) ELSE v END";
			default: return null;
		}
		return "(SELECT " + conversion + " FROM (SELECT " + value + " AS v))";
	}

	private function __getColumnSchemas(database:String, table:String, sql:String):Array<SQLColumnSchema>
	{
		// SQLite's list has neither AUTOINCREMENT nor the collation
		var texts = sql == null ? [] : new SQLText(sql).getColumns();
		var columns = [];
		for (column in __readTable(database, table))
		{
			var type = column.type;
			var isAutoIncrement = false;
			var collation = SQLCollationType.BINARY;
			for (text in texts)
			{
				if (text.name != column.name) continue;
				// SQLite gives some types in upper case
				type = text.typeToken == -1 ? null : text.type;
				isAutoIncrement = text.isAutoIncrement;
				if (text.collation == "NOCASE") collation = SQLCollationType.NO_CASE;
			}
			columns.push(new SQLColumnSchema(column.name, column.isKey, !column.isKey && !column.isNotNull, isAutoIncrement,
				sql == null ? null : type, collation));
		}
		return columns;
	}

	/**
		The text of an `INSERT` or `UPDATE` statement whose values are converted
		for their columns, or `null` if none has to be.
	**/
	private function __getConverted(text:SQLText, assignments:SQLAssignments, values:Array<SQLValue>, replace:Int->String):String
	{
		var columns = __getTargetColumns(assignments);
		var isUpdate = text.kind == "UPDATE";
		var names = [for (i in 0...columns.length) "c" + i];
		var conversions = [for (i in 0...columns.length) columns[i] == null ? null : __convert(isUpdate ? "v" : names[i], columns[i].affinity)];
		var hasConversion = false;
		for (conversion in conversions)
		{
			if (conversion != null) hasConversion = true;
		}

		// What an INSERT gives no value for, which SQLite would store unconverted
		var others:Array<String> = [];
		var defaults:Array<String> = [];
		if (!isUpdate && assignments.columns != null)
		{
			for (column in __readTable(assignments.database, assignments.table))
			{
				var value = columns.indexOf(column) == -1 ? __getDefault(column.defaultValue, column.affinity) : null;
				if (value == null) continue;
				others.push(__quote(column.name));
				defaults.push(value);
			}
		}
		var hasDefaults = defaults.length > 0;
		var head = text.render(replace, 0, assignments.next);
		if (hasDefaults && columns.length > 0) head = text.render(replace, 0, assignments.next - 1) + ", " + others.join(", ") + ")";

		if (assignments.isSelect)
		{
			if (!hasConversion && !hasDefaults) return null;
			for (token in text.tokens)
			{
				if (token.word == "CONFLICT" || token.word == "RETURNING") return null;
			}
			// The second part of the union keeps SQLite from putting the
			// SELECT's expressions into those of the conversions, where one such as
			// random() would be another value each time
			return head + " WITH " + PREFIX + "v(" + names.join(", ") + ") AS (SELECT * FROM ("
				+ text.render(replace, assignments.next) + "\n) UNION ALL SELECT " + [for (name in names) "0"].join(", ") + " WHERE 0) SELECT "
				+ [__getConversions(names, conversions)].concat(defaults).join(", ") + " FROM " + PREFIX + "v";
		}

		if (isUpdate)
		{
			var row = assignments.rows[0];
			var buffer = text.render(replace, 0, row[0].start);
			for (i in 0...row.length)
			{
				var value = __getValueText(text, row[i], columns[i], values, replace);
				buffer += " " + (conversions[i] == null ? value : "(SELECT " + conversions[i] + " FROM (SELECT " + value + "\n AS v))");
				var end = i + 1 < row.length ? row[i + 1].start : text.tokens.length;
				buffer += " " + text.render(replace, row[i].end, end);
			}
			return buffer;
		}

		// DEFAULT VALUES
		if (columns.length == 0) return hasDefaults ? head + "(" + others.join(", ") + ") VALUES (" + defaults.join(", ") + ")" : null;

		var rows = [];
		for (row in assignments.rows)
		{
			var texts = [for (i in 0...row.length) __getValueText(text, row[i], columns[i], values, replace)];
			rows.push("(" + (hasConversion ? texts : texts.concat(defaults)).join(", ") + "\n)");
		}
		var tail = " " + text.render(replace, assignments.end);
		if (!hasConversion) return head + " VALUES " + rows.join(", ") + tail;
		// WHERE, since SQLite takes ON after a table for that of a join
		return head + " WITH " + PREFIX + "v(" + names.join(", ") + ") AS (VALUES " + rows.join(", ") + ") SELECT "
			+ [__getConversions(names, conversions)].concat(defaults).join(", ") + " FROM " + PREFIX + "v WHERE 1" + tail;
	}

	private function __getConversions(names:Array<String>, conversions:Array<String>):String
	{
		return [for (i in 0...names.length) conversions[i] == null ? names[i] : conversions[i]].join(", ");
	}

	/**
		The columns of a view, or none if it does not work any more: a table
		can be dropped although a view reads it.
	**/
	private function __getViewColumns(database:String, view:String):Array<SQLColumnSchema>
	{
		try
		{
			return __getColumnSchemas(database, view, null);
		}
		catch (e:SQLFailure)
		{
			return [];
		}
	}

	private function __getMaster(database:String):String
	{
		return database.toLowerCase() == "temp" ? "sqlite_temp_master" : __quote(database) + ".sqlite_master";
	}

	private function __getOpenFailure():SQLFailure
	{
		return SQLFailure.create("Connection closed.", 1001, null, 3125);
	}

	/**
		What stands for a statement's parameters, and for its casts to types
		that SQLite takes for others, as it is run.
	**/
	private function __getReplacer(text:SQLText, values:Array<SQLValue>):Int->String
	{
		var replaced:Map<Int, String> = new Map();
		var blobEnd = 0;
		for (cast_ in text.getCasts())
		{
			// one inside of a blob that is put in its place
			if (cast_.start < blobEnd) continue;
			var type:String = null;
			switch (SQLAffinity.fromType(cast_.type))
			{
				case SQLAffinity.TEXT:
					type = "TEXT";
				case SQLAffinity.NONE, SQLAffinity.BYTE_ARRAY:
					type = "BLOB";
				case SQLAffinity.BOOLEAN, SQLAffinity.DATE, SQLAffinity.XML, SQLAffinity.XML_LIST:
					// AIR leaves the value as it is
				default:
					continue;
			}
			for (i in cast_.valueEnd...cast_.end)
			{
				replaced[i] = "";
			}
			if (type == null)
			{
				// the sign makes an expression of a column, without its type
				replaced[cast_.start] = "";
				replaced[cast_.start + 1] = "(+";
				continue;
			}
			replaced[cast_.valueEnd] = "AS " + type;
			if (SQLAffinity.fromType(cast_.type) != SQLAffinity.BYTE_ARRAY) continue;
			// A cast that is a column gives the bytes to the application, one
			// elsewhere stores them as AMF 3 writes a ByteArray object
			var blob = cast_.isColumn ? null : __getBlob(text, {start: cast_.value, end: cast_.valueEnd}, values);
			if (blob == null) continue;
			for (i in cast_.value...cast_.valueEnd)
			{
				replaced[i] = "";
			}
			replaced[cast_.value] = SQLValue.fromBlob(SQLValue.wrap(blob)).literal;
			blobEnd = cast_.end;
		}
		return function(i)
		{
			if (replaced.exists(i)) return replaced[i];
			var parameter = text.tokens[i].parameter;
			return parameter == -1 ? null : values[parameter].literal;
		};
	}

	/**
		The failure of a statement that had begun to run.
	**/
	private function __getRunFailure(message:String, createsIndex:Bool = false, sql:String = ""):SQLFailure
	{
		var unique = ~/^UNIQUE constraint failed: (.*)$/;
		if (unique.match(message))
		{
			if (createsIndex) return SQLFailure.create("indexed columns are not unique", 2413, null, 3131);
			var columns = [];
			for (name in unique.matched(1).split(", "))
			{
				var dot = name.indexOf(".");
				var table = __readTable(null, name.substr(0, dot));
				name = name.substr(dot + 1);
				for (column in table)
				{
					if (column.name == name && column.isRowID) return SQLFailure.create("PRIMARY KEY must be unique", 2410, null, 3131);
				}
				columns.push(name);
			}
			var names = [for (column in columns) "'" + column + "'"].join(", ");
			return SQLFailure.create(columns.length == 1 ? "column " + names + " is not unique" : "columns " + names + " are not unique", 2206, columns, 3131);
		}
		var notNull = ~/^NOT NULL constraint failed: (.*)$/;
		if (notNull.match(message))
		{
			return SQLFailure.create("'" + notNull.matched(1) + "' may not be NULL", 2411, notNull.matched(1).split("."), 3131);
		}
		if (StringTools.startsWith(message, "CHECK constraint failed")) return SQLFailure.createPlain(3131);
		if (message == "datatype mismatch") return SQLFailure.create("", 2410, null, 3132);
		if (message == "integer overflow" && sql.indexOf(FAIL_FRACTION) != -1)
		{
			return SQLFailure.create("could not convert floating point value to integer without loss of data.", 2302, null, 3132);
		}
		if (StringTools.startsWith(message, "ESCAPE expression") && sql.indexOf(FAIL_TEXT) != -1)
		{
			return SQLFailure.create("could not convert text value to numeric value.", 2300, null, 3132);
		}
		if (message == "string or blob too big" && sql.indexOf(FAIL_DATE) != -1)
		{
			return SQLFailure.create("could not convert string value to date", 2301, null, 3132);
		}
		return SQLFailure.fromMessage(message, 3115, true);
	}

	/**
		The value of each parameter of a statement. AIR counts the values before
		it looks at which parameters they are for.
	**/
	private function __bind(text:SQLText, parameters:Array<SQLParameter>):Array<SQLValue>
	{
		var count = text.parameters.length;
		var values = [for (i in 0...count) SQLValue.fromParameter(null)];
		if (count > 0 && parameters.length != count)
		{
			// a statement that SQLite does not take has its error first
			__explain(text);
			var details = "Mismatch in parameter count. Found " + count + " in SQL specified and " + parameters.length
				+ " value(s) set in parameters property.\n";
			var arguments_ = [Std.string(count), Std.string(parameters.length)];
			for (i in 0...count)
			{
				if (text.parameters[i] == null) continue;
				details += (i == 0 ? "Expecting values for '" : " and '") + text.parameters[i] + "'";
				arguments_.push(text.parameters[i]);
			}
			throw SQLFailure.create(details, 1004, arguments_);
		}

		var unknown = [];
		for (parameter in parameters)
		{
			var index = text.parameters.indexOf(parameter.name);
			if (~/^[0-9]+$/.match(parameter.name))
			{
				index = Std.parseInt(parameter.name);
				if (index >= count)
				{
					__explain(text);
					throw SQLFailure.create("variable number must be between ?0 and ?" + (count - 1), 2090, [Std.string(count - 1)], 3137);
				}
			}
			if (index == -1)
			{
				unknown.push(parameter.name);
			}
			else
			{
				values[index] = parameter.value;
			}
		}
		if (unknown.length > 0)
		{
			__explain(text);
			var last = "'" + unknown[unknown.length - 1] + "'";
			var names = [for (name in unknown.slice(0, unknown.length - 1)) "'" + name + "'"].join(", ");
			throw SQLFailure.create((names == "" ? "" : names + " and ") + last
				+ " parameter name(s) found in parameters property but not in the SQL specified.", 1003, unknown);
		}
		return values;
	}

	/**
		Whether a statement changes more than temporary tables, which are the
		only ones that a connection for reading can change.
	**/
	private function __writesFile(sql:String):Bool
	{
		var results = __request("EXPLAIN " + sql);
		var rows:Array<Dynamic> = [while (results.hasNext()) results.next()];
		for (row in rows)
		{
			// the number of the database, where 1 is "temp", and whether it is written to
			if (row.opcode == "Transaction" && row.p2 != 0 && row.p1 != 1) return true;
		}
		return false;
	}

	/**
		Has temporary triggers write each change of a row into a table, or
		removes them: `sys.db` has no way to be told of a change.
	**/
	private function __setLogging(value:Bool):Void
	{
		if (value == __logsChanges && value == __hasLog) return;
		if (__hasLog)
		{
			for (row in __select("SELECT name FROM sqlite_temp_master WHERE type = 'trigger'", 1))
			{
				if (StringTools.startsWith(row[0], PREFIX)) __request("DROP TRIGGER temp." + __quote(row[0]));
			}
		}
		__hasLog = value;
		__logsChanges = value;
		if (!value) return;

		__request("CREATE TEMP TABLE IF NOT EXISTS " + PREFIX + "log(kind, name, id)");
		var count = 0;
		for (database in __attached)
		{
			for (row in __select("SELECT name FROM " + __getMaster(database) + " WHERE type = 'table'", 1))
			{
				var table:String = row[0];
				if (StringTools.startsWith(table, "sqlite_") || StringTools.startsWith(table, PREFIX)) continue;
				for (kind in ["insert", "update", "delete"])
				{
					__request("CREATE TEMP TRIGGER " + PREFIX + (count++) + " AFTER " + kind + " ON " + __quote(database) + "." + __quote(table)
						+ " BEGIN INSERT INTO " + PREFIX + "log VALUES('" + kind + "', " + SQLValue.fromString(table) + ", "
						+ (kind == "delete" ? "old" : "new") + ".rowid); END");
				}
			}
		}
	}

	/**
		Names the columns in the style that the application has chosen. They
		have their short names already.
	**/
	private function __setNames(text:SQLText, columns:Array<SQLResultColumn>, replace:Int->String):Void
	{
		if (text.kind != "SELECT") return;
		if (__columnNameStyle == SQLColumnNameStyle.DEFAULT)
		{
			var texts = text.getResultColumns();
			var first = 0;
			while (first < texts.length && !texts[first].isAll)
			{
				if (!texts[first].hasAlias) columns[first].name = texts[first].text;
				first++;
			}
			// A star is any number of columns: those after the last are counted
			// from the end
			if (first == texts.length) return;
			var last = 1;
			while (!texts[texts.length - last].isAll)
			{
				var written = texts[texts.length - last];
				if (!written.hasAlias) columns[columns.length - last].name = written.text;
				last++;
			}
		}
		else if (__columnNameStyle == SQLColumnNameStyle.LONG && !text.isCompound())
		{
			// SQLite names a union after its first SELECT, and only the second has
			// a row: the places of the columns
			var places = [for (i in 0...columns.length) Std.string(i)].join(", ");
			__request("PRAGMA full_column_names = 1");
			__request("PRAGMA short_column_names = 0");
			try
			{
				var row:Dynamic = __request(text.render(replace, 0, text.getOrderStart()) + "\nINTERSECT SELECT " + places + " UNION ALL SELECT "
					+ places).next();
				for (name in Reflect.fields(row))
				{
					var place:Int = Reflect.field(row, name);
					columns[place].name = name;
				}
			}
			catch (e:SQLFailure)
			{
				// Two columns with one name, which sys.db does not take
			}
			__request("PRAGMA full_column_names = 0");
			__request("PRAGMA short_column_names = 1");
		}
	}

	/**
		The hexadecimal digits of a value if it is a single blob, or `null`.
	**/
	private function __getBlob(text:SQLText, span:SQLSpan, values:Array<SQLValue>):String
	{
		var token = text.tokens[span.start];
		if (span.end - span.start == 1)
		{
			if (token.type == SQLToken.BLOB) return token.text.substr(2, token.text.length - 3);
			return token.parameter == -1 ? null : values[token.parameter].blob;
		}
		for (cast_ in text.getCasts())
		{
			if (cast_.start != span.start || cast_.end != span.end - 1) continue;
			var blob = __getBlob(text, {start: cast_.value, end: cast_.valueEnd}, values);
			if (blob == null) return null;
			var affinity = SQLAffinity.fromType(cast_.type);
			return affinity == SQLAffinity.BYTE_ARRAY ? SQLValue.wrap(blob) : affinity == SQLAffinity.NONE ? blob : null;
		}
		return null;
	}

	private function __getTargetColumns(assignments:SQLAssignments):Array<SQLTableColumn>
	{
		var table = __readTable(assignments.database, assignments.table);
		if (assignments.columns == null) return table;
		return [
			for (name in assignments.columns)
			{
				var found = null;
				for (column in table)
				{
					if (column.name.toLowerCase() == name.toLowerCase()) found = column;
				}
				found;
			}
		];
	}

	/**
		The text of one value that is given to a column.
	**/
	private function __getValueText(text:SQLText, span:SQLSpan, column:SQLTableColumn, values:Array<SQLValue>, replace:Int->String):String
	{
		if (column != null)
		{
			var parameter = span.end - span.start == 1 ? text.tokens[span.start].parameter : -1;
			if (column.affinity == SQLAffinity.TEXT && parameter != -1) return values[parameter].textLiteral;
			if (column.affinity == SQLAffinity.BYTE_ARRAY)
			{
				var blob = __getBlob(text, span, values);
				if (blob != null) return SQLValue.fromBlob(SQLValue.wrap(blob)).literal;
			}
		}
		return text.render(replace, span.start, span.end);
	}

	/**
		The names and types of the columns that a statement gives. The rows of
		`sys.db` are objects, which have no order.
	**/
	private function __describe(text:SQLText):Array<SQLResultColumn>
	{
		var key = text.getText();
		if (__queries.exists(key)) return __queries[key];

		var casts = [for (cast_ in text.getCasts()) if (cast_.isColumn && SQLAffinity.fromType(cast_.type) == SQLAffinity.BYTE_ARRAY) cast_];
		var replaced:Map<Int, String> = new Map();
		var originals:Map<String, String> = new Map();
		for (i in 0...text.tokens.length)
		{
			if (text.tokens[i].type != SQLToken.PARAMETER) continue;
			replaced[i] = "NULL/*" + i + "*/";
			originals[replaced[i]] = text.tokens[i].text;
		}
		for (cast_ in casts)
		{
			for (i in cast_.start...cast_.end + 1)
			{
				replaced[i] = "";
			}
			// The type of this table's column tells the cast from others
			replaced[cast_.start] = "(SELECT v FROM " + PREFIX + "raw/*" + cast_.start + "*/)";
			originals[replaced[cast_.start]] = text.render(function(i) return null, cast_.start, cast_.end + 1);
		}

		var rows:Array<SQLTableColumn> = null;
		var view = PREFIX + "view";
		__request("PRAGMA query_only = 0");
		try
		{
			__request("CREATE TEMP TABLE IF NOT EXISTS " + PREFIX + "raw(v RAWBYTES)");
			__request("CREATE TEMP VIEW " + view + " AS " + text.render(function(i) return replaced[i]));
			rows = __readTable("temp", view, false);
			__request("DROP VIEW temp." + view);
			if (__isReadOnly) __request("PRAGMA query_only = 1");
		}
		catch (e:SQLFailure)
		{
			__request("DROP VIEW IF EXISTS temp." + view);
			if (__isReadOnly) __request("PRAGMA query_only = 1");
			__explain(text);
			throw e;
		}

		var hasTypes = text.keepsTypes();
		var columns:Array<SQLResultColumn> = [];
		var names:Array<String> = [];
		for (row in rows)
		{
			var name = row.name;
			// SQLite numbers the names that a view has twice, for which `a` and `A` are one
			var numbered = ~/^(.*):[0-9]+$/;
			if (numbered.match(name) && names.indexOf(numbered.matched(1).toLowerCase()) != -1 && text.getText().indexOf(name) == -1) name = numbered.matched(1);
			names.push(name.toLowerCase());
			var isRaw = row.type == "RAWBYTES";
			columns.push({name: name, affinity: isRaw || !hasTypes ? SQLAffinity.NONE : row.affinity, isRaw: isRaw});
		}
		__setNames(text, columns, function(i) return replaced[i]);
		for (column in columns)
		{
			for (placeholder in originals.keys())
			{
				column.name = StringTools.replace(column.name, placeholder, originals[placeholder]);
			}
			// AIR does so, for a name to be that of a property
			column.name = StringTools.replace(column.name, ".", "_");
		}

		if (++__queryCount > MAX_CACHED)
		{
			__queries = new Map();
			__queryCount = 1;
		}
		__queries[key] = columns;
		return columns;
	}

	/**
		Throws SQLite's error for a statement as it was given, if it has one:
		the error for a text made from it would name other parts.
	**/
	private function __explain(text:SQLText):Void
	{
		var sql = "EXPLAIN " + text.getText();
		__finishCursor();
		try
		{
			__connection.request(sql);
		}
		catch (e:Dynamic)
		{
			var message = __getMessage(e, sql).text;
			if (message == "incomplete input")
			{
				throw SQLFailure.create("near '" + text.getLastText() + "': syntax error", 2003, [text.getLastText()]);
			}
			var column = ~/^no such column: (.*)$/;
			var table = column.match(message) ? text.getIndexedTable(column.matched(1)) : null;
			if (table != null)
			{
				throw SQLFailure.create("table '" + table + "' has no column named '" + column.matched(1) + "'", 2409, [table, column.matched(1)]);
			}
			throw SQLFailure.fromMessage(message);
		}
	}

	/**
		SQLite's message, out of what `sys.db` makes of it.
	**/
	private function __getMessage(error:Dynamic, sql:String):{text:String, isRunning:Bool}
	{
		var text = Std.string(error);
		var prefix = "Error while executing " + sql + " (";
		if (StringTools.startsWith(text, prefix)) text = text.substring(prefix.length, text.length - 1);
		prefix = "Sqlite error in " + sql + " : ";
		if (StringTools.startsWith(text, prefix)) return {text: text.substr(prefix.length), isRunning: false};
		prefix = "Sqlite error : ";
		if (StringTools.startsWith(text, prefix)) text = text.substr(prefix.length);

		#if neko
		// For a statement that fails as it runs, Neko has SQLite's message only
		// after the statement is closed, which the next request does; it then
		// comes with the next failure
		try
		{
			__connection.request("SELECT " + FAIL_FRACTION + ") AS n");
		}
		catch (e:Dynamic)
		{
			var next = Std.string(e);
			next = next.substring(next.indexOf(prefix) + prefix.length, next.length - 1);
			// it says nothing more of a database that is busy
			if (next != "SQL logic error") text = next;
		}
		#elseif cpp
		// The released hxcpp closes a failed statement with the next request,
		// which it refuses for it, and would never close that one: it has to
		// be an empty one. SQLite's message is lost there
		try
		{
			__connection.request("");
		}
		catch (e:Dynamic) {}
		#end
		return {text: text, isRunning: true};
	}

	/**
		Adds the rows that a statement changed to `cursor`.
	**/
	private function __readLog(cursor:SQLCursor, text:SQLText):Void
	{
		var rows = __select("SELECT kind, name, id FROM " + PREFIX + "log ORDER BY rowid", 3);
		__request("DELETE FROM " + PREFIX + "log");
		totalChanges -= rows.length;
		__ownChanges += rows.length * 2;
		var emptied = text.getEmptiedTable();
		for (row in rows)
		{
			// SQLite empties a table without a look at its rows
			var name:String = row[1];
			if (row[0] == "delete" && emptied != null && name.toLowerCase() == emptied.toLowerCase()) continue;
			cursor.changes.push({kind: row[0], table: name, rowID: row[2]});
		}
	}

	private function __readRow(cursor:SQLCursor):Array<Dynamic>
	{
		if (cursor.results == null) return null;
		var row:Dynamic = null;
		try
		{
			row = cursor.results.next();
		}
		catch (e:Dynamic)
		{
			cursor.results = null;
			__cursor = null;
			throw __getRunFailure(__getMessage(e, "").text);
		}
		if (row == null)
		{
			cursor.results = null;
			return null;
		}
		return [for (i in 0...cursor.columnCount) SQLValue.parse(Reflect.field(row, "c" + i))];
	}

	/**
		The columns of a table, without any for a table that does not exist.
	**/
	private function __readTable(database:String, table:String, isCached:Bool = true):Array<SQLTableColumn>
	{
		if (database != null && __attached.indexOf(database.toLowerCase()) == -1) return [];
		var key = database + "." + table;
		if (isCached && __tables.exists(key)) return __tables[key];
		var results = __request("PRAGMA " + (database == null ? "" : __quote(database) + ".") + "table_info(" + __quote(table) + ")");
		var rows:Array<Dynamic> = [while (results.hasNext()) results.next()];
		// the place of a column in the key, or 0
		var keys = [for (row in rows) if (row.pk != 0) row];
		var columns:Array<SQLTableColumn> = [];
		for (row in rows)
		{
			var type:String = SQLAffinity.removeSuffix(row.type);
			var isRowID = keys.length == 1 && keys[0] == row && type.toLowerCase() == "integer";
			columns.push({
				name: row.name,
				type: type,
				// SQLite itself takes nothing but an integer for a row id
				affinity: isRowID ? SQLAffinity.NONE : SQLAffinity.fromType(type),
				isKey: row.pk != 0,
				isNotNull: row.notnull != 0,
				defaultValue: row.dflt_value,
				isRowID: isRowID
			});
		}
		__tables[key] = columns;
		return columns;
	}

	/**
		Runs a text of the class's own.
	**/
	private function __request(sql:String, errorID:Int = 3115):NativeResultSet
	{
		__finishCursor();
		try
		{
			return __connection.request(sql);
		}
		catch (e:Dynamic)
		{
			throw SQLFailure.fromMessage(__getMessage(e, sql).text, errorID);
		}
	}

	/**
		Reads the rest of the open result: the library has one at a time, and
		closes it for the next.
	**/
	private function __finishCursor():Void
	{
		var cursor = __cursor;
		__cursor = null;
		while (cursor != null && cursor.results != null)
		{
			try
			{
				// null after the last one, which ends the reading of the others
				cursor.unread.push(__readRow(cursor));
			}
			catch (e:SQLFailure)
			{
				// It is the error of the statement that is read, for its next call
				cursor.failure = e;
			}
		}
	}

	private function __openFile(path:String):Void
	{
		try
		{
			#if (cpp || neko)
			__connection = sys.db.Sqlite.open(path == null ? ":memory:" : path);
			#end
		}
		catch (e:Dynamic)
		{
			throw __getOpenFailure();
		}
	}

	/**
		Makes a new connection of SQLite's like AIR's.
	**/
	private function __setUp():Void
	{
		__request("PRAGMA temp_store = MEMORY");
		__request("PRAGMA cache_size = 2000");
		// Views and triggers keep the old name of a table that is renamed: AIR
		// programs rename one to make it anew under the same name
		__request("PRAGMA legacy_alter_table = 1");
	}

	private function __quote(name:String):String
	{
		return "\"" + name.split("\"").join("\"\"") + "\"";
	}

	/**
		A `CREATE` statement as the application wrote it, without what
		`__getChangeText()` added to the types.
	**/
	private function __restoreTypes(sql:String):String
	{
		var text = new SQLText(sql);
		var columns = text.getColumns();
		columns.reverse();
		for (column in columns)
		{
			if (SQLAffinity.removeSuffix(column.type) == column.type) continue;
			var end = column.lengthToken == -1 ? text.tokens[column.typeToken].end : text.tokens[column.lengthToken].start;
			if (column.isTypeQuoted) end--;
			sql = sql.substr(0, end - SQLAffinity.SUFFIX_LENGTH) + sql.substr(end);
		}
		return sql;
	}

	/**
		Runs the text made from a statement.
	**/
	private function __runText(text:SQLText, sql:String):NativeResultSet
	{
		__finishCursor();
		try
		{
			return __connection.request(sql);
		}
		catch (e:Dynamic)
		{
			var message = __getMessage(e, sql);
			if (message.isRunning) throw __getRunFailure(message.text, text.kind == "CREATE", text.kind == "SELECT" ? "" : sql);
			__explain(text);
			throw SQLFailure.fromMessage(message.text);
		}
	}

	/**
		The rows of a `SELECT` of the class's own.
	**/
	private function __select(sql:String, columnCount:Int):Array<Array<Dynamic>>
	{
		var cursor = new SQLCursor();
		cursor.columnCount = columnCount;
		cursor.results = __request(__getReadText(sql, [for (i in 0...columnCount) SQLAffinity.NONE]));
		var rows = [];
		while (true)
		{
			var row = __readRow(cursor);
			if (row == null) return rows;
			rows.push(row);
		}
	}

	private function __getReadText(sql:String, affinities:Array<Int>):String
	{
		var names = [for (i in 0...affinities.length) "c" + i];
		var values = [];
		for (i in 0...affinities.length)
		{
			var name = names[i];
			// quote() tells text from a blob and gives an integer in full, both of
			// which Neko's results lose; a real number has its exact value only as it is.
			// Older versions of SQLite quote an integer as an integer, of which Neko
			// and hxcpp read 32 bits
			var quoted = "CAST(quote(" + name + ") AS TEXT)";
			var text = "CASE typeof(" + name + ") WHEN 'real' THEN " + name + " ELSE " + quoted + " END";
			switch (affinities[i])
			{
				// A table of another program may have numbers in a column for text
				case SQLAffinity.TEXT:
					text = "CASE WHEN typeof(" + name + ") IN ('integer', 'real') THEN quote(CAST(" + name + " AS TEXT)) ELSE " + quoted + " END";
				// The default of a column is not converted when it is stored
				case SQLAffinity.DATE:
					text = "CASE typeof(" + name + ") WHEN 'real' THEN " + name + " WHEN 'text' THEN ifnull(julianday(" + name + "), " + quoted
						+ ") ELSE " + quoted + " END";
				default:
			}
			values.push(text + " AS " + name);
		}
		return "WITH " + PREFIX + "q(" + names.join(", ") + ") AS (" + sql + "\n) SELECT " + values.join(", ") + " FROM " + PREFIX + "q";
	}

	private static function get_isSupported():Bool
	{
		return #if (cpp || neko) true #else false #end;
	}
}

/**
	The value that an application gave a parameter, under its name or its
	place.
**/
@:noCompletion typedef SQLParameter =
{
	var name:String;
	var value:SQLValue;
}

private typedef SQLSavepoint =
{
	/**
		The name that the application gave, or `null`.
	**/
	var name:String;

	/**
		Whether `rollbackToSavepoint()` can still find it without a name.
	**/
	var isUsed:Bool;
}

private typedef SQLTableColumn =
{
	var name:String;
	var type:String;
	var affinity:Int;
	var isKey:Bool;
	var isNotNull:Bool;

	/**
		The expression in the declaration, or `null`.
	**/
	var defaultValue:String;

	var isRowID:Bool;
}
#end

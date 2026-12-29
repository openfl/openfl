package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.data._internal.SQLCursor;
import openfl.data._internal.SQLDatabase;
import openfl.data._internal.SQLFailure;
import openfl.data._internal.SQLTask;
import openfl.data._internal.SQLWorker;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.SQLError;
import openfl.errors.SQLErrorOperation;
import openfl.errors.TypeError;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventType;
import openfl.events.SQLErrorEvent;
import openfl.events.SQLEvent;
import openfl.events.SQLUpdateEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.net.Responder;
import openfl.utils.ByteArray;
import openfl.utils.Object;
import openfl.utils._internal.Log;
#if sys
import openfl.filesystem.File;
import sys.FileSystem;
#end

/**
	The SQLConnection class manages local SQL databases: it creates and opens
	database files, and databases in memory. SQL statements are run by objects
	of the SQLStatement class, whose `sqlConnection` property is a SQLConnection
	object.

	A connection works in one of two modes, given by the method that opens it:

	- After `open()`, the connection is synchronous. Each operation is done when
	its call returns, and one that fails throws a SQLError.
	- After `openAsync()`, it is asynchronous. The operations are done one after
	the other on a thread of the connection's own, so that the application does
	not wait for them. An event tells that an operation is done: one of the
	SQLEvent class if it succeeded, or a SQLErrorEvent `error` event.

	In both modes, an operation that is given a Responder object calls its
	`result` function with a SQLEvent object, or its `status` function with a
	SQLError object, and neither dispatches an event nor throws the error.

	A transaction makes several statements one: `begin()` opens it, and
	`commit()` keeps the changes of its statements or `rollback()` drops them.
	`setSavepoint()` marks a point in a transaction to go back to.

	The databases are those of SQLite, with the types of Adobe AIR: a column
	declared `Boolean`, `Date`, `XML`, `XMLList` or `Object` gives values of that
	type, and other objects are stored in the AMF 3 format. A file made by an
	application in AIR can be used here, and the other way round.

	_OpenFL target support:_ This feature is supported on the C++ and Neko
	targets, which have SQLite. At run time, `SQLConnection.isSupported` tells
	whether it is supported. If not, `open()` and `openAsync()` throw a SQLError.
	SQLite has no encryption, so a database can be neither created with an
	encryption key nor opened with one.

	_Adobe AIR profile support:_ This feature is supported on all desktop and
	mobile operating systems, but not on AIR for TV devices.

	@event analyze            Dispatched when `analyze()` is done.
	@event attach             Dispatched when `attach()` is done.
	@event begin              Dispatched when `begin()` has opened a
							  transaction.
	@event cancel             Dispatched when `cancel()` is done.
	@event close              Dispatched when `close()` has closed the
							  connection.
	@event commit             Dispatched when `commit()` has ended a
							  transaction.
	@event compact            Dispatched when `compact()` is done.
	@event deanalyze          Dispatched when `deanalyze()` is done.
	@event delete             Dispatched for each row that a statement removes.
	@event detach             Dispatched when `detach()` is done.
	@event error              Dispatched when an operation of an asynchronous
							  connection failed.
	@event insert             Dispatched for each row that a statement adds.
	@event open               Dispatched when `open()` or `openAsync()` has
							  opened the database.
	@event reencrypt          Dispatched when `reencrypt()` is done. It is
							  never dispatched in OpenFL.
	@event releaseSavepoint   Dispatched when `releaseSavepoint()` is done.
	@event rollback           Dispatched when `rollback()` has ended a
							  transaction.
	@event rollbackToSavepoint Dispatched when `rollbackToSavepoint()` is done.
	@event schema             Dispatched when `loadSchema()` is done.
	@event setSavepoint       Dispatched when `setSavepoint()` is done.
	@event update             Dispatched for each row that a statement changes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.data.SQLStatement)
@:access(openfl.display.DisplayObject)
@:access(openfl.net.Responder)
class SQLConnection extends EventDispatcher
{
	private static inline var DEFAULT_CACHE_SIZE:Int = 2000;

	/**
		Whether SQL databases are supported on the current target.
	**/
	public static var isSupported(get, never):Bool;

	/**
		Whether the database was opened with the `autoCompact` parameter `true`.
		It is `false` if the connection is closed.
	**/
	public var autoCompact(default, null):Bool;

	/**
		How many pages of the database SQLite may hold in memory. The default is
		2000. More pages can make statements faster that change many rows, and
		take more memory.

		@throws IllegalOperationError The property is set while the connection
									  is closed.
	**/
	public var cacheSize(get, set):UInt;

	/**
		How the columns of a `SELECT` statement are named in its results: one
		of the constants of the SQLColumnNameStyle class. The default is
		`SQLColumnNameStyle.DEFAULT`.

		@throws IllegalOperationError The property is set while the connection
									  is closed.
		@throws TypeError             The property is set to `null`.
	**/
	public var columnNameStyle(get, set):SQLColumnNameStyle;

	/**
		Whether the connection is open.
	**/
	public var connected(default, null):Bool;

	/**
		Whether the connection has a transaction that has locked the database.
		A transaction opened by `begin()` without another option locks it with
		its first statement that reads or writes a table. A statement that has
		rows of a table left to read counts as a transaction too.
	**/
	public var inTransaction(get, never):Bool;

	/**
		The row id of the last row that an `INSERT` statement added on this
		connection, or 0 if there is none. The row id is the value of the
		table's `INTEGER PRIMARY KEY` column, if it has one.
	**/
	public var lastInsertRowID(default, null):Float;

	/**
		The size of a page of the database, in bytes, or 0 if the connection is
		closed.
	**/
	public var pageSize(default, null):UInt;

	/**
		How many rows the statements on this connection have changed since it
		was opened, those that triggers changed included.
	**/
	public var totalChanges(default, null):Float;

	@:noCompletion private var __cacheSize:UInt;
	@:noCompletion private var __columnNameStyle:SQLColumnNameStyle;
	@:noCompletion private var __database:SQLDatabase;
	@:noCompletion private var __hasTransaction:Bool;
	@:noCompletion private var __isAsync:Bool;
	@:noCompletion private var __isClosing:Bool;
	@:noCompletion private var __otherCloses:Array<Responder>;
	@:noCompletion private var __isLocked:Bool;
	@:noCompletion private var __schemaResults:Array<SQLSchemaResult>;
	@:noCompletion private var __statements:Array<SQLStatement>;
	@:noCompletion private var __worker:SQLWorker;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperty(SQLConnection, "isSupported", {get: function() return SQLConnection.get_isSupported()});
		untyped global.Object.defineProperties(SQLConnection.prototype, {
			"cacheSize": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_cacheSize (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_cacheSize (v); }")
			},
			"columnNameStyle": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_columnNameStyle (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_columnNameStyle (v); }")
			},
			"inTransaction": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_inTransaction (); }")
			}
		});
	}
	#end

	/**
		Creates a SQLConnection object. It is closed: `open()` or `openAsync()`
		opens a database.
	**/
	public function new()
	{
		super();

		__reset();
	}

	/**
		Collects statistics about the tables and indices of the databases, with
		which SQLite finds faster ways to run statements. They are kept in the
		database, and are not brought up to date when its rows change.

		@param resourceName The table whose indices to look at, or a database,
							as `main`, or both with a dot between them. For
							`null`, all are.
		@param responder    An object whose functions are called when the
							operation has succeeded or failed.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event analyze Dispatched when the operation has succeeded.
		@event error   Dispatched when it has failed, on an asynchronous
					   connection.
	**/
	public function analyze(resourceName:String = null, responder:Responder = null):Void
	{
		__check();
		var database = __database;
		__perform(SQLErrorOperation.ANALYZE, function() database.analyze(resourceName), SQLEvent.ANALYZE, responder);
	}

	/**
		Adds another database to the connection, so that a statement can use
		tables of both. Its tables are named with the name given here and a dot
		before their own, `name.table`, which may be left out for a table that
		no other database of the connection has. Up to ten databases can be
		added.

		@param name          The name of the database in statements.
		@param reference     The File object of the database file, which is
							 created if it does not exist, or `null` for a
							 database in memory.
		@param responder     An object whose functions are called when the
							 operation has succeeded or failed.
		@param encryptionKey The key of an encrypted database, which OpenFL
							 does not support.
		@throws ArgumentError         The name is `null` or empty, the
									  reference is no File object, or there is
									  an encryption key.
		@throws IllegalOperationError The connection is closed, or has an open
									  transaction.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event attach Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function attach(name:String, reference:Object = null, responder:Responder = null, encryptionKey:ByteArray = null):Void
	{
		__checkName(name);
		__check();
		var path = __getPath(reference);
		__checkKey(path, encryptionKey, true);
		__checkIdle();
		var database = __database;
		__perform(SQLErrorOperation.ATTACH, function() database.attach(name, path), SQLEvent.ATTACH, responder);
	}

	/**
		Opens a transaction. The changes of the statements that follow are kept
		by `commit()`, or dropped by `rollback()`; closing the connection drops
		them too. If a transaction is open that has locked the database, the
		call does nothing.

		@param option    When the database is locked, and against what: one of
						 the constants of the SQLTransactionLockType class. For
						 `null`, it is `SQLTransactionLockType.DEFERRED`.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws ArgumentError         The option is none of the constants.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event begin Dispatched when the operation has succeeded.
		@event error Dispatched when it has failed, on an asynchronous
					 connection.
	**/
	public function begin(option:SQLTransactionLockType = null, responder:Responder = null):Void
	{
		__check();
		if (inTransaction) return;
		if (option != null
			&& option != SQLTransactionLockType.DEFERRED
			&& option != SQLTransactionLockType.IMMEDIATE
			&& option != SQLTransactionLockType.EXCLUSIVE)
		{
			throw new ArgumentError("Error #3112: An invalid transaction lock type was specified.", 3112);
		}
		__hasTransaction = true;
		var database = __database;
		__perform(SQLErrorOperation.BEGIN, function() database.begin(option), SQLEvent.BEGIN, responder);
	}

	/**
		Aborts the statements of the connection that are not done. Each that
		waits for its result dispatches an `error` event, or calls the `status`
		function of its Responder object. A statement that changes rows is
		either aborted before it begins or done to its end.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed, on an asynchronous
						 connection.
		@throws IllegalOperationError The connection is closed.
		@event cancel Dispatched when the operation has succeeded, on an
					  asynchronous connection.
	**/
	public function cancel(responder:Responder = null):Void
	{
		__check();
		for (statement in __statements.copy())
		{
			statement.cancel();
		}
		if (!__isAsync) return;
		__perform(SQLEvent.CANCEL, function() {}, SQLEvent.CANCEL, responder);
	}

	/**
		Closes the connection. An open transaction is rolled back, and
		statements that are not done are aborted.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@event close Dispatched when the operation has succeeded, also if the
					 connection was closed already.
	**/
	public function close(responder:Responder = null):Void
	{
		if (__isClosing)
		{
			// Its event comes when the connection is closed too
			__otherCloses.push(responder);
			return;
		}
		if (__database == null)
		{
			__succeed(SQLEvent.CLOSE, responder);
			return;
		}
		for (statement in __statements.copy())
		{
			statement.cancel();
		}
		__isClosing = true;
		var others:Array<Responder> = [];
		__otherCloses = others;
		var succeedOthers = function()
		{
			for (other in others)
			{
				__succeed(SQLEvent.CLOSE, other);
			}
		}
		var database = __database;
		__start(SQLErrorOperation.CLOSE, function():Dynamic
		{
			database.close();
			return null;
		}, function(_)
		{
			__reset();
			__succeed(SQLEvent.CLOSE, responder);
			succeedOthers();
		}, function(error)
		{
			__reset();
			__fail(error, responder, this);
			succeedOthers();
		});
	}

	/**
		Closes the open transaction, and keeps the changes of its statements.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws IllegalOperationError The connection is closed, or no
									  transaction is open.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event commit Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function commit(responder:Responder = null):Void
	{
		__checkTransaction();
		__hasTransaction = false;
		var database = __database;
		__perform(SQLErrorOperation.COMMIT, database.commit, SQLEvent.COMMIT, responder);
	}

	/**
		Gives back the space in the database file that removed rows and tables
		have left.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws IllegalOperationError The connection is closed, or has an open
									  transaction.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event compact Dispatched when the operation has succeeded.
		@event error   Dispatched when it has failed, on an asynchronous
					   connection.
	**/
	public function compact(responder:Responder = null):Void
	{
		__check();
		__checkIdle();
		var database = __database;
		__perform(SQLErrorOperation.COMPACT, database.compact, SQLEvent.COMPACT, responder);
	}

	/**
		Removes the statistics that `analyze()` has collected.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event deanalyze Dispatched when the operation has succeeded.
		@event error     Dispatched when it has failed, on an asynchronous
						 connection.
	**/
	public function deanalyze(responder:Responder = null):Void
	{
		__check();
		var database = __database;
		__perform(SQLErrorOperation.DEANALYZE, database.deanalyze, SQLEvent.DEANALYZE, responder);
	}

	/**
		Removes a database from the connection that `attach()` added.

		@param name      The name given to `attach()`.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws ArgumentError         The name is `null` or empty.
		@throws IllegalOperationError The connection is closed, or has an open
									  transaction.
		@throws SQLError              The operation failed, on a synchronous
									  connection, such as for a name that no
									  database has.
		@event detach Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function detach(name:String, responder:Responder = null):Void
	{
		__checkName(name);
		__check();
		__checkIdle();
		var database = __database;
		__perform(SQLErrorOperation.DETACH, function() database.detach(name), SQLEvent.DETACH, responder);
	}

	/**
		Returns what a call of `loadSchema()` has read, or `null` if there is
		nothing. Each result is returned once, the newest first.

		@return The descriptions of the tables, views, indices and triggers.
	**/
	public function getSchemaResult():SQLSchemaResult
	{
		return __schemaResults.pop();
	}

	/**
		Reads the descriptions of the tables, views, indices and triggers of a
		database. `getSchemaResult()` returns them when the operation is done;
		with a Responder object, they are the argument of its `result`
		function.

		@param type                What to describe: the class SQLTableSchema,
								   SQLViewSchema, SQLIndexSchema or
								   SQLTriggerSchema, or `null` for all.
		@param name                The name of the one to describe, or `null`
								   for all. The name of a table gives its
								   indices and triggers too, if they are asked
								   for.
		@param database            The name of the database: `main`, `temp` for
								   temporary tables, or one given to
								   `attach()`.
		@param includeColumnSchema Whether to describe the columns of tables and
								   views.
		@param responder           An object whose functions are called when the
								   operation has succeeded or failed.
		@throws ArgumentError         The type is none of the classes.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection, such as for a database that
									  holds nothing of what was asked for.
		@event schema Dispatched when the operation has succeeded.
		@event error  Dispatched when it has failed, on an asynchronous
					  connection.
	**/
	public function loadSchema(type:Class<Dynamic> = null, name:String = null, database:String = "main", includeColumnSchema:Bool = true,
			responder:Responder = null):Void
	{
		__check();
		var typeName:String = null;
		if (type != null)
		{
			if (type == SQLTableSchema) typeName = "table";
			else if (type == SQLViewSchema) typeName = "view";
			else if (type == SQLIndexSchema) typeName = "index";
			else if (type == SQLTriggerSchema) typeName = "trigger";
			else throw new ArgumentError("Error #3111: An invalid schema type was specified.", 3111);
		}
		var source = __database;
		__start(SQLErrorOperation.SCHEMA, function():Dynamic return source.loadSchema(typeName, name, database, includeColumnSchema),
			function(result:Dynamic)
			{
				if (responder != null)
				{
					__call(responder.__result, result);
					return;
				}
				__schemaResults.push(result);
				dispatchEvent(new SQLEvent(SQLEvent.SCHEMA));
			}, function(error) __fail(error, responder, this));
	}

	/**
		Opens a database synchronously: the operations of the connection, this
		one included, are done when their calls return.

		@param reference     The File object of the database file, or `null` for
							 a database in memory, which lasts until the
							 connection is closed.
		@param openMode      Whether the file is created and can be changed: one
							 of the constants of the SQLMode class.
		@param autoCompact   Whether a new database file gives back the space of
							 what is removed at once. It has no effect on a file
							 that exists.
		@param pageSize      The size of a page of a new database file, in
							 bytes: a power of two from 512 to 32768.
		@param encryptionKey The key of an encrypted database, which OpenFL does
							 not support.
		@throws ArgumentError         The reference is no File object, the mode
									  or the page size is not valid, or there is
									  an encryption key for a new database.
		@throws IllegalOperationError The connection is open.
		@throws SQLError              The operation failed, or the target has no
									  SQL databases.
		@event open Dispatched when the operation has succeeded.
	**/
	public function open(reference:Object = null, openMode:SQLMode = CREATE, autoCompact:Bool = false, pageSize:Int = 1024,
			encryptionKey:ByteArray = null):Void
	{
		__open(false, reference, openMode, null, autoCompact, pageSize, encryptionKey);
	}

	/**
		Opens a database asynchronously: the operations of the connection, this
		one included, are done one after the other on another thread, and
		dispatch an event when they are done.

		@param reference     The File object of the database file, or `null` for
							 a database in memory, which lasts until the
							 connection is closed.
		@param openMode      Whether the file is created and can be changed: one
							 of the constants of the SQLMode class.
		@param responder     An object whose functions are called when the
							 operation has succeeded or failed.
		@param autoCompact   Whether a new database file gives back the space of
							 what is removed at once. It has no effect on a file
							 that exists.
		@param pageSize      The size of a page of a new database file, in
							 bytes: a power of two from 512 to 32768.
		@param encryptionKey The key of an encrypted database, which OpenFL does
							 not support.
		@throws ArgumentError         The reference is no File object, the mode
									  or the page size is not valid, or there is
									  an encryption key for a new database.
		@throws IllegalOperationError The connection is open.
		@throws SQLError              The target has no SQL databases.
		@event open  Dispatched when the operation has succeeded.
		@event error Dispatched when it has failed.
	**/
	public function openAsync(reference:Object = null, openMode:SQLMode = CREATE, responder:Responder = null, autoCompact:Bool = false, pageSize:Int = 1024,
			encryptionKey:ByteArray = null):Void
	{
		__open(true, reference, openMode, responder, autoCompact, pageSize, encryptionKey);
	}

	/**
		Changes the key of an encrypted database. OpenFL opens no encrypted
		database, so the operation always fails.

		@param newEncryptionKey The new key, of 16 bytes.
		@param responder        An object whose functions are called when the
								operation has succeeded or failed.
		@throws ArgumentError         The key is `null` or has another length.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event error Dispatched when the operation has failed, on an
					 asynchronous connection.
	**/
	public function reencrypt(newEncryptionKey:ByteArray, responder:Responder = null):Void
	{
		__check();
		if (newEncryptionKey == null) throw new ArgumentError("Error #2007: Parameter newEncryptionKey must be non-null.", 2007);
		__checkKeySize(newEncryptionKey);
		__perform(SQLErrorOperation.REENCRYPT, function() throw SQLFailure.createPlain(3143), SQLEvent.REENCRYPT, responder);
	}

	/**
		Removes a savepoint, and those set after it. The changes since it was
		set are kept as part of the transaction. If the savepoint has opened the
		transaction, the changes are written to the database.

		@param name      The name given to `setSavepoint()`, or `null` for the
						 last one that was set without a name.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws ArgumentError         The name is empty.
		@throws IllegalOperationError The connection is closed, or no
									  transaction is open.
		@throws SQLError              The operation failed, on a synchronous
									  connection, such as for a name that no
									  savepoint has.
		@event releaseSavepoint Dispatched when the operation has succeeded.
		@event error            Dispatched when it has failed, on an
								asynchronous connection.
	**/
	public function releaseSavepoint(name:String = null, responder:Responder = null):Void
	{
		__checkTransaction();
		__checkSavepoint(name);
		var database = __database;
		__perform(SQLErrorOperation.RELEASE_SAVEPOINT, function() database.releaseSavepoint(name), SQLEvent.RELEASE_SAVEPOINT, responder);
	}

	/**
		Closes the open transaction, and drops the changes of its statements.

		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws IllegalOperationError The connection is closed, or no
									  transaction is open.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event rollback Dispatched when the operation has succeeded.
		@event error    Dispatched when it has failed, on an asynchronous
						connection.
	**/
	public function rollback(responder:Responder = null):Void
	{
		__checkTransaction();
		__hasTransaction = false;
		var database = __database;
		__perform(SQLErrorOperation.ROLLBACK, database.rollback, SQLEvent.ROLLBACK, responder);
	}

	/**
		Drops the changes since a savepoint was set. The transaction stays open.
		A savepoint with a name can be gone back to again; one without is used
		up.

		@param name      The name given to `setSavepoint()`, or `null` for the
						 last one that was set without a name.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws ArgumentError         The name is empty.
		@throws IllegalOperationError The connection is closed, or no
									  transaction is open.
		@throws SQLError              The operation failed, on a synchronous
									  connection, such as for a name that no
									  savepoint has.
		@event rollbackToSavepoint Dispatched when the operation has succeeded.
		@event error               Dispatched when it has failed, on an
								   asynchronous connection.
	**/
	public function rollbackToSavepoint(name:String = null, responder:Responder = null):Void
	{
		__checkTransaction();
		__checkSavepoint(name);
		var database = __database;
		__perform(SQLErrorOperation.ROLLBACK_TO_SAVEPOINT, function() database.rollbackToSavepoint(name), SQLEvent.ROLLBACK_TO_SAVEPOINT, responder);
	}

	/**
		Marks a point in the transaction, to which `rollbackToSavepoint()` goes
		back. If no transaction is open, one is opened.

		@param name      A name for the savepoint, or `null`.
		@param responder An object whose functions are called when the operation
						 has succeeded or failed.
		@throws ArgumentError         The name is empty.
		@throws IllegalOperationError The connection is closed.
		@throws SQLError              The operation failed, on a synchronous
									  connection.
		@event setSavepoint Dispatched when the operation has succeeded.
		@event error        Dispatched when it has failed, on an asynchronous
							connection.
	**/
	public function setSavepoint(name:String = null, responder:Responder = null):Void
	{
		__check();
		__checkSavepoint(name);
		__hasTransaction = true;
		var database = __database;
		__perform(SQLErrorOperation.SET_SAVEPOINT, function() database.setSavepoint(name), SQLEvent.SET_SAVEPOINT, responder);
	}

	@:noCompletion private function __call(method:Dynamic, value:Dynamic):Void
	{
		if (method != null) method(value);
	}

	@:noCompletion private function __check():Void
	{
		if (!connected || __isClosing)
		{
			throw new IllegalOperationError("Error #3104: A SQLConnection must be open to perform this operation.", 3104);
		}
	}

	@:noCompletion private function __checkIdle():Void
	{
		if (inTransaction)
		{
			throw new IllegalOperationError("Error #3103: Operation cannot be performed while there is an open transaction on this connection.", 3103);
		}
	}

	/**
		Refuses a key for a database that would have to be encrypted. An empty
		file is one of those only if `isEmptyNew` is set.
	**/
	@:noCompletion private function __checkKey(path:String, key:ByteArray, isEmptyNew:Bool):Void
	{
		if (key == null) return;
		__checkKeySize(key);
		#if sys
		if (path != null && FileSystem.exists(path) && !(isEmptyNew && FileSystem.stat(path).size == 0)) return;
		#end
		throw new ArgumentError("Error #3141: The requested database configuration is not supported.", 3141);
	}

	@:noCompletion private function __checkKeySize(key:ByteArray):Void
	{
		if (key.length != 16)
		{
			throw new ArgumentError("Error #3140: The encryption key size specified was not valid for this operation. Keys must be exactly 16 bytes in length",
				3140);
		}
	}

	@:noCompletion private function __checkName(name:String):Void
	{
		if (name == null || name == "")
		{
			throw new ArgumentError("Error #3102: Name argument specified was invalid. It must not be null or empty.", 3102);
		}
	}

	@:noCompletion private function __checkSavepoint(name:String):Void
	{
		if (name == "") throw new ArgumentError("Error #3141: The requested database configuration is not supported.", 3141);
	}

	@:noCompletion private function __checkTransaction():Void
	{
		__check();
		if (!__hasTransaction && !inTransaction)
		{
			throw new IllegalOperationError("Error #3105: Operation is only allowed if a connection has an open transaction.", 3105);
		}
	}

	@:noCompletion private function __dispatchChanges(changes:Array<SQLChange>):Void
	{
		for (change in changes)
		{
			dispatchEvent(new SQLUpdateEvent(change.kind, false, false, change.table, change.rowID));
		}
	}

	/**
		Tells of an error in the way of the connection's mode: a Responder
		object, an event of `target`, or the error itself.
	**/
	@:noCompletion private function __fail(error:SQLError, responder:Responder, target:EventDispatcher):Void
	{
		if (responder != null)
		{
			__call(responder.__status, error);
			return;
		}
		if (!__isAsync) throw error;

		var event:ErrorEvent = new SQLErrorEvent(SQLErrorEvent.ERROR, false, false, error);
		if (target.hasEventListener(event.type))
		{
			target.dispatchEvent(event);
			return;
		}
		// An error with no listener is an uncaught one, as in AIR
		var uncaught = new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR, true, true, event);
		var loaderInfo = Lib.current.__loaderInfo;
		if (loaderInfo != null) loaderInfo.uncaughtErrorEvents.dispatchEvent(uncaught);
		if (!uncaught.isDefaultPrevented()) Log.warn(event.toString());
	}

	@:noCompletion private function __finish(task:SQLTask):Void
	{
		__isLocked = task.isLocked;
		lastInsertRowID = task.lastInsertRowID;
		totalChanges = task.totalChanges;
		if (task.error == null)
		{
			task.succeed(task.result);
			return;
		}
		// What was taken for done when it was called was not. Later operations may
		// wait on an asynchronous connection, and AIR leaves it at that there too
		if (!__isAsync && task.operation != SQLErrorOperation.EXECUTE) __hasTransaction = task.isInTransaction;
		task.fail(task.error);
	}

	@:noCompletion private function __getPath(reference:Object):String
	{
		if (reference == null) return null;
		#if sys
		if ((reference is File)) return (reference : File).nativePath;
		#end
		throw new ArgumentError("Error #3113: Reference specified is not of type File.", 3113);
	}

	/**
		Whether anyone is told of the rows that statements change. SQLite has to
		note each of them for it.
	**/
	@:noCompletion private function __hasUpdateListener():Bool
	{
		return hasEventListener(SQLUpdateEvent.INSERT) || hasEventListener(SQLUpdateEvent.UPDATE) || hasEventListener(SQLUpdateEvent.DELETE);
	}

	@:noCompletion private function __open(isAsync:Bool, reference:Object, openMode:SQLMode, responder:Responder, autoCompact:Bool, pageSize:Int,
			encryptionKey:ByteArray):Void
	{
		if (!isSupported) throw SQLFailure.createPlain(3134).toError(SQLErrorOperation.OPEN);
		if (__database != null) throw new IllegalOperationError("Error #3101: Database connection is already open.", 3101);
		var path = __getPath(reference);
		if (openMode != SQLMode.CREATE && openMode != SQLMode.READ && openMode != SQLMode.UPDATE)
		{
			throw new ArgumentError("Error #3114: An invalid open mode was specified.", 3114);
		}
		if (pageSize < 512 || pageSize > 32768 || pageSize & 7 != 0)
		{
			throw new ArgumentError("Error #3139: The page size specified was not valid for this operation.", 3139);
		}
		// SQLite passes over one that it cannot use, and AIR does not say so
		if (pageSize & (pageSize - 1) != 0) pageSize = 1024;
		__checkKey(path, encryptionKey, false);

		var database = new SQLDatabase();
		__database = database;
		__isAsync = isAsync;
		if (isAsync)
		{
			__worker = new SQLWorker(database);
			Lib.current.addEventListener(Event.ENTER_FRAME, __onEnterFrame);
		}
		__start(SQLErrorOperation.OPEN, function():Dynamic
		{
			database.open(path, openMode, autoCompact, pageSize, encryptionKey != null);
			return null;
		}, function(_)
		{
			connected = true;
			this.autoCompact = database.isAutoCompact;
			this.pageSize = database.pageSize;
			__cacheSize = DEFAULT_CACHE_SIZE;
			__succeed(SQLEvent.OPEN, responder);
		}, function(error)
		{
			__reset();
			__fail(error, responder, this);
		});
	}

	/**
		Does an operation that has no result but its event.
	**/
	@:noCompletion private function __perform(operation:String, work:Void->Void, type:String, responder:Responder):Void
	{
		__start(operation, function():Dynamic
		{
			work();
			return null;
		}, function(_) __succeed(type, responder), function(error) __fail(error, responder, this));
	}

	@:noCompletion private function __reset():Void
	{
		autoCompact = false;
		connected = false;
		__isLocked = false;
		lastInsertRowID = 0;
		pageSize = 0;
		totalChanges = 0;
		__cacheSize = 0;
		__columnNameStyle = SQLColumnNameStyle.DEFAULT;
		__database = null;
		__hasTransaction = false;
		__isClosing = false;
		__schemaResults = [];
		__statements = [];
		if (__worker != null)
		{
			__worker.stop();
			__worker = null;
			Lib.current.removeEventListener(Event.ENTER_FRAME, __onEnterFrame);
		}
	}

	/**
		Does the work of an operation now, or on the connection's thread.
	**/
	@:noCompletion private function __start(operation:String, work:Void->Dynamic, succeed:Dynamic->Void, fail:SQLError->Void):Void
	{
		var task = new SQLTask(operation, work, succeed, fail);
		if (__worker != null)
		{
			__worker.add(task);
			return;
		}
		task.run(__database);
		__finish(task);
	}

	@:noCompletion private function __succeed(type:String, responder:Responder):Void
	{
		var event = new SQLEvent(type);
		if (responder != null)
		{
			__call(responder.__result, event);
		}
		else
		{
			dispatchEvent(event);
		}
	}

	// Event Handlers
	@:noCompletion private function __onEnterFrame(event:Event):Void
	{
		// A listener can close the connection, and open another
		while (__worker != null)
		{
			var task = __worker.getFinished();
			if (task == null) return;
			__finish(task);
		}
	}

	// Get & Set Methods
	@:noCompletion private function get_cacheSize():UInt
	{
		return __cacheSize;
	}

	@:noCompletion private function set_cacheSize(value:UInt):UInt
	{
		__check();
		var database = __database;
		__start(SQLErrorOperation.EXECUTE, function():Dynamic
		{
			database.setCacheSize(value);
			return null;
		}, function(_) {}, null);
		return __cacheSize = value;
	}

	@:noCompletion private function get_columnNameStyle():SQLColumnNameStyle
	{
		return __columnNameStyle;
	}

	@:noCompletion private function set_columnNameStyle(value:SQLColumnNameStyle):SQLColumnNameStyle
	{
		__check();
		if (value == null) throw new TypeError("Error #2007: Parameter columnNameStyle must be non-null.", 2007);
		if (value != SQLColumnNameStyle.LONG && value != SQLColumnNameStyle.SHORT) value = SQLColumnNameStyle.DEFAULT;
		var database = __database;
		__start(SQLErrorOperation.EXECUTE, function():Dynamic
		{
			database.setColumnNameStyle(value);
			return null;
		}, function(_) {}, null);
		return __columnNameStyle = value;
	}

	@:noCompletion private function get_inTransaction():Bool
	{
		if (__isLocked) return true;
		for (statement in __statements)
		{
			if (statement.__readsTable) return true;
		}
		return false;
	}

	@:noCompletion private static function get_isSupported():Bool
	{
		return SQLDatabase.isSupported;
	}
}
#else
#if air
typedef SQLConnection = flash.data.SQLConnection;
#end
#end

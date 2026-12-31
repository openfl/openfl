package;

#if (cpp || neko || air)
import openfl.data.SQLConnection;
import openfl.data.SQLMode;
import openfl.data.SQLResult;
import openfl.data.SQLSchemaResult;
import openfl.data.SQLStatement;
import openfl.data.SQLTableSchema;
import openfl.display.LoaderInfo;
import openfl.errors.SQLError;
import openfl.events.Event;
import openfl.events.SQLErrorEvent;
import openfl.events.SQLEvent;
import openfl.events.SQLUpdateEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.filesystem.File;
import openfl.net.Responder;
import openfl.Lib;
import utest.Assert;
import utest.Async;

/**
	An asynchronous connection. The expected values are those of AIR 32, where
	these tests run too.
**/
class SQLConnectionAsyncTest extends SQLTest
{
	private static inline var CLOSED:String = "IllegalOperationError Error #3104: A SQLConnection must be open to perform this operation.";
	private static inline var NO_TRANSACTION:String = "IllegalOperationError Error #3105: Operation is only allowed if a connection has an open transaction.";
	private static inline var ABORTED:String = "SQLError 3118 -1  []";

	private var connection:SQLConnection;
	private var folder:File;
	private var busy:SQLStatement;
	private var log:Array<String>;
	private var steps:Array<Void->Void>;

	// AIR collects a statement that nobody holds, even if it is running
	private var statements:Array<SQLStatement>;

	public function setup():Void
	{
		connection = new SQLConnection();
		log = [];
		statements = [];
		steps = null;
		for (type in [
			"open", "begin", "commit", "rollback", "setSavepoint", "releaseSavepoint", "rollbackToSavepoint", "attach", "detach", "analyze", "deanalyze",
			"compact", "cancel", "schema", "close"
		])
		{
			connection.addEventListener(type, function(event:Event) __finish(event.type));
		}
		connection.addEventListener(SQLUpdateEvent.INSERT, function(event:SQLUpdateEvent) log.push("insert " + event.table + " " + event.rowID));
		connection.addEventListener(SQLErrorEvent.ERROR, function(event:SQLErrorEvent)
		{
			__finish("error " + event.error.operation + " " + SQLTest.describeError(event.error));
		});
	}

	public function teardown():Void
	{
		steps = null;
		if (folder != null)
		{
			folder.deleteDirectory(true);
			folder = null;
		}
	}

	@:timeout(10000)
	public function test_open(async:Async):Void
	{
		connection.openAsync();
		#if !flash
		// AIR takes operations as soon as its other thread has opened the database,
		// and opens it twice
		Assert.isFalse(connection.connected);
		Assert.equals(0, connection.cacheSize);
		Assert.equals(CLOSED, __getError(function() connection.begin()));
		Assert.equals(CLOSED, __getError(function() connection.cacheSize = 5));
		Assert.equals(CLOSED, __getError(function() __add("select 1 as a").execute()));
		Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.openAsync()));
		Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.open()));
		#end
		__once(SQLEvent.OPEN, function()
		{
			Assert.isTrue(connection.connected);
			Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.openAsync()));
			Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.open()));
			Assert.equals(2000, connection.cacheSize);
			Assert.equals(1024, connection.pageSize);
			connection.cacheSize = 77;
			Assert.equals(77, connection.cacheSize);
			connection.close();
			Assert.isTrue(connection.connected);
			#if !flash
			// AIR takes further operations
			Assert.equals(CLOSED, __getError(function() connection.begin()));
			Assert.equals(CLOSED, __getError(function() __add("select 1 as a").execute()));
			#end
		});
		__once(SQLEvent.CLOSE, function()
		{
			Assert.isFalse(connection.connected);
			Assert.equals(0, connection.cacheSize);
			Assert.equals("open, close", log.join(", "));
			async.done();
		});
	}

	@:timeout(10000)
	public function test_open_with_responder(async:Async):Void
	{
		connection.openAsync(null, SQLMode.CREATE, new Responder(function(event:Dynamic)
		{
			Assert.equals("open", (event : SQLEvent).type);
			Assert.isTrue(connection.connected);
			Assert.equals(2048, connection.pageSize);
			connection.close(new Responder(function(event:Dynamic)
			{
				Assert.equals("close", (event : SQLEvent).type);
				Assert.isFalse(connection.connected);
				Assert.equals("", log.join(", "));
				async.done();
			}));
		}), false, 2048);
	}

	@:timeout(10000)
	public function test_open_failure(async:Async):Void
	{
		Assert.equals("ArgumentError Error #3113: Reference specified is not of type File.", __getError(function() connection.openAsync("a.db")));
		Assert.equals("ArgumentError Error #3114: An invalid open mode was specified.", __getError(function() connection.openAsync(null, cast "bad")));
		Assert.equals("ArgumentError Error #3139: The page size specified was not valid for this operation.",
			__getError(function() connection.openAsync(null, SQLMode.CREATE, null, false, 5)));
		folder = File.createTempDirectory();
		folder.createDirectory();
		var file = folder.resolvePath("a.db");
		connection.openAsync(file, SQLMode.READ);
		__once(SQLErrorEvent.ERROR, function()
		{
			Assert.equals("error open SQLError 3125 1001 Connection closed. []", log.join(", "));
			Assert.isFalse(connection.connected);
			connection.openAsync(file, SQLMode.UPDATE, new Responder(null, function(error:Dynamic)
			{
				Assert.equals("SQLError 3125 1001 Connection closed. []", SQLTest.describeError(error));
				Assert.equals(1, log.length);
				connection.openAsync(file);
				__once(SQLEvent.OPEN, function()
				{
					Assert.isTrue(file.exists);
					connection.close();
				});
				__once(SQLEvent.CLOSE, function() async.done());
			}));
		});
	}

	#if !flash
	// In AIR, this fails at times: begin() and commit() look at a transaction
	// that the other thread is in the middle of
	@:timeout(10000)
	public function test_operations_in_a_row(async:Async):Void
	{
		__open(function()
		{
			var create = __add("create table t(a)");
			var insert = __add("insert into t values(1)");
			var insert2 = __add("insert into t values(2)");
			var select = __add("select a from t");
			create.execute();
			Assert.isTrue(create.executing);
			Assert.equals("IllegalOperationError Error #3110: Operation cannot be performed while SQLStatement.executing is true.",
				__getError(function() create.execute()));
			Assert.equals("IllegalOperationError Error #3106: Property cannot be changed while SQLStatement.executing is true.",
				__getError(function() create.text = "x"));
			connection.begin();
			insert.execute();
			connection.commit();
			Assert.isFalse(connection.inTransaction);
			Assert.equals(NO_TRANSACTION, __getError(function() connection.commit()));
			connection.begin("immediate");
			insert2.execute();
			connection.setSavepoint("x");
			connection.releaseSavepoint("x");
			connection.rollback();
			select.execute();
			Assert.isNull(select.getResult());
			Assert.equals("", log.join(", "));
			__onceOf(select, SQLEvent.RESULT, function() connection.close());
		}, function()
		{
			Assert.equals([
				"0: null 0 0 true", "begin", "insert t 1", "1: null 1 1 true", "commit", "begin", "insert t 2", "2: null 1 2 true", "setSavepoint",
				"releaseSavepoint", "rollback", "3: [{a: 1}] 0 0 true", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	#end

	@:timeout(10000)
	public function test_close_aborts_waiting_statements(async:Async):Void
	{
		__open(function()
		{
			__keepBusy();
			__add("create table t(a)").execute();
			connection.analyze();
			__add("insert into t values(1)").execute();
			connection.close();
			Assert.equals("", log.join(", "));
		}, function()
		{
			Assert.isFalse(statements[1].executing);
			Assert.equals("0: " + ABORTED + ", analyze, 1: " + ABORTED + ", close", log.join(", "));
		}, async);
	}

	@:timeout(10000)
	public function test_transaction(async:Async):Void
	{
		var insert:SQLStatement = null;
		__openForSteps([
			function() __add("create table t(a)").execute(),
			function() connection.begin(),
			function()
			{
				Assert.isFalse(connection.inTransaction);
				insert = __add("insert into t values(1)");
				insert.execute();
			},
			function()
			{
				Assert.isTrue(connection.inTransaction);
				Assert.isFalse(insert.executing);
				Assert.equals(1.0, connection.totalChanges);
				Assert.equals(1.0, connection.lastInsertRowID);
				Assert.equals("IllegalOperationError Error #3103: Operation cannot be performed while there is an open transaction on this connection.",
					__getError(function() connection.compact()));
				// nothing comes of it
				connection.begin();
				connection.rollback();
			},
			function()
			{
				Assert.isFalse(connection.inTransaction);
				Assert.equals(NO_TRANSACTION, __getError(function() connection.rollback()));
				connection.setSavepoint("a");
			},
			function() insert.execute(),
			function() connection.rollbackToSavepoint("a"),
			function() connection.releaseSavepoint("a"),
			function()
			{
				Assert.isFalse(connection.inTransaction);
				__add("select count(*) as n from t").execute();
			}
		], [
			"0: null 0 0 true", "begin", "insert t 1", "1: null 1 1 true", "rollback", "setSavepoint", "insert t 1", "1: null 1 1 true",
			"rollbackToSavepoint", "releaseSavepoint", "2: [{n: 0}] 0 0 true"
		], async);
	}

	@:timeout(10000)
	public function test_errors(async:Async):Void
	{
		var bad:SQLStatement = null;
		var event:SQLErrorEvent = null;
		__openForSteps([
			function()
			{
				bad = __add("select * from nosuch");
				bad.addEventListener(SQLErrorEvent.ERROR, function(e:SQLErrorEvent) event = e);
				bad.execute();
				Assert.isTrue(bad.executing);
			},
			function()
			{
				Assert.isFalse(bad.executing);
				Assert.isNull(bad.getResult());
				connection.detach("nosuch");
			},
			function()
			{
				Assert.equals(3115, event.errorID);
				Assert.equals("Error #3115: SQL Error.", event.text);
				Assert.isFalse(event.bubbles);
				Assert.isFalse(event.cancelable);
				Assert.equals("execute", (cast event.error.operation : String));
				connection.begin();
			},
			function() connection.begin(),
			function() connection.analyze("nosuch"),
			function() connection.commit(),
			function() connection.loadSchema(null, "nosuch"),
			function() connection.compact()
		], [
			"0: SQLError 3115 2013 no such table: 'nosuch' [nosuch]", "error detach SQLError 3115 2408 no such database: 'nosuch' [nosuch]", "begin",
			"error begin SQLError 3115 2509 cannot start a transaction within a transaction []",
			"error analyze SQLError 3115 2013 no such table: 'nosuch' [nosuch]", "commit",
			"error schema SQLError 3115 1008 The schema object with name 'nosuch' in database 'main' was not found. [nosuch, main]", "compact"
		], async);
	}

	@:timeout(10000)
	public function test_failure_of_begin_and_commit(async:Async):Void
	{
		folder = File.createTempDirectory();
		folder.createDirectory();
		var file = folder.resolvePath("a.db");
		var other = new SQLConnection();
		other.open(file);
		__run(other, "create table t(a)");
		__openForSteps([
			function()
			{
				other.begin("exclusive");
				connection.begin("immediate");
			},
			function()
			{
				Assert.isFalse(connection.inTransaction);
				// not refused at once
				connection.rollback();
			},
			function()
			{
				other.commit();
				other.begin();
				__run(other, "select * from t");
				connection.begin("immediate");
			},
			function() __add("insert into t values(1)").execute(),
			// another connection reads
			function() connection.commit(),
			function()
			{
				Assert.isTrue(connection.inTransaction);
				other.commit();
				other.close();
				connection.commit();
			}
		], [
			"error begin SQLError 3119 -1  []", "error rollback SQLError 3115 2510 cannot rollback - no transaction is active []", "begin", "insert t 1", "0: null 1 1 true", "error commit SQLError 3119 -1  []", "commit"
		], async, file);
	}

	@:timeout(10000)
	public function test_responders(async:Async):Void
	{
		__openForSteps([
			function() __add("create table t(a)").execute(-1, __getResponder()),
			function() __add("insert into t values(5)").execute(-1, __getResponder()),
			function() __add("select a from t").execute(-1, __getResponder()),
			function() __add("select b from t").execute(-1, __getResponder()),
			function() connection.begin(null, __getResponder()),
			function() connection.commit(__getResponder()),
			function() connection.detach("nosuch", __getResponder()),
			function() connection.cancel(__getResponder()),
			function()
			{
				for (statement in statements)
				{
					Assert.isNull(statement.getResult());
				}
				// nobody is told, but what is next waits for it
				connection.analyze(null, new Responder(null, null));
				__add("select a from t").execute(-1, __getResponder());
			},
			// AIR throws an error if it is still analyzing, in a transaction of its own
			function() connection.deanalyze(__getResponder())
		], [
			"result null 0 0 true", "insert t 1", "result null 1 1 true", "result [{a: 5}] 0 0 true",
			"status SQLError 3115 2036 no such column: 'b' [b]", "result begin", "result commit",
			"status SQLError 3115 2408 no such database: 'nosuch' [nosuch]", "result cancel",
			"result [{a: 5}] 0 0 true", "result deanalyze"
		], async);
	}

	@:timeout(10000)
	public function test_cancel(async:Async):Void
	{
		__open(function()
		{
			__keepBusy();
			__add("create table t(a)").execute();
			__add("select 1 as a").execute(-1, __getResponder());
			connection.cancel();
			__once(SQLEvent.CANCEL, function() connection.close());
		}, function()
		{
			Assert.equals([
				"0: " + ABORTED, "status " + ABORTED, "cancel", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	@:timeout(10000)
	public function test_pages(async:Async):Void
	{
		__open(function()
		{
			var select = __add("select 1 as a union select 2 union select 3 union select 4 union select 5");
			select.execute(1);
			select.next(1);
			select.next(2);
			var count = 0;
			select.addEventListener(SQLEvent.RESULT, function(_)
			{
				switch (++count)
				{
					case 3:
						Assert.isTrue(select.executing);
						select.next();
					case 4:
						Assert.isFalse(select.executing);
						Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
							__getError(function() select.next()));
						select.execute(5);
					case 5:
						select.next(5, new Responder(function(result:Dynamic)
						{
							log.push("result " + __describeResult(result));
							connection.close();
						}));
				}
			});
		}, function()
		{
			Assert.equals([
				"0: [{a: 1}] 0 0 false", "0: [{a: 2}] 0 0 false", "0: [{a: 3}, {a: 4}] 0 0 false", "0: [{a: 5}] 0 0 true",
				"0: [{a: 1}, {a: 2}, {a: 3}, {a: 4}, {a: 5}] 0 0 false", "result null 0 0 true", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	@:timeout(10000)
	public function test_execute_again(async:Async):Void
	{
		__openForSteps([
			function() __add("create table t(a)").execute(),
			function() __add("insert into t select 1 union select 2").execute(),
			function() __add("select nosuch").execute(),
			function()
			{
				Assert.isFalse(statements[2].executing);
				statements[2].text = "select a from t";
				statements[2].execute(1);
				Assert.isTrue(statements[2].executing);
				Assert.isFalse(connection.inTransaction);
			},
			function()
			{
				Assert.isTrue(connection.inTransaction);
				statements[2].cancel();
				Assert.isFalse(statements[2].executing);
				Assert.isFalse(connection.inTransaction);
				statements[2].execute(1);
				Assert.isFalse(connection.inTransaction);
			},
			function()
			{
				Assert.isTrue(connection.inTransaction);
				statements[2].next();
				Assert.isTrue(connection.inTransaction);
			},
			function()
			{
				Assert.isFalse(connection.inTransaction);
				statements[2].execute(1);
				Assert.isFalse(connection.inTransaction);
			}
		], [
			"0: null 0 0 true", "insert t 1", "insert t 2", "1: null 2 2 true", "2: SQLError 3115 2036 no such column: 'nosuch' [nosuch]",
			"2: [{a: 1}] 0 0 false", "2: [{a: 1}] 0 0 false", "2: [{a: 2}] 0 0 true", "2: [{a: 1}] 0 0 false"
		], async);
	}

	@:timeout(10000)
	public function test_cancel_of_waiting_statement(async:Async):Void
	{
		__open(function()
		{
			__add("create table t(a)").execute();
			__keepBusy();
			var insert = __add("insert into t values(1)");
			insert.execute();
			insert.cancel();
			Assert.isTrue(insert.executing);
			var select = __add("select count(*) as n from t");
			select.execute();
			__onceOf(insert, SQLErrorEvent.ERROR, function()
			{
				Assert.isFalse(insert.executing);
				insert.execute();
				__onceOf(insert, SQLEvent.RESULT, function() connection.close());
			});
		}, function()
		{
			Assert.equals([
				"0: null 0 0 true", "1: " + ABORTED, "2: [{n: 0}] 0 0 true", "insert t 1", "1: null 1 1 true", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	@:timeout(10000)
	public function test_cancel_between_pages(async:Async):Void
	{
		__open(function()
		{
			__add("create table t(a)").execute();
			__add("insert into t select 1 union select 2").execute();
			var select = __add("select a from t");
			select.execute(1);
			__onceOf(select, SQLEvent.RESULT, function()
			{
				Assert.isTrue(select.executing);
				Assert.isTrue(connection.inTransaction);
				select.cancel();
				Assert.isFalse(select.executing);
				Assert.isFalse(connection.inTransaction);
				Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
					__getError(function() select.next()));
				select.execute(1);
				__onceOf(select, SQLEvent.RESULT, function()
				{
					connection.cancel();
					Assert.isFalse(select.executing);
					__once("cancel", function() connection.close());
				});
			});
		}, function()
		{
			Assert.equals([
				"0: null 0 0 true", "insert t 1", "insert t 2", "1: null 2 2 true", "2: [{a: 1}] 0 0 false", "2: [{a: 1}] 0 0 false", "cancel", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	@:timeout(10000)
	public function test_close_and_open_again(async:Async):Void
	{
		var opened = 0;
		connection.openAsync();
		connection.addEventListener(SQLEvent.OPEN, function(_)
		{
			opened++;
			if (opened == 1) __add("create table t(a)").execute();
			var select = __add("select * from t");
			select.execute();
			__onceOf(select, opened == 1 ? SQLEvent.RESULT : SQLErrorEvent.ERROR, function()
			{
				connection.begin();
				__once(SQLEvent.BEGIN, function() connection.close());
			});
		});
		connection.addEventListener(SQLEvent.CLOSE, function(_)
		{
			if (opened == 1)
			{
				connection.openAsync();
				return;
			}
			Assert.equals([
				"open", "0: null 0 0 true", "1: null 0 0 true", "begin", "close", "open", "2: SQLError 3115 2013 no such table: 't' [t]", "begin", "close"
			].join("\n"), log.join("\n"));
			async.done();
		});
	}

	/**
		Each call has an event, which comes when the connection is closed.
	**/
	@:timeout(10000)
	public function test_close_twice(async:Async):Void
	{
		var connected = [];
		connection.openAsync();
		connection.addEventListener(SQLEvent.CLOSE, function(_) connected.push(connection.connected));
		__once(SQLEvent.OPEN, function()
		{
			connection.close();
			connection.close();
			Assert.equals("open", log.join(", "));
		});
		__once(SQLEvent.CLOSE, function()
		{
			haxe.Timer.delay(function()
			{
				Assert.equals("open, close, close", log.join(", "));
				Assert.equals("false, false", connected.join(", "));
				async.done();
			}, 200);
		});
	}

	@:timeout(10000)
	public function test_open_synchronously_after_close(async:Async):Void
	{
		connection.openAsync();
		__once(SQLEvent.OPEN, function() connection.close());
		__once(SQLEvent.CLOSE, function()
		{
			connection.open();
			__check(connection, "select 1 as a", null, "[{a: 1}] 0 0");
			Assert.equals(NO_TRANSACTION, __getError(function() connection.commit()));
			connection.close();
			Assert.equals("open, close, open, close", log.join(", "));
			async.done();
		});
	}

	@:timeout(10000)
	public function test_loadSchema(async:Async):Void
	{
		__open(function()
		{
			__add("create table t(a string)").execute();
			connection.loadSchema();
			Assert.isNull(connection.getSchemaResult());
			connection.loadSchema(SQLTableSchema, null, "main", true, new Responder(function(result:Dynamic)
			{
				log.push("result of " + (result : SQLSchemaResult).tables[0].name);
				connection.close();
			}));
			__once("schema", function()
			{
				var result = connection.getSchemaResult();
				Assert.equals("string", result.tables[0].columns[0].dataType);
				Assert.isNull(connection.getSchemaResult());
			});
		}, function()
		{
			Assert.equals("0: null 0 0 true, schema, result of t, close", log.join(", "));
		}, async);
	}

	#if !flash
	@:timeout(10000)
	public function test_error_without_listener(async:Async):Void
	{
		var bare = new SQLConnection();
		var uncaught = function(event:UncaughtErrorEvent)
		{
			Assert.isTrue(event.bubbles);
			Assert.isTrue(event.cancelable);
			event.preventDefault();
			log.push("uncaught " + SQLTest.describeError((event.error : SQLErrorEvent).error));
		}
		if (Lib.current.loaderInfo == null) @:privateAccess Lib.current.__loaderInfo = LoaderInfo.create(null);
		var events = Lib.current.loaderInfo.uncaughtErrorEvents;
		events.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, uncaught);
		bare.addEventListener(SQLEvent.OPEN, function(_)
		{
			bare.detach("nosuch");
			bare.close();
		});
		bare.addEventListener(SQLEvent.CLOSE, function(_)
		{
			events.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, uncaught);
			Assert.equals("uncaught SQLError 3115 2408 no such database: 'nosuch' [nosuch]", log.join(", "));
			async.done();
		});
		bare.openAsync();
	}
	#end

	/**
		Opens a database in memory, calls `run`, which has to close it, and then
		`check`.
	**/
	private function __open(run:Void->Void, check:Void->Void, async:Async):Void
	{
		__once(SQLEvent.OPEN, function()
		{
			log = [];
			run();
		});
		__once(SQLEvent.CLOSE, function()
		{
			check();
			async.done();
		});
		connection.openAsync();
	}

	/**
		Opens a database and runs the steps, each when the one before it is
		done; the connection is closed after the last.
	**/
	private function __openForSteps(steps:Array<Void->Void>, expected:Array<String>, async:Async, file:File = null):Void
	{
		__once(SQLEvent.OPEN, function()
		{
			log = [];
			this.steps = steps;
			__goOn();
		});
		__once(SQLEvent.CLOSE, function()
		{
			Assert.equals(expected.concat(["close"]).join("\n"), log.join("\n"));
			async.done();
		});
		connection.openAsync(file);
	}

	private function __goOn():Void
	{
		if (steps == null) return;
		var step = steps.shift();
		if (step != null)
		{
			step();
			return;
		}
		steps = null;
		connection.close();
	}

	/**
		Logs what came of an operation.
	**/
	private function __finish(text:String):Void
	{
		log.push(text);
		// the other listeners first
		if (steps != null) Lib.setTimeout(__goOn, 1);
	}

	#if !flash
	/**
		Calls that were made before it was known that no rows are left. AIR
		runs the statement again for them, even one that writes.
	**/
	@:timeout(10000)
	public function test_next_too_often(async:Async):Void
	{
		__open(function()
		{
			var select = __add("select 1 as a union select 2");
			select.execute(1);
			select.next();
			select.next();
			__onceOf(select, SQLErrorEvent.ERROR, function()
			{
				Assert.isFalse(select.executing);
				__keepBusy();
				select.execute(1);
				select.next(1);
				select.cancel();
				var count = 0;
				select.addEventListener(SQLErrorEvent.ERROR, function(_)
				{
					if (++count == 2) connection.close();
				});
			});
		}, function()
		{
			Assert.equals([
				"0: [{a: 1}] 0 0 false", "0: [{a: 2}] 0 0 true", "0: SQLError 3133 -1  []", "0: " + ABORTED, "0: SQLError 3133 -1  []", "close"
			].join("\n"), log.join("\n"));
		}, async);
	}

	/**
		Without a window there is nobody to tell, and the connection goes on.
	**/
	@:timeout(10000)
	public function test_error_without_loaderInfo(async:Async):Void
	{
		var bare = new SQLConnection();
		var loaderInfo = @:privateAccess Lib.current.__loaderInfo;
		@:privateAccess Lib.current.__loaderInfo = null;
		bare.addEventListener(SQLEvent.OPEN, function(_)
		{
			bare.detach("nosuch");
			bare.close();
		});
		bare.addEventListener(SQLEvent.CLOSE, function(_)
		{
			@:privateAccess Lib.current.__loaderInfo = loaderInfo;
			Assert.isFalse(bare.connected);
			async.done();
		});
		bare.openAsync();
	}

	/**
		A fault that is no error of SQLite's is told as AIR's internal error,
		and the connection goes on.
	**/
	@:timeout(10000)
	public function test_exception_on_the_thread(async:Async):Void
	{
		steps = [
			function() @:privateAccess connection.__perform("analyze", function() throw "broken", "analyze", null),
			function() @:privateAccess connection.__perform("commit", function() throw new openfl.errors.RangeError("wrong", 7), "commit", __getResponder()),
			function()
			{
				var statement = __add("select 1 as a");
				@:privateAccess statement.__connection = connection;
				@:privateAccess statement.executing = true;
				@:privateAccess statement.__fetch(new openfl.data._internal.SQLCursor(), function() throw "odd", null);
			},
			function()
			{
				Assert.isFalse(statements[0].executing);
				statements[0].execute();
			},
			function() connection.begin(),
			function() connection.rollback(),
			function() connection.close(),
			function()
			{
				Assert.isFalse(connection.connected);
				Assert.equals([
					"open", "error analyze SQLError 3133 -1 broken []", "status SQLError 3133 -1 RangeError: wrong []", "0: SQLError 3133 -1 odd []",
					"0: [{a: 1}] 0 0 true", "begin", "rollback", "close"
				].join(", "), log.join(", "));
				async.done();
			}
		];
		connection.openAsync();
	}

	#if lime
	/**
		An application can close its first window and go on with another one, or
		without any. No ENTER_FRAME comes to `Lib.current` then.
	**/
	public function test_results_without_main_window():Void
	{
		var before = lime.app.Application.current;
		var application = Type.createEmptyInstance(lime.app.Application);
		application.onUpdate = new lime.app.Event<Int->Void>();
		@:privateAccess lime.app.Application.current = application;
		try
		{
			__waitForUpdates(application, function() connection.openAsync());
			Assert.isTrue(connection.connected);
			var statement:SQLStatement = null;
			__waitForUpdates(application, function()
			{
				statement = __add("select 1 as a");
				statement.execute();
			});
			Assert.isFalse(statement.executing);
			__waitForUpdates(application, function() connection.detach("nosuch"));
			__waitForUpdates(application, function() connection.close());
			Assert.isFalse(connection.connected);
			Assert.equals("open, 0: [{a: 1}] 0 0 true, error detach SQLError 3115 2408 no such database: 'nosuch' [nosuch], close", log.join(", "));
		}
		catch (e:Dynamic)
		{
			Assert.fail(Std.string(e));
		}
		Assert.equals(0, application.onUpdate.__listeners.length);

		// an error that a responder throws is the application's to know of
		connection.openAsync(null, SQLMode.CREATE, new Responder(function(_) throw "thrown"));
		Assert.raises(function() __waitForUpdates(application, function() {}));
		connection.close();
		__waitForUpdates(application, function() {});
		@:privateAccess lime.app.Application.current = before;
	}

	/**
		Lets the frames of an application pass until something is told.
	**/
	private function __waitForUpdates(application:lime.app.Application, start:Void->Void):Void
	{
		var count = log.length;
		start();
		var end = Sys.time() + 5;
		while (log.length == count && Sys.time() < end)
		{
			(application.onUpdate : Dynamic).dispatch(16);
			Sys.sleep(0.01);
		}
	}
	#end

	/**
		A connection that fails to close is closed for the program.
	**/
	@:timeout(10000)
	public function test_close_fails(async:Async):Void
	{
		steps = [
			function()
			{
				@:privateAccess connection.__database.__connection = new BrokenConnection();
				connection.close();
			},
			function()
			{
				Assert.isFalse(connection.connected);
				connection.close();
			},
			function() connection.openAsync(),
			function()
			{
				Assert.isTrue(connection.connected);
				Assert.equals("open, error close SQLError 3115 -1 will not close [], close, open", log.join(", "));
				// one that stays open is given to the tests after this one
				__once(SQLEvent.CLOSE, function() async.done());
				connection.close();
			}
		];
		connection.openAsync();
	}
	#end

	/**
		Gives the other thread work for a while, so that what follows waits.
	**/
	private function __keepBusy():Void
	{
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		var numbers = "(select 0 as n" + [for (i in 1...25) " union select " + i].join("") + ")";
		statement.text = "select count(*) as n from " + [for (name in ["a", "b", "c", "d"]) numbers + " " + name].join(", ");
		statement.addEventListener(SQLErrorEvent.ERROR, function(_) {});
		statement.execute();
		busy = statement;
	}

	private function __once(type:String, method:Void->Void):Void
	{
		__onceOf(connection, type, method);
	}

	private function __onceOf(target:openfl.events.EventDispatcher, type:String, method:Void->Void):Void
	{
		var listener:Event->Void = null;
		listener = function(_)
		{
			target.removeEventListener(type, listener);
			method();
		}
		target.addEventListener(type, listener);
	}

	/**
		A statement that logs what it gives, with its number.
	**/
	private function __add(sql:String):SQLStatement
	{
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = sql;
		var number = statements.length;
		statements.push(statement);
		statement.addEventListener(SQLEvent.RESULT, function(_) __finish(number + ": " + __describeResult(statement.getResult())));
		statement.addEventListener(SQLErrorEvent.ERROR, function(event:SQLErrorEvent)
		{
			__finish(number + ": " + SQLTest.describeError(event.error));
		});
		return statement;
	}

	private function __describeResult(result:SQLResult):String
	{
		return SQLTest.describe(result.data) + " " + result.rowsAffected + " " + result.lastInsertRowID + " " + result.complete;
	}

	private function __getResponder():Responder
	{
		return new Responder(function(result:Dynamic)
		{
			__finish("result " + ((result is SQLResult) ? __describeResult(result) : (result : SQLEvent).type));
		}, function(error:Dynamic) __finish("status " + SQLTest.describeError(error)));
	}
}

#if !flash
/**
	A connection of Haxe's that does not close.
**/
private class BrokenConnection implements sys.db.Connection
{
	public function new() {}

	public function addValue(buffer:StringBuf, value:Dynamic):Void {}

	public function close():Void
	{
		throw "will not close";
	}

	public function commit():Void {}

	public function dbName():String
	{
		return "SQLite";
	}

	public function escape(text:String):String
	{
		return text;
	}

	public function lastInsertId():Int
	{
		return 0;
	}

	public function quote(text:String):String
	{
		return text;
	}

	public function request(text:String):sys.db.ResultSet
	{
		return null;
	}

	public function rollback():Void {}

	public function startTransaction():Void {}
}
#end
#end

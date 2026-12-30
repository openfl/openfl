package;

import openfl.data.SQLColumnNameStyle;
import openfl.data.SQLConnection;
import openfl.data.SQLIndexSchema;
import openfl.data.SQLMode;
import openfl.data.SQLSchema;
import openfl.data.SQLSchemaResult;
import openfl.data.SQLStatement;
import openfl.data.SQLTableSchema;
import openfl.data.SQLTriggerSchema;
import openfl.data.SQLViewSchema;
import openfl.errors.Error;
import openfl.errors.SQLError;
import openfl.events.Event;
import openfl.events.SQLEvent;
import openfl.events.SQLUpdateEvent;
import openfl.net.Responder;
import openfl.utils.ByteArray;
#if (cpp || neko || air)
import openfl.filesystem.File;
#end
#if air
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end
import utest.Assert;
import utest.Async;

/**
	A synchronous connection. The expected values are those of AIR 32, where
	these tests run too.
**/
class SQLConnectionTest extends SQLTest
{
	private static inline var CLOSED:String = "IllegalOperationError Error #3104: A SQLConnection must be open to perform this operation.";
	private static inline var NO_TRANSACTION:String = "IllegalOperationError Error #3105: Operation is only allowed if a connection has an open transaction.";
	private static inline var IN_TRANSACTION:String = "IllegalOperationError Error #3103: Operation cannot be performed while there is an open transaction on this connection.";

	private var connection:SQLConnection;
	private var log:Array<String>;

	public function setup():Void
	{
		connection = new SQLConnection();
		log = [];
	}

	public function test_new():Void
	{
		Assert.equals("false false 0 default 0 0 0 false", __getState());
		Assert.isNull(connection.getSchemaResult());
	}

	public function test_methods_of_closed_connection():Void
	{
		for (method in [
			function() connection.cacheSize = 5, function() connection.columnNameStyle = SQLColumnNameStyle.LONG,
			function() connection.columnNameStyle = null, function() connection.begin(), function() connection.begin("bad"), function() connection.commit(),
			function() connection.rollback(), function() connection.setSavepoint(), function() connection.setSavepoint(""),
			function() connection.releaseSavepoint(), function() connection.rollbackToSavepoint(), function() connection.attach("x"),
			function() connection.detach("x"), function() connection.compact(), function() connection.analyze(), function() connection.deanalyze(),
			function() connection.loadSchema()
		])
		{
			Assert.equals(CLOSED, __getError(method));
		}
		var noName = "ArgumentError Error #3102: Name argument specified was invalid. It must not be null or empty.";
		Assert.equals(noName, __getError(function() connection.attach("")));
		Assert.equals(noName, __getError(function() connection.attach(null)));
		Assert.equals(noName, __getError(function() connection.detach("")));
		Assert.equals(noName, __getError(function() connection.detach(null)));
		Assert.equals("false false 0 default 0 0 0 false", __getState());
	}

	@:timeout(5000)
	public function test_close_of_new_connection(async:Async):Void
	{
		__log(connection);
		connection.close();
		connection.close(new Responder(function(event:Dynamic)
		{
			// AIR does this one asynchronously
			Assert.equals("close", log.join(", "));
			Assert.equals("close", (event : SQLEvent).type);
			async.done();
		}));
	}

	public function test_isSupported():Void
	{
		Assert.equals(#if (cpp || neko || air) true #else false #end, SQLConnection.isSupported);
	}

	#if (cpp || neko || air)
	private var folder:File;

	public function teardown():Void
	{
		try
		{
			connection.close();
		}
		catch (e:Dynamic) {}
		if (folder != null)
		{
			folder.deleteDirectory(true);
			folder = null;
		}
	}

	private function __openFolder():Void
	{
		folder = File.createTempDirectory();
		folder.createDirectory();
	}

	/**
		The size that a file has now.
	**/
	private function __getSize(name:String):Float
	{
		return folder.resolvePath(name).size;
	}

	private function __getLog():String
	{
		return log.splice(0, log.length).join(", ");
	}

	public function test_open_in_memory():Void
	{
		__log(connection);
		connection.open();
		Assert.equals("true false 2000 default 1024 0 0 false", __getState());
		Assert.equals("open", log.join(", "));
		Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.open()));
		Assert.equals("IllegalOperationError Error #3101: Database connection is already open.", __getError(function() connection.openAsync()));
		__check(connection, "create table t(a)", null, "null 0 0");
		__check(connection, "insert into t values(5)", null, "null 1 1");
		Assert.equals("true false 2000 default 1024 1 1 false", __getState());
		__check(connection, "delete from t", null, "null 1 0");
		Assert.equals("true false 2000 default 1024 2 1 false", __getState());
		connection.close();
		Assert.equals("false false 0 default 0 0 0 false", __getState());
		Assert.equals("open, insert t 1, close", log.join(", "));
		connection.close();
		connection.close(new Responder(function(event:Dynamic) log.push("result " + (event : SQLEvent).type)));
		Assert.equals("open, insert t 1, close, close, result close", log.join(", "));
		connection.open();
		Assert.equals("true false 2000 default 1024 0 0 false", __getState());
		__check(connection, "select * from t", null, "SQLError 3115 2013 no such table: 't' [t]");
	}

	public function test_open_arguments():Void
	{
		Assert.equals("ArgumentError Error #3113: Reference specified is not of type File.", __getError(function() connection.open("a.db")));
		Assert.equals("ArgumentError Error #3113: Reference specified is not of type File.", __getError(function() connection.open(5)));
		Assert.equals("ArgumentError Error #3114: An invalid open mode was specified.", __getError(function() connection.open(null, cast "bad")));
		for (size in [0, 1, -1, 504, 511, 513, 999, 1001, 1023, 1028, 32764, 32776, 65536])
		{
			Assert.equals("ArgumentError Error #3139: The page size specified was not valid for this operation.",
				__getError(function() connection.open(null, SQLMode.CREATE, false, size)));
		}
		Assert.isFalse(connection.connected);
		for (size in [512, 1024, 2048, 4096, 8192, 16384, 32768])
		{
			connection.open(null, SQLMode.CREATE, false, size);
			Assert.equals(size, connection.pageSize);
			connection.close();
		}
		// no error for these, but not what was asked for either
		for (size in [520, 1000, 1536, 32760])
		{
			connection.open(null, SQLMode.CREATE, false, size);
			Assert.equals(1024, connection.pageSize);
			connection.close();
		}
	}

	public function test_open_modes():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		var failure = "SQLError 3125 1001 Connection closed. []";
		Assert.equals(failure, __getError(function() connection.open(file, SQLMode.READ)));
		Assert.equals(failure, __getError(function() connection.open(file, SQLMode.UPDATE)));
		Assert.isFalse(file.exists);
		Assert.isFalse(connection.connected);
		Assert.equals(failure, __getError(function() connection.open(folder.resolvePath("nosuch").resolvePath("a.db"))));
		Assert.equals(failure, __getError(function() connection.open(folder)));

		connection.open(file, SQLMode.CREATE, false, 2048);
		// the file is there at once
		Assert.isTrue(file.exists);
		Assert.isTrue(__getSize("a.db") > 0);
		Assert.equals(2048, connection.pageSize);
		__run(connection, "create table t(a string)");
		__run(connection, "insert into t values('007')");
		connection.close();

		connection.open(file, SQLMode.UPDATE, true, 4096);
		// what a file has stays, whatever is asked for
		Assert.equals(2048, connection.pageSize);
		Assert.isFalse(connection.autoCompact);
		__check(connection, "insert into t values(8)", null, "null 1 2");
		connection.close();

		connection.open(file, SQLMode.READ);
		__check(connection, "select a, typeof(a) as t from t", null, "[{a: '007', t: 'text'}, {a: '8', t: 'text'}] 0 0");
		var readOnly = "SQLError 3122 -1  []";
		__check(connection, "insert into t values(8)", null, readOnly);
		__check(connection, "create table u(a)", null, readOnly);
		__check(connection, "drop table t", null, readOnly);
		Assert.equals(readOnly, __getError(function() connection.begin("immediate")));
		Assert.equals(readOnly, __getError(function() connection.compact()));
		Assert.equals(readOnly, __getError(function() connection.analyze()));
		connection.begin();
		__check(connection, "select count(*) as n from t", null, "[{n: 2}] 0 0");
		connection.rollback();
		Assert.equals(readOnly, __getError(function() connection.begin("exclusive")));
		Assert.equals(readOnly, __getError(function() connection.analyze("t")));
		// it stays so with another database
		connection.attach("x");
		__check(connection, "create table x.u(a)", null, readOnly);
		#if !flash
		// AIR's error has the detailID of the one before
		__check(connection, "select nosuch", null, "SQLError 3115 2036 no such column: 'nosuch' [nosuch]");
		__check(connection, "insert into t values(8)", null, readOnly);
		#end
	}

	/**
		Temporary tables are not in the file, so that they can be changed.
	**/
	public function test_temporary_tables_for_reading():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		connection.open(file);
		__run(connection, "create table t(a string)");
		__run(connection, "insert into t values('007')");
		connection.close();
		var size = __getSize("a.db");

		connection.open(file, SQLMode.READ);
		__log(connection);
		var readOnly = "SQLError 3122 -1  []";
		var cases:Array<Array<String>> = [
			["create temp table u(a string, d date)", "null 0 0"],
			["insert into u select a, '2020-01-02' from t", "null 1 1"],
			["insert into u values(8, null)", "null 1 2"],
			["update u set a = '009' where a = '8'", "null 1 0"],
			["select * from u", "[{a: '007', d: Date(2020-01-02 00:00:00)}, {a: '009', d: null}] 0 0"],
			["delete from u where a = '009'", "null 1 0"],
			["create temp view v as select a from t", "null 0 0"],
			["select * from v", "[{a: '007'}] 0 0"],
			["insert into t values(8)", readOnly],
			["update t set a = 9", readOnly],
			["create table w(a)", readOnly],
			// the one that hides the table of the file
			["create temp table t(a)", "null 0 0"],
			["insert into t values(8)", "null 1 1"],
			["insert into main.t values(8)", readOnly],
			["select count(*) as n from main.t", "[{n: 1}] 0 0"],
			["drop table u", "null 0 0"],
			["insert into nosuch values(8)", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"]
		];
		for (entry in cases)
		{
			#if flash
			// AIR's error has the detailID and the text of the one before
			if (entry[1] == readOnly)
			{
				Assert.equals("SQLError 3122", __run(connection, entry[0]).substr(0, 13), entry[0]);
				continue;
			}
			#end
			__check(connection, entry[0], null, entry[1]);
		}
		Assert.equals("insert u 1, insert u 2, update u 2, delete u 2, insert t 1", log.join(", "));
		connection.close();
		Assert.equals(size, __getSize("a.db"));
	}

	/**
		An empty file is no database yet, and is not changed when it is opened.
	**/
	public function test_open_empty_file():Void
	{
		__openFolder();
		for (openMode in [SQLMode.READ, SQLMode.UPDATE, SQLMode.CREATE])
		{
			var file = folder.resolvePath("a.db");
			__writeFile(file, "");
			connection.open(file, openMode, false, openMode == SQLMode.READ ? 1024 : 2048);
			__check(connection, "select 1 as n", null, "[{n: 1}] 0 0");
			Assert.equals(0, __getSize("a.db"));
			if (openMode != SQLMode.READ)
			{
				__check(connection, "create table t(a string)", null, "null 0 0");
				Assert.isTrue(__getSize("a.db") > 0);
				Assert.equals(2048, connection.pageSize);
			}
			connection.close();
		}
	}

	/**
		An attached file is made only if the connection may make its own.
	**/
	public function test_attach_in_modes():Void
	{
		__openFolder();
		connection.open(folder.resolvePath("a.db"));
		connection.close();
		var path = folder.resolvePath("b.db").nativePath;
		for (main in ["a.db", null])
		{
			for (openMode in [SQLMode.READ, SQLMode.UPDATE])
			{
				connection.open(main == null ? null : folder.resolvePath(main), openMode);
				Assert.equals("SQLError 3125 2201 unable to open database: '" + path + "' [" + path + "]",
					__getError(function() connection.attach("x", folder.resolvePath("b.db"))));
				Assert.isFalse(folder.resolvePath("b.db").exists);
				connection.attach("x");
				connection.attach("y", folder.resolvePath("a.db"));
				connection.close();
			}
		}
		connection.open(folder.resolvePath("a.db"), SQLMode.CREATE);
		connection.attach("x", folder.resolvePath("b.db"));
		Assert.isTrue(folder.resolvePath("b.db").exists);
	}

	public function test_autoCompact():Void
	{
		__openFolder();
		for (autoCompact in [true, false])
		{
			var name = autoCompact + ".db";
			connection.open(folder.resolvePath(name), SQLMode.CREATE, autoCompact);
			Assert.equals(autoCompact, connection.autoCompact);
			__run(connection, "create table t(a)");
			connection.begin();
			for (i in 0...50)
			{
				__run(connection, "insert into t values(?)", [StringTools.lpad("", "x", 1000)]);
			}
			connection.commit();
			var size = __getSize(name);
			__run(connection, "delete from t");
			Assert.equals(autoCompact, __getSize(name) < size / 2);
			connection.compact();
			Assert.isTrue(__getSize(name) < size / 2);
			connection.close();
			connection.open(folder.resolvePath(name), SQLMode.UPDATE, !autoCompact);
			Assert.equals(autoCompact, connection.autoCompact);
			connection.close();
		}
	}

	#if !flash
	/**
		In tables that AIR has made, SQLite would take the types that only AIR
		knows for others: "007" would be 7 in a column declared `String`.
	**/
	public function test_tables_of_AIR():Void
	{
		__openFolder();
		var types = "s String, v \"String\" not null, o object, n number, x xml";
		__write("a.db", ["create table a(" + types.split("String").join("text") + ")", "insert into a values('007', '01', null, 1, '<a/>')", "pragma writable_schema = 1",
			"update sqlite_master set sql = 'create table a(" + types + ")'", "pragma user_version = 5"]);
		__write("a.db", ["create table b(o object, n number)", "create table c(s string, d date)", "insert into c values('1.5', 'x')", "create table d(s string)",
			"insert into d values('abc')", "create table e(a varchar(9), b text, c blob, d integer)", "create index i on a(s)", "create view f as select s from a"]);
		var versions = __read("a.db", "pragma schema_version", "schema_version");
		var before = __read("a.db", "select sql from sqlite_master where type = 'table' order by rowid", "sql");
		var original = before.split("; ");

		// a connection that only reads leaves them as they are
		connection.open(folder.resolvePath("a.db"), SQLMode.READ);
		__check(connection, "select s, v from a", null, "[{s: '007', v: '01'}] 0 0");
		connection.close();
		connection.open(null, SQLMode.READ);
		connection.attach("x", folder.resolvePath("a.db"));
		__check(connection, "select s, v from x.a", null, "[{s: '007', v: '01'}] 0 0");
		connection.close();
		Assert.equals(before, __read("a.db", "select sql from sqlite_master where type = 'table' order by rowid", "sql"));

		connection.open(folder.resolvePath("a.db"), SQLMode.UPDATE);
		__check(connection, "insert into a values('008', '02', ?, '5', '<b/>')", [{x: 1}], "null 1 2");
		__check(connection, "select s, v, o, n, typeof(o) as t from a", null,
			"[{n: 1, o: null, s: '007', t: 'null', v: '01'}, {n: 5, o: {x: 1}, s: '008', t: 'blob', v: '02'}] 0 0");
		__check(connection, "select s, v from a where s = '007' and v = '01'", null, "[{s: '007', v: '01'}] 0 0");
		__check(connection, "insert into d values('009')", null, "null 1 2");
		__check(connection, "select s from d", null, "[{s: 'abc'}, {s: '009'}] 0 0");
		// this one has a number, and stays as it is
		__check(connection, "select s, d from c", null, "[{d: 'x', s: '1.5'}] 0 0");
		connection.loadSchema(SQLTableSchema);
		var tables = connection.getSchemaResult().tables;
		Assert.equals(before, [for (table in tables) table.sql].join("; "));
		Assert.equals("String String object number xml", [for (column in (tables[0].columns : Array<Dynamic>)) column.dataType].join(" "));
		connection.close();
		var sql = __read("a.db", "select sql from sqlite_master where type = 'table' order by rowid", "sql").split("; ");
		Assert.equals("create table a(s String  TEXT, v \"String  TEXT\" not null, o object  BLOB, n number, x xml  BLOB)", sql[0]);
		Assert.equals("CREATE TABLE b(o object  BLOB, n number)", sql[1]);
		for (i in [2, 4])
		{
			Assert.equals(original[i], sql[i]);
		}
		Assert.equals("CREATE TABLE d(s string  TEXT)", sql[3]);
		Assert.equals("5", __read("a.db", "pragma user_version", "user_version"));

		// once is enough
		var after = __read("a.db", "pragma schema_version", "schema_version");
		Assert.notEquals(versions, after);
		connection.open(folder.resolvePath("a.db"));
		connection.close();
		Assert.equals(after, __read("a.db", "pragma schema_version", "schema_version"));
	}

	public function test_text_in_boolean_column():Void
	{
		__openFolder();
		__write("a.db", ["create table a(b Boolean)", "insert into a values('abc')", "insert into a values('')", "insert into a values('false')",
			"insert into a values('0')", "insert into a values(0.5)"]);
		connection.open(folder.resolvePath("a.db"), SQLMode.READ);
		__check(connection, "select b from a", null, "[{b: true}, {b: false}, {b: true}, {b: false}, {b: true}] 0 0");
	}

	/**
		SQLite takes nothing after the length of a type, and a file whose
		tables it cannot read is lost to every program.
	**/
	public function test_tables_of_AIR_with_lengths():Void
	{
		__openFolder();
		var types = "id INTEGER PRIMARY KEY, s STRING(50) not null, p string ( 5 , +2 ) default 'x', q \"STRING\"(5), r String \"y\"(6) unique, "
			+ "t \"STRING(7)\", x XML(100), o OBJECT(10), b BYTE(1), c BYTEARRAY(20), n NUMBER(5,2), v varchar(9), z STRING /* ( */ (-3)";
		__write("a.db", [
			"create table a(id integer primary key, s text, p text, q text, r text unique, t text, x text, o blob, b blob, c blob, n number, v text, z text)",
			"insert into a values(1, '001', '002', '003', '004', '005', '<a/>', x'0a01', x'01', x'02', 1.5, '006', '007')", "create index i on a(s, x)",
			"create view w as select s from a", "create table b(a string(3), b)", "insert into b values('abc', 5)", "pragma writable_schema = 1",
			"update sqlite_master set sql = 'create table a(" + types.split("'").join("''") + ")' where name = 'a'"
		]);
		var before = __read("a.db", "select sql from sqlite_master where sql is not null order by type = 'table' desc, rowid", "sql");
		var row = "[{p: '002', q: '003', r: '004', s: '001', t: '005', v: '006', z: '007'}] 0 0";
		var select = "select s, p, q, r, t, v, z from ";
		for (mode in [SQLMode.READ, SQLMode.UPDATE, SQLMode.CREATE, SQLMode.READ])
		{
			connection.open(folder.resolvePath("a.db"), mode);
			__check(connection, select + "a where id = 1 and s = '001'", null, row);
			__check(connection, "select n, typeof(x) as x, typeof(o) as o, typeof(b) as b, typeof(c) as c from a", null,
				"[{b: 'blob', c: 'blob', n: 1.5, o: 'blob', x: 'text'}] 0 0");
			__check(connection, "select * from b", null, "[{a: 'abc', b: 5}] 0 0");
			__check(connection, "select s from w", null, "[{s: '001'}] 0 0");
			connection.loadSchema();
			var schema = connection.getSchemaResult();
			Assert.equals(before, [for (table in schema.tables) table.sql].join("; ") + "; " + schema.indices[0].sql + "; " + schema.views[0].sql);
			Assert.equals("INTEGER|STRING(50)|string ( 5 , +2 )|STRING|String \"y\"(6)|STRING(7)|XML(100)|OBJECT(10)|BYTE(1)|BYTEARRAY(20)|NUMBER(5,2)|varchar(9)|STRING /* ( */ (-3)",
				[for (column in (schema.tables[0].columns : Array<Dynamic>)) column.dataType].join("|"));
			connection.close();
		}
		// another program reads all of it
		Assert.equals("001", __read("a.db", "select s from a", "s"));
		Assert.equals("ok", __read("a.db", "pragma integrity_check", "integrity_check"));
		Assert.equals("create table a(id INTEGER PRIMARY KEY, s STRING  TEXT(50) not null, p string   TEXT( 5 , +2 ) default 'x', q \"STRING  TEXT\"(5), "
			+ "r String \"y\"  TEXT(6) unique, t \"STRING(7)  TEXT\", x XML  BLOB(100), o OBJECT  BLOB(10), b BYTE  BLOB(1), c BYTEARRAY  BLOB(20), "
			+ "n NUMBER(5,2), v varchar(9), z STRING /* ( */   TEXT(-3))",
			__read("a.db", "select sql from sqlite_master where name = 'a'", "sql"));
		Assert.equals("CREATE TABLE b(a string  TEXT(3), b)", __read("a.db", "select sql from sqlite_master where name = 'b'", "sql"));
		connection.open(folder.resolvePath("a.db"));
		__check(connection, "insert into a(s, r) values('008', '009')", null, "null 1 2");
		__check(connection, "select s, r from a where id = 2", null, "[{r: '009', s: '008'}] 0 0");
	}

	/**
		A table that SQLite takes only in the file it is in stays as it is, and
		so does all of the others that has nothing to do with it.
	**/
	public function test_tables_of_AIR_that_SQLite_refuses():Void
	{
		__openFolder();
		__write("a.db", [
			"create table a(s string)", "insert into a values('abc')", "create table b(s text)", "insert into b values('007')", "create table c(s string)",
			"insert into c values('def')", "pragma writable_schema = 1", "update sqlite_master set sql = 'CREATE TABLE b(s string collate other)' where name = 'b'",
			"insert into sqlite_master values('table', 'd', 'd', 0, 'CREATE VIRTUAL TABLE d USING other(s string)')"
		]);
		for (i in 0...2)
		{
			connection.open(folder.resolvePath("a.db"), SQLMode.UPDATE);
			__check(connection, "select s from a", null, "[{s: 'abc'}] 0 0");
			__check(connection, "select count(*) as n from b", null, "[{n: 1}] 0 0");
			__check(connection, "select s from c", null, "[{s: 'def'}] 0 0");
			connection.close();
		}
		Assert.equals("CREATE TABLE a(s string  TEXT); CREATE TABLE b(s string collate other); CREATE TABLE c(s string  TEXT); "
			+ "CREATE VIRTUAL TABLE d USING other(s string)", __read("a.db", "select sql from sqlite_master order by rowid", "sql"));
	}

	public function test_attached_tables_of_AIR():Void
	{
		__openFolder();
		__write("a.db", ["create table a(s string)", "insert into a values('abc')", "create table b(o object)"]);
		connection.open();
		connection.attach("odd name", folder.resolvePath("a.db"));
		__check(connection, "insert into \"odd name\".a values('007')", null, "null 1 2");
		__check(connection, "select s from a", null, "[{s: 'abc'}, {s: '007'}] 0 0");
		connection.loadSchema(SQLTableSchema, "a", "odd name");
		Assert.equals("CREATE TABLE a(s string)", connection.getSchemaResult().tables[0].sql);
		connection.detach("odd name");
		Assert.equals("CREATE TABLE a(s string  TEXT); CREATE TABLE b(o object  BLOB)", __read("a.db", "select sql from sqlite_master order by rowid", "sql"));
	}

	/**
		Without the right to change the file the types stay, and the rest works.
	**/
	public function test_tables_of_AIR_that_cannot_change():Void
	{
		__openFolder();
		__write("a.db", ["create table a(s string)", "insert into a values('abc')"]);
		var other = sys.db.Sqlite.open(folder.resolvePath("a.db").nativePath);
		other.request("begin immediate");
		connection.open(folder.resolvePath("a.db"), SQLMode.UPDATE);
		__check(connection, "select s from a", null, "[{s: 'abc'}] 0 0");
		connection.attach("x", folder.resolvePath("a.db"));
		__check(connection, "select s from x.a", null, "[{s: 'abc'}] 0 0");
		connection.begin();
		connection.rollback();
		connection.close();
		other.request("rollback");
		other.close();
		Assert.equals("CREATE TABLE a(s string)", __read("a.db", "select sql from sqlite_master", "sql"));

		__setWritable("a.db", false);
		connection.open(folder.resolvePath("a.db"), SQLMode.UPDATE);
		__check(connection, "select s from a", null, "[{s: 'abc'}] 0 0");
		__check(connection, "insert into a values('x')", null, "SQLError 3122 -1  []");
		connection.close();
		connection.open();
		connection.attach("x", folder.resolvePath("a.db"));
		__check(connection, "select s from x.a", null, "[{s: 'abc'}] 0 0");
		connection.begin();
		connection.rollback();
		connection.close();
		__setWritable("a.db", true);
	}

	/**
		A type that SQLite takes for the right one is written as it was given.
	**/
	public function test_types_in_the_file():Void
	{
		__openFolder();
		connection.open(folder.resolvePath("a.db"));
		var plain = "CREATE TABLE a(a blob, b text, c integer, d varchar(9), e clob, f date, g boolean, h)";
		__check(connection, plain, null, "null 0 0");
		__check(connection, "create table b(a string blob, b none)", null, "null 0 0");
		connection.close();
		Assert.equals(plain + "; CREATE TABLE b(a string blob  TEXT, b none  BLOB)", __read("a.db", "select sql from sqlite_master order by rowid", "sql"));
	}

	/**
		Writes a file as another program does.
	**/
	private function __write(name:String, statements:Array<String>):Void
	{
		var other = sys.db.Sqlite.open(folder.resolvePath(name).nativePath);
		// AIR's files have it, and SQLite attaches no file that has another
		other.request("pragma encoding = 'UTF-16le'");
		for (sql in statements)
		{
			other.request(sql);
		}
		other.close();
	}

	private function __read(name:String, sql:String, field:String):String
	{
		var other = sys.db.Sqlite.open(folder.resolvePath(name).nativePath);
		var text = [for (row in other.request(sql)) Std.string(Reflect.field(row, field))].join("; ");
		other.close();
		return text;
	}

	private function __setWritable(name:String, isWritable:Bool):Void
	{
		var path = folder.resolvePath(name).nativePath;
		if (Sys.systemName() == "Windows") Sys.command("attrib", [isWritable ? "-R" : "+R", path.split("/").join("\\")]);
		else Sys.command("chmod", [isWritable ? "644" : "444", path]);
	}
	#end

	public function test_open_in_memory_for_reading():Void
	{
		connection.open(null, SQLMode.READ);
		__check(connection, "create table t(a)", null, "SQLError 3122 -1  []");
		__check(connection, "select 1 as a", null, "[{a: 1}] 0 0");
	}

	private static function __writeFile(file:File, text:String):Void
	{
		#if sys
		sys.io.File.saveContent(file.nativePath, text);
		#else
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(text);
		stream.close();
		#end
	}

	public function test_open_file_that_is_no_database():Void
	{
		__openFolder();
		var file = folder.resolvePath("junk.db");
		__writeFile(file, [for (i in 0...300) "not a database "].join(""));
		Assert.equals("SQLError 3138 -1  []", __getError(function() connection.open(file)));
		Assert.isFalse(connection.connected);
		Assert.isTrue(file.size == 4500);

		// an empty file is a new database
		file = folder.resolvePath("empty.db");
		__writeFile(file, "");
		connection.open(file, SQLMode.UPDATE, false, 4096);
		Assert.equals(4096, connection.pageSize);
		__check(connection, "create table t(a)", null, "null 0 0");
	}

	public function test_encryption_key():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		var key = new ByteArray();
		var badSize = "ArgumentError Error #3140: The encryption key size specified was not valid for this operation. Keys must be exactly 16 bytes in length";
		Assert.equals(badSize, __getError(function() connection.open(file, SQLMode.CREATE, false, 1024, key)));
		for (i in 0...15)
		{
			key.writeByte(i);
		}
		Assert.equals(badSize, __getError(function() connection.open(file, SQLMode.CREATE, false, 1024, key)));
		key.writeByte(15);
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.open(null, SQLMode.CREATE, false, 1024, key)));
		#if !flash
		// where AIR makes an encrypted database
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.open(file, SQLMode.CREATE, false, 1024, key)));
		Assert.isFalse(file.exists);
		#end
		connection.open(file);
		__run(connection, "create table t(a)");
		Assert.equals("SQLError 3143 -1  []", __getError(function() connection.reencrypt(key)));
		Assert.equals("ArgumentError Error #2007: Parameter newEncryptionKey must be non-null.", __getError(function() connection.reencrypt(null)));
		key.length = 17;
		Assert.equals(badSize, __getError(function() connection.reencrypt(key)));
		key.length = 16;
		connection.close();
		var empty = folder.resolvePath("empty.db");
		__writeFile(empty, "");
		for (existing in [file, empty])
		{
			Assert.equals("SQLError 3125 1011 An encryption key cannot be specified when the database is not encrypted. []",
				__getError(function() connection.open(existing, SQLMode.CREATE, false, 1024, key)));
			Assert.isFalse(connection.connected);
		}

		connection.open();
		// a key for a database that is not encrypted does not matter here
		connection.attach("x", file, null, key);
		__check(connection, "select * from x.t", null, "null 0 0");
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.attach("y", null, null, key)));
		#if !flash
		// new ones, which AIR encrypts
		for (path in [empty, folder.resolvePath("new.db")])
		{
			Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
				__getError(function() connection.attach("y", path, null, key)));
		}
		#end
		key.length = 15;
		Assert.equals(badSize, __getError(function() connection.attach("y", file, null, key)));
	}

	public function test_cacheSize():Void
	{
		connection.open();
		connection.cacheSize = 77;
		Assert.equals(77, connection.cacheSize);
		connection.cacheSize = 0;
		Assert.equals(0, connection.cacheSize);
		connection.close();
		connection.open();
		Assert.equals(2000, connection.cacheSize);
	}

	public function test_columnNameStyle():Void
	{
		connection.open();
		connection.columnNameStyle = SQLColumnNameStyle.LONG;
		Assert.equals("long", (cast connection.columnNameStyle : String));
		connection.columnNameStyle = cast "bad";
		Assert.equals("default", (cast connection.columnNameStyle : String));
		Assert.equals("TypeError Error #2007: Parameter columnNameStyle must be non-null.", __getError(function() connection.columnNameStyle = null));
		connection.columnNameStyle = SQLColumnNameStyle.SHORT;
		connection.close();
		Assert.equals("default", (cast connection.columnNameStyle : String));
	}

	public function test_begin():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__log(connection);
		connection.begin();
		// locked with the first use of a table
		Assert.isFalse(connection.inTransaction);
		__run(connection, "select 1 as a");
		Assert.isFalse(connection.inTransaction);
		Assert.equals("SQLError 3115 2509 cannot start a transaction within a transaction []", __getError(function() connection.begin()));
		__run(connection, "select * from t");
		Assert.isTrue(connection.inTransaction);
		// does nothing now, whatever the option
		connection.begin();
		connection.begin("exclusive");
		connection.begin("bad");
		connection.commit();
		Assert.isFalse(connection.inTransaction);
		Assert.equals(NO_TRANSACTION, __getError(function() connection.commit()));
		Assert.equals(NO_TRANSACTION, __getError(function() connection.rollback()));
		Assert.equals("begin, commit", log.join(", "));

		for (option in ["", "bad", "DEFERRED"])
		{
			Assert.equals("ArgumentError Error #3112: An invalid transaction lock type was specified.", __getError(function() connection.begin(option)));
			Assert.equals(NO_TRANSACTION, __getError(function() connection.rollback()));
		}
		for (option in [null, "deferred", "immediate", "exclusive"])
		{
			connection.begin(option);
			Assert.equals(option == "immediate" || option == "exclusive", connection.inTransaction);
			connection.rollback();
			Assert.isFalse(connection.inTransaction);
		}
	}

	public function test_commit_and_rollback():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		connection.begin();
		__run(connection, "insert into t values(1)");
		connection.commit();
		connection.begin();
		__run(connection, "insert into t values(2)");
		__check(connection, "select count(*) as n from t", null, "[{n: 2}] 0 0");
		connection.rollback();
		__check(connection, "select count(*) as n from t", null, "[{n: 1}] 0 0");
		Assert.equals(2.0, connection.totalChanges);
		Assert.equals(2.0, connection.lastInsertRowID);
		// a table that is rolled back is not known any more
		connection.begin();
		__run(connection, "create table u(a date)");
		__run(connection, "insert into u values('2020-01-02')");
		connection.rollback();
		__run(connection, "create table u(a string)");
		__run(connection, "insert into u values('2020-01-02')");
		__check(connection, "select a from u", null, "[{a: '2020-01-02'}] 0 0");
	}

	public function test_transaction_ended_by_error():Void
	{
		connection.open();
		__run(connection, "create table u(a unique)");
		connection.begin();
		__run(connection, "insert into u values(1)");
		__check(connection, "insert into u values(1)", null, "SQLError 3131 column 'a' is not unique");
		Assert.isTrue(connection.inTransaction);
		__check(connection, "insert or rollback into u values(1)", null, "SQLError 3131 column 'a' is not unique");
		Assert.isFalse(connection.inTransaction);
		Assert.equals("SQLError 3115 2511 cannot commit - no transaction is active []", __getError(function() connection.commit()));
		Assert.equals(NO_TRANSACTION, __getError(function() connection.commit()));
		__check(connection, "select count(*) as n from u", null, "[{n: 0}] 0 0");
	}

	/**
		Each text is a list of steps: `s` sets a savepoint, `r` releases one and
		`b` goes back to one, with its name behind; `i` inserts a row. A step is
		followed by its error, the number of rows after it, and a `T` in a
		transaction.
	**/
	public function test_savepoints():Void
	{
		for (steps in [
			"s:0T  i:1T  b:0T  r!2508:0T  r!2508:0T",
			"s:0T  s:0T  i:1T  b:0T  r:0  r!2508:0",
			"s:0T  i:1T  s:1T  i:2T  b:1T  r:1  r!2508:1",
			"s:0T  i:1T  s:1T  i:2T  b:1T  b:0T  r!2508:0T",
			"sa:0T  i:1T  sb:1T  i:2T  ba:0T  ra:0  ra!2508:0",
			"sa:0T  i:1T  b!2508:1T",
			"s:0T  i:1T  ba!2508:1T",
			"sa:0T  i:1T  s:1T  i:2T  b:1T  i:2T  ra:2",
			"sa:0T  i:1T  s:1T  i:2T  r:2T  i:3T  ra:3",
			"s:0T  i:1T  COMMIT:1  r!3105:1",
			"s:0T  i:1T  r:1  COMMIT!2511:1",
			"s:0T  i:1T  b:0T  COMMIT:0  i:1",
			"s:0T  i:1T  b:0T  ROLL:0",
			"sa:0T  i:1T  ba:0T  COMMIT:0",
			"BEGIN:0T  s:0T  i:1T  b:0T  r!2508:0T  COMMIT:0",
			"BEGIN:0T  i:1T  s:1T  i:2T  b:1T  i:2T  s:2T  i:3T  r:3T  COMMIT:3  i:4",
			"s:0T  i:1T  BEGIN:1T",
			"BEGIN:0T  BEGIN:0T  COMMIT:0",
			"BEGIN:0T  SEL:0T  i:1T  COMMIT:1",
			"BEGIN:0T  UPD0:0T  COMMIT:0",
			"BEGIN:0T  BAD!2013:0T  COMMIT:0",
			"BI:0T  s:0T  i:1T  r:1T  ROLL:0",
			"ATT:0  s:0T  ATT!3103:0T  r:0  ATT:0",
			"s:0T  i:1T  b:0T  ATT!3103:0T  r!2508:0T  ATT!3103:0T",
			"BEGIN:0T  ATT!3103:0T  COMMIT:0  ATT:0",
			"sa:0T  sa:0T  i:1T  ba:0T  ra:0T  ra:0  ra!2508:0",
			"s:0T  r:0  s:0T  r:0  i:1",
			"s:0T  i:1T  r:1  ROLL!2510:1",
			"sa:0T  ra:0  ROLL!2510:0",
			"sa:0T  b!2508:0T  r!2508:0T",
			"s:0T  ba!2508:0T  ra!2508:0T  r:0",
			"s:0T  i:1T  r:1  COMMIT!2511:1  COMMIT!3105:1",
			"s:0T  i:1T  r:1  COMMIT!2511:1  BEGIN:1T  COMMIT:1",
			"s:0T  i:1T  r:1  ROLL!2510:1  ROLL!3105:1",
			"BEGIN:0T  i:1T  BEGIN:1T  i:2T  COMMIT:2  COMMIT!3105:2",
			"s:0T  COMMIT:0",
			"sa:0T  COMMIT:0",
			"s:0T  ROLL:0  ROLL!3105:0",
			"BEGIN:0T  s:0T  COMMIT:0  r!3105:0  BEGIN:0T  r!2508:0T  COMMIT:0"
		])
		{
			var found = [];
			connection.open();
			__run(connection, "create table t(a)");
			for (step in steps.split("  "))
			{
				step = step.split(":")[0].split("!")[0];
				found.push(step + __takeStep(step));
			}
			Assert.equals(steps, found.join("  "));
			connection.close();
		}
	}

	private function __takeStep(step:String):String
	{
		var result = "";
		var name = step.length > 1 ? step.substr(1) : null;
		try
		{
			switch (step)
			{
				case "i":
					__query(connection, "insert into t values(1)");
				case "BEGIN":
					connection.begin();
				case "BI":
					connection.begin("immediate");
				case "COMMIT":
					connection.commit();
				case "ROLL":
					connection.rollback();
				case "SEL":
					__query(connection, "select * from t");
				case "UPD0":
					__query(connection, "update t set a = 1 where a = 77");
				case "ATT":
					connection.attach("zz");
					connection.detach("zz");
				case "BAD":
					__query(connection, "insert into nosuch values(1)");
				default:
					switch (step.charAt(0))
					{
						case "s": connection.setSavepoint(name);
						case "r": connection.releaseSavepoint(name);
						default: connection.rollbackToSavepoint(name);
					}
			}
		}
		catch (e:SQLError)
		{
			result = "!" + e.detailID;
		}
		catch (e:Error)
		{
			result = "!" + e.errorID;
		}
		var count:Int = __query(connection, "select count(*) as n from t").data[0].n;
		return result + ":" + count + (connection.inTransaction ? "T" : "");
	}

	public function test_savepoint_names():Void
	{
		connection.open();
		connection.setSavepoint("a b");
		connection.setSavepoint("select");
		connection.rollbackToSavepoint("SELECT");
		connection.releaseSavepoint("A B");
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.setSavepoint("")));
		connection.setSavepoint("x");
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.releaseSavepoint("")));
		Assert.equals("ArgumentError Error #3141: The requested database configuration is not supported.",
			__getError(function() connection.rollbackToSavepoint("")));
		Assert.equals("SQLError 3115 2508 no such savepoint: 'nosuch' [nosuch]", __getError(function() connection.rollbackToSavepoint("nosuch")));
		Assert.equals("SQLError 3115 2508 no such savepoint: '' []", __getError(function() connection.releaseSavepoint()));
		Assert.equals("SQLError 3115 2508 no such savepoint: '' []", __getError(function() connection.rollbackToSavepoint()));
	}

	public function test_savepoint_events():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__log(connection);
		connection.setSavepoint();
		connection.setSavepoint("a");
		__run(connection, "insert into t values(1)");
		connection.rollbackToSavepoint("a");
		connection.releaseSavepoint("a");
		connection.releaseSavepoint();
		Assert.equals("setSavepoint, setSavepoint, insert t 1, rollbackToSavepoint, releaseSavepoint, releaseSavepoint", log.join(", "));
		Assert.isFalse(connection.inTransaction);
	}

	public function test_attach():Void
	{
		__openFolder();
		var file = folder.resolvePath("other.db");
		connection.open();
		__run(connection, "create table t(a string)");
		__log(connection);
		connection.attach("x", file);
		Assert.isTrue(file.exists);
		connection.attach("odd name");
		__check(connection, "create table x.t(z date)", null, "null 0 0");
		__check(connection, "create table x.u(z)", null, "null 0 0");
		__check(connection, "insert into x.t values('2020-01-02')", null, "null 1 1");
		__check(connection, "insert into u values(9)", null, "null 1 1");
		__check(connection, "select * from x.t", null, "[{z: Date(2020-01-02 00:00:00)}] 0 0");
		__check(connection, "select * from t", null, "null 0 0");
		__check(connection, "delete from x.u", null, "null 1 0");
		__check(connection, "delete from x.t where 1", null, "null 1 0");
		Assert.equals("SQLError 3125 2106 database 'x' is already in use [x]", __getError(function() connection.attach("x")));
		Assert.equals("SQLError 3125 2106 database 'main' is already in use [main]", __getError(function() connection.attach("main")));
		Assert.equals("SQLError 3125 2106 database 'temp' is already in use [temp]", __getError(function() connection.attach("temp")));
		Assert.equals("ArgumentError Error #3113: Reference specified is not of type File.", __getError(function() connection.attach("y", 5)));
		var path = folder.resolvePath("nosuch").resolvePath("a.db");
		Assert.equals("SQLError 3125 2201 unable to open database: '" + path.nativePath + "' [" + path.nativePath + "]",
			__getError(function() connection.attach("y", path)));
		Assert.equals("SQLError 3125 2106 database 'X' is already in use [X]", __getError(function() connection.attach("X")));
		connection.detach("ODD name");
		connection.detach("x");
		Assert.equals("SQLError 3115 2408 no such database: 'x' [x]", __getError(function() connection.detach("x")));
		Assert.equals("SQLError 3115 2203 cannot detach database: 'main' [main]", __getError(function() connection.detach("main")));
		Assert.equals("SQLError 3115 2408 no such database: 'temp' [temp]", __getError(function() connection.detach("temp")));
		__check(connection, "select * from x.t", null, "SQLError 3115 2013 no such table: 'x.t' [x, t]");
		Assert.equals("attach, attach, insert t 1, insert u 1, delete t 1, detach, detach", log.join(", "));
	}

	/**
		Tables of one name in two databases, which have other types.
	**/
	public function test_attach_same_table():Void
	{
		__openFolder();
		connection.open();
		connection.attach("x", folder.resolvePath("a.db"));
		__run(connection, "create table t(d date)");
		__run(connection, "create table x.t(d text)");
		for (table in ["main.t", "x.t"])
		{
			__check(connection, "insert into " + table + " values('2020-01-02')", null, "null 1 1");
			__check(connection, "update " + table + " set d = '2020-01-03'", null, "null 1 0");
		}
		__check(connection, "select d, typeof(d) as t from main.t", null, "[{d: Date(2020-01-03 00:00:00), t: 'real'}] 0 0");
		__check(connection, "select d, typeof(d) as t from x.t", null, "[{d: '2020-01-03', t: 'text'}] 0 0");

		// what another connection does to an attached database is seen
		var other = new SQLConnection();
		other.open(folder.resolvePath("a.db"));
		__run(other, "alter table t add column e date");
		__run(other, "update t set e = '2020-01-04'");
		__check(connection, "select * from x.t", null, "[{d: '2020-01-03', e: Date(2020-01-04 00:00:00)}] 0 0");
		__check(connection, "insert into x.t(e) values('2020-01-05')", null, "null 1 2");
		__check(other, "select typeof(e) as t from t where rowid = 2", null, "[{t: 'real'}] 0 0");
		other.close();
	}

	public function test_attach_limit():Void
	{
		connection.open();
		for (i in 0...10)
		{
			connection.attach("d" + i);
		}
		Assert.equals("SQLError 3125 2104 too many attached databases - max 10 [10]", __getError(function() connection.attach("d10")));
		connection.detach("d3");
		connection.attach("d10");
		Assert.isTrue(connection.connected);
	}

	public function test_operations_refused_in_transaction():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__run(connection, "insert into t values(1)");
		connection.attach("x");
		connection.begin();
		__run(connection, "insert into t values(1)");
		Assert.equals(IN_TRANSACTION, __getError(function() connection.attach("y")));
		Assert.equals(IN_TRANSACTION, __getError(function() connection.detach("x")));
		Assert.equals(IN_TRANSACTION, __getError(function() connection.compact()));
		connection.rollback();
		connection.begin();
		Assert.equals("SQLError 3115 -1  []", __getError(function() connection.compact()));
		connection.rollback();
		// nor with a statement that has rows left
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select a from t union select 7";
		statement.execute(1);
		Assert.equals(IN_TRANSACTION, __getError(function() connection.attach("y")));
		Assert.equals(IN_TRANSACTION, __getError(function() connection.detach("x")));
		Assert.equals(IN_TRANSACTION, __getError(function() connection.compact()));
		statement.cancel();
		statement.text = "select 1 as a union select 2";
		statement.execute(1);
		Assert.equals("SQLError 3115 -1  []", __getError(function() connection.compact()));
		statement.cancel();
		connection.compact();
		connection.detach("x");
		Assert.isFalse(connection.inTransaction);
	}

	public function test_inTransaction_with_rows_left():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__run(connection, "insert into t values(1)");
		__run(connection, "insert into t values(2)");
		__run(connection, "insert into t values(3)");
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select a from t";
		statement.execute(1);
		Assert.isTrue(connection.inTransaction);
		statement.next(1);
		Assert.isTrue(connection.inTransaction);
		statement.next();
		Assert.isFalse(connection.inTransaction);

		statement.execute(1);
		__log(connection);
		// it is there already
		connection.begin();
		Assert.equals("SQLError 3115 2511 cannot commit - no transaction is active []", __getError(function() connection.commit()));
		Assert.equals("SQLError 3115 2510 cannot rollback - no transaction is active []", __getError(function() connection.rollback()));
		statement.cancel();
		Assert.isFalse(connection.inTransaction);
		Assert.equals(NO_TRANSACTION, __getError(function() connection.commit()));

		connection.begin();
		statement.execute(1);
		connection.commit();
		Assert.isTrue(connection.inTransaction);
		statement.next(1);
		Assert.equals("SQLError 3115 2511 cannot commit - no transaction is active []", __getError(function() connection.commit()));
		statement.cancel();
		Assert.isFalse(connection.inTransaction);

		connection.begin();
		__run(connection, "insert into t values(4)");
		statement.execute(1);
		Assert.equals("SQLError 3119 2303 cannot rollback transaction - SQL statements in progress []", __getError(function() connection.rollback()));
		Assert.isTrue(statement.executing);
		statement.cancel();
		Assert.isTrue(connection.inTransaction);
		connection.rollback();
		Assert.isFalse(connection.inTransaction);
		Assert.equals("begin, commit, begin, insert t 4, rollback", log.join(", "));

		var other = new SQLStatement();
		other.sqlConnection = connection;
		other.text = "select 1 as a union select 2";
		other.execute(1);
		Assert.isFalse(connection.inTransaction);
		statement.execute(1);
		other.cancel();
		Assert.isTrue(connection.inTransaction);
		statement.cancel();
		Assert.isFalse(connection.inTransaction);
	}

	/**
		It writes, as a statement does that changes something.
	**/
	public function test_inTransaction_after_analyze():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__run(connection, "create index i on t(a)");
		connection.begin();
		Assert.isFalse(connection.inTransaction);
		connection.analyze();
		Assert.isTrue(connection.inTransaction);
		connection.commit();
		Assert.isFalse(connection.inTransaction);
		connection.analyze();
		Assert.isFalse(connection.inTransaction);
	}

	public function test_compact():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		connection.open(file);
		__run(connection, "create table t(a)");
		connection.begin();
		var text = StringTools.lpad("", "x", 5000);
		for (i in 0...20)
		{
			__run(connection, "insert into t values(?)", [text]);
		}
		connection.commit();
		__run(connection, "delete from t where rowid > 1");
		var size = folder.resolvePath("a.db").size;
		__log(connection);
		connection.compact();
		Assert.equals("compact", log.join(", "));
		Assert.isTrue(folder.resolvePath("a.db").size < size / 2);
		__check(connection, "select count(*) as n from t", null, "[{n: 1}] 0 0");
	}

	public function test_analyze():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		__run(connection, "create index i on t(a)");
		__run(connection, "insert into t values(1)");
		__log(connection);
		connection.analyze();
		for (name in ["", "t", "main", "main.t"])
		{
			connection.analyze(name);
		}
		Assert.equals("SQLError 3115 2013 no such table: 'nosuch' [nosuch]", __getError(function() connection.analyze("nosuch")));
		Assert.equals("SQLError 3115 2013 no such table: 'sqlite_stat1' [sqlite_stat1]",
			__run(connection, "select * from sqlite_stat1"));
		connection.deanalyze();
		connection.deanalyze();
		Assert.equals("analyze, analyze, analyze, analyze, analyze, deanalyze, deanalyze", log.join(", "));
		// a statement with rows left is no reason to refuse it
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select 1 as a union select 2";
		statement.execute(1);
		connection.analyze();
		statement.next(1);
		Assert.equals("[{a: 2}]", SQLTest.describe(statement.getResult().data));
	}

	/**
		The statistics are in a table that `loadSchema()` finds by its name.
	**/
	public function test_analyze_statistics():Void
	{
		var hasStatistics = function() return __getError(function() connection.loadSchema(SQLTableSchema, "sqlite_stat1")) == "no error";
		for (name in [null, "", "t", "main.t"])
		{
			connection.open();
			__run(connection, "create table t(a)");
			__run(connection, "create index i on t(a)");
			__run(connection, "insert into t values(1)");
			Assert.isFalse(hasStatistics());
			connection.analyze(name);
			Assert.isTrue(hasStatistics());
			#if !flash
			Assert.equals(1, __countStatistics());
			#end
			connection.deanalyze();
			Assert.isTrue(hasStatistics());
			#if !flash
			Assert.equals(0, __countStatistics());
			#end
			connection.close();
		}
		connection.open();
		connection.attach("x");
		__run(connection, "create table t(a)");
		__run(connection, "create index i on t(a)");
		__run(connection, "insert into t values(1)");
		connection.analyze("x");
		Assert.isFalse(hasStatistics());
	}

	#if !flash
	private function __countStatistics():Int
	{
		return @:privateAccess connection.__database.__select("select count(*) from sqlite_stat1", 1)[0][0];
	}
	#end

	public function test_update_events():Void
	{
		connection.open();
		__run(connection, "create table p(a, b)");
		__run(connection, "create table l(m)");
		__run(connection, "create trigger tg after insert on p begin insert into l values(new.a); update l set m = 0; end");
		__log(connection);
		__runLogged("insert into p values(3, 4)", "insert p 1, insert l 1, update l 1");
		__runLogged("insert into p select 1, 2", "insert p 2, insert l 2, update l 1, update l 2");
		__runLogged("update p set a = 9", "update p 1, update p 2");
		__runLogged("update p set a = 9 where a = 1", "");
		__runLogged("delete from p where a = 9 and b = 2", "delete p 2");
		// SQLite empties the table without a look at the rows
		__runLogged("delete from p", "");
		__runLogged("insert into p values(1, 1)", "insert p 1, insert l 3, update l 1, update l 2, update l 3");
		__runLogged("delete from p where 1", "delete p 1");
		Assert.equals(17.0, connection.totalChanges);
		__runLogged("create temp table tt(a)", "");
		__runLogged("insert into tt values(1)", "insert tt 1");
		__runLogged("update temp.tt set a = 2", "update tt 1");
		__runLogged("create table \"odd 'name\"(a unique)", "");
		__runLogged("insert into \"odd 'name\" values(1)", "insert odd 'name 1");
		__runLogged("insert or replace into \"odd 'name\" values(1)", "insert odd 'name 2");
		__runLogged("insert into nosuch values(1)", "");
		connection.begin();
		__runLogged("insert into tt values(1)", "begin, insert tt 2");
		connection.rollback();
		__runLogged("insert into tt values(1)", "rollback, insert tt 2");
		Assert.equals(23.0, connection.totalChanges);
		connection.setSavepoint("a");
		__run(connection, "insert into tt values(1)");
		connection.rollbackToSavepoint("a");
		log = [];
		__runLogged("insert into tt values(1)", "insert tt 3");
		connection.rollback();
		Assert.equals(25.0, connection.totalChanges);
	}

	public function test_update_events_of_large_row_id():Void
	{
		connection.open();
		__run(connection, "create table k(id integer primary key, v)");
		var ids = [];
		connection.addEventListener(SQLUpdateEvent.INSERT, function(event:SQLUpdateEvent) ids.push(event.rowID));
		__run(connection, "insert into k values(5000000000, 1)");
		__run(connection, "insert into k values(-7, 1)");
		Assert.equals(2, ids.length);
		Assert.isTrue(ids[0] == 5000000000.0);
		Assert.isTrue(ids[1] == -7);
		__run(connection, "insert into k values(6000000000, 1)");
		Assert.isTrue(connection.lastInsertRowID == 6000000000.0);
	}

	public function test_update_events_listener_removed():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		var listener = function(event:SQLUpdateEvent) log.push(event.type);
		connection.addEventListener(SQLUpdateEvent.UPDATE, listener);
		__run(connection, "insert into t values(1)");
		__run(connection, "update t set a = 2");
		connection.removeEventListener(SQLUpdateEvent.UPDATE, listener);
		__run(connection, "update t set a = 3");
		Assert.equals("update", log.join(", "));
		__run(connection, "create table u(a)");
		__run(connection, "insert into t values(1)");
		__run(connection, "insert into u values(1)");
		connection.addEventListener(SQLUpdateEvent.UPDATE, listener);
		__run(connection, "update t set a = 4");
		__run(connection, "update u set a = 4");
		Assert.equals("update, update, update, update", log.join(", "));
		Assert.equals(8.0, connection.totalChanges);
		connection.loadSchema();
		var result = connection.getSchemaResult();
		Assert.equals(2, result.tables.length);
		Assert.equals(0, result.triggers.length);
	}

	/**
		What the notes of changes need leaves nothing behind, and does not
		touch what the program has.
	**/
	public function test_update_events_with_own_trigger():Void
	{
		connection.open();
		__log(connection);
		__run(connection, "create table t(a)");
		__run(connection, "create temp table note(a)");
		__run(connection, "create temp trigger mine after insert on t begin insert into note values(new.a); end");
		__run(connection, "insert into t values(1)");
		log.sort(Reflect.compare);
		Assert.equals("insert note 1, insert t 1", __getLog());
		Assert.equals(2.0, connection.totalChanges);
		connection.loadSchema(null, null, "temp");
		var schema = connection.getSchemaResult();
		Assert.equals("note mine", schema.tables[0].name + " " + schema.triggers[0].name);
		Assert.equals(2, schema.tables.length + schema.triggers.length + schema.indices.length + schema.views.length);
		log = [];

		// no rows, and then all of a table, with its names in all their forms
		__run(connection, "insert into t select a from t where a > 100");
		__run(connection, "delete from main.t");
		__run(connection, "insert into t values(2)");
		__run(connection, "delete from \"T\"");
		log.remove("insert note 2");
		Assert.equals("insert t 1", __getLog());
		__run(connection, "insert into t values(2)");
		__run(connection, "delete from [t] where 1");
		log.remove("insert note 3");
		Assert.equals("insert t 1, delete t 1", __getLog());
		Assert.equals(9.0, connection.totalChanges);
	}

	public function test_update_events_listener_removed_after_schema_change():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		var listener = function(event:SQLUpdateEvent) log.push(event.type + " " + event.bubbles + " " + event.cancelable);
		connection.addEventListener(SQLUpdateEvent.INSERT, listener);
		__run(connection, "create temp table note(a)");
		__run(connection, "create temp trigger mine after insert on t begin insert into note values(new.a); end");
		__run(connection, "insert into t values(1)");
		Assert.equals("insert false false, insert false false", __getLog());
		__run(connection, "create table u(a)");
		connection.removeEventListener(SQLUpdateEvent.INSERT, listener);
		__run(connection, "insert into t values(2)");
		Assert.equals("", __getLog());
		Assert.equals(4.0, connection.totalChanges);
		__check(connection, "select count(*) as n from note", null, "[{n: 2}] 0 0");
	}

	/**
		A statement with rows left locks its database, until it is cancelled.
	**/
	public function test_lock_of_rows_left():Void
	{
		__openFolder();
		connection.open(folder.resolvePath("a.db"));
		__run(connection, "create table t(a)");
		for (i in 0...5)
		{
			__run(connection, "insert into t values(?)", [i]);
		}
		var other = new SQLConnection();
		other.open(folder.resolvePath("a.db"));
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select a from t";
		statement.execute(1);
		__check(other, "insert into t values(5)", null, "SQLError 3119 -1  []");
		statement.cancel();
		__check(other, "insert into t values(5)", null, "null 1 6");
		// all of the rows, though the last call asked for as many as there are
		statement.execute(6);
		statement.next();
		__check(other, "insert into t values(6)", null, "null 1 7");
		other.close();

		// one that is cancelled leaves the rows of the other alone
		var second = new SQLStatement();
		second.sqlConnection = connection;
		second.text = "select a + 100 as b from t";
		statement.execute(1);
		second.execute(1);
		second.getResult();
		statement.cancel();
		__check(connection, "select 1 as x", null, "[{x: 1}] 0 0");
		second.next(2);
		Assert.equals("[{b: 101}, {b: 102}]", SQLTest.describe(second.getResult().data));
		second.cancel();
	}

	public function test_responder():Void
	{
		__log(connection);
		connection.open();
		var responder = new Responder(function(event:Dynamic) log.push("result " + (event : SQLEvent).type),
			function(error:Dynamic) log.push(SQLTest.describeError(error) + " " + (error : SQLError).operation));
		__run(connection, "create table t(a)");
		connection.begin(null, responder);
		connection.begin(null, responder);
		connection.commit(responder);
		Assert.equals(NO_TRANSACTION, __getError(function() connection.commit(responder)));
		connection.attach("x", null, responder);
		connection.attach("x", null, responder);
		connection.detach("x", responder);
		connection.analyze(null, responder);
		connection.deanalyze(responder);
		connection.compact(responder);
		connection.cancel(responder);
		connection.setSavepoint(null, responder);
		connection.rollbackToSavepoint(null, responder);
		connection.setSavepoint("a", responder);
		connection.releaseSavepoint("a", responder);
		connection.rollback(responder);
		connection.analyze(null, new Responder(null, null));
		connection.close(responder);
		Assert.equals([
			"open", "result begin", "SQLError 3115 2509 cannot start a transaction within a transaction [] begin", "result commit", "result attach",
			"SQLError 3125 2106 database 'x' is already in use [x] attach", "result detach", "result analyze", "result deanalyze", "result compact",
			"result setSavepoint", "result rollbackToSavepoint", "result setSavepoint", "result releaseSavepoint", "result rollback",
			"result close"
		].join("\n"), log.join("\n"));
	}

	public function test_cancel():Void
	{
		connection.open();
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select 1 as a union select 2";
		__log(connection);
		connection.cancel();
		statement.execute(1);
		connection.cancel();
		Assert.isFalse(statement.executing);
		Assert.equals("", log.join(", "));
	}

	public function test_close_rolls_back():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		connection.open(file);
		__run(connection, "create table t(a)");
		__log(connection);
		connection.begin();
		__run(connection, "insert into t values(1)");
		connection.close();
		Assert.equals("begin, insert t 1, close", log.join(", "));
		connection.open(file);
		Assert.isFalse(connection.inTransaction);
		__check(connection, "select count(*) as n from t", null, "[{n: 0}] 0 0");
	}

	public function test_two_connections():Void
	{
		__openFolder();
		var file = folder.resolvePath("a.db");
		var other = new SQLConnection();
		connection.open(file);
		other.open(file);
		var locked = "SQLError 3119 -1  []";
		__run(connection, "create table t(a)");
		__check(other, "insert into t values(1)", null, "null 1 1");
		__check(connection, "select * from t", null, "[{a: 1}] 0 0");
		connection.begin("exclusive");
		__check(other, "select * from t", null, locked);
		__check(other, "insert into t values(2)", null, locked);
		Assert.equals(locked, __getError(function() other.begin("immediate")));
		Assert.equals(NO_TRANSACTION, __getError(function() other.rollback()));
		connection.commit();
		connection.begin("immediate");
		__check(other, "select * from t", null, "[{a: 1}] 0 0");
		__check(other, "insert into t values(2)", null, locked);
		connection.commit();
		__check(other, "insert into t values(2)", null, "null 1 2");

		// what the other one does to the tables is seen
		__run(connection, "alter table t add column b date");
		__check(other, "select * from t", null, "[{a: 1, b: null}, {a: 2, b: null}] 0 0");
		__check(other, "insert into t values(3, '2020-01-02')", null, "null 1 3");
		__check(connection, "select b from t where a = 3", null, "[{b: Date(2020-01-02 00:00:00)}] 0 0");
		__run(connection, "drop table t");
		__check(other, "select * from t", null, "SQLError 3115 2013 no such table: 't' [t]");
		__run(connection, "create table t(a boolean)");
		__check(other, "insert into t values(5)", null, "null 1 1");
		__check(connection, "select a, typeof(a) as t from t", null, "[{a: true, t: 'integer'}] 0 0");
		other.close();
	}

	public function test_loadSchema_nothing():Void
	{
		connection.open();
		Assert.equals("SQLError 3115 1010 No schema objects in database 'main' were found. [main]", __getError(function() connection.loadSchema()));
		Assert.equals("SQLError 3115 1009 No schema objects with type 'table' in database 'main' were found. [table, main]",
			__getError(function() connection.loadSchema(SQLTableSchema)));
		Assert.equals("SQLError 3115 1008 The schema object with name 'zz' in database 'main' was not found. [zz, main]",
			__getError(function() connection.loadSchema(null, "zz")));
		Assert.equals("SQLError 3115 1007 The schema object with name 'zz' of type 'view' in database 'main' was not found. [zz, view, main]",
			__getError(function() connection.loadSchema(SQLViewSchema, "zz")));
		Assert.equals("ArgumentError Error #3111: An invalid schema type was specified.", __getError(function() connection.loadSchema(SQLSchema)));
		Assert.equals("ArgumentError Error #3111: An invalid schema type was specified.", __getError(function() connection.loadSchema(Event)));
		Assert.isNull(connection.getSchemaResult());
	}

	public function test_loadSchema():Void
	{
		connection.open();
		__log(connection);
		for (sql in [
			"create table t1(a integer primary key autoincrement not null, b text collate NOCASE, c varchar(20) default 'x', d String, e, f NUMERIC(10,5) unique, "
			+ "g Date, h Boolean not null, i long char, j int, l blob, m xml, o object, p bytearray, t \"my type\", "
			+ "v character varying ( 10 , 2 ) check (v > 1), [w x] none collate binary, x String collate nocase)",
			"create  table  [t2] ( x int primary key , y ) ; ", "CREATE TEMP TABLE t3(a string)", "create table t5(a, b, primary key(a, b))",
			"create index i1 on t1(b, c desc)", "create unique index if not exists main.i2 on t1(b)",
			"create view v1 as select a, b as bb, 1+1, g from t1", "create trigger tr1 after insert on t1 begin select 1; select 2; end"
		])
		{
			__query(connection, sql);
		}
		connection.loadSchema();
		Assert.equals("schema", log.join(", "));
		var result = connection.getSchemaResult();
		Assert.isNull(connection.getSchemaResult());
		var found = [];
		for (table in result.tables)
		{
			found.push("table " + table.database + " " + table.name + " " + table.sql);
			for (column in table.columns)
			{
				found.push("  " + [
					column.name, Std.string(column.dataType), Std.string(column.allowNull), Std.string(column.primaryKey), Std.string(column.autoIncrement),
					(cast column.defaultCollationType : String)
				].join("|"));
			}
		}
		for (view in result.views)
		{
			found.push("view " + view.database + " " + view.name + " " + view.sql);
			for (column in view.columns)
			{
				found.push("  " + column.name + "|" + column.dataType + "|" + column.allowNull);
			}
		}
		for (index in result.indices)
		{
			found.push("index " + index.name + " " + index.table + " " + index.sql);
		}
		for (trigger in result.triggers)
		{
			found.push("trigger " + trigger.name + " " + trigger.table + " " + trigger.sql);
		}
		var expected = [
			"table main t1 CREATE TABLE t1(a integer primary key autoincrement not null, b text collate NOCASE, c varchar(20) default 'x', d String, e, "
			+ "f NUMERIC(10,5) unique, g Date, h Boolean not null, i long char, j int, l blob, m xml, o object, p bytearray, t \"my type\", "
			+ "v character varying ( 10 , 2 ) check (v > 1), [w x] none collate binary, x String collate nocase)",
			"  a|integer|false|true|true|binary",
			"  b|text|true|false|false|noCase",
			"  c|varchar(20)|true|false|false|binary",
			"  d|String|true|false|false|binary",
			"  e|null|true|false|false|binary",
			"  f|NUMERIC(10,5)|true|false|false|binary",
			"  g|Date|true|false|false|binary",
			"  h|Boolean|false|false|false|binary",
			"  i|long char|true|false|false|binary",
			"  j|int|true|false|false|binary",
			"  l|blob|true|false|false|binary",
			"  m|xml|true|false|false|binary",
			"  o|object|true|false|false|binary",
			"  p|bytearray|true|false|false|binary",
			"  t|my type|true|false|false|binary",
			"  v|character varying ( 10 , 2 )|true|false|false|binary",
			"  w x|none|true|false|false|binary",
			"  x|String|true|false|false|binary",
			"table main t2 CREATE TABLE [t2] ( x int primary key , y )",
			"  x|int|false|true|false|binary",
			"  y|null|true|false|false|binary",
			"table main t5 CREATE TABLE t5(a, b, primary key(a, b))",
			"  a|null|false|true|false|binary",
			"  b|null|false|true|false|binary",
			"view main v1 CREATE VIEW v1 as select a, b as bb, 1+1, g from t1",
			"  a|null|true",
			"  bb|null|true",
			"  1+1|null|true",
			"  g|null|true",
			"index i1 t1 CREATE INDEX i1 on t1(b, c desc)",
			"index i2 t1 CREATE UNIQUE INDEX i2 on t1(b)",
			"trigger tr1 t1 CREATE TRIGGER tr1 after insert on t1 begin select 1; select 2; end"
		];
		Assert.equals(expected.length, found.length);
		for (i in 0...expected.length)
		{
			Assert.equals(expected[i], found[i]);
		}
	}

	public function test_loadSchema_of_columns():Void
	{
		connection.open();
		for (sql in [
			"create table t(a string collate NOCASE not null, b string not null collate NOCASE unique, c string collate binary, d collate NOCASE, e text collate nocase, k integer)",
			"create table k(k integer primary key autoincrement, a)", "create view v as select k, a from k", "create table s(d date)",
			"create trigger tr after insert on t begin update s set d='2020-01-02' ; end"
		])
		{
			__check(connection, sql, null, "null 0 0");
		}
		var getColumns = function(table:SQLTableSchema) return [for (column in (table.columns : Array<Dynamic>)) column.name + " " + column.dataType + " "
			+ column.defaultCollationType + " " + column.autoIncrement + " " + column.primaryKey + " " + column.allowNull].join(", ");
		connection.loadSchema();
		var schema = connection.getSchemaResult();
		Assert.equals("a string noCase false false false, b string noCase false false false, c string binary false false true, d null noCase false false true, "
			+ "e text binary false false true, k integer binary false false true", getColumns(schema.tables[0]));
		Assert.equals("k integer binary true true false, a null binary false false true", getColumns(schema.tables[1]));
		Assert.equals("k null binary false false true, a null binary false false true", getColumns(schema.views[0]));
		Assert.equals("CREATE TRIGGER tr after insert on t begin update s set d='2020-01-02' ; end", schema.triggers[0].sql);
	}

	public function test_loadSchema_in_transaction():Void
	{
		connection.open();
		__run(connection, "create table t(a)");
		connection.loadSchema();
		Assert.isFalse(connection.inTransaction);
		connection.begin();
		Assert.isFalse(connection.inTransaction);
		// it reads a table too
		connection.loadSchema();
		Assert.isTrue(connection.inTransaction);
		connection.rollback();
	}

	public function test_loadSchema_of_quoted_types():Void
	{
		connection.open();
		var sql = "CREATE TABLE t(a \"my type\" (10), b [my type], c `x y`, d 'String', e \"a\"\"b\", f my \"string\", g \"my\" type, h \"text\" not null, i \"\", "
			+ "j \"date\", k)";
		__run(connection, sql);
		connection.loadSchema();
		var table = connection.getSchemaResult().tables[0];
		Assert.equals(sql, table.sql);
		Assert.equals("my type|my type|x y|String|a\"b|my \"string\"|my|text||date|null", [
			for (column in table.columns) Std.string(column.dataType)
		].join("|"));
		__run(connection, "insert into t(d, f, h, j) values(?, ?, ?, ?)", ["007", "007", "007", "2020-01-02"]);
		__check(connection, "select d, f, h, j from t", null, "[{d: '007', f: '007', h: '007', j: Date(2020-01-02 00:00:00)}] 0 0");
	}

	#if !flash
	public function test_loadSchema_of_quoted_names():Void
	{
		// AIR finds no columns of these
		connection.open();
		__run(connection, "create table [t 2](a int, b)");
		__run(connection, "create view \"v'2\" as select a from [t 2]");
		Assert.equals("t 2:2 | v'2:1 |  | ", __load(null, null, "main", true));
	}
	#end

	public function test_loadSchema_arguments():Void
	{
		connection.open();
		for (sql in [
			"create table t1(a unique, b)", "create table t2(a integer primary key autoincrement)", "create temp table t3(a)", "create index i1 on t1(b)",
			"create view v1 as select a from t1", "create trigger tr1 after insert on t1 begin select 1; end"
		])
		{
			__query(connection, sql);
		}
		connection.attach("x");
		__query(connection, "create table x.xt(a)");
		Assert.equals("t1:2 t2:1 | v1:1 | i1 | tr1", __load(null, null, "main", true));
		Assert.equals("t1:0 t2:0 | v1:0 | i1 | tr1", __load(null, null, "main", false));
		Assert.equals("t1:2 t2:1 |  |  | ", __load(SQLTableSchema, null, "main", true));
		Assert.equals(" | v1:1 |  | ", __load(SQLViewSchema, null, "main", true));
		Assert.equals(" |  | i1 | ", __load(SQLIndexSchema, null, "main", true));
		Assert.equals(" |  |  | tr1", __load(SQLTriggerSchema, null, "main", true));
		// a table's name is that of its indices and triggers too
		Assert.equals("t1:2 |  | i1 | tr1", __load(null, "t1", "main", true));
		Assert.equals(" |  | sqlite_autoindex_t1_1 i1 | ", __load(SQLIndexSchema, "t1", "main", true));
		Assert.equals(" |  | i1 | ", __load(null, "i1", "main", true));
		Assert.equals(" | v1:1 |  | ", __load(null, "v1", "main", true));
		Assert.equals("t3:1 |  |  | ", __load(null, null, "temp", true));
		Assert.equals("xt:1 |  |  | ", __load(null, null, "x", true));
		Assert.equals("SQLError 3115 1007 The schema object with name 'v1' of type 'table' in database 'main' was not found. [v1, table, main]",
			__load(SQLTableSchema, "v1", "main", true));
		Assert.equals("SQLError 3115 1008 The schema object with name 'T1' in database 'main' was not found. [T1, main]",
			__load(null, "T1", "main", true));
		Assert.equals("SQLError 3115 1010 No schema objects in database 'nosuch' were found. [nosuch]", __load(null, null, "nosuch", true));
		Assert.equals("sqlite_sequence:2 |  |  | ", __load(SQLTableSchema, "sqlite_sequence", "main", true));

		connection.loadSchema(SQLViewSchema);
		connection.loadSchema(SQLIndexSchema);
		Assert.equals("i1", connection.getSchemaResult().indices[0].name);
		Assert.equals("v1", connection.getSchemaResult().views[0].name);
		Assert.isNull(connection.getSchemaResult());

		var result:SQLSchemaResult = null;
		connection.loadSchema(null, "i1", "main", true, new Responder(function(value:Dynamic) result = value));
		Assert.equals("i1", result.indices[0].name);
		Assert.isNull(connection.getSchemaResult());
	}

	public function test_loadSchema_after_alter():Void
	{
		connection.open();
		__run(connection, "create table t(a string)");
		__run(connection, "alter table t add column z String");
		__run(connection, "alter table t add column y object");
		__run(connection, "insert into t values(1, 2, 3)");
		__check(connection, "select a, z, y from t", null, "[{a: '1', y: 3, z: '2'}] 0 0");
		connection.loadSchema(SQLTableSchema, "t");
		var table = connection.getSchemaResult().tables[0];
		Assert.equals("CREATE TABLE t(a string, z String, y object)", table.sql);
		Assert.equals("string,String,object", [for (column in table.columns) column.dataType].join(","));
	}

	public function test_types_with_lengths():Void
	{
		__openFolder();
		connection.open(folder.resolvePath("a.db"));
		var sql = "CREATE TABLE t(a STRING(5,2), b STRING ( 5 , +2 ), c 'STRING'(5), d \"STRING\" (5), e [STRING](5), f MY STRING(5), "
			+ "g STRING /* x */ (5) collate nocase, h STRING(-5) not null default 'x', i STRING \"y\"(5), j \"STRING(50)\", k XML(100), l OBJECT(10), n BYTEARRAY(20))";
		__check(connection, sql, null, "null 0 0");
		__check(connection, "alter table t add o STRING(20)", null, "null 0 0");
		__check(connection, "alter table t add column p XML (20) default 'x'", null, "null 0 0");
		__check(connection, "create table u(a STRING(20) TEXT)", null, "SQLError 3115 2003 near 'TEXT': syntax error [TEXT]");
		__check(connection, "alter table t add q STRING)", null, "SQLError 3115 2003 near ')': syntax error [)]");
		__check(connection, "create table u(a STRING(x))", null, "SQLError 3115 2003 near 'x': syntax error [x]");
		__check(connection, "insert into t(a, b, c, d, e, f, g, h, i, j, o) values('001', '002', '003', '004', '005', '006', '007', 8, '009', '010', '011')", null,
			"null 1 1");
		var row = "[{a: '001', b: '002', c: '003', d: '004', e: '005', f: '006', g: '007', h: '8', i: '009', j: '010', o: '011'}] 0 0";
		var types = "STRING(5,2)|STRING ( 5 , +2 )|STRING|STRING|STRING|MY STRING(5)|STRING /* x */ (5)|STRING(-5)|STRING \"y\"(5)|STRING(50)|XML(100)|OBJECT(10)|"
			+ "BYTEARRAY(20)|STRING(20)|XML (20)";
		sql = sql.substr(0, sql.length - 1) + ", o STRING(20), p XML (20) default 'x')";
		for (i in 0...2)
		{
			__check(connection, "select a, b, c, d, e, f, g, h, i, j, o from t", null, row);
			connection.loadSchema(SQLTableSchema, "t");
			var table = connection.getSchemaResult().tables[0];
			Assert.equals(sql, table.sql);
			Assert.equals(types, [for (column in table.columns) column.dataType].join("|"));
			// the file opens again
			connection.close();
			connection.open(folder.resolvePath("a.db"), SQLMode.UPDATE);
		}
	}

	public function test_views_that_do_not_work():Void
	{
		connection.open();
		__checkAll([
			["create table t(a INTEGER, b String)", "null 0 0"],
			["create temp table tt(c)", "null 0 0"],
			["insert into t values(1, 'x')", "null 1 1"]
		]);
		connection.attach("x");
		__checkAll([
			["insert into main.v values(1)", "SQLError 3115 2013 no such table: 'main.v' [main, v]"],
			["CREATE VIEW v AS SELECT a", "SQLError 3115 2036 no such column: 'a' [a]"],
			["CREATE VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW v AS SELECT a FROM t WHERE zz = 1", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW v AS SELECT a FROM nope", "SQLError 3115 2013 no such table: 'main.nope' [main, nope]"],
			["CREATE VIEW v AS SELECT c FROM tt", "SQLError 3115 2013 no such table: 'main.tt' [main, tt]"],
			["CREATE VIEW v AS SELECT c FROM temp.tt", "SQLError 3115 2054 view 'v' cannot reference objects in database 'temp' [view, v, temp]"],
			["CREATE VIEW v AS SELECT nofun(a) FROM t", "SQLError 3115 2094 no such function: 'nofun' [nofun]"],
			["CREATE VIEW v AS SELECT a FROM t UNION SELECT a FROM t ORDER BY zz",
				"SQLError 3115 2019 1st ORDER BY term does not match any column in the result set [1st]"],
			["CREATE VIEW main.v AS SELECT zz FROM main.t", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW IF NOT EXISTS v AS SELECT zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW \"if\" AS SELECT zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW IF NOT EXISTS main.v AS SELECT zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE TEMP VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE TEMPORARY VIEW v AS SELECT a FROM nope", "SQLError 3115 2013 no such table: 'nope' [nope]"],
			["CREATE TEMP VIEW IF NOT EXISTS v AS SELECT zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE TEMP VIEW self AS SELECT a FROM self", "SQLError 3115 2013 no such table: 'self' [self]"],
			["CREATE VIEW x.v AS SELECT a FROM t", "SQLError 3115 2013 no such table: 'x.t' [x, t]"]
		]);
		Assert.equals("t:2 |  |  | ", __load(null, null, "main", true));
		Assert.equals("tt:1 |  |  | ", __load(null, null, "temp", true));
		Assert.equals("SQLError 3115 1010 No schema objects in database 'x' were found. [x]", __getError(function() connection.loadSchema(null, null, "x")));

		__checkAll([
			["CREATE VIEW v AS SELECT a FROM t", "null 0 0"],
			// a name that is taken comes before what is wrong with the rest
			["CREATE VIEW v AS SELECT zz FROM t", "SQLError 3115 2061 table 'v' already exists [v]"],
			["CREATE VIEW V AS SELECT zz FROM t", "SQLError 3115 2061 table 'V' already exists [V]"],
			["CREATE VIEW t AS SELECT zz FROM t", "SQLError 3115 2061 table 't' already exists [t]"],
			["CREATE VIEW IF NOT EXISTS v AS SELECT zz FROM t", "null 0 0"],
			["CREATE VIEW IF NOT EXISTS V AS SELECT zz FROM t", "null 0 0"],
			["CREATE VIEW IF NOT EXISTS t AS SELECT zz FROM t", "null 0 0"],
			["CREATE TEMP VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["SELECT * FROM v", "[{a: 1}] 0 0"],
			["CREATE TEMP VIEW v AS SELECT c FROM tt", "null 0 0"],
			["CREATE TEMP VIEW IF NOT EXISTS v AS SELECT zz", "null 0 0"],
			["SELECT * FROM v", "null 0 0"],
			["SELECT * FROM main.v", "[{a: 1}] 0 0"],
			["CREATE VIEW [odd \"one] AS SELECT zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW [odd \"one] AS SELECT 5 as f", "null 0 0"],
			["CREATE VIEW IF NOT EXISTS [odd \"one] AS SELECT zz", "null 0 0"]
		]);
		Assert.equals("t:0 | v:0 odd \"one:0 |  | ", __load(null, null, "main", false));
		Assert.equals("tt:1 | v:1 |  | ", __load(null, null, "temp", true));
	}

	public function test_view_that_does_not_work_in_transaction():Void
	{
		connection.open();
		__checkAll([
			["create table t(a INTEGER, b String)", "null 0 0"],
			["insert into t values(1, 'x')", "null 1 1"]
		]);
		connection.begin();
		__checkAll([
			["insert into t values(5, 'z')", "null 1 2"],
			["CREATE VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"]
		]);
		Assert.isTrue(connection.inTransaction);
		__checkAll([
			["CREATE VIEW v AS SELECT a FROM t", "null 0 0"],
			["insert into t values(6, 'z')", "null 1 3"],
			["SELECT * FROM v", "[{a: 1}, {a: 5}, {a: 6}] 0 0"]
		]);
		connection.rollback();
		__checkAll([
			["SELECT * FROM v", "SQLError 3115 2013 no such table: 'v' [v]"],
			["SELECT * FROM t", "[{a: 1, b: 'x'}] 0 0"],
			["CREATE VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"]
		]);
		Assert.isFalse(connection.inTransaction);
		Assert.equals(3, connection.totalChanges);
		Assert.equals(3, connection.lastInsertRowID);

		// a statement with rows left goes on
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "SELECT a FROM t UNION ALL SELECT 7 UNION ALL SELECT 8";
		statement.execute(1);
		Assert.equals("[{a: 1}]", SQLTest.describe(statement.getResult().data));
		__checkAll([
			["CREATE VIEW v AS SELECT zz FROM t", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["CREATE VIEW v AS SELECT a FROM t", "null 0 0"]
		]);
		statement.next();
		Assert.equals("[{a: 7}, {a: 8}]", SQLTest.describe(statement.getResult().data));
	}

	public function test_loadSchema_of_broken_views():Void
	{
		connection.open();
		__checkAll([
			["create table t(a INTEGER, b String)", "null 0 0"],
			["create table k(d)", "null 0 0"],
			["CREATE VIEW v AS SELECT a, b FROM t", "null 0 0"],
			["CREATE VIEW v2 AS SELECT d FROM k", "null 0 0"],
			["CREATE VIEW v3 AS SELECT b FROM v", "null 0 0"],
			["create index i on k(d)", null],
			["create trigger g after insert on k begin select a from t; end", "null 0 0"],
			["drop table t", null]
		]);
		Assert.equals("k:1 | v:0 v2:1 v3:0 | i | g", __load(null, null, "main", true));
		Assert.equals(" | v:0 v2:1 v3:0 |  | ", __load(SQLViewSchema, null, "main", true));
		Assert.equals(" | v:0 |  | ", __load(SQLViewSchema, "v", "main", true));
		Assert.equals(" | v:0 v2:0 v3:0 |  | ", __load(SQLViewSchema, null, "main", false));
		connection.loadSchema(SQLViewSchema, "v");
		Assert.equals("CREATE VIEW v AS SELECT a, b FROM t", connection.getSchemaResult().views[0].sql);
		__checkAll([
			["SELECT * FROM v", "SQLError 3115 2013 no such table: 'main.t' [main, t]"],
			["CREATE VIEW v4 AS SELECT * FROM v", "SQLError 3115 2013 no such table: 'main.t' [main, t]"],
			["CREATE VIEW IF NOT EXISTS v AS SELECT 1 as a", "null 0 0"],
			["CREATE VIEW v AS SELECT 1 as a", "SQLError 3115 2061 table 'v' already exists [v]"],
			["create table t(a)", "null 0 0"]
		]);
		Assert.equals(" | v:0 v2:1 v3:0 |  | ", __load(SQLViewSchema, null, "main", true));
		__checkAll([
			["alter table t add column b", "null 0 0"],
			["insert into t values(1, 2)", "null 1 1"],
			["SELECT * FROM v3", "[{b: 2}] 0 0"]
		]);
		Assert.equals(" | v:2 v2:1 v3:1 |  | ", __load(SQLViewSchema, null, "main", true));
	}

	/**
		Views, triggers and references keep the old name, so that a table can be
		made anew under it.
	**/
	public function test_renamed_table():Void
	{
		connection.open();
		__checkAll([
			["create table t(a INTEGER, b String)", "null 0 0"],
			["insert into t values(1, 'x')", "null 1 1"],
			["CREATE VIEW v AS SELECT a, b FROM t", "null 0 0"],
			["create trigger g after insert on t begin update t set b = 'new' where a = new.a; end", "null 0 0"],
			["alter table t rename to old", "null 0 0"],
			["SELECT * FROM v", "SQLError 3115 2013 no such table: 'main.t' [main, t]"],
			["insert into old values(2, 'y')", "SQLError 3115 2013 no such table: 'main.t' [main, t]"]
		]);
		Assert.equals("old:2 | v:0 |  | g", __load(null, null, "main", true));
		__checkAll([
			["create table t(a INTEGER, b String, c)", "null 0 0"],
			["insert into t(a, b) select a, b from old", "null 1 1"],
			["drop table old", null],
			["insert into t values(9, 'q', 3)", "null 1 2"],
			["SELECT * FROM v", "[{a: 1, b: 'x'}, {a: 9, b: 'q'}] 0 0"]
		]);
		Assert.equals("t:3 | v:2 |  | ", __load(null, null, "main", true));
	}

	public function test_triggers_that_do_not_work():Void
	{
		connection.open();
		__checkAll([
			["create table t(a INTEGER, b String)", "null 0 0"],
			["create trigger g after insert on t begin insert into nope values(1); end", "null 0 0"],
			["insert into t values(1, 'x')", "SQLError 3115 2013 no such table: 'main.nope' [main, nope]"],
			["drop trigger g", null],
			["create trigger g after insert on t begin select zz from t; end", "null 0 0"],
			["insert into t values(1, 'x')", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["create trigger g2 after insert on t begin insert into nodb.t values(1); end",
				"SQLError 3115 2512 qualified table names are not allowed on INSERT, UPDATE, and DELETE statements within triggers []"],
			["create view v as select a from t", "null 0 0"]
		]);
		// AIR has the name with that of its database
		var database = #if flash "main." #else "" #end;
		__checkAll([
			["create trigger g3 before insert on v begin select 1; end",
				"SQLError 3115 2032 cannot create BEFORE trigger on view: '" + database + "v' [" + database + "v]"],
			["create trigger g3 after insert on v begin select 1; end",
				"SQLError 3115 2032 cannot create AFTER trigger on view: '" + database + "v' [" + database + "v]"],
			["create trigger g3 instead of insert on t begin select 1; end",
				"SQLError 3115 2033 cannot create INSTEAD OF trigger on table: '" + database + "t' [" + database + "t]"]
		]);
		Assert.equals("t:2 | v:1 |  | g", __load(null, null, "main", true));
	}

	private function __checkAll(cases:Array<Array<String>>, ?pos:haxe.PosInfos):Void
	{
		for (row in cases)
		{
			__check(connection, row[0], null, row[1], pos);
		}
	}

	private function __load(type:Class<Dynamic>, name:String, database:String, includeColumns:Bool):String
	{
		try
		{
			connection.loadSchema(type, name, database, includeColumns);
		}
		catch (e:Error)
		{
			return SQLTest.describeError(e);
		}
		var result = connection.getSchemaResult();
		return [
			[for (table in result.tables) table.name + ":" + table.columns.length].join(" "),
			[for (view in result.views) view.name + ":" + view.columns.length].join(" "),
			[for (index in result.indices) index.name].join(" "),
			[for (trigger in result.triggers) trigger.name].join(" ")
		].join(" | ");
	}

	private function __runLogged(sql:String, expected:String, ?pos:haxe.PosInfos):Void
	{
		__run(connection, sql);
		Assert.equals(expected, log.join(", "), pos);
		log = [];
	}
	#else
	public function test_open_unsupported():Void
	{
		__log(connection);
		for (method in [function() connection.open(), function() connection.openAsync()])
		{
			try
			{
				method();
				Assert.fail("no error");
			}
			catch (e:SQLError)
			{
				Assert.equals(3134, e.errorID);
				Assert.equals("Error #3134: Feature not supported on this operating system.", e.message);
				Assert.equals("open", (cast e.operation : String));
			}
		}
		Assert.isFalse(connection.connected);
		Assert.equals("", log.join(", "));
	}
	#end

	private function __getState():String
	{
		return [
			Std.string(connection.connected), Std.string(connection.autoCompact), Std.string(connection.cacheSize), (cast connection.columnNameStyle : String),
			Std.string(connection.pageSize), Std.string(connection.totalChanges), Std.string(connection.lastInsertRowID), Std.string(connection.inTransaction)
		].join(" ");
	}

	private function __log(connection:SQLConnection):Void
	{
		for (type in [
			"open", "close", "begin", "commit", "rollback", "setSavepoint", "releaseSavepoint", "rollbackToSavepoint", "attach", "detach", "analyze",
			"deanalyze", "compact", "cancel", "schema", "error"
		])
		{
			connection.addEventListener(type, function(event:Event) log.push(event.type));
		}
		for (type in ["insert", "update", "delete"])
		{
			connection.addEventListener(type, function(event:SQLUpdateEvent) log.push(event.type + " " + event.table + " " + event.rowID));
		}
	}
}

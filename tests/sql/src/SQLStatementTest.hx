package;

import openfl.data.SQLColumnNameStyle;
import openfl.data.SQLConnection;
import openfl.data.SQLResult;
import openfl.data.SQLStatement;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.ReferenceError;
import openfl.errors.SQLError;
import openfl.errors.TypeError;
import openfl.events.SQLEvent;
import openfl.net.Responder;
import openfl.utils.ByteArray;
import openfl.utils.Object;
import openfl.xml.XML;
import openfl.xml.XMLList;
import utest.Assert;

/**
	Every text that a statement is expected to give is what AIR 32 gave for it.
	Where a list leaves out a statement that one would look for, AIR does
	something there that OpenFL does not take over.
**/
class SQLStatementTest extends SQLTest
{
	#if (cpp || neko || air)
	private var connection:SQLConnection;

	public function setup():Void
	{
		connection = new SQLConnection();
		connection.open();
	}

	public function teardown():Void
	{
		connection.close();
		connection = null;
	}

	/**
		Runs statements one after the other. Each has the text of what it gives,
		or `null` to run it without a look at that, and values for parameters.
	**/
	private function __checkAll(cases:Array<Array<Dynamic>>, ?pos:haxe.PosInfos):Void
	{
		for (entry in cases)
		{
			__check(connection, entry[0], entry[2], entry[1], pos);
		}
	}

	public function test_new():Void
	{
		var statement = new SQLStatement();
		Assert.isFalse(statement.executing);
		Assert.equals("", statement.text);
		Assert.isNull(statement.sqlConnection);
		Assert.isNull(statement.getResult());
		Assert.equals("{}", SQLTest.describe(statement.parameters));
		#if !flash
		// the class Object in AIR
		Assert.isNull(statement.itemClass);
		#end
	}

	public function test_execute_order_of_errors():Void
	{
		var statement = new SQLStatement();
		Assert.equals("IllegalOperationError Error #3108: Operation is not permitted when the SQLStatement.text property is not set.",
			__getError(function() statement.execute()));
		statement.text = "select 1 as a";
		Assert.equals("IllegalOperationError Error #3109: Operation is not permitted when the SQLStatement.sqlConnection property is not set.",
			__getError(function() statement.execute()));
		statement.sqlConnection = new SQLConnection();
		Assert.equals("IllegalOperationError Error #3104: A SQLConnection must be open to perform this operation.", __getError(function() statement.execute()));
		Assert.isFalse(statement.executing);
		Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
			__getError(function() statement.next()));
	}

	public function test_text():Void
	{
		var statement = __create("select 1 as a union select 2");
		Assert.equals("TypeError Error #1009: Cannot access a property or method of a null object reference.",
			__getError(function() statement.text = null).split(" of a null object reference.")[0] + " of a null object reference.");
		Assert.equals("select 1 as a union select 2", statement.text);
		statement.execute(1);
		Assert.equals("IllegalOperationError Error #3106: Property cannot be changed while SQLStatement.executing is true.",
			__getError(function() statement.text = "select 2"));
		statement.cancel();
		statement.text = "select 2 as b";
		statement.execute();
		Assert.equals("[{b: 2}]", SQLTest.describe(statement.getResult().data));
	}

	public function test_execute_result():Void
	{
		var statement = __create("select 1 as a, 'x' as b union all select 2, null");
		var types = [];
		statement.addEventListener(SQLEvent.RESULT, function(event:SQLEvent)
		{
			types.push(event.type + " " + statement.executing + " " + (event.target == statement));
		});
		statement.execute();
		Assert.equals("result false true", types.join(", "));
		Assert.isFalse(statement.executing);
		var result = statement.getResult();
		Assert.equals("[{a: 1, b: 'x'}, {a: 2, b: null}]", SQLTest.describe(result.data));
		Assert.isTrue(result.complete);
		Assert.equals(0.0, result.rowsAffected);
		Assert.equals(0.0, result.lastInsertRowID);
		Assert.isNull(statement.getResult());
	}

	public function test_getResult_newest_first():Void
	{
		var statement = __create("select ? as a");
		var parameters:Object = statement.parameters;
		for (i in 1...4)
		{
			parameters[0] = i;
			statement.execute();
		}
		Assert.equals("[{a: 3}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("[{a: 2}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("[{a: 1}]", SQLTest.describe(statement.getResult().data));
		Assert.isNull(statement.getResult());
	}

	public function test_prefetch():Void
	{
		// prefetch, then what each call gives until the statement is done
		var expected:Array<Array<Dynamic>> = [
			[-1, "3 true"], [0, "null true"], [-2, "null true"], [1, "1 false", "1 false", "1 false", "null true"], [2, "2 false", "1 true"],
			[3, "3 false", "null true"], [4, "3 true"]
		];
		for (row in expected)
		{
			var statement = __create("select 1 as a union all select 2 union all select 3");
			var found:Array<Dynamic> = [row[0]];
			statement.execute(row[0]);
			while (found.length < 6)
			{
				var result = statement.getResult();
				found.push((result.data == null ? "null" : Std.string(result.data.length)) + " " + result.complete);
				Assert.equals(!result.complete, statement.executing);
				if (result.complete) break;
				statement.next(row[0]);
			}
			Assert.equals(row.join(", "), found.join(", "));
		}
	}

	public function test_next():Void
	{
		var statement = __create("select 1 as a union all select 2 union all select 3 union all select 4");
		statement.execute(1);
		Assert.equals("[{a: 1}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("IllegalOperationError Error #3110: Operation cannot be performed while SQLStatement.executing is true.",
			__getError(function() statement.execute()));
		statement.next(2);
		Assert.equals("[{a: 2}, {a: 3}]", SQLTest.describe(statement.getResult().data));
		// for every row that is left
		statement.next();
		var result = statement.getResult();
		Assert.equals("[{a: 4}]", SQLTest.describe(result.data));
		Assert.isTrue(result.complete);
		Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
			__getError(function() statement.next()));
		statement.execute(2);
		Assert.equals("[{a: 1}, {a: 2}]", SQLTest.describe(statement.getResult().data));
	}

	/**
		An error in a later row ends the statement, and nothing of it stays open.
	**/
	public function test_next_error():Void
	{
		__run(connection, "create table e(a, b)");
		__run(connection, "insert into e values('x', '!')");
		__run(connection, "insert into e values('y', '!!')");
		connection.begin();
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = "select a like 'x' escape b as c from e";
		statement.execute(1);
		Assert.equals("[{c: 1}]", SQLTest.describe(statement.getResult().data));
		Assert.isTrue(statement.executing);
		Assert.equals("SQLError 3115 -1  []", __getError(function() statement.next(1)));
		Assert.isFalse(statement.executing);
		Assert.isNull(statement.getResult());
		connection.rollback();
		Assert.isFalse(connection.inTransaction);
		connection.compact();
		Assert.equals("[{n: 2}]", SQLTest.describe(__query(connection, "select count(*) as n from e").data));

		// the same if another statement comes between, and the rows before the
		// one that fails are given
		for (escape in ["!", "!", "!!"])
		{
			__run(connection, "insert into e values('x', ?)", [escape]);
		}
		statement.text = "select a like 'x' escape b as c, a from e where rowid > 2";
		statement.execute(1);
		Assert.equals("[{a: 'x', c: 1}]", SQLTest.describe(statement.getResult().data));
		__check(connection, "select 1 as x", null, "[{x: 1}] 0 0");
		statement.next(1);
		Assert.equals("[{a: 'x', c: 1}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("SQLError 3115 -1  []", __getError(function() statement.next(1)));
		Assert.isFalse(statement.executing);
		Assert.isNull(statement.getResult());
		__check(connection, "select 1 as x", null, "[{x: 1}] 0 0");
	}

	public function test_next_between_other_statements():Void
	{
		__run(connection, "create table t(a integer)");
		for (i in 1...6)
		{
			__run(connection, "insert into t values(?)", [i]);
		}
		var first = __create("select a from t where a > 1");
		var second = __create("select a from t order by a desc");
		var found = [];
		first.execute(1);
		second.execute(1);
		while (first.executing || second.executing)
		{
			for (statement in [first, second])
			{
				var result = statement.getResult();
				found.push(SQLTest.describe(result == null ? null : result.data));
				if (statement.executing) statement.next(2);
			}
			__run(connection, "select count(*) as n from t");
		}
		found.push(SQLTest.describe(first.getResult()));
		found.push(SQLTest.describe(second.getResult().data));
		Assert.equals("[{a: 2}] [{a: 5}] [{a: 3}, {a: 4}] [{a: 4}, {a: 3}] [{a: 5}] [{a: 2}, {a: 1}] null null", found.join(" "));
	}

	public function test_cancel():Void
	{
		var statement = __create("select 1 as a union all select 2 union all select 3");
		var count = 0;
		statement.addEventListener(SQLEvent.RESULT, function(_) count++);
		statement.cancel();
		statement.execute(1);
		statement.cancel();
		Assert.isFalse(statement.executing);
		Assert.equals(1, count);
		Assert.equals("[{a: 1}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
			__getError(function() statement.next()));
		statement.execute(2);
		Assert.equals("[{a: 1}, {a: 2}]", SQLTest.describe(statement.getResult().data));
		statement.cancel();

		// after an error too
		statement.text = "select nosuch";
		Assert.equals("SQLError 3115 2036 no such column: 'nosuch' [nosuch]", __getError(function() statement.execute()));
		statement.text = "select 1 as a union all select 2";
		statement.execute(1);
		statement.cancel();
		Assert.isFalse(statement.executing);
	}

	#if !flash
	/**
		AIR takes the other connection, and next() does nothing then.
	**/
	public function test_sqlConnection_while_executing():Void
	{
		var statement = __create("select 1 as a union all select 2");
		statement.execute(1);
		var other = new SQLConnection();
		statement.sqlConnection = other;
		Assert.isTrue(statement.executing);
		statement.next();
		Assert.equals("[{a: 2}]", SQLTest.describe(statement.getResult().data));
		Assert.equals("IllegalOperationError Error #3104: A SQLConnection must be open to perform this operation.", __getError(function() statement.execute()));
	}
	#end

	public function test_text_while_executing():Void
	{
		var statement = __create("select 1 as a union all select 2");
		statement.execute(1);
		Assert.isTrue(statement.executing);
		// the text that it has is no change
		statement.text = "select 1 as a union all select 2";
		Assert.equals("IllegalOperationError Error #3106: Property cannot be changed while SQLStatement.executing is true.",
			__getError(function() statement.text = "select 1"));
		statement.cancel();
		statement.text = "select 1";
		Assert.equals("select 1", statement.text);
	}

	public function test_close_ends_statement():Void
	{
		var statement = __create("select 1 as a union all select 2");
		statement.execute(1);
		connection.close();
		Assert.isFalse(statement.executing);
		Assert.equals("IllegalOperationError Error #3107: SQLStatement.next may not be called unless SQLResult.complete is false.",
			__getError(function() statement.next()));
		connection.open();
	}

	public function test_execute_responder():Void
	{
		var found:Array<String> = [];
		var responder = new Responder(function(result:Dynamic) found.push("result " + SQLTest.describe((result : SQLResult).data) + " "
			+ (result : SQLResult).complete),
			function(error:Dynamic) found.push(SQLTest.describeError(error)));
		var statement = __create("select 1 as a union all select 2");
		statement.addEventListener(SQLEvent.RESULT, function(_) found.push("event"));
		statement.execute(1, responder);
		Assert.isNull(statement.getResult());
		statement.next(-1, responder);
		Assert.isNull(statement.getResult());
		statement.text = "select nosuch";
		statement.execute(-1, responder);
		Assert.isFalse(statement.executing);
		Assert.equals("result [{a: 1}] false, result [{a: 2}] true, SQLError 3115 2036 no such column: 'nosuch' [nosuch]", found.join(", "));
	}

	public function test_execute_error():Void
	{
		var statement = __create("selec 1");
		try
		{
			statement.execute();
			Assert.fail("no error");
		}
		catch (e:SQLError)
		{
			Assert.equals(3115, e.errorID);
			Assert.equals("Error #3115: SQL Error.", e.message);
			Assert.equals("near 'selec': syntax error", e.details#if !flash () #end);
			Assert.equals(2003, e.detailID);
			Assert.equals("selec", e.detailArguments.join("|"));
			Assert.equals("execute", (cast e.operation : String));
		}
		Assert.isFalse(statement.executing);
		Assert.isNull(statement.getResult());
	}

	public function test_clearParameters():Void
	{
		var statement = __create("select :a as a, :b as b");
		var parameters:Object = statement.parameters;
		SQLTest.setParameters(statement, {a: 1, b: "x"});
		statement.clearParameters();
		Assert.equals("{}", SQLTest.describe(statement.parameters));
		Assert.isFalse(parameters == statement.parameters);
		SQLTest.setParameters(statement, {a: 2, b: "y"});
		statement.execute();
		Assert.equals("[{a: 2, b: 'y'}]", SQLTest.describe(statement.getResult().data));
	}

	public function test_itemClass():Void
	{
		var statement = __create("select 1 as number, 'x' as text union all select 2, 'y'");
		statement.itemClass = Item;
		statement.execute();
		var data = statement.getResult().data;
		Assert.equals(2, data.length);
		for (i in 0...2)
		{
			var item:Item = data[i];
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (item, Item));
			Assert.equals(i + 1, item.number);
			// Haxe does not make a setter one of ActionScript in AIR
			Assert.equals(#if !flash "set " + #end ["x", "y"][i], item.text);
			Assert.equals("default", item.other);
		}
		statement.itemClass = null;
		statement.execute(1);
		Assert.equals("[{number: 1, text: 'x'}]", SQLTest.describe(statement.getResult().data));
	}

	#if !flash
	/**
		AIR ends the program for a class without the property, if the error is
		not caught in ActionScript code of its own. The text is that of its error
		for an assignment to such a property.
	**/
	public function test_itemClass_without_property():Void
	{
		var statement = __create("select 1 as nosuch");
		statement.itemClass = Item;
		Assert.equals("ReferenceError Error #1056: Cannot create property nosuch on Item.", __getError(function() statement.execute()).split("_SQLStatementTest.").join(""));
	}
	#end

	/**
		Where the parts of a statement begin and end.
	**/
	public function test_scanning():Void
	{
		var nul = String.fromCharCode(0);
		var del = String.fromCharCode(127);
		__checkAll([
			["select 'sqlite_master' as a", "[{a: 'sqlite_master'}] 0 0"],
			["select * from \"sqlite_master\"", "SQLError 3115 2013 no such table: 'sqlite_master' [sqlite_master]"],
			["select 1 as a" + nul + " nonsense", "[{a: 1}] 0 0"],
			["select 1 as a -- c\n, 2 as b", "[{a: 1, b: 2}] 0 0"],
			["select 1 as a /* open", "[{a: 1}] 0 0"],
			["select 1 as a /* c */, 2 as b", "[{a: 1, b: 2}] 0 0"],
			["select 1 + ", "SQLError 3115 2003 near ' ': syntax error [ ]"],
			["select 1 +\n", "SQLError 3115 2003 near '|': syntax error [\n]"],
			["select (1.5", "SQLError 3115 2003 near '1.5': syntax error [1.5]"],
			["select (0.5", "SQLError 3115 2003 near '0.5': syntax error [0.5]"],
			["select (9.5", "SQLError 3115 2003 near '9.5': syntax error [9.5]"],
			["select (.5", "SQLError 3115 2003 near '.5': syntax error [.5]"],
			["select (.05", "SQLError 3115 2003 near '.05': syntax error [.05]"],
			["select (.95", "SQLError 3115 2003 near '.95': syntax error [.95]"],
			["select (1e+5", "SQLError 3115 2003 near '1e+5': syntax error [1e+5]"],
			["select (1E-5", "SQLError 3115 2003 near '1E-5': syntax error [1E-5]"],
			["select (1e5", "SQLError 3115 2003 near '1e5': syntax error [1e5]"],
			["select (1+5", "SQLError 3115 2003 near '5': syntax error [5]"],
			["select (1-5", "SQLError 3115 2003 near '5': syntax error [5]"],
			["select (", "SQLError 3115 2003 near '(': syntax error [(]"],
			["select cast", "SQLError 3115 2003 near 'cast': syntax error [cast]"],
			["select cast(1 as text", "SQLError 3115 2003 near 'text': syntax error [text]"],
			["select cast(1)", "SQLError 3115 2003 near ')': syntax error [)]"],
			// Newer versions of SQLite take it
			["select cast(1 as)", #if flash "SQLError 3115 2003 near ')': syntax error [)]" #else "[{cast(1 as): 1}] 0 0" #end],
			["select 1)", "SQLError 3115 2003 near ')': syntax error [)]"],
			["select x'41''42' as a", "SQLError 3115 2003 near 'as': syntax error [as]"],
			["select X'0403' as a", "[{a: 3}] 0 0"],
			["select x'0403' as a", "[{a: 3}] 0 0"],
			["select ?999 as a", "SQLError 3115 1004 Mismatch in parameter count. Found 999 in SQL specified and 1 value(s) set in parameters property.| and '?999' [999, 1, ?999]", [1]],
			["select ?99999999999 as a", "SQLError 3115 2090 variable number must be between ?1 and ?999 [998]", [1]],
			["select ?4294967297 as a", "SQLError 3115 2090 variable number must be between ?1 and ?999 [998]", [1]],
			["select ?0001 as a", "[{a: 1}] 0 0", [1]],
			["select ?00001 as a", "[{a: 1}] 0 0", [1]],
			["select :Zz_9 as a", "[{a: 3}] 0 0", {Zz_9: 3}],
			["select :z as a", "[{a: 3}] 0 0", {z: 3}],
			["select :A as a", "[{a: 3}] 0 0", {A: 3}],
			["select :a" + del, "SQLError 3115 2209 unrecognized token: '' []", {a: 1}],
			["select 1 as a" + del, "SQLError 3115 2209 unrecognized token: '' []"],
			["select :a as a", "SQLError 3115 1004 Mismatch in parameter count. Found 1 in SQL specified and 3 value(s) set in parameters property.|Expecting values for ':a' [1, 3, :a]", {a: 1, x: 2, y: 3}],
			["select exists(select 1 as date) as a", "[{a: 1}] 0 0"],
			["select (select 1 as date) as a", "[{a: 1}] 0 0"],
			["select ? as a", "[{a: '<a>\n  <b/>\n</a>'}] 0 0", [new XML("<a><b/></a>")]],
			["select ? as a", "[{a: '<a/>\n<b/>'}] 0 0", [new XMLList("<a/><b/>")]],
			["select typeof(?) as a", "[{a: 'text'}] 0 0", [new XML("<a/>")]],
			["select 1 as \"1\", 2 as \"11\"", "[{1: 1, 11: 2}] 0 0"],
			["select 1 as \"a:5\"", "[{a:5: 1}] 0 0"],
			["select 1 as a, 2 as \"a:5\"", "[{a: 1, a:5: 2}] 0 0"]
		]);
	}

	public function test_insert_and_update():Void
	{
		var date = new Date(2020, 0, 2, 3, 4, 5);
		var bytes = __getBytes();
		__checkAll([
			["create table t(a, b date, s string, y bytearray, bb boolean)", "null 0 0"],
			["insert into", "SQLError 3115 2003 near 'into': syntax error [into]"],
			["insert into 5 values(1)", "SQLError 3115 2003 near '5': syntax error [5]"],
			["insert into main.", "SQLError 3115 2003 near '.': syntax error [.]"],
			["insert into t(a", "SQLError 3115 2003 near 'a': syntax error [a]"],
			["insert into t(a) values(1", "SQLError 3115 2003 near '1': syntax error [1]"],
			["insert into t(a a) values(1)", "SQLError 3115 2003 near 'a': syntax error [a]"],
			["insert t values(1)", "SQLError 3115 2003 near 't': syntax error [t]"],
			["insert into t() values()", "SQLError 3115 2003 near ')': syntax error [)]"],
			["insert into t(a) values()", "SQLError 3115 2003 near ')': syntax error [)]"],
			["update", "SQLError 3115 2003 near 'update': syntax error [update]"],
			["update t", "SQLError 3115 2003 near 't': syntax error [t]"],
			["update t set", "SQLError 3115 2003 near 'set': syntax error [set]"],
			["update t set a", "SQLError 3115 2003 near 'a': syntax error [a]"],
			["update t set a =", "SQLError 3115 2003 near '=': syntax error [=]"],
			["update t set a = 1,", "SQLError 3115 2003 near ',': syntax error [,]"],
			["update nosuch set a = 1, b = 2", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["alter table t add", "SQLError 3115 2003 near 'add': syntax error [add]"],
			["alter table t", "SQLError 3115 2003 near 't': syntax error [t]"],
			["create table x", "SQLError 3115 2003 near 'x': syntax error [x]"],
			["create table", "SQLError 3115 2003 near 'table': syntax error [table]"],
			["create index i on", "SQLError 3115 2003 near 'on': syntax error [on]"],
			["create index", "SQLError 3115 2003 near 'index': syntax error [index]"],
			["insert into main.t(a, b) values(1, '2020-01-02')", "null 1 1"],
			["select typeof(b) as b from t", "[{b: 'real'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(a, b) select 1, '2020-01-02'", "null 1 1"],
			["select typeof(b) as b from t", "[{b: 'real'}] 0 0"],
			["insert into t(a, bb) select 2, 7", "null 1 2"],
			["select bb, typeof(bb) as t, bb = 1 as e from t where a = 2", "[{bb: true, e: 1, t: 'integer'}] 0 0"],
			["insert into t(a, bb) select 3, 'x'", "null 1 3"],
			["select bb, typeof(bb) as t, bb = 1 as e from t where a = 3", "[{bb: true, e: 1, t: 'integer'}] 0 0"],
			["insert into t(b) select 'x'", "SQLError 3132 could not convert string value to date"],
			["delete from t", "null 3 0"],
			["insert into t(a, b) values(1, null)", "null 1 1"],
			["update or replace t set b = '2020-01-02'", "null 1 0"],
			["select typeof(b) as b from t", "[{b: 'real'}] 0 0"],
			["update t set s = ? || 'x'", "null 1 0", [date]],
			["insert into t(s) values(? || 'x')", "null 1 2", [date]],
			["delete from t", "null 2 0"],
			["insert into t(y) values(x'0102')", "null 1 1"],
			["select hex(y) as h, y from t", "[{h: '0C050102', y: ByteArray(0102)}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(X'0102')", "null 1 1"],
			["select hex(y) as h from t", "[{h: '0C050102'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(x'0c03' || x'01')", "null 1 1"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(? || 'x')", "null 1 1", [bytes]],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(x'0102ff' as bytearray))", "null 1 1"],
			["select hex(y) as h from t", "[{h: '0C0B0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(? as bytearray))", "null 1 1", [bytes]],
			["select hex(y) as h from t", "[{h: '0C0F0C0B0C070100FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(x'0102ff' as blob))", "null 1 1"],
			["select hex(y) as h from t", "[{h: '0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(cast(x'0102ff' as blob) as bytearray))", "null 1 1"],
			["select hex(y) as h from t", "[{h: '0C0B0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(cast(x'0102ff' as bytearray) as blob))", "null 1 1"],
			["select hex(y) as h from t", "[{h: '0C0B0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast(x'0102ff' as text))", "null 1 1"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(cast('ab' as bytearray))", "null 1 1"],
			["delete from t", "null 1 0"],
			["insert into t(y) values(abs(1) + 1)", "null 1 1"],
			["select y, typeof(y) as t from t", "[{t: 'integer', y: 2}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(a) values(cast(x'0102ff' as bytearray))", "null 1 1"],
			["select hex(a) as h from t", "[{h: '0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(a) select cast(x'0102ff' as bytearray)", "null 1 1"],
			["select hex(a) as h from t", "[{h: '0C070102FF'}] 0 0"],
			["delete from t", "null 1 0"],
			["insert into t(y) select cast(x'0102ff' as bytearray)", "null 1 1"],
			["delete from t", "null 1 0"],
			["insert into t(s) values(cast(5 as string))", "null 1 1"],
			["update t set y = cast(x'01' as bytearray)", "null 1 0"],
			["select hex(y) as h from t", "[{h: '0C070C0301'}] 0 0"],
			["insert into t(a) values(zeroblob(3000000000))", "SQLError 3130 -1  []"],
			["select zeroblob(3000000000) as a", "SQLError 3130 -1  []"]
		]);
	}

	public function test_cast_columns():Void
	{
		var bytes = __getBytes();
		__checkAll([
			["create table r(y bytearray, n)", "null 0 0"],
			["insert into r values(?, 1)", "null 1 1", [bytes]],
			["select hex(cast(x'0102' as bytearray)) as h", "[{h: '0C050102'}] 0 0"],
			["select hex(cast(? as bytearray)) as h", "[{h: '0C0B0C070100FF'}] 0 0", [bytes]],
			["select length(cast(x'0102' as bytearray)) as h", "[{h: 4}] 0 0"],
			["select typeof(cast(x'0102' as bytearray)) as h", "[{h: 'blob'}] 0 0"],
			["select cast(x'0102' as bytearray)", "[{cast(x'0102' as bytearray): ByteArray(0102)}] 0 0"],
			["select cast(x'0102' as bytearray), 1 as b", "[{b: 1, cast(x'0102' as bytearray): ByteArray(0102)}] 0 0"],
			["select 1 as b, cast(x'0102' as bytearray)", "[{b: 1, cast(x'0102' as bytearray): ByteArray(0102)}] 0 0"],
			["select cast(x'0102' as bytearray) y", "[{y: ByteArray(0102)}] 0 0"],
			["select cast(x'0102' as bytearray) y, 1 as b", "[{b: 1, y: ByteArray(0102)}] 0 0"],
			["select distinct cast(x'0102' as bytearray) as y", "[{y: ByteArray(0102)}] 0 0"],
			["select all cast(x'0102' as bytearray) as y", "[{y: ByteArray(0102)}] 0 0"],
			["select cast(x'0102' as bytearray) is null as c", "[{c: 0}] 0 0"],
			["select cast(x'0102' as bytearray) = x'0102' as c", "[{c: 0}] 0 0"],
			["select cast(x'0102' as bytearray) || 'x' as c", "[{c: 'Ԍȁx'}] 0 0"],
			["select (cast(x'0102' as bytearray)) as y", "[{y: ByteArray(0102)}] 0 0"],
			["select (select cast(x'0102' as bytearray)) as y", "[{y: ByteArray(0102)}] 0 0"],
			["select * from (select cast(x'0102' as bytearray))", "[{cast(x'0102' as bytearray): ByteArray(0102)}] 0 0"],
			["select * from (select cast(x'0102' as bytearray) as y)", "[{y: ByteArray(0102)}] 0 0"],
			["select exists(select cast(x'0102' as bytearray)) as c", "[{c: 1}] 0 0"],
			["select cast(y as bytearray) from r", "[{cast(y as bytearray): ByteArray(0C0B0C070100FF)}] 0 0"],
			["select cast(y as bytearray) y from r", "[{y: ByteArray(0C0B0C070100FF)}] 0 0"],
			["select cast(y as bytearray), n from r where n = 1", "[{cast(y as bytearray): ByteArray(0C0B0C070100FF), n: 1}] 0 0"],
			["select cast(y as bytearray) from r order by n", "[{cast(y as bytearray): ByteArray(0C0B0C070100FF)}] 0 0"],
			["select n from r where cast(y as bytearray) is not null", "[{n: 1}] 0 0"],
			["select cast(y as bytearray) as y from r union select null", "[{y: null}, {y: ByteArray(0C0B0C070100FF)}] 0 0"],
			["select -cast('5' as integer) as y", "[{y: -5}] 0 0"],
			["select cast(5 as date) as y", "[{y: 5}] 0 0"],
			["select cast(cast(x'0102' as blob) as bytearray) as y", "[{y: ByteArray(0102)}] 0 0"],
			["select cast((select 1 as a) as text) as y", "[{y: '1'}] 0 0"],
			["select cast(1 as varchar(10)) as y", "[{y: '1'}] 0 0"],
			["select hex(cast(cast(x'0102' as blob) as bytearray)) as h", "[{h: '0C050102'}] 0 0"],
			["select hex(cast(cast(x'0102' as bytearray) as bytearray)) as h", "[{h: '0C090C050102'}] 0 0"]
		]);
	}

	/**
		All the rows have the types of the first `SELECT`, unless they are sorted
		or compared.
	**/
	public function test_types_of_union():Void
	{
		__checkAll([
			["create table t(d date, b boolean, x xml, s string)", "null 0 0"],
			["insert into t values('2020-01-02', 1, '<a/>', '007')", "null 1 1"],
			[
				"select d, b, x, s from t union all select d, b, x, s from t",
				"[{b: true, d: Date(2020-01-02 00:00:00), s: '007', x: XML(<a/>)}, {b: true, d: Date(2020-01-02 00:00:00), s: '007', x: XML(<a/>)}] 0 0"
			],
			["select b from t union all select 5 union all select 0", "[{b: true}, {b: true}, {b: false}] 0 0"],
			["select b from t union all select b from t limit 1", "[{b: true}] 0 0"],
			["select b from (select b from t union all select b from t)", "[{b: true}, {b: true}] 0 0"],
			["select 5 as b union all select b from t", "[{b: 5}, {b: 1}] 0 0"],
			["select b from t union select 5", "[{b: 1}, {b: 5}] 0 0"],
			["select b from t union all select 5 order by 1", "[{b: 1}, {b: 5}] 0 0"],
			["select b from t intersect select 1", "[{b: 1}] 0 0"],
			["select b from t except select 5", "[{b: 1}] 0 0"],
			["select b from t union all select 5 union select 0", "[{b: 0}, {b: 1}, {b: 5}] 0 0"],
			["select b from t order by b", "[{b: true}] 0 0"]
		]);
	}

	/**
		What a row gets for a column that it is given no value for is stored as
		a value would be, so that it is found again.
	**/
	public function test_defaults():Void
	{
		var date = "Date(2020-01-02 00:00:00)";
		__checkAll([
			["create table t(id integer primary key, d date default '2020-01-02', b boolean default 'x', n integer default 5)", "null 0 0"],
			["insert into t(id) values(1)", "null 1 1"],
			["insert into t default values", "null 1 2"],
			["insert into t(id) select 3", "null 1 3"],
			["insert into t(b) values(0)", "null 1 4"],
			["insert into t(id, d) values(5, null)", "null 1 5"],
			[
				"select d, typeof(d) as t from t",
				"[{d: " + [for (i in 0...4) date + ", t: 'real'"].join("}, {d: ") + "}, {d: null, t: 'null'}] 0 0"
			],
			["select b, typeof(b) as t, n from t where id > 2", "[{b: true, n: 5, t: 'integer'}, {b: false, n: 5, t: 'integer'}, {b: true, n: 5, t: 'integer'}] 0 0"],
			["select id from t where d = ?", "[{id: 1}, {id: 2}, {id: 3}, {id: 4}] 0 0", [new Date(2020, 0, 2, 0, 0, 0)]],
			["select id from t where b = ?", "[{id: 1}, {id: 2}, {id: 3}, {id: 5}] 0 0", [true]],
			["create table u(a, d date default current_timestamp, e date default (date('2020-01-02')), f boolean default current_date)", "null 0 0"],
			["insert into u(a) values(1)", "null 1 1"],
			["select typeof(d) as d, e, typeof(f) as f from u", "[{d: 'real', e: " + date + ", f: 'integer'}] 0 0"],
			["select abs(julianday('now') - d) < 1 as c from u", "[{c: 1}] 0 0"],
			["create table w(a, d date default 5, e date default null, b boolean default 0, c boolean default 1.5, x xml default '<a/>', s string default 5)", "null 0 0"],
			["insert into w(a) values('v')", "null 1 1"],
			[
				"select typeof(d) as d, e, b, c, x, s from w",
				"[{b: false, c: true, d: 'integer', e: null, s: '5', x: XML(<a/>)}] 0 0"
			]
		]);
	}

	/**
		The rows that a table has get the default of a new column at once.
	**/
	public function test_defaults_of_added_columns():Void
	{
		__checkAll([
			["create table t(a)", "null 0 0"],
			["insert into t values(1)", "null 1 1"],
			["alter table t add d date default '2020-01-02 03:04:05'", "null 0 0"],
			["alter table t add column b boolean default 'x' not null", "null 0 0"],
			["insert into t(a) values(2)", "null 1 2"],
			[
				"select d, b, typeof(d) as t, typeof(b) as u from t",
				"[{b: true, d: Date(2020-01-02 03:04:05), t: 'real', u: 'integer'}, {b: true, d: Date(2020-01-02 03:04:05), t: 'real', u: 'integer'}] 0 0"
			],
			["alter table t add e date default current_date", "SQLError 3115 2049 Cannot add a column with non-constant default []"],
			["alter table t add e default (1 + 1)", "SQLError 3115 2049 Cannot add a column with non-constant default []"],
			["select count(*) as n from t", "[{n: 2}] 0 0"],
			// types with a length
			["create table t2(a)", "null 0 0"],
			["insert into t2 values(1)", "null 1 1"],
			["alter table t2 add d DATE(10) default '2020-01-02'", "null 0 0"],
			["alter table t2 add b BOOLEAN(1) default 'x'", "null 0 0"],
			["select d, b, typeof(d) as t, typeof(b) as u from t2", "[{b: true, d: Date(2020-01-02 00:00:00), t: 'real', u: 'integer'}] 0 0"]
		]);
	}

	/**
		Two names that differ in upper and lower case only are two properties.
	**/
	public function test_names_that_differ_in_case():Void
	{
		__checkAll([
			["create table t(id integer primary key, a)", "null 0 0"],
			["insert into t values(1, 'x')", "null 1 1"],
			["select 1 as a, 2 as A", "[{A: 2, a: 1}] 0 0"],
			["select id, a as Id from t", "[{Id: 'x', id: 1}] 0 0"],
			["select a, a as A, id as a from t", "[{A: 'x', a: 1}] 0 0"]
		]);
	}

	public function test_endian_of_bytes():Void
	{
		var result = __query(connection, "select cast(x'00000001' as bytearray) as y");
		var bytes:ByteArray = cast result.data[0].y;
		Assert.equals("bigEndian", Std.string(bytes.endian));
		Assert.equals(1, bytes.readInt());
	}

	public function test_schema_changes():Void
	{
		__checkAll([
			["create table t(a, string)", "null 0 0"],
			["insert into t values('x', 'y')", "null 1 1"],
			["alter table t rename to strings", "null 0 0"],
			["select * from strings", "[{a: 'x', string: 'y'}] 0 0"],
			["alter table strings rename to t", "null 0 0"],
			["alter table t add column hint string", "null 0 0"],
			["insert into t(hint) values('007')", "null 1 2"],
			["select hint from t where hint is not null", "[{hint: '007'}] 0 0"],
			["alter table t add points string", "null 0 0"],
			["insert into t(points) values('007')", "null 1 3"],
			["select points from t where points is not null", "[{points: '007'}] 0 0"],
			["create view v as select (a || string) as c from t", "null 0 0"],
			["select * from v", "[{c: 'xy'}, {c: null}, {c: null}] 0 0"],
			["create table t2 as select (a || string) as c from t", "null 0 0"],
			["select * from t2", "[{c: 'xy'}, {c: null}, {c: null}] 0 0"],
			["create table t3(a, string, unique(a, string))", "null 0 0"],
			["insert into t3 values(1, 2)", "null 1 1"],
			["insert into t3 values(1, 2)", "SQLError 3131 columns 'a', 'string' are not unique"],
			["create trigger tr after insert on t3 when (new.a > 5 and new.string is null) begin update t2 set c = 'changed'; end", "null 0 0"],
			["insert into t3(a) values(7)", "null 1 2"],
			["select c from t2 limit 1", "[{c: 'changed'}] 0 0"],
			["create table c(v string check (cast(v as string) = '7'))", "null 0 0"],
			["insert into c values(7)", "null 1 1"],
			["insert into c values('8')", "SQLError 3131 "],
			["create table c2(v check (cast(v as string) = '7'))", "null 0 0"],
			["insert into c2 values(7)", "null 1 1"],
			["insert into c2 values(8)", "SQLError 3131 "],
			["create table j as select * from t join t2 on zz = 1", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["select t.a from t join t2 on zz = 1", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["create table m(a); select ?", "null 0 0"],
			["create table m2(a); insert into m2 values(1)", "null 0 0"],
			["select * from m2", "null 0 0"],
			["create temp trigger tt2 after insert on m2 begin select 1; end; select ?", "null 0 0"],
			["create table q1([a[[b] date)", "null 0 0"],
			["insert into q1([a[[b]) values('2020-01-02')", "null 1 1"],
			["select typeof([a[[b]) as t from q1", "[{t: 'real'}] 0 0"],
			["create table dv(b boolean default 'x', d date default 'x', e date default 7)", "null 0 0"],
			["create table k(k text primary key, i integer)", "null 0 0"],
			["insert into k values('a', 1.5)", "SQLError 3132 could not convert floating point value to integer without loss of data."],
			["create table k2(a integer, b integer, primary key(a, b))", "null 0 0"],
			["insert into k2 values(1.5, 1)", "SQLError 3132 could not convert floating point value to integer without loss of data."],
			["insert into k2 values('1', 1)", "null 1 1"],
			["select a, typeof(a) as t from k2", "[{a: 1, t: 'integer'}] 0 0"],
			["create table rt(d date)", "null 0 0"],
			["create trigger rtt before insert on rt begin select raise(abort, 'no'); end", "null 0 0"],
			["insert into rt values('2020-01-02')", "SQLError 3131 no"],
			["drop trigger rtt", "null 0 0"],
			["insert into rt values(1e10)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(-1e10)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(1721059.5)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(1721058.5)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(5373484.5)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(5373485.5)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(2440000.5)", "null 1 1"],
			["delete from rt", "null 1 0"],
			["insert into rt values(0)", "null 1 1"]
		]);
	}

	public function test_wrong_statements():Void
	{
		__checkAll([
			["create table t(a, d date)", "null 0 0"],
			["insert into nodb.t values(1)", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["insert into nodb.t(a) values(1)", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["update nodb.t set a = 1", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["delete from nodb.t", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["select * from nodb.t", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["drop table nodb.t", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["create index nodb.i on t(a)", "SQLError 3115 2408 no such database: 'nodb' [nodb]"],
			["insert into nodb.t select 1", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["alter table nodb.t add x", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["insert into \"no db\".t values(1)", "SQLError 3115 2013 no such table: 'no db.t' [no db, t]"],
			["drop index nodb.i", "SQLError 3115 2081 no such index: 'nodb.i' [nodb.i]"],
			["create view nodb.v as select 1", "SQLError 3115 2408 no such database: 'nodb' [nodb]"],
			["insert into t values(1) garbage", "SQLError 3115 2003 near 'garbage': syntax error [garbage]"],
			["insert into t values(1, 2) garbage", "SQLError 3115 2003 near 'garbage': syntax error [garbage]"],
			["insert into t values(1, 2, 3)", "SQLError 3115 2100 table 't' has 2 columns but 3 values were supplied [t, 2, 3]"],
			["insert into t(a) values(1, '2020-01-01')", "SQLError 3115 2100 2 values for 1 columns [2, 1]"],
			["insert into t(a, d) values(1)", "SQLError 3115 2100 1 values for 2 columns [1, 2]"],
			["insert into t(d) values('2020-01-01'),", "SQLError 3115 2003 near ',': syntax error [,]"],
			["update t set d = '2020-01-01' garbage", "SQLError 3115 2003 near 'garbage': syntax error [garbage]"],
			["update t set a = 1, garbage", "SQLError 3115 2003 near 'garbage': syntax error [garbage]"],
			["update set a = 1", "SQLError 3115 2003 near 'set': syntax error [set]"],
			["update t a = 1", "SQLError 3115 2003 near 'a': syntax error [a]"],
			["insert into t(zz, d) values(1, '2020-01-01')", "SQLError 3115 2409 table 't' has no column named 'zz' [t, zz]"],
			["update t set zz = 1, d = 'x'", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["insert into t select 1", "SQLError 3115 2100 table 't' has 2 columns but 1 values were supplied [t, 2, 1]"],
			["insert into t(d) select 1, 2", "SQLError 3115 2100 2 values for 1 columns [2, 1]"]
		]);
		// The space that a statement ends with is what is wrong with it
		__checkAll([
			["select a from   ", "SQLError 3115 2003 near '   ': syntax error [   ]"],
			["create table z(a, b   ", "SQLError 3115 2003 near '   ': syntax error [   ]"],
			["alter table t add column", "SQLError 3115 2003 near 'column': syntax error [column]"],
			["alter table t add  ", "SQLError 3115 2003 near '  ': syntax error [  ]"]
		]);
	}

	public function test_casts_in_other_places():Void
	{
		__checkAll([
			["create table k(a, check (typeof(cast(a as String)) || cast(a as String) = 'text5'))", "null 0 0"],
			["insert into k values(5)", "null 1 1"],
			["insert into k values('5')", "null 1 2"],
			["select typeof(a) as t from k", "[{t: 'integer'}, {t: 'text'}] 0 0"],
			["create table b(d ByteArray)", "null 0 0"]
		]);
		var fails = __run(connection, "insert into k values(6)");
		Assert.isTrue(StringTools.startsWith(fails, "SQLError 3131"), fails);
		for (entry in [
			["cast(x'0102' as blob) = 5", "0"],
			["5 = cast(x'0102' as blob)", "0"],
			["cast(x'0102' as blob) is not null", "1"],
			["cast(x'0102' as Number)", "0"]
		])
		{
			__checkAll([
				["insert into b values(" + entry[0] + ")", null],
				["select d, typeof(d) as t from b", "[{d: " + entry[1] + ", t: 'integer'}] 0 0"],
				["delete from b", null]
			]);
		}
		// the end of the text right after a cast that is a column
		__check(connection, "select cast('abc' as ByteArray)", null, "[{cast('abc' as ByteArray): ByteArray(610062006300)}] 0 0");
	}

	/**
		Two words that both say something of the type: what became of each
		value, and what was stored.
	**/
	public function test_types_of_two_words():Void
	{
		for (row in [
			["real blob", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: 5}, {a: 1.5}, {a: '2020-01-02'}, {a: 3}]"],
			["text blob", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["real bool", "- numeric - - numeric numeric", "[{a: 5}, {a: 5}, {a: 1.5}]"],
			["bool real", "- - - - - -", "[{a: true}, {a: true}, {a: true}, {a: true}, {a: true}, {a: 3}]"],
			["real date", "- numeric - - numeric numeric", "[{a: 5}, {a: 5}, {a: 1.5}]"],
			["string blob", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["blob string", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["text date", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["date text", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["string date", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["date string", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["xml text", "- - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}]"],
			["object real", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: 5}, {a: 1.5}, {a: '2020-01-02'}, {a: 3}]"],
			["bytearray text", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"],
			["string integer", "- numeric - fraction numeric numeric", "[{a: 5}, {a: 5}]"],
			["integer string", "- numeric - fraction numeric numeric", "[{a: 5}, {a: 5}]"],
			["int blob", "- numeric - fraction numeric numeric", "[{a: 5}, {a: 5}]"],
			["number text", "- - - - - -", "[{a: '5'}, {a: 'abc'}, {a: '5'}, {a: '1.5'}, {a: '2020-01-02'}, {a: 3}]"]
		])
		{
			__run(connection, "create table w(a " + row[0] + ")");
			var found = [];
			for (value in ["'5'", "'abc'", "5", "1.5", "'2020-01-02'", "x'0403'"])
			{
				if (row[0] == "xml text" && value == "x'0403'") continue;
				var text = __run(connection, "insert into w values(" + value + ")");
				found.push(StringTools.startsWith(text, "null 1 ") ? "-" : text);
			}
			var text = found.join(" ");
			text = StringTools.replace(text, "SQLError 3132 could not convert floating point value to integer without loss of data.", "fraction");
			text = StringTools.replace(text, "SQLError 3132 could not convert text value to numeric value.", "numeric");
			Assert.equals(row[1], text, row[0]);
			Assert.equals(row[2], SQLTest.describe(__query(connection, "select a from w").data), row[0]);
			__run(connection, "drop table w");
		}
	}

	public function test_converted_values():Void
	{
		__checkAll([
			["create table t(b boolean, i integer, n number, d date)", "null 0 0"],
			["insert into t values(2, 1.0, '5', null)", "null 1 1"],
			["insert into t(i) values(2.5)", "SQLError 3132 could not convert floating point value to integer without loss of data."],
			["insert into t(i) select 2.5", "SQLError 3132 could not convert floating point value to integer without loss of data."],
			["insert into t(i) values('x')", "SQLError 3132 could not convert text value to numeric value."],
			["insert into t(i, d) select 5, julianday('2020-01-02')", "null 1 2"],
			["select b, i, n, d from t", "[{b: true, d: null, i: 1, n: 5}, {b: null, d: Date(2020-01-02 00:00:00), i: 5, n: null}] 0 0"],
			["select typeof(b) as b, typeof(i) as i, typeof(n) as n, typeof(d) as d from t", "[{b: 'integer', d: 'null', i: 'integer', n: 'integer'}, {b: 'null', d: 'real', i: 'integer', n: 'null'}] 0 0"],
			["insert into t(b) select b from t where b is not null", "null 1 3"],
			["select count(*) as n from t where b", "[{n: 2}] 0 0"],
			["insert into t(b) values(b)", "SQLError 3115 2036 no such column: 'b' [b]"]
		]);
	}

	public function test_numbers_as_expressions():Void
	{
		__checkAll([
			["create table t(a)", "null 0 0"],
			["insert into t values(2)", "null 1 1"],
			["insert into t values(1)", "null 1 2"],
			["select a from t order by ?", "[{a: 2}, {a: 1}] 0 0", [1]],
			["select a from t order by ?", "[{a: 2}, {a: 1}] 0 0", [1.5]],
			["select a from t limit ?", "[{a: 2}] 0 0", [1.0]],
			["select 4503599627370497.5 = ? as a", "[{a: 1}] 0 0", [4503599627370497.5]],
			["select ? as a, typeof(?) as t", "[{a: -9007199254740992, t: 'real'}] 0 0", [-9007199254740993.0, -9007199254740993.0]],
			["select ? as a, typeof(?) as t", "[{a: -1000000000000000131072113193984825424384047651840514255872207115776466718208924614656453395456855430144879323648932446720122797568051067904709936640886468096577819648751351296029327360509857792610084864485048320146376192694016000593292288370177024664840192561173504610946560700211200474026496400540160, t: 'integer'}] 0 0", [-1e300, -0.0]],
			["select ? as a, typeof(?) as t", "[{a: -2147483649, t: 'real'}] 0 0", [-2147483649.0, -2147483649.0]],
			["select ? as a", "[{a: -0.1}] 0 0", [-0.1]],
			["select ? as a", "[{a: 1000000000}] 0 0", [1e9]],
			["select ? as a", "[{a: 999999999}] 0 0", [999999999]],
			["select ? as a", "[{a: -1000000001}] 0 0", [-1000000001.0]]
		]);
	}

	#if !flash
	/**
		What only newer versions of SQLite than AIR's take. The ones that come
		with older versions of Neko and hxcpp do not take all of it.
	**/
	public function test_newer_statements():Void
	{
		var version = Std.string(__query(connection, "select sqlite_version() as v").data[0].v).split(".");
		var minor = Std.parseInt(version[1]);
		var hasUpsert = version[0] != "3" || minor >= 24;
		var returning = function(column:String) return version[0] != "3" || minor >= 35 ? " returning " + column : "";
		__checkAll([
			["create table t(a integer primary key, d date, s string)", "null 0 0"],
			["insert into t values(1, '2020-01-02', 5), (2, '2020-01-03', 6)", "null 2 2"],
			["select a, d, s, typeof(d) as t from t", "[{a: 1, d: Date(2020-01-02 00:00:00), s: '5', t: 'real'}, {a: 2, d: Date(2020-01-03 00:00:00), s: '6', t: 'real'}] 0 0"],
			hasUpsert ? ["insert into t values(1, '2020-01-04', 7) on conflict(a) do update set s = 'again'", "null 1 2"] : ["update t set s = 'again' where a = 1", "null 1 0"],
			["insert into t(a, d) values(3, '2020-01-04')" + returning("(a)"), "null 1 3"],
			hasUpsert ? ["insert into t(a, s) select 1, 'x' where 1 on conflict(a) do update set s = 'selected'", "null 1 3"] : ["update t set s = 'selected' where a = 1", "null 1 0"],
			["insert into t(a, s) select 4, 'x'" + returning("a"), "null 1 4"],
			["select a, s, typeof(d) as t from t", "[{a: 1, s: 'selected', t: 'real'}, {a: 2, s: '6', t: 'real'}, {a: 3, s: null, t: 'real'}, {a: 4, s: 'x', t: 'null'}] 0 0"],
			["update t set (d, s) = ('2020-01-05', 9) where a = 4", "null 1 0"], ["select s from t where a = 4", "[{s: '9'}] 0 0"],
			["with c as (select 1 as b, 2 as update_) select b from c", "[{b: 1}] 0 0"],
			["with c(x) as (select '2020-02-0' || a from t) insert into t(d) select x from c where x > '2020-02-02' order by x", "null 2 6"],
			["select a, d, typeof(d) as t from t where a > 4", "[{a: 5, d: Date(2020-02-03 00:00:00), t: 'real'}, {a: 6, d: Date(2020-02-04 00:00:00), t: 'real'}] 0 0"],
			["with c as (select 5 as b) update t set d = '2020-03-04' where a in (select b from c)", "null 1 0"],
			["select typeof(d) as t from t where a = 5", "[{t: 'real'}] 0 0"], ["insert into t(d) with c as (select '2020-04-05' as x) select x from c", "null 1 7"],
			["select typeof(d) as t from t where a = 7", "[{t: 'real'}] 0 0"], ["with c as (select 1) delete from t", "null 7 0"],
			["with c as (select 1)", "SQLError 3115 2003 near ')': syntax error [)]"], ["values(1, 2)", "[{column1: 1, column2: 2}] 0 0"]
		]);
		for (style in [SQLColumnNameStyle.DEFAULT, SQLColumnNameStyle.LONG])
		{
			connection.columnNameStyle = style;
			__checkAll([
				["values(1, 2)", "[{column1: 1, column2: 2}] 0 0"], ["values(1, 2), (3, 4)", "[{column1: 1, column2: 2}, {column1: 3, column2: 4}] 0 0"],
				["with c as (select 1 as b) select b from c", "[{" + (style == SQLColumnNameStyle.LONG ? "c_b" : "b") + ": 1}] 0 0"],
				["with c as (select 1 as b) select c.b, B + 1 from c", "[{B + 1: 2, " + (style == SQLColumnNameStyle.LONG ? "c_b" : "c_b") + ": 1}] 0 0"]
			]);
		}
		var ignoring = hasUpsert ? "insert into k select 1, 5 where 1 on conflict(a) do nothing" : "insert or ignore into k select 1, 5 where 1";
		__checkAll([
			["create table k(a integer primary key, d date)", "null 0 0"],
			[ignoring, "null 1 1"],
			[ignoring, "null 0 1"],
			["insert into k select 2, 5" + returning("a"), "null 1 2"]
		]);
	}

	/**
		AIR ends the whole program for these.
	**/
	public function test_blobs_that_end_too_soon():Void
	{
		for (blob in ["", "0c", "0c09", "0a", "05"])
		{
			Assert.isTrue(StringTools.startsWith(__run(connection, "select x'" + blob + "' as a"), "EOFError "));
		}
		__check(connection, "select 1 as a", null, "[{a: 1}] 0 0");
	}

	public function test_unknown_parameters():Void
	{
		// each target has its own order of an object's fields
		var two = __run(connection, "select 1 as a", {x: 1, y: 2});
		Assert.isTrue(~/^SQLError 3115 1003 ':[xy]' and ':[xy]' parameter name\(s\) found in parameters property but not in the SQL specified\. \[:[xy], :[xy]\]$/.match(two),
			two);
		var three = __run(connection, "select 1 as a", {x: 1, y: 2, z: 3});
		Assert.isTrue(~/^SQLError 3115 1003 ':[xyz]', ':[xyz]' and ':[xyz]' parameter name\(s\) found in parameters property but not in the SQL specified\. \[:[xyz], :[xyz], :[xyz]\]$/.match(three),
			three);
		for (name in [":x", ":y", ":z"])
		{
			Assert.equals(3, three.split(name).length, name);
			if (name != ":z") Assert.equals(3, two.split(name).length, name);
		}
	}
	#end

	public function test_whole_numbers_are_Int():Void
	{
		var row = __query(connection, "select 1 as a, 2147483647 as b, -2147483648 as c, 2147483648 as d, -2147483649 as e").data[0];
		Assert.isTrue((row.a is Int));
		Assert.isTrue((row.b is Int));
		Assert.isTrue((row.c is Int));
		Assert.isFalse((row.d is Int));
		Assert.isFalse((row.e is Int));
		Assert.isTrue(row.d == 2147483648.0);
		Assert.isTrue(row.e == -2147483649.0);
		// Read as text and as a date, whole numbers keep all their digits too
		__run(connection, "create table w(s string, d date)");
		__run(connection, "insert into w values(5000000000, 5000000000)");
		Assert.equals("[{d: 5000000000, s: '5000000000'}] 0 0", __run(connection, "select cast(s as integer) || '' as s, cast(d as integer) + 0 as d from w"));
		#if !flash
		// Without a real number beside them, for which hxcpp would keep the whole row as Float
		row = __query(connection, "select 1 as a, 2147483647 as b, -2147483648 as c").data[0];
		for (value in ([row.a, row.b, row.c] : Array<Dynamic>))
		{
			Assert.equals(Type.ValueType.TInt, Type.typeof(value));
		}
		#end
	}

	public function test_errors():Void
	{
		__checkAll([
			["create table t(a, b)", "null 0 0"],
			["insert into t values(1, 'x')", "null 1 1"],
			["vacuum", "SQLError 3115 2037 VACUUM is not allowed from SQL. []"],
			["attach ':memory:' as zz", "SQLError 3115 2053 ATTACH is not allowed from SQL. []"],
			["analyze", "SQLError 3115 2051 ANALYZE is not allowed in SQL. []"],
			["reindex", "null 0 0"],
			["alter table t add column c", "null 0 0"],
			["insert into t values(7,8,9)", "null 1 2"],
			["replace into t values(1,2,3)", "null 1 3"],
			["insert into t select * from t", "null 3 6"],
			["update t set b = 5 where a = 1", "null 4 0"],
			["update t set b = 5 where a = 100", "null 0 0"],
			["delete from t where a = 7", "null 2 0"],
			["selec 1", "SQLError 3115 2003 near 'selec': syntax error [selec]"],
			["select", "SQLError 3115 2003 near 'select': syntax error [select]"],
			["select nosuch", "SQLError 3115 2036 no such column: 'nosuch' [nosuch]"],
			["select * from nosuch", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["select nosuch() as a", "SQLError 3115 2094 no such function: 'nosuch' [nosuch]"],
			["select abs() as a", "SQLError 3115 2095 wrong number of arguments to function 'abs' [abs]"],
			["select abs(1,2)", "SQLError 3115 2095 wrong number of arguments to function 'abs' [abs]"],
			["select t.x from t", "SQLError 3115 2036 no such column: 't.x' [t, x]"],
			["create table t(a)", "SQLError 3115 2061 table 't' already exists [t]"],
			["create table u(a, a)", "SQLError 3115 2064 column 'a' already exists [a]"],
			["create table u()", "SQLError 3115 2003 near ')': syntax error [)]"],
			["create table u(a integer primary key autoincrement, b not null, d unique, e check (e > 1), f default 5, g collate nocase)", "null 0 0"],
			["insert into u(b, d, e) values(1, 2, 3)", "null 1 1"],
			["insert into u(b, d, e) values(null, 2, 3)", "SQLError 3131 'u.b' may not be NULL"],
			["insert into u(b, d, e) values(1, 2, 3)", "SQLError 3131 column 'd' is not unique"],
			["insert into u(b, d, e) values(1, 3, 1)", "SQLError 3131 "],
			["insert into u(a, b, d, e) values(1, 1, 4, 3)", "SQLError 3131 PRIMARY KEY must be unique"],
			["insert into u(a, b, d, e) values('x', 1, 4, 3)", "SQLError 3132 "],
			["insert into u(zz) values(1)", "SQLError 3115 2409 table 'u' has no column named 'zz' [u, zz]"],
			["insert into u values(1)", "SQLError 3115 2100 table 'u' has 6 columns but 1 values were supplied [u, 6, 1]"],
			["insert into u(a, b) values(1)", "SQLError 3115 2100 1 values for 2 columns [1, 2]"],
			["insert into nosuch values(1)", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["update nosuch set a = 1", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["update t set zz = 1", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["delete from nosuch", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["drop table nosuch", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["drop index nosuch", "SQLError 3115 2081 no such index: 'nosuch' [nosuch]"],
			["drop view nosuch", "SQLError 3115 2058 no such view: 'nosuch' [nosuch]"],
			["drop trigger nosuch", "SQLError 3115 2034 no such trigger: 'nosuch' [nosuch]"],
			["create index i on nosuch(a)", "SQLError 3115 2013 no such table: 'main.nosuch' [main, nosuch]"],
			["create index i on t(zz)", "SQLError 3115 2409 table 't' has no column named 'zz' [t, zz]"],
			["create index i on t(a)", null],
			["create index i on t(a)", "SQLError 3115 2062 index 'i' already exists [i]"],
			["create view v as select * from t", "null 0 0"],
			["create view v as select 1", "SQLError 3115 2061 table 'v' already exists [v]"],
			["create trigger tr after insert on t begin select 1; end", "null 0 0"],
			["create trigger tr after insert on t begin select 1; end", "SQLError 3115 2030 trigger 'tr' already exists [tr]"],
			["create trigger tr2 after insert on nosuch begin select 1; end", "SQLError 3115 2013 no such table: 'main.nosuch' [main, nosuch]"],
			["drop table v", "SQLError 3115 2071 use DROP VIEW to delete view 'v' [v]"],
			["drop view t", "SQLError 3115 2072 use DROP TABLE to delete table 't' [t]"],
			["insert into v values(1,2,3)", "SQLError 3115 2089 cannot modify 'v' because it is a view [v]"],
			["select a from t, u", "SQLError 3115 2093 ambiguous column name: 'a' [a]"],
			["select * from t group by count(*)", "SQLError 3115 2024 aggregate functions are not allowed in the GROUP BY clause []"],
			["select sum(count(*)) from t", "SQLError 3115 2406 misuse of aggregate function 'count' [count]"],
			["select * from t limit -1", "[{a: 1, b: 5, c: null}, {a: 1, b: 5, c: 3}, {a: 1, b: 5, c: null}, {a: 1, b: 5, c: 3}] 0 0"],
			["select * from t where a = (select a, b from t)", "SQLError 3115 2012 only a single result allowed for a SELECT that is part of an expression []"],
			["select 'abc", "SQLError 3115 2209 unrecognized token: ''abc' ['abc]"],
			["select \"abc", "SQLError 3115 2209 unrecognized token: '\"abc' [\"abc]"],
			["select [abc", "SQLError 3115 2209 unrecognized token: '[abc' [[abc]"],
			["select 1 +", "SQLError 3115 2003 near '+': syntax error [+]"],
			["select 1 as a from t where", "SQLError 3115 2003 near 'where': syntax error [where]"],
			["select $a", "SQLError 3115 2036 no such column: '$a' [$a]"],
			["select #a", "SQLError 3115 1004 Mismatch in parameter count. Found 1 in SQL specified and 0 value(s) set in parameters property.|Expecting values for '#a' [1, 0, #a]"],
			["select 1 union select 1, 2", "SQLError 3115 2022 SELECTs to the left and right of 'UNION' do not have the same number of result columns [UNION]"],
			["select * from t order by 9", "SQLError 3115 2016 1st ORDER BY term out of range - should be between 1 and 3 [1st, 3]"],
			["select * from t order by zz", "SQLError 3115 2036 no such column: 'zz' [zz]"],
			["select max(a) from t where max(a) > 1", "SQLError 3115 2407 misuse of aggregate: 'max' [max]"],
			["select 1/0 as a", "[{a: null}] 0 0"],
			["select 7/2 as a", "[{a: 3}] 0 0"],
			["select 7.0/2 as a", "[{a: 3.5}] 0 0"],
			["select '5' + 2 as a", "[{a: 7}] 0 0"],
			["select 'a' = 'A' as a", "[{a: 0}] 0 0"],
			["select 'a' like 'A' as a", "[{a: 1}] 0 0"],
			["insert into t(a, a) values(1,2)", "null 1 7"],
			["alter table nosuch rename to x", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["alter table t rename to u", "SQLError 3115 2061 table 'u' already exists [u]"],
			["create table sqlite_x(a)", "SQLError 3115 2402 object name reserved for internal use: 'sqlite_x' [sqlite_x]"],
			["insert into sqlite_master values(1)", "SQLError 3115 2013 no such table: 'sqlite_master' [sqlite_master]"],
			["drop table sqlite_master", "SQLError 3115 2013 no such table: 'sqlite_master' [sqlite_master]"],
			["create temp table tt(a)", "null 0 0"],
			["select * from temp.tt", "null 0 0"],
			["select * from nodb.t", "SQLError 3115 2013 no such table: 'nodb.t' [nodb, t]"],
			["create table nodb.t(a)", "SQLError 3115 2408 no such database: 'nodb' [nodb]"],
			["select raise(abort, 'x')", "SQLError 3115 2099 RAISE() may only be used within a trigger-program []"],
			["create trigger tr3 before delete on t begin select raise(abort, 'my message'); end", "null 0 0"],
			["delete from t", "SQLError 3131 my message"],
			["create trigger tr4 before update on t begin select raise(fail, 'fail message'); end", "null 0 0"],
			["update t set a = 2", "SQLError 3131 fail message"],
			["select last_insert_rowid() as a", "[{a: 7}] 0 0"],
			["select changes() as a", "[{a: 0}] 0 0"],
			["select date('now') is null as a", "[{a: 0}] 0 0"],
			["select * from sqlite_master where name = 't'", "SQLError 3115 2013 no such table: 'sqlite_master' [sqlite_master]"],
			["select a, count(*) as n from t group by a", "[{a: 1, n: 5}] 0 0"],
			["select * from (select 1 as a)", "[{a: 1}] 0 0"],
			["select random() is null as a", "[{a: 0}] 0 0"],
			["select 1 as a where 1 = 2", "null 0 0"],
			["select null as a", "[{a: null}] 0 0"],
			["select 1.0 as a, 0.1+0.2 as b, 1e20 as c", "[{a: 1, b: 0.3, c: 100000000000000000000}] 0 0"],
			["drop table t", "null 0 0"],
			["select x'0' as a", "SQLError 3115 2209 unrecognized token: 'x'0'' [x'0']"],
			["select x'zz' as a", "SQLError 3115 2209 unrecognized token: 'x'zz'' [x'zz']"],
			["select 99999999999999999999 as a", "[{a: 100000000000000000000}] 0 0"],
			["select cast('12abc' as integer) as a", "[{a: 12}] 0 0"],
			["select cast('abc' as date) as a", "[{a: 'abc'}] 0 0"],
			["select cast(1 as boolean) as a", "[{a: 1}] 0 0"],
			["select cast(1 as string) as a", "[{a: '1'}] 0 0"],
			["select cast(1.5 as int) as a", "[{a: 1}] 0 0"]
		]);
	}

	public function test_errors_of_schema():Void
	{
		// what comes before the statement, the statement, and what it gives
		var cases:Array<Array<Dynamic>> = [
			[["create table t(a not null)"], "insert into t values(null)", "SQLError 3131 't.a' may not be NULL"],
			[["create table t(a check(a > 1))"], "insert into t values(1)", "SQLError 3131 "],
			[["create table t(a, b, check(a > b))"], "insert into t values(1, 1)", "SQLError 3131 "],
			[["create table t(a integer primary key)", "insert into t values(1)"], "insert into t values(1)", "SQLError 3131 PRIMARY KEY must be unique"],
			[["create table t(a unique)", "insert into t values(1)"], "insert into t values(1)", "SQLError 3131 column 'a' is not unique"],
			[["create table t(a, b, unique(a, b))", "insert into t values(1, 2)"], "insert into t values(1, 2)", "SQLError 3131 columns 'a', 'b' are not unique"],
			[["create table t(a text primary key)", "insert into t values(1)"], "insert into t values(1)", "SQLError 3131 column 'a' is not unique"],
			[["create table t(a, b)", "create unique index i on t(a, b)", "insert into t values(1, 2)"], "insert into t values(1, 2)", "SQLError 3131 columns 'a', 'b' are not unique"],
			[["create table t(a not null)", "insert into t values(5)"], "update t set a = null", "SQLError 3131 't.a' may not be NULL"],
			[["create table t(a integer primary key)"], "insert into t values('x')", "SQLError 3132 "],
			[["create table t(a integer primary key)"], "insert into t values(1.5)", "SQLError 3132 "],
			[["create table t(a integer primary key)"], "insert into t values(null)", "null 1 1"],
			[["create table t(a)", "insert into t values(1)", "insert into t values(1)"], "create unique index i on t(a)", "SQLError 3131 indexed columns are not unique"],
			[["create table t(a)", "create trigger r before insert on t begin select raise(abort, 'my msg'); end"], "insert into t values(1)", "SQLError 3131 my msg"],
			[["create table t(a)", "create trigger r before insert on t begin select raise(ignore); end"], "insert into t values(1)", "null 0 0"],
			[["create table p(a integer primary key)", "create table t(a references p(a))"], "insert into t values(5)", "null 1 1"],
			[[], "create table t(a primary key, b primary key)", "SQLError 3115 2065 table 't' has more than one primary key [t]"],
			[[], "create table t(a text primary key autoincrement)", "SQLError 3115 2066 AUTOINCREMENT is only allowed on an INTEGER PRIMARY KEY []"],
			[["create table t(a)"], "alter table t add column b primary key", "SQLError 3115 2046 Cannot add a PRIMARY KEY column []"],
			[["create table t(a)"], "alter table t add column b unique", "SQLError 3115 2047 Cannot add a UNIQUE column []"],
			[["create view v as select 1"], "alter table v add column b", "SQLError 3115 2050 Cannot add a column to a view []"],
			[["create view v as select 1"], "alter table v rename to b", "SQLError 3115 2403 view 'v' may not be altered [v]"],
			[["create view v as select 1"], "create index i on v(a)", "SQLError 3115 2077 views may not be indexed []"],
			[[], "select * from (select 1) order by 1 limit", "SQLError 3115 2003 near 'limit': syntax error [limit]"],
			[["create table t(a unique)"], "drop index sqlite_autoindex_t_1", "SQLError 3115 2082 index associated with UNIQUE or PRIMARY KEY constraint cannot be dropped []"],
			[[], "select 1 as a having 1", "SQLError 3115 2023 a GROUP BY clause is required before HAVING []"],
			[[], "select 1 as a collate nosuch", "SQLError 3115 2003 near 'collate': syntax error [collate]"],
			[[], "select 'a' = 'b' collate nosuch as x", "SQLError 3115 2067 no such collation sequence: 'nosuch' [nosuch]"],
			[[], "select 1 order by 1 union select 2", "SQLError 3115 2020 ORDER BY clause should come after 'UNION' not before [UNION]"],
			[[], "select 1 limit 1 union select 2", "SQLError 3115 2021 LIMIT clause should come after 'UNION' not before [UNION]"],
			[[], "select count(distinct) as a", "SQLError 3115 2025 DISTINCT aggregates must have exactly one argument []"],
			[["create table t(a)"], "select * from t natural join t as u on 1", "SQLError 3115 2009 a NATURAL join may not have an ON or USING clause []"],
			[["create table t(a)"], "select * from t join t as u using(b)", "SQLError 3115 2011 cannot join using column 'b' - column not present in both tables [b]"],
			[[], "select *", "SQLError 3115 2014 no tables specified []"],
			[["create table t(a)"], "create view v as select ?", "SQLError 3115 2068 parameters are not allowed in views []"],
			[[], "create temp table main.t(a)", "SQLError 3115 2060 temporary table name must be unqualified []"],
			[["create table t(a)"], "create table u(a default (a))", "SQLError 3115 2404 default value of column 'a' is not constant [a]"],
			[["create table t(a)", "create index i on t(a)"], "create table i(a)", "SQLError 3115 2062 index 'i' already exists [i]"],
			[["create table t(a)"], "create index t on t(a)", "SQLError 3115 2061 table 't' already exists [t]"],
			[["create table t(a)"], "alter table t add column a", "SQLError 3115 2064 column 'a' already exists [a]"],
			[[], "reindex nosuch", "SQLError 3115 2087 unable to identify the object to be reindexed []"],
			[[], "create table t(a check (a in (select 1)))", "SQLError 3115 2096 subqueries prohibited in CHECK constraints []"],
			[["create table t(a)"], "select max(a) as m from t group by m", "SQLError 3115 2024 aggregate functions are not allowed in the GROUP BY clause []"],
			[[], "select match(1,2) as a", "SQLError 3115 -1  []"],
			[[], "select 1 like 2 escape 'abc' as a", "SQLError 3115 -1  []"],
			[[], "select abs(-9223372036854775808) as a", "SQLError 3115 -1  []"],
			[["create table t(a)"], "delete from t limit 1", "SQLError 3115 2003 near 'limit': syntax error [limit]"],
			[["create table t(a)"], "insert into t(a) select 1, 2", "SQLError 3115 2100 2 values for 1 columns [2, 1]"],
			[["create table t(a)"], "insert into t select 1, 2", "SQLError 3115 2100 table 't' has 1 columns but 2 values were supplied [t, 1, 2]"],
			[[], "create virtual table v using fts3(a)", "SQLError 3115 2038 CREATE VIRTUAL TABLE is not allowed in SQL. []"],
			[[], "select 1 as [a.b], 2 as \"c d\"", "[{a_b: 1, c d: 2}] 0 0"],
			[[], "select group_concat(a) as g from (select 1 as a union select 2)", "[{g: '1,2'}] 0 0"],
			[[], "select soundex('a') as a", "SQLError 3115 2094 no such function: 'soundex' [soundex]"],
			[[], "select strftime('%Y', '2020-01-01') as a, julianday('2000-01-01 12:00') as b", "[{a: '2020', b: 2451545}] 0 0"],
			[[], "select total_changes() as a", "[{a: 0}] 0 0"],
			[["create table t(a)", "create view v as select * from t", "drop table t"], "select * from v", "SQLError 3115 2013 no such table: 'main.t' [main, t]"]
		];
		for (entry in cases)
		{
			var fresh = new SQLConnection();
			fresh.open();
			var before:Array<String> = entry[0];
			for (sql in before)
			{
				__run(fresh, sql);
			}
			__check(fresh, entry[1], null, entry[2]);
			fresh.close();
		}
	}

	public function test_constraints_of_unknown_columns():Void
	{
		__checkAll([
			["create table s(a, primary key(b))", "SQLError 3115 2409 table 's' has no column named 'b' [s, b]"],
			["create table s(a, constraint c unique(a, nosuch))", "SQLError 3115 2409 table 's' has no column named 'nosuch' [s, nosuch]"],
			["create temp table if not exists \"s t\"(a, unique(b))", "SQLError 3115 2409 table 's t' has no column named 'b' [s t, b]"],
			["create table s as select b", "SQLError 3115 2036 no such column: 'b' [b]"],
			["create table s(a, primary key(a), unique(a))", "null 0 0"]
		]);
	}

	public function test_first_statement_of_text():Void
	{
		__run(connection, "create table c3(n integer)");
		__run(connection, "create table two(a, b)");
		__run(connection, "insert into two values(1, 2)");
		__run(connection, "insert into two values(1, 3)");
		__run(connection, "insert into two values(5, 3)");
		__checkAll([
			["select 1 as a;", "[{a: 1}] 0 0"],
			[";select 1 as a", "[{a: 1}] 0 0"],
			["select 1 as a; selec", "[{a: 1}] 0 0"],
			["  select 1 as a  ", "[{a: 1}] 0 0"],
			["select 1 as a -- end", "[{a: 1}] 0 0"],
			[";", "SQLError 3133 -1  []"],
			["  ", "SQLError 3133 -1  []"],
			["-- only", "SQLError 3133 -1  []"],
			["/* only */", "SQLError 3133 -1  []"],
			["select 'a;b' as a", "[{a: 'a;b'}] 0 0"],
			["explain", "SQLError 3115 2003 near 'explain': syntax error [explain]"],
			["insert into c3(n) values(1);insert into c3(n) values(2)", null],
			["select ifnull(null, 'x') as a, nullif(1, 1) as b, round(1.55, 1) as c, substr('hello', 2, 3) as d, lower('ABC') as e, trim('  x ') as f, replace('abc', 'b', 'x') as g", "[{a: 'x', b: null, c: 1.6, d: 'ell', e: 'abc', f: 'x', g: 'axc'}] 0 0"],
			["select 'a' || 1 as a, 'a' || 1.5 as b, 5 % 3 as c, 1 << 4 as d, ~1 as e, 5 & 4 as f", "[{a: 'a1', b: 'a1.5', c: 2, d: 16, e: -2, f: 4}] 0 0"],
			["select group_concat(a) as a from two", "[{a: '1,1,5'}] 0 0"],
			["select total(a) as t, sum(a) as s, avg(a) as v from two", "[{s: 7, t: 7, v: 2.333333}] 0 0"],
			["select typeof(julianday('2020-01-02')) as t, julianday('2020-01-02') as j", "[{j: 2458850.5, t: 'real'}] 0 0"],
			["select quote('it''s') as q, quote(null) as n, quote(x'41') as x", "[{n: 'NULL', q: ''it''s'', x: 'X'41''}] 0 0"]
		]);
	}

	public function test_parameters():Void
	{
		__checkAll([
			["select ? as a", "[{a: 1}] 0 0", [1]],
			["select ? as a, ? as b", "[{a: 1, b: 2}] 0 0", [1, 2]],
			["select ? as a, ? as b", "SQLError 3115 1004 Mismatch in parameter count. Found 2 in SQL specified and 1 value(s) set in parameters property.| [2, 1]", [1]],
			["select ? as a", "SQLError 3115 1004 Mismatch in parameter count. Found 1 in SQL specified and 0 value(s) set in parameters property.| [1, 0]", []],
			["select ? as a", "SQLError 3115 1004 Mismatch in parameter count. Found 1 in SQL specified and 0 value(s) set in parameters property.| [1, 0]"],
			["select ? as a", "SQLError 3115 1004 Mismatch in parameter count. Found 1 in SQL specified and 2 value(s) set in parameters property.| [1, 2]", [1, 2]],
			["select 1 as a", "SQLError 3137 2090 variable number must be between ?0 and ?-1 [-1]", [1]],
			["select :x as a", "[{a: 1}] 0 0", {x: 1}],
			["select :x as a, :y as b", "[{a: 1, b: 2}] 0 0", {x: 1, y: 2}],
			["select :x as a, :x as b", "[{a: 1, b: 1}] 0 0", {x: 1}],
			["select :x as a", "SQLError 3115 1003 ':y' parameter name(s) found in parameters property but not in the SQL specified. [:y]", {y: 1}],
			["select :x as a, :y as b", "SQLError 3115 1003 ':z' parameter name(s) found in parameters property but not in the SQL specified. [:z]", {x: 1, z: 2}],
			["select :x as a, :y as b", "SQLError 3115 1004 Mismatch in parameter count. Found 2 in SQL specified and 1 value(s) set in parameters property.|Expecting values for ':x' and ':y' [2, 1, :x, :y]", {x: 1}],
			["select :x as a", "[{a: 5}] 0 0", [5]],
			["select :x as a, :y as b", "[{a: 5, b: 6}] 0 0", [5, 6]],
			["select ? as a, :y as b", "[{a: 5, b: 6}] 0 0", [5, 6]],
			["select ?2 as a, ?1 as b", "[{a: 6, b: 5}] 0 0", [5, 6]],
			["select ?3 as a", "[{a: 7}] 0 0", [5, 6, 7]],
			["select ?3 as a", "SQLError 3115 1004 Mismatch in parameter count. Found 3 in SQL specified and 1 value(s) set in parameters property.| and '?3' [3, 1, ?3]", [5]],
			["select ?0 as a", "SQLError 3115 2090 variable number must be between ?1 and ?999 [998]", [5]],
			["select ?1000 as a", "SQLError 3115 2090 variable number must be between ?1 and ?999 [998]", [5]],
			["select ?1 as a, ? as b", "[{a: 5, b: 6}] 0 0", [5, 6]],
			["select : as a", "SQLError 3115 2209 unrecognized token: ':' [:]", [5]],
			["select $x as a", "SQLError 3115 2036 no such column: '$x' [$x]", [5]],
			["select @x as a", "[{a: 5}] 0 0", [5]],
			["select #x as a", "[{a: 5}] 0 0", [5]],
			["select ? as a; select ?", "[{a: 5}] 0 0", [5]],
			["select 1 as a", "SQLError 3115 1003 ':x' parameter name(s) found in parameters property but not in the SQL specified. [:x]", {x: 1}],
			["select nosuch, ? as a", "SQLError 3115 2036 no such column: 'nosuch' [nosuch]", [1, 2]],
			["select ? as a from nosuch", "SQLError 3115 2013 no such table: 'nosuch' [nosuch]"],
			["selec ?", "SQLError 3115 2003 near 'selec': syntax error [selec]"],
			["create view v as select ? as a", "SQLError 3115 2068 parameters are not allowed in views []", [1]],
			["create view v as select 1 as a", "SQLError 3137 2090 variable number must be between ?0 and ?-1 [-1]", [1]],
			["create table t(a default ?)", "SQLError 3115 2003 near '?': syntax error [?]", [1]],
			["create table t(a, b)", "null 0 0", []],
			["insert into t values(?, ?)", "null 1 1", [1, "a'b"]],
			["insert into t values(:a, :b)", "null 1 2", {a: "x y", b: null}],
			["select * from t where b = ?", "[{a: 1, b: 'a'b'}] 0 0", ["a'b"]],
			["select * from t where b is ?", "[{a: 'x y', b: null}] 0 0", [null]],
			["update t set b = :b where a = :a", "null 1 0", {a: 1, b: "new"}],
			["select a, b from t where a = 1", "[{a: 1, b: 'new'}] 0 0"],
			["delete from t where a = ?", "null 1 0", [1]],
			["select ? + 1 as a, ? || 'x' as b, typeof(?) as c", "[{a: 3, b: 'yx', c: 'real'}] 0 0", [2, "y", 1.5]],
			["select ':x' as a, \":y\" as b", "[{a: ':x', b: ':y'}] 0 0"],
			["select '?' as a -- ?", "[{a: '?'}] 0 0"],
			["select 1 /* :x */ as a", "[{a: 1}] 0 0"],
			["select ? in (1, 2) as a, ? between 1 and 3 as b", "[{a: 1, b: 0}] 0 0", [1, 5]],
			["select ? as a union select ?", "[{a: 1}, {a: 2}] 0 0", [1, 2]],
			["select a from (select ? as a)", "[{a: 4}] 0 0", [4]],
			["select max(?, 3) as a", "[{a: 4}] 0 0", [4]],
			["select ? limit ?", "[{?: 4}] 0 0", [4, 1]],
			["select 1 as a limit ?", "null 0 0", [0]],
			["select ? as a", "[{a: 'é中'}] 0 0", ["\u00e9\u4e2d"]],
			["select length(?) as a", "[{a: 2}] 0 0", ["\u00e9\u4e2d"]],
			["select ? as a", "[{a: 2147483647}] 0 0", [2147483647]],
			["select ? as a", "[{a: -2147483648}] 0 0", [-2147483648]],
			["select ? as a, typeof(?) as t", "[{a: 2147483648, t: 'real'}] 0 0", [2147483648.0, 2147483648.0]],
			["select typeof(?) as t", "[{t: 'integer'}] 0 0", [3.0]],
			["select typeof(?) as a", "[{a: 'null'}] 0 0", [Math.NaN]]
		]);
	}

	/**
		What a double holds is what comes back, to the last bit.
	**/
	public function test_numbers_are_exact():Void
	{
		var values = [
			0.1 + 0.2, 1 / 3, -2.2250738585072014e-308, 1.7976931348623157e308, 5e-324, 123456789012345680.0, 9007199254740991.0, 4294967296.5, 1e-7,
			-0.1, 1e300, 3.14159265358979
		];
		__run(connection, "create table t(a number, b)");
		for (value in values)
		{
			var result = __query(connection, "select ? as a", [value]).data[0];
			Assert.isTrue(value == result.a, "selected " + value);
			__query(connection, "delete from t");
			__query(connection, "insert into t values(?, ?)", [value, value]);
			result = __query(connection, "select a, b from t").data[0];
			Assert.isTrue(value == result.a, "stored " + value);
			Assert.isTrue(value == result.b, "stored " + value);
			Assert.equals(1, __query(connection, "select count(*) as n from t where a = ? and b = ?", [value, value]).data[0].n);
		}
		var infinite = __query(connection, "select ? as a, ? as b", [Math.POSITIVE_INFINITY, Math.NEGATIVE_INFINITY]).data[0];
		Assert.equals(Math.POSITIVE_INFINITY, infinite.a);
		Assert.equals(Math.NEGATIVE_INFINITY, infinite.b);
	}

	public function test_text_values():Void
	{
		for (value in ["it's", "\"", "\\", "a\nb\r\n\tc", "\u00e9\u4e2d\u20ac", "?", ":x", "--", "/*", ";", " ", "''", "%", "NULL", "X'00'"])
		{
			Assert.equals(value, __query(connection, "select ? as a", [value]).data[0].a);
		}
		// cut at the first character of code 0
		Assert.equals("ab", __query(connection, "select ? as a", ["ab" + String.fromCharCode(0) + "c"]).data[0].a);
		var long = StringTools.lpad("", "0123456789", 100000);
		Assert.equals(long, __query(connection, "select ? as a", [long]).data[0].a);
	}

	/**
		hxcpp 4.3.2 has only the years from 1970 to 3000 on Windows, and gives
		another date for the others. Neko throws an error for those before 1970
		there.
	**/
	private static function hasYear(year:Int):Bool
	{
		try
		{
			return new Date(year, 0, 1, 0, 0, 0).getFullYear() == year;
		}
		catch (e:Dynamic)
		{
			return false;
		}
	}

	public function test_dates():Void
	{
		__run(connection, "create table t(d date, t text)");
		for (date in [new Date(2020, 0, 1, 0, 0, 0), new Date(2020, 6, 1, 12, 30, 15), new Date(1999, 11, 31, 23, 59, 59), new Date(2024, 1, 29, 6, 0, 1), new Date(1970, 1, 1, 1, 1, 1)])
		{
			__query(connection, "delete from t");
			__query(connection, "insert into t values(?, ?)", [date, date]);
			var row = __query(connection, "select d, t from t").data[0];
			Assert.isTrue(Math.abs(date.getTime() - (row.d : Date).getTime()) <= 1);
			Assert.equals(DateTools.format(date, date.getHours() == 0 ? "%Y-%m-%d" : "%Y-%m-%d %H:%M:%S.000"), row.t);
			// the same day and time for SQLite, in local time
			__check(connection, "select strftime('%Y-%m-%d %H:%M:%S', d) as d from t", null, "[{d: '" + DateTools.format(date, "%Y-%m-%d %H:%M:%S") + "'}] 0 0");
		}
		#if !neko
		// Neko's dates are whole seconds
		var exact = Date.fromTime(new Date(2020, 0, 1, 12, 30, 15).getTime() + 123);
		__query(connection, "delete from t");
		__query(connection, "insert into t values(?, ?)", [exact, exact]);
		var row = __query(connection, "select d, t from t").data[0];
		Assert.isTrue(Math.abs(exact.getTime() - (row.d : Date).getTime()) <= 1);
		// AIR has one less in the text
		Assert.equals("2020-01-01 12:30:15.12", row.t.substr(0, 22));
		__check(connection, "delete from t", null, "null 1 0");
		__check(connection, "insert into t(d) values(2440000.5)", null, "null 1 1");
		__check(connection, "select d from t", null, "[{d: " + (hasYear(1968) ? "Date(1968-05-24 00:00:00)" : "null") + "}] 0 0");
		__check(connection, "update t set d = 5373483.5", null, "null 1 0");
		__check(connection, "select d from t", null, "[{d: " + (hasYear(9999) ? "Date(9999-12-31 00:00:00)" : "null") + "}] 0 0");
		#if !flash
		__check(connection, "update t set d = 1721059.5", null, "null 1 0");
		var date:Date = __query(connection, "select d from t").data[0].d;
		Assert.equals(hasYear(0) ? "0 0 1" : "none", date == null ? "none" : date.getFullYear() + " " + date.getMonth() + " " + date.getDate());
		#end
		#else
		__query(connection, "delete from t");
		__check(connection, "insert into t(d) values(2440000.5)", null, "null 1 1");
		// On Windows they begin in 1970
		__check(connection, "select d from t", null, "[{d: " + (hasYear(1968) ? "Date(1968-05-24 00:00:00)" : "null") + "}] 0 0");
		#end
		#if !flash
		// AIR makes years after 9999, and takes those before 100 for later ones
		for (day in ["5373484.5", "1721058.5", "1e10", "-1e10", "1e300"])
		{
			__check(connection, "update t set d = " + day, null, "null 1 0");
			__check(connection, "select d from t", null, "[{d: null}] 0 0");
		}
		#end
		#if !flash
		// AIR loses the time of a whole minute
		__query(connection, "delete from t");
		__query(connection, "insert into t values(?, ?)", [new Date(2020, 0, 1, 12, 0, 0), new Date(2020, 0, 1, 0, 1, 0)]);
		__check(connection, "select d, t from t", null, "[{d: Date(2020-01-01 12:00:00), t: '2020-01-01 00:01:00.000'}] 0 0");
		#end
		__query(connection, "delete from t");
		__query(connection, "insert into t values(2440588, 2440588)");
		__check(connection, "select d, t from t", null, "[{d: Date(1970-01-01 12:00:00), t: '2440588'}] 0 0");
	}

	public function test_objects():Void
	{
		var bytes = __getBytes();
		var cases:Array<Array<Dynamic>> = [
			[bytes, "ByteArray(0100FF)", "0C070100FF"], [{x: 1}, "{x: 1}", "0A0B010378040101"], [[1, "a"], "[1, 'a']", "09050104010603" + "61"],
			[{}, "{}", "0A0B0101"]
		];
		__run(connection, "create table t(a object, b)");
		for (entry in cases)
		{
			__query(connection, "delete from t");
			__query(connection, "insert into t values(?, ?)", [entry[0], entry[0]]);
			__check(connection, "select a, b, hex(a) as h from t", null, "[{a: " + entry[1] + ", b: " + entry[1] + ", h: '" + entry[2] + "'}] 0 0");
			__check(connection, "select ? as a, typeof(?) as t", [entry[0], entry[0]], "[{a: " + entry[1] + ", t: 'blob'}] 0 0");
		}
		// the whole of a ByteArray, wherever its position is
		bytes.position = 2;
		__check(connection, "select ? as a", [bytes], "[{a: ByteArray(0100FF)}] 0 0");
		Assert.equals(2, bytes.position);
		var result:ByteArray = cast __query(connection, "select ? as a", [bytes]).data[0].a;
		Assert.equals(0, result.position);
	}

	public function test_blobs():Void
	{
		// SQLite's bytes are what an object is written as
		__checkAll([
			["select x'01' as a", "[{a: null}] 0 0"], ["select x'02' as a", "[{a: false}] 0 0"], ["select x'03' as a", "[{a: true}] 0 0"],
			["select x'0405' as a", "[{a: 5}] 0 0"], ["select x'053ff8000000000000' as a", "[{a: 1.5}] 0 0"],
			["select x'0c030102' as a", "[{a: ByteArray(01)}] 0 0"], ["select x'060361' as a", "[{a: 'a'}] 0 0"],
			["select cast(x'0102ff' as bytearray) as a", "[{a: ByteArray(0102FF)}] 0 0"], ["select cast(x'' as bytearray) as a", "[{a: ByteArray()}] 0 0"],
			["create table t(y bytearray)", "null 0 0"], ["insert into t values(cast(x'0102ff' as bytearray))", "null 1 1"],
			["select hex(y) as h from t", null], ["select cast(y as bytearray) as y from t", null]
		]);
	}

	public function test_long_blobs():Void
	{
		// the length of the bytes is written in one to four bytes
		__run(connection, "create table t(y bytearray)");
		for (length in [0, 1, 63, 64, 8191, 8192, 100000])
		{
			var bytes = new ByteArray();
			for (i in 0...length)
			{
				bytes.writeByte(i * 7 & 255);
			}
			__query(connection, "delete from t");
			__query(connection, "insert into t values(?)", [bytes]);
			var row = __query(connection, "select y, length(y) as n from t").data[0];
			#if flash
			Assert.isTrue(row.n > length);
			#end
			var result:ByteArray = row.y;
			result.objectEncoding = openfl.net.ObjectEncoding.AMF3;
			// a ByteArray in a column of that type comes back as it is written in AMF 3
			var copy:ByteArray = cast result.readObject();
			Assert.equals(length, copy.length);
			for (i in [0, 1, length >> 1, length - 1])
			{
				if (i >= 0 && i < length) Assert.equals(i * 7 & 255, copy[i]);
			}
		}
	}

	public function test_storing():Void
	{
		var date = new Date(2020, 0, 2, 3, 4, 5);
		var values:Array<Dynamic> = [
			null, 7, -3, 1.5, 0.1 + 0.2, 1e10, true, false, "12", " 7 ", "1e3", "1.5", "abc", "", "2020-01-02", "12:00", "<a><b/></a>", date
		];
		// the type of a column, and what each value is in it for SQLite and when
		// it is read
		var cases:Array<Array<String>> = [
			["integer", "null null", "integer 7", "integer -3", "could not convert floating point value to integer without loss of data.", "could not convert floating point value to integer without loss of data.", "integer 10000000000", "integer 1", "integer 0", "integer 12", "integer 7", "integer 1000", "could not convert floating point value to integer without loss of data.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert floating point value to integer without loss of data."],
			["number", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "integer 10000000000", "integer 1", "integer 0", "integer 12", "integer 7", "integer 1000", "real 1.5", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "real 2458850.627836"],
			["real", "null null", "real 7", "real -3", "real 1.5", "real 0.3", "real 10000000000", "real 1", "real 0", "real 12", "real 7", "real 1000", "real 1.5", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "real 2458850.627836"],
			["boolean", "null null", "integer true", "integer true", "integer true", "integer true", "integer true", "integer true", "integer false", "integer true", "integer true", "integer true", "integer true", "integer true", "integer false", "integer true", "integer true", "integer true", "integer true"],
			["date", "null null", null, null, null, null, null, null, null, null, null, null, null, "could not convert string value to date", "could not convert string value to date", "real Date(2020-01-02 00:00:00)", null, "could not convert string value to date", "real Date(2020-01-02 03:04:05)"],
			["string", "null null", "text '7'", "text '-3'", "text '1.5'", "text '0.3'", "text '10000000000.0'", "text '1'", "text '0'", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "text '2020-01-02 03:04:05.000'"],
			["varchar(9)", "null null", "text '7'", "text '-3'", "text '1.5'", "text '0.3'", "text '10000000000.0'", "text '1'", "text '0'", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "text '2020-01-02 03:04:05.000'"],
			["none", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "real 2458850.627836"],
			["", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "real 2458850.627836"],
			["object", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "real 2458850.627836"],
			["xml", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text XML(12)", "text XML(7)", "text XML(1e3)", "text XML(1.5)", "text XML(abc)", "text XML()", "text XML(2020-01-02)", "text XML(12:00)", "text XML(<a><b/></a>)", "real 2458850.627836"],
			["xmllist", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text XMLList(12)", "text XMLList(7)", "text XMLList(1e3)", "text XMLList(1.5)", "text XMLList(abc)", "text XMLList()", "text XMLList(2020-01-02)", "text XMLList(12:00)", "text XMLList(<a><b/></a>)", "real 2458850.627836"],
			["blob", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "real 10000000000", "integer 1", "integer 0", "text '12'", "text ' 7 '", "text '1e3'", "text '1.5'", "text 'abc'", "text ''", "text '2020-01-02'", "text '12:00'", "text '<a><b/></a>'", "real 2458850.627836"],
			["int", "null null", "integer 7", "integer -3", "could not convert floating point value to integer without loss of data.", "could not convert floating point value to integer without loss of data.", "integer 10000000000", "integer 1", "integer 0", "integer 12", "integer 7", "integer 1000", "could not convert floating point value to integer without loss of data.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert floating point value to integer without loss of data."],
			["numeric(5,2)", "null null", "integer 7", "integer -3", "real 1.5", "real 0.3", "integer 10000000000", "integer 1", "integer 0", "integer 12", "integer 7", "integer 1000", "real 1.5", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "could not convert text value to numeric value.", "real 2458850.627836"]
		];
		for (row in cases)
		{
			__run(connection, "create table s(v " + row[0] + ")");
			for (i in 0...values.length)
			{
				if (row[i + 1] == null) continue;
				var found = __run(connection, "insert into s values(?)", [values[i]]);
				if (StringTools.startsWith(found, "SQLError "))
				{
					// nothing was stored, so there is no row to read
					if (StringTools.startsWith(found, "SQLError 3132 ")) found = found.substr(14);
				}
				else
				{
					var data = __query(connection, "select typeof(v) as t, v from s").data[0];
					found = data.t + " " + SQLTest.describe(data.v);
				}
				#if cpp
				// a newer SQLite than AIR's writes a number as a text with all the digits that it needs to be read back
				if (found == "text '0.30000000000000004'") found = "text '0.3'";
				#end
				Assert.equals(row[i + 1], found);
				__run(connection, "delete from s");
			}
			__run(connection, "drop table s");
		}
	}

	public function test_casts():Void
	{
		var values = ["'abc'", "'12'", "'1.5'", "1", "1.5", "null", "x'41004200'", "''", "'2020-01-02'"];
		var cases:Array<Array<String>> = [
			["string", "text 'abc'", "text '12'", "text '1.5'", "text '1'", "text '1.5'", "null null", "text", "text ''", "text '2020-01-02'"],
			["text", "text 'abc'", "text '12'", "text '1.5'", "text '1'", "text '1.5'", "null null", "text", "text ''", "text '2020-01-02'"],
			["varchar(5)", "text 'abc'", "text '12'", "text '1.5'", "text '1'", "text '1.5'", "null null", "text", "text ''", "text '2020-01-02'"],
			["date", "text 'abc'", "text '12'", "text '1.5'", "integer 1", "real 1.5", "null null", "blob", "text ''", "text '2020-01-02'"],
			["boolean", "text 'abc'", "text '12'", "text '1.5'", "integer 1", "real 1.5", "null null", "blob", "text ''", "text '2020-01-02'"],
			["number", "integer 0", "integer 12", "real 1.5", "integer 1", "real 1.5", "null null", "integer", "integer 0", "integer 2020"],
			["real", "real 0", "real 12", "real 1.5", "real 1", "real 1.5", "null null", "real", "real 0", "real 2020"],
			["float", "real 0", "real 12", "real 1.5", "real 1", "real 1.5", "null null", "real", "real 0", "real 2020"],
			["integer", "integer 0", "integer 12", "integer 1", "integer 1", "integer 1", "null null", "integer", "integer 0", "integer 2020"],
			["int", "integer 0", "integer 12", "integer 1", "integer 1", "integer 1", "null null", "integer", "integer 0", "integer 2020"],
			["numeric", "integer 0", "integer 12", "real 1.5", "integer 1", "real 1.5", "null null", "integer", "integer 0", "integer 2020"],
			["blob", "'610062006300'", "'31003200'", "'31002E003500'", "'3100'", "'31002E003500'", "null null", "'41004200'", "''", "'32003000320030002D00300031002D0030003200'"],
			["none", "blob", "blob", "blob", "blob", "blob", "null", "blob", "blob", "blob"],
			["bigint", "integer 0", "integer 12", "integer 1", "integer 1", "integer 1", "null null", "integer", "integer 0", "integer 2020"],
			["clob", "text 'abc'", "text '12'", "text '1.5'", "text '1'", "text '1.5'", "null null", "text", "text ''", "text '2020-01-02'"],
			["foo", "integer 0", "integer 12", "real 1.5", "integer 1", "real 1.5", "null null", "integer", "integer 0", "integer 2020"]
		];
		for (row in cases)
		{
			for (i in 0...values.length)
			{
				var value = "cast(" + values[i] + " as " + row[0] + ")";
				var type:String = __query(connection, "select typeof(" + value + ") as t").data[0].t;
				var expected = row[i + 1];
				if (expected.charAt(0) == "'")
				{
					Assert.equals("blob", type);
					__check(connection, "select hex(" + value + ") as h", null, "[{h: " + expected + "}] 0 0");
				}
				else if (expected.indexOf(" ") == -1)
				{
					Assert.equals(expected, type);
				}
				else
				{
					Assert.equals(expected, type + " " + SQLTest.describe(__query(connection, "select " + value + " as v").data[0].v));
				}
			}
		}
	}

	public function test_reading():Void
	{
		var date = new Date(2020, 0, 2, 3, 4, 5);
		var bytes = __getBytes();
		__checkAll([
			["create table r(b boolean, d date, x xml, l xmllist, y bytearray, o object, s string, n number, i integer)", "null 0 0"],
			["insert into r values(1, ?, '<a/>', '<a/><b/>', ?, ?, 'text', 1.5, 3)", "null 1 1", [date, bytes, {k: 1}]],
			["select * from r", "[{b: true, d: Date(2020-01-02 03:04:05), i: 3, l: XMLList(<a/><b/>), n: 1.5, o: {k: 1}, s: 'text', x: XML(<a/>), y: ByteArray(0C070100FF)}] 0 0"],
			["select b, d, x, l from (select * from r)", "[{b: true, d: Date(2020-01-02 03:04:05), l: XMLList(<a/><b/>), x: XML(<a/>)}] 0 0"],
			["select b + 0 as b, d is null as d, x || '' as x from r", "[{b: 1, d: 0, x: '<a/>'}] 0 0"],
			["select (select b from r) as b, (select d from r) as d", "[{b: true, d: Date(2020-01-02 03:04:05)}] 0 0"],
			["select b as q, d as w from r group by b", "[{q: true, w: Date(2020-01-02 03:04:05)}] 0 0"],
			["select distinct b, d from r", "[{b: true, d: Date(2020-01-02 03:04:05)}] 0 0"],
			["select b from r union select b from r", "[{b: 1}] 0 0"],
			["select b from (select b from r union all select b from r)", "[{b: true}, {b: true}] 0 0"],
			["select max(b) as b, min(d) is null as d from r", "[{b: 1, d: 0}] 0 0"],
			["select coalesce(b, 0) as b from r", "[{b: 1}] 0 0"],
			["select case when 1 then b end as b from r", "[{b: 1}] 0 0"],
			["create view rv as select b, d as day, x from r", "null 0 0"],
			["select * from rv", "[{b: true, day: Date(2020-01-02 03:04:05), x: XML(<a/>)}] 0 0"],
			["select day from rv where b", "[{day: Date(2020-01-02 03:04:05)}] 0 0"],
			["select r1.b as b1, r2.b as b2 from r r1, r r2", "[{b1: true, b2: true}] 0 0"],
			["select b from r order by d", "[{b: true}] 0 0"],
			["select b from r limit 1", "[{b: true}] 0 0"],
			["select y, typeof(y) as t, hex(y) as h from r", "[{h: '0C0B0C070100FF', t: 'blob', y: ByteArray(0C070100FF)}] 0 0"],
			["select cast(y as bytearray) as y from r", "[{y: ByteArray(0C0B0C070100FF)}] 0 0"],
			["select cast(y as blob) as y from r", "[{y: ByteArray(0C070100FF)}] 0 0"],
			["select o from r", "[{o: {k: 1}}] 0 0"],
			["update r set x = '<a'", "null 1 0"],
			["select x from r", "[{x: '<a'}] 0 0"],
			["update r set x = '<a/><b/>', l = 'text'", "null 1 0"],
			["select x, l from r", "[{l: XMLList(text), x: '<a/><b/>'}] 0 0"],
			["update r set x = null, l = null, b = null, d = null", "null 1 0"],
			["select x, l, b, d from r", "[{b: null, d: null, l: null, x: null}] 0 0"],
			["update r set x = '', l = ''", "null 1 0"],
			["select x is null as n, x, l from r", "[{l: XMLList(), n: 0, x: XML()}] 0 0"],
			["update r set b = 5, y = null, o = 7", "null 1 0"],
			["select b, y, o from r", "[{b: true, o: 7, y: null}] 0 0"],
			["select b = 1 as c from r", "[{c: 1}] 0 0"],
			["select b from r where b = ?", "[{b: true}] 0 0", [true]],
			["insert into r(d) values(?)", "null 1 2", [date]],
			["select d from r where d = ?", "[{d: Date(2020-01-02 03:04:05)}] 0 0", [date]],
			["select d from r where d > ? and d < ?", "[{d: Date(2020-01-02 03:04:05)}] 0 0", [new Date(2020, 0, 1, 0, 0, 0), new Date(2020, 0, 3, 0, 0, 0)]],
			["select strftime('%Y-%m-%d %H:%M:%S', d) as d from r where d is not null", "[{d: '2020-01-02 03:04:05'}] 0 0"],
			["select date(d) as d from r where d is not null", "[{d: '2020-01-02'}] 0 0"]
		]);
	}

	public function test_constraints():Void
	{
		var date = new Date(2020, 0, 2, 3, 4, 5);
		__run(connection, "create table r(i integer)");
		__run(connection, "insert into r values(1)");
		__run(connection, "insert into r values(1)");
		__checkAll([
			["create table k(id integer primary key autoincrement, u string unique, v number check (v > 0), w not null default 4, x string collate nocase)", "null 0 0"],
			["insert into k(u, v) values('a', 1)", "null 1 1"],
			["insert into k(u, v) values('a', 1)", "SQLError 3131 column 'u' is not unique"],
			["insert into k(u, v) values('b', 0)", "SQLError 3131 "],
			["insert into k(u, v, w) values('b', 1, null)", "SQLError 3131 'k.w' may not be NULL"],
			["insert into k(id, u, v) values(1, 'c', 1)", "SQLError 3131 PRIMARY KEY must be unique"],
			["insert into k(id, u, v) values('x', 'c', 1)", "SQLError 3132 "],
			["insert into k(id, u, v) values(8.5, 'c', 1)", "SQLError 3132 "],
			["insert into k(id, u, v) values('9', 'c', 1)", "null 1 9"],
			["insert into k(id, u, v) values(10.0, 'd', 1)", "null 1 10"],
			["insert into k(id) values(?)", "SQLError 3132 ", [date]],
			["insert or replace into k(u, v) values('a', 5)", "null 1 11"],
			["insert or ignore into k(u, v) values('a', 6)", "null 0 11"],
			["replace into k(u, v) values('a', 7)", "null 1 13"],
			["select * from k", "[{id: 9, u: 'c', v: 1, w: 4, x: null}, {id: 10, u: 'd', v: 1, w: 4, x: null}, {id: 13, u: 'a', v: 7, w: 4, x: null}] 0 0"],
			["update k set u = 'c'", "SQLError 3131 column 'u' is not unique"],
			["update or ignore k set u = 'c'", "null 1 0"],
			["update k set id = id + 100", null],
			["insert into k default values", "null 1 114"],
			["select * from k where x = 'ABC'", "null 0 0"],
			["update k set x = 'abc'", "null 4 0"],
			["select count(*) as n from k where x = 'ABC'", "[{n: 4}] 0 0"],
			["create unique index ku on k(v, x)", "SQLError 3131 indexed columns are not unique"],
			["create unique index kw on k(w)", "SQLError 3131 indexed columns are not unique"],
			["insert into k(u, v) select 'q' || id, v from k where v = 1 limit 1", "null 1 115"],
			["create table two(a, b, primary key(a, b))", "null 0 0"],
			["insert into two values(1, 2)", "null 1 1"],
			["insert into two values(1, 2)", "SQLError 3131 columns 'a', 'b' are not unique"],
			["insert into two values(1, 3)", "null 1 2"],
			["update two set b = 3", "SQLError 3131 columns 'a', 'b' are not unique"],
			["create trigger tr after insert on two begin insert into r(i) values(new.a); update k set v = v + 1; end", "null 0 0"],
			["insert into two values(5, 5)", "null 1 3"],
			["select count(*) as n from r", "[{n: 3}] 0 0"],
			["create trigger tb before delete on two begin select raise(abort, 'not allowed'); end", "null 0 0"],
			["delete from two where a = 5", "SQLError 3131 not allowed"],
			["delete from two", "SQLError 3131 not allowed"],
			["select * from two order by a, b", "[{a: 1, b: 2}, {a: 1, b: 3}, {a: 5, b: 5}] 0 0"],
			["select changes() as c, last_insert_rowid() as l", "[{c: 0, l: 3}] 0 0"]
		]);
	}

	public function test_tables():Void
	{
		__run(connection, "create table r(b boolean, i integer, s string)");
		for (i in 0...3)
		{
			__run(connection, "insert into r values(1, ?, 'text')", [i + 1]);
		}
		__checkAll([
			["create temp table tt(d date, s string)", "null 0 0"],
			["insert into tt values('2020-01-02', 5)", "null 1 1"],
			["insert into temp.tt values('2020-01-03', 5.5)", "null 1 2"],
			["select * from tt", "[{d: Date(2020-01-02 00:00:00), s: '5'}, {d: Date(2020-01-03 00:00:00), s: '5.5'}] 0 0"],
			["update temp.tt set d = '2021-01-02' where s = '5'", "null 1 0"],
			["select * from temp.tt", "[{d: Date(2021-01-02 00:00:00), s: '5'}, {d: Date(2020-01-03 00:00:00), s: '5.5'}] 0 0"],
			["alter table tt add column b boolean", "null 0 0"],
			["insert into tt(b) values(7)", "null 1 3"],
			["select b from tt", "[{b: null}, {b: null}, {b: true}] 0 0"],
			["alter table tt add column s2 string", "null 0 0"],
			["insert into tt(s2) values(7)", "null 1 4"],
			["select s2 from tt where s2 is not null", "[{s2: '7'}] 0 0"],
			["alter table tt rename to t3", "null 0 0"],
			["insert into t3(b, s2) values(0.0, 8)", "null 1 5"],
			["select b, s2, typeof(s2) as t from t3", "[{b: null, s2: null, t: 'null'}, {b: null, s2: null, t: 'null'}, {b: true, s2: null, t: 'null'}, {b: null, s2: '7', t: 'text'}, {b: false, s2: '8', t: 'text'}] 0 0"],
			["drop table t3", null],
			["insert into main.r(b) values(9)", "null 1 4"],
			["insert into \"r\" (\"b\") values (9)", "null 1 5"],
			["insert into [r]([b]) values (8.5)", "null 1 6"],
			["insert into R(B) values (8.5)", "null 1 7"],
			["select b, typeof(b) as t from r where rowid > 3", "[{b: true, t: 'integer'}, {b: true, t: 'integer'}, {b: true, t: 'integer'}, {b: true, t: 'integer'}] 0 0"],
			["create table ct(\"a b\" string, [c d] date, `e` boolean, 'f' number)", "null 0 0"],
			["insert into ct values(1, '2020-01-02', 2, '3')", "null 1 1"],
			["select * from ct", "[{a b: '1', c d: Date(2020-01-02 00:00:00), e: true, f: 3}] 0 0"],
			["insert into ct(\"a b\", e) values(2, 'x')", "null 1 2"],
			["update ct set \"a b\" = 4, [c d] = '2021-01-01', e = 0", "null 2 0"],
			["create table if not exists ct(a)", "null 0 0"],
			["create table if not exists ct2(a string)", "null 0 0"],
			["insert into ct2 values(1)", "null 1 1"],
			["select a from ct2", "[{a: '1'}] 0 0"],
			["drop table if exists ct2", null],
			["drop table if exists ct2", "null 0 0"],
			["create table c3(a string default 5, b boolean default 7, d date default '2020-01-02', n integer default '7')", "null 0 0"],
			["insert into c3 default values", "null 1 1"],
			["insert into c3(n) values(1)", "null 1 2"],
			["insert into c3 (a, n) select s, i from r where i = 3", "null 1 3"],
			["select a, n from c3 where n = 3", "[{a: 'text', n: 3}] 0 0"],
			["insert into c3(n) values((select max(n) from c3))", "null 1 4"],
			["insert into c3(n) values(-5)", "null 1 5"],
			["insert into c3(n) values(+5)", "null 1 6"],
			["insert into c3(n) values(n)", "SQLError 3115 2036 no such column: 'n' [n]"],
			["insert into c3(n) values('x' || 'y')", "SQLError 3132 could not convert text value to numeric value."]
		]);
	}

	public function test_column_names():Void
	{
		for (sql in [
			"create table p(a, b)", "insert into p values(1, 2)", "create table q(a, c)", "insert into q values(1, 3)",
			"create table [odd name]([a b], [c.d])", "insert into [odd name] values(5, 6)", "create view w as select a, b as bb from p"
		])
		{
			__run(connection, sql);
		}
		// The names if no style was set, which are those of the short style, then
		// those of the default and of the long style
		var cases:Array<Array<String>> = [
			["select a from p", "a", "a", "p_a"],
			["select A from p", "a", "A", "p_a"],
			["select p.a from p", "a", "p_a", "p_a"],
			["select P.A from p", "a", "P_A", "p_a"],
			["select p.a, q.a from p, q", "a", "p_a|q_a", "p_a|q_a"],
			["select * from p", "a|b", "a|b", "p_a|p_b"],
			["select * from p, q", "a|b|c", "a|b|c", "p_a|p_b|q_a|q_c"],
			["select p.* from p", "a|b", "a|b", "p_a|p_b"],
			["select x.a from p x", "a", "x_a", "p_a"],
			["select x.* from p as x", "a|b", "a|b", "x_a|x_b"],
			["select a as z from p", "z", "z", "z"],
			["select a z from p", "z", "z", "z"],
			["select \"a\" from p", "a", "\"a\"", "p_a"],
			["select [a] from p", "a", "[a]", "p_a"],
			["select p.\"a\" from p", "a", "p_\"a\"", "p_a"],
			["select a + 1 from p", "a + 1", "a + 1", "a + 1"],
			["select a+1 from p", "a+1", "a+1", "a+1"],
			["select count(*) from p", "count(*)", "count(*)", "count(*)"],
			["select max(a) from p", "max(a)", "max(a)", "max(a)"],
			["select 1", "1", "1", "1"],
			["select 'x'", "'x'", "'x'", "'x'"],
			["select 1.5", "1_5", "1_5", "1_5"],
			["select null", "null", "null", "null"],
			["select (a) from p", "a", "(a)", "p_a"],
			["select ( a ) from p", "a", "( a )", "p_a"],
			["select -a from p", "-a", "-a", "-a"],
			["select not a from p", "not a", "not a", "not a"],
			["select a, a from p", "a", "a", null],
			["select a, b as a from p", "a", "a", "a|p_a"],
			["select main.p.a from p", "a", "main_p_a", "p_a"],
			["select rowid from p", "rowid", "rowid", "p_rowid"],
			["select p.rowid from p", "rowid", "p_rowid", "p_rowid"],
			["select _rowid_ from p", "rowid", "_rowid_", "p_rowid"],
			["select * from (select a from p)", "a", "a", null],
			["select a from (select a from p) r", "a", "a", null],
			["select r.a from (select a from p) r", null, "r_a", "r_a"],
			["select * from w", "a|bb", "a|bb", "w_a|w_bb"],
			["select bb from w", "bb", "bb", null],
			["select w.bb from w", null, "w_bb", "w_bb"],
			["select * from [odd name]", "a b|c_d", "a b|c_d", "odd name_a b|odd name_c_d"],
			["select [a b] from [odd name]", "a b", "[a b]", "odd name_a b"],
			["select [c.d] from [odd name]", "c_d", "[c_d]", "odd name_c_d"],
			["select a from p union select a from q", "a", "a", "a"],
			["select a from p order by a", "a", "a", "p_a"],
			["select a from p limit 1", "a", "a", "p_a"],
			["select a from p union all select c from q order by 1", "a", "a", "a"],
			["select distinct a from p", "a", "a", "p_a"],
			["select all a from p", "a", "a", "p_a"],
			["select a, * from p", "a|b", "a|b", null],
			["select *, a from p", "a|b", "a|b", null],
			["select *, 1 + 1 from p", "1 + 1|a|b", "1 + 1|a|b", "1 + 1|p_a|p_b"],
			["select 1 + 1, *, 2 + 2 from p", "1 + 1|2 + 2|a|b", "1 + 1|2 + 2|a|b", "1 + 1|2 + 2|p_a|p_b"],
			["select case when a then 1 else 2 end from p", "case when a then 1 else 2 end", "case when a then 1 else 2 end", "case when a then 1 else 2 end"],
			["select cast(a as text) from p", "cast(a as text)", "cast(a as text)", "cast(a as text)"],
			["select (select b from p)", "(select b from p)", "(select b from p)", "(select b from p)"],
			["select exists(select 1)", "exists(select 1)", "exists(select 1)", "exists(select 1)"],
			["select a, count(*) from p group by a", "a|count(*)", "a|count(*)", "count(*)|p_a"],
			["select p.a, q.c from p join q on p.a = q.a", "a|c", "p_a|q_c", "p_a|q_c"],
			["select * from p join q using(a)", "a|b|c", "a|b|c", "p_a|p_b|q_c"],
			["select * from p natural join q", "a|b|c", "a|b|c", "p_a|p_b|q_c"],
			["select a . b from (select 1 as b) a", "b", "a _ b", null],
			["select upper('a')", "upper('a')", "upper('a')", "upper('a')"],
			["select a is null from p", "a is null", "a is null", "a is null"],
			["select a collate nocase from p", "a", "a collate nocase", null],
			["select a in (1) from p", "a in (1)", "a in (1)", "a in (1)"],
			["select 'it''s'", "'it''s'", "'it''s'", "'it''s'"],
			["select x'4100' is null", "x'4100' is null", "x'4100' is null", "x'4100' is null"],
			["select a isnull from p", "a isnull", "a isnull", "a isnull"],
			["select a notnull from p", "a notnull", "a notnull", "a notnull"],
			["select *, a as z, 1 + 1 from p", "1 + 1|a|b|z", "1 + 1|a|b|z", "1 + 1|p_a|p_b|z"],
			["select *, 2 + 2, b, a + 1 from p", "2 + 2|a|a + 1|b", "2 + 2|a|a + 1|b", null],
			["select *, P.A as c, P.B, 5 z from p", "a|b|c|z", "P_B|a|b|c|z", null],
			["select P.A, *, P.B from p", "a|b", "P_A|P_B|a|b", null],
			["select P.A, *, 3 + 3, *, P.B, 1 from p", "1|3 + 3|a|b", "1|3 + 3|P_A|P_B|a|b", null],
			["select distinct P.A from p", "a", "P_A", "p_a"],
			["select all P.A from p", "a", "P_A", "p_a"],
			["select P.A from p order by b", "a", "P_A", "p_a"],
			["select a from p group by a", "a", "a", "p_a"],
			["select count(*), a from p group by a having a = 1", "a|count(*)", "a|count(*)", "count(*)|p_a"],
			["select a + 1 [b c], 5 from p", "5|b c", "5|b c", "5|b c"],
			["select P.A \"x\" from p", "x", "x", "x"],
			["select P.A 'x' from p", "x", "x", "x"],
			["select case when a then 1 end from p", "case when a then 1 end", "case when a then 1 end", "case when a then 1 end"],
			["select P.A || 'x' from p", "P_A || 'x'", "P_A || 'x'", "P_A || 'x'"],
			["select a, a, a from p", "a", "a", null],
			["select a, b as a from p", "a", "a", "a|p_a"],
			["select P.B from p limit 1", "b", "P_B", "p_b"],
			["select P.B from p union select 5", null, "P_B", null],
			["select P.A in (1), exists(select 1 as date) from p", "P_A in (1)|exists(select 1 as date)", "P_A in (1)|exists(select 1 as date)", "P_A in (1)|exists(select 1 as date)"],
			["select x'0403''z' from p", "z", "z", "z"],
			["select X'0403' as q, P.A from p", "a|q", "P_A|q", "p_a|q"],
			["select P.A/* c */, P.B -- d\n from p", "a|b", "P_A|P_B", "p_a|p_b"]
		];
		for (place in 1...5)
		{
			switch (place)
			{
				case 2:
					connection.columnNameStyle = SQLColumnNameStyle.DEFAULT;
				case 3:
					connection.columnNameStyle = SQLColumnNameStyle.LONG;
				case 4:
					connection.columnNameStyle = SQLColumnNameStyle.SHORT;
				default:
			}
			for (row in cases)
			{
				var expected = row[place == 4 ? 1 : place];
				if (expected == null) continue;
				var names = Reflect.fields(__query(connection, row[0]).data[0]);
				names.sort(Reflect.compare);
				Assert.equals(expected, names.join("|"), row[0] + ", expected " + expected + " but it is " + names.join("|"));
			}
		}
	}

	private function __getBytes():ByteArray
	{
		var bytes = new ByteArray();
		bytes.writeByte(1);
		bytes.writeByte(0);
		bytes.writeByte(255);
		return bytes;
	}

	private function __create(sql:String):SQLStatement
	{
		var statement = new SQLStatement();
		statement.sqlConnection = connection;
		statement.text = sql;
		return statement;
	}
	#else
	public function test_unsupported():Void
	{
		Assert.isFalse(SQLConnection.isSupported);
		var statement = new SQLStatement();
		statement.text = "select 1";
		statement.sqlConnection = new SQLConnection();
		Assert.equals("IllegalOperationError Error #3104: A SQLConnection must be open to perform this operation.",
			__getError(function() statement.execute()));
		Assert.isNull(statement.getResult());
	}
	#end
}

@:keep private class Item
{
	public var number:Int;
	public var other:String;
	public var text(default, set):String;

	public function new()
	{
		other = "default";
	}

	private function set_text(value:String):String
	{
		return text = "set " + value;
	}
}

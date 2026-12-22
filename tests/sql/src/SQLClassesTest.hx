package;

#if (!flash || air)
import openfl.data.SQLCollationType;
import openfl.data.SQLColumnNameStyle;
import openfl.data.SQLColumnSchema;
import openfl.data.SQLIndexSchema;
import openfl.data.SQLMode;
import openfl.data.SQLResult;
import openfl.data.SQLSchema;
import openfl.data.SQLSchemaResult;
import openfl.data.SQLTableSchema;
import openfl.data.SQLTransactionLockType;
import openfl.data.SQLTriggerSchema;
import openfl.data.SQLViewSchema;
import openfl.errors.Error;
import openfl.errors.SQLError;
import openfl.errors.SQLErrorOperation;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.events.SQLErrorEvent;
import openfl.events.SQLEvent;
import openfl.events.SQLUpdateEvent;
import utest.Assert;
import utest.Test;

/**
	The classes of the SQL API that only hold values. The expected values are
	those of AIR 32, where these tests run too.
**/
class SQLClassesTest extends Test
{
	public function test_constants():Void
	{
		Assert.equals("binary noCase", join([cast SQLCollationType.BINARY, cast SQLCollationType.NO_CASE]));
		Assert.equals("default long short", join([cast SQLColumnNameStyle.DEFAULT, cast SQLColumnNameStyle.LONG, cast SQLColumnNameStyle.SHORT]));
		Assert.equals("create read update", join([cast SQLMode.CREATE, cast SQLMode.READ, cast SQLMode.UPDATE]));
		Assert.equals("deferred exclusive immediate", join([
			cast SQLTransactionLockType.DEFERRED,
			cast SQLTransactionLockType.EXCLUSIVE,
			cast SQLTransactionLockType.IMMEDIATE
		]));
		Assert.equals("analyze attach begin close commit compact deanalyze detach execute open reencrypt releaseSavepoint rollback rollbackToSavepoint "
			+ "schema setSavepoint", join([
				cast SQLErrorOperation.ANALYZE, cast SQLErrorOperation.ATTACH, cast SQLErrorOperation.BEGIN, cast SQLErrorOperation.CLOSE,
				cast SQLErrorOperation.COMMIT, cast SQLErrorOperation.COMPACT, cast SQLErrorOperation.DEANALYZE, cast SQLErrorOperation.DETACH,
				cast SQLErrorOperation.EXECUTE, cast SQLErrorOperation.OPEN, cast SQLErrorOperation.REENCRYPT, cast SQLErrorOperation.RELEASE_SAVEPOINT,
				cast SQLErrorOperation.ROLLBACK, cast SQLErrorOperation.ROLLBACK_TO_SAVEPOINT, cast SQLErrorOperation.SCHEMA,
				cast SQLErrorOperation.SET_SAVEPOINT
			]));
		Assert.equals("analyze attach begin cancel close commit compact deanalyze detach open reencrypt releaseSavepoint result rollback "
			+ "rollbackToSavepoint schema setSavepoint", join([
				SQLEvent.ANALYZE, SQLEvent.ATTACH, SQLEvent.BEGIN, SQLEvent.CANCEL, SQLEvent.CLOSE, SQLEvent.COMMIT, SQLEvent.COMPACT, SQLEvent.DEANALYZE,
				SQLEvent.DETACH, SQLEvent.OPEN, SQLEvent.REENCRYPT, SQLEvent.RELEASE_SAVEPOINT, SQLEvent.RESULT, SQLEvent.ROLLBACK,
				SQLEvent.ROLLBACK_TO_SAVEPOINT, SQLEvent.SCHEMA, SQLEvent.SET_SAVEPOINT
			]));
		Assert.equals("error", (SQLErrorEvent.ERROR : String));
		Assert.equals("delete insert update", join([SQLUpdateEvent.DELETE, SQLUpdateEvent.INSERT, SQLUpdateEvent.UPDATE]));
	}

	public function test_SQLError():Void
	{
		var error = new SQLError(SQLErrorOperation.OPEN);
		Assert.isTrue((error is Error));
		Assert.equals("open", (cast error.operation : String));
		Assert.equals("", error.message);
		Assert.equals("", error.details#if !flash () #end);
		Assert.equals(0, error.errorID);
		Assert.equals(-1, error.detailID);
		Assert.equals(0, error.detailArguments.length);
		Assert.equals("Error", error.name);
		Assert.equals("SQLError: '', details:'', operation:'open'", StringTools.trim(error.toString()));

		error = new SQLError(SQLErrorOperation.OPEN, null);
		Assert.equals("SQLError: '', details:'', operation:'open'", StringTools.trim(error.toString()));
		Assert.equals("", error.details#if !flash () #end);

		error = new SQLError(SQLErrorOperation.EXECUTE, "det", "msg", 5, 7, ["a", 1]);
		Assert.equals("execute", (cast error.operation : String));
		Assert.equals("msg", error.message);
		Assert.equals("det", error.details#if !flash () #end);
		Assert.equals(5, error.errorID);
		Assert.equals(7, error.detailID);
		Assert.equals(2, error.detailArguments.length);
		Assert.equals("a", error.detailArguments[0]);
		Assert.equals("SQLError: 'msg', details:'det', operation:'execute', detailID:'7'", error.toString());
	}

	public function test_SQLEvent():Void
	{
		var event = new SQLEvent(SQLEvent.OPEN);
		Assert.isTrue(StringTools.startsWith(event.toString(), "[Event type=\"open\" bubbles=false cancelable=false"));
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		event = new SQLEvent("x", true, true);
		var clone = event.clone();
		Assert.isTrue((clone is SQLEvent));
		Assert.isFalse(clone == event);
		Assert.isTrue(StringTools.startsWith(clone.toString(), "[Event type=\"x\" bubbles=true cancelable=true"));
	}

	public function test_SQLErrorEvent():Void
	{
		var event = new SQLErrorEvent(SQLErrorEvent.ERROR);
		Assert.isTrue((event is ErrorEvent));
		Assert.isNull(event.error);
		Assert.equals(0, event.errorID);
		Assert.equals("", event.text);
		Assert.equals("[SQLErrorEvent type=\"error\" bubbles=false cancelable=false error=null]", event.toString());

		var error = new SQLError(SQLErrorOperation.OPEN, "d", "m", 9, 10);
		event = new SQLErrorEvent(SQLErrorEvent.ERROR, true, true, error);
		Assert.equals(error, event.error);
		Assert.equals(9, event.errorID);
		Assert.equals("m", event.text);
		var text = "[SQLErrorEvent type=\"error\" bubbles=true cancelable=true error=SQLError: 'm', details:'d', operation:'open', detailID:'10']";
		Assert.equals(text, event.toString());
		var clone:Event = event.clone();
		Assert.isTrue((clone is SQLErrorEvent));
		Assert.equals(text, clone.toString());
		Assert.equals(error, (cast clone : SQLErrorEvent).error);
	}

	public function test_SQLUpdateEvent():Void
	{
		var event = new SQLUpdateEvent(SQLUpdateEvent.INSERT);
		Assert.isNull(event.table);
		Assert.isTrue(event.rowID == 0);
		Assert.isTrue(StringTools.startsWith(event.toString(), "[Event type=\"insert\" bubbles=false cancelable=false"));

		event = new SQLUpdateEvent(SQLUpdateEvent.DELETE, true, true, "tb", 5000000000.0);
		var clone:Event = event.clone();
		Assert.isTrue((clone is SQLUpdateEvent));
		Assert.isTrue(StringTools.startsWith(clone.toString(), "[Event type=\"delete\" bubbles=true cancelable=true"));
		Assert.equals("tb", (cast clone : SQLUpdateEvent).table);
		Assert.isTrue((cast clone : SQLUpdateEvent).rowID == 5000000000.0);
	}

	public function test_SQLResult():Void
	{
		var result = new SQLResult();
		Assert.isNull(result.data);
		Assert.isTrue(result.complete);
		Assert.isTrue(result.rowsAffected == 0);
		Assert.isTrue(result.lastInsertRowID == 0);

		var data:Array<Dynamic> = [1];
		result = new SQLResult(data, 4, false, 6);
		Assert.equals(1, result.data.length);
		Assert.equals(1, result.data[0]);
		Assert.isFalse(result.complete);
		Assert.isTrue(result.rowsAffected == 4);
		Assert.isTrue(result.lastInsertRowID == 6);
	}

	public function test_schemas():Void
	{
		var column = new SQLColumnSchema("a", true, false, true, "INT", SQLCollationType.NO_CASE);
		Assert.equals("a", column.name);
		Assert.isTrue(column.primaryKey);
		Assert.isFalse(column.allowNull);
		Assert.isTrue(column.autoIncrement);
		Assert.equals("INT", column.dataType);
		Assert.equals("noCase", (cast column.defaultCollationType : String));

		var table = new SQLTableSchema("d", "n", "s", [column]);
		Assert.equals("d n s", describe(table));
		Assert.equals(1, table.columns.length);
		Assert.equals(0, new SQLTableSchema("d", "n", "s", null).columns.length);
		var view = new SQLViewSchema("d", "n", "s", [column, column]);
		Assert.equals("d n s", describe(view));
		Assert.equals(2, view.columns.length);
		Assert.isTrue((view is SQLTableSchema));
		var index = new SQLIndexSchema("d", "n", "s", "t");
		Assert.equals("d n s", describe(index));
		Assert.equals("t", index.table);
		var trigger = new SQLTriggerSchema("d", "n", "s", "t");
		Assert.equals("d n s", describe(trigger));
		Assert.equals("t", trigger.table);
		Assert.equals("d n s", describe(new SQLSchema("d", "n", "s")));

		var result = new SQLSchemaResult([table], [view], [index], [trigger]);
		Assert.equals(table, result.tables[0]);
		Assert.equals(view, result.views[0]);
		Assert.equals(index, result.indices[0]);
		Assert.equals(trigger, result.triggers[0]);
		result = new SQLSchemaResult(null, null, null, null);
		Assert.equals(0, result.tables.length + result.views.length + result.indices.length + result.triggers.length);
	}

	private function describe(schema:SQLSchema):String
	{
		return join([schema.database, schema.name, schema.sql]);
	}

	private function join(texts:Array<String>):String
	{
		return texts.join(" ");
	}
}
#end

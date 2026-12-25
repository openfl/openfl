package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLTriggerSchema object describes one trigger of a database, as
	`SQLConnection.loadSchema()` read it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLTriggerSchema extends SQLSchema
{
	/**
		The name of the table that the trigger belongs to.
	**/
	public var table(default, null):String;

	/**
		Creates a SQLTriggerSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param database The name of the database that holds the trigger.
		@param name     The name of the trigger.
		@param sql      The SQL statement that created the trigger.
		@param table    The name of the table that the trigger belongs to.
	**/
	public function new(database:String, name:String, sql:String, table:String)
	{
		super(database, name, sql);

		this.table = table;
	}
}
#else
#if air
typedef SQLTriggerSchema = flash.data.SQLTriggerSchema;
#end
#end

package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLIndexSchema object describes one index of a database, as
	`SQLConnection.loadSchema()` read it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLIndexSchema extends SQLSchema
{
	/**
		The name of the table that the index is on.
	**/
	public var table(default, null):String;

	/**
		Creates a SQLIndexSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param database The name of the database that holds the index.
		@param name     The name of the index.
		@param sql      The SQL statement that created the index.
		@param table    The name of the table that the index is on.
	**/
	public function new(database:String, name:String, sql:String, table:String)
	{
		super(database, name, sql);

		this.table = table;
	}
}
#else
#if air
typedef SQLIndexSchema = flash.data.SQLIndexSchema;
#end
#end

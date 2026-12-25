package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLSchema class is the base class of the descriptions of the tables,
	views, indices and triggers of a database, which `SQLConnection.loadSchema()`
	reads and `SQLConnection.getSchemaResult()` returns.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLSchema
{
	/**
		The name of the database that holds the object: `main` for the one that
		the connection was opened with, `temp` for temporary objects, or the
		name given to `SQLConnection.attach()`.
	**/
	public var database(default, null):String;

	/**
		The name of the object.
	**/
	public var name(default, null):String;

	/**
		The text of the SQL statement that created the object.
	**/
	public var sql(default, null):String;

	/**
		Creates a SQLSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param database The name of the database that holds the object.
		@param name     The name of the object.
		@param sql      The SQL statement that created the object.
	**/
	public function new(database:String, name:String, sql:String)
	{
		this.database = database;
		this.name = name;
		this.sql = sql;
	}
}
#else
#if air
typedef SQLSchema = flash.data.SQLSchema;
#end
#end

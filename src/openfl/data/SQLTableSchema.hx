package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLTableSchema object describes one table of a database, as
	`SQLConnection.loadSchema()` read it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLTableSchema extends SQLSchema
{
	/**
		The columns of the table, in the order in which it was created. The
		array is empty if `SQLConnection.loadSchema()` was told not to read
		them.
	**/
	public var columns(default, null):Array<SQLColumnSchema>;

	/**
		Creates a SQLTableSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param database The name of the database that holds the table.
		@param name     The name of the table.
		@param sql      The SQL statement that created the table.
		@param columns  The columns of the table.
	**/
	public function new(database:String, name:String, sql:String, columns:Array<SQLColumnSchema>)
	{
		super(database, name, sql);

		this.columns = columns == null ? [] : columns;
	}
}
#else
#if air
typedef SQLTableSchema = flash.data.SQLTableSchema;
#end
#end

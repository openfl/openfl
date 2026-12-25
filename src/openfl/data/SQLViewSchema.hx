package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLViewSchema object describes one view of a database, as
	`SQLConnection.loadSchema()` read it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLViewSchema extends SQLTableSchema
{
	/**
		Creates a SQLViewSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param database The name of the database that holds the view.
		@param name     The name of the view.
		@param sql      The SQL statement that created the view.
		@param columns  The columns of the view.
	**/
	public function new(database:String, name:String, sql:String, columns:Array<SQLColumnSchema>)
	{
		super(database, name, sql, columns);
	}
}
#else
#if air
typedef SQLViewSchema = flash.data.SQLViewSchema;
#end
#end

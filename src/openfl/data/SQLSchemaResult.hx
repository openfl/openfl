package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLSchemaResult object holds what a call of `SQLConnection.loadSchema()`
	read. `SQLConnection.getSchemaResult()` returns it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLSchemaResult
{
	/**
		The indices that were asked for and found.
	**/
	public var indices(default, null):Array<SQLIndexSchema>;

	/**
		The tables that were asked for and found.
	**/
	public var tables(default, null):Array<SQLTableSchema>;

	/**
		The triggers that were asked for and found.
	**/
	public var triggers(default, null):Array<SQLTriggerSchema>;

	/**
		The views that were asked for and found.
	**/
	public var views(default, null):Array<SQLViewSchema>;

	/**
		Creates a SQLSchemaResult object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param tables   The tables of the result.
		@param views    The views of the result.
		@param indices  The indices of the result.
		@param triggers The triggers of the result.
	**/
	public function new(tables:Array<SQLTableSchema>, views:Array<SQLViewSchema>, indices:Array<SQLIndexSchema>, triggers:Array<SQLTriggerSchema>)
	{
		this.tables = tables == null ? [] : tables;
		this.views = views == null ? [] : views;
		this.indices = indices == null ? [] : indices;
		this.triggers = triggers == null ? [] : triggers;
	}
}
#else
#if air
typedef SQLSchemaResult = flash.data.SQLSchemaResult;
#end
#end

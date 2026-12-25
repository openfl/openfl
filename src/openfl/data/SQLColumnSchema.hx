package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLColumnSchema object describes one column of a table or view, in the
	`columns` property of a SQLTableSchema or SQLViewSchema object.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLColumnSchema
{
	/**
		Whether the column can hold `NULL`. It is `false` for a column declared
		`NOT NULL` and for one that is part of the primary key.
	**/
	public var allowNull(default, null):Bool;

	/**
		Whether the column is declared `AUTOINCREMENT`.
	**/
	public var autoIncrement(default, null):Bool;

	/**
		The type of the column, as it is written in the `CREATE TABLE`
		statement, or `null` for a column without a type and for the columns of
		a view.
	**/
	public var dataType(default, null):String;

	/**
		How the text in the column is compared: one of the constants of the
		SQLCollationType class.
	**/
	public var defaultCollationType(default, null):SQLCollationType;

	/**
		The name of the column.
	**/
	public var name(default, null):String;

	/**
		Whether the column is the primary key of its table, or part of it.
	**/
	public var primaryKey(default, null):Bool;

	/**
		Creates a SQLColumnSchema object. An application has no need to: the
		objects are created by `SQLConnection.loadSchema()`.

		@param name                 The name of the column.
		@param primaryKey           Whether the column is part of the primary
									key.
		@param allowNull            Whether the column can hold `NULL`.
		@param autoIncrement        Whether the column is declared
									`AUTOINCREMENT`.
		@param dataType             The type of the column.
		@param defaultCollationType How the text in the column is compared.
	**/
	public function new(name:String, primaryKey:Bool, allowNull:Bool, autoIncrement:Bool, dataType:String, defaultCollationType:SQLCollationType)
	{
		this.name = name;
		this.primaryKey = primaryKey;
		this.allowNull = allowNull;
		this.autoIncrement = autoIncrement;
		this.dataType = dataType;
		this.defaultCollationType = defaultCollationType;
	}
}
#else
#if air
typedef SQLColumnSchema = flash.data.SQLColumnSchema;
#end
#end

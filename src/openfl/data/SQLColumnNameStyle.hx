package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLColumnNameStyle class defines the constants for the values of the
	`SQLConnection.columnNameStyle` property. They say how the columns of a
	`SELECT` statement are named in its results. A column with an alias (`AS`)
	takes the alias in every style.

	A dot in a name becomes an underscore, so that the name can be a property of
	an object.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SQLColumnNameStyle(String) from String to String
{
	/**
		A column is named as it is written in the statement: `SELECT name, p.id
		FROM people p` gives `name` and `p_id`. The columns of `*` take the name they
		have in their table. Until the `columnNameStyle` property is set, a column
		that is written with its table's name takes the short name.
	**/
	public var DEFAULT = "default";

	/**
		A column is named with its table's name, an underscore and its own name:
		`people_name`. A column that is not read from a table, such as an
		expression, is named as it is written.
	**/
	public var LONG = "long";

	/**
		A column is named with its own name alone, `name`, even when several tables
		of the statement have a column with that name; the last of them is then the
		one in the result.
	**/
	public var SHORT = "short";
}
#else
#if air
typedef SQLColumnNameStyle = flash.data.SQLColumnNameStyle;
#end
#end

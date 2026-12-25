package openfl.data;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The SQLCollationType class defines the constants for the values of the
	`defaultCollationType` property of a SQLColumnSchema object and of the
	matching parameter of the SQLColumnSchema constructor. A collation says how
	the text in a column is compared and sorted.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SQLCollationType(String) from String to String
{
	/**
		The column uses the `BINARY` collation: SQLite compares the text byte by
		byte, whatever its encoding.
	**/
	public var BINARY = "binary";

	/**
		The column uses the `NOCASE` collation: like `BINARY`, but the 26 upper case
		letters of the Latin alphabet are treated as their lower case ones.
	**/
	public var NO_CASE = "noCase";
}
#else
#if air
typedef SQLCollationType = flash.data.SQLCollationType;
#end
#end

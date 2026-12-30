package openfl.data._internal;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	What the declared type of a column means. AIR's SQLite knows types that
	the usual one does not, such as `Boolean`, `Date` and `XML`: it converts what
	is stored in such a column, and what is read from it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SQLAffinity
{
	public static inline var BOOLEAN:Int = 0;
	public static inline var BYTE_ARRAY:Int = 1;
	public static inline var DATE:Int = 2;
	public static inline var INTEGER:Int = 3;
	public static inline var NONE:Int = 4;
	public static inline var NUMERIC:Int = 5;
	public static inline var REAL:Int = 6;
	public static inline var TEXT:Int = 7;
	public static inline var XML:Int = 8;
	public static inline var XML_LIST:Int = 9;

	/**
		The length of what `getSuffix()` adds to a type.
	**/
	public static inline var SUFFIX_LENGTH:Int = 6;

	/**
		The affinity that AIR gives a column with the type. SQLite's own rule
		looks for parts of names, such as `CHAR`, anywhere in the type; AIR adds
		parts of its own.
	**/
	public static function fromType(type:String):Int
	{
		if (type == "") return NONE;
		type = type.toLowerCase();
		var affinity = NUMERIC;
		for (i in 0...type.length)
		{
			if (type.substr(i, 3) == "int") return INTEGER;
			if (type.substr(i, 3) == "xml") affinity = type.charAt(i + 3) == "l" ? XML_LIST : XML;
			switch (type.substr(i, 4))
			{
				case "char", "clob", "text", "stri":
					affinity = TEXT;
				case "none", "obje":
					affinity = NONE;
				case "byte":
					affinity = BYTE_ARRAY;
				case "blob":
					if (affinity == NUMERIC || affinity == REAL) affinity = NONE;
				case "real", "floa", "doub":
					if (affinity == NUMERIC) affinity = REAL;
				case "bool":
					if (affinity == NUMERIC) affinity = BOOLEAN;
				case "date":
					if (affinity == NUMERIC) affinity = DATE;
				default:
			}
		}
		return affinity;
	}

	/**
		What to add to the type of a new column, so that SQLite too stores the
		column's values the way AIR does. AIR takes the whole for the same type.
	**/
	public static function getSuffix(type:String):String
	{
		if (type == "") return "";
		var suffix = switch (fromType(type))
		{
			case TEXT: "  TEXT";
			case NONE, BYTE_ARRAY, XML, XML_LIST: "  BLOB";
			default: return "";
		}
		type = type.toLowerCase();
		for (part in (suffix == "  TEXT" ? ["char", "clob", "text"] : ["char", "clob", "text", "blob"]))
		{
			if (type.indexOf(part) != -1) return "";
		}
		return suffix;
	}

	/**
		The type without what `getSuffix()` added to it: at its end, or before
		the length that ends it.
	**/
	public static function removeSuffix(type:String):String
	{
		for (end in [type.length, type.lastIndexOf("(")])
		{
			var start = end - SUFFIX_LENGTH;
			if (start <= 0) continue;
			var original = type.substring(0, start) + type.substr(end);
			if (getSuffix(original) == type.substring(start, end)) return original;
		}
		return type;
	}
}
#end

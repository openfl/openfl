package openfl.text.engine;

#if !flash
#if !openfljs
/**
	The FontWeight class is an enumeration of constant values used with
	`FontDescription.fontWeight` and `StageText.fontWeight` to set text to bold
	or normal.

	@see `openfl.text.StageText.fontWeight`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract FontWeight(Null<Int>)
{
	/**
		Used to indicate bold font weight.
	**/
	public var BOLD = 0;

	/**
		Used to indicate normal font weight.
	**/
	public var NORMAL = 1;

	@:from private static function fromString(value:String):FontWeight
	{
		return switch (value)
		{
			case "bold": BOLD;
			case "normal": NORMAL;
			case null: null;
			// so that a word of no meaning is refused as one, and not as a missing value
			default: cast -1;
		}
	}

	@:to private function toString():String
	{
		// in HashLink, a switch takes null for the first constant
		if (this == null) return null;
		return switch (cast this : FontWeight)
		{
			case FontWeight.BOLD: "bold";
			case FontWeight.NORMAL: "normal";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract FontWeight(String) from String to String
{
	public var BOLD = "bold";
	public var NORMAL = "normal";
}
#end
#else
typedef FontWeight = flash.text.engine.FontWeight;
#end

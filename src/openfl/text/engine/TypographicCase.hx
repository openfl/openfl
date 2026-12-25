package openfl.text.engine;

#if !flash
/**
	The TypographicCase class is an enumeration of constant values for the
	`typographicCase` property of the ElementFormat class.

	@see `openfl.text.engine.ElementFormat.typographicCase`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TypographicCase(String) from String to String
{
	/**
		Uses the glyphs that the font has for text in capitals.
	**/
	public var CAPS = "caps";

	/**
		Shows lowercase letters as small capitals, and leaves uppercase letters as they are.
	**/
	public var CAPS_AND_SMALL_CAPS = "capsAndSmallCaps";

	/**
		Leaves the case as it is.
	**/
	public var DEFAULT = "default";

	/**
		Shows all letters in lowercase.
	**/
	public var LOWERCASE = "lowercase";

	/**
		Shows all letters as small capitals.
	**/
	public var SMALL_CAPS = "smallCaps";

	/**
		Uses the glyphs that the font has for titles.
	**/
	public var TITLE = "title";

	/**
		Shows all letters in uppercase.
	**/
	public var UPPERCASE = "uppercase";
}
#else
typedef TypographicCase = flash.text.engine.TypographicCase;
#end

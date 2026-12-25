package openfl.text.engine;

#if !flash
/**
	The LigatureLevel class is an enumeration of constant values for the `ligatureLevel`
	property of the ElementFormat class. A ligature is one glyph for two or more letters,
	such as "fi".

	@see `openfl.text.engine.ElementFormat.ligatureLevel`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract LigatureLevel(String) from String to String
{
	/**
		Uses the common ligatures of the font. This is the default.
	**/
	public var COMMON = "common";

	/**
		Uses the common, uncommon and historical ligatures of the font.
	**/
	public var EXOTIC = "exotic";

	/**
		Uses only the ligatures that a script cannot do without.
	**/
	public var MINIMUM = "minimum";

	/**
		Uses no ligatures.
	**/
	public var NONE = "none";

	/**
		Uses the common and the uncommon ligatures of the font.
	**/
	public var UNCOMMON = "uncommon";
}
#else
typedef LigatureLevel = flash.text.engine.LigatureLevel;
#end

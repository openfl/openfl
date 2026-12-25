package openfl.text.engine;

#if !flash
/**
	The Kerning class is an enumeration of constant values for the `kerning` property of
	the ElementFormat class. Kerning brings certain pairs of letters, such as "A" and "V",
	closer together or further apart.

	@see `openfl.text.engine.ElementFormat.kerning`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract Kerning(String) from String to String
{
	/**
		Kerning is on, except between Chinese, Japanese and Korean characters.
	**/
	public var AUTO = "auto";

	/**
		Kerning is off.
	**/
	public var OFF = "off";

	/**
		Kerning is on. This is the default.
	**/
	public var ON = "on";
}
#else
typedef Kerning = flash.text.engine.Kerning;
#end

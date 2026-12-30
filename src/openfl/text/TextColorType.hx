package openfl.text;

#if !flash
/**
	The TextColorType class provides the values of the `colorType` parameter
	of the `setAdvancedAntiAliasingTable()` method of the TextRenderer class.

	@see `openfl.text.TextRenderer.setAdvancedAntiAliasingTable()`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextColorType(String) from String to String
{
	/**
		The text is dark, on a light background.
	**/
	public var DARK_COLOR = "dark";

	/**
		The text is light, on a dark background.
	**/
	public var LIGHT_COLOR = "light";
}
#else
typedef TextColorType = flash.text.TextColorType;
#end

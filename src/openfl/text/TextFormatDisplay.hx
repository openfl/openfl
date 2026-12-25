package openfl.text;

#if !flash
/**
	The TextFormatDisplay class provides the values of the `display` property
	of the TextFormat class.

	@see `openfl.text.TextFormat.display`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextFormatDisplay(String) from String to String
{
	/**
		The element is displayed as a block, on lines of its own.
	**/
	public var BLOCK = "block";

	/**
		The element is displayed within the line of the text around it.
	**/
	public var INLINE = "inline";
}
#else
typedef TextFormatDisplay = flash.text.TextFormatDisplay;
#end

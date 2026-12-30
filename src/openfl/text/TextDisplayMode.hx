package openfl.text;

#if !flash
/**
	The TextDisplayMode class provides the values of the `displayMode` property
	of the TextRenderer class.

	@see `openfl.text.TextRenderer.displayMode`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextDisplayMode(String) from String to String
{
	/**
		Smooths text for a cathode ray tube, with shades of its own color.
	**/
	public var CRT = "crt";

	/**
		Leaves the way text is smoothed to the player.
	**/
	public var DEFAULT = "default";

	/**
		Smooths text for a liquid crystal display, with the red, green and blue
		parts of a pixel.
	**/
	public var LCD = "lcd";
}
#else
typedef TextDisplayMode = flash.text.TextDisplayMode;
#end

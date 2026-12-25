package openfl.text.engine;

#if !flash
/**
	The CFFHinting class defines values for the `cffHinting` property of the
	FontDescription class. Hinting fits the stems of glyphs to the pixels.

	@see `openfl.text.engine.FontDescription.cffHinting`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract CFFHinting(String) from String to String
{
	/**
		Fits strong horizontal stems to the pixel grid, as is usual for reading text. This
		is the default.
	**/
	public var HORIZONTAL_STEM = "horizontalStem";

	/**
		Fits no stems. The glyphs keep their exact shape, which suits large and animated
		text.
	**/
	public var NONE = "none";
}
#else
typedef CFFHinting = flash.text.engine.CFFHinting;
#end

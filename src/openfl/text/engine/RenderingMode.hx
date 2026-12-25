package openfl.text.engine;

#if !flash
/**
	The RenderingMode class defines values for the `renderingMode` property of the
	FontDescription class.

	@see `openfl.text.engine.FontDescription.renderingMode`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract RenderingMode(String) from String to String
{
	/**
		Draws the glyphs with the Compact Font Format rasterizer, which makes small text
		easier to read. This is the default.
	**/
	public var CFF = "cff";

	/**
		Draws the glyphs as other shapes are drawn.
	**/
	public var NORMAL = "normal";
}
#else
typedef RenderingMode = flash.text.engine.RenderingMode;
#end

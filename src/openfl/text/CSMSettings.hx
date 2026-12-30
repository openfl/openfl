package openfl.text;

#if !flash
/**
	The CSMSettings class holds how text of one size is drawn with advanced
	anti-aliasing (continuous stroke modulation). An Array of these objects is a
	table for the `setAdvancedAntiAliasingTable()` method of the TextRenderer
	class.

	OpenFL keeps the values, but does not use them: they do not change how text
	is drawn.

	@see `openfl.text.TextRenderer.setAdvancedAntiAliasingTable()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CSMSettings
{
	/**
		The size of the text that the settings are for, in pixels.
	**/
	public var fontSize:Float;

	/**
		The distance from the outline of a glyph from which on a point within it
		has the full color. It is usually above 0.
	**/
	public var insideCutoff:Float;

	/**
		The distance from the outline of a glyph from which on a point outside of
		it has no color. It is usually below 0.
	**/
	public var outsideCutoff:Float;

	/**
		Creates a CSMSettings object. Any values are accepted.

		@param fontSize      The size of the text that the settings are for, in
							 pixels.
		@param insideCutoff  The distance from the outline of a glyph from which
							 on a point within it has the full color.
		@param outsideCutoff The distance from the outline of a glyph from which
							 on a point outside of it has no color.
	**/
	public function new(fontSize:Float, insideCutoff:Float, outsideCutoff:Float)
	{
		this.fontSize = fontSize;
		this.insideCutoff = insideCutoff;
		this.outsideCutoff = outsideCutoff;
	}
}
#else
typedef CSMSettings = flash.text.CSMSettings;
#end

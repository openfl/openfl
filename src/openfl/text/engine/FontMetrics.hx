package openfl.text.engine;

#if !flash
import openfl.geom.Rectangle;

/**
	The FontMetrics class holds the measures of a font at one size, as
	`ElementFormat.getFontMetrics()` gives them. Offsets are from the roman baseline, and
	those above it are negative.

	@see `openfl.text.engine.ElementFormat.getFontMetrics()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class FontMetrics
{
	/**
		The em box of the font, relative to the roman baseline: its `top` is where the ascent
		ends and its `bottom` where the descent ends.
	**/
	public var emBox:Rectangle;

	/**
		The gap that the font suggests between two lines, in pixels.
	**/
	public var lineGap:Float;

	/**
		Where the font suggests a strikethrough, in pixels from the baseline.
	**/
	public var strikethroughOffset:Float;

	/**
		How thick the font suggests a strikethrough, in pixels.
	**/
	public var strikethroughThickness:Float;

	/**
		How far below the baseline the font suggests subscripts, as a part of the font size.
	**/
	public var subscriptOffset:Float;

	/**
		The size that the font suggests for subscripts, as a part of the font size.
	**/
	public var subscriptScale:Float;

	/**
		Where the font suggests superscripts, as a part of the font size. It is negative, since
		they stand above the baseline.
	**/
	public var superscriptOffset:Float;

	/**
		The size that the font suggests for superscripts, as a part of the font size.
	**/
	public var superscriptScale:Float;

	/**
		Where the font suggests an underline, in pixels from the baseline.
	**/
	public var underlineOffset:Float;

	/**
		How thick the font suggests an underline, in pixels.
	**/
	public var underlineThickness:Float;

	/**
		Creates a new FontMetrics object. Programs get one from
		`ElementFormat.getFontMetrics()`.

		@param emBox                  The em box of the font.
		@param strikethroughOffset    Where a strikethrough is.
		@param strikethroughThickness How thick a strikethrough is.
		@param underlineOffset        Where an underline is.
		@param underlineThickness     How thick an underline is.
		@param subscriptOffset        How far below the baseline subscripts are.
		@param subscriptScale         How large subscripts are.
		@param superscriptOffset      Where superscripts are.
		@param superscriptScale       How large superscripts are.
		@param lineGap                The gap between two lines.
	**/
	public function new(emBox:Rectangle, strikethroughOffset:Float, strikethroughThickness:Float, underlineOffset:Float, underlineThickness:Float,
			subscriptOffset:Float, subscriptScale:Float, superscriptOffset:Float, superscriptScale:Float, lineGap:Float = 0.0)
	{
		this.emBox = emBox;
		this.strikethroughOffset = strikethroughOffset;
		this.strikethroughThickness = strikethroughThickness;
		this.underlineOffset = underlineOffset;
		this.underlineThickness = underlineThickness;
		this.subscriptOffset = subscriptOffset;
		this.subscriptScale = subscriptScale;
		this.superscriptOffset = superscriptOffset;
		this.superscriptScale = superscriptScale;
		this.lineGap = lineGap;
	}
}
#else
typedef FontMetrics = flash.text.engine.FontMetrics;
#end

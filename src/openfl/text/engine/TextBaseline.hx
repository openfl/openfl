package openfl.text.engine;

#if !flash
/**
	The TextBaseline class is an enumeration of constant values for the baselines of a
	font. They are used by the `dominantBaseline` and `alignmentBaseline` properties of the
	ElementFormat class, the `baselineZero` property of the TextBlock class and the
	`getBaselinePosition()` method of the TextLine class.

	@see `openfl.text.engine.ElementFormat.dominantBaseline`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextBaseline(String) from String to String
{
	/**
		The top of the ascent of the font.
	**/
	public var ASCENT = "ascent";

	/**
		The bottom of the descent of the font.
	**/
	public var DESCENT = "descent";

	/**
		The bottom of the ideographic em box.
	**/
	public var IDEOGRAPHIC_BOTTOM = "ideographicBottom";

	/**
		The middle of the ideographic em box.
	**/
	public var IDEOGRAPHIC_CENTER = "ideographicCenter";

	/**
		The top of the ideographic em box.
	**/
	public var IDEOGRAPHIC_TOP = "ideographicTop";

	/**
		The roman baseline, on which most Latin letters stand.
	**/
	public var ROMAN = "roman";

	/**
		The dominant baseline of the same element. Only `ElementFormat.alignmentBaseline`
		accepts this value.
	**/
	public var USE_DOMINANT_BASELINE = "useDominantBaseline";
}
#else
typedef TextBaseline = flash.text.engine.TextBaseline;
#end

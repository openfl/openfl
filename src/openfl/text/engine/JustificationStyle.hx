package openfl.text.engine;

#if !flash
/**
	The JustificationStyle class is an enumeration of constant values for the
	`justificationStyle` property of the EastAsianJustifier class. It says what happens to
	a character that Kinsoku rules do not allow to start a line.

	@see `openfl.text.engine.EastAsianJustifier.justificationStyle`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract JustificationStyle(String) from String to String
{
	/**
		Makes the line longer or shorter, whichever changes it less.
	**/
	public var PRIORITIZE_LEAST_ADJUSTMENT = "prioritizeLeastAdjustment";

	/**
		Makes the line shorter to take in a character that may not start the next line, and
		longer if that does not work. This is the default.
	**/
	public var PUSH_IN_KINSOKU = "pushInKinsoku";

	/**
		Only ever makes the line longer.
	**/
	public var PUSH_OUT_ONLY = "pushOutOnly";
}
#else
typedef JustificationStyle = flash.text.engine.JustificationStyle;
#end

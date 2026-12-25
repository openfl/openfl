package openfl.text.engine;

#if !flash
/**
	The LineJustification class is an enumeration of constant values for the
	`lineJustification` property of the TextJustifier class. It says which lines of a text
	block are made to fill the width they are created with.

	@see `openfl.text.engine.TextJustifier.lineJustification`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract LineJustification(String) from String to String
{
	/**
		Justifies all lines except the last one of the text block.
	**/
	public var ALL_BUT_LAST = "allButLast";

	/**
		Justifies all lines except the last one and those that end with a mandatory break,
		such as a line separator.
	**/
	public var ALL_BUT_MANDATORY_BREAK = "allButMandatoryBreak";

	/**
		Justifies all lines, the last one too.
	**/
	public var ALL_INCLUDING_LAST = "allIncludingLast";

	/**
		Justifies no line.
	**/
	public var UNJUSTIFIED = "unjustified";
}
#else
typedef LineJustification = flash.text.engine.LineJustification;
#end

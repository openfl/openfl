package openfl.text.engine;

#if !flash
/**
	The TextLineCreationResult class is an enumeration of constant values for the
	`textLineCreationResult` property of the TextBlock class. It says how the last attempt
	to create a line ended.

	@see `openfl.text.engine.TextBlock.textLineCreationResult`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextLineCreationResult(String) from String to String
{
	/**
		No line was created, since all of the text has its lines.
	**/
	public var COMPLETE = "complete";

	/**
		A line was created that ends inside a word, since the word is wider than the line.
	**/
	public var EMERGENCY = "emergency";

	/**
		No line was created, since nothing fits into the width that was given.
	**/
	public var INSUFFICIENT_WIDTH = "insufficientWidth";

	/**
		A line was created.
	**/
	public var SUCCESS = "success";
}
#else
typedef TextLineCreationResult = flash.text.engine.TextLineCreationResult;
#end

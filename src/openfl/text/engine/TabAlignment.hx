package openfl.text.engine;

#if !flash
/**
	The TabAlignment class is an enumeration of constant values for the `alignment`
	property of the TabStop class. It says how the text after a tab stands at the tab
	stop.

	@see `openfl.text.engine.TabStop.alignment`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TabAlignment(String) from String to String
{
	/**
		The middle of the text is at the tab stop.
	**/
	public var CENTER = "center";

	/**
		The alignment token in the text is at the tab stop, such as the point of a decimal
		number.
	**/
	public var DECIMAL = "decimal";

	/**
		The end of the text is at the tab stop.
	**/
	public var END = "end";

	/**
		The start of the text is at the tab stop. This is the default.
	**/
	public var START = "start";
}
#else
typedef TabAlignment = flash.text.engine.TabAlignment;
#end

package openfl.text.engine;

#if !flash
/**
	The DigitWidth class is an enumeration of constant values for the `digitWidth`
	property of the ElementFormat class.

	@see `openfl.text.engine.ElementFormat.digitWidth`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract DigitWidth(String) from String to String
{
	/**
		Uses the digits that the font has by default.
	**/
	public var DEFAULT = "default";

	/**
		Uses proportional digits, each as wide as its shape needs, which suits running text.
	**/
	public var PROPORTIONAL = "proportional";

	/**
		Uses tabular digits, all of the same width, so that numbers line up in columns.
	**/
	public var TABULAR = "tabular";
}
#else
typedef DigitWidth = flash.text.engine.DigitWidth;
#end

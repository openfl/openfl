package openfl.text.engine;

#if !flash
/**
	The DigitCase class is an enumeration of constant values for the `digitCase`
	property of the ElementFormat class.

	@see `openfl.text.engine.ElementFormat.digitCase`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract DigitCase(String) from String to String
{
	/**
		Uses the digits that the font has by default.
	**/
	public var DEFAULT = "default";

	/**
		Uses lining digits: all of the same height, on the baseline.
	**/
	public var LINING = "lining";

	/**
		Uses old style digits, some of which rise above or fall below the others, as
		lowercase letters do.
	**/
	public var OLD_STYLE = "oldStyle";
}
#else
typedef DigitCase = flash.text.engine.DigitCase;
#end

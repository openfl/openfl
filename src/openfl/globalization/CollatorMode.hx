package openfl.globalization;

#if !flash
/**
	The CollatorMode class enumerates constants for the settings that a
	Collator object starts with. They are the values of the `initialMode`
	parameter of the Collator constructor.

	@see `openfl.globalization.Collator`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract CollatorMode(String) from String to String
{
	/**
		Starts a Collator object with settings for finding strings that match:
		differences of case, character width, diacritics, kana type and symbols
		are ignored.
	**/
	public var MATCHING = "matching";

	/**
		Starts a Collator object with settings for sorting strings: no
		difference is ignored.
	**/
	public var SORTING = "sorting";
}
#else
typedef CollatorMode = flash.globalization.CollatorMode;
#end

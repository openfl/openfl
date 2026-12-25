package openfl.system;

#if !flash
/**
	The IMEConversionMode class provides the values of the `conversionMode`
	property of the IME class.

	@see `openfl.system.IME.conversionMode`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract IMEConversionMode(String) from String to String
{
	/**
		The IME gives letters and numbers of full width.
	**/
	public var ALPHANUMERIC_FULL = "ALPHANUMERIC_FULL";

	/**
		The IME gives letters and numbers of half width.
	**/
	public var ALPHANUMERIC_HALF = "ALPHANUMERIC_HALF";

	/**
		The IME gives Chinese characters.
	**/
	public var CHINESE = "CHINESE";

	/**
		The IME gives Japanese hiragana.
	**/
	public var JAPANESE_HIRAGANA = "JAPANESE_HIRAGANA";

	/**
		The IME gives Japanese katakana of full width.
	**/
	public var JAPANESE_KATAKANA_FULL = "JAPANESE_KATAKANA_FULL";

	/**
		The IME gives Japanese katakana of half width.
	**/
	public var JAPANESE_KATAKANA_HALF = "JAPANESE_KATAKANA_HALF";

	/**
		The IME gives Korean characters.
	**/
	public var KOREAN = "KOREAN";

	/**
		The mode is not known. `IME.conversionMode` can return this value, but
		cannot be set to it.
	**/
	public var UNKNOWN = "UNKNOWN";
}
#else
typedef IMEConversionMode = flash.system.IMEConversionMode;
#end

package openfl.globalization;

#if !flash
/**
	The NationalDigitsType class enumerates constants for the digit sets that
	the NumberFormatter and CurrencyFormatter classes can write numbers with.
	The value of each constant is the Unicode code point of the set's zero.

	@see `openfl.globalization.NumberFormatter`
	@see `openfl.globalization.CurrencyFormatter`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NationalDigitsType(UInt) from UInt to UInt from Int to Int
{
	/**
		The Unicode code point of the zero of the Arabic-Indic digits.
	**/
	public var ARABIC_INDIC = 0x0660;

	/**
		The Unicode code point of the zero of the Balinese digits.
	**/
	public var BALINESE = 0x1B50;

	/**
		The Unicode code point of the zero of the Bengali digits.
	**/
	public var BENGALI = 0x09E6;

	/**
		The Unicode code point of the zero of the Cham digits.
	**/
	public var CHAM = 0xAA50;

	/**
		The Unicode code point of the zero of the Devanagari digits.
	**/
	public var DEVANAGARI = 0x0966;

	/**
		The Unicode code point of the zero of the Latin-1 (European) digits.
	**/
	public var EUROPEAN = 0x0030;

	/**
		The Unicode code point of the zero of the Extended Arabic-Indic digits.
	**/
	public var EXTENDED_ARABIC_INDIC = 0x06F0;

	/**
		The Unicode code point of the zero of the full width digits.
	**/
	public var FULL_WIDTH = 0xFF10;

	/**
		The Unicode code point of the zero of the Gujarati digits.
	**/
	public var GUJARATI = 0x0AE6;

	/**
		The Unicode code point of the zero of the Gurmukhi digits.
	**/
	public var GURMUKHI = 0x0A66;

	/**
		The Unicode code point of the zero of the Kannada digits.
	**/
	public var KANNADA = 0x0CE6;

	/**
		The Unicode code point of the zero of the Kayah Li digits.
	**/
	public var KAYAH_LI = 0xA900;

	/**
		The Unicode code point of the zero of the Khmer digits.
	**/
	public var KHMER = 0x17E0;

	/**
		The Unicode code point of the zero of the Lao digits.
	**/
	public var LAO = 0x0ED0;

	/**
		The Unicode code point of the zero of the Lepcha digits.
	**/
	public var LEPCHA = 0x1C40;

	/**
		The Unicode code point of the zero of the Limbu digits.
	**/
	public var LIMBU = 0x1946;

	/**
		The Unicode code point of the zero of the Malayalam digits.
	**/
	public var MALAYALAM = 0x0D66;

	/**
		The Unicode code point of the zero of the Mongolian digits.
	**/
	public var MONGOLIAN = 0x1810;

	/**
		The Unicode code point of the zero of the Myanmar digits.
	**/
	public var MYANMAR = 0x1040;

	/**
		The Unicode code point of the zero of the Myanmar Shan digits.
	**/
	public var MYANMAR_SHAN = 0x1090;

	/**
		The Unicode code point of the zero of the New Tai Lue digits.
	**/
	public var NEW_TAI_LUE = 0x19D0;

	/**
		The Unicode code point of the zero of the N'Ko digits.
	**/
	public var NKO = 0x07C0;

	/**
		The Unicode code point of the zero of the Ol Chiki digits.
	**/
	public var OL_CHIKI = 0x1C50;

	/**
		The Unicode code point of the zero of the Oriya digits.
	**/
	public var ORIYA = 0x0B66;

	/**
		The Unicode code point of the zero of the Osmanya digits.
	**/
	public var OSMANYA = 0x104A0;

	/**
		The Unicode code point of the zero of the Saurashtra digits.
	**/
	public var SAURASHTRA = 0xA8D0;

	/**
		The Unicode code point of the zero of the Sundanese digits.
	**/
	public var SUNDANESE = 0x1BB0;

	/**
		The Unicode code point of the zero of the Tamil digits.
	**/
	public var TAMIL = 0x0BE6;

	/**
		The Unicode code point of the zero of the Telugu digits.
	**/
	public var TELUGU = 0x0C66;

	/**
		The Unicode code point of the zero of the Thai digits.
	**/
	public var THAI = 0x0E50;

	/**
		The Unicode code point of the zero of the Tibetan digits.
	**/
	public var TIBETAN = 0x0F20;

	/**
		The Unicode code point of the zero of the Vai digits.
	**/
	public var VAI = 0xA620;
}
#else
typedef NationalDigitsType = flash.globalization.NationalDigitsType;
#end

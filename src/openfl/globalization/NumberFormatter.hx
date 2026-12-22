package openfl.globalization;

#if !flash
import openfl.globalization._internal.LocaleChoice;
import openfl.globalization._internal.LocaleData;
import openfl.globalization._internal.NumberParser;
import openfl.globalization._internal.NumberText;
import openfl.Vector;

/**
	The NumberFormatter class writes numbers as the people of a locale write them,
	and reads numbers written so.

	A web browser says itself how a locale writes numbers. On other targets
	OpenFL has data for the locales that Adobe AIR knows on Windows. The result
	for a locale can differ a little between the two.

	@see `openfl.globalization.CurrencyFormatter`
	@see `openfl.globalization.LocaleID`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class NumberFormatter
{
	/**
		The name of the locale whose conventions this formatter uses.

		It can be another one than `requestedLocaleIDName`. The user's default
		locale is used if the requested name is `LocaleID.DEFAULT`, and if there
		is no data for the requested locale. `lastOperationStatus` tells after
		the constructor which was the case.
	**/
	public var actualLocaleIDName(get, never):String;

	/**
		The text between the whole and the fractional digits, 1 to 3
		characters long. The locale sets its initial value.

		Any other length makes `lastOperationStatus`
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` and changes nothing.

		@throws TypeError If the value is `null`.
	**/
	public var decimalSeparator(get, set):String;

	/**
		The digits that numbers are written with, as the code point of the
		zero of the set. The constants of the NationalDigitsType class are the
		sets there are. The locale sets the initial value.

		The digits of all these sets are read by the methods that parse,
		whatever this property is.
	**/
	public var digitsType(get, set):NationalDigitsType;

	/**
		The largest number of digits after the decimal separator. A number
		with more is rounded, and one with fewer is filled up with zeros if
		`trailingZeros` is `true`. The locale sets the initial value.

		A negative value makes `lastOperationStatus`
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` and changes nothing. No
		more than 9 digits can be written: the methods that format fail with
		the same status if this property is more.
	**/
	public var fractionalDigits(get, set):Int;

	/**
		How the whole digits are divided into groups: the sizes of the
		groups from the decimal separator on, each from 1 to 9, divided by
		semicolons. An asterisk at the end repeats the last size. Without it the
		digits that are left are one group.

		| Pattern | Number |
		| --- | --- |
		| `3;*` | 1,234,567,890 |
		| `3;2;*` | 1,23,45,67,890 |
		| `3` | 1234567,890 |
		| `*` | 1234567890 |

		Any other text makes `lastOperationStatus`
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` and changes nothing. The
		methods that format fail with the same status for four sizes or more
		without an asterisk.

		@throws TypeError If the value is `null`.
	**/
	public var groupingPattern(get, set):String;

	/**
		The text between two groups of digits, at most 3 characters long.
		The locale sets its initial value.

		A longer one makes `lastOperationStatus`
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` and changes nothing.

		@throws TypeError If the value is `null`.
	**/
	public var groupingSeparator(get, set):String;

	/**
		The status of the last operation of this formatter. The constructor,
		the methods and setting a property change it, reading a property does
		not.
	**/
	public var lastOperationStatus(get, never):LastOperationStatus;

	/**
		Whether a number between -1 and 1 has a zero before the decimal
		separator, such as "0.12" and not ".12".
	**/
	public var leadingZero(get, set):Bool;

	/**
		How a negative number is written. The locale sets the initial value.

		| Value | Format |
		| --- | --- |
		| 0 | `(n)` |
		| 1 | `-n` |
		| 2 | `- n` |
		| 3 | `n-` |
		| 4 | `n -` |

		A larger value makes `lastOperationStatus`
		`LastOperationStatus.INVALID_ATTR_VALUE` and changes nothing.
	**/
	public var negativeNumberFormat(get, set):UInt;

	/**
		The sign of a negative number, which is always "-". Setting it makes
		`lastOperationStatus` `LastOperationStatus.UNSUPPORTED_ERROR` and
		changes nothing.

		@throws TypeError If the value is `null`.
	**/
	public var negativeSymbol(get, set):String;

	/**
		The name of the locale given to the constructor, with its parts in
		their usual case.
	**/
	public var requestedLocaleIDName(get, never):String;

	/**
		Whether zeros fill up the fractional digits to `fractionalDigits`,
		such as "1.50" and not "1.5".
	**/
	public var trailingZeros(get, set):Bool;

	/**
		Whether the grouping separator is written between groups of digits.
	**/
	public var useGrouping(get, set):Bool;

	@:noCompletion private var __locale:LocaleChoice;
	@:noCompletion private var __text:NumberText;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(NumberFormatter.prototype, {
			"actualLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_actualLocaleIDName (); }")
			},
			"decimalSeparator": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_decimalSeparator (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_decimalSeparator (v); }")
			},
			"digitsType": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_digitsType (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_digitsType (v); }")
			},
			"fractionalDigits": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fractionalDigits (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fractionalDigits (v); }")
			},
			"groupingPattern": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_groupingPattern (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_groupingPattern (v); }")
			},
			"groupingSeparator": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_groupingSeparator (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_groupingSeparator (v); }")
			},
			"lastOperationStatus": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lastOperationStatus (); }")
			},
			"leadingZero": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_leadingZero (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_leadingZero (v); }")
			},
			"negativeNumberFormat": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_negativeNumberFormat (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_negativeNumberFormat (v); }")
			},
			"negativeSymbol": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_negativeSymbol (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_negativeSymbol (v); }")
			},
			"requestedLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_requestedLocaleIDName (); }")
			},
			"trailingZeros": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_trailingZeros (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_trailingZeros (v); }")
			},
			"useGrouping": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_useGrouping (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_useGrouping (v); }")
			}
		});
	}
	#end

	/**
		Creates a formatter for the numbers of a locale.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if there is
		data for the locale, `LastOperationStatus.USING_FALLBACK_WARNING` if
		there is data only for the language in another region, and
		`LastOperationStatus.USING_DEFAULT_WARNING` if there is none and the
		user's default locale is used instead.

		@param	requestedLocaleIDName	The name of a locale, such as "en-US",
										or `LocaleID.DEFAULT` for the user's
										own.
		@throws TypeError If the name is `null`.
	**/
	public function new(requestedLocaleIDName:String)
	{
		__locale = new LocaleChoice(requestedLocaleIDName);
		__text = LocaleData.getNumberText(__locale.actualName);
		__text.status = __locale.status;
	}

	/**
		Lists the names of the locales this class has data for.
	**/
	public static function getAvailableLocaleIDNames():Vector<String>
	{
		return new Vector<String>(LocaleData.getNames());
	}

	/**
		Writes an integer. Like any other number it has as many fractional
		digits as `fractionalDigits` says.

		@param	value	The number to write.
		@return	The text of the number.
	**/
	public function formatInt(value:Int):String
	{
		return formatNumber(value);
	}

	/**
		Writes a number.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR`, or
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` if the number cannot be
		written as the properties say. It is then written without grouping and
		with 9 fractional digits.

		@param	value	The number to write.
		@return	The text of the number.
	**/
	public function formatNumber(value:Float):String
	{
		return __text.format(value);
	}

	/**
		Writes an unsigned integer. Like any other number it has as many
		fractional digits as `fractionalDigits` says.

		@param	value	The number to write.
		@return	The text of the number.
	**/
	public function formatUint(value:UInt):String
	{
		return formatNumber(value);
	}

	/**
		Finds the first number in a text.

		The number may have the separators of this formatter and be negative in
		the way `negativeNumberFormat` says. There may be any other text before
		and after it.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if there is
		a number, `LastOperationStatus.PARSE_ERROR` if there is none and
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` if the text is empty.

		@param	parseString	The text to search.
		@return	The number and its place in the text.
		@throws TypeError If the text is `null`.
	**/
	public function parse(parseString:String):NumberParseResult
	{
		LocaleChoice.checkNonNull(parseString, "parseString");
		var parser = new NumberParser(parseString, __text);
		if (parser.find())
		{
			__text.status = NO_ERROR;
			return new NumberParseResult(parser.value, parser.start, parser.end);
		}
		__text.status = parseString == "" ? ILLEGAL_ARGUMENT_ERROR : PARSE_ERROR;
		return new NumberParseResult();
	}

	/**
		Reads a text that is one number and nothing else but the space around
		it.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if the text
		is a number, `LastOperationStatus.PARSE_ERROR` if it is not and
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` if it is empty.

		@param	parseString	The text to read.
		@return	The number, or `NaN` if the text is none.
		@throws TypeError If the text is `null`.
	**/
	public function parseNumber(parseString:String):Float
	{
		LocaleChoice.checkNonNull(parseString, "parseString");
		var parser = new NumberParser(parseString, __text);
		if (parser.matchNumber())
		{
			__text.status = NO_ERROR;
			return parser.value;
		}
		__text.status = parseString == "" ? ILLEGAL_ARGUMENT_ERROR : PARSE_ERROR;
		return Math.NaN;
	}

	// Get & Set Methods
	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __locale.actualName;
	}

	@:noCompletion private function get_decimalSeparator():String
	{
		return __text.decimalSeparator;
	}

	@:noCompletion private function set_decimalSeparator(value:String):String
	{
		LocaleChoice.checkNonNull(value, "value");
		__text.setDecimalSeparator(value);
		return __text.decimalSeparator;
	}

	@:noCompletion private function get_digitsType():NationalDigitsType
	{
		return __text.digitsType;
	}

	@:noCompletion private function set_digitsType(value:NationalDigitsType):NationalDigitsType
	{
		__text.setDigitsType(value);
		return __text.digitsType;
	}

	@:noCompletion private function get_fractionalDigits():Int
	{
		return __text.fractionalDigits;
	}

	@:noCompletion private function set_fractionalDigits(value:Int):Int
	{
		__text.setFractionalDigits(value);
		return __text.fractionalDigits;
	}

	@:noCompletion private function get_groupingPattern():String
	{
		return __text.groupingPattern;
	}

	@:noCompletion private function set_groupingPattern(value:String):String
	{
		LocaleChoice.checkNonNull(value, "value");
		__text.setGroupingPattern(value);
		return __text.groupingPattern;
	}

	@:noCompletion private function get_groupingSeparator():String
	{
		return __text.groupingSeparator;
	}

	@:noCompletion private function set_groupingSeparator(value:String):String
	{
		LocaleChoice.checkNonNull(value, "value");
		__text.setGroupingSeparator(value);
		return __text.groupingSeparator;
	}

	@:noCompletion private function get_lastOperationStatus():LastOperationStatus
	{
		return __text.status;
	}

	@:noCompletion private function get_leadingZero():Bool
	{
		return __text.leadingZero;
	}

	@:noCompletion private function set_leadingZero(value:Bool):Bool
	{
		__text.status = NO_ERROR;
		return __text.leadingZero = value;
	}

	@:noCompletion private function get_negativeNumberFormat():UInt
	{
		return __text.negativeFormat;
	}

	@:noCompletion private function set_negativeNumberFormat(value:UInt):UInt
	{
		__text.setNegativeFormat(value);
		return __text.negativeFormat;
	}

	@:noCompletion private function get_negativeSymbol():String
	{
		return "-";
	}

	@:noCompletion private function set_negativeSymbol(value:String):String
	{
		LocaleChoice.checkNonNull(value, "value");
		__text.status = UNSUPPORTED_ERROR;
		return negativeSymbol;
	}

	@:noCompletion private function get_requestedLocaleIDName():String
	{
		return __locale.requestedName;
	}

	@:noCompletion private function get_trailingZeros():Bool
	{
		return __text.trailingZeros;
	}

	@:noCompletion private function set_trailingZeros(value:Bool):Bool
	{
		__text.status = NO_ERROR;
		return __text.trailingZeros = value;
	}

	@:noCompletion private function get_useGrouping():Bool
	{
		return __text.useGrouping;
	}

	@:noCompletion private function set_useGrouping(value:Bool):Bool
	{
		__text.status = NO_ERROR;
		return __text.useGrouping = value;
	}
}
#else
typedef NumberFormatter = flash.globalization.NumberFormatter;
#end

package openfl.globalization;

#if !flash
import openfl.globalization._internal.LocaleChoice;
import openfl.globalization._internal.LocaleData;
import openfl.globalization._internal.NumberParser;
import openfl.globalization._internal.NumberText;
import openfl.Vector;

/**
	The CurrencyFormatter class writes amounts of money as the people of a locale
	write them, and reads amounts written so.

	A new formatter has the currency of the locale's region. An amount in another
	currency should name that currency: call `setCurrency()` before `format()`,
	since the formatter converts no money.

	A web browser says itself how a locale writes amounts. On other targets
	OpenFL has data for the locales that Adobe AIR knows on Windows. The result
	for a locale can differ a little between the two.

	@see `openfl.globalization.NumberFormatter`
	@see `openfl.globalization.LocaleID`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CurrencyFormatter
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
		The three letters of the ISO 4217 code of the currency, such as
		"USD". It is the currency of the locale's region until `setCurrency()`
		changes it.
	**/
	public var currencyISOCode(get, never):String;

	/**
		The symbol of the currency, such as "$". It is the symbol of the
		currency of the locale's region until `setCurrency()` changes it.
	**/
	public var currencySymbol(get, never):String;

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
	public var digitsType(get, set):UInt;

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
		How an amount below zero is written, where `$` stands for the
		currency. The locale sets the initial value.

		| Value | Format |
		| --- | --- |
		| 0 | `($n)` |
		| 1 | `-$n` |
		| 2 | `$-n` |
		| 3 | `$n-` |
		| 4 | `(n$)` |
		| 5 | `-n$` |
		| 6 | `n-$` |
		| 7 | `n$-` |
		| 8 | `-n $` |
		| 9 | `-$ n` |
		| 10 | `n $-` |
		| 11 | `$ n-` |
		| 12 | `$ -n` |
		| 13 | `n- $` |
		| 14 | `($ n)` |
		| 15 | `(n $)` |

		A larger value makes `lastOperationStatus`
		`LastOperationStatus.INVALID_ATTR_VALUE` and changes nothing.
	**/
	public var negativeCurrencyFormat(get, set):UInt;

	/**
		The sign of a negative number, which is always "-". Setting it makes
		`lastOperationStatus` `LastOperationStatus.UNSUPPORTED_ERROR` and
		changes nothing.

		@throws TypeError If the value is `null`.
	**/
	public var negativeSymbol(get, set):String;

	/**
		How any other amount is written, where `$` stands for the currency.
		The locale sets the initial value.

		| Value | Format |
		| --- | --- |
		| 0 | `$n` |
		| 1 | `n$` |
		| 2 | `$ n` |
		| 3 | `n $` |

		A larger value makes `lastOperationStatus`
		`LastOperationStatus.INVALID_ATTR_VALUE` and changes nothing.
	**/
	public var positiveCurrencyFormat(get, set):UInt;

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
		untyped Object.defineProperties(CurrencyFormatter.prototype, {
			"actualLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_actualLocaleIDName (); }")
			},
			"currencyISOCode": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_currencyISOCode (); }")
			},
			"currencySymbol": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_currencySymbol (); }")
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
			"negativeCurrencyFormat": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_negativeCurrencyFormat (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_negativeCurrencyFormat (v); }")
			},
			"negativeSymbol": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_negativeSymbol (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_negativeSymbol (v); }")
			},
			"positiveCurrencyFormat": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_positiveCurrencyFormat (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_positiveCurrencyFormat (v); }")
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
		Creates a formatter for the amounts of money of a locale.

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
		__text = LocaleData.getCurrencyText(__locale.actualName);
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
		Writes an amount of money.

		The ISO code of the currency tells every reader which currency it is. Use
		its symbol only where `formattingWithCurrencySymbolIsSafe()` is `true`
		or the reader knows the currency: many currencies have the symbol "$".

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR`, or
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` if the amount cannot be
		written as the properties say. It is then written without a currency and
		grouping and with 9 fractional digits.

		@param	value	The amount to write.
		@param	withCurrencySymbol	Whether the currency's symbol is written, not
									its ISO code.
		@return	The text of the amount.
	**/
	public function format(value:Float, withCurrencySymbol:Bool = false):String
	{
		return __text.format(value, withCurrencySymbol ? __text.currencySymbol : __text.currencyISOCode);
	}

	/**
		Tells whether a currency is the one of this formatter, so that its
		symbol cannot be mistaken for another's.

		@param	requestedISOCode	The ISO code of the currency to be written.
		@return	Whether `currencyISOCode` is that code.
		@throws TypeError If the code is `null`.
	**/
	public function formattingWithCurrencySymbolIsSafe(requestedISOCode:String):Bool
	{
		LocaleChoice.checkNonNull(requestedISOCode, "requestedISOCode");
		__text.status = NO_ERROR;
		return requestedISOCode == __text.currencyISOCode;
	}

	/**
		Reads a text that is one amount of money and nothing else but the space
		around it.

		The amount may have the separators of this formatter and be written the
		way `negativeCurrencyFormat` or `positiveCurrencyFormat` says. Whatever
		stands in the place of the currency is taken for it, and there may be
		none.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if the text
		is an amount, `LastOperationStatus.PARSE_ERROR` if it is not and
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` if it is empty.

		@param	inputString	The text to read.
		@return	The amount and its currency.
		@throws TypeError If the text is `null`.
	**/
	public function parse(inputString:String):CurrencyParseResult
	{
		// Flash gives the parameter another name here than its reference
		LocaleChoice.checkNonNull(inputString, "value");
		var parser = new NumberParser(inputString, __text);
		if (!parser.blank && (parser.matchNumber() || parser.matchCurrency()))
		{
			__text.status = NO_ERROR;
			return new CurrencyParseResult(parser.value, parser.currency);
		}
		__text.status = parser.blank ? ILLEGAL_ARGUMENT_ERROR : PARSE_ERROR;
		return new CurrencyParseResult();
	}

	/**
		Sets the currency of this formatter. How amounts are written stays as it
		is, the number of fractional digits too.

		A code that is not three letters from A to Z makes `lastOperationStatus`
		`LastOperationStatus.ILLEGAL_ARGUMENT_ERROR` and changes nothing.

		@param	currencyISOCode	The ISO 4217 code of the currency.
		@param	currencySymbol	The symbol of the currency.
		@throws TypeError If the code or the symbol is `null`.
	**/
	public function setCurrency(currencyISOCode:String, currencySymbol:String):Void
	{
		LocaleChoice.checkNonNull(currencyISOCode, "currencyISOCode");
		LocaleChoice.checkNonNull(currencySymbol, "currencySymbol");
		if (!~/^[A-Z]{3}$/.match(currencyISOCode))
		{
			__text.status = ILLEGAL_ARGUMENT_ERROR;
			return;
		}
		__text.currencyISOCode = currencyISOCode;
		__text.currencySymbol = currencySymbol;
		__text.status = NO_ERROR;
	}

	// Get & Set Methods
	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __locale.actualName;
	}

	@:noCompletion private function get_currencyISOCode():String
	{
		return __text.currencyISOCode;
	}

	@:noCompletion private function get_currencySymbol():String
	{
		return __text.currencySymbol;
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

	@:noCompletion private function get_digitsType():UInt
	{
		return __text.digitsType;
	}

	@:noCompletion private function set_digitsType(value:UInt):UInt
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

	@:noCompletion private function get_negativeCurrencyFormat():UInt
	{
		return __text.negativeFormat;
	}

	@:noCompletion private function set_negativeCurrencyFormat(value:UInt):UInt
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

	@:noCompletion private function get_positiveCurrencyFormat():UInt
	{
		return __text.positiveFormat;
	}

	@:noCompletion private function set_positiveCurrencyFormat(value:UInt):UInt
	{
		__text.setPositiveFormat(value);
		return __text.positiveFormat;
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
typedef CurrencyFormatter = flash.globalization.CurrencyFormatter;
#end

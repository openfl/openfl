package openfl.globalization;

#if !flash
import openfl.errors.ArgumentError;
import openfl.globalization._internal.CollationRules;
import openfl.globalization._internal.LocaleChoice;
import openfl.globalization._internal.LocaleData;
import openfl.Vector;
#if (js && html5)
import openfl.globalization._internal.BrowserCollationOrder as CollationOrder;
#else
import openfl.globalization._internal.CollationOrder;
#end

/**
	The Collator class compares strings by the rules of a locale's language, to
	sort them or to find those that match.

	In Swedish, for example, "ö" is a letter that comes after "z", and in German
	it is an "o" with a mark that only counts if two words are the same without
	it.

	Strings are first compared by their letters alone. Diacritics count only
	between strings whose letters are the same, and upper and lower case only
	between strings whose diacritics are the same too. The properties of this
	class tell which of these differences to pass over.

	A web browser has an order of its own. On other targets OpenFL has that of
	Adobe AIR on Windows, for most languages. It has none for Chinese, Japanese
	and Korean, whose locales then use the user's default locale. Hyphens and
	apostrophes show the difference: AIR sorts "co-op" beside "coop", and a browser
	takes a hyphen for a character that comes before the letters.

	```haxe
	var words = ["zebra", "Äpfel", "Apfel", "apfel"];
	var collator = new Collator("de-DE", CollatorMode.SORTING);
	words.sort(collator.compare); // apfel, Apfel, Äpfel, zebra
	```

	@see `openfl.globalization.CollatorMode`
	@see `openfl.globalization.LocaleID`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Collator
{
	/**
		The name of the locale whose rules this object uses.

		It can be another one than `requestedLocaleIDName`. The user's default
		locale is used if the requested name is `LocaleID.DEFAULT`, and if there
		is no data for the requested locale. `lastOperationStatus` tells after
		the constructor which was the case.
	**/
	public var actualLocaleIDName(get, never):String;

	/**
		Whether upper and lower case are the same. If so, characters of another
		width are the same as well.

		It starts as `true` with `CollatorMode.MATCHING` and as `false` with
		`CollatorMode.SORTING`.
	**/
	public var ignoreCase(get, set):Bool;

	/**
		Whether characters of full and of half width are the same, such as the
		"A" of East Asian fonts that is as wide as a Han character.

		It starts as `true` with `CollatorMode.MATCHING` and as `false` with
		`CollatorMode.SORTING`.
	**/
	public var ignoreCharacterWidth(get, set):Bool;

	/**
		Whether letters with and without diacritics are the same, such as "e" and
		"é". A letter that a language has as one of its own stays another one.

		It starts as `true` with `CollatorMode.MATCHING` and as `false` with
		`CollatorMode.SORTING`.
	**/
	public var ignoreDiacritics(get, set):Bool;

	/**
		Whether hiragana and katakana letters of the same sound are the same.

		It starts as `true` with `CollatorMode.MATCHING` and as `false` with
		`CollatorMode.SORTING`.
	**/
	public var ignoreKanaType(get, set):Bool;

	/**
		Whether spaces, punctuation and other symbols are passed over, so that
		"O.K." is the same as "OK".

		It starts as `true` with `CollatorMode.MATCHING` and as `false` with
		`CollatorMode.SORTING`.
	**/
	public var ignoreSymbols(get, set):Bool;

	/**
		The status of the last operation of this object. The constructor, the
		methods and setting a property change it, reading a property does not.
	**/
	public var lastOperationStatus(get, never):LastOperationStatus;

	/**
		Whether the digits in strings are compared as numbers. If so, "file9" comes
		before "file10", and "7" is the same as "007".

		It starts as `false`. AIR on Windows does not support it: there
		`lastOperationStatus` becomes `LastOperationStatus.UNSUPPORTED_ERROR` and
		digits are still compared one by one.
	**/
	public var numericComparison(get, set):Bool;

	/**
		The name of the locale given to the constructor, with its parts in
		their usual case.
	**/
	public var requestedLocaleIDName(get, never):String;

	@:noCompletion private var __lastOperationStatus:LastOperationStatus;
	@:noCompletion private var __locale:LocaleChoice;
	@:noCompletion private var __order:CollationOrder;
	@:noCompletion private var __rules:CollationRules;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Collator.prototype, {
			"actualLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_actualLocaleIDName (); }")
			},
			"ignoreCase": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ignoreCase (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ignoreCase (v); }")
			},
			"ignoreCharacterWidth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ignoreCharacterWidth (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ignoreCharacterWidth (v); }")
			},
			"ignoreDiacritics": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ignoreDiacritics (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ignoreDiacritics (v); }")
			},
			"ignoreKanaType": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ignoreKanaType (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ignoreKanaType (v); }")
			},
			"ignoreSymbols": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ignoreSymbols (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ignoreSymbols (v); }")
			},
			"lastOperationStatus": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lastOperationStatus (); }")
			},
			"numericComparison": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_numericComparison (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_numericComparison (v); }")
			},
			"requestedLocaleIDName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_requestedLocaleIDName (); }")
			}
		});
	}
	#end

	/**
		Creates an object that compares the strings of a locale.

		`lastOperationStatus` becomes `LastOperationStatus.NO_ERROR` if there is
		data for the locale, `LastOperationStatus.USING_FALLBACK_WARNING` if
		there is data only for the language in another region, and
		`LastOperationStatus.USING_DEFAULT_WARNING` if there is none and the
		user's default locale is used instead.

		@param	requestedLocaleIDName	The name of a locale, such as "en-US",
										or `LocaleID.DEFAULT` for the user's
										own.
		@param	initialMode	What the properties of the object start with:
							`CollatorMode.SORTING` passes over nothing, and
							`CollatorMode.MATCHING` over all but the letters.
		@throws TypeError If the name is `null`.
		@throws ArgumentError If the mode is no constant of the CollatorMode class.
	**/
	public function new(requestedLocaleIDName:String, initialMode:CollatorMode = SORTING)
	{
		LocaleChoice.checkNonNull(requestedLocaleIDName, "requestedLocaleIDName");
		if (initialMode != MATCHING && initialMode != SORTING)
		{
			throw new ArgumentError("Error #1508: The value specified for argument initialMode is invalid.", 1508);
		}
		__locale = new LocaleChoice(requestedLocaleIDName, CollationOrder.isAvailable);
		__lastOperationStatus = __locale.status;
		__order = CollationOrder.get(__locale.actualName);
		__rules = new CollationRules();
		__rules.ignoreCase = initialMode == MATCHING;
		__rules.ignoreCharacterWidth = initialMode == MATCHING;
		__rules.ignoreDiacritics = initialMode == MATCHING;
		__rules.ignoreKanaType = initialMode == MATCHING;
		__rules.ignoreSymbols = initialMode == MATCHING;
	}

	/**
		Compares two strings. `lastOperationStatus` becomes
		`LastOperationStatus.NO_ERROR`.

		It can be handed to the `sort` method of an array.

		@param	string1	The first string.
		@param	string2	The second string.
		@return	-1 if the first string comes before the second, 1 if it comes
				after it, and 0 if the two are the same.
		@throws TypeError If a string is `null`.
	**/
	public function compare(string1:String, string2:String):Int
	{
		LocaleChoice.checkNonNull(string1, "string1");
		LocaleChoice.checkNonNull(string2, "string2");
		__lastOperationStatus = NO_ERROR;
		return __order.compare(string1, string2, __rules);
	}

	/**
		Tells whether two strings are the same, but for the differences that this
		object passes over. `lastOperationStatus` becomes
		`LastOperationStatus.NO_ERROR`.

		@param	string1	The first string.
		@param	string2	The second string.
		@return	Whether `compare` gives 0 for the strings.
		@throws TypeError If a string is `null`.
	**/
	public function equals(string1:String, string2:String):Bool
	{
		return compare(string1, string2) == 0;
	}

	/**
		Lists the names of the locales this class has data for.
	**/
	public static function getAvailableLocaleIDNames():Vector<String>
	{
		return new Vector<String>(LocaleData.getNames().filter(CollationOrder.isAvailable));
	}

	// Get & Set Methods
	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __locale.actualName;
	}

	@:noCompletion private function get_ignoreCase():Bool
	{
		return __rules.ignoreCase;
	}

	@:noCompletion private function set_ignoreCase(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.ignoreCase = value;
	}

	@:noCompletion private function get_ignoreCharacterWidth():Bool
	{
		return __rules.ignoreCharacterWidth;
	}

	@:noCompletion private function set_ignoreCharacterWidth(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.ignoreCharacterWidth = value;
	}

	@:noCompletion private function get_ignoreDiacritics():Bool
	{
		return __rules.ignoreDiacritics;
	}

	@:noCompletion private function set_ignoreDiacritics(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.ignoreDiacritics = value;
	}

	@:noCompletion private function get_ignoreKanaType():Bool
	{
		return __rules.ignoreKanaType;
	}

	@:noCompletion private function set_ignoreKanaType(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.ignoreKanaType = value;
	}

	@:noCompletion private function get_ignoreSymbols():Bool
	{
		return __rules.ignoreSymbols;
	}

	@:noCompletion private function set_ignoreSymbols(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.ignoreSymbols = value;
	}

	@:noCompletion private function get_lastOperationStatus():LastOperationStatus
	{
		return __lastOperationStatus;
	}

	@:noCompletion private function get_numericComparison():Bool
	{
		return __rules.numericComparison;
	}

	@:noCompletion private function set_numericComparison(value:Bool):Bool
	{
		__lastOperationStatus = NO_ERROR;
		return __rules.numericComparison = value;
	}

	@:noCompletion private function get_requestedLocaleIDName():String
	{
		return __locale.requestedName;
	}
}
#else
typedef Collator = flash.globalization.Collator;
#end

package openfl.globalization._internal;

#if (!flash && js && html5)
/**
	The order of a language's strings, for Collator in a web browser, which
	knows it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class BrowserCollationOrder
{
	private static var SYMBOLS:EReg = new EReg("[\\u0000-\\u002F\\u003A-\\u0040\\u005B-\\u0060\\u007B-\\u00A9\\u00AB-\\u00B1\\u00B4\\u00B6-\\u00B8\\u00BB\\u00BF"
		+ "\\u00D7\\u00F7\\u02C6-\\u02DD\\u037E\\u0387\\u055A-\\u055F\\u0589\\u058A\\u05BE\\u05C0\\u05C3\\u05F3\\u05F4\\u060C\\u060D\\u061B\\u061F"
		+ "\\u066A-\\u066D\\u06D4\\u0964\\u0965\\u0E3F\\u2000-\\u206F\\u207A-\\u207E\\u208A-\\u208E\\u20A0-\\u20CF\\u2190-\\u23FF\\u2500-\\u2BFF"
		+ "\\u2E00-\\u2E7F\\u3000-\\u3004\\u3006\\u3008-\\u3020\\u3030\\u303F\\u30FB\\uFE10-\\uFE19\\uFE30-\\uFE6B\\uFF01-\\uFF0F\\uFF1A-\\uFF20"
		+ "\\uFF3B-\\uFF40\\uFF5B-\\uFF65\\uFFE0-\\uFFEE]", "g");

	private static var OF_OTHER_WIDTH:EReg = new EReg("[\\u3000\\uFF01-\\uFFEE]+", "g");
	private static var KATAKANA:EReg = new EReg("[\\u30A1-\\u30F6]", "g");
	private static var NO_KANA:EReg = new EReg("[^\\u3041-\\u3096\\u30A1-\\u30FA\\uFF66-\\uFF9D]", "g");

	private static var NO_KANA_OR_VOICE:EReg = new EReg("[^\\u3041-\\u3096\\u3099\\u309A\\u30A1-\\u30FA]", "g");
	private static var MARKS:EReg = new EReg("[\\u0300-\\u036F\\u3099\\u309A\\uFF9E\\uFF9F]", "g");

	private var __collator:Dynamic;
	private var __name:String;
	private var __options:String;

	/**
		Tells whether the order of a locale's language is known.
	**/
	public static function isAvailable(name:String):Bool
	{
		return true;
	}

	/**
		Gives the order that the strings of a locale have.
	**/
	public static function get(name:String):BrowserCollationOrder
	{
		return new BrowserCollationOrder(name);
	}

	private function new(name:String)
	{
		__name = name;
	}

	/**
		Compares two strings: gives -1, 0 or 1.
	**/
	public function compare(string1:String, string2:String, rules:CollationRules):Int
	{
		// even a character that counts for nothing is more than an empty string
		if (string1 == "" || string2 == "") return (string1 == "" ? 0 : 1) - (string2 == "" ? 0 : 1);

		var text1 = __fold(string1, rules);
		var text2 = __fold(string2, rules);
		var result = __getSign(__getCollator(rules).compare(text1, text2));
		if (result != 0 || !(rules.ignoreCase || rules.ignoreDiacritics)) return result;

		// a browser told to pass over case or diacritics passes over these too
		result = __compareText(__getKanaVoices(text1), __getKanaVoices(text2));
		if (result == 0 && !rules.ignoreKanaType) result = __compareText(__getKanaTypes(text1), __getKanaTypes(text2));
		if (result == 0 && !rules.ignoreCharacterWidth)
		{
			result = __compareText(__getWidths(text1, rules.ignoreCase), __getWidths(text2, rules.ignoreCase));
		}
		return result;
	}

	private function __getCollator(rules:CollationRules):Dynamic
	{
		var sensitivity = rules.ignoreCase ? (rules.ignoreDiacritics ? "base" : "accent") : (rules.ignoreDiacritics ? "case" : "variant");
		var options = sensitivity + rules.numericComparison;
		if (__options != options)
		{
			__options = options;
			__collator = untyped #if haxe4 js.Syntax.code #else __js__ #end ("new Intl.Collator({0}, {1})", __name, {
				sensitivity: sensitivity,
				numeric: rules.numericComparison,
				ignorePunctuation: false
			});
		}
		return __collator;
	}

	private static function __fold(text:String, rules:CollationRules):String
	{
		if (rules.ignoreSymbols) text = SYMBOLS.replace(text, "");
		if (rules.ignoreCharacterWidth) text = OF_OTHER_WIDTH.map(text, function(match) return untyped match.matched(0).normalize("NFKC"));
		if (rules.ignoreKanaType) text = KATAKANA.map(text, function(match) return String.fromCharCode(match.matched(0).charCodeAt(0) - 0x60));
		return text;
	}

	/**
		Writes "h" for a hiragana letter and "k" for a katakana one.
	**/
	private static function __getKanaTypes(text:String):String
	{
		return ~/[\u30A1-\uFF9D]/g.replace(~/[\u3041-\u3096]/g.replace(NO_KANA.replace(text, ""), "h"), "k");
	}

	/**
		Writes "a" for a kana letter, and "b" or "c" for a mark that changes its
		sound. With one, it is another letter.
	**/
	private static function __getKanaVoices(text:String):String
	{
		text = NO_KANA_OR_VOICE.replace(untyped text.normalize("NFKD"), "");
		return ~/[^bc]/g.replace(~/\u309A/g.replace(~/\u3099/g.replace(text, "b"), "c"), "a");
	}

	/**
		Writes "n" for a character of the usual width and "w" for another, and
		nothing for a combining mark. For Flash the width of a kana letter has
		nothing to do with its case, but that of another letter has.
	**/
	private static function __getWidths(text:String, ofKanaOnly:Bool):String
	{
		text = MARKS.replace(untyped text.normalize("NFD"), "");
		return ~/[^n]/g.replace((ofKanaOnly ? ~/[^\uFF66-\uFF9D]/g : ~/[^\uFF01-\uFFEE]/g).replace(text, "n"), "w");
	}

	private static function __compareText(text1:String, text2:String):Int
	{
		return text1 == text2 ? 0 : (text1 < text2 ? -1 : 1);
	}

	private static function __getSign(value:Float):Int
	{
		return value == 0 ? 0 : (value < 0 ? -1 : 1);
	}
}
#end

package openfl.utils._internal;

/**
	A set of code points for RegExp: a character class, an escape such as
	`\d`, or a Unicode property. It holds ranges and properties, either of
	which may be negated, and the whole set may be negated, as `[^...]` is.
**/
@:noCompletion class RegExpCharSet
{
	public static inline var PROPERTY_ANY:Int = 0;
	public static inline var PROPERTY_CATEGORY:Int = 1;
	public static inline var PROPERTY_GENERAL:Int = 2;
	public static inline var PROPERTY_CASED_LETTER:Int = 3;
	public static inline var PROPERTY_SCRIPT:Int = 4;
	public static inline var PROPERTY_ALNUM:Int = 5;
	public static inline var PROPERTY_SPACE:Int = 6;
	public static inline var PROPERTY_WORD:Int = 7;
	public static inline var PROPERTY_UCN:Int = 8;
	public static inline var PROPERTY_GRAPH:Int = 9;
	public static inline var PROPERTY_PRINT:Int = 10;
	public static inline var PROPERTY_PUNCT:Int = 11;
	public static inline var PROPERTY_DIGIT:Int = 12;
	public static inline var PROPERTY_HSPACE:Int = 13;
	public static inline var PROPERTY_VSPACE:Int = 14;

	// The general categories, as the first letter of a two-letter category
	public static inline var GENERAL_C:Int = 0;
	public static inline var GENERAL_L:Int = 1;
	public static inline var GENERAL_M:Int = 2;
	public static inline var GENERAL_N:Int = 3;
	public static inline var GENERAL_P:Int = 4;
	public static inline var GENERAL_S:Int = 5;
	public static inline var GENERAL_Z:Int = 6;

	public var negated:Bool;

	@:noCompletion private var __ranges:Array<Int>;
	@:noCompletion private var __properties:Array<Int>;
	@:noCompletion private var __low:Array<Bool>;

	public function new()
	{
		negated = false;
		__ranges = [];
		__properties = [];
	}

	public function addChar(c:Int):Void
	{
		addRange(c, c);
	}

	public function addRange(low:Int, high:Int):Void
	{
		__ranges.push(low);
		__ranges.push(high);
	}

	/**
		Adds the code points that match those in `low` to `high` without case.
	**/
	public function addCaseless(low:Int, high:Int):Void
	{
		if (high - low > 4096)
		{
			// a wide range: walk the case sets rather than the range
			for (c in RegExpUnicode.casedCodePoints())
			{
				if (c >= low && c <= high) __addCaseSet(c);
			}
		}
		else
		{
			for (c in low...high + 1)
			{
				__addCaseSet(c);
			}
		}
	}

	public function addProperty(kind:Int, value:Int, negate:Bool):Void
	{
		__properties.push(kind);
		__properties.push(value);
		__properties.push(negate ? 1 : 0);
	}

	/**
		Adds everything in another set, which must not be negated as a whole.
	**/
	public function addSet(other:RegExpCharSet):Void
	{
		for (value in other.__ranges)
		{
			__ranges.push(value);
		}
		for (value in other.__properties)
		{
			__properties.push(value);
		}
	}

	/**
		Sorts and merges the ranges and caches the answers for the first 256
		code points. Call it once, after the last add.
	**/
	public function finish():Void
	{
		var pairs = [];
		var i = 0;
		while (i < __ranges.length)
		{
			pairs.push({low: __ranges[i], high: __ranges[i + 1]});
			i += 2;
		}
		pairs.sort(function(a, b) return a.low - b.low);
		var merged = [];
		for (pair in pairs)
		{
			var last = merged.length - 1;
			if (merged.length > 0 && pair.low <= merged[last] + 1)
			{
				if (pair.high > merged[last]) merged[last] = pair.high;
			}
			else
			{
				merged.push(pair.low);
				merged.push(pair.high);
			}
		}
		__ranges = merged;
		var low = [];
		for (c in 0...256)
		{
			low.push(__matchesSlow(c));
		}
		__low = low;
	}

	public inline function matches(c:Int):Bool
	{
		return c < 256 ? __low[c] : __matchesSlow(c);
	}

	@:noCompletion private function __addCaseSet(c:Int):Void
	{
		var members = RegExpUnicode.caseSet(c);
		if (members != null)
		{
			for (member in members)
			{
				addChar(member);
			}
		}
	}

	@:noCompletion private function __matchesSlow(c:Int):Bool
	{
		return __contains(c) != negated;
	}

	@:noCompletion private function __contains(c:Int):Bool
	{
		var ranges = __ranges;
		var i = 0;
		while (i < ranges.length)
		{
			if (c < ranges[i]) break;
			if (c <= ranges[i + 1]) return true;
			i += 2;
		}
		var properties = __properties;
		i = 0;
		while (i < properties.length)
		{
			if (hasProperty(c, properties[i], properties[i + 1]) != (properties[i + 2] == 1)) return true;
			i += 3;
		}
		return false;
	}

	/**
		Whether a code point has a property, as PCRE2 with Unicode properties
		(UCP) decides it.
	**/
	public static function hasProperty(c:Int, kind:Int, value:Int):Bool
	{
		return switch (kind)
		{
			case PROPERTY_ANY: true;
			case PROPERTY_CATEGORY: RegExpUnicode.category(c) == value;
			case PROPERTY_GENERAL: general(RegExpUnicode.category(c)) == value;
			case PROPERTY_CASED_LETTER:
				var category = RegExpUnicode.category(c);
				category == RegExpUnicode.LU || category == RegExpUnicode.LL || category == RegExpUnicode.LT;
			case PROPERTY_SCRIPT: RegExpUnicode.script(c) == value;
			case PROPERTY_ALNUM:
				var g = general(RegExpUnicode.category(c));
				g == GENERAL_L || g == GENERAL_N;
			case PROPERTY_SPACE: isSpace(c);
			case PROPERTY_WORD: isWord(c);
			case PROPERTY_UCN: c == "$".code || c == "@".code || c == "`".code || (c >= 0xA0 && (c < 0xD800 || c > 0xDFFF));
			case PROPERTY_GRAPH:
				var category = RegExpUnicode.category(c);
				var g = general(category);
				g != GENERAL_Z && (g != GENERAL_C || (category == RegExpUnicode.CF && c != 0x61C && c != 0x180E && (c < 0x2066 || c > 0x2069)));
			case PROPERTY_PRINT:
				var category = RegExpUnicode.category(c);
				category != RegExpUnicode.ZL && category != RegExpUnicode.ZP
					&& (general(category) != GENERAL_C || (category == RegExpUnicode.CF && c != 0x61C && (c < 0x2066 || c > 0x2069)));
			case PROPERTY_PUNCT:
				var g = general(RegExpUnicode.category(c));
				g == GENERAL_P || (c < 128 && g == GENERAL_S);
			case PROPERTY_DIGIT: isDigit(c);
			case PROPERTY_HSPACE: isHorizontalSpace(c);
			case PROPERTY_VSPACE: isVerticalSpace(c);
			default: false;
		}
	}

	public static function general(category:Int):Int
	{
		return switch (category)
		{
			case RegExpUnicode.CC, RegExpUnicode.CF, RegExpUnicode.CN, RegExpUnicode.CO, RegExpUnicode.CS: GENERAL_C;
			case RegExpUnicode.LL, RegExpUnicode.LM, RegExpUnicode.LO, RegExpUnicode.LT, RegExpUnicode.LU: GENERAL_L;
			case RegExpUnicode.MC, RegExpUnicode.ME, RegExpUnicode.MN: GENERAL_M;
			case RegExpUnicode.ND, RegExpUnicode.NL, RegExpUnicode.NO: GENERAL_N;
			case RegExpUnicode.SC, RegExpUnicode.SK, RegExpUnicode.SM, RegExpUnicode.SO: GENERAL_S;
			case RegExpUnicode.ZL, RegExpUnicode.ZP, RegExpUnicode.ZS: GENERAL_Z;
			default: GENERAL_P;
		}
	}

	/**
		`\d` with Unicode properties: a decimal digit of any script (Nd).
	**/
	public static function isDigit(c:Int):Bool
	{
		if (c < 128) return c >= "0".code && c <= "9".code;
		return RegExpUnicode.category(c) == RegExpUnicode.ND;
	}

	/**
		`\w` with Unicode properties: a letter or number of any script, or the
		underscore.
	**/
	public static function isWord(c:Int):Bool
	{
		if (c < 128)
		{
			return (c >= "a".code && c <= "z".code) || (c >= "A".code && c <= "Z".code) || (c >= "0".code && c <= "9".code) || c == "_".code;
		}
		var g = general(RegExpUnicode.category(c));
		return g == GENERAL_L || g == GENERAL_N;
	}

	/**
		`\s` with Unicode properties: `\h`, `\v` and the separators (Z).
	**/
	public static function isSpace(c:Int):Bool
	{
		if (isHorizontalSpace(c) || isVerticalSpace(c)) return true;
		return c >= 128 && general(RegExpUnicode.category(c)) == GENERAL_Z;
	}

	public static function isHorizontalSpace(c:Int):Bool
	{
		return switch (c)
		{
			case 0x09, 0x20, 0xA0, 0x1680, 0x180E, 0x202F, 0x205F, 0x3000: true;
			default: c >= 0x2000 && c <= 0x200A;
		}
	}

	public static function isVerticalSpace(c:Int):Bool
	{
		return switch (c)
		{
			case 0x0A, 0x0B, 0x0C, 0x0D, 0x85, 0x2028, 0x2029: true;
			default: false;
		}
	}
}

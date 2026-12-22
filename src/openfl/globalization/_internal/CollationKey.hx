package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	All that a string sorts by: a list for each kind of difference.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CollationKey
{
	/**
		The weight below which characters are symbols.
	**/
	private static inline var DIGITS:Int = 0x1D00;

	private static inline var DIGIT_ZERO:Int = 0x1D03;
	private static inline var FIRST_KANA:Int = 0x3200;
	private static inline var LAST_KANA:Int = 0x32FF;
	private static inline var FIRST_INDIC:Int = 0x4000;

	/**
		The weight of a mark that repeats the character before it, or makes its
		sound longer, if there is none before it.
	**/
	private static inline var REPEAT:Int = 0x500000;

	/**
		What the diacritic of a combining mark is counted from that follows no
		character, and of one that follows a hyphen or an apostrophe. They come
		after those of all letters.
	**/
	private static inline var FIRST_ALONE:Int = 0x20000;

	private static inline var FIRST_AFTER_MARK:Int = 0x10000;

	/**
		The digit zero of the scripts whose digits numericComparison knows.
	**/
	private static var ZEROS:Array<Int> = [
		0x30, 0x660, 0x6F0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0, 0x1810, 0xFF10
	];

	public var weights(default, null):Array<Int> = [];
	public var diacritics(default, null):Array<Int> = [];
	public var cases(default, null):Array<Int> = [];
	public var marks(default, null):Array<Int> = [];

	// of each two values, the one that sorts first is 0
	public var kanaSizes(default, null):Array<Int> = [];
	public var kanaRepeats(default, null):Array<Int> = [];
	public var kanaTypes(default, null):Array<Int> = [];
	public var kanaWidths(default, null):Array<Int> = [];

	private var __rules:CollationRules;
	private var __isAfterMark:Bool = false;

	public function new(text:String, order:CollationOrder, rules:CollationRules)
	{
		__rules = rules;
		var codes = CodePoints.split(text);
		var last:CollationEntry = null;
		var i = 0;
		while (i < codes.length)
		{
			if (rules.numericComparison && __getDigit(codes[i]) >= 0)
			{
				last = order.find(codes[i]);
				i = __addNumber(codes, i);
				continue;
			}
			var entry = order.findDoubled(codes, i);
			if (entry != null)
			{
				__add(entry);
				__add(entry);
				i += entry.codes.length + 1;
				last = entry;
				continue;
			}
			entry = order.findGroup(codes, i);
			if (entry != null)
			{
				i += entry.codes.length;
			}
			else
			{
				entry = order.find(codes[i]);
				if (last != null && entry.weights.length == 1 && entry.weights[0] == REPEAT) entry = CollationEntry.ofRepeat(codes[i], entry, last);
				i++;
			}
			__add(entry);
			if (entry.weights.length > 0) last = entry;
		}
	}

	private function __add(entry:CollationEntry):Void
	{
		if (entry.mark != 0)
		{
			if (__rules.ignoreSymbols) return;
			// the later it stands, the sooner the string comes
			marks.push(-weights.length);
			marks.push(entry.mark);
			__isAfterMark = true;
			return;
		}
		if (entry.weights.length == 0)
		{
			if (entry.diacritics.length > 0) __addDiacritic(entry.diacritics[0]);
			return;
		}
		for (i in 0...entry.weights.length)
		{
			if (__rules.ignoreSymbols && entry.weights[i] < DIGITS) continue;
			// the lowest bit of a case tells the width
			var letterCase = __rules.ignoreCharacterWidth ? entry.cases[i] & ~1 : entry.cases[i];
			var diacritic = __rules.ignoreDiacritics && !__isOwnLetter(entry.weights[i]) ? CollationOrder.USUAL : entry.diacritics[i];
			__addWeight(entry.weights[i], diacritic, letterCase);
		}
		if (entry.isKana)
		{
			kanaSizes.push(entry.isSmall ? 0 : 1);
			kanaRepeats.push(entry.repeat);
			kanaTypes.push(entry.isKatakana ? 0 : 1);
			kanaWidths.push(entry.isHalfWidth ? 0 : 1);
		}
	}

	private function __addWeight(weight:Int, diacritic:Int, letterCase:Int):Void
	{
		weights.push(weight);
		diacritics.push(diacritic);
		cases.push(letterCase);
		__isAfterMark = false;
	}

	/**
		Adds the diacritic of a combining mark to the character before it. After
		a hyphen or an apostrophe, and at the start, it stands for itself.
	**/
	private function __addDiacritic(diacritic:Int):Void
	{
		if (__rules.ignoreDiacritics && (weights.length == 0 || !__isKana(weights[weights.length - 1]))) return;
		if (__isAfterMark && !__rules.ignoreDiacritics) diacritics.push(FIRST_AFTER_MARK + diacritic);
		else if (diacritics.length == 0) diacritics.push(FIRST_ALONE + diacritic);
		else
			diacritics[diacritics.length - 1] += diacritic;
		__isAfterMark = false;
	}

	/**
		Tells whether a mark makes another letter of this one, which it does in
		kana and in the scripts of India and Ethiopia.
	**/
	private static function __isOwnLetter(weight:Int):Bool
	{
		return __isKana(weight) || weight >= FIRST_INDIC;
	}

	private static function __isKana(weight:Int):Bool
	{
		return weight >= FIRST_KANA && weight <= LAST_KANA;
	}

	private static function __getDigit(code:Int):Int
	{
		for (zero in ZEROS)
		{
			if (code >= zero && code < zero + 10) return code - zero;
		}
		return -1;
	}

	/**
		Adds a number so that it sorts by its value: the one with more digits is
		greater, once the zeros before it are gone. Gives the place after it.
	**/
	private function __addNumber(codes:Array<Int>, start:Int):Int
	{
		var end = start;
		while (end < codes.length && __getDigit(codes[end]) >= 0)
		{
			if (end == start && __getDigit(codes[start]) == 0) start++;
			end++;
		}
		__addWeight(DIGIT_ZERO, CollationOrder.USUAL, CollationOrder.USUAL);
		__addWeight(end - start, CollationOrder.USUAL, CollationOrder.USUAL);
		for (i in start...end)
		{
			__addWeight(__getDigit(codes[i]), CollationOrder.USUAL, CollationOrder.USUAL);
		}
		return end;
	}
}
#end

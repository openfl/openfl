package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	What a character, or a group of letters, sorts by. CollationData says what the
	values mean.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CollationEntry
{
	private static inline var USUAL:Int = 2;
	private static inline var UPPER_FIRST:Int = 0x12;
	private static inline var UPPER_ALL:Int = 0x1A;

	// weights, after 0x3200 in rows of eight that begin with the vowels
	private static inline var FIRST_KANA:Int = 0x3200;
	private static inline var LAST_KANA_WITH_VOWEL:Int = 0x3250;
	private static inline var FIRST_HAN:Int = 0x300000;
	private static inline var REPEATED_HAN:Int = 0x53C;

	/**
		The characters of a group of letters.
	**/
	public var codes(default, null):Array<Int>;

	public var weights(default, null):Array<Int> = [];
	public var diacritics(default, null):Array<Int> = [];
	public var cases(default, null):Array<Int> = [];

	/**
		The weight of a hyphen or apostrophe, or 0.
	**/
	public var mark(default, null):Int = 0;

	public var isKana(default, null):Bool = false;
	public var isSmall(default, null):Bool = false;
	public var isKatakana(default, null):Bool = false;
	public var isHalfWidth(default, null):Bool = false;

	/**
		0, or 1 for a mark that repeats a kana letter, or 2 for one that makes its
		sound longer.
	**/
	public var repeat(default, null):Int = 0;

	/**
		Whether this is a group of letters without a combining mark.
	**/
	public var isLetters(default, null):Bool = false;

	public function new() {}

	public function addWeight(weight:Int):Void
	{
		weights.push(weight);
		diacritics.push(USUAL);
		cases.push(USUAL);
	}

	/**
		Reads the entry at the start of a block, or its code only.
	**/
	public static function readCode(text:String):Int
	{
		var code = 0;
		for (i in 0...text.length)
		{
			var digit = text.charCodeAt(i);
			if (digit >= "0".code && digit <= "9".code) code = code * 36 + digit - "0".code;
			else if (digit >= "a".code && digit <= "z".code) code = code * 36 + digit - "a".code + 10;
			else break;
		}
		return code;
	}

	/**
		Reads an entry of CollationData into a map, once for each character it
		stands for. Gives the code of the first one.
	**/
	public static function read(text:String, lastCode:Int, to:Map<Int, CollationEntry>):Int
	{
		var fields = text.split(",");
		var code = lastCode + readCode(fields[0]);
		var count = __readField(fields, 6, 1);
		var weightStep = __readField(fields, 7, 1);
		var codeStep = __readField(fields, 8, 1);
		for (i in 0...count)
		{
			var entry = __readEntry(fields);
			if (entry.weights.length > 0) entry.weights[0] += i * weightStep;
			to.set(code + i * codeStep, entry);
		}
		return code;
	}

	/**
		Reads an entry of CollationData for a group of letters.
	**/
	public static function ofGroup(text:String):CollationEntry
	{
		var fields = text.split(",");
		var entry = __readEntry(fields);
		entry.codes = __readList(fields[0]);
		var last = entry.codes[entry.codes.length - 1];
		entry.isLetters = last < 0x300 || last > 0x36F;
		return entry;
	}

	/**
		Gives what a mark sorts by that repeats the character before it, or makes
		its sound longer.
	**/
	public static function ofRepeat(code:Int, mark:CollationEntry, last:CollationEntry):CollationEntry
	{
		if (last.weights.length > 1 || last.weights[0] == mark.weights[0]) return mark;
		var entry = new CollationEntry();
		var weight = last.weights[0];
		var isLonger = code == 0x30FC || code == 0xFF70;
		if (weight >= FIRST_HAN) weight = REPEATED_HAN;
		else if (isLonger && weight >= FIRST_KANA && weight < LAST_KANA_WITH_VOWEL) weight = FIRST_KANA + (weight & 7);
		entry.addWeight(weight);
		entry.diacritics[0] = switch (code)
		{
			case 0x3032, 0x3034, 0x309E, 0x30FE: 5;
			case 0x3005, 0x303B: 6;
			default: USUAL;
		}
		entry.repeat = isLonger ? 2 : 1;
		entry.isKana = last.isKana;
		entry.isSmall = last.isSmall;
		entry.isKatakana = last.isKatakana;
		entry.isHalfWidth = code == 0xFF70;
		return entry;
	}

	private static function __readEntry(fields:Array<String>):CollationEntry
	{
		var entry = new CollationEntry();
		entry.weights = fields.length > 1 ? __readList(fields[1]) : [];
		entry.diacritics = fields.length > 2 ? __readList(fields[2]) : [];
		entry.cases = fields.length > 3 ? __readList(fields[3]) : [];
		for (i in 0...entry.weights.length)
		{
			if (entry.diacritics.length <= i) entry.diacritics.push(USUAL);
			if (entry.cases.length <= i) entry.cases.push(USUAL);
		}
		var kana = fields.length > 4 ? fields[4] : "";
		entry.isKana = kana != "";
		entry.isSmall = kana.indexOf("s") >= 0;
		entry.isHalfWidth = kana.indexOf("w") >= 0;
		entry.isKatakana = entry.isHalfWidth || kana.indexOf("k") >= 0;
		entry.mark = __readField(fields, 5, 0);
		return entry;
	}

	private static function __readField(fields:Array<String>, index:Int, usual:Int):Int
	{
		if (index >= fields.length || fields[index] == "") return usual;
		var field = fields[index];
		return field.charAt(0) == "-" ? -readCode(field.substr(1)) : readCode(field);
	}

	private static function __readList(field:String):Array<Int>
	{
		return field == "" ? [] : [for (value in field.split("+")) readCode(value)];
	}

	/**
		Gives the entries of a group of small letters for the group in capitals,
		and for the group with a capital first.
	**/
	public function getUpperCases():Array<CollationEntry>
	{
		var upper = [for (code in codes) CaseMap.getUpperCase(code)];
		return [__withCase(upper, UPPER_ALL), __withCase([upper[0]].concat(codes.slice(1)), UPPER_FIRST)];
	}

	private function __withCase(codes:Array<Int>, letterCase:Int):CollationEntry
	{
		var entry = new CollationEntry();
		entry.codes = codes;
		entry.weights = weights;
		entry.diacritics = diacritics;
		entry.cases = [for (weight in weights) letterCase];
		entry.isLetters = isLetters;
		return entry;
	}
}
#end

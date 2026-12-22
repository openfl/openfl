package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	The order of a language's strings, for Collator on targets where no browser
	knows it.

	It compares strings as Windows does, and with that AIR: first by their letters
	alone, then by the diacritics on them, by case and width, by the kinds of
	kana, and last by where they have hyphens and apostrophes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CollationOrder
{
	// weights of characters that CollationData leaves out
	private static inline var FIRST_SYMBOL:Int = 0x2190;
	private static inline var LAST_SYMBOL:Int = 0x2BFF;
	private static inline var SYMBOLS:Int = 0xD00;
	private static inline var OTHERS:Int = 0xC000;
	private static inline var HAN:Int = 0x300000;

	/**
		The diacritic of a letter without any, and the case of a small one.
	**/
	public static inline var USUAL:Int = 2;

	private static var __blocks:Map<Int, Map<Int, CollationEntry>>;
	private static var __orders:Map<Int, CollationOrder> = new Map();

	private var __changes:Map<Int, CollationEntry> = new Map();
	private var __groups:Map<Int, Array<CollationEntry>> = new Map();
	private var __isDoubledShort:Bool = false;
	private var __isReversed:Bool = false;

	/**
		Tells whether the order of a locale's language is known.
	**/
	public static function isAvailable(name:String):Bool
	{
		for (missing in CollationData.MISSING)
		{
			if (__startsWith(name, missing)) return false;
		}
		return true;
	}

	/**
		Gives the order that the strings of a locale have.
	**/
	public static function get(name:String):CollationOrder
	{
		var index = -1;
		for (i in 0...CollationData.LANGUAGES.length)
		{
			for (language in CollationData.LANGUAGES[i].split("|")[0].split(" "))
			{
				if (__startsWith(name, language)) index = i;
			}
		}
		var order = __orders.get(index);
		if (order == null)
		{
			order = new CollationOrder(index < 0 ? null : CollationData.LANGUAGES[index]);
			__orders.set(index, order);
		}
		return order;
	}

	private static function __startsWith(name:String, part:String):Bool
	{
		return name == part || name.indexOf(part + "-") == 0;
	}

	private function new(changes:String)
	{
		if (changes == null) return;
		var parts = changes.split("|");
		__isReversed = parts[1].indexOf("r") >= 0;
		__isDoubledShort = parts[1].indexOf("d") >= 0;
		__readBlock(parts[2], __changes);
		if (parts[3] == "") return;

		var entries = [for (entry in parts[3].split(" ")) CollationEntry.ofGroup(entry)];
		// "ch" stands for "Ch" and "CH" too, but not for "cH"
		for (entry in entries)
		{
			for (group in entry.getUpperCases())
			{
				__addGroup(group);
			}
		}
		for (entry in entries)
		{
			__addGroup(entry);
		}
	}

	private function __addGroup(entry:CollationEntry):Void
	{
		var groups = __groups.get(entry.codes[0]);
		if (groups == null)
		{
			groups = [];
			__groups.set(entry.codes[0], groups);
		}
		// the longest one that fits is taken, and of two alike the later
		var i = 0;
		while (i < groups.length && groups[i].codes.length > entry.codes.length)
		{
			i++;
		}
		groups.insert(i, entry);
	}

	private static function __readBlock(block:String, to:Map<Int, CollationEntry>):Void
	{
		if (block == "") return;
		var code = 0;
		for (text in block.split(" "))
		{
			code = CollationEntry.read(text, code, to);
		}
	}

	/**
		Gives the letter group that starts at a place in a string, or `null`.
	**/
	public function findGroup(codes:Array<Int>, start:Int):CollationEntry
	{
		var groups = __groups.get(codes[start]);
		if (groups == null) return null;
		for (group in groups)
		{
			var length = group.codes.length;
			if (start + length > codes.length) continue;
			var i = 1;
			while (i < length && codes[start + i] == group.codes[i])
			{
				i++;
			}
			if (i == length) return group;
		}
		return null;
	}

	/**
		Gives the letter group whose first letter is doubled at a place in a
		string, as in "ccs" for "cs" twice, or `null`.
	**/
	public function findDoubled(codes:Array<Int>, start:Int):CollationEntry
	{
		if (!__isDoubledShort || start + 2 >= codes.length) return null;
		if (CaseMap.getLowerCase(codes[start]) != CaseMap.getLowerCase(codes[start + 1])) return null;
		return findGroup(codes, start + 1);
	}

	/**
		Gives what one character sorts by.
	**/
	public function find(code:Int):CollationEntry
	{
		var entry = __changes.get(code);
		if (entry != null) return entry;

		if (__blocks == null)
		{
			__blocks = new Map();
			for (block in CollationData.BLOCKS)
			{
				__blocks.set(CollationEntry.readCode(block) >> 8, null);
			}
		}
		var block = __blocks.get(code >> 8);
		if (block == null)
		{
			block = new Map();
			for (text in CollationData.BLOCKS)
			{
				if (CollationEntry.readCode(text) >> 8 == code >> 8) __readBlock(text, block);
			}
			__blocks.set(code >> 8, block);
		}
		entry = block.get(code);
		if (entry == null)
		{
			entry = new CollationEntry();
			entry.addWeight(__getWeight(code));
			block.set(code, entry);
		}
		return entry;
	}

	private static function __getWeight(code:Int):Int
	{
		if (code >= FIRST_SYMBOL && code <= LAST_SYMBOL) return SYMBOLS + code - FIRST_SYMBOL;
		// the Han characters come last, first those that Unicode had first, and before them the Korean syllables
		if (code >= 0xAC00 && code < 0xD7A4) return HAN - 0x10000 + code;
		if (code >= 0x3400 && code < 0x4DC0) return HAN + 0x10000 + code;
		var isHan = (code >= 0x4E00 && code < 0xA000) || (code >= 0xF900 && code < 0xFB00) || (code >= 0x20000 && code < 0x40000);
		return (isHan ? HAN : OTHERS) + code;
	}

	/**
		Compares two strings: gives -1, 0 or 1.
	**/
	public function compare(string1:String, string2:String, rules:CollationRules):Int
	{
		// even a character that counts for nothing is more than an empty string
		if (string1 == "" || string2 == "") return (string1 == "" ? 0 : 1) - (string2 == "" ? 0 : 1);

		var key1 = new CollationKey(string1, this, rules);
		var key2 = new CollationKey(string2, this, rules);
		var result = __compareLists(key1.weights, key2.weights);
		if (result == 0)
		{
			if (__isReversed)
			{
				key1.diacritics.reverse();
				key2.diacritics.reverse();
			}
			result = __compareLists(__trim(key1.diacritics), __trim(key2.diacritics));
		}
		if (result == 0 && !rules.ignoreCase) result = __compareLists(__trim(key1.cases), __trim(key2.cases));
		if (result == 0) result = __compareLists(key1.kanaSizes, key2.kanaSizes);
		if (result == 0) result = __compareLists(key1.kanaRepeats, key2.kanaRepeats);
		if (result == 0 && !rules.ignoreKanaType) result = __compareLists(key1.kanaTypes, key2.kanaTypes);
		if (result == 0 && !rules.ignoreCharacterWidth) result = __compareLists(key1.kanaWidths, key2.kanaWidths);
		if (result == 0) result = __compareLists(key1.marks, key2.marks);
		return result;
	}

	private static function __trim(list:Array<Int>):Array<Int>
	{
		while (list.length > 0 && list[list.length - 1] == USUAL)
		{
			list.pop();
		}
		return list;
	}

	private static function __compareLists(list1:Array<Int>, list2:Array<Int>):Int
	{
		var i = 0;
		while (i < list1.length && i < list2.length)
		{
			if (list1[i] != list2[i]) return list1[i] < list2[i] ? -1 : 1;
			i++;
		}
		return list1.length == list2.length ? 0 : (list1.length < list2.length ? -1 : 1);
	}
}
#end

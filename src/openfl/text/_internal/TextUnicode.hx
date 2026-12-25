package openfl.text._internal;

#if !flash
/**
	What every step of text layout has to know about characters.

	The text is a list of UTF-16 units, as positions in the text are counted in
	them on every target. A `String` is read and written here only, since it is
	UTF-8 on Neko.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextUnicode
{
	// Each run is its length in base 36, if that is not 1, and the class of its
	// characters: A for one that stands by itself, M for a mark. The runs start at
	// U+0000, and the class of the last one goes on. Generated from Unicode 16
	private static var MARKS:String = "lcA34M7nA7M7bA19MAMA2MA2MA9M1sAbM1cAlMgAM2tA7M2A6M2A2MA4MzAMuAtM2hAbM1mA9M9AMoA4MA9MA3MA7M15A5M1lA9M16AoMAxM1iA3MAiMA7MaA2MtA4M1jA"
		+ "MAgM9A5M6A4MoA7M1jAtMnA2M3AMbA4M1jAMAiMiA4MkAbM1jAMAuM6A4MsAM1nAiM7AfMqA5M1jAMAqMaA4MrA3M1kAMAvM5A4MdAhM1jA2MAgM9AMaA4MrA4M1xAsMcA"
		+ "2M1pAMAcM8A8M2qAMAaMbA8M20A2MrAMAMAM4A2M1dAkMA2M5A1dM8AM2uAbMA6MnA4M4A3MgA4MdAMA3M6AMfAMjjA3MqaAdMjA3MtAeMiAeM1gAwM9A3M17A3MAM39A2"
		+ "MyAM3aAwM5zA7M1jAcMAM2ArM1cA2dM1bAhM12A9McA3MuAdM1kAmM14AnM45A3MAlM4AM6AM2A3M5iA1sMekA2M5eA1cM2cvA3M3xAM2oAwMfeA6M2xA2Mn9wA4MAaMwA"
		+ "2M28A2M7kAM3AM4AMnA5M4A4M28A2M1eAqMiAiMdAM12A8MpAoMxA4M1bAeM10AM1vAnM3AM8A4M18AM1fAMA3M2A2M5A2MAM15A5M5AcM6aA8MA4Mfn2AMkhAgMgAgMa6"
		+ "A2MgtA3nM2oAM45AaM1a9AfM14A8M4lA6MftAcM1lA5M8tA2M27A4M1yAbM1dA4M3eA3M1hAfM15AM2A2MaA4M19AbM7AbM1fA3M10AfMfA2M18AMcA3M1cAeM8A4MA2M2"
		+ "kAcM6AM2A1rM2nAhMgA5M1iA2MAiM7A6M5AuM1kApMAMeAvM1hAiMnAM29AkM6jAiMrA10M1cAhM2yAdM2tA3M2AeM70AfM6tAfMAMA2M3xAgM3AsMAaM14A7MA4M8A9MA"
		+ "bM1aAgMb9AhM2aA32M1dAlMA9M1mAeM9nA4M9A2MAM1cAfMnA2eM428AM6ApM8u6AiM1xcA5M1nA7Mt4AMA1uM29AsMf4tA2M3mpA28MetA5M3A6M8A8M2A7MuA4M44A3M"
		+ "1izA1jM4A1eM8AMeAMmAv9M74A1cM2nA35M1cA7MafAiM18A4Me4A4M72A2MkgA1cM1wA7MgzhxA1edcM";

	private static var __marks:Array<Int>;

	/**
		The code point at an index, which is that of the whole surrogate pair if
		the index is at its start. A surrogate by itself is returned as it is.
	**/
	public static function getCodePoint(units:Array<Int>, index:Int):Int
	{
		var unit = units[index];

		if (isSurrogatePair(units, index))
		{
			return 0x10000 + ((unit - 0xD800) << 10) + (units[index + 1] - 0xDC00);
		}

		return unit;
	}

	/**
		The text of the units from `start` up to `end`.
	**/
	public static function getString(units:Array<Int>, start:Int, end:Int):String
	{
		var buffer = new StringBuf();
		var i = start;

		while (i < end)
		{
			#if (neko || (cpp && disable_unicode_strings) || hl)
			var code = units[i];

			if (i + 1 < end && isSurrogatePair(units, i))
			{
				code = getCodePoint(units, i);
				i++;
			}
			#end

			#if (neko || (cpp && disable_unicode_strings))
			if (code < 0x80)
			{
				buffer.addChar(code);
			}
			else
			{
				if (code < 0x800)
				{
					buffer.addChar(0xC0 | (code >> 6));
				}
				else
				{
					if (code < 0x10000)
					{
						buffer.addChar(0xE0 | (code >> 12));
					}
					else
					{
						buffer.addChar(0xF0 | (code >> 18));
						buffer.addChar(0x80 | ((code >> 12) & 0x3F));
					}

					buffer.addChar(0x80 | ((code >> 6) & 0x3F));
				}

				buffer.addChar(0x80 | (code & 0x3F));
			}
			#elseif hl
			// HashLink throws an error for half of a pair
			buffer.addChar(code >= 0xD800 && code < 0xE000 ? 0xFFFD : code);
			#else
			buffer.add(String.fromCharCode(units[i]));
			#end

			i++;
		}

		return buffer.toString();
	}

	/**
		The UTF-16 units of a text, on every target. `null` has none.
	**/
	public static function getUnits(text:String):Array<Int>
	{
		var units:Array<Int> = [];

		if (text == null) return units;

		var length = text.length;

		#if (neko || (cpp && disable_unicode_strings))
		var i = 0;

		while (i < length)
		{
			var code = StringTools.fastCodeAt(text, i++);

			if (code < 0x80)
			{
				units.push(code);
				continue;
			}

			var more = code >= 0xF0 && code < 0xF8 ? 3 : code >= 0xE0 && code < 0xF0 ? 2 : code >= 0xC0 && code < 0xE0 ? 1 : 0;
			var valid = more > 0 && i + more <= length;

			if (valid)
			{
				code &= 0x3F >> more;

				for (j in 0...more)
				{
					var next = StringTools.fastCodeAt(text, i + j);

					if (next & 0xC0 != 0x80)
					{
						valid = false;
						break;
					}

					code = (code << 6) | (next & 0x3F);
				}
			}

			if (!valid || code > 0x10FFFF)
			{
				units.push(0xFFFD);
				continue;
			}

			i += more;

			if (code >= 0x10000)
			{
				units.push(0xD800 + ((code - 0x10000) >> 10));
				units.push(0xDC00 + ((code - 0x10000) & 0x3FF));
			}
			else
			{
				units.push(code);
			}
		}
		#else
		for (i in 0...length)
		{
			units.push(StringTools.fastCodeAt(text, i));
		}
		#end

		return units;
	}

	/**
		Whether the character is drawn on the one before it, and is part of the
		same atom: a combining mark, a vowel sign that follows its letter, a
		variation selector, and the zero width joiner and non-joiner.

		In AIR 32 the skin tone of an emoji and the emoji after a joiner are atoms
		of their own, although newer versions of Unicode join them.
	**/
	public static function isMark(codePoint:Int):Bool
	{
		if (codePoint < 0x300) return false;

		if (__marks == null)
		{
			__marks = __readTable(MARKS);
		}

		// M
		return __getClass(__marks, codePoint) == 13;
	}

	/**
		Whether the character is a space that a line can end after, and that is not
		drawn. The spaces that hold a line together are not, nor is a tab.
	**/
	public static function isSpace(codePoint:Int):Bool
	{
		return codePoint == 0x20
			|| (codePoint >= 0x2000 && codePoint <= 0x200B && codePoint != 0x2007)
			|| codePoint == 0x3000
			|| codePoint == 0x1680
			|| codePoint == 0x205F;
	}

	/**
		Whether the unit at the index and the next one are one code point.
	**/
	public static inline function isSurrogatePair(units:Array<Int>, index:Int):Bool
	{
		return units[index] & 0xFC00 == 0xD800 && index + 1 < units.length && units[index + 1] & 0xFC00 == 0xDC00;
	}

	/**
		The class of a character in a table, as its place in the alphabet.
	**/
	@:noCompletion private static function __getClass(table:Array<Int>, codePoint:Int):Int
	{
		var key = (codePoint << 5) | 31;
		var low = 0;
		var high = table.length - 1;

		while (low < high)
		{
			var middle = (low + high + 1) >> 1;

			if (table[middle] <= key)
			{
				low = middle;
			}
			else
			{
				high = middle - 1;
			}
		}

		return table[low] & 31;
	}

	/**
		Reads the runs of a table into a sorted list, where each has the code point
		it starts at above the five bits of its class.
	**/
	@:noCompletion private static function __readTable(runs:String):Array<Int>
	{
		var table:Array<Int> = [];
		var start = 0;
		var length = 0;

		for (i in 0...runs.length)
		{
			var code = StringTools.fastCodeAt(runs, i);

			if (code >= 0x61)
			{
				length = length * 36 + code - 0x61 + 10;
			}
			else if (code >= 0x40)
			{
				table.push((start << 5) | (code & 31));
				start += length == 0 ? 1 : length;
				length = 0;
			}
			else
			{
				length = length * 36 + code - 0x30;
			}
		}

		return table;
	}
}
#end

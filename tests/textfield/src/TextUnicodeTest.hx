package;

import openfl.text._internal.TextBidi;
import openfl.text._internal.TextBreaks;
import openfl.text._internal.TextUnicode;
import utest.Assert;
import utest.Test;

/**
	Texts are lists of UTF-16 units here, with letters for what is ASCII, so that a
	test reads the same on every target. Unless a test says otherwise, what it
	expects is what AIR 32 gives in the lines of a TextBlock.
**/
class TextUnicodeTest extends Test
{
	public function test_getUnits()
	{
		same([], TextUnicode.getUnits(null));
		same([], TextUnicode.getUnits(""));
		same([0x61, 0xE9, 0x5D0, 0x6587, 0xD83D, 0xDE00, 0x62], TextUnicode.getUnits("aé\u05D0\u6587\u{1F600}b"));
	}

	public function test_getString()
	{
		var text = "aé\u05D0\u6587\u{1F600}b";
		var units = TextUnicode.getUnits(text);

		Assert.equals(text, TextUnicode.getString(units, 0, units.length));
		Assert.equals("\u05D0\u6587", TextUnicode.getString(units, 2, 4));
		Assert.equals("\u{1F600}", TextUnicode.getString(units, 4, 6));
		Assert.equals("", TextUnicode.getString(units, 3, 3));
	}

	public function test_getCodePoint()
	{
		var units = [0x61, 0xD83D, 0xDE00, 0xD83D];

		Assert.equals(0x61, TextUnicode.getCodePoint(units, 0));
		Assert.equals(0x1F600, TextUnicode.getCodePoint(units, 1));
		Assert.equals(0xDE00, TextUnicode.getCodePoint(units, 2));
		Assert.equals(0xD83D, TextUnicode.getCodePoint(units, 3));
	}

	public function test_isMark()
	{
		for (code in [0x301, 0x5B0, 0x64E, 0x93F, 0x94D, 0xE33, 0xE49, 0x200C, 0x200D, 0x20E3, 0x3099, 0xFE0F, 0xFF9E, 0xE0100])
		{
			Assert.isTrue(TextUnicode.isMark(code), "U+" + StringTools.hex(code));
		}

		for (code in [0x20, 0x61, 0xAD, 0x5D0, 0xE32, 0x200B, 0x200E, 0x2060, 0x6587, 0xFEFF, 0x1F3FD, 0x1F600])
		{
			Assert.isFalse(TextUnicode.isMark(code), "U+" + StringTools.hex(code));
		}
	}

	public function test_isSpace()
	{
		for (code in [0x20, 0x2003, 0x2009, 0x200B, 0x3000])
		{
			Assert.isTrue(TextUnicode.isSpace(code), "U+" + StringTools.hex(code));
		}

		for (code in [0x09, 0x0A, 0x61, 0xA0, 0x2007, 0x202F, 0x2060])
		{
			Assert.isFalse(TextUnicode.isSpace(code), "U+" + StringTools.hex(code));
		}
	}

	public function test_getLevels_latin()
	{
		levels("0000000", "a (1) b", 0);
		levels("2222222", "a (1) b", 1);
	}

	public function test_getLevels_numbers()
	{
		// after a Hebrew letter, and after an Arabic one
		levels("1222211110", ["\\u05E9", "4,56", " ", "+", " ", "\\u05E9", "!"], 0);
		levels("112221", ["\\u0645", " ", "7", "\\u0661", "\\u0662", "\\u0645"], 0);
		levels("1112121", ["\\u0645", " +", "7", " ", "9", "%"], 1);
	}

	public function test_getLevels_brackets()
	{
		// the brackets take the direction of the paragraph if there is some of it in them
		levels("0000100", ["a (", " ", "\\u05D0", ") "], 0);
		levels("10000", ["\\u05D0", " (a)"], 0);
		levels("11121", ["\\u05D0", " (a)"], 1);
		levels("11111", ["\\u05D0", " (", "\\u05D1", ")"], 0);
		levels("010000", ["(", "\\u05D0", " b) "], 0);
	}

	public function test_getLevels_controls()
	{
		// an embedding, an override and an isolate
		levels("001112100", ["a ", "\\u202B", "\\u05D0", " b", "\\u202C", " c"], 0);
		levels("0111110", ["a", "\\u202E", "12b", "\\u202C", "c"], 0);
		levels("00011200", ["a ", "\\u2067", "\\u05D0", " b", "\\u2069", " "], 0);
		levels("21211", ["a", "\\u2066", "b", "\\u2069", "\\u05D0"], 1);
	}

	public function test_getLevels_invisible()
	{
		// AIR leaves a soft hyphen at the level of its embedding, and UAX 9 does not
		levels("101", ["\\u05D0", "\\u00AD", "\\u05D1"], 0);
		// a joiner belongs to its letter, which is not so in AIR
		levels("111", ["\\u0645", "\\u200C", "\\u0645"], 0);
	}

	public function test_getLevels_lineEnd()
	{
		// a line end is as neutral as the exclamation mark before it, between two letters
		levels("001111", ["a ", "\\u05D0", "!\n", "\\u05D0"], 0);
		// each paragraph by itself
		var units = read(["a ", "\\u05D0", "!\n", "\\u05D0"]);
		Assert.equals("00100", TextBidi.getLevels(units, 0, 5, 0).join(""));
		Assert.equals("1", TextBidi.getLevels(units, 5, 6, 0).join(""));
	}

	public function test_getLevels_supplementary()
	{
		levels("0111100", ["a", "\\uD802", "\\uDD00", "\\uD802", "\\uDD01", "b "], 0);
	}

	public function test_getVisualOrder()
	{
		same([], TextBidi.getVisualOrder([]));
		same([0, 1, 2], TextBidi.getVisualOrder([0, 0, 0]));
		same([2, 1, 0], TextBidi.getVisualOrder([1, 1, 1]));
		same([0, 3, 2, 1, 4], TextBidi.getVisualOrder([0, 1, 1, 1, 0]));
		// a number in Hebrew in English, and English in a Hebrew paragraph
		same([0, 5, 3, 4, 2, 1, 6], TextBidi.getVisualOrder([0, 1, 1, 2, 2, 1, 0]));
		same([4, 2, 3, 1, 0], TextBidi.getVisualOrder([1, 1, 2, 2, 1]));
		same([0, 1, 2], TextBidi.getVisualOrder([2, 2, 2]));
	}

	public function test_getMirror()
	{
		// of Unicode's BidiMirroring.txt
		var pairs = [
			[0x28, 0x29], [0x3C, 0x3E], [0x5B, 0x5D], [0x7B, 0x7D], [0xAB, 0xBB], [0x2039, 0x203A], [0x2264, 0x2265], [0x298D, 0x2990],
			[0x298F, 0x298E], [0x2993, 0x2994], [0x300C, 0x300D], [0x3010, 0x3011], [0xFF08, 0xFF09], [0xFF5B, 0xFF5D]
		];

		for (pair in pairs)
		{
			Assert.equals(pair[1], TextBidi.getMirror(pair[0]));
			Assert.equals(pair[0], TextBidi.getMirror(pair[1]));
		}

		Assert.equals(0x61, TextBidi.getMirror(0x61));
		Assert.equals(0x201C, TextBidi.getMirror(0x201C));
	}

	public function test_getAtoms()
	{
		atoms("0 1 3 4", ["a", "\\uD83D", "\\uDE00", "b", "c"]);
		atoms("0 2 3", ["e", "\\u0301", "x", "y"]);
		atoms("0 1 3 4", ["a", "\r\n", "\r", "b"]);
		// a mark on a space, and one that has nothing to be on
		atoms("0 2", [" ", "\\u0301", "a"]);
		atoms("0 1 2", ["\t", "\\u0301", "a"]);
		// a Hangul syllable of three letters and one of two
		atoms("0 3", ["\\u1112", "\\u1161", "\\u11AB", "\\u1100", "\\u1173"]);
		// Thai, and conjuncts of Devanagari, which do not join another script
		atoms("0 1", ["\\u0E01", "\\u0E19", "\\u0E49", "\\u0E33"]);
		atoms("0 2", ["\\u0939", "\\u093F", "\\u0928", "\\u094D", "\\u0926", "\\u0940"]);
		atoms("0 2", ["\\u0915", "\\u094D", "\\u0995"]);
	}

	public function test_getAtoms_emoji()
	{
		// unlike in newer versions of Unicode, a joiner and a skin tone do not make one of two
		atoms("0 3", ["\\uD83D", "\\uDC68", "\\u200D", "\\uD83D", "\\uDC69"]);
		atoms("0 2", ["\\uD83D", "\\uDC4D", "\\uD83C", "\\uDFFD"]);
		// and flags that follow each other are one
		atoms("0 8", ["\\uD83C", "\\uDDE9", "\\uD83C", "\\uDDEA", "\\uD83C", "\\uDDE9", "\\uD83C", "\\uDDEA", "a"]);
		atoms("0 3", ["1", "\\uFE0F", "\\u20E3", "a"]);
	}

	public function test_getAtoms_range()
	{
		same([1, 2, 4], TextBreaks.getAtoms(read(["abc", "\\u0301", "d", "e"]), 1, 5));
	}

	public function test_canBreakBefore_spaces()
	{
		breaks("a |b  |c");
		breaks("a\t|b");
		breaks("a\t\t|b");
		breaks(["a", "\\u00A0", "b"]);
		breaks(["a", "\\u2060", "b"]);
		breaks(["a", "\\u200B", "|b"]);
		breaks(["a", "\\u3000", "|b"]);
		// nor before what closes, whatever is before it
		breaks("a / |b ! |c");
		breaks("( a) |b");
	}

	public function test_canBreakBefore_hyphens()
	{
		breaks("a-|b |-|b |a-1 |-5 |x--|y");
		breaks(["a", "\\u00AD", "|b"]);
		breaks(["a", "\\u2013", "|b", "\\u2010", "|c", "\\u2011", "d"]);
		breaks(["a", "|\\u2014", "|b", "|\\u2014", "\\u2014", "|b"]);
		// a hyphen in a Hebrew word
		breaks(["\\u05D0", "-", "\\u05D1"]);
	}

	public function test_canBreakBefore_stops()
	{
		breaks("a.b |a,b |a:b |a;b");
		breaks("a/|b |1/2 |a!|b |a?|b |1.5 |x.|5");
		breaks("f(x) |a[1] |[a]|[b] |a}|b");
		breaks("a\"b\"c |'d'");
		breaks(["a", "\\u2026", "|b"]);
	}

	public function test_canBreakBefore_numbers()
	{
		breaks("$5 |5$ |5% |%5 |1+2 |a|% |%a |a|$ |$a |$|$");
		// a sign goes with a bracket only if there is a number in it
		breaks("$(5) |$|(a)");
	}

	public function test_canBreakBefore_eastAsia()
	{
		breaks(["\\u4E2D", "|\\u6587", "\\u3001", "|\\u300C", "\\u6587", "\\u300D", "|\\u6587", "\\u3002"]);
		// small kana and the mark of a long vowel do not begin a line
		breaks(["\\u304B", "\\u3063", "|\\u305F", "|\\u30AB", "\\u30FC", "|\\u30AB"]);
		breaks(["a", "|\\u6587", "|1", "|\\u6587"]);
		breaks(["\\uD55C", "|\\uAD6D"]);
		// Thai needs a dictionary
		breaks(["\\u0E20", "\\u0E32", "\\u0E29", "\\u0E32"]);
	}

	public function test_canBreakBefore_objects()
	{
		// a GraphicElement is U+FDEF in the text of its block
		breaks(["a", "|\\uFDEF", "|\\uFDEF", "|b"]);
		breaks(["(", "\\uFDEF", ")"]);
		breaks(["a", "|\\uFDEF", "."]);
		breaks(["a", "\\u00A0", "\\uFDEF"]);
		breaks(["a", "|\\uFFFC", "|b"]);
	}

	public function test_canBreakBefore_ends()
	{
		var units = read("ab");

		Assert.isFalse(TextBreaks.canBreakBefore(units, 0));
		Assert.isFalse(TextBreaks.canBreakBefore(units, 2));
		Assert.isFalse(TextBreaks.canBreakBefore([], 0));
		breaks("a\n|b\r|c\r\n|\n|d");
	}

	public function test_isMandatoryBreak()
	{
		var units = read(["a\nb\rc\r\n", "\\u2028", "\\u2029", "\\u0085", "\\u000B", "\\u000C", "\t \r"]);
		var found = [for (i in 0...units.length) if (TextBreaks.isMandatoryBreak(units, i)) i];

		same([1, 3, 6, 7, 8, 9, 10, 11, 14], found);
	}

	public function test_isWordBoundary()
	{
		words("ab| |cd|.|");
		words("don't| |a.b| |1,5| |1.5| |a|,|b");
		words("a_1| |a|-|b| |a|/|b| |a:b| |1|:|5");
		words(["a", "\\u00AD", "b"]);
		words(["a", "\\u2019", "b"]);
		words(["\\u30AB", "\\u30BF", "|\\u3072", "|\\u3089", "|\\u6F22", "|\\u5B57"]);
		words(["\\uD55C", "\\uAD6D", "| "]);
		words(["\\u0E20", "|\\u0E32"]);
		// a quotation mark between Hebrew letters, which is no boundary between others
		words(["\\u05D0", "\"", "\\u05D1"]);
		words("a|\"|b");
		words("a|\n|b");
	}

	public function test_isWordBoundary_ends()
	{
		var units = read("ab");

		Assert.isTrue(TextBreaks.isWordBoundary(units, 0));
		Assert.isTrue(TextBreaks.isWordBoundary(units, 2));
	}

	private function atoms(expected:String, text:Dynamic, ?pos:haxe.PosInfos)
	{
		var units = read(text);
		Assert.equals(expected, TextBreaks.getAtoms(units, 0, units.length).join(" "), pos);
	}

	private function breaks(text:Dynamic, ?pos:haxe.PosInfos)
	{
		marked(text, TextBreaks.canBreakBefore, pos);
	}

	private function levels(expected:String, text:Dynamic, paragraphLevel:Int, ?pos:haxe.PosInfos)
	{
		var units = read(text);
		Assert.equals(expected, TextBidi.getLevels(units, 0, units.length, paragraphLevel).join(""), pos);
	}

	/** Compares the places that a "|" in the text is at with those that the function is true for. **/
	private function marked(text:Dynamic, check:Array<Int>->Int->Bool, pos:haxe.PosInfos)
	{
		var units:Array<Int> = [];
		var expected:Array<Int> = [];

		for (unit in read(text))
		{
			if (unit == "|".code) expected.push(units.length);
			else units.push(unit);
		}

		var found = [for (i in 1...units.length) if (check(units, i)) i];
		if (expected.length > 0 && expected[expected.length - 1] == units.length) expected.pop();

		Assert.equals(expected.join(" "), found.join(" "), pos);
	}

	/** The units of a text, or of a list of texts where "\\u0041" is the unit 0x41. **/
	private function read(text:Dynamic):Array<Int>
	{
		var parts:Array<String> = #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (text, String) ? [text] : text;
		var units:Array<Int> = [];

		for (part in parts)
		{
			var i = 0;

			while (i < part.length)
			{
				if (part.charAt(i) == "\\" && part.charAt(i + 1) == "u")
				{
					units.push(Std.parseInt("0x" + part.substr(i + 2, 4)));
					i += 6;
				}
				else
				{
					units.push(part.charCodeAt(i++));
				}
			}
		}

		return units;
	}

	private function same(expected:Array<Int>, actual:Array<Int>, ?pos:haxe.PosInfos)
	{
		Assert.equals(expected.join(" "), actual.join(" "), pos);
	}

	private function words(text:Dynamic, ?pos:haxe.PosInfos)
	{
		marked(text, TextBreaks.isWordBoundary, pos);
	}
}

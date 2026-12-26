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

	public function test_getString_sizes()
	{
		// the first and the last characters of each length in UTF-8
		var texts = ["\u007F", "\u0080", "\u07FF", "\u0800", "\uFFFD", "\u{10000}", "\u{10FFFF}"];
		var units = [[0x7F], [0x80], [0x7FF], [0x800], [0xFFFD], [0xD800, 0xDC00], [0xDBFF, 0xDFFF]];
		for (i in 0...texts.length)
		{
			same(units[i], TextUnicode.getUnits(texts[i]));
			Assert.equals(texts[i], TextUnicode.getString(units[i], 0, units[i].length));
		}

		// the end cuts a pair in two
		Assert.equals(TextUnicode.getString([0xD83D], 0, 1), TextUnicode.getString([0xD83D, 0xDE00], 0, 1));
	}

	#if neko
	/** Each byte that is no part of a character is one that is unknown. **/
	public function test_getUnits_invalid()
	{
		for (bytes in [
			"61 FF 62: 61 FFFD 62",
			"80: FFFD",
			"80 80: FFFD FFFD",
			"BF BF: FFFD FFFD",
			"C0 80: 0",
			"C3 A9: E9",
			"C3: FFFD",
			"C3 61: FFFD 61",
			"DF BF 61: 7FF 61",
			"E0 A0 80: 800",
			"E0 A0: FFFD FFFD",
			"E1 80 61: FFFD FFFD 61",
			"EF BF BF 61: FFFF 61",
			"F0 90 80 80: D800 DC00",
			"F0 90 80: FFFD FFFD FFFD",
			"F4 8F BF BF: DBFF DFFF",
			"F4 90 80 80: FFFD FFFD FFFD FFFD",
			"F7 BF BF BF: FFFD FFFD FFFD FFFD",
			"F8 88 80 80 80: FFFD FFFD FFFD FFFD FFFD"
		])
		{
			var parts = bytes.split(": ");
			var text = [for (byte in hex(parts[0])) String.fromCharCode(byte)].join("");
			Assert.equals(parts[1], [for (unit in TextUnicode.getUnits(text)) StringTools.hex(unit)].join(" "), bytes);
		}
	}
	#end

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
		for (code in [0x300, 0x301, 0x36F, 0x5B0, 0x64E, 0x93F, 0x94D, 0xE33, 0xE49, 0x200C, 0x200D, 0x20E3, 0x3099, 0xFE0F, 0xFF9E, 0xE0100])
		{
			Assert.isTrue(TextUnicode.isMark(code), "U+" + StringTools.hex(code));
		}

		for (code in [0x20, 0x61, 0xAD, 0x2FF, 0x370, 0x5D0, 0xE32, 0x200B, 0x200E, 0x2060, 0x6587, 0xFEFF, 0x1F3FD, 0x1F600])
		{
			Assert.isFalse(TextUnicode.isMark(code), "U+" + StringTools.hex(code));
		}
	}

	public function test_isSpace()
	{
		for (code in [0x20, 0x1680, 0x2000, 0x2003, 0x2006, 0x2008, 0x2009, 0x200B, 0x205F, 0x3000])
		{
			Assert.isTrue(TextUnicode.isSpace(code), "U+" + StringTools.hex(code));
		}

		for (code in [0x09, 0x0A, 0x1F, 0x21, 0x61, 0xA0, 0x1FFF, 0x2007, 0x200C, 0x202F, 0x2060])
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

	public function test_getLevels_oneScript()
	{
		levels("11", ["\\u05D0\\u05D1"], 0);
		levels("11", ["\\u0627\\u0628"], 0);
		levels("22", ["\\u0661\\u0662"], 0);
	}

	public function test_getLevels_pairs()
	{
		// quotes and comparisons are mirrored, but are no pairs
		for (pair in ["( )", "{ }", "\\uFF08 \\uFF09", "\\u3008 \\u3009", "\\u2329 \\u232A", "\\u2329 \\u3009", "\\u3008 \\u232A", "\\u300C \\u300D"])
		{
			levels("1010001", ["\\u05D0", pair.split(" ")[0], "\\u05D1", " a", pair.split(" ")[1], "\\u05D0"], 0);
		}
		for (pair in ["\\u00AB \\u00BB", "\\u2264 \\u2265", "< >", "\\u300C \\u300F", ") )"])
		{
			levels("1110001", ["\\u05D0", pair.split(" ")[0], "\\u05D1", " a", pair.split(" ")[1], "\\u05D0"], 0);
		}
		// any number of them can be open
		for (count in [63, 64, 100])
		{
			var open = [for (i in 0...count) "("].join(""), close = [for (i in 0...count) ")"].join("");
			levels("1" + open.split("(").join("0") + "100" + close.split(")").join("0") + "1", ["\\u05D0", open, "\\u05D1", " a", close, "\\u05D0"], 0);
		}
		// a mark goes with its bracket, which is not so in AIR
		levels("111110", ["\\u05D0", "(", "\\u05D1", ")", "\\u0301", "a"], 0);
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

	// A letter, the sign of its script that joins, and what follows it: the first and the last that each script joins, and those beside them
	public function test_getAtoms_conjuncts()
	{
		var scripts = [
			"915 94D: |914 915 939 93A 957 958 961 962 |97A 97B 97F",
			"995 9CD: |994 995 9B9 |9BA 9CE |9CF 9DC 9E1 9E2 |9EF 9F0 9F1 |9F2",
			"A15 A4D: |A14 A15 A39 |A3A A59 A5E |A5F",
			"A95 ACD: |A94 A95 AB9 |ABA |ADF AE0 AE1 AE2",
			"B15 B4D: |B14 B15 B39 |B3A B5C B5F |B60 |B70 B71 |B72",
			"B95 BCD: |B94 B95 BB9 |BBA",
			"C15 C4D: |C14 C15 C39 |C3A C60 C61 C62",
			"C95 CCD: |C94 C95 CB9 |CBA |CDD CDE CE1 CE2",
			"D15 D4D: |D14 D15 D39 |D3A |D5F D60 D61 D62",
			"D9A DCA: |D99 D9A DC6 |DC7",
			"1000 1039: 1000 1020 |1021 |104F 1050 1055 1056",
			"1780 17D2: 1780 17A2 |17A3",
			"1B13 1B44: |1B12 1B13 1B33 1B34 1B45 1B4B |1B4C"
		];
		for (script in scripts)
		{
			var parts = script.split(": "), units = hex(parts[0]);
			for (after in parts[1].split(" "))
			{
				var isApart = after.charAt(0) == "|", unit = hex(isApart ? after.substr(1) : after)[0];
				Assert.equals(isApart ? "0 2" : "0", TextBreaks.getAtoms([units[0], units[1], unit], 0, 3).join(" "), script + ", " + after);
			}
		}
		// marks may be between them, and there has to be something before the sign
		for (text in ["915 94D 301 915", "915 301 94D 915", "94D |915", "61 94D 915"]) atomsOf(text);
	}

	// Which of these letters of Hangul, the first and the last of each kind, and which beside them make one atom with the next
	public function test_getAtoms_hangul()
	{
		var letters = hex("10FF 1100 115F 1160 11A7 11A8 11FF 1200 A95F A960 A97C A97D ABFF AC00 AC01 AC1B AC1C D7A3 D7A4 D7AF D7B0 D7C6 D7C7 D7CA D7CB D7FB D7FC");
		var joins = [
			"...........................",
			".1111....11..11111..11.....",
			".1111....11..11111..11.....",
			"...1111.............11..11.",
			"...1111.............11..11.",
			".....11.................11.",
			".....11.................11.",
			"...........................",
			"...........................",
			".1111....11..11111..11.....",
			".1111....11..11111..11.....",
			"...........................",
			"...........................",
			"...1111.............11..11.",
			".....11.................11.",
			".....11.................11.",
			"...1111.............11..11.",
			".....11.................11.",
			"...........................",
			"...........................",
			"...1111.............11..11.",
			"...1111.............11..11.",
			"...........................",
			"...........................",
			".....11.................11.",
			".....11.................11.",
			"..........................."
		];
		for (i in 0...letters.length)
		{
			var found = [for (letter in letters) TextBreaks.getAtoms([letters[i], letter], 0, 2).length == 1 ? "1" : "."].join("");
			Assert.equals(joins[i], found, "after U+" + StringTools.hex(letters[i]));
		}
	}

	// Which marks and joiners go with which characters before them
	public function test_getAtoms_marks()
	{
		var bases = hex("61 1D400 20000 9 A D 2028 85 200B 200C 200D 2060 FEFF AD A0 20 3000 E33 E01 AC00 1100 FFFC 202A 2069 61C 200E 2D"), marks = hex("301 E33 E49 200C 200D FE0F 20DD 1F3FD E0100 2FF 300");
		var joins = [
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"...........",
			"1111111.1.1",
			"1111111.1.1",
			"...........",
			"...........",
			"...........",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"1111111.1.1",
			"...........",
			"...........",
			"...........",
			"...........",
			"1111111.1.1"
		];
		join(joins, bases, marks);
		// the letters of flags, and what is beside them
		var flags = hex("1F1E5 1F1E6 1F1FF 1F200");
		join(["....", ".11.", ".11.", "...."], flags, flags);
	}

	private function join(expected:Array<String>, bases:Array<Int>, marks:Array<Int>, ?pos:haxe.PosInfos)
	{
		for (i in 0...bases.length)
		{
			var found = [
				for (mark in marks)
				{
					var units = getUnits(bases[i]).concat(getUnits(mark));
					TextBreaks.getAtoms(units, 0, units.length).length == 1 ? "1" : ".";
				}
			].join("");
			Assert.equals(expected[i], found, "after U+" + StringTools.hex(bases[i]), pos);
		}
	}

	private function getUnits(code:Int):Array<Int>
	{
		return code < 0x10000 ? [code] : [0xD800 + ((code - 0x10000) >> 10), 0xDC00 + ((code - 0x10000) & 0x3FF)];
	}

	// The levels of the atoms of random texts in a paragraph from left to right
	public function test_getLevels_random()
	{
		var texts = [
			"5B 2F 301 29 2068 2068 628" => "000023",
			"2067 5D1 61 26 28 2068 31 31 26 25" => "0121112222",
			"FFFC 663 2F" => "020",
			"300D 2068 300D 5D1 2069 24 26 33 32 2D 33 29" => "001100000000",
			"5D1 300D 3A 202E 31" => "11111",
			"AC00 11A8 20DD 58A 62 78 2D" => "00000",
			"5D1 2068 7D" => "102",
			"7B 2068 29 3A 2069 628 21 7B 20 5B" => "0022010000",
			"202D 661 628" => "222",
			"29 33 301 300D 662 300C 61 661 300D 32" => "000200200",
			"62 300D 25 2068 20 20 202C 63 20 628 63" => "00002222232",
			"2069 202C 7D 20 202B 2C 29 61 202C 32 661 63 32 61" => "00001112122000",
			"300D 30FB 1100" => "000",
			"7B 5D 5D1" => "001",
			"E49 915 B4 B0" => "0000",
			"645 61 35 E9" => "1000",
			"300D 63 31 2068 24 2066 32 5D1" => "00002245",
			"28 662 2066 33 63 25 5D 20 202B 2069 5D1 FFFC" => "021222223110"
		];
		for (text in texts.keys()) Assert.equals(texts[text], getAtomLevels(hex(text), 0), text);
	}

	// The same in a paragraph from right to left
	public function test_getLevels_randomRight()
	{
		var texts = [
			"2F FF12 FF05" => "122",
			"78 28 35 2D 29 5D 5B0" => "222221",
			"645 31 2D 662 5B0 5B0 2C 31 21 21 26 300C 5D1" => "12122211111",
			"25 44F 20" => "121",
			"31 9 31" => "212",
			"1161 1100 2D 20 FF05 E9 3002 62" => "22222222",
			"20 62 2069 7D 2066 20 31" => "1211122",
			"5C 62 5B 5D 31 28 2F 5D0" => "12222111",
			"2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 202B 61 202C 5D0 202C 61" => "13579111315171921232527293133353739414345474951535557596163656769717375777981838587899193959799101103105107109111113115117119121123125126125125125126",
			"2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 2067 61 2069 5D0 2069 61" => "13579111315171921232527293133353739414345474951535557596163656769717375777981838587899193959799101103105107109111113115117119121123125126125125123124",
			"202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 202B 61 5D0" => "3579111315171921232527293133353739414345474951535557596163656769717375777981838587899193959799101103105107109111113115117119121123125126125"
		];
		for (text in texts.keys()) Assert.equals(texts[text], getAtomLevels(hex(text), 1), text);
	}

	// 1 for each atom that begins a word, or what is between two
	public function test_isWordBoundary_random()
	{
		var texts = [
			"200C 5F E49" => "11",
			"5D0 2D 5D1" => "111",
			"E49 44F 27" => "111",
			"915 2B B7 915" => "1111",
			"B4 5F 3002" => "111",
			"61 3A 304B" => "111",
			"61 AD E33 35" => "1011",
			"31 22 5D1 9 3041 6587 FFFC 20" => "11111111"
		];
		for (text in texts.keys()) Assert.equals(texts[text], flags(hex(text), false), text);
	}

	// 1 for each atom but the first that a line may begin with
	public function test_canBreakBefore_random()
	{
		var texts = [
			"915 AD E49" => "00",
			"29 20DD 31" => "0",
			"31 2F 29 B0 2B 645" => "00010",
			"5B0 2D 20AC 35 663 3B 5B" => "010001",
			"2F 5D1 3000 2B" => "100",
			"2E 6587 2B 2026" => "111",
			"33 7D 24 628" => "000",
			"3B 3000 2D E49 FFFC 3041" => "0011",
			"2F 25 5B" => "11",
			"35 2F 300C" => "01",
			"2019 3B 2D 3B 2060 5D1 5D 20 3005" => "00000000",
			"5B0 5D0 61C AD 5D1 5B0 20 20 62" => "0000001",
			"9 301 61" => "11",
			"20 202F 28" => "10",
			"663 3001 E9" => "01",
			"31 29 A1" => "01",
			"3000 D83C DDEA 25" => "11",
			"AB 300C AB" => "00",
			"61 5D 2212" => "01",
			"63 20 61C" => "01",
			"25 5B 31 5C" => "000",
			"5D1 AD 25 300D" => "010",
			"44F 35 20DD 5D 24" => "000",
			"2600 5D1 9 20DD B0 E01 D83D DC68 6587" => "1010011"
		];
		for (text in texts.keys()) Assert.equals(texts[text], flags(hex(text), true), text);
	}

	private function getAtomLevels(units:Array<Int>, paragraphLevel:Int):String
	{
		var levels = TextBidi.getLevels(units, 0, units.length, paragraphLevel);
		return [for (atom in TextBreaks.getAtoms(units, 0, units.length)) levels[atom]].join("");
	}

	private function flags(units:Array<Int>, isLines:Bool):String
	{
		var result = "";
		for (atom in TextBreaks.getAtoms(units, 0, units.length))
		{
			if (isLines && atom == 0) continue;
			var isStart = isLines ? TextBreaks.canBreakBefore(units, atom) || TextBreaks.isMandatoryBreak(units, atom - 1) : TextBreaks.isWordBoundary(units, atom);
			result += isStart ? "1" : "0";
		}
		return result;
	}

	/** The atoms of the units in a text, where a "|" is before each but the first. **/
	private function atomsOf(text:String, ?pos:haxe.PosInfos)
	{
		var units = hex(text.split("|").join("")), expected = [0], count = 0;
		for (part in text.split(" "))
		{
			if (part.charAt(0) == "|" && count > 0) expected.push(count);
			count++;
		}
		same(expected, TextBreaks.getAtoms(units, 0, units.length), pos);
	}

	private function hex(text:String):Array<Int>
	{
		return [for (part in text.split(" ")) Std.parseInt("0x" + part)];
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

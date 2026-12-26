package;

#if !flash
import openfl.text._internal.TextComposer;
import openfl.text._internal.TextFace;
import openfl.text._internal.TextParagraph;
import openfl.text._internal.TextShaper;
import openfl.text._internal.TextStyle;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import utest.Assert;
import utest.Test;

/**
	Tables of characters that the lines of a TextBlock are made with.
**/
@:access(openfl.text._internal.TextFace)
@:access(openfl.text._internal.TextParagraph)
class TextParagraphTest extends Test
{
	// The letters of which AIR 32 gives the widths of the other case, with TypographicCase.UPPERCASE and LOWERCASE
	public function test_cases()
	{
		// a capital and its small letter
		var pairs = [
			0x41, 0x61, 0x42, 0x62, 0x47, 0x67, 0x48, 0x68, 0x49, 0x69, 0x4A, 0x6A, 0x4B, 0x6B, 0x51, 0x71, 0x52, 0x72, 0x53, 0x73,
			0x54, 0x74, 0x55, 0x75, 0x59, 0x79, 0x5A, 0x7A, 0xC0, 0xE0, 0xC1, 0xE1, 0xD5, 0xF5, 0xD6, 0xF6, 0xD8, 0xF8, 0xD9, 0xF9,
			0xDD, 0xFD, 0xDE, 0xFE, 0x100, 0x101, 0x102, 0x103, 0x12E, 0x12F, 0x132, 0x133, 0x134, 0x135, 0x136, 0x137, 0x139, 0x13A, 0x13B, 0x13C,
			0x147, 0x148, 0x14A, 0x14B, 0x14C, 0x14D, 0x176, 0x177, 0x178, 0xFF, 0x179, 0x17A, 0x17B, 0x17C, 0x17D, 0x17E, 0x182, 0x183, 0x184, 0x185,
			0x187, 0x188, 0x18B, 0x18C, 0x191, 0x192, 0x198, 0x199, 0x1A0, 0x1A1, 0x1A2, 0x1A3, 0x1A4, 0x1A5, 0x1A7, 0x1A8, 0x1AC, 0x1AD, 0x1AF, 0x1B0,
			0x1B3, 0x1B4, 0x1B5, 0x1B6, 0x1B8, 0x1B9, 0x1BC, 0x1BD, 0x1CD, 0x1CE, 0x1CF, 0x1D0, 0x1DB, 0x1DC, 0x1DE, 0x1DF, 0x1E0, 0x1E1, 0x1EE, 0x1EF,
			0x1F4, 0x1F5, 0x1F8, 0x1F9, 0x1FA, 0x1FB, 0x21E, 0x21F, 0x222, 0x223, 0x224, 0x225, 0x232, 0x233, 0x246, 0x247, 0x248, 0x249, 0x24E, 0x24F,
			0x370, 0x371, 0x372, 0x373, 0x376, 0x377, 0x386, 0x3AC, 0x388, 0x3AD, 0x389, 0x3AE, 0x38A, 0x3AF, 0x38C, 0x3CC, 0x38E, 0x3CD, 0x38F, 0x3CE,
			0x391, 0x3B1, 0x392, 0x3B2, 0x39A, 0x3BA, 0x39B, 0x3BB, 0x39C, 0x3BC, 0x39D, 0x3BD, 0x39E, 0x3BE, 0x3A0, 0x3C0, 0x3A1, 0x3C1, 0x3A3, 0x3C3,
			0x3A4, 0x3C4, 0x3A5, 0x3C5, 0x3AA, 0x3CA, 0x3AB, 0x3CB, 0x3D8, 0x3D9, 0x3DA, 0x3DB, 0x3EE, 0x3EF, 0x400, 0x450, 0x401, 0x451, 0x40E, 0x45E,
			0x40F, 0x45F, 0x410, 0x430, 0x411, 0x431, 0x42E, 0x44E, 0x42F, 0x44F, 0x460, 0x461, 0x462, 0x463, 0x480, 0x481, 0x48A, 0x48B, 0x48C, 0x48D,
			0x4BE, 0x4BF, 0x4C0, 0x4CF, 0x4C1, 0x4C2, 0x4C3, 0x4C4, 0x4CD, 0x4CE, 0x4D0, 0x4D1, 0x4D2, 0x4D3, 0x52E, 0x52F, 0x531, 0x561, 0x532, 0x562,
			0x555, 0x585, 0x556, 0x586, 0x1E00, 0x1E01, 0x1E02, 0x1E03, 0x1E94, 0x1E95, 0x1EA0, 0x1EA1, 0x1EA2, 0x1EA3, 0x1EFE, 0x1EFF, 0xFF21, 0xFF41, 0xFF22, 0xFF42,
			0xFF39, 0xFF59, 0xFF3A, 0xFF5A
		];
		for (i in 0...pairs.length >> 1)
		{
			var capital = pairs[i * 2], small = pairs[i * 2 + 1];
			equal(small, TextParagraph.__toCase(capital, false), capital);
			equal(capital, TextParagraph.__toCase(small, true), small);
			equal(capital, TextParagraph.__toCase(capital, true), capital);
			equal(small, TextParagraph.__toCase(small, false), small);
		}
		// letters that have their other case in common with another
		equal(0x39C, TextParagraph.__toCase(0xB5, true), 0xB5);
		equal(0x49, TextParagraph.__toCase(0x131, true), 0x131);
		equal(0x53, TextParagraph.__toCase(0x17F, true), 0x17F);
		equal(0x3A3, TextParagraph.__toCase(0x3C2, true), 0x3C2);
	}

	public function test_noCase()
	{
		var codes = [
			0x3F, 0x40, 0x5B, 0x5C, 0x5F, 0x60, 0x7B, 0x7C, 0xB3, 0xB4, 0xB6, 0xB7, 0xBE, 0xBF, 0xD7, 0xDF, 0xF7, 0x130, 0x138, 0x149,
			0x180, 0x181, 0x186, 0x189, 0x18A, 0x18D, 0x18E, 0x18F, 0x190, 0x193, 0x194, 0x196, 0x197, 0x19A, 0x19B, 0x19E, 0x19F, 0x1A6, 0x1A9, 0x1AA,
			0x1AB, 0x1AE, 0x1B1, 0x1B2, 0x1B7, 0x1BA, 0x1BB, 0x1BE, 0x1BF, 0x1CB, 0x1CC, 0x1DD, 0x1F0, 0x1F1, 0x1F2, 0x1F3, 0x1F6, 0x1F7, 0x220, 0x221,
			0x234, 0x235, 0x244, 0x245, 0x250, 0x251, 0x36E, 0x36F, 0x374, 0x375, 0x378, 0x379, 0x384, 0x385, 0x387, 0x38B, 0x38D, 0x390, 0x3A2, 0x3B0,
			0x3CF, 0x3D0, 0x3D6, 0x3D7, 0x3F0, 0x3F1, 0x3FE, 0x3FF, 0x482, 0x483, 0x488, 0x489, 0x530, 0x557, 0x558, 0x55F, 0x560, 0x587, 0x588, 0x1DFE,
			0x1DFF, 0x1E96, 0x1E97, 0x1E9E, 0x1E9F, 0x1F00, 0x1F01, 0xFF1F, 0xFF20, 0xFF3B, 0xFF3C, 0xFF3F, 0xFF40, 0xFF5B, 0xFF5C
		];
		for (code in codes)
		{
			equal(code, TextParagraph.__toCase(code, false), code);
			equal(code, TextParagraph.__toCase(code, true), code);
		}
	}

	private function getUnits(text:String):Array<Int>
	{
		return text == "" ? [] : [for (part in text.split(" ")) Std.parseInt("0x" + part)];
	}

	// A paragraph of texts, each of its own style, written as the numbers of their units
	private function make(texts:Array<String>, set:TextStyle->Int->Void):TextParagraph
	{
		var units = [], begins = [], styles = [];
		for (i in 0...texts.length)
		{
			begins.push(units.length);
			units = units.concat(getUnits(texts[i]));
			var style = new TextStyle(TextFace.find("_serif", false, false, false), 20);
			set(style, i);
			styles.push(style);
		}
		return new TextParagraph(units, styles, begins, 0);
	}

	// Where the atoms of a line, and of a TextField, begin, each with the letter of its kind
	public function test_atoms()
	{
		function check(expected:String, texts:Array<String>, field:Bool = false, ?pos:haxe.PosInfos)
		{
			var paragraph = make(texts, function(style, _) style.field = field);
			var names = [
				TextParagraph.TEXT => "t", TextParagraph.SPACE => "s", TextParagraph.WHITE => "w", TextParagraph.TAB => "b", TextParagraph.LINE_END => "e",
				TextParagraph.SOFT_HYPHEN => "h"
			];
			Assert.equals(expected, [for (i in 0...paragraph.atomCount) '${paragraph.atomBegins[i]}${names[paragraph.atomKinds[i]]}'].join(" "), pos);
		}

		check("0t 1t", ["61 62"]);
		// a mark does not go with a tab or a line end
		check("0t 1b 2t 3t", ["61 9 301 62"]);
		for (end in ["A", "B", "C", "D", "85", "2028", "2029"]) check("0t 1e 2t 3t", ["61 " + end + " 301 62"]);
		check("0t 1e 3t", ["61 D A 301"]);
		// pairs, with marks that are pairs too
		check("0t 2t", ["D83D DE00 61"]);
		check("0t 3t", ["D800 DC00 301 61"]);
		check("0t 3t", ["61 DB40 DD00 62"]);
		check("0t 5t", ["61 DB40 DD00 DB40 DD01 62"]);
		// also where another style begins in the middle of one
		check("0t 2t", ["D83D", "DE00 61"]);
		check("0t 2t", ["D800", "DC00 61"]);
		check("0t 2t", ["D83D", "DE00 61"], true);
		check("0t 1t", ["D83D 61"]);
		check("0t 1t", ["DE00 61"]);

		check("0t 1e 3t", ["61 D A 62"]);
		check("0e 1e", ["A D"]);
		check("0e 2e", ["D A A"]);
		check("0e 1e", ["D D"]);
		check("0e 1e", ["D", "A"]);
		// no mark goes with a line end or a tab, but with a space it does
		check("0e 1t", ["A 301"]);
		check("0b 1t", ["9 301"]);
		check("0s 2t", ["20 301 61"]);

		for (unit in ["A", "B", "C", "D", "85", "2028", "2029"])
		{
			check("0e 1t", [unit + " 61"]);
			check("0e 1t", [unit + " 61"], true);
		}
		for (unit in ["1680", "2000", "2003", "200B", "3000"]) check("0w 1t", [unit + " 61"]);
		for (unit in ["8", "E", "1F", "A0", "2007", "202F", "2060"]) check("0t 1t", [unit + " 61"]);
		check("0t 1h 2t", ["61 AD 61"]);
		// a mark does not go with what does not show
		check("0t 1h 2t", ["61 AD 301"]);
		check("0t 1t 2t", ["61 2060 301"]);
		// consonants of India that are joined, letters of Hangul and flags. To a TextField each is a character of its own
		check("0t 4t", ["915 94D 937 93F 915"]);
		check("0t 1t 2t 3t 4t", ["915 94D 937 93F 915"], true);
		// and a mark is one more
		check("0t 1t 2t 3s 4t 5t", ["61 301 302 20 301 62"], true);
		check("0t 2t 4t", ["D83D DE00 DB40 DD00 62"], true);
		check("0t 3t", ["1112 1161 11A8 1112"]);
		check("0t 1t", ["AC00 61"]);
		check("0t 2t", ["AC00 11A8 61"]);
		check("0t 4t", ["D83C DDE9 D83C DDEA 61"]);
		// another style begins another one
		check("0t 1t", ["AC00", "11A8"]);
		check("0t 1t", ["61", "301"]);
		// of the wide spaces only these go past the end of a line in a TextField, and it shows soft hyphens
		for (unit in ["A0", "1680", "3000"]) check("0w 1t", [unit + " 61"], true);
		for (unit in ["2000", "2003", "200B", "AD", "2007"]) check("0t 1t", [unit + " 61"], true);
		check("0s 1b 2t", ["20 9 61"], true);
	}

	#if lime_cffi
	/** A line is as high as the font that draws the first of its largest letters, be it one that takes the place of another. **/
	public function test_heightWithOtherFont()
	{
		TestFonts.register();
		var face = TextFace.find(TestFonts.SERIF, false, false, true), format = new ElementFormat(new FontDescription(TestFonts.SERIF), 20);
		var other = face.getFallback(0x4E2D);
		if (other != null)
		{
			function getAscent(text:String):Float return new TextBlock(new TextElement(text, format)).createTextLine().ascent;
			near(TextParagraph.toUnits(other.ascent * 20), getAscent("\u4E2Da"));
			near(TextParagraph.toUnits(face.ascent * 20), getAscent("a\u4E2D"));
			near(TextParagraph.toUnits(face.ascent * 20), getAscent(" \u4E2D"));
		}
		else Assert.pass();
		TestFonts.restore();
	}

	private function near(expected:Float, value:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, value, 0.001, null, pos);
	}
	#end

	#if lime_cffi
	/** A TextField with an embedded font shows nothing in place of a character that it lacks, and any other text shows its box. **/
	public function test_missingCharacters()
	{
		TestFonts.register();
		var embedded = TextFace.find(TestFonts.SERIF, false, false, true), system = TextFace.find("_serif", false, false, false);
		function count(face:TextFace, field:Bool):Int
		{
			// an emoji is looked for in no other font
			var style = new TextStyle(face, 20);
			style.field = field;
			var paragraph = new TextParagraph([0x61, 0xD83D, 0xDE00, 0x62], [style], [0], 0);
			Assert.equals(3, paragraph.atomCount);
			return paragraph.glyphs.length;
		}
		Assert.equals(2, count(embedded, true));
		Assert.equals(3, count(embedded, false));
		if (system.font != null && !system.embedded)
		{
			Assert.equals(3, count(system, true));
			Assert.equals(3, count(system, false));
		}
		TestFonts.restore();
	}

	/** A character that a font lacks is of another font, also among letters that it stands with. **/
	public function test_fontsOfARun()
	{
		TestFonts.register();
		TextFace.__fallbacks = new Map();
		var face = TextFace.find(TestFonts.SERIF, false, false, true);
		for (code in [0x2192, 0x2605, 0x2C60])
		{
			var other = face.getFallback(code);
			if (other == null) other = face;
			var paragraph = new TextParagraph([0x61, code, 0x62], [new TextStyle(face, 20)], [0], 0);
			Assert.equals(3, paragraph.glyphFaces.length);
			Assert.isTrue(paragraph.glyphFaces[0] == face);
			Assert.isTrue(paragraph.glyphFaces[1] == other, StringTools.hex(code));
			Assert.isTrue(paragraph.glyphFaces[2] == face);
		}
		TestFonts.restore();
	}

	/** A vowel sign that a text begins with has a width, as there is a circle in place of its letter. **/
	public function test_vowelSignAlone()
	{
		var face = TextFace.find("Nirmala UI", false, false, false);
		if (!WindowsFonts.areThere() || !face.hasCharacter(0x93E))
		{
			Assert.pass();
			return;
		}
		Assert.isTrue(new TextParagraph([0x93E, 0x61], [new TextStyle(face, 20)], [0], 0).atomWidths[0] > 2);
	}

	/** At a size for which no whole number of pixels is left the letters have the widths of the font. **/
	public function test_widthsOfTinyText()
	{
		var face = TextFace.find("_sans", false, false, false);
		if (face.font == null || face.embedded)
		{
			Assert.pass();
			return;
		}
		var widths = new TextParagraph([0x61, 0x62], [new TextStyle(face, 0.4)], [0], 0).atomWidths;
		for (width in widths) Assert.isTrue(width > 0.1 && width < 0.4, "" + width);
	}

	/** Where the glyph of two letters is, from the left side of the first one: in text from right to left the second is on its left. **/
	public function test_glyphOfTwoLetters()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		var paragraph = new TextParagraph([0x644, 0x627], [new TextStyle(TextFace.find("Arial", false, false, false), 20)], [0], 1);
		Assert.equals(1, paragraph.glyphs.length);
		near(5.498, paragraph.atomWidths[0]);
		near(5.498, paragraph.atomWidths[1]);
		near(-5.498, paragraph.glyphXs[0]);
	}
	#end

	/** A style without tabs of its own that has no distance between them either has tabs without a width. **/
	public function test_noDefaultTab()
	{
		for (tab in [0.0, 30.0])
		{
			var style = new TextStyle(TextFace.find("_serif", false, false, false), 20);
			style.defaultTab = tab;
			var line = new TextComposer().compose(new TextParagraph([0x69, 9, 0x61], [style], [0], 0), 0, 1000, false);
			Assert.equals(tab == 0 ? line.xs[1] : tab, line.xs[2]);
		}

		// in a TextField it is a part of the word after it, and goes to the next line with it if the spaces before it go past the end
		var style = new TextStyle(TextFace.find("_serif", false, false, false), 20), composer = new TextComposer();
		style.defaultTab = 0;
		style.field = composer.field = true;
		var paragraph = new TextParagraph([0x69, 0x20, 0x20, 0x20, 0x20, 9], [style], [0], 0);
		Assert.equals(5, composer.compose(paragraph, 0, paragraph.atomWidths[0] + 1, true).endAtom);
		// and has no width in a line that does not begin at the margin
		composer.tabOffset = 7;
		var line = composer.compose(paragraph, 0, 1000, true);
		Assert.floatEquals(0, line.atomWidths[5]);
	}

	// What takes no room, whatever a font has for it
	public function test_invisible()
	{
		var ranges = [], begin = -1;
		for (code in 0...0x10000)
		{
			if (TextParagraph.isInvisible(code))
			{
				if (begin == -1) begin = code;
				if (TextParagraph.isInvisible(code + 1)) continue;
				ranges.push(StringTools.hex(begin) + (begin == code ? "" : "-" + StringTools.hex(code)));
				begin = -1;
			}
		}
		Assert.equals("0-8 E-1F AD 61C 180E 200B 200E-200F 202A-202E 2060-206F FEFF", ranges.join(" "));
	}

	// The units that are drawn, which do not change those of the text
	public function test_shownUnits()
	{
		function check(expected:String, texts:Array<String>, set:TextStyle->Int->Void, ?pos:haxe.PosInfos)
		{
			var paragraph = make(texts, set);
			Assert.equals(expected, [for (unit in paragraph.shownUnits) StringTools.hex(unit)].join(" "), pos);
			Assert.equals(texts.join(" "), [for (unit in paragraph.units) StringTools.hex(unit)].join(" "), pos);
		}

		check("61 AD 62", ["61 AD 62"], function(_, _) {});
		check("41 42 43", ["61 42", "63"], function(style, _) style.letterCase = 1);
		check("61 62 63", ["61 42", "43"], function(style, _) style.letterCase = -1);
		check("41 62 43", ["61", "62", "63"], function(style, i) style.letterCase = i == 1 ? 0 : 1);
		// a TextField shows its soft hyphens
		check("61 2D 62 2D", ["61 AD 62", "AD"], function(style, _) style.field = true);
		check("41 2D 61 2D", ["61", "AD 61 AD"], function(style, i) if (i == 0) style.letterCase = 1 else style.field = true);
	}

	// Characters are shaped together while their script is the same, or -1, which goes with any
	public function test_scripts()
	{
		// the first and the last character of each row, and its script
		var scripts = [
			0x20, -1, 0x40, -1, 0x41, 0, 0x5A, 0, 0x5B, -1, 0x60, -1, 0x61, 0, 0x7A, 0, 0x7B, -1, 0xA9, -1,
			0xAA, 0, 0xAA, 0, 0xAB, -1, 0xB9, -1, 0xBA, 0, 0xBA, 0, 0xBB, -1, 0xBF, -1, 0xC0, 0, 0xD6, 0,
			0xD7, -1, 0xD7, -1, 0xD8, 0, 0xF6, 0, 0xF7, -1, 0xF7, -1, 0xF8, 0, 0x2AF, 0, 0x2B0, -1, 0x36F, -1,
			0x370, 1, 0x3FF, 1, 0x400, 2, 0x52F, 2, 0x530, 3, 0x58F, 3, 0x590, 4, 0x5FF, 4, 0x600, 5, 0x6FF, 5,
			0x700, 6, 0x74F, 6, 0x750, 5, 0x77F, 5, 0x780, 6, 0x89F, 6, 0x8A0, 5, 0x8FF, 5, 0x900, 0x900, 0x97F, 0x900,
			0x980, 0x901, 0x9FF, 0x901, 0xA00, 0x902, 0xA7F, 0x902, 0xA80, 0x903, 0xAFF, 0x903, 0xB00, 0x904, 0xB7F, 0x904, 0xB80, 0x905, 0xBFF, 0x905,
			0xC00, 0x906, 0xC7F, 0x906, 0xC80, 0x907, 0xCFF, 0x907, 0xD00, 0x908, 0xD7F, 0x908, 0xD80, 0x909, 0xDFF, 0x909, 0xE00, 0x90A, 0xE7F, 0x90A,
			0xE80, 0x90B, 0xEFF, 0x90B, 0xF00, 0x90C, 0xF7F, 0x90C, 0xF80, 0x90D, 0xFFF, 0x90D, 0x1000, 0x20, 0x107F, 0x20, 0x1080, 0x21, 0x10FF, 0x21,
			0x1100, 8, 0x11FF, 8, 0x1200, 0x24, 0x1D7F, 0x3A, 0x1D80, 0x3B, 0x1DFF, 0x3B, 0x1E00, 0, 0x1EFF, 0, 0x1F00, 1, 0x1FFF, 1,
			0x2000, -1, 0x2E7F, -1, 0x2E80, 7, 0x2FFF, 7, 0x3000, -1, 0x303F, -1, 0x3040, 7, 0x9FFF, 7, 0xA000, -1, 0xABFF, -1,
			0xAC00, 8, 0xD7AF, 8, 0xD7B0, -1, 0xF8FF, -1, 0xF900, 7, 0xFAFF, 7, 0xFB00, 0, 0xFB12, 0, 0xFB13, -1, 0xFB1C, -1,
			0xFB1D, 4, 0xFB4F, 4, 0xFB50, 5, 0xFDFF, 5, 0xFE00, -1, 0xFE6F, -1, 0xFE70, 5, 0xFEFE, 5, 0xFEFF, -1, 0x1FFFF, -1,
			0x20000, 7, 0x3FFFF, 7, 0x40000, -1
		];
		for (i in 0...scripts.length >> 1) equal(scripts[i * 2 + 1], TextShaper.getScript(scripts[i * 2]), scripts[i * 2]);
	}

	private function equal(expected:Int, value:Int, code:Int, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, value, "U+" + StringTools.hex(code, 4) + " gives " + StringTools.hex(value) + " and not " + StringTools.hex(expected), pos);
	}
}
#end

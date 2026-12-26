package;

#if (!flash && lime_cffi)
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import openfl.text.Font;
import openfl.text.FontStyle;
import openfl.text._internal.TextFace;
import openfl.text._internal.TextShaper;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.TextBlock;
import utest.Assert;
import utest.Test;

/**
	Which font a name and a style lead to, and what is read from the tables of a font.
**/
@:access(openfl.text.Font)
@:access(openfl.text._internal.TextFace)
@:access(openfl.text.engine.TextBlock)
class TextFaceTest extends Test
{
	private var face:TextFace;

	public function setup()
	{
		TestFonts.register();
		face = TextFace.find(TestFonts.SERIF, false, false, true);
	}

	public function teardown()
	{
		TestFonts.restore();
	}

	/** Fonts of a program as "name/style", where the style is of the letters b and i, and "@path" for one with a path. **/
	private function registerFonts(names:Array<String>):Array<Font>
	{
		var fonts = [];
		for (name in names)
		{
			var parts = name.split("@"), words = parts[0].split("/");
			var font = new Font(words[0] == "" ? null : words[0]);
			font.src = TextFace.find(TestFonts.SERIF, false, false, true).font.src;
			if (parts.length > 1)
			{
				font.__fontPath = parts[1];
				font.__fontPathWithoutDirectory = parts[1].split("/").pop();
			}
			font.fontStyle = switch (words[1])
			{
				case "b": FontStyle.BOLD;
				case "i": FontStyle.ITALIC;
				case "bi": FontStyle.BOLD_ITALIC;
				default: FontStyle.REGULAR;
			}
			fonts.push(font);
		}
		return fonts;
	}

	// For a name, the places in the list of the fonts found for the regular, bold, italic and bold italic face
	private function assertFound(expected:String, name:String, names:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var fonts = registerFonts(names), before = Font.__registeredFonts;
		Font.__registeredFonts = fonts;
		var found = [];
		for (italic in [false, true]) for (bold in [false, true]) found.push(fonts.indexOf(TextFace.__findRegistered(name, bold, italic)));
		Font.__registeredFonts = before;
		Assert.equals(expected, found.join(" "), pos);
	}

	public function test_findRegistered()
	{
		// a style that a font tells itself
		assertFound("0 1 2 3", "Test", ["Test", "Test/b", "Test/i", "Test/bi"]);
		assertFound("3 2 1 0", "Test", ["Test/bi", "Test/i", "Test/b", "Test"]);
		// or has in its name
		assertFound("0 1 2 3", "Test", ["Test", "Test Bold", "Test Italic", "Test Bold Italic"]);
		assertFound("3 2 1 0", "Test", ["Test Bold Italic", "Test Italic", "Test Bold", "Test Regular"]);
		assertFound("0 1 0 1", "Test", ["Test", "Test Bold"]);
		assertFound("0 0 1 1", "Test", ["Test", "Test Italic"]);
		// a name with its style is that font
		assertFound("1 1 1 1", "Test Bold", ["Test", "Test Bold"]);
		assertFound("1 1 1 1", "Test Italic", ["Test", "Test Italic"]);
		assertFound("1 0 1 0", "Test Normal", ["Test Bold", "Test Normal"]);
		assertFound("1 1 2 2", "Test Bold", ["Test", "Test Bold", "Test Bold Italic"]);
		// what is both bold and italic takes the bold one before the italic one, as in a TextField
		assertFound("0 2 1 2", "Test", ["Test", "Test Italic", "Test Bold"]);
		assertFound("0 1 2 1", "Test", ["Test", "Test Bold", "Test Italic"]);
		assertFound("0 0 0 1", "Test", ["Test", "Test Bold Italic"]);
		// one of another style is better than none, and the first of two that are the same is taken
		assertFound("0 0 0 0", "Test", ["Test/bi"]);
		assertFound("0 0 0 0", "Test", ["Test", "Test"]);
		assertFound("-1 -1 -1 -1", "Test", ["Tests", "Other", "Bold Test"]);
		// by the path that it was loaded from
		assertFound("1 1 1 1", "fonts/a.ttf", ["Test", "Test@fonts/a.ttf", "Test@fonts/b.ttf"]);
		assertFound("1 1 1 1", "a.ttf", ["Test", "@fonts/a.ttf"]);
		assertFound("-1 -1 -1 -1", "c.ttf", ["Test", "@fonts/a.ttf"]);
	}

	public function test_isOfSystem()
	{
		var directory = lime.system.System.fontsDirectory;
		if (directory == null || directory == "")
		{
			Assert.isFalse(TextFace.__isOfSystem(face.font));
			return;
		}
		// the other text engine puts fonts that it opened itself into the same list
		assertFound("-1 -1 -1 -1", "Test", ["Test@" + directory + "/test.ttf"]);
		assertFound("0 0 0 0", "Test", ["Test@assets/test.ttf"]);
		assertFound("0 0 0 0", "Test", ["Test"]);
	}

	public function test_find()
	{
		Assert.isTrue(TextFace.find(TestFonts.SERIF, false, false, false) == face);
		Assert.isTrue(face.embedded);
		Assert.isNull(TextFace.find("NoSuchFontAnywhere", false, false, true));

		// what is not found is the serif font, of the same style
		for (bold in [false, true])
		{
			for (italic in [false, true])
			{
				var serif = TextFace.find("_serif", bold, italic, false);
				Assert.isFalse(serif.embedded);
				Assert.equals(bold, serif.__bold);
				Assert.equals(italic, serif.__italic);
				Assert.isTrue(TextFace.find("NoSuchFontAnywhere", bold, italic, false) == serif);
				Assert.isTrue(TextFace.find(null, bold, italic, false) == serif);
				Assert.isTrue(TextFace.find("_serif", bold, italic, false) == serif);
			}
		}

		// a program may register another font under the name
		var other = registerFonts([TestFonts.SERIF]);
		Font.__registeredFonts = other;
		Assert.isTrue(TextFace.find(TestFonts.SERIF, false, false, true).font == other[0]);
	}

	/** A block of text with a font that is not there for its baseline takes the serif font of the same style. **/
	public function test_fontOfBaseline()
	{
		for (weight in [FontWeight.NORMAL, FontWeight.BOLD])
		{
			for (posture in [FontPosture.NORMAL, FontPosture.ITALIC])
			{
				var serif = TextFace.find("_serif", weight == FontWeight.BOLD, posture == FontPosture.ITALIC, false);
				Assert.isTrue(TextBlock.__getFace(new FontDescription("NoSuchFontAnywhere", weight, posture)) == serif);
			}
		}
		Assert.isTrue(TextBlock.__getFace(new FontDescription(TestFonts.SERIF, FontWeight.NORMAL, FontPosture.NORMAL, FontLookup.EMBEDDED_CFF)) == face);
	}

	public function test_hasCharacter()
	{
		for (i in 0...2)
		{
			Assert.isTrue(face.hasCharacter(0x41));
			Assert.isFalse(face.hasCharacter(0x4E2D));
			Assert.isFalse(face.hasCharacter(0x1F600));
		}
		// nothing is known of one that is not there
		var none = new TextFace(null, "None", false, false, false);
		Assert.isTrue(none.hasCharacter(0x4E2D));
		Assert.isNull(none.getFallback(0x4E2D));
		Assert.equals(0, TextShaper.shape(none, [0x41], 0, 1, false, null).glyphs.length);
		// what does not show is not asked for
		Assert.equals(0, TextShaper.getGlyph(face, 0x200B));
	}

	public function test_getFallback()
	{
		Assert.isNull(face.getFallback(0x41));
		// emoji are not looked for in other fonts
		for (code in [0x1F000, 0x1F600, 0x1FFFF]) Assert.isNull(face.getFallback(code), StringTools.hex(code));

		// what else there is depends on the system
		for (bold in [false, true])
		{
			var other = new TextFace(face.font, TestFonts.SERIF, bold, !bold, true);
			for (code in [0x5D0, 0x4E2D, 0x4E2E, 0xE01, 0xAC00])
			{
				var fallback = other.getFallback(code);
				if (fallback == null) continue;
				Assert.isTrue(fallback.hasCharacter(code), StringTools.hex(code));
				Assert.isFalse(fallback.embedded);
				Assert.equals(bold, fallback.__bold);
				Assert.equals(!bold, fallback.__italic);
				Assert.isTrue(other.getFallback(code) == fallback);
				Assert.isNull(fallback.getFallback(code));
			}
		}
	}

	/** A joiner is a space without a width to a font. What is known of the space from then on must not come from it. **/
	public function test_spaceAfterJoiner()
	{
		var units = [0x61, 0x200C, 0x62, 0x20, 0x63], face = new TextFace(face.font, TestFonts.SERIF, false, false, true);
		var glyphs = TextShaper.shape(face, units, 0, 5, false, null);
		Assert.equals("0 0 0 0 0", glyphs.kernings.join(" "));
		Assert.equals(0, glyphs.advances[1]);
		Assert.isTrue(glyphs.advances[3] > 0);

		// and in whole pixels
		var advances = TextShaper.getHintedAdvances(face, glyphs, units, 0, 5, false, null, 20);
		Assert.equals(0, advances[1]);
		Assert.equals(5, advances[3]);
	}

	/** A wide space that a font lacks is its ordinary one made wider, and says nothing about that either. **/
	public function test_spaceAfterWideSpace()
	{
		var units = [0x61, 0x3000, 0x20, 0xA0, 0x63], face = new TextFace(face.font, TestFonts.SERIF, false, false, true);
		var glyphs = TextShaper.shape(face, units, 0, 5, false, null);
		Assert.equals("0 0 0 0 0", glyphs.kernings.join(" "));
		Assert.equals("1000 260 260", glyphs.advances.slice(1, 4).join(" "));
		Assert.equals("20 5 5", TextShaper.getHintedAdvances(face, glyphs, units, 0, 5, false, null, 20).slice(1, 4).join(" "));
		// a TextField with the font embedded has nothing in its place
		Assert.equals("false true false false false", [for (i in 0...5) TextShaper.isMissing(face, glyphs, i, units)].join(" "));
	}

	private function getBytes(values:Array<Int>):Bytes
	{
		var buffer = new BytesBuffer();
		for (value in values) buffer.addByte(value & 0xFF);
		return buffer.getBytes();
	}

	// Reads tables, each with four letters as its name and its bytes, as they are in the file of a font
	private function parse(tables:Array<{name:String, bytes:Array<Int>}>, isCollection:Bool = false, embedded:Bool = false):TextFace
	{
		var base = isCollection ? 20 : 0, position = base + 12 + tables.length * 16;
		var bytes = isCollection ? [0x74, 0x74, 0x63, 0x66, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 20, 0, 0, 0, 0] : [];
		bytes = bytes.concat([0, 1, 0, 0, 0, tables.length, 0, 0, 0, 0, 0, 0]);
		for (table in tables)
		{
			for (i in 0...4) bytes.push(table.name.charCodeAt(i));
			bytes = bytes.concat([0, 0, 0, 0, 0, 0, position >> 8, position & 0xFF, 0, 0, table.bytes.length >> 8, table.bytes.length & 0xFF]);
			position += table.bytes.length;
		}
		for (table in tables) bytes = bytes.concat(table.bytes);

		var file = getBytes(bytes), result = new TextFace(null, "Test", false, false, embedded);
		result.font = face.font;
		result.unitsPerEM = 1000;
		result.__parseTables(function(position, length) return file.sub(position, length));
		return result;
	}

	private function makeOS2(length:Int):Array<Int>
	{
		var bytes = [for (i in 0...length) 0];
		function set(position:Int, value:Int)
		{
			bytes[position] = value >> 8 & 0xFF;
			bytes[position + 1] = value & 0xFF;
		}
		set(2, 500);
		set(12, 650);
		set(16, 140);
		set(20, 640);
		set(24, 480);
		set(26, 50);
		set(28, 260);
		set(68, 750);
		set(70, -250);
		set(72, 90);
		set(74, 1100);
		if (length > 77) set(76, 300);
		return bytes;
	}

	public function test_metrics()
	{
		for (isCollection in [false, true])
		{
			var face = parse([{name: "name", bytes: [1, 2, 3]}, {name: "OS/2", bytes: makeOS2(78)}], isCollection);
			var found = [
				face.ascent, face.descent, face.lineGap, face.subscriptScale, face.subscriptOffset, face.superscriptScale, face.superscriptOffset,
				face.strikethroughThickness, face.strikethroughOffset
			];
			Assert.equals("0.75 0.25 0.09 0.65 0.14 0.64 -0.48 0.05 -0.26", found.join(" "));
			// a TextField has other heights, in whole pixels
			Assert.equals("11 3", face.getFieldHeights(10).join(" "));
			Assert.equals("22 6", face.getFieldHeights(20).join(" "));
			Assert.equals(20, face.getFieldTab(10));
		}

		// one that is cut short is not read
		var face = parse([{name: "OS/2", bytes: makeOS2(77)}]);
		Assert.equals(0.891, face.ascent);
		Assert.equals("89 22", face.getFieldHeights(100).join(" "));
		Assert.equals(176, face.getFieldTab(100));
	}

	public function test_widthsOfSizes()
	{
		// two records of two bytes and the widths of three glyphs, and room for less than a third
		var bytes = [0, 0, 0, 3, 0, 0, 0, 5, 10, 9, 5, 6, 7, 12, 9, 8, 9, 10, 14, 9, 1, 1];
		var face = parse([{name: "hdmx", bytes: bytes}]);
		Assert.equals("5 6 7", [for (glyph in 0...3) face.getWholeAdvance(glyph, 500, 10)].join(" "));
		Assert.equals("8 9 10", [for (glyph in 0...3) face.getWholeAdvance(glyph, 500, 12)].join(" "));
		// the design's for what is not in it
		Assert.equals(5, face.getWholeAdvance(3, 500, 10));
		Assert.equals(5, face.getWholeAdvance(-1, 500, 10));
		Assert.equals(6, face.getWholeAdvance(0, 500, 11));
		Assert.equals(7, face.getWholeAdvance(0, 500, 14));

		// the last record may end with the table
		face = parse([{name: "hdmx", bytes: bytes.slice(0, 18)}]);
		Assert.equals("8 9 10", [for (glyph in 0...3) face.getWholeAdvance(glyph, 500, 12)].join(" "));

		// not for the fonts of a program, nor from records without widths
		face = parse([{name: "hdmx", bytes: bytes}], false, true);
		Assert.equals(5, face.getWholeAdvance(1, 500, 10));
		face = parse([{name: "hdmx", bytes: [0, 0, 0, 1, 0, 0, 0, 2, 10, 9]}]);
		Assert.isFalse(face.__deviceWidths.exists(10));
		face = parse([{name: "hdmx", bytes: [0, 0, 0, 1, 0, 0, 0, 3, 10, 9, 4]}]);
		Assert.equals(4, face.getWholeAdvance(0, 500, 10));
	}

	// Groups of heights, where each has the size 10, and one of its own number, with a table that has these ratios: the
	// character set, the horizontal part, and the least and the most of the vertical one
	private function makeHeights(ratios:Array<Array<Int>>):Array<Int>
	{
		var count = ratios.length, bytes = [0, 0, 0, count, 0, count];
		for (ratio in ratios) bytes = bytes.concat(ratio);
		for (i in 0...count) bytes = bytes.concat([0, 6 + count * 6 + i * 16]);
		for (i in 0...count) bytes = bytes.concat([0, 2, 10, 20 + i, 0, 10, 0, 12 + i, 0xFF, 0xFD, 0, 20 + i, 0, 23, 0xFF, 0xFA]);
		return bytes;
	}

	public function test_heightsOfSizes()
	{
		function check(expected:String, ratios:Array<Array<Int>>, ?pos:haxe.PosInfos)
		{
			var face = parse([{name: "VDMX", bytes: makeHeights(ratios)}]);
			Assert.equals(expected, face.getFieldHeights(10).join(" "), pos);
		}

		// 9 and 2 are without the table
		check("12 3", [[1, 1, 1, 1]]);
		check("12 3", [[1, 0, 0, 0]]);
		check("12 3", [[1, 1, 0, 2]]);
		check("9 2", [[0, 1, 1, 1]]);
		check("9 2", [[1, 1, 2, 3]]);
		check("9 2", [[1, 1, 0, 0]]);
		check("9 2", [[1, 0, 1, 1]]);
		check("9 2", [[1, 2, 1, 1]]);
		// the first that fits
		check("14 3", [[0, 1, 1, 1], [1, 2, 1, 1], [1, 1, 1, 1], [1, 0, 0, 0]]);
		check("13 3", [[1, 4, 3, 3], [1, 0, 0, 0], [1, 1, 1, 1]]);

		var face = parse([{name: "OS/2", bytes: makeOS2(78)}, {name: "VDMX", bytes: makeHeights([[1, 1, 1, 1]])}]);
		Assert.equals("23 6", face.getFieldHeights(20).join(" "));
		// a size that is not in it
		Assert.equals("12 3", face.getFieldHeights(11).join(" "));
		face = parse([{name: "VDMX", bytes: [0, 0, 0, 0, 0, 0]}]);
		Assert.isNull(face.__fieldHeights);
	}
}
#end

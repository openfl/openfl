package;

#if (!flash && lime_cffi)
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import openfl.text.Font;
import openfl.text.FontStyle;
import openfl.text._internal.TextEngine;
import openfl.text._internal.TextFace;
import openfl.text._internal.TextShaper;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import utest.Assert;
import utest.Test;

/**
	Which font a name and a style lead to, and what is read from the tables of a font.
**/
@:access(openfl.text.Font)
@:access(openfl.text._internal.TextEngine)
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

	/** Which font takes the place of another one, as if none had been looked for before. **/
	public function test_getFallback_first()
	{
		TextFace.__fallbacks = new Map();
		for (code in [0x5D0, 0x4E2D, 0x20000])
		{
			// the one of a style is not that of another
			for (style in 0...4)
			{
				var bold = style & 1 == 1, italic = style & 2 == 2, name = StringTools.hex(code) + " " + style;
				var fallback = new TextFace(face.font, TestFonts.SERIF, bold, italic, true).getFallback(code), serif = TextFace.find("_serif", bold, italic, false);
				if (serif.font != null && serif.hasCharacter(code)) Assert.isTrue(fallback == serif, name);
				else Assert.equals(TextFace.__findSystemFallback(code, bold, italic) == null, fallback == null, name);
			}
		}
	}

	/** The fonts with names of OpenFL are the ones that a TextField takes. **/
	public function test_defaultFonts()
	{
		for (name in ["_sans", "_serif", "_typewriter"])
		{
			for (style in 0...4)
			{
				var isBold = style & 1 == 1, isItalic = style & 2 == 2, font = TextEngine.getDefaultFont(name, isBold, isItalic);
				if (font != null) Assert.isTrue(TextFace.__findSystem(name, isBold, isItalic) == font, name + style);
				else Assert.pass();
			}
		}
	}

	/** Where OpenFL knows no fonts for these names, they are the ones that Windows has for them, if they are there. **/
	public function test_defaultFonts_unknown()
	{
		var fonts = TextEngine.__defaultFonts;
		TextEngine.__defaultFonts = new Map();
		for (names in [["_sans", "Arial"], ["_serif", "Times New Roman"], ["_typewriter", "Courier New"]])
		{
			var font = TextFace.__findSystem(names[0], false, false), expected = TextFace.__findSystem(names[1], false, false);
			Assert.equals(expected == null ? null : expected.fontName, font == null ? null : font.fontName);
		}
		TextEngine.__defaultFonts = fonts;
	}

	#if sys
	// The font of the tests with a change to its OS/2 table, which gets the bytes and where the entry and the table begin
	private function makeFont(change:Bytes->Int->Int->Void):Font
	{
		var bytes = haxe.Resource.getBytes(Reflect.field(Type.getClass(face.font), "resourceName"));
		bytes = bytes.sub(0, bytes.length);
		for (i in 0...(bytes.get(4) << 8 | bytes.get(5)))
		{
			var entry = 12 + i * 16;
			if (bytes.sub(entry, 4).toString() != "OS/2") continue;
			change(bytes, entry, (bytes.get(entry + 8) << 24) | (bytes.get(entry + 9) << 16) | (bytes.get(entry + 10) << 8) | bytes.get(entry + 11));
		}
		return Font.fromBytes(openfl.utils.ByteArray.fromBytes(bytes));
	}

	/** A table that is not all in the file is left out, and the others are read. **/
	public function test_falseLengthOfATable()
	{
		for (length in [0x7FFFFFFF, 0x10000000, -1])
		{
			makeFont(function(bytes, entry, table)
			{
				bytes.set(table + 68, 750 >> 8);
				bytes.set(table + 69, 750 & 0xFF);
				// the one before it
				entry -= 16;
				Assert.isTrue(entry >= 12);
				bytes.blit(entry, Bytes.ofString("VDMX"), 0, 4);
				for (i in 0...4) bytes.set(entry + 12 + i, (length >>> (24 - i * 8)) & 0xFF);

				var path = "false-length.ttf";
				sys.io.File.saveBytes(path, bytes);
				var font = Font.fromFile(path);
				var face = new TextFace(font, "Test", false, false, true);
				Assert.equals(0.75, face.ascent);
				Assert.isNull(face.__fieldHeights);
				try sys.FileSystem.deleteFile(path) catch (e:Dynamic) {}
			});
		}
	}

	/** What a font does not tell is that of the serif font of Flash. **/
	public function test_withoutMetrics()
	{
		// without the table, since it has another name
		var source = makeFont(function(bytes, entry, table) bytes.set(entry, "X".code));
		function make(unitsPerEM:Int, underline:Int):TextFace
		{
			var font = new Font("Test");
			font.src = source.src;
			font.unitsPerEM = unitsPerEM;
			font.ascender = 900;
			font.descender = -300;
			font.underlinePosition = -100;
			font.underlineThickness = underline;
			return new TextFace(font, "Test", false, false, true);
		}
		function getNumbers(face:TextFace):String
		{
			return [face.unitsPerEM, face.ascent, face.descent, face.underlineOffset, face.underlineThickness].join(" ");
		}
		Assert.equals("2048 0.891 0.216 0.106 0.073", getNumbers(make(0, 51)));
		Assert.equals("1000 0.9 0.3 0.106 0.073", getNumbers(make(1000, 0)));
		Assert.equals("1000 0.9 0.3 0.075 0.051", getNumbers(make(1000, 51)));
	}

	/** The tables of a font come from the file of its class, or from the library that has it. **/
	public function test_tablesOfAFont()
	{
		var width = face.__averageWidth;
		Assert.isTrue(width > 0);

		var font:Font = Type.createInstance(Type.getClass(face.font), []);
		font.__fontID = "nothing";
		Assert.equals(width, new TextFace(font, "Test", false, false, true).__averageWidth);

		var bytes = haxe.Resource.getBytes(Reflect.field(Type.getClass(face.font), "resourceName"));
		font = new Font("Test");
		font.src = face.font.src;
		// Lime can tell them itself since 8.4
		var known = #if (lime >= "8.4.0") width #else 0 #end;
		Assert.equals(known, new TextFace(font, "Test", false, false, true).__averageWidth);
		#if (lime && tools)
		var library = new FontLibrary(bytes);
		openfl.utils.Assets.registerLibrary("fonts of a test", library);
		font.__fontID = "fonts of a test:font";
		Assert.equals(width, new TextFace(font, "Test", false, false, true).__averageWidth);
		font.__fontID = "fonts of a test:other";
		Assert.equals(known, new TextFace(font, "Test", false, false, true).__averageWidth);
		openfl.utils.Assets.unloadLibrary("fonts of a test");
		#end
	}
	#end

	#if (sys && lime >= "8.4.0")
	/** A font that is made from bytes has all of its tables too. The numbers are those of Source Sans Pro, with which AIR 32 gives 18. **/
	public function test_tablesOfAFontFromBytes()
	{
		function make():Font
		{
			return makeFont(function(bytes, entry, table)
			{
				for (value in [[68, 750], [70, -250]])
				{
					bytes.set(table + value[0], value[1] >> 8 & 0xFF);
					bytes.set(table + value[0] + 1, value[1] & 0xFF);
				}
			});
		}

		var font = make();
		font.fontName = "Test Of Bytes";
		Font.__registeredFonts.push(font);
		var description = new FontDescription("Test Of Bytes", NORMAL, NORMAL, EMBEDDED_CFF);
		var block = new TextBlock(new TextElement("Patsy", new ElementFormat(description, 24)));
		var line = block.createTextLine(null, 10000);
		Assert.floatEquals(18, line.ascent);
		Assert.floatEquals(6, line.descent);

		// also while others are collected
		for (i in 0...20)
		{
			var other = new TextFace(make(), "Test", false, false, true);
			Assert.equals(0.75, other.ascent);
			Assert.equals(0.25, other.descent);
			#if cpp
			cpp.vm.Gc.run(true);
			#elseif neko
			neko.vm.Gc.run(true);
			#elseif hl
			hl.Gc.major();
			#end
		}

		// A table that would be behind the end of the file is not read
		var broken = makeFont(function(bytes, entry, table) for (i in 0...4) bytes.set(entry + 8 + i, i == 0 ? 0x7F : 0xFF));
		if (broken == null) Assert.pass("FreeType refuses it");
		else
			Assert.equals(1.068, new TextFace(broken, "Test", false, false, true).ascent);
	}
	#end

	/** The glyph of one character, be it a bracket, which text from right to left has the other one for, or one of two units. **/
	public function test_getGlyph()
	{
		function getGlyphs(units:Array<Int>, rightToLeft:Bool):Array<Int>
		{
			return TextShaper.shape(face, units, 0, units.length, rightToLeft, null).glyphs;
		}
		var left = TextShaper.getGlyph(face, "(".code), right = TextShaper.getGlyph(face, ")".code);
		Assert.isTrue(left > 0 && right > 0 && left != right);
		Assert.equals(Std.string(left), getGlyphs(["(".code], false).join(" "));
		Assert.equals(Std.string(right), getGlyphs(["(".code], true).join(" "));
		Assert.equals("0", getGlyphs([0xD835, 0xDC00], false).join(" "));
		Assert.equals("0 0", getGlyphs([0xD835, 0x4E2D], false).join(" "));
	}

	/** What a joiner is made of says nothing about the space of a text that comes later. **/
	public function test_spaceAfterJoinerOfAnotherText()
	{
		var face = new TextFace(face.font, TestFonts.SERIF, false, false, true);
		Assert.equals("0", TextShaper.shape(face, [0x200D], 0, 1, false, null).advances.join(" "));
		var glyphs = TextShaper.shape(face, [0x20, 0x61], 0, 2, false, null);
		Assert.equals("0 0", glyphs.kernings.join(" "));
		Assert.equals(260, glyphs.advances[0]);
	}

	/** A letter that has no width but the kerning has one letter of kerning less, not a number that is none. **/
	public function test_letterWithoutWidth()
	{
		var bytes = haxe.Resource.getBytes(Reflect.field(Type.getClass(face.font), "resourceName"));
		if (bytes == null)
		{
			Assert.pass("the font of the program is not a resource");
			return;
		}
		bytes = bytes.sub(0, bytes.length);
		var units = ["V".code, "A".code], plain = TextShaper.shape(face, units, 0, 2, false, null);
		Assert.isTrue(plain.kernings[0] < 0);
		for (i in 0...(bytes.get(4) << 8 | bytes.get(5)))
		{
			var record = 12 + i * 16;
			if (bytes.sub(record, 4).toString() != "hmtx") continue;
			var position = (bytes.get(record + 8) << 24) | (bytes.get(record + 9) << 16) | (bytes.get(record + 10) << 8) | bytes.get(record + 11);
			for (j in 0...2) bytes.set(position + plain.glyphs[0] * 4 + j, 0);
		}
		var other = new TextFace(Font.fromBytes(openfl.utils.ByteArray.fromBytes(bytes)), "Test", false, false, true);
		for (i in 0...2)
		{
			var glyphs = TextShaper.shape(other, units, 0, 2, false, null);
			Assert.equals(plain.kernings[0], glyphs.advances[0]);
			Assert.equals(plain.advances[1], glyphs.advances[1]);
			Assert.equals("0 0", glyphs.kernings.join(" "));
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
		result.__parseTables(function(position, length) return file.sub(position, length), file.length);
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
		check("9 2", [[1, 2, 1, 1], [1, 1, 2, 3]]);
		check("9 2", [[1, 2, 1, 1], [1, 0, 1, 1]]);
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

#if (sys && lime && tools)
private class FontLibrary extends openfl.utils.AssetLibrary
{
	private var __font:Bytes;

	public function new(font:Bytes)
	{
		super();
		__font = font;
	}

	public override function exists(id:String, type:String):Bool
	{
		return id == "font";
	}

	public override function getBytes(id:String):lime.utils.Bytes
	{
		return id == "font" ? lime.utils.Bytes.fromBytes(__font) : null;
	}

	public override function isLocal(id:String, type:String):Bool
	{
		return id == "font";
	}
}
#end
#end

package;

import openfl.text.AntiAliasType;
import openfl.text.Font;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
	How wide the letters of fonts are where FreeType measures them. The widths are
	those that Adobe AIR 32 gives on Windows, where a letter of an embedded font is as
	wide as the font has it, and one of a system font is fitted to whole pixels.
**/
class TextAdvanceTest extends Test
{
	#if (sys && lime_cffi && !flash)
	private static inline var SENTENCE = "The quick";

	private var fontName:String;

	private function setup():Void
	{
		fontName = register(findNotoSans());
	}

	// OpenFL's own font, from wherever under the repository the suite runs
	private function findNotoSans():String
	{
		var path = "assets/fonts/NotoSans-Regular.ttf";
		var depth = 0;
		while (!FileSystem.exists(path) && depth++ < 8)
		{
			path = "../" + path;
		}
		return path;
	}

	private function register(path:String):String
	{
		var font = Font.fromFile(path);
		Assert.notNull(font);
		Font.registerFont(font);
		return font.fontName;
	}

	private function createField(fontName:String, size:Int, embedFonts:Bool, text:String):TextField
	{
		var textField = new TextField();
		textField.width = 1000;
		textField.embedFonts = embedFonts;
		textField.defaultTextFormat = new TextFormat(fontName, size);
		textField.text = text;
		return textField;
	}

	private function getWidths(textField:TextField):Array<Float>
	{
		return [for (i in 0...textField.length) textField.getCharBoundaries(i).width];
	}

	private function assertWidths(expected:Array<Float>, textField:TextField):Void
	{
		var widths = getWidths(textField);
		Assert.equals(expected.length, widths.length);

		for (i in 0...expected.length)
		{
			// AIR has them in twentieths of a pixel
			Assert.floatEquals(expected[i], widths[i], 0.06, 'expected ${expected[i]} but it is ${widths[i]} at $i');
		}
	}

	public function test_embedded()
	{
		assertWidths([6.1, 6.75, 6.2, 2.85, 6.75, 6.75, 2.8, 5.25, 5.85], createField(fontName, 11, true, SENTENCE));
		assertWidths([7.75, 8.65, 7.85, 3.6, 8.6, 8.65, 3.6, 6.7, 7.45], createField(fontName, 14, true, SENTENCE));
	}

	public function test_system()
	{
		var fonts = "C:/Windows/Fonts/";

		if (!FileSystem.exists(fonts + "arial.ttf") || !FileSystem.exists(fonts + "cour.ttf"))
		{
			Assert.pass("These fonts come with Windows");
			return;
		}

		var arial = register(fonts + "arial.ttf");
		assertWidths([9, 8, 8, 4, 8, 8, 3, 7, 7], createField(arial, 14, false, SENTENCE));
		assertWidths([8.55, 7.75, 7.75, 3.85, 7.75, 7.75, 3.1, 7, 7], createField(arial, 14, true, SENTENCE));

		var courier = register(fonts + "cour.ttf");
		assertWidths([7, 7, 7, 7, 7, 7, 7, 7, 7], createField(courier, 11, false, SENTENCE));
		assertWidths([8, 8, 8, 8, 8, 8, 8, 8, 8], createField(courier, 14, false, SENTENCE));
	}

	// AIR was not asked for this font, but whole pixels are what it gives for each system font
	public function test_system_wholePixels()
	{
		var own = getWidths(createField(fontName, 11, true, SENTENCE));
		var widths = getWidths(createField(fontName, 11, false, SENTENCE));

		for (i in 0...widths.length)
		{
			Assert.equals(Math.round(widths[i]), widths[i]);
			Assert.isTrue(Math.abs(widths[i] - own[i]) < 1);
		}
	}

	// A field with text takes the widths of the other kind, and has the first ones again after that
	public function test_embedFonts_change()
	{
		var textField = createField(fontName, 11, false, SENTENCE);
		var widths = getWidths(textField);
		textField.embedFonts = true;
		assertWidths([6.1, 6.75, 6.2, 2.85, 6.75, 6.75, 2.8, 5.25, 5.85], textField);
		textField.embedFonts = false;
		assertWidths(widths, textField);

		textField = createField(fontName, 11, true, SENTENCE);
		getWidths(textField);
		textField.embedFonts = false;
		assertWidths(widths, textField);
	}

	// A font without programs of its own to fit its letters to pixels, which FreeType's auto-hinter
	// widens: T, O, G and m by a pixel each with FreeType 2.14
	public function test_withoutInstructions()
	{
		var bytes = File.getBytes(findNotoSans());

		// Under other names in the table directory, FreeType does not find the programs
		for (i in 0...bytes.get(4) << 8 | bytes.get(5))
		{
			var tag = bytes.getString(12 + i * 16, 4);
			if (tag == "fpgm" || tag == "prep") bytes.set(12 + i * 16, "x".code);
		}

		var font = Font.fromBytes(ByteArray.fromBytes(bytes));
		Assert.notNull(font);
		font.fontName = "Noto Sans without instructions";
		Font.registerFont(font);

		var text = "T O G m";
		var own = [6.11, 2.86, 8.59, 2.86, 8.02, 2.86, 10.28];
		assertWidths(own, createField(fontName, 11, true, text));
		assertWidths(own, createField(font.fontName, 11, true, text));
		assertWidths([for (width in own) Math.round(width)], createField(font.fontName, 11, false, text));
	}

	// Without hinting, a letter is as wide as the font has it. This holds for a field that had other widths before
	public function test_antiAliasType_change()
	{
		var own = getWidths(createField(fontName, 11, true, SENTENCE));
		var textField = createField(fontName, 11, false, SENTENCE);
		var widths = getWidths(textField);
		textField.antiAliasType = AntiAliasType.ADVANCED;
		textField.sharpness = 400;
		textField.text = "";
		textField.text = SENTENCE;
		assertWidths(own, textField);

		textField.antiAliasType = AntiAliasType.NORMAL;
		textField.text = "";
		textField.text = SENTENCE;
		assertWidths(widths, textField);
	}
	#else
	public function test_measured()
	{
		Assert.pass("FreeType does not measure text here");
	}
	#end
}

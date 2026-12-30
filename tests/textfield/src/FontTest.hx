package;

import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.text.Font;
import openfl.text.FontType;
import openfl.text.TextField;
import openfl.text.TextFormat;
#if !flash
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
#end
import utest.Assert;
import utest.Test;

class FontTest extends Test
{
	public function test_fontName()
	{
		// TODO: Confirm functionality

		var font = new Font();
		var exists = font.fontName;

		Assert.isNull(exists);
	}

	public function test_fontStyle()
	{
		// TODO: Confirm functionality

		var font = new Font();
		var exists = font.fontStyle;

		Assert.isNull(exists);
	}

	public function test_fontType()
	{
		// TODO: Confirm functionality

		var font = new Font();
		var exists = font.fontType;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var font = new Font();
		Assert.notNull(font);
	}

	public function test_enumerateFonts()
	{
		Font.registerFont(GlyphFont);
		// This opens a font that is not embedded
		var textField = new TextField();
		textField.defaultTextFormat = new TextFormat(TestFont.getSans());
		textField.text = "text";
		Assert.isTrue(textField.textWidth > 0);

		var fonts = Font.enumerateFonts();
		Assert.isTrue(fonts.length > 0);
		for (font in fonts)
		{
			Assert.equals(FontType.EMBEDDED, font.fontType);
		}

		// The list is the caller's own
		var length = fonts.length;
		fonts.pop();
		Assert.equals(length, Font.enumerateFonts().length);
	}

	#if ((lime && native) || flash)
	#if (native && lime >= "8.4.0")
	// A file can have more than one font
	public function test_enumerateFonts_ofCollection()
	{
		var directory = lime.system.System.fontsDirectory;
		var names = [for (font in Font.enumerateFonts(true)) font.fontName];

		if (directory != null && sys.FileSystem.exists(directory))
		{
			for (file in sys.FileSystem.readDirectory(directory))
			{
				if (!StringTools.endsWith(file.toLowerCase(), ".ttc")) continue;
				for (i in 0...3)
				{
					var font = lime.text.Font.fromFile(directory + file, i);
					if (font != null) Assert.contains(font.name, names, '$file $i');
				}
			}
		}

		Assert.isTrue(names.length > 0 || directory == null);
	}
	#end

	public function test_enumerateFonts_ofDevice()
	{
		Font.registerFont(GlyphFont);
		var embedded = 0;
		var names = new Map<String, Bool>();
		for (font in Font.enumerateFonts(true))
		{
			if (font.fontType == FontType.EMBEDDED)
			{
				embedded++;
				continue;
			}
			Assert.equals(FontType.DEVICE, font.fontType);
			var name = font.fontName + ", " + font.fontStyle;
			Assert.isFalse(names.exists(name), name + " is there twice");
			names.set(name, true);
		}
		Assert.equals(Font.enumerateFonts().length, embedded);
	}
	#end

	public function test_registerFont()
	{
		Font.registerFont(GlyphFont);
		var length = Font.enumerateFonts().length;
		Font.registerFont(GlyphFont);
		Assert.equals(length, Font.enumerateFonts().length);

		#if !flash
		var font = new Font("Test");
		Font.registerFont(font);
		Font.registerFont(font);
		var fonts = Font.enumerateFonts();
		Assert.equals(length + 1, fonts.length);
		Assert.equals(font, fonts[length]);
		Assert.equals(FontType.EMBEDDED, font.fontType);
		@:privateAccess Font.__registeredFonts.remove(font);
		#end
	}

	#if !flash
	#if !flash
	// Tools for the web make such fonts
	public function test_registerFont_withoutName()
	{
		var length = Font.enumerateFonts().length, font = new Font();
		Font.registerFont(font);
		Assert.equals(font, Font.enumerateFonts()[length]);
		Assert.isFalse(FontDescription.isFontCompatible("No Such Font", FontWeight.NORMAL, FontPosture.NORMAL));
		@:privateAccess Font.__registeredFonts.remove(font);
	}
	#end

	public function test_registerFont_wrong()
	{
		// OpenFL's externs of Flash catch these
		try
		{
			Font.registerFont(null);
			Assert.fail("nothing is thrown");
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
		}

		for (value in ([Sprite, new Sprite()] : Array<Dynamic>))
		{
			try
			{
				Font.registerFont(value);
				Assert.fail("nothing is thrown");
			}
			catch (error:ArgumentError)
			{
				Assert.equals(1508, error.errorID);
			}
		}
	}
	#end

	#if (lime || flash)
	public function test_hasGlyphs()
	{
		var font:Font = new GlyphFont();
		Assert.isTrue(font.hasGlyphs(""));
		Assert.isTrue(font.hasGlyphs("a"));
		Assert.isTrue(font.hasGlyphs("The quick brown fox, 0123456789"));
		Assert.isTrue(font.hasGlyphs("\u0416\u00E9\u20AC"));
		#if !(js && html5)
		Assert.isFalse(font.hasGlyphs("\u4EBA"));
		Assert.isFalse(font.hasGlyphs("ab\u4EBA"));
		Assert.isFalse(font.hasGlyphs("\u4EBAab"));
		Assert.isFalse(font.hasGlyphs("\u{1F600}"));
		// Lime before 8.4 could not read these either: Thai, a Korean syllable, an emoji between letters
		Assert.isFalse(font.hasGlyphs("\u0E01"));
		Assert.isFalse(font.hasGlyphs("\uD55C"));
		Assert.isFalse(font.hasGlyphs("a\u{1F600}b"));
		#end

		Assert.isFalse(new Font().hasGlyphs("a"));

		try
		{
			font.hasGlyphs(null);
			Assert.fail("nothing is thrown");
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
		}
	}
	#end
}

#if (js && html5)
private class GlyphFont extends Font
{
	public function new()
	{
		super("Noto Serif");
	}
}
#else
@:font("../assets/fonts/NotoSerif-Regular.ttf")
private class GlyphFont extends Font {}
#end

package;

import openfl.errors.TypeError;
import openfl.text.Font;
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
		// TODO: Confirm functionality

		var exists = Font.enumerateFonts;

		Assert.notNull(exists);
	}

	public function test_registerFont()
	{
		// TODO: Confirm functionality

		var exists = Font.registerFont;

		Assert.notNull(exists);
	}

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

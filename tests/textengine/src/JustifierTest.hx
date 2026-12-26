package;

import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.text.engine.EastAsianJustifier;
import openfl.text.engine.JustificationStyle;
import openfl.text.engine.LineJustification;
import openfl.text.engine.SpaceJustifier;
import openfl.text.engine.TextJustifier;
import utest.Assert;

/**
	TextJustifier, SpaceJustifier and EastAsianJustifier.
**/
class JustifierTest extends EngineTest
{
	private function isSpace(justifier:TextJustifier):Bool
	{
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (justifier, SpaceJustifier);
	}

	private function assertSpace(justifier:TextJustifier, locale:String, line:LineJustification, letterSpacing:Bool, minimum:Float, optimum:Float,
			maximum:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.isTrue(isSpace(justifier), "the class", pos);
		var space:SpaceJustifier = cast justifier;
		Assert.equals(locale, space.locale, pos);
		Assert.isTrue(space.lineJustification == line, "lineJustification", pos);
		Assert.equals(letterSpacing, space.letterSpacing, pos);
		Assert.equals(minimum, space.minimumSpacing, pos);
		Assert.equals(optimum, space.optimumSpacing, pos);
		Assert.equals(maximum, space.maximumSpacing, pos);
	}

	private function assertEastAsian(justifier:TextJustifier, locale:String, line:LineJustification, style:JustificationStyle, trailing:Bool,
			?pos:haxe.PosInfos):Void
	{
		Assert.isOfType(justifier, EastAsianJustifier, pos);
		var eastAsian:EastAsianJustifier = cast justifier;
		Assert.equals(locale, eastAsian.locale, pos);
		Assert.isTrue(eastAsian.lineJustification == line, "lineJustification", pos);
		Assert.isTrue(eastAsian.justificationStyle == style, "justificationStyle", pos);
		Assert.equals(trailing, eastAsian.composeTrailingIdeographicSpaces, pos);
	}

	public function test_textJustifier()
	{
		assertError(ArgumentError, 2012, function() new TextJustifier("en", LineJustification.UNJUSTIFIED));
		// before the arguments are looked at
		assertError(ArgumentError, 2012, function() new TextJustifier("", LineJustification.UNJUSTIFIED));
		var own = new OwnJustifier("en", LineJustification.UNJUSTIFIED);
		Assert.equals("en", own.locale);
		Assert.isTrue(own.lineJustification == LineJustification.UNJUSTIFIED);
	}

	public function test_orderOfErrors()
	{
		var bad:Dynamic = "bad";
		assertError(TypeError, 2007, function() new OwnJustifier(null, LineJustification.UNJUSTIFIED), "locale");
		assertError(TypeError, 2007, function() new OwnJustifier(null, bad), "locale");
		assertError(TypeError, 2007, function() new OwnJustifier("en", null), "lineJustification");
		assertError(ArgumentError, 2004, function() new OwnJustifier("x", bad));
		assertError(ArgumentError, 2004, function() new OwnJustifier("x", null));
		assertError(ArgumentError, 2004, function() new SpaceJustifier("x", bad));
		assertError(ArgumentError, 2004, function() new EastAsianJustifier("x", bad));
		assertError(ArgumentError, 2004, function() new EastAsianJustifier("x", LineJustification.UNJUSTIFIED, bad));
		assertError(ArgumentError, 2008, function() new EastAsianJustifier("ja", bad, bad), "lineJustification");
	}

	public function test_defaults()
	{
		assertSpace(new SpaceJustifier(), "en", LineJustification.UNJUSTIFIED, false, 0.5, 1, 1.5);
		assertEastAsian(new EastAsianJustifier(), "ja", LineJustification.ALL_BUT_LAST, JustificationStyle.PUSH_IN_KINSOKU, false);
	}

	public function test_constructorArguments()
	{
		assertSpace(new SpaceJustifier("de", LineJustification.ALL_INCLUDING_LAST, true), "de", LineJustification.ALL_INCLUDING_LAST, true, 0.5, 1, 1.5);
		assertEastAsian(new EastAsianJustifier("zh", LineJustification.UNJUSTIFIED, JustificationStyle.PUSH_OUT_ONLY), "zh",
			LineJustification.UNJUSTIFIED, JustificationStyle.PUSH_OUT_ONLY, false);

		var bad:Dynamic = "bad";
		assertError(ArgumentError, 2008, function() new SpaceJustifier("en", bad), "lineJustification");
		assertError(ArgumentError, 2008, function() new EastAsianJustifier("ja", bad), "lineJustification");
		assertError(ArgumentError, 2008, function() new EastAsianJustifier("ja", LineJustification.UNJUSTIFIED, bad), "justificationStyle");
	}

	public function test_locale()
	{
		// two characters are enough, whatever they are
		for (locale in ["en", "ja", "xx", "ko_KR", "japan"])
		{
			Assert.equals(locale, new SpaceJustifier(locale).locale);
			Assert.equals(locale, new EastAsianJustifier(locale).locale);
		}
		for (locale in ["", "x"])
		{
			assertError(ArgumentError, 2004, function() new SpaceJustifier(locale));
			assertError(ArgumentError, 2004, function() new EastAsianJustifier(locale));
		}
	}

	public function test_getJustifierForLocale()
	{
		for (locale in ["ja", "zh", "ko", "ja_JP", "ja-JP", "zh-Hant", "ko_KR", "jam", "japan", "zh_"])
		{
			assertEastAsian(TextJustifier.getJustifierForLocale(locale), locale, LineJustification.ALL_BUT_LAST, JustificationStyle.PUSH_IN_KINSOKU, false);
		}
		for (locale in ["en", "EN", "JA", "de", "xx", "vi", "xja"])
		{
			assertSpace(TextJustifier.getJustifierForLocale(locale), locale, LineJustification.UNJUSTIFIED, false, 0.5, 1, 1.5);
		}
		for (locale in [null, "", "x", "j"]) assertError(ArgumentError, 2004, function() TextJustifier.getJustifierForLocale(locale));
		Assert.isFalse(TextJustifier.getJustifierForLocale("en") == TextJustifier.getJustifierForLocale("en"));
	}

	public function test_lineJustification()
	{
		var bad:Dynamic = "bad";
		for (justifier in ([new SpaceJustifier(), new EastAsianJustifier()] : Array<TextJustifier>))
		{
			for (value in [
				LineJustification.ALL_BUT_LAST,
				LineJustification.ALL_INCLUDING_LAST,
				LineJustification.UNJUSTIFIED,
				LineJustification.ALL_BUT_MANDATORY_BREAK
			])
			{
				justifier.lineJustification = value;
				Assert.isTrue(justifier.lineJustification == value);
			}
			assertError(TypeError, 2007, function() justifier.lineJustification = null, "lineJustification");
			assertError(ArgumentError, 2008, function() justifier.lineJustification = bad, "lineJustification");
			Assert.isTrue(justifier.lineJustification == LineJustification.ALL_BUT_MANDATORY_BREAK);
		}
	}

	public function test_minimumSpacing()
	{
		var justifier = new SpaceJustifier();
		for (value in [0.0, 0.25, 1.0, 0.5])
		{
			justifier.minimumSpacing = value;
			Assert.equals(value, justifier.minimumSpacing);
		}
		for (value in [-0.1, 1.1, 2.0]) assertError(ArgumentError, 2004, function() justifier.minimumSpacing = value);
		Assert.equals(0.5, justifier.minimumSpacing);
		justifier.minimumSpacing = Math.NaN;
		Assert.isTrue(Math.isNaN(justifier.minimumSpacing));
	}

	public function test_optimumSpacing()
	{
		var justifier = new SpaceJustifier();
		for (value in [0.5, 1.5, 1.2])
		{
			justifier.optimumSpacing = value;
			Assert.equals(value, justifier.optimumSpacing);
		}
		for (value in [-1.0, 0.4, 1.6]) assertError(ArgumentError, 2004, function() justifier.optimumSpacing = value);
		Assert.equals(1.2, justifier.optimumSpacing);
		justifier.optimumSpacing = Math.NaN;
		Assert.isTrue(Math.isNaN(justifier.optimumSpacing));
	}

	public function test_maximumSpacing()
	{
		var justifier = new SpaceJustifier();
		for (value in [1.0, 100.0, 1e10])
		{
			justifier.maximumSpacing = value;
			Assert.equals(value, justifier.maximumSpacing);
		}
		for (value in [-1.0, 0.0, 0.9]) assertError(ArgumentError, 2004, function() justifier.maximumSpacing = value);
		Assert.equals(1e10, justifier.maximumSpacing);
		justifier.maximumSpacing = Math.NaN;
		Assert.isTrue(Math.isNaN(justifier.maximumSpacing));
	}

	public function test_justificationStyle()
	{
		var justifier = new EastAsianJustifier();
		for (value in [
			JustificationStyle.PRIORITIZE_LEAST_ADJUSTMENT,
			JustificationStyle.PUSH_IN_KINSOKU,
			JustificationStyle.PUSH_OUT_ONLY
		])
		{
			justifier.justificationStyle = value;
			Assert.isTrue(justifier.justificationStyle == value);
		}
		var bad:Dynamic = "bad";
		assertError(TypeError, 2007, function() justifier.justificationStyle = null, "justificationStyle");
		assertError(ArgumentError, 2008, function() justifier.justificationStyle = bad, "justificationStyle");
		Assert.isTrue(justifier.justificationStyle == JustificationStyle.PUSH_OUT_ONLY);
	}

	public function test_clone()
	{
		var space = new SpaceJustifier("de", LineJustification.ALL_BUT_LAST);
		space.letterSpacing = true;
		space.maximumSpacing = 3;
		space.optimumSpacing = 2;
		space.minimumSpacing = 2;
		var copy = space.clone();
		Assert.isFalse(copy == space);
		assertSpace(copy, "de", LineJustification.ALL_BUT_LAST, true, 2, 2, 3);
		space.minimumSpacing = 0;
		space.optimumSpacing = 0;
		space.maximumSpacing = 0.25;
		assertSpace(space.clone(), "de", LineJustification.ALL_BUT_LAST, true, 0, 0, 0.25);

		var eastAsian = new EastAsianJustifier("ko", LineJustification.UNJUSTIFIED, JustificationStyle.PUSH_OUT_ONLY);
		eastAsian.composeTrailingIdeographicSpaces = true;
		copy = eastAsian.clone();
		Assert.isFalse(copy == eastAsian);
		assertEastAsian(copy, "ko", LineJustification.UNJUSTIFIED, JustificationStyle.PUSH_OUT_ONLY, true);
	}
}

private class OwnJustifier extends TextJustifier
{
	public function new(locale:String, lineJustification:LineJustification)
	{
		super(locale, lineJustification);
	}
}

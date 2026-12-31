package;

import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.text.AntiAliasType;
import openfl.text.CSMSettings;
import openfl.text.FontStyle;
import openfl.text.TextColorType;
import openfl.text.TextDisplayMode;
import openfl.text.TextRenderer;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives on Windows.
**/
class TextRendererTest extends Test
{
	public function teardown()
	{
		TextRenderer.maxLevel = 4;
		TextRenderer.displayMode = TextDisplayMode.LCD;
		TextRenderer.antiAliasType = cast "default";
	}

	private function assertTypeError(id:Int, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			Assert.isOfType(e, TypeError, pos);
			Assert.equals(id, e.errorID, pos);
			return;
		}
		Assert.fail("no error", pos);
	}

	public function test_constants()
	{
		Assert.equals("crt", (TextDisplayMode.CRT : Dynamic));
		Assert.equals("default", (TextDisplayMode.DEFAULT : Dynamic));
		Assert.equals("lcd", (TextDisplayMode.LCD : Dynamic));
		Assert.equals("dark", (TextColorType.DARK_COLOR : Dynamic));
		Assert.equals("light", (TextColorType.LIGHT_COLOR : Dynamic));
	}

	public function test_CSMSettings()
	{
		var settings = new CSMSettings(10, 0.5, -2.25);
		Assert.equals(10.0, settings.fontSize);
		Assert.equals(0.5, settings.insideCutoff);
		Assert.equals(-2.25, settings.outsideCutoff);
		settings.fontSize = -1;
		settings.insideCutoff = Math.POSITIVE_INFINITY;
		settings.outsideCutoff = Math.NaN;
		Assert.equals(-1.0, settings.fontSize);
		Assert.equals(Math.POSITIVE_INFINITY, settings.insideCutoff);
		Assert.isTrue(Math.isNaN(settings.outsideCutoff));
	}

	public function test_maxLevel()
	{
		Assert.equals(4, TextRenderer.maxLevel);
		// only these three are taken
		for (level in [3, 7, 4])
		{
			TextRenderer.maxLevel = level;
			for (other in [0, 1, 2, 5, 6, 8, 9, -1, 0x7FFFFFFF])
			{
				TextRenderer.maxLevel = other;
				Assert.equals(level, TextRenderer.maxLevel);
			}
		}
	}

	public function test_displayMode()
	{
		Assert.equals("lcd", (TextRenderer.displayMode : Dynamic));
		var words:Array<Dynamic> = ["crt", "lcd", "default", "", "CRT", "x"];
		for (word in words)
		{
			TextRenderer.displayMode = TextDisplayMode.CRT;
			Assert.equals("crt", (TextRenderer.displayMode : Dynamic));
			TextRenderer.displayMode = null;
			Assert.equals("crt", (TextRenderer.displayMode : Dynamic));
			TextRenderer.displayMode = cast word;
			Assert.equals(word == "crt" ? "crt" : "lcd", (TextRenderer.displayMode : Dynamic));
		}
	}

	public function test_antiAliasType()
	{
		Assert.equals("default", (TextRenderer.antiAliasType : Dynamic));
		var words:Array<Dynamic> = ["on", "default", "off"];
		for (word in words)
		{
			TextRenderer.antiAliasType = cast word;
			Assert.equals(word, (TextRenderer.antiAliasType : Dynamic));
		}
		words = ["advanced", "normal", "ON", "", "x"];
		for (word in words)
		{
			TextRenderer.antiAliasType = cast "on";
			TextRenderer.antiAliasType = cast word;
			Assert.equals("off", (TextRenderer.antiAliasType : Dynamic));
		}
		TextRenderer.antiAliasType = cast "on";
		TextRenderer.antiAliasType = AntiAliasType.ADVANCED;
		Assert.equals("off", (TextRenderer.antiAliasType : Dynamic));
		TextRenderer.antiAliasType = cast "on";
		assertTypeError(2007, function() TextRenderer.antiAliasType = null);
		Assert.equals("on", (TextRenderer.antiAliasType : Dynamic));
	}

	public function test_setAdvancedAntiAliasingTable()
	{
		var set = function(name:String, style:FontStyle, color:TextColorType, table:Array<Dynamic>):Void
		{
			TextRenderer.setAdvancedAntiAliasingTable(name, style, color, table);
		}
		var settings = new CSMSettings(10, 0.5, -0.5), dark = TextColorType.DARK_COLOR;
		set("Arial", FontStyle.REGULAR, dark, [settings, new CSMSettings(5, Math.NaN, 1)]);
		set("no such font", FontStyle.BOLD_ITALIC, TextColorType.LIGHT_COLOR, []);
		set("", FontStyle.BOLD, cast "x", null);
		var wrong:Array<Array<Dynamic>> = [
			[1],
			["a"],
			[null],
			[settings, {fontSize: 10, insideCutoff: 0.5, outsideCutoff: -0.5}]
		];
		for (table in wrong)
		{
			assertTypeError(2005, function() set("Arial", FontStyle.REGULAR, dark, table));
		}
		// what is missing is told first
		assertTypeError(2007, function() set(null, FontStyle.REGULAR, dark, [1]));
		assertTypeError(2007, function() set("Arial", null, dark, [1]));
		assertTypeError(2007, function() set("Arial", FontStyle.REGULAR, null, [1]));
	}
}

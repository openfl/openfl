package;

import openfl.text.Font;
import openfl.text.FontStyle;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import utest.Assert;

/**
	FontDescription and ElementFormat with fonts of the program, those in OpenFL's assets
	folder. The values are what AIR 32 gives for the same files.
**/
class EmbeddedFontTest extends EngineTest
{
	private static var SERIF:Array<Float> = [-21.36, 27.2, -6.44, 1, 2, 1, 0.075, 0.6, -0.35, 0.6, 0];
	private static var MONO:Array<Float> = [
		-18.5546875, 23.4375, -4.86328125, 0.99609375, 1.50390625, 0.99609375, 0.1396484375, 0.64990234375, -0.4765625, 0.64990234375, 0
	];
	private static var MISSING:Array<Float> = [-13.56, 20, -4.74, 1, 1.5, 1, 0.075, 0.6, -0.35, 0.6, 4];

	private var fonts:Array<Font>;

	public function setup()
	{
		fonts = @:privateAccess Font.__registeredFonts.copy();
		Font.registerFont(NotoSerif);
		Font.registerFont(NotoMono);
	}

	public function teardown()
	{
		@:privateAccess Font.__registeredFonts = fonts;
	}

	private function assertMetrics(expected:Array<Float>, name:String, lookup:FontLookup, ?pos:haxe.PosInfos):Void
	{
		var metrics = new ElementFormat(new FontDescription(name, FontWeight.NORMAL, FontPosture.NORMAL, lookup), 20).getFontMetrics();
		Assert.equals(0.0, metrics.emBox.x, pos);
		Assert.floatEquals(metrics.emBox.height, metrics.emBox.width, null, "the width", pos);
		var values = [
			metrics.emBox.y, metrics.emBox.height, metrics.strikethroughOffset, metrics.strikethroughThickness, metrics.underlineOffset,
			metrics.underlineThickness, metrics.subscriptOffset, metrics.subscriptScale, metrics.superscriptOffset, metrics.superscriptScale, metrics.lineGap
		];
		for (i in 0...values.length) Assert.floatEquals(expected[i], values[i], null, "value " + i + " is " + values[i] + ", not " + expected[i], pos);
	}

	public function test_getFontMetrics()
	{
		assertMetrics(SERIF, "Noto Serif", FontLookup.EMBEDDED_CFF);
		assertMetrics(MONO, "Noto Mono", FontLookup.EMBEDDED_CFF);
	}

	public function test_names()
	{
		assertMetrics(SERIF, "noto serif", FontLookup.EMBEDDED_CFF);
		assertMetrics(MONO, "NoSuchFontAnywhere, Noto Mono", FontLookup.EMBEDDED_CFF);
		assertMetrics(SERIF, "Noto Serif,Noto Mono", FontLookup.EMBEDDED_CFF);
		assertMetrics(MONO, "Noto Mono,Noto Serif", FontLookup.EMBEDDED_CFF);
		// a font of the system is not looked for
		for (name in ["", "_sans", "NoSuchFontAnywhere,_sans", "Arial"]) assertMetrics(MISSING, name, FontLookup.EMBEDDED_CFF);
	}

	public function test_path()
	{
		for (font in @:privateAccess Font.__registeredFonts)
		{
			if (font.fontName == "Noto Mono") @:privateAccess font.__fontPath = "fonts/mono.ttf";
		}
		assertMetrics(MONO, "fonts/mono.ttf", FontLookup.EMBEDDED_CFF);
		assertMetrics(MONO, "NoSuchFontAnywhere,fonts/mono.ttf", FontLookup.DEVICE);
		assertMetrics(MISSING, "fonts/other.ttf", FontLookup.DEVICE);
	}

	public function test_deviceLookup()
	{
		// AIR finds no font here. As in a TextField, OpenFL takes the fonts of the program too
		assertMetrics(SERIF, "Noto Serif", FontLookup.DEVICE);
		assertMetrics(MISSING, "", FontLookup.DEVICE);
	}

	private function register(font:Font, name:String, style:FontStyle):Void
	{
		font.fontName = name;
		font.fontStyle = style;
		Font.registerFont(font);
	}

	public function test_styles()
	{
		register(new NotoSerif(), "OwnBold", FontStyle.BOLD);
		register(new NotoSerif(), "OwnItalic", FontStyle.ITALIC);
		register(new NotoSerif(), "OwnBoth", FontStyle.BOLD_ITALIC);
		register(new NotoSerif(), "OwnRegular", FontStyle.REGULAR);
		var styles = ["OwnRegular", "OwnBold", "OwnItalic", "OwnBoth"];
		for (i in 0...4)
		{
			for (style in 0...4)
			{
				var weight = style & 1 == 0 ? FontWeight.NORMAL : FontWeight.BOLD;
				var posture = style & 2 == 0 ? FontPosture.NORMAL : FontPosture.ITALIC;
				Assert.equals(i == style, FontDescription.isFontCompatible(styles[i], weight, posture), styles[i] + " " + style);
				Assert.isFalse(FontDescription.isDeviceFontCompatible(styles[i], weight, posture), styles[i] + " " + style);
			}
			// a family without the style gives another
			assertMetrics(SERIF, styles[i], FontLookup.EMBEDDED_CFF);
		}
	}

	public function test_familyOfTwoStyles()
	{
		var assertStyle = function(expected:Float, weight:FontWeight, posture:FontPosture, ?pos:haxe.PosInfos)
		{
			var format = new ElementFormat(new FontDescription("Own", weight, posture, FontLookup.EMBEDDED_CFF), 20);
			Assert.floatEquals(expected, format.getFontMetrics().emBox.height, null, null, pos);
		}
		for (style in [FontStyle.BOLD, FontStyle.ITALIC])
		{
			@:privateAccess Font.__registeredFonts = fonts.copy();
			register(new NotoSerif(), "Own", FontStyle.REGULAR);
			register(new NotoMono(), "Own", style);
			assertStyle(SERIF[1], FontWeight.NORMAL, FontPosture.NORMAL);
			assertStyle(style == FontStyle.BOLD ? MONO[1] : SERIF[1], FontWeight.BOLD, FontPosture.NORMAL);
			assertStyle(style == FontStyle.BOLD ? SERIF[1] : MONO[1], FontWeight.NORMAL, FontPosture.ITALIC);
		}
	}

	public function test_otherRegisteredFonts()
	{
		// the list can have fonts without a name, and those of the system that a TextField opened
		var nameless = new NotoSerif();
		nameless.fontName = null;
		var ofTheSystem = new NotoSerif();
		ofTheSystem.fontName = "OwnOfTheSystem";
		@:privateAccess ofTheSystem.__fontPath = lime.system.System.fontsDirectory + "/own.ttf";
		@:privateAccess Font.__registeredFonts = [null, nameless, ofTheSystem, new NotoMono()];
		Assert.isFalse(FontDescription.isFontCompatible("OwnOfTheSystem", FontWeight.NORMAL, FontPosture.NORMAL));
		Assert.isFalse(FontDescription.isFontCompatible(null, FontWeight.NORMAL, FontPosture.NORMAL));
		Assert.isTrue(FontDescription.isFontCompatible("Noto Mono", FontWeight.NORMAL, FontPosture.NORMAL));
		assertMetrics(MISSING, "OwnOfTheSystem", FontLookup.EMBEDDED_CFF);
		assertMetrics(MONO, "Noto Mono", FontLookup.EMBEDDED_CFF);
		#if mac
		@:privateAccess ofTheSystem.__fontPath = "/System/Library/Fonts/Supplemental/own.ttf";
		Assert.isFalse(FontDescription.isFontCompatible("OwnOfTheSystem", FontWeight.NORMAL, FontPosture.NORMAL));
		assertMetrics(MISSING, "OwnOfTheSystem", FontLookup.EMBEDDED_CFF);
		#end
	}

	public function test_registeredAgain()
	{
		// A font that nothing uses any more is collected. With Lime before 8.4 that crashed
		var widths = [];
		for (i in 0...60)
		{
			@:privateAccess Font.__registeredFonts = fonts.copy();
			Font.registerFont(NotoSerif);
			var format = new ElementFormat(new FontDescription("Noto Serif", FontWeight.NORMAL, FontPosture.NORMAL, FontLookup.EMBEDDED_CFF), 20);
			var width = new TextBlock(new TextElement("mm mm", format)).createTextLine(null, 1000).textWidth;
			if (widths.indexOf(width) == -1) widths.push(width);
			#if neko
			neko.vm.Gc.run(true);
			#elseif cpp
			cpp.vm.Gc.run(true);
			#elseif hl
			hl.Gc.major();
			#end
		}
		Assert.equals(1, widths.length);
		Assert.isTrue(widths[0] > 0);
	}

	public function test_isFontCompatible()
	{
		for (name in ["Noto Serif", "noto serif"])
		{
			Assert.isTrue(FontDescription.isFontCompatible(name, FontWeight.NORMAL, FontPosture.NORMAL));
			Assert.isFalse(FontDescription.isFontCompatible(name, FontWeight.BOLD, FontPosture.NORMAL));
			Assert.isFalse(FontDescription.isFontCompatible(name, FontWeight.NORMAL, FontPosture.ITALIC));
		}
		for (name in [" Noto Serif", "Noto Serif,Noto Mono", "Noto"])
		{
			Assert.isFalse(FontDescription.isFontCompatible(name, FontWeight.NORMAL, FontPosture.NORMAL), name);
		}
	}
}

@:font("../assets/fonts/NotoSerif-Regular.ttf")
private class NotoSerif extends Font {}

@:font("../assets/fonts/NotoMono-Regular.ttf")
private class NotoMono extends Font {}

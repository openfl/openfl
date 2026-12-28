package;

import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.text.engine.CFFHinting;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.RenderingMode;
import utest.Assert;

class FontDescriptionTest extends EngineTest
{
	private static inline var MISSING:String = "NoSuchFontAnywhere";

	private function assertValues(description:FontDescription, fontName:String, bold:Bool, italic:Bool, embedded:Bool, cff:Bool, stems:Bool,
			?pos:haxe.PosInfos):Void
	{
		Assert.equals(fontName, description.fontName, pos);
		Assert.isTrue(description.fontWeight == (bold ? FontWeight.BOLD : FontWeight.NORMAL), "fontWeight", pos);
		Assert.isTrue(description.fontPosture == (italic ? FontPosture.ITALIC : FontPosture.NORMAL), "fontPosture", pos);
		Assert.isTrue(description.fontLookup == (embedded ? FontLookup.EMBEDDED_CFF : FontLookup.DEVICE), "fontLookup", pos);
		Assert.isTrue(description.renderingMode == (cff ? RenderingMode.CFF : RenderingMode.NORMAL), "renderingMode", pos);
		Assert.isTrue(description.cffHinting == (stems ? CFFHinting.HORIZONTAL_STEM : CFFHinting.NONE), "cffHinting", pos);
	}

	private function make():FontDescription
	{
		return new FontDescription("Arial", FontWeight.BOLD, FontPosture.ITALIC, FontLookup.EMBEDDED_CFF, RenderingMode.NORMAL, CFFHinting.NONE);
	}

	private static function weight(word:String):FontWeight
	{
		return #if flash cast word #else word #end;
	}

	private static function posture(word:String):FontPosture
	{
		return #if flash cast word #else word #end;
	}

	public function test_defaults()
	{
		var description = new FontDescription();
		assertValues(description, "_serif", false, false, false, true, true);
		Assert.isFalse(description.locked);
	}

	public function test_constructorArguments()
	{
		assertValues(make(), "Arial", true, true, true, false, false);
	}

	public function test_setters()
	{
		var description = new FontDescription();
		description.fontName = "Arial";
		assertValues(description, "Arial", false, false, false, true, true);
		description.fontWeight = FontWeight.BOLD;
		assertValues(description, "Arial", true, false, false, true, true);
		description.fontPosture = FontPosture.ITALIC;
		assertValues(description, "Arial", true, true, false, true, true);
		description.fontLookup = FontLookup.EMBEDDED_CFF;
		assertValues(description, "Arial", true, true, true, true, true);
		description.renderingMode = RenderingMode.NORMAL;
		assertValues(description, "Arial", true, true, true, false, true);
		description.cffHinting = CFFHinting.NONE;
		assertValues(description, "Arial", true, true, true, false, false);
		description.fontName = "";
		Assert.equals("", description.fontName);
	}

	public function test_clone()
	{
		var description = make();
		description.locked = true;
		var clone = description.clone();
		Assert.isFalse(clone == description);
		assertValues(clone, "Arial", true, true, true, false, false);
		Assert.isFalse(clone.locked);
	}

	public function test_errors()
	{
		var description = make();
		assertError(TypeError, 2007, function() description.fontName = null, "fontName");
		assertError(TypeError, 2007, function() description.fontWeight = null, "fontWeight");
		assertError(TypeError, 2007, function() description.fontPosture = null, "fontPosture");
		assertError(TypeError, 2007, function() description.fontLookup = null, "fontLookup");
		assertError(TypeError, 2007, function() description.renderingMode = null, "renderingMode");
		assertError(TypeError, 2007, function() description.cffHinting = null, "cffHinting");
		var bad:Dynamic = "bad";
		assertError(ArgumentError, 2008, function() description.fontLookup = bad, "fontLookup");
		assertError(ArgumentError, 2008, function() description.renderingMode = bad, "renderingMode");
		assertError(ArgumentError, 2008, function() description.cffHinting = bad, "cffHinting");
		assertError(ArgumentError, 2008, function() new FontDescription("Arial", FontWeight.BOLD, FontPosture.NORMAL, bad, bad), "fontLookup");
		assertValues(description, "Arial", true, true, true, false, false);
	}

	public function test_unknownWeightAndPosture()
	{
		var description = make();
		for (word in ["bad", "", "Bold", "NORMAL", " italic", "italic "])
		{
			assertError(ArgumentError, 2008, function() description.fontWeight = weight(word), "fontWeight");
			assertError(ArgumentError, 2008, function() description.fontPosture = posture(word), "fontPosture");
		}
		assertError(ArgumentError, 2008, function() description.fontWeight = weight("italic"), "fontWeight");
		assertError(ArgumentError, 2008, function() description.fontPosture = posture("bold"), "fontPosture");
		assertValues(description, "Arial", true, true, true, false, false);
		description.fontWeight = weight("normal");
		description.fontPosture = posture("normal");
		assertValues(description, "Arial", false, false, true, false, false);
		description.fontWeight = weight("bold");
		description.fontPosture = posture("italic");
		assertValues(description, "Arial", true, true, true, false, false);

		// the first wrong parameter counts
		var bad:Dynamic = "bad";
		assertError(ArgumentError, 2008, function() new FontDescription("Arial", weight("bad"), posture("bad")), "fontWeight");
		assertError(ArgumentError, 2008, function() new FontDescription("Arial", FontWeight.BOLD, posture("bad"), bad), "fontPosture");
	}

	public function test_locked()
	{
		var description = make();
		description.locked = false;
		description.locked = true;
		Assert.isTrue(description.locked);
		for (call in [
			function() description.fontName = "a",
			function() description.fontName = null,
			function() description.fontWeight = FontWeight.NORMAL,
			function() description.fontPosture = FontPosture.NORMAL,
			function() description.fontLookup = FontLookup.DEVICE,
			function() description.renderingMode = RenderingMode.CFF,
			function() description.cffHinting = CFFHinting.HORIZONTAL_STEM,
			function() description.locked = true,
			function() description.locked = false
		])
		{
			assertError(IllegalOperationError, 2185, call);
		}
		assertValues(description, "Arial", true, true, true, false, false);
		Assert.isTrue(description.locked);
	}

	public function test_isFontCompatible()
	{
		Assert.isFalse(FontDescription.isFontCompatible(MISSING, FontWeight.NORMAL, FontPosture.NORMAL));
		Assert.isFalse(FontDescription.isFontCompatible("", FontWeight.NORMAL, FontPosture.NORMAL));
		// a font of the system is not an embedded one
		Assert.isFalse(FontDescription.isFontCompatible("Arial", FontWeight.NORMAL, FontPosture.NORMAL));
		Assert.isFalse(FontDescription.isFontCompatible(null, FontWeight.NORMAL, FontPosture.NORMAL));
		assertError(TypeError, 2007, function() FontDescription.isFontCompatible("Arial", null, FontPosture.NORMAL), "fontWeight");
		assertError(TypeError, 2007, function() FontDescription.isFontCompatible("Arial", FontWeight.NORMAL, null), "fontPosture");
		assertError(ArgumentError, 2008, function() FontDescription.isFontCompatible("Arial", weight("bad"), posture("bad")), "fontWeight");
		assertError(ArgumentError, 2008, function() FontDescription.isFontCompatible(MISSING, FontWeight.BOLD, posture("bad")), "fontPosture");
		// null is refused before a word that is none
		assertError(TypeError, 2007, function() FontDescription.isFontCompatible("Arial", weight("bad"), null), "fontPosture");
		assertError(TypeError, 2007, function() FontDescription.isFontCompatible("Arial", null, posture("bad")), "fontWeight");
		// without a name the style does not matter
		for (name in [null, ""])
		{
			Assert.isFalse(FontDescription.isFontCompatible(name, null, null));
			Assert.isFalse(FontDescription.isFontCompatible(name, weight("bad"), FontPosture.NORMAL));
			Assert.isFalse(FontDescription.isFontCompatible(name, FontWeight.NORMAL, posture("bad")));
		}
	}

	public function test_isDeviceFontCompatible()
	{
		for (name in [MISSING, "_sans", "_serif", "_typewriter", "Arial,Verdana", MISSING + ",Arial"])
		{
			Assert.isFalse(FontDescription.isDeviceFontCompatible(name, FontWeight.NORMAL, FontPosture.NORMAL), name);
		}
		Assert.isTrue(FontDescription.isDeviceFontCompatible("", FontWeight.NORMAL, FontPosture.NORMAL));
		assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible(null, FontWeight.NORMAL, FontPosture.NORMAL), "fontName");
		assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible("Arial", null, FontPosture.NORMAL), "fontWeight");
		assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible("Arial", FontWeight.NORMAL, null), "fontPosture");
		for (name in ["", "Arial"])
		{
			assertError(ArgumentError, 2008, function() FontDescription.isDeviceFontCompatible(name, weight("bad"), posture("bad")), "fontWeight");
			assertError(ArgumentError, 2008, function() FontDescription.isDeviceFontCompatible(name, FontWeight.BOLD, posture("bad")), "fontPosture");
			assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible(name, weight("bad"), null), "fontPosture");
			assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible(name, null, posture("bad")), "fontWeight");
		}
		assertError(TypeError, 2007, function() FontDescription.isDeviceFontCompatible(null, weight("bad"), posture("bad")), "fontName");
	}

	public function test_fontsOfTheDevice()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		// Impact has one face only
		for (name in ["Arial", "arial", "Courier New", "Times New Roman", "Impact"])
		{
			for (weight in [FontWeight.NORMAL, FontWeight.BOLD])
			{
				for (posture in [FontPosture.NORMAL, FontPosture.ITALIC])
				{
					Assert.isTrue(FontDescription.isDeviceFontCompatible(name, weight, posture), name);
					Assert.isFalse(FontDescription.isFontCompatible(name, weight, posture), name);
				}
			}
		}
	}

	#if (js && html5)
	@:timeout(5000)
	@:access(openfl.text.Font)
	@:access(openfl.text.engine._internal.EngineFont)
	public function test_fontOfTheProgramInABrowser(async:utest.Async)
	{
		// the browser draws text with it, but it is none of the device
		var name = "OwnFontOfTheProgram";
		var fonts = openfl.text.Font.__registeredFonts.copy();
		var face = new js.html.FontFace(name, "local('Arial'), local('Liberation Sans'), local('DejaVu Sans')");
		untyped js.Browser.document.fonts.add(face);
		var check = function(isLoaded:Bool)
		{
			openfl.text.Font.registerFont(new openfl.text.Font(name));
			Assert.equals(isLoaded, openfl.text.engine._internal.EngineFont.__isDrawn(name));
			for (weight in [FontWeight.NORMAL, FontWeight.BOLD])
			{
				Assert.isFalse(FontDescription.isDeviceFontCompatible(name, weight, FontPosture.NORMAL));
				Assert.isFalse(FontDescription.isDeviceFontCompatible(name, weight, FontPosture.ITALIC));
			}
			// and it hides no font of the device
			openfl.text.engine._internal.EngineFont.__device = new Map();
			for (other in ["Arial", "Liberation Sans", "DejaVu Sans"])
			{
				Assert.equals(openfl.text.engine._internal.EngineFont.__isDrawn(other),
					FontDescription.isDeviceFontCompatible(other, FontWeight.NORMAL, FontPosture.NORMAL));
			}
			openfl.text.Font.__registeredFonts = fonts;
			async.done();
		}
		face.load().then(function(_) check(true), function(_) check(false));
	}
	#end

	#if (flash || lime_cffi)
	public function test_metricsOfAFontOfTheDevice()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		#if !flash
		// in a build without Lime's tools, a font that another test has registered may stand for _serif
		@:privateAccess openfl.text._internal.TextEngine.__defaultFonts = null;
		@:privateAccess openfl.text._internal.TextFace.__system = new Map();
		#end
		// emBox.y and height, strikethrough, underline, subscript, superscript, lineGap: without a style, bold, italic, and both
		var arial = [
			[-14.560546875, 18.76953125, -5.17578125, 0.99609375, 2.119140625, 1.46484375, 0.13818359375, 0.64990234375, -0.47705078125, 0.64990234375, 2.998046875],
			[-14.560546875, 18.76953125, -5.17578125, 0.99609375, 2.119140625, 2.099609375, 0.13818359375, 0.64990234375, -0.47705078125, 0.64990234375, 2.998046875],
			[-14.560546875, 18.7109375, -5.17578125, 0.99609375, 2.119140625, 1.46484375, 0.13818359375, 0.64990234375, -0.47705078125, 0.64990234375, 2.998046875],
			[-14.560546875, 18.76953125, -5.17578125, 0.99609375, 2.119140625, 2.099609375, 0.13818359375, 0.64990234375, -0.47705078125, 0.64990234375, 2.998046875]
		];
		var times = [
			[-13.8671875, 18.18359375, -5.17578125, 0.99609375, 2.177734375, 0.9765625, 0.14306640625, 0.64990234375, -0.453125, 0.64990234375, 2.998046875],
			[-13.544921875, 17.861328125, -5.17578125, 0.99609375, 2.177734375, 1.904296875, 0.14306640625, 0.64990234375, -0.453125, 0.64990234375, 2.998046875],
			[-13.88671875, 18.203125, -5.17578125, 0.99609375, 2.177734375, 0.9765625, 0.14306640625, 0.64990234375, -0.453125, 0.64990234375, 2.998046875],
			[-13.544921875, 17.861328125, -5.17578125, 0.99609375, 2.177734375, 1.904296875, 0.14306640625, 0.64990234375, -0.453125, 0.64990234375, 2.998046875]
		];
		var courier = [
			[-12.255859375, 16.025390625, -5.17578125, 0.99609375, 4.658203125, 0.8203125, 0.13916015625, 0.64990234375, -0.42236328125, 0.64990234375, 0],
			[-12.666015625, 16.845703125, -5.17578125, 0.99609375, 4.658203125, 2.001953125, 0.13916015625, 0.64990234375, -0.42236328125, 0.64990234375, 0],
			[-12.255859375, 16.025390625, -5.17578125, 0.99609375, 4.658203125, 0.8203125, 0.13916015625, 0.64990234375, -0.42236328125, 0.64990234375, 0],
			[-12.666015625, 16.845703125, -5.17578125, 0.99609375, 4.658203125, 2.001953125, 0.13916015625, 0.64990234375, -0.42236328125, 0.64990234375, 0]
		];
		for (name in ["Arial", "_sans", MISSING + ",Arial", MISSING + ",_sans"]) assertMetrics(arial, name);
		for (name in ["Times New Roman", "_serif", MISSING + ",_serif"]) assertMetrics(times, name);
		for (name in ["Courier New", "_typewriter", MISSING + ",_typewriter"]) assertMetrics(courier, name);
	}

	private function assertMetrics(expected:Array<Array<Float>>, name:String, ?pos:haxe.PosInfos):Void
	{
		for (style in 0...4)
		{
			var description = new FontDescription(name, style & 1 == 0 ? FontWeight.NORMAL : FontWeight.BOLD,
				style & 2 == 0 ? FontPosture.NORMAL : FontPosture.ITALIC);
			var metrics = new ElementFormat(description, 20).getFontMetrics();
			Assert.floatEquals(metrics.emBox.height, metrics.emBox.width, null, name, pos);
			var values = [
				metrics.emBox.y, metrics.emBox.height, metrics.strikethroughOffset, metrics.strikethroughThickness, metrics.underlineOffset,
				metrics.underlineThickness, metrics.subscriptOffset, metrics.subscriptScale, metrics.superscriptOffset, metrics.superscriptScale,
				metrics.lineGap
			];
			for (i in 0...values.length)
			{
				Assert.floatEquals(expected[style][i], values[i], null, name + " " + style + ": value " + i + " is " + values[i], pos);
			}
		}
	}
	#end
}

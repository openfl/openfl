package;

import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.system.Capabilities;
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
	}

	/** Every Windows has Arial, Courier New and Times New Roman. **/
	private function isWindows():Bool
	{
		#if html5
		return js.Browser.navigator.userAgent.indexOf("Windows") > -1;
		#else
		return Capabilities.os != null && Capabilities.os.indexOf("Windows") == 0;
		#end
	}

	public function test_fontsOfTheDevice()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		for (name in ["Arial", "arial", "Courier New", "Times New Roman"])
		{
			Assert.isTrue(FontDescription.isDeviceFontCompatible(name, FontWeight.NORMAL, FontPosture.NORMAL), name);
			Assert.isTrue(FontDescription.isDeviceFontCompatible(name, FontWeight.BOLD, FontPosture.ITALIC), name);
			Assert.isFalse(FontDescription.isFontCompatible(name, FontWeight.NORMAL, FontPosture.NORMAL), name);
		}
	}

	#if (flash || lime_cffi)
	public function test_metricsOfAFontOfTheDevice()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		for (name in ["Arial", "_sans", MISSING + ",Arial", MISSING + ",_sans"])
		{
			var metrics = new ElementFormat(new FontDescription(name), 20).getFontMetrics();
			Assert.floatEquals(-14.560546875, metrics.emBox.y, null, name);
			Assert.floatEquals(18.76953125, metrics.emBox.width, null, name);
			Assert.floatEquals(18.76953125, metrics.emBox.height, null, name);
			Assert.floatEquals(-5.17578125, metrics.strikethroughOffset, null, name);
			Assert.floatEquals(0.99609375, metrics.strikethroughThickness, null, name);
			Assert.floatEquals(2.119140625, metrics.underlineOffset, null, name);
			Assert.floatEquals(1.46484375, metrics.underlineThickness, null, name);
			Assert.floatEquals(0.13818359375, metrics.subscriptOffset, null, name);
			Assert.floatEquals(0.64990234375, metrics.subscriptScale, null, name);
			Assert.floatEquals(-0.47705078125, metrics.superscriptOffset, null, name);
			Assert.floatEquals(0.64990234375, metrics.superscriptScale, null, name);
			Assert.floatEquals(2.998046875, metrics.lineGap, null, name);
		}
	}
	#end
}

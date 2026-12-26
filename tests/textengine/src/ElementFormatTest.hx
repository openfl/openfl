package;

import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.text.engine.BreakOpportunity;
import openfl.text.engine.DigitCase;
import openfl.text.engine.DigitWidth;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.Kerning;
import openfl.text.engine.LigatureLevel;
import openfl.text.engine.TextBaseline;
import openfl.text.engine.TextRotation;
import openfl.text.engine.TypographicCase;
import utest.Assert;

class ElementFormatTest extends EngineTest
{
	public function test_defaults()
	{
		var format = new ElementFormat();
		Assert.isTrue(format.alignmentBaseline == TextBaseline.USE_DOMINANT_BASELINE);
		Assert.equals(1.0, format.alpha);
		Assert.equals(0.0, format.baselineShift);
		Assert.isTrue(format.breakOpportunity == BreakOpportunity.AUTO);
		Assert.isTrue(format.color == 0);
		Assert.isTrue(format.digitCase == DigitCase.DEFAULT);
		Assert.isTrue(format.digitWidth == DigitWidth.DEFAULT);
		Assert.isTrue(format.dominantBaseline == TextBaseline.ROMAN);
		Assert.equals(12.0, format.fontSize);
		Assert.isTrue(format.kerning == Kerning.ON);
		Assert.isTrue(format.ligatureLevel == LigatureLevel.COMMON);
		Assert.equals("en", format.locale);
		Assert.isFalse(format.locked);
		Assert.isTrue(format.textRotation == TextRotation.AUTO);
		Assert.equals(0.0, format.trackingLeft);
		Assert.equals(0.0, format.trackingRight);
		Assert.isTrue(format.typographicCase == TypographicCase.DEFAULT);
	}

	public function test_defaultFontDescription()
	{
		var format = new ElementFormat();
		var description = format.fontDescription;
		Assert.equals("_serif", description.fontName);
		Assert.isTrue(description.locked);
		Assert.isTrue(format.fontDescription == description);
		Assert.isFalse(new ElementFormat().fontDescription == description);
	}

	private function make(?description:FontDescription):ElementFormat
	{
		return new ElementFormat(description, 20, 0x123456, 0.5, TextRotation.ROTATE_90, TextBaseline.ASCENT, TextBaseline.DESCENT, 3, Kerning.AUTO, 4, 5,
			"ja", BreakOpportunity.ANY, DigitCase.LINING, DigitWidth.TABULAR, LigatureLevel.EXOTIC, TypographicCase.CAPS);
	}

	private function assertMade(format:ElementFormat):Void
	{
		Assert.equals(20.0, format.fontSize);
		Assert.isTrue(format.color == 0x123456);
		Assert.equals(0.5, format.alpha);
		Assert.isTrue(format.textRotation == TextRotation.ROTATE_90);
		Assert.isTrue(format.dominantBaseline == TextBaseline.ASCENT);
		Assert.isTrue(format.alignmentBaseline == TextBaseline.DESCENT);
		Assert.equals(3.0, format.baselineShift);
		Assert.isTrue(format.kerning == Kerning.AUTO);
		Assert.equals(4.0, format.trackingRight);
		Assert.equals(5.0, format.trackingLeft);
		Assert.equals("ja", format.locale);
		Assert.isTrue(format.breakOpportunity == BreakOpportunity.ANY);
		Assert.isTrue(format.digitCase == DigitCase.LINING);
		Assert.isTrue(format.digitWidth == DigitWidth.TABULAR);
		Assert.isTrue(format.ligatureLevel == LigatureLevel.EXOTIC);
		Assert.isTrue(format.typographicCase == TypographicCase.CAPS);
	}

	public function test_constructorArguments()
	{
		var description = new FontDescription("Arial");
		var format = make(description);
		assertMade(format);
		Assert.isTrue(format.fontDescription == description);
		Assert.isTrue(description.locked);
	}

	public function test_constructorErrors()
	{
		var bad:Dynamic = "bad";
		assertError(ArgumentError, 2004, function() new ElementFormat(null, -1));
		// the size comes first
		assertError(ArgumentError, 2004, function() new ElementFormat(null, -1, 0, 1, bad));
		assertError(ArgumentError, 2008, function() new ElementFormat(null, 12, 0, 1, bad, bad), "textRotation");
		assertError(ArgumentError, 2008, function() new ElementFormat(null, 12, 0, 1, TextRotation.AUTO, TextBaseline.USE_DOMINANT_BASELINE), "dominantBaseline");
	}

	public function test_clone()
	{
		var format = make(new FontDescription("Arial"));
		format.locked = true;
		var clone = format.clone();
		Assert.isFalse(clone == format);
		assertMade(clone);
		Assert.isFalse(clone.locked);
		Assert.isFalse(clone.fontDescription == format.fontDescription);
		Assert.equals("Arial", clone.fontDescription.fontName);
		Assert.isTrue(clone.fontDescription.locked);
	}

	public function test_fontDescription()
	{
		var format = new ElementFormat();
		var description = new FontDescription("Arial");
		format.fontDescription = description;
		Assert.isTrue(format.fontDescription == description);
		Assert.isTrue(description.locked);
		assertError(TypeError, 2007, function() format.fontDescription = null, "fontDescription");
		Assert.isTrue(format.fontDescription == description);
	}

	public function test_numbers()
	{
		var format = new ElementFormat();
		for (pair in [[-1.0, 0.0], [0.0, 0.0], [0.5, 0.5], [1.0, 1.0], [2.0, 1.0]])
		{
			format.alpha = pair[0];
			Assert.equals(pair[1], format.alpha);
		}
		format.alpha = Math.POSITIVE_INFINITY;
		Assert.equals(1.0, format.alpha);
		format.alpha = Math.NaN;
		Assert.equals(0.0, format.alpha);
		// even -0 is kept
		format.alpha = -1 / Math.POSITIVE_INFINITY;
		Assert.equals(Math.NEGATIVE_INFINITY, 1 / format.alpha);

		for (value in [-1.0, 0.0, 0.5, 1e10])
		{
			format.baselineShift = value;
			format.trackingLeft = value + 1;
			format.trackingRight = value + 2;
			Assert.equals(value, format.baselineShift);
			Assert.equals(value + 1, format.trackingLeft);
			Assert.equals(value + 2, format.trackingRight);
		}
		format.baselineShift = Math.NaN;
		format.trackingLeft = Math.NaN;
		format.trackingRight = Math.NaN;
		Assert.isTrue(Math.isNaN(format.baselineShift));
		Assert.equals(0.0, format.trackingLeft);
		Assert.equals(0.0, format.trackingRight);

		for (value in [0.0, 0.5, 720.5, 1e10])
		{
			format.fontSize = value;
			Assert.equals(value, format.fontSize);
		}
		assertError(ArgumentError, 2004, function() format.fontSize = -0.5);
		assertError(ArgumentError, 2004, function() format.fontSize = Math.NEGATIVE_INFINITY);
		Assert.equals(1e10, format.fontSize);
		format.fontSize = Math.NaN;
		Assert.equals(0.0, format.fontSize);

		var color:UInt = 0xFF123456;
		format.color = color;
		Assert.isTrue(format.color == color);
	}

	public function test_locale()
	{
		var format = new ElementFormat();
		for (locale in ["", "x", "zz", "ja_JP", "toolongalocale"])
		{
			format.locale = locale;
			Assert.equals(locale, format.locale);
		}
		assertError(TypeError, 2007, function() format.locale = null, "locale");
		Assert.equals("toolongalocale", format.locale);
	}

	public function test_constants()
	{
		var format = new ElementFormat();
		for (value in [TextBaseline.ASCENT, TextBaseline.IDEOGRAPHIC_TOP, TextBaseline.ROMAN])
		{
			format.dominantBaseline = value;
			format.alignmentBaseline = value;
			Assert.isTrue(format.dominantBaseline == value);
			Assert.isTrue(format.alignmentBaseline == value);
		}
		format.alignmentBaseline = TextBaseline.USE_DOMINANT_BASELINE;
		Assert.isTrue(format.alignmentBaseline == TextBaseline.USE_DOMINANT_BASELINE);
		// it cannot be its own
		assertError(ArgumentError, 2008, function() format.dominantBaseline = TextBaseline.USE_DOMINANT_BASELINE, "dominantBaseline");
		Assert.isTrue(format.dominantBaseline == TextBaseline.ROMAN);

		format.textRotation = TextRotation.ROTATE_270;
		format.textRotation = TextRotation.AUTO;
		Assert.isTrue(format.textRotation == TextRotation.AUTO);
	}

	/** Every setter with a value that it takes. **/
	private function setters(format:ElementFormat):Map<String, Void->Void>
	{
		return [
			"alignmentBaseline" => function() format.alignmentBaseline = TextBaseline.ROMAN,
			"alpha" => function() format.alpha = 1,
			"baselineShift" => function() format.baselineShift = 1,
			"breakOpportunity" => function() format.breakOpportunity = BreakOpportunity.ALL,
			"color" => function() format.color = 1,
			"digitCase" => function() format.digitCase = DigitCase.OLD_STYLE,
			"digitWidth" => function() format.digitWidth = DigitWidth.PROPORTIONAL,
			"dominantBaseline" => function() format.dominantBaseline = TextBaseline.ROMAN,
			"fontDescription" => function() format.fontDescription = new FontDescription(),
			"fontSize" => function() format.fontSize = 1,
			"kerning" => function() format.kerning = Kerning.OFF,
			"ligatureLevel" => function() format.ligatureLevel = LigatureLevel.NONE,
			"locale" => function() format.locale = "de",
			"textRotation" => function() format.textRotation = TextRotation.ROTATE_0,
			"trackingLeft" => function() format.trackingLeft = 1,
			"trackingRight" => function() format.trackingRight = 1,
			"typographicCase" => function() format.typographicCase = TypographicCase.TITLE
		];
	}

	public function test_locked()
	{
		var format = make();
		format.locked = false;
		format.locked = true;
		Assert.isTrue(format.locked);
		var calls = setters(format);
		for (name in calls.keys()) assertError(IllegalOperationError, 2184, calls.get(name));
		assertMade(format);

		// before the value is looked at, and the lock itself cannot be undone
		assertError(IllegalOperationError, 2184, function() format.fontSize = -1);
		assertError(IllegalOperationError, 2184, function() format.kerning = null);
		assertError(IllegalOperationError, 2184, function() format.locked = false);
		assertError(IllegalOperationError, 2184, function() format.locked = true);
		Assert.isTrue(format.locked);
	}

	public function test_unlocked()
	{
		var format = make();
		var calls = setters(format);
		for (name in calls.keys()) calls.get(name)();
		Assert.isTrue(format.alignmentBaseline == TextBaseline.ROMAN);
		Assert.equals(1.0, format.alpha);
		Assert.equals(1.0, format.baselineShift);
		Assert.isTrue(format.breakOpportunity == BreakOpportunity.ALL);
		Assert.isTrue(format.color == 1);
		Assert.isTrue(format.digitCase == DigitCase.OLD_STYLE);
		Assert.isTrue(format.digitWidth == DigitWidth.PROPORTIONAL);
		Assert.isTrue(format.dominantBaseline == TextBaseline.ROMAN);
		Assert.equals(1.0, format.fontSize);
		Assert.isTrue(format.kerning == Kerning.OFF);
		Assert.isTrue(format.ligatureLevel == LigatureLevel.NONE);
		Assert.equals("de", format.locale);
		Assert.isTrue(format.textRotation == TextRotation.ROTATE_0);
		Assert.equals(1.0, format.trackingLeft);
		Assert.equals(1.0, format.trackingRight);
		Assert.isTrue(format.typographicCase == TypographicCase.TITLE);
	}

	public function test_wrongConstants()
	{
		var format = make();
		var bad:Dynamic = "bad";
		var sets:Map<String, Dynamic->Void> = [
			"alignmentBaseline" => function(value:Dynamic) format.alignmentBaseline = value,
			"breakOpportunity" => function(value:Dynamic) format.breakOpportunity = value,
			"digitCase" => function(value:Dynamic) format.digitCase = value,
			"digitWidth" => function(value:Dynamic) format.digitWidth = value,
			"dominantBaseline" => function(value:Dynamic) format.dominantBaseline = value,
			"kerning" => function(value:Dynamic) format.kerning = value,
			"ligatureLevel" => function(value:Dynamic) format.ligatureLevel = value,
			"textRotation" => function(value:Dynamic) format.textRotation = value,
			"typographicCase" => function(value:Dynamic) format.typographicCase = value
		];
		for (name in sets.keys())
		{
			assertError(ArgumentError, 2008, function() sets.get(name)(bad), name);
			assertError(ArgumentError, 2008, function() sets.get(name)(""), name);
			assertError(TypeError, 2007, function() sets.get(name)(null), name);
		}
		assertMade(format);
	}

	public function test_getFontMetrics()
	{
		var format = new ElementFormat(new FontDescription("NoSuchFontAnywhere"), 20);
		var metrics = format.getFontMetrics();
		assertMissing(metrics, 20);
		Assert.isFalse(format.getFontMetrics() == metrics);
		Assert.isFalse(format.locked);

		format.fontSize = 1000;
		assertMissing(format.getFontMetrics(), 1000);

		// the shift, the baselines and the rotation have no part in it
		format = make(new FontDescription("NoSuchFontAnywhere"));
		assertMissing(format.getFontMetrics(), 20);
	}

	/** What AIR 32 gives for a font that is not there. **/
	private function assertMissing(metrics:openfl.text.engine.FontMetrics, size:Float):Void
	{
		Assert.floatEquals(0, metrics.emBox.x);
		Assert.floatEquals(-0.678 * size, metrics.emBox.y);
		Assert.floatEquals(size, metrics.emBox.width);
		Assert.floatEquals(size, metrics.emBox.height);
		Assert.floatEquals(-0.237 * size, metrics.strikethroughOffset);
		Assert.floatEquals(0.05 * size, metrics.strikethroughThickness);
		Assert.floatEquals(0.075 * size, metrics.underlineOffset);
		Assert.floatEquals(0.05 * size, metrics.underlineThickness);
		Assert.floatEquals(0.075, metrics.subscriptOffset);
		Assert.floatEquals(0.6, metrics.subscriptScale);
		Assert.floatEquals(-0.35, metrics.superscriptOffset);
		Assert.floatEquals(0.6, metrics.superscriptScale);
		Assert.floatEquals(0.2 * size, metrics.lineGap);
	}
}

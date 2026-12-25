package;

import openfl.text.engine.BreakOpportunity;
import openfl.text.engine.CFFHinting;
import openfl.text.engine.DigitCase;
import openfl.text.engine.DigitWidth;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.JustificationStyle;
import openfl.text.engine.Kerning;
import openfl.text.engine.LigatureLevel;
import openfl.text.engine.LineJustification;
import openfl.text.engine.RenderingMode;
import openfl.text.engine.TabAlignment;
import openfl.text.engine.TextBaseline;
import openfl.text.engine.TextLineCreationResult;
import openfl.text.engine.TextLineValidity;
import openfl.text.engine.TextRotation;
import openfl.text.engine.TypographicCase;
import utest.Assert;

/**
	The values are those of the constants in AIR 32.
**/
class EngineConstantsTest extends EngineTest
{
	private function assertValue(expected:String, value:#if flash Dynamic #else String #end, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, value, pos);
	}

	public function test_BreakOpportunity()
	{
		assertValue("all", BreakOpportunity.ALL);
		assertValue("any", BreakOpportunity.ANY);
		assertValue("auto", BreakOpportunity.AUTO);
		assertValue("none", BreakOpportunity.NONE);
	}

	public function test_CFFHinting()
	{
		assertValue("horizontalStem", CFFHinting.HORIZONTAL_STEM);
		assertValue("none", CFFHinting.NONE);
	}

	public function test_DigitCase()
	{
		assertValue("default", DigitCase.DEFAULT);
		assertValue("lining", DigitCase.LINING);
		assertValue("oldStyle", DigitCase.OLD_STYLE);
	}

	public function test_DigitWidth()
	{
		assertValue("default", DigitWidth.DEFAULT);
		assertValue("proportional", DigitWidth.PROPORTIONAL);
		assertValue("tabular", DigitWidth.TABULAR);
	}

	public function test_FontLookup()
	{
		assertValue("device", FontLookup.DEVICE);
		assertValue("embeddedCFF", FontLookup.EMBEDDED_CFF);
	}

	public function test_FontPosture()
	{
		assertValue("italic", FontPosture.ITALIC);
		assertValue("normal", FontPosture.NORMAL);
		var none:FontPosture = null;
		assertValue(null, none);
	}

	public function test_FontWeight()
	{
		assertValue("bold", FontWeight.BOLD);
		assertValue("normal", FontWeight.NORMAL);
		var none:FontWeight = null;
		assertValue(null, none);
	}

	public function test_JustificationStyle()
	{
		assertValue("prioritizeLeastAdjustment", JustificationStyle.PRIORITIZE_LEAST_ADJUSTMENT);
		assertValue("pushInKinsoku", JustificationStyle.PUSH_IN_KINSOKU);
		assertValue("pushOutOnly", JustificationStyle.PUSH_OUT_ONLY);
	}

	public function test_Kerning()
	{
		assertValue("auto", Kerning.AUTO);
		assertValue("off", Kerning.OFF);
		assertValue("on", Kerning.ON);
	}

	public function test_LigatureLevel()
	{
		assertValue("common", LigatureLevel.COMMON);
		assertValue("exotic", LigatureLevel.EXOTIC);
		assertValue("minimum", LigatureLevel.MINIMUM);
		assertValue("none", LigatureLevel.NONE);
		assertValue("uncommon", LigatureLevel.UNCOMMON);
	}

	public function test_LineJustification()
	{
		assertValue("allButLast", LineJustification.ALL_BUT_LAST);
		assertValue("allButMandatoryBreak", LineJustification.ALL_BUT_MANDATORY_BREAK);
		assertValue("allIncludingLast", LineJustification.ALL_INCLUDING_LAST);
		assertValue("unjustified", LineJustification.UNJUSTIFIED);
	}

	public function test_RenderingMode()
	{
		assertValue("cff", RenderingMode.CFF);
		assertValue("normal", RenderingMode.NORMAL);
	}

	public function test_TabAlignment()
	{
		assertValue("center", TabAlignment.CENTER);
		assertValue("decimal", TabAlignment.DECIMAL);
		assertValue("end", TabAlignment.END);
		assertValue("start", TabAlignment.START);
	}

	public function test_TextBaseline()
	{
		assertValue("ascent", TextBaseline.ASCENT);
		assertValue("descent", TextBaseline.DESCENT);
		assertValue("ideographicBottom", TextBaseline.IDEOGRAPHIC_BOTTOM);
		assertValue("ideographicCenter", TextBaseline.IDEOGRAPHIC_CENTER);
		assertValue("ideographicTop", TextBaseline.IDEOGRAPHIC_TOP);
		assertValue("roman", TextBaseline.ROMAN);
		assertValue("useDominantBaseline", TextBaseline.USE_DOMINANT_BASELINE);
	}

	public function test_TextLineCreationResult()
	{
		assertValue("complete", TextLineCreationResult.COMPLETE);
		assertValue("emergency", TextLineCreationResult.EMERGENCY);
		assertValue("insufficientWidth", TextLineCreationResult.INSUFFICIENT_WIDTH);
		assertValue("success", TextLineCreationResult.SUCCESS);
	}

	public function test_TextLineValidity()
	{
		assertValue("invalid", TextLineValidity.INVALID);
		assertValue("possiblyInvalid", TextLineValidity.POSSIBLY_INVALID);
		assertValue("static", TextLineValidity.STATIC);
		assertValue("valid", TextLineValidity.VALID);
	}

	public function test_TextRotation()
	{
		assertValue("auto", TextRotation.AUTO);
		assertValue("rotate0", TextRotation.ROTATE_0);
		assertValue("rotate180", TextRotation.ROTATE_180);
		assertValue("rotate270", TextRotation.ROTATE_270);
		assertValue("rotate90", TextRotation.ROTATE_90);
	}

	public function test_TypographicCase()
	{
		assertValue("caps", TypographicCase.CAPS);
		assertValue("capsAndSmallCaps", TypographicCase.CAPS_AND_SMALL_CAPS);
		assertValue("default", TypographicCase.DEFAULT);
		assertValue("lowercase", TypographicCase.LOWERCASE);
		assertValue("smallCaps", TypographicCase.SMALL_CAPS);
		assertValue("title", TypographicCase.TITLE);
		assertValue("uppercase", TypographicCase.UPPERCASE);
	}
}

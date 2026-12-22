package;

import openfl.display.ColorCorrection;
import openfl.display.ColorCorrectionSupport;
import openfl.errors.Error;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class StageHostTest extends Test
{
	private static function errorOf(f:Void->Void):String
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.name + " " + error.errorID + " " + error.message;
		}
		return "none";
	}

	public function test_colorCorrection()
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping colorCorrection test");
			return;
		}

		var stage = Lib.current.stage;
		Assert.equals(ColorCorrection.DEFAULT, stage.colorCorrection);
		for (value in [ColorCorrection.ON, ColorCorrection.OFF, ColorCorrection.DEFAULT])
		{
			stage.colorCorrection = value;
			Assert.equals(value, stage.colorCorrection);
		}

		stage.colorCorrection = ColorCorrection.ON;
		for (value in ["bogus", "", "On"])
		{
			Assert.equals("ArgumentError 2008 Error #2008: Parameter colorCorrection must be one of the accepted values.",
				errorOf(function() stage.colorCorrection = cast value));
		}
		Assert.equals("TypeError 2007 Error #2007: Parameter colorCorrection must be non-null.", errorOf(function() stage.colorCorrection = null));
		Assert.equals(ColorCorrection.ON, stage.colorCorrection);
		stage.colorCorrection = ColorCorrection.DEFAULT;
	}

	public function test_colorCorrection_values()
	{
		Assert.equals("default", cast ColorCorrection.DEFAULT);
		Assert.equals("off", cast ColorCorrection.OFF);
		Assert.equals("on", cast ColorCorrection.ON);
		Assert.equals("defaultOff", cast ColorCorrectionSupport.DEFAULT_OFF);
		Assert.equals("defaultOn", cast ColorCorrectionSupport.DEFAULT_ON);
		Assert.equals("unsupported", cast ColorCorrectionSupport.UNSUPPORTED);
	}

	public function test_host()
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping host test");
			return;
		}

		var stage = Lib.current.stage;
		#if flash
		// "unsupported" and "defaultOff" on the same machine: AIR tells what the window's monitor has
		Assert.isTrue(stage.colorCorrectionSupport == ColorCorrectionSupport.UNSUPPORTED
			|| stage.colorCorrectionSupport == ColorCorrectionSupport.DEFAULT_OFF);
		#else
		Assert.equals(ColorCorrectionSupport.UNSUPPORTED, stage.colorCorrectionSupport);
		#end
		Assert.isNull(stage.displayContextInfo);
		Assert.isFalse(stage.wmodeGPU);
		Assert.isFalse(stage.isFocusInaccessible());
	}
}

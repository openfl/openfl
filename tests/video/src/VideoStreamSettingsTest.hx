package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.media.H264Level;
import openfl.media.H264Profile;
import openfl.media.H264VideoStreamSettings;
import openfl.media.VideoCodec;
import openfl.media.VideoStreamSettings;
import utest.Assert;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class VideoStreamSettingsTest extends Test
{
	private function check<T:Error>(type:Class<T>, id:Int, message:String, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail("no error", pos);
		}
		catch (e:Dynamic)
		{
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (e, type), Std.string(e), pos);
			Assert.equals(id, (e : Error).errorID, pos);
			Assert.equals(message, (e : Error).message, pos);
		}
	}

	private function mode(settings:VideoStreamSettings, width:Int, height:Int, fps:Float):String
	{
		settings.setMode(width, height, fps);
		return settings.width + " " + settings.height + " " + settings.fps;
	}

	private function quality(settings:VideoStreamSettings, bandwidth:Int, quality:Int):String
	{
		settings.setQuality(bandwidth, quality);
		return settings.bandwidth + " " + settings.quality;
	}

	private function interval(settings:VideoStreamSettings, value:Int):Int
	{
		settings.setKeyFrameInterval(value);
		return settings.keyFrameInterval;
	}

	public function test_defaults()
	{
		var h264 = new H264VideoStreamSettings();
		for (settings in [new VideoStreamSettings(), h264])
		{
			Assert.equals(-1, settings.bandwidth);
			Assert.equals(-1, settings.fps);
			Assert.equals(-1, settings.height);
			Assert.equals(-1, settings.keyFrameInterval);
			Assert.equals(-1, settings.quality);
			Assert.equals(-1, settings.width);
		}
		Assert.equals("Sorenson", new VideoStreamSettings().codec);
		Assert.equals("H264Avc", h264.codec);
		Assert.equals("2.1", h264.level);
		Assert.equals("baseline", h264.profile);
	}

	public function test_setMode()
	{
		var settings = new VideoStreamSettings();
		Assert.equals("320 240 30", mode(settings, 320, 240, 30));
		Assert.equals("1 1 0", mode(settings, 0, 0, 0));
		Assert.equals("1 1 0", mode(settings, -2, -100, -2.5));
		Assert.equals("-1 5 5", mode(settings, -1, 5, 5));
		Assert.equals("5 -1 5", mode(settings, 5, -1, 5));
		Assert.equals("5 5 -1", mode(settings, 5, 5, -1));
		Assert.equals("1920 1920 60", mode(settings, 1920, 1920, 60));
		Assert.equals("1920 1920 60", mode(settings, 1921, 1921, 60.5));
		Assert.equals("320 240 29.97", mode(settings, 320, 240, 29.97));
		Assert.equals("5 6 0", mode(settings, 5, 6, Math.NaN));
	}

	public function test_setQuality()
	{
		var settings = new VideoStreamSettings();
		Assert.equals("0 0", quality(settings, 0, 0));
		Assert.equals("0 0", quality(settings, -5, -7));
		Assert.equals("-1 50", quality(settings, -1, 50));
		Assert.equals("100 -1", quality(settings, 100, -1));
		Assert.equals("2000000000 100", quality(settings, 2000000000, 100));
		Assert.equals("100 100", quality(settings, 100, 101));
	}

	public function test_setKeyFrameInterval()
	{
		var settings = new VideoStreamSettings();
		Assert.equals(1, interval(settings, 1));
		Assert.equals(1, interval(settings, 0));
		Assert.equals(1, interval(settings, -7));
		Assert.equals(-1, interval(settings, -1));
		Assert.equals(300, interval(settings, 300));
		Assert.equals(300, interval(settings, 301));
	}

	public function test_setProfileLevel()
	{
		var settings = new H264VideoStreamSettings();
		settings.setProfileLevel(H264Profile.MAIN, H264Level.LEVEL_5_1);
		Assert.equals("main 5.1", settings.profile + " " + settings.level);
		// In capitals too, which stay
		settings.setProfileLevel("Baseline", "1B");
		Assert.equals("Baseline 1B", settings.profile + " " + settings.level);

		for (level in ["1", "1.1", "1.2", "1.3", "1b", "2", "2.1", "2.2", "3", "3.1", "3.2", "4", "4.1", "4.2", "5", "5.1"])
		{
			settings.setProfileLevel("main", level);
			Assert.equals(level, settings.level);
		}

		check(ArgumentError, 2008, "Error #2008: Parameter profile must be one of the accepted values.", function() settings.setProfileLevel("high", "3"));
		check(ArgumentError, 2008, "Error #2008: Parameter profile must be one of the accepted values.", function() settings.setProfileLevel("", ""));
		for (level in ["5.2", "1.0", " 3", ""])
		{
			check(ArgumentError, 2008, "Error #2008: Parameter level must be one of the accepted values.", function() settings.setProfileLevel("main", level));
		}
		check(TypeError, 1009, "Error #1009: Cannot access a property or method of a null object reference.", function() settings.setProfileLevel(null, "3"));
		check(TypeError, 1009, "Error #1009: Cannot access a property or method of a null object reference.",
			function() settings.setProfileLevel("main", null));
		Assert.equals("main 5.1", settings.profile + " " + settings.level);
	}

	public function test_codecs()
	{
		Assert.equals("H264Avc", (VideoCodec.H264AVC : String));
		Assert.equals("Sorenson", (VideoCodec.SORENSON : String));
		Assert.equals("VP6", (VideoCodec.VP6 : String));
	}
}

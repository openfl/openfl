package;

import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.media.Video;
import utest.Assert;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class VideoTest extends Test
{
	private function check(video:Video, width:Float, height:Float, scaleX:Float, scaleY:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(width, video.width, pos);
		Assert.floatEquals(height, video.height, pos);
		Assert.floatEquals(scaleX, video.scaleX, pos);
		Assert.floatEquals(scaleY, video.scaleY, pos);
	}

	public function test_defaults()
	{
		var video = new Video();
		check(video, 320, 240, 1, 1);
		Assert.equals(0, video.videoWidth);
		Assert.equals(0, video.videoHeight);
		Assert.equals(0, video.deblocking);
		Assert.isFalse(video.smoothing);

		check(new Video(0, 0), 320, 240, 1, 1);
		check(new Video(100, 50), 100, 50, 1, 1);
		video.attachCamera(null);
		video.attachNetStream(null);
		video.clear();
	}

	public function test_negativeSize()
	{
		#if !flash
		// OpenFL has never thrown an error
		new Video(-1, 0);
		new Video(0, -1);
		var video = new Video(-5, -6);
		Assert.equals(0, video.videoWidth);
		video.width = 10;
		video.height = 12;
		check(video, 10, 12, 2, 2);
		#else
		for (size in [[-1, 0], [0, -1]])
		{
			try
			{
				new Video(size[0], size[1]);
				Assert.fail("no error");
			}
			catch (e:Dynamic)
			{
				Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (e, RangeError));
				Assert.equals(2006, (e : Error).errorID);
			}
		}
		#end
	}

	public function test_deblocking()
	{
		var video = new Video();
		video.deblocking = 3;
		Assert.equals(3, video.deblocking);
		video.deblocking = 7;
		Assert.equals(7, video.deblocking);
		video.deblocking = 8;
		Assert.equals(7, video.deblocking);
		video.deblocking = -1;
		Assert.equals(0, video.deblocking);
	}

	public function test_size()
	{
		var video = new Video();
		video.width = 640;
		check(video, 640, 240, 2, 1);
		video.scaleX = 3;
		check(video, 960, 240, 3, 1);
		video.height = 120;
		check(video, 960, 120, 3, 0.5);
		Assert.equals(320, video.getBounds(video).width);
		Assert.equals(240, video.getBounds(video).height);

		video = new Video(100, 50);
		video.rotation = 90;
		check(video, 50, 100, 1, 1);
	}

	public function test_parentSize()
	{
		var sprite = new Sprite();
		var video = new Video(10, 20);
		sprite.addChild(video);
		Assert.equals(10, sprite.width);
		Assert.equals(20, sprite.height);
		video.width = 30;
		Assert.equals(30, sprite.width);
	}
}

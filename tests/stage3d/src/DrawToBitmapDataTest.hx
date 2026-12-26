package;

import haxe.Timer;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display3D.Context3D;
import openfl.events.ErrorEvent;
import openfl.events.Event;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What `drawToBitmapData()` gives for a back buffer that is not opaque, as in AIR 32. Where there is no window with a
	renderer that has Stage3D, nothing is checked.
**/
class DrawToBitmapDataTest extends Test
{
	private var context:Context3D;
	private var requested:Bool = false;

	@:timeout(20000)
	public function setupClass(async:Async):Void
	{
		#if !flash
		if (Lib.current.stage == null || Lib.current.stage.context3D == null)
		{
			async.done();
			return;
		}
		#end

		requested = true;
		var stage3D = Lib.current.stage.stage3Ds[0];
		var onCreate:Event->Void = null;
		var onError:ErrorEvent->Void = null;
		var finish = function():Void
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			stage3D.removeEventListener(ErrorEvent.ERROR, onError);
			async.done();
		};
		onCreate = function(_):Void
		{
			context = stage3D.context3D;
			context.configureBackBuffer(64, 64, 0, true);
			finish();
		};
		onError = function(_):Void finish();
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.addEventListener(ErrorEvent.ERROR, onError);
		stage3D.requestContext3D();
	}

	private function clear(red:Int, green:Int, blue:Int, alpha:Int):Void
	{
		context.clear(red / 255, green / 255, blue / 255, alpha / 255);
	}

	private function read(transparent:Bool):BitmapData
	{
		var bitmapData = new BitmapData(64, 64, transparent, 0xFF102030);
		context.drawToBitmapData(bitmapData);
		return bitmapData;
	}

	// The colors of the back buffer are multiplied by alpha already, and getPixel32() divides them by it
	public function test_transparentBitmapData()
	{
		if (context == null)
		{
			Assert.pass();
			return;
		}

		clear(128, 128, 0, 128);
		Assert.equals("80FFFF00", StringTools.hex(read(true).getPixel32(3, 3), 8));
		clear(34, 0, 102, 102);
		Assert.equals("665500FF", StringTools.hex(read(true).getPixel32(3, 3), 8));
		clear(255, 128, 0, 255);
		Assert.equals("FFFF8000", StringTools.hex(read(true).getPixel32(3, 3), 8));
		clear(0, 0, 0, 128);
		Assert.equals("80000000", StringTools.hex(read(true).getPixel32(3, 3), 8));
		clear(0, 0, 0, 0);
		Assert.equals("00000000", StringTools.hex(read(true).getPixel32(3, 3), 8));
	}

	// It gets the same colors, without anything of what it had before
	public function test_opaqueBitmapData()
	{
		if (context == null)
		{
			Assert.pass();
			return;
		}

		clear(128, 128, 0, 128);
		Assert.equals("808000", StringTools.hex(read(false).getPixel(3, 3), 6));
		clear(26, 51, 77, 102);
		Assert.equals("1A334D", StringTools.hex(read(false).getPixel(3, 3), 6));
		clear(255, 128, 0, 255);
		Assert.equals("FF8000", StringTools.hex(read(false).getPixel(3, 3), 6));
		clear(0, 0, 0, 0);
		var bitmapData = read(false);
		Assert.equals("000000", StringTools.hex(bitmapData.getPixel(3, 3), 6));
		#if !flash
		// AIR gives the alpha of the back buffer here, though the picture is opaque
		Assert.equals("FF000000", StringTools.hex(bitmapData.getPixel32(3, 3), 8));
		#end
	}

	// Asynchronous, since utest does not go on after a class with an asynchronous setupClass() that has no such test.
	// Nothing is awaited without a window, where native programs may have no timers
	public function test_partOfTheBackBuffer(async:Async)
	{
		if (requested)
		{
			Timer.delay(function():Void async.done(), 0);
		}
		else
		{
			async.done();
		}

		if (context == null)
		{
			Assert.pass();
			return;
		}

		clear(128, 0, 0, 128);
		for (transparent in [true, false])
		{
			var bitmapData = new BitmapData(64, 64, transparent, 0xFF102030);
			context.drawToBitmapData(bitmapData, new Rectangle(0, 0, 8, 8), new Point(4, 4));
			var expected = transparent ? "FF0000" : "800000";
			Assert.equals("102030", StringTools.hex(bitmapData.getPixel(3, 3), 6));
			Assert.equals(expected, StringTools.hex(bitmapData.getPixel(4, 4), 6));
			Assert.equals(expected, StringTools.hex(bitmapData.getPixel(11, 11), 6));
			Assert.equals("102030", StringTools.hex(bitmapData.getPixel(12, 12), 6));
		}
	}
}

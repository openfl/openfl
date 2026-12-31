package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.media.Video;
import utest.Assert;
import utest.Test;

/**
	What `width` and `height` do to an object, above all to one that is turned, skewed or mirrored.

	Each check has scaleX, scaleY, rotation, width and height afterwards, twice: the answers of AIR 32, which OpenFL gives with
	the define `openfl_flash_strict`, and what OpenFL gives without it, which programs may rely on. Those were taken from OpenFL
	before the define did anything here, except that a scale was infinite where there is no width or no height.
**/
class TurnedSizeTest extends Test
{
	// AIR rounds boxes to twentieths of a pixel, and measures the axes of a skewed matrix up to 0.4% off
	private static inline var TOLERANCE = 0.005;

	public function test_notTurned()
	{
		check(sized(turned(0, 2, 3), 200, null), [2, 3, 0, 200, 150], [2, 3, 0, 200, 150]);
		check(sized(turned(0, 2, 3), null, 200), [2, 4, 0, 200, 200], [2, 4, 0, 200, 200]);
		check(sized(turned(0), 0, null), [0, 1, 0, 0, 50], [0, 1, 0, 0, 50]);
		check(sized(turned(0), 0, null, 200), [2, 1, 0, 200, 50], [2, 1, 0, 200, 50]);
		check(sized(turned(0, 1, 0), 200, null), [2, 0, 0, 200, 0], [2, 0, 0, 200, 0]);
	}

	public function test_notTurnedMirrored()
	{
		check(sized(turned(0, 1, -3), 200, null), [2, 3, 0, 200, 150], [2, -3, 0, 200, 150]);
		check(sized(turned(0, -2, 1), 200, null), [2, 1, 0, 200, 50], [2, 1, 0, 200, 50]);
		check(sized(turned(0, -2, 1), null, 200), [2, 4, 0, 200, 200], [-2, 4, 0, 200, 200]);
		check(sized(turned(0, 1, -1), null, 200), [1, 4, 0, 100, 200], [1, 4, 0, 100, 200]);
		check(sized(turned(0, -1, 1), null, 0), [1, 0, 0, 100, 0], [-1, 0, 0, 100, 0]);
		// The size that it has
		check(sized(turned(0, 1, -1), 100, null), [1, 1, 0, 100, 50], [1, -1, 0, 100, 50]);
		check(sized(turned(0, -1, 1), null, 50), [1, 1, 0, 100, 50], [-1, 1, 0, 100, 50]);

		check(sized(skewed(-1, 0, 0, 1), 200, null), [2, 1, 0, 200, 50], [2, 1, 0, 200, 50]);
		check(sized(skewed(-1, 0, 0, 1), null, 200), [1, 4, 0, 100, 200], [-1, 4, 0, 100, 200]);
	}

	public function test_negativeSize()
	{
		check(sized(turned(0, 2, 3), -200, null), [2, 3, 0, 200, 150], [-2, 3, 0, 200, 150]);
		check(sized(turned(0, 2, 3), null, -200), [2, 3, 0, 200, 150], [2, -4, 0, 200, 200]);
		check(sized(turned(0, 2, -3), -50, null), [2, -3, 0, 200, 150], [-0.5, -3, 0, 50, 150]);
		check(sized(turned(30, 2, 3), -200, null), [2, 3, 30, 248.2, 229.9], [-2, 3, 30, 248.20508, 229.90381]);
		check(sized(turned(30, 2, 3), null, -200), [2, 3, 30, 248.2, 229.9], [2, -4, 30, 273.20508, 273.20508]);
		check(sized(bitmap(0), -200, null), [1, 1, 0, 100, 50], [-2, 1, 0, 200, 50]);
		check(sized(bitmap(30), null, -200), [1, 1, 30, 111.6, 93.3], [1, -4, 30, 186.60254, 223.20508]);
	}

	public function test_NaN()
	{
		check(sized(turned(0, 2, -3), Math.NaN, Math.NaN), [2, -3, 0, 200, 150], [2, -3, 0, 200, 150]);
		check(sized(turned(30, 2, 3), Math.NaN, Math.NaN), [2, 3, 30, 248.2, 229.9], [2, 3, 30, 248.20508, 229.90381]);
		#if (flash || openfl_flash_strict)
		check(sized(bitmap(0), Math.NaN, Math.NaN), [1, 1, 0, 100, 50], []);
		#end
	}

	public function test_turned30()
	{
		check(sized(turned(30), 200, null), [1.79211, 1, 30, 180.2, 132.9], [2, 1, 30, 198.20508, 143.30127]);
		check(sized(turned(30), null, 200), [1, 2.14362, 30, 140.2, 142.8], [1, 4, 30, 186.60254, 223.20508]);
		check(sized(turned(30, 2, 3), 200, null), [1.79211, 2.46409, 30, 216.8, 196.3], [2, 3, 30, 248.20508, 229.90381]);
		check(sized(turned(30, 2, 3), null, 200), [2.22401, 2.14362, 30, 246.2, 204], [2, 4, 30, 273.20508, 273.20508]);
		check(sized(turned(30), 200, 120), [1.6147, 1.28617, 30, 172, 136.45], [2, 2.4, 30, 233.20508, 203.92305]);
	}

	public function test_turned90()
	{
		check(sized(turned(90), 200, null), [4, 1, 90, 50, 400], [2, 1, 90, 50, 200]);
		check(sized(turned(90), null, 200), [1, 2, 90, 100, 100], [1, 4, 90, 200, 100]);
		check(sized(turned(90, 2, 3), 200, null), [4, 2, 90, 100, 400], [2, 3, 90, 150, 200]);
		check(sized(turned(90, 2, 3), null, 200), [3, 2, 90, 100, 300], [2, 4, 90, 200, 200]);
	}

	public function test_turned180()
	{
		check(sized(turned(180, 2, 3), 200, null), [2, 3, 180, 200, 150], [2, 3, 180, 200, 150]);
		check(sized(turned(180, 2, 3), null, 200), [2, 4, 180, 200, 200], [2, 4, 180, 200, 200]);
	}

	public function test_turned200()
	{
		check(sized(turned(200), 200, null), [1.80099, 1, -160, 186.35, 108.6], [2, 1, -160, 205.03953, 115.38866]);
		check(sized(turned(200), null, 200), [1, 2.46305, -160, 136.05, 149.95], [1, 4, -160, 162.37329, 222.14054]);
		check(sized(turned(200, 2, 3), 200, null), [1.80099, 2.5782, -160, 213.35, 182.75], [2, 3, -160, 239.24155, 209.35792]);
		check(sized(turned(200, 2, 3), null, 200), [2.15443, 2.46305, -160, 244.55, 189.4], [2, 4, -160, 256.34255, 256.34255]);
	}

	public function test_skewed()
	{
		check(sized(skewed(1, 0, 0.5, 1), 200, null), [1.63532, 1.11982, 0, 188.55, 50], [2, 1.11803, 0, 225, 50]);
		check(sized(skewed(1, 0, 0.5, 1), null, 200), [1.02208, 4.47928, 0, 202.2, 200.1], [1, 4, 0, 189.44272, 178.88544]);
		check(sized(skewed(1, 0.5, 0, 1), 200, null), [2.23839, 1.05652, 26.56505, 199.95, 152.75], [2, 1, 26.56505, 178.88544, 139.44272]);
		check(sized(skewed(1, 0.5, 0, 1), null, 200), [1.11919, 2.11305, 26.56505, 100, 155.6], [1.11803, 4, 26.56505, 100, 250]);
		check(sized(skewed(1, 0.3, 0.6, 1.2), 200, null), [1.69348, 1.23035, 16.69924, 189.65, 103.2], [2, 1.34164, 16.69924, 221.56526, 117.46958]);
		check(sized(skewed(1, 0.3, 0.6, 1.2), null, 200), [1.10076, 2.73411, 16.69924, 166.45, 153.5], [1.04403, 4, 16.69924, 189.44272, 208.88544]);
	}

	public function test_angleBetweenTheAxesStays()
	{
		var shape = skewed(1, 0.3, 0.6, 1.2);
		shape.width = 200;
		var matrix = shape.transform.matrix;
		near(0.3, matrix.b / matrix.a, 0.005);
		near(0.5, matrix.c / matrix.d, 0.005);
	}

	public function test_skewedAndTurned()
	{
		check(sized(skewed(1, 0.3, 0.6, 1.2, 90), 200, null), [5.50964, 1.11993, 90, 40.65, 589.35], [2, 1.34164, 90, 48.84914, 245.97566]);
		check(sized(skewed(1, 0.3, 0.6, 1.2, 90), null, 200), [1.3416, 1.48976, 90, 54.1, 185.2], [1.04403, 4, 90, 145.64, 241.476]);
	}

	public function test_turnedMirrored()
	{
		check(sized(turned(30, -2, 3), 200, null), [1.79211, 2.46409, 30, 216.8, 196.3], [2, 3, 30, 248.20508, 229.90381]);
		check(sized(turned(30, 1, -1), null, 200), [1, 2.14362, 30, 140.2, 142.8], [1, 4, 30, 186.60254, 223.20508]);
		check(sized(turned(180, 1, -1), 200, null), [2, 1, 180, 200, 50], [2, -1, 180, 200, 50]);
		check(sized(skewed(-1, 0.4, 0.2, 1), 200, null), [1.95122, 1.0453, 158.19859, 191.2, 123.55], [2, -1.0198, 158.19859, 195.69534, 124.27814]);
		check(sized(skewed(-1, 0.4, 0.2, 1), null, 200), [1.07317, 2.32288, 158.19859, 122.2, 153.65], [1.07703, 4, 158.19859, 139.22323, 236.11614]);
	}

	public function test_sameSize()
	{
		var shape = turned(30);
		shape.width = shape.width;
		check(shape, [1, 1, 30, 111.6, 93.3], [1.11603, 1, 30, 121.65064, 99.10254]);

		shape = turned(30);
		shape.height = shape.height;
		check(shape, [1, 1, 30, 111.6, 93.3], [1, 1.86603, 30, 133.25318, 130.80127]);
	}

	public function test_zero()
	{
		check(sized(turned(30), 0, null), [0, 1, 30, 25, 43.3], [0, 1, 30, 25, 43.30127]);
		check(sized(turned(30), 0, null, 200), [1.79211, 0.46409, 30, 166.8, 109.7], [2, 1, 30, 198.20508, 143.30127]);
		check(sized(turned(30, 0, 1), 200, null), [1.79211, 0.46409, 30, 166.8, 109.7], [2, 1, 30, 198.20508, 143.30127]);
		check(sized(turned(30, 1, 0), 200, null), [1.79211, 0.53591, 30, 168.6, 112.8], [2, 0, 30, 173.20508, 100]);
		check(sized(skewed(1, 0.3, 0.6, 1.2), 0, null), [0, 1.23035, 16.69924, 27.45, 54.95], [0, 1.34164, 16.69924, 30, 60]);
	}

	public function test_empty()
	{
		check(sized(new Shape(), 200, null), [0, 0, 0, 0, 0], [0, 1, 0, 0, 0]);
		check(sized(new Shape(), null, 200), [0, 0, 0, 0, 0], [1, 0, 0, 0, 0]);
		check(sized(new Shape(), -200, null), [1, 1, 0, 0, 0], [0, 1, 0, 0, 0]);
		check(sized(new Shape(), 0, null), [0, 0, 0, 0, 0], [1, 1, 0, 0, 0]);
		check(sized(turned(30, 1, 1, 0, 0), 200, null), [0, 0, 30, 0, 0], [0, 1, 30, 0, 0]);
		check(sized(new Sprite(), 200, 100), [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]);
	}

	public function test_emptyBitmap()
	{
		check(sized(new Bitmap(), 200, null), [0, 0, 0, 0, 0], [0, 1, 0, 0, 0]);
		check(sized(new Bitmap(), null, 200), [0, 0, 0, 0, 0], [1, 0, 0, 0, 0]);

		var bitmap = new Bitmap();
		bitmap.rotation = 30;
		check(sized(bitmap, 200, null), [0, 0, 30, 0, 0], [0, 1, 30, 0, 0]);

		#if !flash
		// In Flash the object keeps the size of disposed data
		var bitmapData = new BitmapData(100, 50);
		bitmap = new Bitmap(bitmapData);
		bitmapData.dispose();
		check(sized(bitmap, 200, null), [0, 0, 0, 0, 0], [0, 1, 0, 0, 0]);
		#end
	}

	public function test_noWidthOrNoHeight()
	{
		check(sized(turned(0, 1, 1, 0, 50), 200, null), [0, 1, 0, 0, 50], [0, 1, 0, 0, 50]);
		check(sized(turned(0, 1, 1, 100, 0), null, 200), [1, 0, 0, 100, 0], [1, 0, 0, 100, 0]);
		check(sized(turned(30, 1, 1, 100, 0), 200, null), [2.30947, 1, 30, 200, 115.45], [2, 1, 30, 173.20508, 100]);
		check(sized(turned(30, 1, 1, 0, 50), 200, null), [8, 1, 30, 25, 43.3], [0, 1, 30, 25, 43.30127]);
		// The cosine of 90 degrees isn't quite 0
		check(sized(turned(90, 1, 1, 100, 0), 200, null), [0, 1, 90, 0, 0], [2, 1, 90, 0, 200]);
		check(sized(turned(90, 1, 1, 0, 50), null, 200), [1, 0, 90, 0, 0], [1, 4, 90, 200, 0]);

		var sprite = new Sprite();
		sprite.addChild(turned(90, 1, 1, 100, 0));
		check(sized(sprite, 200, null), [0, 1, 0, 0, 100], [0, 1, 0, 0, 100]);
	}

	public function test_container()
	{
		check(sized(container(0, 30), 200, null), [1.79211, 1, 30, 180.2, 132.9], [2, 1, 30, 198.20508, 143.30127]);
		check(sized(container(30, 0), 200, null), [1.79211, 1, 0, 200, 93.3], [1.79207, 1, 0, 200, 93.30127]);
		check(sized(container(20, 30), 200, null), [1.94932, 1, 30, 193.9, 145.25], [1.80066, 1, 30, 179.59639, 139.51657]);
		check(sized(container(20, 30, 2), null, 200), [1.93713, 1.83908, 30, 198.1, 203.75], [2, 2.46346, 30, 208.12408, 250.07334]);
	}

	public function test_otherObjects()
	{
		check(sized(bitmap(30), 200, null), [1.79211, 1, 30, 180.2, 132.9], [2, 1, 30, 198.20508, 143.30127]);
		check(sized(bitmap(90, 2, 3), null, 200), [3, 2, 90, 100, 300], [2, 4, 90, 200, 200]);
		check(sized(bitmap(0, 1, -3), 200, null), [2, 3, 0, 200, 150], [2, -3, 0, 200, 150]);

		var state = turned(0);
		var button = new SimpleButton(state, state, state, state);
		check(sized(placed(button, 30, 1, 3), 200, null), [1.79211, 1.92819, 30, 203.4, 173.1], [2, 3, 30, 248.20508, 229.90381]);

		check(sized(placed(new Video(100, 50), 30, 2, 3), 200, null), [1.79211, 2.46409, 30, 216.8, 196.3], [2, 3, 30, 248.20508, 229.90381]);
	}

	private function placed(object:DisplayObject, rotation:Float, scaleX:Float, scaleY:Float):DisplayObject
	{
		object.scaleX = scaleX;
		object.scaleY = scaleY;
		object.rotation = rotation;
		return object;
	}

	private function turned(rotation:Float, scaleX:Float = 1, scaleY:Float = 1, width:Float = 100, height:Float = 50):DisplayObject
	{
		var shape = new Shape();
		shape.graphics.beginFill(0);
		shape.graphics.drawRect(0, 0, width, height);
		return placed(shape, rotation, scaleX, scaleY);
	}

	private function bitmap(rotation:Float, scaleX:Float = 1, scaleY:Float = 1):DisplayObject
	{
		return placed(new Bitmap(new BitmapData(100, 50)), rotation, scaleX, scaleY);
	}

	private function skewed(a:Float, b:Float, c:Float, d:Float, ?thenRotation:Float):DisplayObject
	{
		var shape = turned(0);
		shape.transform.matrix = new Matrix(a, b, c, d);
		if (thenRotation != null) shape.rotation = thenRotation;
		return shape;
	}

	private function container(childRotation:Float, rotation:Float, scaleX:Float = 1):DisplayObject
	{
		var sprite = new Sprite();
		sprite.addChild(turned(childRotation));
		return placed(sprite, rotation, scaleX, 1);
	}

	private function sized(object:DisplayObject, width:Null<Float>, height:Null<Float>, thenWidth:Null<Float> = null):DisplayObject
	{
		if (width != null) object.width = width;
		if (height != null) object.height = height;
		if (thenWidth != null) object.width = thenWidth;
		return object;
	}

	private function check(object:DisplayObject, inFlash:Array<Float>, inOpenFL:Array<Float>, ?pos:haxe.PosInfos):Void
	{
		var values = [object.scaleX, object.scaleY, object.rotation, object.width, object.height];
		#if (flash || openfl_flash_strict)
		var expected = inFlash;
		var tolerance = TOLERANCE;
		#else
		var expected = inOpenFL;
		var tolerance = 0.0;
		#end

		// Half a turn may be read as either
		if (values[2] == -180) values[2] = 180;

		var names = ["scaleX", "scaleY", "rotation", "width", "height"];
		for (i in 0...5)
		{
			var rounding = i > 2 && tolerance > 0 ? 0.1 : 0.003;
			near(expected[i], values[i], Math.abs(expected[i]) * tolerance + rounding, pos, names[i]);
		}
	}

	private function near(expected:Float, actual:Float, tolerance:Float, ?pos:haxe.PosInfos, name:String = "the value"):Void
	{
		Assert.isTrue(Math.abs(expected - actual) <= tolerance, name + " should be " + expected + " and is " + actual, pos);
	}
}

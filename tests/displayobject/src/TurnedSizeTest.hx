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
	What `width` and `height` do to an object that is turned or skewed. The numbers are the answers of AIR 32, which rounds
	boxes to twentieths of a pixel.
**/
class TurnedSizeTest extends Test
{
	// AIR measures the axes of a skewed matrix up to 0.4% off
	private static inline var TOLERANCE = 0.005;

	public function test_notTurned()
	{
		check(sized(turned(0, 2, 3), 200, null), 2, 3, 0, 200, 150);
		check(sized(turned(0, 2, 3), null, 200), 2, 4, 0, 200, 200);
		check(sized(turned(0), 0, null), 0, 1, 0, 0, 50);
	}

	#if !flash
	// Flash takes a mirror away and ignores a negative size. Programs mirror objects that are not turned on purpose.
	public function test_notTurnedKeepsMirrors()
	{
		check(sized(turned(0, 1, -3), 200, null), 2, -3, 0, 200, 150);
		check(sized(turned(0, -2, 1), null, 200), -2, 4, 0, 200, 200);
		check(sized(turned(0, 1, -1), 100, null), 1, -1, 0, 100, 50);
		check(sized(turned(0, 2, 3), -200, null), -2, 3, 0, 200, 150);
		check(sized(turned(0, 2, 3), null, -200), 2, -4, 0, 200, 200);

		var shape = turned(0);
		shape.transform.matrix = new Matrix(-1, 0, 0, 1);
		check(sized(shape, null, 200), -1, 4, 0, 100, 200);
	}

	// One scale is changed, and the other is untouched
	public function test_negativeSize()
	{
		var shape = sized(turned(30, 2, 3), -200, null);
		near(-2, shape.scaleX, 0.0001);
		near(3, shape.scaleY, 0.0001);

		shape = sized(turned(30, 2, 3), null, -200);
		near(2, shape.scaleX, 0.0001);
		near(-4, shape.scaleY, 0.0001);

		var bitmap = new Bitmap(new BitmapData(100, 50));
		bitmap.rotation = 30;
		bitmap.width = -200;
		near(-2, bitmap.scaleX, 0.0001);
		near(1, bitmap.scaleY, 0.0001);
	}
	#end

	public function test_turned30()
	{
		check(sized(turned(30), 200, null), 1.79211, 1, 30, 180.2, 132.9);
		check(sized(turned(30), null, 200), 1, 2.14362, 30, 140.2, 142.8);
		check(sized(turned(30, 2, 3), 200, null), 1.79211, 2.46409, 30, 216.8, 196.3);
		check(sized(turned(30, 2, 3), null, 200), 2.22401, 2.14362, 30, 246.2, 204);
		check(sized(turned(30), 200, 120), 1.6147, 1.28617, 30, 172, 136.45);
	}

	public function test_turned90()
	{
		check(sized(turned(90), 200, null), 4, 1, 90, 50, 400);
		check(sized(turned(90), null, 200), 1, 2, 90, 100, 100);
		check(sized(turned(90, 2, 3), 200, null), 4, 2, 90, 100, 400);
		check(sized(turned(90, 2, 3), null, 200), 3, 2, 90, 100, 300);
	}

	public function test_turned180()
	{
		check(sized(turned(180, 2, 3), 200, null), 2, 3, 180, 200, 150);
		check(sized(turned(180, 2, 3), null, 200), 2, 4, 180, 200, 200);
	}

	public function test_turned200()
	{
		check(sized(turned(200), 200, null), 1.80099, 1, -160, 186.35, 108.6);
		check(sized(turned(200), null, 200), 1, 2.46305, -160, 136.05, 149.95);
		check(sized(turned(200, 2, 3), 200, null), 1.80099, 2.5782, -160, 213.35, 182.75);
		check(sized(turned(200, 2, 3), null, 200), 2.15443, 2.46305, -160, 244.55, 189.4);
	}

	public function test_skewed()
	{
		check(sized(skewed(1, 0, 0.5, 1), 200, null), 1.63532, 1.11982, 0, 188.55, 50);
		check(sized(skewed(1, 0, 0.5, 1), null, 200), 1.02208, 4.47928, 0, 202.2, 200.1);
		check(sized(skewed(1, 0.5, 0, 1), 200, null), 2.23839, 1.05652, 26.56505, 199.95, 152.75);
		check(sized(skewed(1, 0.5, 0, 1), null, 200), 1.11919, 2.11305, 26.56505, 100, 155.6);

		var shape = sized(skewed(1, 0.3, 0.6, 1.2), 200, null);
		check(shape, 1.69348, 1.23035, 16.69924, 189.65, 103.2);
		// The angle between the axes stays
		var matrix = shape.transform.matrix;
		near(1.62173, matrix.a, 0.01);
		near(0.48239, matrix.b, 0.01);
		near(0.54927, matrix.c, 0.01);
		near(1.09912, matrix.d, 0.01);

		check(sized(skewed(1, 0.3, 0.6, 1.2), null, 200), 1.10076, 2.73411, 16.69924, 166.45, 153.5);
	}

	public function test_skewedAndTurned()
	{
		var shape = skewed(1, 0.3, 0.6, 1.2);
		shape.rotation = 90;
		check(sized(shape, 200, null), 5.50964, 1.11993, 90, 40.65, 589.35);

		shape = skewed(1, 0.3, 0.6, 1.2);
		shape.rotation = 90;
		check(sized(shape, null, 200), 1.3416, 1.48976, 90, 54.1, 185.2);
	}

	public function test_mirrorIsTakenAway()
	{
		check(sized(turned(30, -2, 3), 200, null), 1.79211, 2.46409, 30, 216.8, 196.3);
		check(sized(turned(30, 1, -1), null, 200), 1, 2.14362, 30, 140.2, 142.8);
		check(sized(turned(180, 1, -1), 200, null), 2, 1, 180, 200, 50);

		var shape = sized(skewed(-1, 0.4, 0.2, 1), 200, null);
		check(shape, 1.95122, 1.0453, 158.19859, 191.2, 123.55);
		var matrix = shape.transform.matrix;
		near(-0.20419, matrix.c, 0.01);
		near(-1.02448, matrix.d, 0.01);

		check(sized(skewed(-1, 0.4, 0.2, 1), null, 200), 1.07317, 2.32288, 158.19859, 122.2, 153.65);
	}

	public function test_sameSize()
	{
		var shape = turned(30);
		shape.width = shape.width;
		check(shape, 1, 1, 30, 111.6, 93.3);
		shape.height = shape.height;
		check(shape, 1, 1, 30, 111.6, 93.3);
	}

	public function test_NaN()
	{
		var shape = turned(30, 2, 3);
		shape.width = Math.NaN;
		shape.height = Math.NaN;
		near(2, shape.scaleX, 0.0001);
		near(3, shape.scaleY, 0.0001);
	}

	public function test_zero()
	{
		check(sized(turned(30), 0, null), 0, 1, 30, 25, 43.3);
		check(sized(turned(30), 0, null, 200), 1.79211, 0.46409, 30, 166.8, 109.7);
		check(sized(turned(30, 0, 1), 200, null), 1.79211, 0.46409, 30, 166.8, 109.7);
		check(sized(turned(30, 1, 0), 200, null), 1.79211, 0.53591, 30, 168.6, 112.8);

		var shape = skewed(1, 0.3, 0.6, 1.2);
		shape.width = 0;
		check(shape, 0, 1.23035, 16.69924, 27.45, 54.95);

		shape = skewed(1, 0.3, 0.6, 1.2);
		shape.height = 0;
		shape.height = 200;
		check(shape, 0.89246, 2.73411, 16.69924, 146.5, 147.55);
	}

	public function test_empty()
	{
		var shape = new Shape();
		shape.rotation = 30;
		shape.width = 200;
		check(shape, 0, 0, 30, 0, 0);

		var bitmap = new Bitmap();
		bitmap.rotation = 30;
		bitmap.width = 200;
		check(bitmap, 0, 0, 30, 0, 0);
	}

	public function test_noWidthOrNoHeight()
	{
		check(sized(turned(30, 1, 1, 100, 0), 200, null), 2.30947, 1, 30, 200, 115.45);
		check(sized(turned(30, 1, 1, 0, 50), 200, null), 8, 1, 30, 25, 43.3);
		// The cosine of 90 degrees isn't quite 0
		check(sized(turned(90, 1, 1, 100, 0), 200, null), 0, 1, 90, 0, 0);
		check(sized(turned(90, 1, 1, 0, 50), null, 200), 1, 0, 90, 0, 0);
	}

	public function test_container()
	{
		check(sized(container(0, 30), 200, null), 1.79211, 1, 30, 180.2, 132.9);
		check(sized(container(30, 0), 200, null), 1.79211, 1, 0, 200, 93.3);
		check(sized(container(20, 30), 200, null), 1.94932, 1, 30, 193.9, 145.25);
		check(sized(container(20, 30, 2), null, 200), 1.93713, 1.83908, 30, 198.1, 203.75);
	}

	public function test_otherObjects()
	{
		var bitmap = new Bitmap(new BitmapData(100, 50));
		bitmap.rotation = 30;
		check(sized(bitmap, 200, null), 1.79211, 1, 30, 180.2, 132.9);

		bitmap = new Bitmap(new BitmapData(100, 50));
		bitmap.scaleX = 2;
		bitmap.scaleY = 3;
		bitmap.rotation = 90;
		check(sized(bitmap, null, 200), 3, 2, 90, 100, 300);

		var state = turned(0);
		var button = new SimpleButton(state, state, state, state);
		button.scaleY = 3;
		button.rotation = 30;
		check(sized(button, 200, null), 1.79211, 1.92819, 30, 203.4, 173.1);

		var video = new Video(100, 50);
		video.scaleX = 2;
		video.scaleY = 3;
		video.rotation = 30;
		check(sized(video, 200, null), 1.79211, 2.46409, 30, 216.8, 196.3);
	}

	private function turned(rotation:Float, scaleX:Float = 1, scaleY:Float = 1, width:Float = 100, height:Float = 50):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0);
		shape.graphics.drawRect(0, 0, width, height);
		shape.scaleX = scaleX;
		shape.scaleY = scaleY;
		shape.rotation = rotation;
		return shape;
	}

	private function skewed(a:Float, b:Float, c:Float, d:Float):Shape
	{
		var shape = turned(0);
		shape.transform.matrix = new Matrix(a, b, c, d);
		return shape;
	}

	private function container(childRotation:Float, rotation:Float, scaleX:Float = 1):Sprite
	{
		var sprite = new Sprite();
		sprite.addChild(turned(childRotation));
		sprite.scaleX = scaleX;
		sprite.rotation = rotation;
		return sprite;
	}

	private function sized(object:DisplayObject, width:Null<Float>, height:Null<Float>, thenWidth:Null<Float> = null):DisplayObject
	{
		if (width != null) object.width = width;
		if (height != null) object.height = height;
		if (thenWidth != null) object.width = thenWidth;
		return object;
	}

	private function check(object:DisplayObject, scaleX:Float, scaleY:Float, rotation:Float, width:Float, height:Float, ?pos:haxe.PosInfos):Void
	{
		near(scaleX, object.scaleX, Math.abs(scaleX) * TOLERANCE + 0.003, pos);
		near(scaleY, object.scaleY, Math.abs(scaleY) * TOLERANCE + 0.003, pos);
		// Half a turn may be read as either
		near(Math.abs(rotation) == 180 ? 180 : rotation, Math.abs(rotation) == 180 ? Math.abs(object.rotation) : object.rotation, 0.01, pos);
		near(width, object.width, width * TOLERANCE + 0.1, pos);
		near(height, object.height, height * TOLERANCE + 0.1, pos);
	}

	private function near(expected:Float, actual:Float, tolerance:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.isTrue(Math.abs(expected - actual) <= tolerance, "expected " + expected + " but it is " + actual, pos);
	}
}

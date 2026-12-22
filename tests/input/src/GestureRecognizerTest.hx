package;

import openfl.utils._internal.GestureRecognizer;
import utest.Assert;
import utest.Test;

class GestureRecognizerTest extends Test
{
	private var gestures:Array<Gesture>;
	private var recognizer:GestureRecognizer;

	public function setup()
	{
		gestures = [];
		recognizer = new GestureRecognizer(function(gesture) gestures.push(gesture));
	}

	private function round(value:Float):Float
	{
		return Math.round(value * 1000) / 1000;
	}

	// What was found since the last call, as "type phase x y" and the values that are not neutral
	private function found():String
	{
		var result = [
			for (gesture in gestures)
			{
				var text = gesture.type + " " + (gesture.phase : String) + " " + round(gesture.x) + " " + round(gesture.y);
				if (gesture.scale != 1) text += " scale " + round(gesture.scale);
				if (gesture.rotation != 0) text += " rotation " + round(gesture.rotation);
				if (gesture.offsetX != 0 || gesture.offsetY != 0) text += " offset " + round(gesture.offsetX) + " " + round(gesture.offsetY);
				if (gesture.velocity != 0) text += " velocity " + round(gesture.velocity);
				text;
			}
		];
		gestures = [];
		return result.join(", ");
	}

	private function pair(x1:Float, y1:Float, x2:Float, y2:Float):Void
	{
		recognizer.begin(1, x1, y1, 1000);
		recognizer.begin(2, x2, y2, 1010);
	}

	private function movePair(x1:Float, y1:Float, x2:Float, y2:Float, time:Float):Void
	{
		recognizer.move(1, x1, y1);
		recognizer.move(2, x2, y2);
		recognizer.update(time);
	}

	public function test_pan()
	{
		pair(100, 100, 200, 100);
		Assert.isTrue(recognizer.hasTouches);
		Assert.isFalse(recognizer.active);

		movePair(100, 109.9, 200, 109.9, 1020);
		Assert.equals("", found());
		Assert.isFalse(recognizer.active);

		// it begins with the whole way
		movePair(100, 110, 200, 110, 1060);
		Assert.equals("gesturePan begin 150 110 offset 0 10 velocity 200", found());
		Assert.isTrue(recognizer.active);

		movePair(103, 106, 203, 106, 1070);
		Assert.equals("gesturePan update 153 106 offset 3 -4 velocity 500", found());

		// nothing has moved
		recognizer.update(1080);
		Assert.equals("", found());

		recognizer.end(2, 203, 106, 1090);
		Assert.equals("gesturePan end 153 106", found());
		Assert.isFalse(recognizer.active);
		Assert.isTrue(recognizer.hasTouches);

		recognizer.end(1, 103, 106, 1100);
		Assert.equals("", found());
		Assert.isFalse(recognizer.hasTouches);
	}

	public function test_pan_oneFinger()
	{
		recognizer.begin(1, 100, 100, 1000);
		recognizer.move(1, 300, 100);
		recognizer.update(1020);
		Assert.equals("", found());
		Assert.isFalse(recognizer.active);
	}

	public function test_pan_oneMoment()
	{
		// no time has passed, so there is no speed
		pair(100, 100, 200, 100);
		movePair(100, 120, 200, 120, 1010);
		Assert.equals("gesturePan begin 150 120 offset 0 20", found());
	}

	public function test_pan_moveWithoutUpdate()
	{
		// the fingers' moves of one moment come one after the other, and mean nothing until all are told
		pair(100, 100, 200, 100);
		recognizer.move(1, 130, 100);
		Assert.equals("", found());
		recognizer.move(2, 230, 100);
		recognizer.update(1110);
		Assert.equals("gesturePan begin 180 100 offset 30 0 velocity 300", found());
	}

	public function test_zoom()
	{
		pair(100, 100, 200, 100);

		movePair(95.1, 100, 204.9, 100, 1020);
		Assert.equals("", found());

		movePair(95, 100, 205, 100, 1030);
		Assert.equals("gestureZoom begin 150 100 scale 1.1", found());
		Assert.isTrue(recognizer.active);

		// one factor after the other makes the whole
		movePair(40, 100, 260, 100, 1040);
		Assert.equals("gestureZoom update 150 100 scale 2", found());
		movePair(95, 100, 205, 100, 1050);
		Assert.equals("gestureZoom update 150 100 scale 0.5", found());

		recognizer.update(1060);
		Assert.equals("", found());

		// once it has begun, any change counts
		movePair(94.5, 100, 205.5, 100, 1065);
		Assert.equals("gestureZoom update 150 100 scale 1.009", found());

		recognizer.end(1, 94.5, 100, 1070);
		Assert.equals("gestureZoom end 150 100", found());
	}

	public function test_zoom_smaller()
	{
		pair(100, 100, 200, 100);
		movePair(104.9, 100, 195.1, 100, 1020);
		Assert.equals("", found());
		movePair(105, 100, 195, 100, 1030);
		Assert.equals("gestureZoom begin 150 100 scale 0.9", found());
	}

	public function test_rotate()
	{
		// a quarter turn clockwise, about the middle
		pair(100, 100, 200, 100);
		movePair(150, 50, 150, 150, 1020);
		Assert.equals("gestureRotate begin 150 100 rotation 90", found());
		Assert.isTrue(recognizer.active);

		// and back past the start
		movePair(200, 100, 100, 100, 1030);
		Assert.equals("gestureRotate update 150 100 rotation 90", found());
		movePair(150, 50, 150, 150, 1040);
		Assert.equals("gestureRotate update 150 100 rotation -90", found());

		recognizer.update(1050);
		Assert.equals("", found());

		recognizer.end(1, 150, 50, 1060);
		Assert.equals("gestureRotate end 150 100", found());
	}

	public function test_rotate_slop()
	{
		// each finger goes round a circle of 50, so that both together go as far as 100 times the angle
		var turn = function(angle:Float, time:Float)
		{
			var x = Math.cos(angle) * 50;
			var y = Math.sin(angle) * 50;
			movePair(150 - x, 100 - y, 150 + x, 100 + y, time);
		};
		pair(100, 100, 200, 100);
		turn(0.0999, 1020);
		Assert.equals("", found());
		turn(-0.0999, 1030);
		Assert.equals("", found());
		turn(-0.1001, 1040);
		Assert.equals("gestureRotate begin 150 100 rotation -5.735", found());

		// once it has begun, any change counts
		turn(-0.1101, 1050);
		Assert.equals("gestureRotate update 150 100 rotation -0.573", found());
	}

	public function test_rotate_slop_exact()
	{
		// a quarter turn of fingers that are 100 apart goes as far as the slop is made here
		recognizer.pointScale = Math.PI * 5;
		pair(100, 100, 200, 100);
		movePair(150, 50, 150, 150, 1020);
		Assert.equals("gestureRotate begin 150 100 rotation 90", found());
	}

	public function test_all()
	{
		pair(100, 100, 200, 100);
		movePair(150, 0, 150, 200, 1020);
		Assert.equals("gestureZoom begin 150 100 scale 2, gestureRotate begin 150 100 rotation 90", found());
		movePair(200, 0, 200, 200, 1120);
		Assert.equals("gesturePan begin 200 100 offset 50 0 velocity 454.545", found());
		movePair(300, 100, 100, 100, 1220);
		Assert.equals("gestureRotate update 200 100 rotation 90", found());
		movePair(400, 100, 0, 100, 1320);
		Assert.equals("gestureZoom update 200 100 scale 2", found());
		recognizer.end(2, 0, 100, 1330);
		Assert.equals("gesturePan end 200 100, gestureZoom end 200 100, gestureRotate end 200 100", found());
	}

	public function test_end_moved()
	{
		// what the last touch event moved belongs to the gesture
		pair(100, 100, 200, 100);
		movePair(100, 120, 200, 120, 1110);
		found();
		recognizer.move(1, 100, 140);
		recognizer.end(2, 200, 140, 1210);
		Assert.equals("gesturePan update 150 140 offset 0 20 velocity 200, gesturePan end 150 140", found());
	}

	public function test_samePlace()
	{
		// two fingers at one place have no distance and no direction to compare with
		pair(100, 100, 100, 100);
		recognizer.update(1020);
		Assert.equals("", found());
		movePair(90, 100, 110, 100, 1030);
		Assert.equals("", found());
		movePair(80, 100, 120, 100, 1040);
		Assert.equals("gestureZoom begin 100 100 scale 2", found());
		movePair(100, 100, 100, 100, 1050);
		Assert.equals("", found());
		movePair(60, 100, 140, 100, 1060);
		Assert.equals("gestureZoom update 100 100 scale 2", found());
	}

	public function test_pointScale()
	{
		recognizer.pointScale = 3;
		pair(100, 100, 400, 100);
		movePair(100, 129, 400, 129, 1020);
		Assert.equals("", found());
		movePair(100, 130, 400, 130, 1110);
		Assert.equals("gesturePan begin 250 130 offset 0 30 velocity 300", found());
		recognizer.clear();
		found();

		pair(100, 100, 400, 100);
		movePair(85.5, 100, 414.5, 100, 1020);
		Assert.equals("", found());
		movePair(85, 100, 415, 100, 1030);
		Assert.equals("gestureZoom begin 250 100 scale 1.1", found());
		recognizer.clear();
		found();

		recognizer.begin(1, 0, 0, 1000);
		recognizer.end(1, 149, 0, 1100);
		Assert.equals("", found());
		recognizer.begin(1, 0, 0, 1000);
		recognizer.end(1, 150, 0, 1100);
		Assert.equals("gestureSwipe all 0 0 offset 1 0 velocity 1500", found());

		// a finger that rests for a tap may move as far
		pair(100, 100, 400, 100);
		recognizer.move(1, 129, 100);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 400, 100, 1100);
		Assert.equals("gestureTwoFingerTap all 250 100", found());
	}

	public function test_thirdFinger()
	{
		pair(100, 100, 200, 100);
		movePair(100, 120, 200, 120, 1110);
		found();

		// it takes no part, and ends nothing
		recognizer.begin(3, 500, 500, 1120);
		recognizer.move(3, 600, 600);
		recognizer.update(1130);
		recognizer.end(3, 600, 600, 1140);
		Assert.equals("", found());
		Assert.isTrue(recognizer.active);
		movePair(100, 130, 200, 130, 1210);
		Assert.equals("gesturePan update 150 130 offset 0 10 velocity 100", found());

		// it takes the place of one that is lifted, and all begins again from there
		recognizer.begin(3, 300, 130, 1220);
		recognizer.end(1, 100, 130, 1310);
		Assert.equals("gesturePan end 150 130", found());
		Assert.isFalse(recognizer.active);
		recognizer.update(1320);
		Assert.equals("", found());
		recognizer.move(3, 300, 170);
		recognizer.move(2, 200, 170);
		recognizer.update(1510);
		Assert.equals("gesturePan begin 250 170 offset 0 40 velocity 200", found());
	}

	public function test_twoFingerTap()
	{
		pair(100, 100, 200, 120);
		recognizer.update(1020);
		recognizer.end(1, 100, 100, 1090);
		Assert.equals("", found());
		recognizer.end(2, 200, 120, 1100);
		Assert.equals("gestureTwoFingerTap all 150 110", found());
		Assert.isFalse(recognizer.active);

		// and a second one after it
		pair(300, 100, 400, 120);
		recognizer.end(2, 400, 120, 1090);
		recognizer.end(1, 300, 100, 1100);
		Assert.equals("gestureTwoFingerTap all 350 110", found());
	}

	public function test_twoFingerTap_time()
	{
		// from the first finger's touch to the last one's end
		pair(100, 100, 200, 100);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 200, 100, 1500);
		Assert.equals("gestureTwoFingerTap all 150 100", found());

		pair(100, 100, 200, 100);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 200, 100, 1501);
		Assert.equals("", found());
	}

	public function test_twoFingerTap_moved()
	{
		pair(100, 100, 200, 100);
		recognizer.move(1, 106, 107.9);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 200, 100, 1110);
		Assert.equals("gestureTwoFingerTap all 150 100", found());

		// even if it comes back
		pair(100, 100, 200, 100);
		recognizer.move(1, 106, 108);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 200, 100, 1110);
		Assert.equals("", found());

		// at the end of the touch
		pair(100, 100, 200, 100);
		recognizer.end(1, 100, 100, 1100);
		recognizer.end(2, 210, 100, 1110);
		Assert.equals("", found());
	}

	public function test_twoFingerTap_transformed()
	{
		// each finger rests, but both together zoom
		pair(100, 100, 200, 100);
		movePair(94, 100, 206, 100, 1020);
		recognizer.end(1, 94, 100, 1100);
		recognizer.end(2, 206, 100, 1110);
		Assert.equals("gestureZoom begin 150 100 scale 1.12, gestureZoom end 150 100", found());

		// or turn
		pair(100, 100, 200, 100);
		movePair(100, 94, 200, 106, 1020);
		recognizer.end(1, 100, 94, 1100);
		recognizer.end(2, 200, 106, 1110);
		Assert.equals("gestureRotate begin 150 100 rotation 6.843, gestureRotate end 150 100", found());
	}

	public function test_twoFingerTap_fingers()
	{
		// a tap of three
		pair(100, 100, 200, 100);
		recognizer.begin(3, 300, 100, 1020);
		recognizer.end(1, 100, 100, 1090);
		recognizer.end(2, 200, 100, 1090);
		recognizer.end(3, 300, 100, 1100);
		Assert.equals("", found());

		// or of three, two of which come back as one
		pair(100, 100, 200, 100);
		recognizer.begin(3, 300, 100, 1020);
		recognizer.end(1, 100, 100, 1030);
		recognizer.end(2, 200, 100, 1040);
		recognizer.begin(1, 100, 100, 1050);
		recognizer.end(1, 100, 100, 1060);
		recognizer.end(3, 300, 100, 1070);
		Assert.equals("", found());

		// a tap of one
		recognizer.begin(1, 100, 100, 1000);
		recognizer.end(1, 100, 100, 1090);
		Assert.equals("", found());
	}

	public function test_swipe()
	{
		var swipe = function(x:Float, y:Float, time:Float):String
		{
			recognizer.begin(1, 300, 300, 1000);
			recognizer.move(1, 300 + x / 2, 300 + y / 2);
			recognizer.update(1000 + time / 2);
			recognizer.end(1, 300 + x, 300 + y, 1000 + time);
			return found();
		};
		// the position is where it began
		Assert.equals("gestureSwipe all 300 300 offset 1 0 velocity 500", swipe(50, 0, 100));
		Assert.equals("gestureSwipe all 300 300 offset -1 0 velocity 500", swipe(-50, 0, 100));
		Assert.equals("gestureSwipe all 300 300 offset 0 1 velocity 500", swipe(0, 50, 100));
		Assert.equals("gestureSwipe all 300 300 offset 0 -1 velocity 500", swipe(0, -50, 100));

		// too short
		Assert.equals("", swipe(49.9, 0, 100));
		Assert.equals("", swipe(0, -49.9, 100));

		// too slow
		Assert.equals("gestureSwipe all 300 300 offset 1 0 velocity 100", swipe(50, 0, 500));
		Assert.equals("", swipe(50, 0, 501));

		// too much between two directions
		Assert.equals("gestureSwipe all 300 300 offset 1 0 velocity 1118.034", swipe(100, 50, 100));
		Assert.equals("gestureSwipe all 300 300 offset 0 -1 velocity 1118.034", swipe(-50, -100, 100));
		Assert.equals("", swipe(100, 50.1, 100));
		Assert.equals("", swipe(-50.1, -100, 100));
	}

	public function test_swipe_fingers()
	{
		// a second finger, however briefly, makes it none
		pair(100, 100, 200, 100);
		recognizer.end(2, 200, 100, 1020);
		recognizer.end(1, 200, 100, 1100);
		Assert.equals("", found());
	}

	public function test_canceled()
	{
		pair(100, 100, 200, 100);
		movePair(100, 120, 200, 120, 1110);
		found();
		// the position of a canceled touch means nothing
		recognizer.end(1, 0, 0, 1120, true);
		Assert.equals("gesturePan end 150 120", found());
		recognizer.end(2, 200, 120, 1130, true);
		Assert.equals("", found());
		Assert.isFalse(recognizer.hasTouches);

		pair(100, 100, 200, 100);
		recognizer.end(1, 100, 100, 1020, true);
		recognizer.end(2, 200, 100, 1030);
		Assert.equals("", found());

		recognizer.begin(1, 100, 100, 1000);
		recognizer.move(1, 200, 100);
		recognizer.end(1, 200, 100, 1100, true);
		Assert.equals("", found());

		// the next touches are not concerned
		recognizer.begin(1, 100, 100, 1000);
		recognizer.end(1, 200, 100, 1100);
		Assert.equals("gestureSwipe all 100 100 offset 1 0 velocity 1000", found());
	}

	public function test_clear()
	{
		pair(100, 100, 200, 100);
		movePair(150, 50, 150, 250, 1110);
		found();
		recognizer.clear();
		Assert.equals("gesturePan end 150 150, gestureZoom end 150 150, gestureRotate end 150 150", found());
		Assert.isFalse(recognizer.active);
		Assert.isFalse(recognizer.hasTouches);

		// what is left of the touches is nothing
		recognizer.move(1, 500, 500);
		recognizer.update(1120);
		recognizer.end(1, 500, 500, 1130);
		recognizer.end(2, 150, 250, 1130);
		Assert.equals("", found());

		recognizer.clear();
		Assert.equals("", found());
	}

	public function test_unknownTouch()
	{
		// one that began before the recognizer was told of touches
		recognizer.move(7, 100, 100);
		recognizer.end(7, 100, 100, 1000);
		Assert.equals("", found());
		Assert.isFalse(recognizer.hasTouches);

		// it ends nothing of the others
		pair(100, 100, 200, 100);
		movePair(100, 120, 200, 120, 1110);
		found();
		recognizer.end(7, 500, 500, 1120);
		Assert.equals("", found());
		Assert.isTrue(recognizer.active);
	}
}

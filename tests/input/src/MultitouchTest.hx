package;

import openfl.ui.Multitouch;
import utest.Assert;
import utest.Test;

class MultitouchTest extends Test
{
	public function test_inputMode()
	{
		// TODO: Confirm functionality

		var exists = Multitouch.inputMode;

		Assert.notNull(exists);
	}

	public function test_maxTouchPoints()
	{
		// TODO: Confirm functionality

		var exists = Multitouch.inputMode;

		Assert.notNull(exists);
	}

	public function test_mapTouchToMouse()
	{
		Assert.isTrue(Multitouch.mapTouchToMouse);
		Multitouch.mapTouchToMouse = false;
		// native targets do not tell a mouse event of a touch from another, so it stays
		Assert.equals(#if (flash || (js && html5)) false #else true #end, Multitouch.mapTouchToMouse);
		Multitouch.mapTouchToMouse = true;
		Assert.isTrue(Multitouch.mapTouchToMouse);
	}

	public function test_supportedGestures()
	{
		var gestures = Multitouch.supportedGestures;
		if (Multitouch.supportsGestureEvents)
		{
			Assert.isTrue(gestures.length > 0);
			#if !flash
			Assert.equals("gesturePan,gestureRotate,gestureSwipe,gestureTwoFingerTap,gestureZoom", gestures.join(","));
			#end
		}
		else
		{
			Assert.isNull(gestures);
		}
	}

	public function test_supportsGestureEvents()
	{
		#if (lime && !flash)
		// the stage finds gestures in any touches
		Assert.equals(Multitouch.supportsTouchEvents, Multitouch.supportsGestureEvents);
		#elseif !flash
		Assert.isFalse(Multitouch.supportsGestureEvents);
		#else
		Assert.notNull(Multitouch.supportsGestureEvents);
		#end
	}

	public function test_supportsTouchEvents()
	{
		// TODO: Confirm functionality

		var exists = Multitouch.supportsTouchEvents;

		Assert.notNull(exists);
	}
}

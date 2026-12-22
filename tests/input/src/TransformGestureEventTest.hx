package;

import openfl.events.GesturePhase;
import openfl.events.TransformGestureEvent;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class TransformGestureEventTest extends Test
{
	public function test_constants()
	{
		#if (!flash || flash24)
		// newer than the SWF version that applications for AIR have by default
		Assert.equals("gestureDirectionalTap", (TransformGestureEvent.GESTURE_DIRECTIONAL_TAP : String));
		#end
		Assert.equals("gesturePan", (TransformGestureEvent.GESTURE_PAN : String));
		Assert.equals("gestureRotate", (TransformGestureEvent.GESTURE_ROTATE : String));
		Assert.equals("gestureSwipe", (TransformGestureEvent.GESTURE_SWIPE : String));
		Assert.equals("gestureZoom", (TransformGestureEvent.GESTURE_ZOOM : String));
	}

	public function test_new_()
	{
		var event = new TransformGestureEvent(TransformGestureEvent.GESTURE_ZOOM);
		Assert.equals("gestureZoom", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.phase);
		Assert.equals(1.0, event.scaleX);
		Assert.equals(1.0, event.scaleY);
		Assert.equals(0.0, event.rotation);
		Assert.equals(0.0, event.offsetX);
		Assert.equals(0.0, event.offsetY);
		Assert.equals(0.0, event.velocity);
	}

	public function test_toString()
	{
		#if (!flash || air)
		Assert.equals('[TransformGestureEvent type="gestureZoom" bubbles=false cancelable=true phase="update" localX=1 localY=2 stageX=0 stageY=0 '
			+ 'scaleX=3 scaleY=4 rotation=5 offsetX=6 offsetY=7 ctrlKey=true altKey=false shiftKey=true commandKey=false controlKey=true velocity=8]',
			new TransformGestureEvent(TransformGestureEvent.GESTURE_ZOOM, false, true, GesturePhase.UPDATE, 1, 2, 3, 4, 5, 6, 7, true, false, true, false,
				true, 8).toString());
		Assert.equals('[TransformGestureEvent type="gestureZoom" bubbles=true cancelable=false phase=null localX=0 localY=0 stageX=0 stageY=0 '
			+ 'scaleX=1 scaleY=1 rotation=0 offsetX=0 offsetY=0 ctrlKey=false altKey=false shiftKey=false commandKey=false controlKey=false velocity=0]',
			new TransformGestureEvent(TransformGestureEvent.GESTURE_ZOOM).toString());
		#else
		Assert.pass();
		#end
	}

	public function test_clone()
	{
		var event = new TransformGestureEvent(TransformGestureEvent.GESTURE_ZOOM, false, true, GesturePhase.UPDATE, 1, 2, 3, 4, 5, 6, 7, true, false, true);
		event.velocity = 8;
		var clone = event.clone();
		Assert.isOfType(clone, TransformGestureEvent);
		Assert.isFalse(clone == event);
		Assert.equals(event.toString(), clone.toString());
	}
}

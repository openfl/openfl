package;

import openfl.display.Sprite;
import openfl.events.GesturePhase;
import openfl.events.PressAndTapGestureEvent;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class PressAndTapGestureEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("gesturePressAndTap", (PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP : String));
	}

	public function test_new_()
	{
		var event = new PressAndTapGestureEvent(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP);
		Assert.equals("gesturePressAndTap", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.phase);
		Assert.equals(0.0, event.tapLocalX);
		Assert.equals(0.0, event.tapLocalY);
		Assert.equals(0.0, event.tapStageX);
		Assert.equals(0.0, event.tapStageY);
	}

	public function test_toString()
	{
		#if (!flash || air)
		// without stageX and stageY, which the other gesture events have
		Assert.equals('[PressAndTapGestureEvent type="gesturePressAndTap" bubbles=false cancelable=true phase="begin" localX=1 localY=2 tapLocalX=3 '
			+ 'tapLocalY=4 ctrlKey=true altKey=false shiftKey=true commandKey=false controlKey=true]',
			new PressAndTapGestureEvent(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP, false, true, GesturePhase.BEGIN, 1, 2, 3, 4, true, false, true, false,
				true).toString());
		#else
		Assert.pass();
		#end
	}

	public function test_clone()
	{
		var event = new PressAndTapGestureEvent(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP, false, true, GesturePhase.BEGIN, 1, 2, 3, 4, true, false, true);
		var clone = event.clone();
		Assert.isOfType(clone, PressAndTapGestureEvent);
		Assert.isFalse(clone == event);
		Assert.equals(event.toString(), clone.toString());
	}

	public function test_tapStageX_tapStageY()
	{
		var sprite = new Sprite();
		sprite.x = 10;
		sprite.y = 20;
		sprite.scaleX = 2;

		var event = new PressAndTapGestureEvent(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP, true, false, GesturePhase.ALL, 5, 6, 7, 8);
		var seen:Array<Float> = [];
		sprite.addEventListener(PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP, function(event:PressAndTapGestureEvent)
		{
			seen = [event.stageX, event.stageY, event.tapStageX, event.tapStageY];
		});
		sprite.dispatchEvent(event);
		Assert.same([20.0, 26.0, 24.0, 28.0], seen);
	}
}

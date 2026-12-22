package;

import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import openfl.events.GestureEvent;
import openfl.events.GesturePhase;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
#if !flash
@:access(openfl.events.GestureEvent)
#end
class GestureEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("gestureTwoFingerTap", (GestureEvent.GESTURE_TWO_FINGER_TAP : String));
		Assert.equals("all", (GesturePhase.ALL : String));
		Assert.equals("begin", (GesturePhase.BEGIN : String));
		Assert.equals("end", (GesturePhase.END : String));
		Assert.equals("update", (GesturePhase.UPDATE : String));
	}

	public function test_new_()
	{
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP);
		Assert.equals("gestureTwoFingerTap", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.phase);
		Assert.equals(0.0, event.localX);
		Assert.equals(0.0, event.localY);
		Assert.equals(0.0, event.stageX);
		Assert.equals(0.0, event.stageY);
		Assert.isFalse(event.ctrlKey);
		Assert.isFalse(event.altKey);
		Assert.isFalse(event.shiftKey);
		#if (!flash || air)
		Assert.isFalse(event.commandKey);
		Assert.isFalse(event.controlKey);
		#end
	}

	#if !flash
	// Lime's externs for AIR lack the last two arguments
	public function test_new_commandKey_controlKey()
	{
		var event = new GestureEvent("g", true, false, null, 0, 0, false, false, false, true);
		Assert.isTrue(event.commandKey);
		Assert.isFalse(event.controlKey);
		event = new GestureEvent("g", true, false, null, 0, 0, false, false, false, false, true);
		Assert.isFalse(event.commandKey);
		Assert.isTrue(event.controlKey);
	}
	#end

	public function test_toString()
	{
		#if (!flash || air)
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP, false, true, GesturePhase.ALL, 1.5, 2.5, true, false, true);
		event.controlKey = true;
		Assert.equals('[GestureEvent type="gestureTwoFingerTap" bubbles=false cancelable=true phase="all" localX=1.5 localY=2.5 stageX=0 stageY=0 '
			+ 'ctrlKey=true altKey=false shiftKey=true commandKey=false controlKey=true]',
			event.toString());

		event = new GestureEvent("g", true, false, null, 1, 2, false, true, false);
		event.commandKey = true;
		Assert.equals('[GestureEvent type="g" bubbles=true cancelable=false phase=null localX=1 localY=2 stageX=0 stageY=0 '
			+ 'ctrlKey=false altKey=true shiftKey=false commandKey=true controlKey=false]',
			event.toString());
		#else
		Assert.pass();
		#end
	}

	public function test_clone()
	{
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP, false, true, GesturePhase.ALL, 1.5, 2.5, true, false, true);
		var clone = event.clone();
		Assert.isOfType(clone, GestureEvent);
		Assert.isFalse(clone == event);
		Assert.equals(event.toString(), clone.toString());
	}

	public function test_phase()
	{
		// any string, and null, may be set
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP);
		event.phase = "other";
		Assert.equals("other", (event.phase : String));
		event.phase = null;
		Assert.isNull(event.phase);
	}

	public function test_stageX_stageY()
	{
		var sprite = new Sprite();
		sprite.x = 10;
		sprite.y = 20;
		sprite.scaleX = 2;
		var parent = new Sprite();
		parent.addChild(sprite);

		var seen:Array<Float> = [];
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP, true, false, GesturePhase.ALL, 5, 6);
		var listener = function(event:GestureEvent)
		{
			seen.push(event.localX);
			seen.push(event.localY);
			seen.push(event.stageX);
			seen.push(event.stageY);
		};
		sprite.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, listener);
		parent.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, listener);
		sprite.dispatchEvent(event);
		Assert.same([5.0, 6.0, 20.0, 26.0, 5.0, 6.0, 20.0, 26.0], seen);

		// they follow localX and localY
		event.localX = 7;
		Assert.equals(24.0, event.stageX);
		Assert.equals(26.0, event.stageY);
		event.localY = 8;
		Assert.equals(28.0, event.stageY);
	}

	public function test_stageX_withoutDisplayObject()
	{
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP, true, false, GesturePhase.ALL, 5, 6);
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, function(event:GestureEvent)
		{
			Assert.equals(5.0, event.localX);
			Assert.equals(0.0, event.stageX);
			Assert.equals(0.0, event.stageY);
		});
		dispatcher.dispatchEvent(event);
	}

	public function test_updateAfterEvent()
	{
		var event = new GestureEvent(GestureEvent.GESTURE_TWO_FINGER_TAP);
		#if flash
		event.updateAfterEvent();
		Assert.pass();
		#else
		// what the stage reads when the event has been dispatched
		Assert.isFalse(event.__updateAfterEventFlag);
		event.updateAfterEvent();
		Assert.isTrue(event.__updateAfterEventFlag);
		#end
	}
}

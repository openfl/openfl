package;

import openfl.events.ThrottleEvent;
import openfl.events.ThrottleType;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class ThrottleEventTest extends Test
{
	public function test_constants()
	{
		Assert.equals("throttle", (ThrottleEvent.THROTTLE : String));
		Assert.equals("pause", (ThrottleType.PAUSE : String));
		Assert.equals("resume", (ThrottleType.RESUME : String));
		Assert.equals("throttle", (ThrottleType.THROTTLE : String));
	}

	public function test_new_()
	{
		var event = new ThrottleEvent(ThrottleEvent.THROTTLE);
		Assert.equals("throttle", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.state);
		Assert.equals(0.0, event.targetFrameRate);

		event = new ThrottleEvent(ThrottleEvent.THROTTLE, true, true, ThrottleType.PAUSE, 4);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("pause", (event.state : String));
		Assert.equals(4.0, event.targetFrameRate);
	}

	public function test_clone()
	{
		var event = new ThrottleEvent(ThrottleEvent.THROTTLE, true, true, ThrottleType.RESUME, 24);
		var clone = event.clone();
		Assert.isOfType(clone, ThrottleEvent);
		Assert.isFalse(clone == event);
		Assert.equals(event.toString(), clone.toString());
	}

	public function test_toString()
	{
		Assert.equals('[ThrottleEvent type="throttle" bubbles=false cancelable=false eventPhase=2 state=null targetFrameRate=0]',
			new ThrottleEvent(ThrottleEvent.THROTTLE).toString());
		Assert.equals('[ThrottleEvent type="throttle" bubbles=true cancelable=true eventPhase=2 state="pause" targetFrameRate=4]',
			new ThrottleEvent(ThrottleEvent.THROTTLE, true, true, ThrottleType.PAUSE, 4).toString());
	}
}

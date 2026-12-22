package;

import openfl.events.EventPhase;
import openfl.events.StatusEvent;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class StatusEventTest extends Test
{
	public function test_STATUS()
	{
		Assert.equals("status", StatusEvent.STATUS);
	}

	public function test_new_()
	{
		var event = new StatusEvent(StatusEvent.STATUS);

		Assert.equals("status", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals("", event.code);
		Assert.equals("", event.level);

		event = new StatusEvent("other", true, true, "a code", "error");

		Assert.equals("other", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("a code", event.code);
		Assert.equals("error", event.level);
	}

	public function test_clone()
	{
		var event = new StatusEvent(StatusEvent.STATUS, true, true, "a code", "error");
		var copy = cast(event.clone(), StatusEvent);

		Assert.notEquals(event, copy);
		Assert.equals("status", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals("a code", copy.code);
		Assert.equals("error", copy.level);
		Assert.equals(EventPhase.AT_TARGET, copy.eventPhase);

		event.code = null;
		event.level = null;
		copy = cast(event.clone(), StatusEvent);

		Assert.isNull(copy.code);
		Assert.isNull(copy.level);
	}

	public function test_toString()
	{
		Assert.equals('[StatusEvent type="status" bubbles=false cancelable=false eventPhase=2 code="" level=""]',
			new StatusEvent(StatusEvent.STATUS).toString());
		Assert.equals('[StatusEvent type="status" bubbles=true cancelable=true eventPhase=2 code="c" level="l"]',
			new StatusEvent(StatusEvent.STATUS, true, true, "c", "l").toString());

		var event = new StatusEvent(StatusEvent.STATUS);
		event.code = null;
		event.level = null;

		Assert.equals('[StatusEvent type="status" bubbles=false cancelable=false eventPhase=2 code=null level=null]', event.toString());
	}
}

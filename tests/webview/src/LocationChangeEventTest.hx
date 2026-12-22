package;

import openfl.events.EventPhase;
import openfl.events.LocationChangeEvent;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class LocationChangeEventTest extends Test
{
	#if (!flash || air)
	public function test_types()
	{
		Assert.equals("locationChange", LocationChangeEvent.LOCATION_CHANGE);
		Assert.equals("locationChanging", LocationChangeEvent.LOCATION_CHANGING);
	}

	public function test_new_()
	{
		var event = new LocationChangeEvent(LocationChangeEvent.LOCATION_CHANGE);

		Assert.equals("locationChange", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.location);

		event = new LocationChangeEvent("other", true, true, "about:blank");

		Assert.equals("other", event.type);
		Assert.isTrue(event.bubbles);
		Assert.isTrue(event.cancelable);
		Assert.equals("about:blank", event.location);
	}

	public function test_clone()
	{
		var event = new LocationChangeEvent(LocationChangeEvent.LOCATION_CHANGING, true, true, "about:blank");
		var copy = cast(event.clone(), LocationChangeEvent);

		Assert.notEquals(event, copy);
		Assert.equals("locationChanging", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals("about:blank", copy.location);
		Assert.equals(EventPhase.AT_TARGET, copy.eventPhase);

		event.location = null;
		Assert.isNull(cast(event.clone(), LocationChangeEvent).location);
		Assert.equals("about:blank", copy.location);
	}

	public function test_toString()
	{
		Assert.equals('[LocationChangeEvent type="locationChange" bubbles=false cancelable=false eventPhase=2 location=null]',
			new LocationChangeEvent(LocationChangeEvent.LOCATION_CHANGE).toString());
		Assert.equals('[LocationChangeEvent type="a" bubbles=true cancelable=true eventPhase=2 location="about:blank"]',
			new LocationChangeEvent("a", true, true, "about:blank").toString());
	}
	#end
}

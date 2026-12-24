package;

#if (!flash || air)
import openfl.events.GeolocationEvent;
import utest.Assert;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class GeolocationEventTest extends Test
{
	public function test_new_()
	{
		var event = new GeolocationEvent(GeolocationEvent.UPDATE);
		Assert.equals("update", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.equals("[GeolocationEvent type=\"update\" bubbles=false cancelable=false latitude=0 longitude=0 altitude=0 horizontalAccuracy=0"
			+ " verticalAccuracy=0 speed=0 heading=0 timestamp=0]",
			event.toString());
	}

	public function test_values()
	{
		var event = new GeolocationEvent("update", true, true, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5);
		Assert.equals(1.5, event.latitude);
		Assert.equals(2.5, event.longitude);
		Assert.equals(3.5, event.altitude);
		Assert.equals(4.5, event.horizontalAccuracy);
		Assert.equals(5.5, event.verticalAccuracy);
		Assert.equals(6.5, event.speed);
		Assert.equals(7.5, event.heading);
		Assert.equals(8.5, event.timestamp);
	}

	public function test_clone()
	{
		var text = "[GeolocationEvent type=\"update\" bubbles=true cancelable=true latitude=1.5 longitude=2.5 altitude=3.5 horizontalAccuracy=4.5"
			+ " verticalAccuracy=5.5 speed=6.5 heading=7.5 timestamp=8.5]";
		var event = new GeolocationEvent("update", true, true, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5);
		Assert.equals(text, event.toString());
		Assert.equals(text, event.clone().toString());
	}

	#if !flash
	// As a pool of events does before it gives one out again
	public function test_init()
	{
		var event = new GeolocationEvent("update", true, true, 1.5, 2.5, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5);
		@:privateAccess event.__init();
		@:privateAccess event.type = "update";
		Assert.equals(new GeolocationEvent("update").toString(), event.toString());
	}
	#end

	// Values out of range are taken
	public function test_outOfRange()
	{
		var event = new GeolocationEvent("update", false, false, 100, 200, -3, -1, -1, -1, 400, -5);
		Assert.equals("[GeolocationEvent type=\"update\" bubbles=false cancelable=false latitude=100 longitude=200 altitude=-3 horizontalAccuracy=-1"
			+ " verticalAccuracy=-1 speed=-1 heading=400 timestamp=-5]",
			event.toString());
		event.altitude = Math.NaN;
		Assert.isTrue(Math.isNaN(event.altitude));
	}
}
#end

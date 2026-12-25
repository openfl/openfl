package;

#if (!flash || air)
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.events.GeolocationEvent;
import openfl.events.StatusEvent;
import openfl.permissions.PermissionStatus;
import openfl.sensors.Geolocation;
import utest.Assert;
import utest.Test;
#if (!flash && lime >= "8.4.0")
import lime.system.Geolocation as LimeGeolocation;
import lime.system.GeolocationError;
import lime.system.GeolocationPosition;
import openfl.events.PermissionEvent;
import openfl.Lib;
#if !js
import lime._internal.backend.native.NativeGeolocation;
#end
#end

/**
	What a device without geolocation gives was read from Adobe AIR 32 on
	Windows. The rest follows the ActionScript 3.0 reference, with a device that
	the tests stand in for.
**/
class GeolocationTest extends Test
{
	public function test_constants()
	{
		Assert.equals("locationAccuracyBest", Geolocation.LOCATION_ACCURACY_BEST);
		Assert.equals("locationAccuracyBestForNavigation", Geolocation.LOCATION_ACCURACY_BEST_FOR_NAVIGATION);
		Assert.equals("locationAccuracyHundredMeters", Geolocation.LOCATION_ACCURACY_HUNDRED_METERS);
		Assert.equals("locationAccuracyKilometer", Geolocation.LOCATION_ACCURACY_KILOMETER);
		Assert.equals("locationAccuracyNearestTenMeters", Geolocation.LOCATION_ACCURACY_NEAREST_TEN_METERS);
		Assert.equals("locationAccuracyThreeKilometers", Geolocation.LOCATION_ACCURACY_THREE_KILOMETERS);
	}

	public function test_setRequestedUpdateInterval()
	{
		var geolocation = new Geolocation();
		var error:Error = null;
		try
		{
			geolocation.setRequestedUpdateInterval(-1);
		}
		catch (e:ArgumentError)
		{
			error = e;
		}
		Assert.notNull(error);
		Assert.equals(1508, error.errorID);
		Assert.equals("Error #1508: The value specified for argument interval is invalid.", error.message);

		geolocation.setRequestedUpdateInterval(0);
		geolocation.setRequestedUpdateInterval(Math.NaN);
		Assert.pass();
	}

	#if !js
	// AIR on the desktop, and Windows and Linux in OpenFL
	public function test_notSupported()
	{
		#if sys
		if (Sys.systemName() == "Mac")
		{
			Assert.pass();
			return;
		}
		#end
		#if (!flash && lime >= "8.4.0")
		teardown();
		#end

		Assert.isFalse(Geolocation.isSupported);
		// Lime's class for AIR does not turn into a String by itself
		Assert.equals("granted", (Geolocation.permissionStatus : String));

		var geolocation = new Geolocation();
		Assert.isTrue(geolocation.muted);
		Assert.equals("locationAccuracyBest", geolocation.desiredAccuracy);
		geolocation.desiredAccuracy = "x";
		Assert.equals("locationAccuracyBest", geolocation.desiredAccuracy);
		geolocation.desiredAccuracy = Geolocation.LOCATION_ACCURACY_KILOMETER;
		Assert.equals("locationAccuracyBest", geolocation.desiredAccuracy);

		function updateListener(_:GeolocationEvent) {}
		function statusListener(_:StatusEvent) {}
		geolocation.addEventListener(GeolocationEvent.UPDATE, updateListener);
		geolocation.addEventListener(StatusEvent.STATUS, statusListener);
		geolocation.removeEventListener(GeolocationEvent.UPDATE, updateListener);
		geolocation.removeEventListener(StatusEvent.STATUS, statusListener);

		#if !flash
		// AIR's debug launcher ends when a program calls it
		geolocation.requestPermission();
		Assert.equals(0, count());
		#end
	}
	#end

	#if (!flash && lime >= "8.4.0")
	private function count():Int
	{
		return @:privateAccess LimeGeolocation.onPermission.__listeners.length
			+ @:privateAccess LimeGeolocation.onError.__listeners.length
			+ @:privateAccess LimeGeolocation.onUpdate.__listeners.length;
	}
	#elseif !flash
	private function count():Int
	{
		return 0;
	}
	#end

	#if (!flash && !js && lime >= "8.4.0")
	private static inline var UNDETERMINED:Int = 0;
	private static inline var GRANTED:Int = 1;
	private static inline var DENIED:Int = 2;

	private var geolocation:Geolocation;
	private var log:Array<String>;

	// A device of the tests: each start is logged with the accuracy and the interval asked for
	private function setup():Void
	{
		log = [];
		@:privateAccess NativeGeolocation.__testBegin = function(accuracy, interval)
		{
			log.push("start " + accuracy + " " + interval);
			return true;
		};
		setStatus(GRANTED);
		geolocation = new Geolocation();
	}

	private function teardown():Void
	{
		geolocation.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		geolocation.removeEventListener(StatusEvent.STATUS, onStatus);
		LimeGeolocation.stop();
		@:privateAccess NativeGeolocation.__testBegin = null;
		@:privateAccess NativeGeolocation.__testPermissionStatus = null;
		@:privateAccess Geolocation.__interval = null;
	}

	private function setStatus(value:Int):Void
	{
		@:privateAccess NativeGeolocation.__testPermissionStatus = value;
	}

	private function update(latitude:Float):Void
	{
		@:privateAccess LimeGeolocation.__dispatchUpdate(new GeolocationPosition(latitude, 2, 3, 4, 5, 6, 7, 1e12));
	}

	private function onUpdate(event:GeolocationEvent):Void
	{
		log.push("update " + event.latitude);
	}

	private function onStatus(event:StatusEvent):Void
	{
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		log.push(event.code + " " + event.level + " " + cast(event.target, Geolocation).muted);
	}

	private function takeLog():String
	{
		var text = log.join(", ");
		log = [];
		return text;
	}

	public function test_permissionStatus()
	{
		Assert.isTrue(Geolocation.isSupported);
		Assert.equals(PermissionStatus.GRANTED, Geolocation.permissionStatus);
		Assert.isFalse(geolocation.muted);
		setStatus(DENIED);
		Assert.equals(PermissionStatus.DENIED, Geolocation.permissionStatus);
		Assert.isTrue(geolocation.muted);
		setStatus(UNDETERMINED);
		Assert.equals(PermissionStatus.UNKNOWN, Geolocation.permissionStatus);
		Assert.isTrue(geolocation.muted);
	}

	public function test_update()
	{
		var event:GeolocationEvent = null;
		function listener(e:GeolocationEvent)
		{
			event = e;
		}
		geolocation.addEventListener(GeolocationEvent.UPDATE, listener);
		Assert.isTrue(LimeGeolocation.running);

		var before = Lib.getTimer();
		update(1);
		Assert.equals(1.0, event.latitude);
		Assert.equals(2.0, event.longitude);
		Assert.equals(3.0, event.altitude);
		Assert.equals(4.0, event.horizontalAccuracy);
		Assert.equals(5.0, event.verticalAccuracy);
		Assert.equals(6.0, event.speed);
		Assert.equals(7.0, event.heading);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		// Since the application began, not the time of day that Lime gives
		Assert.isTrue(event.timestamp >= before && event.timestamp <= Lib.getTimer());

		geolocation.removeEventListener(GeolocationEvent.UPDATE, listener);
		Assert.isFalse(LimeGeolocation.running);
		Assert.equals(0, count());
	}

	public function test_startsWithTheFirstListener()
	{
		geolocation.addEventListener(StatusEvent.STATUS, onStatus);
		Assert.isFalse(LimeGeolocation.running);
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		var other = new Geolocation();
		other.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		Assert.equals("start 1 1000", takeLog());
		update(5);
		Assert.equals("update 5, update 5", takeLog());

		geolocation.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		Assert.isTrue(LimeGeolocation.running);
		update(6);
		Assert.equals("update 6", takeLog());
		other.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		Assert.isFalse(LimeGeolocation.running);
	}

	public function test_stopsForGoodOnly()
	{
		// An application may use Lime's class by itself
		LimeGeolocation.start();
		geolocation.addEventListener(StatusEvent.STATUS, onStatus);
		geolocation.removeEventListener(StatusEvent.STATUS, onStatus);
		Assert.isTrue(LimeGeolocation.running);
	}

	// A listener may remove the object that is told next
	public function test_removeWhileDispatching()
	{
		var other = new Geolocation();
		function listener(_)
		{
			log.push("first");
			geolocation.removeEventListener(GeolocationEvent.UPDATE, listener);
		}
		geolocation.addEventListener(GeolocationEvent.UPDATE, listener);
		other.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		takeLog();
		update(1);
		Assert.equals("first, update 1", takeLog());
		other.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
	}

	public function test_interval()
	{
		geolocation.setRequestedUpdateInterval(250.7);
		Assert.equals("", takeLog());
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		geolocation.setRequestedUpdateInterval(250);
		geolocation.setRequestedUpdateInterval(0);
		geolocation.setRequestedUpdateInterval(1e300);
		geolocation.setRequestedUpdateInterval(Math.NaN);
		Assert.equals("start 1 250, start 1 0, start 1 2147483647, start 1 0", takeLog());
	}

	public function test_desiredAccuracy()
	{
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		takeLog();
		for (value in [
			Geolocation.LOCATION_ACCURACY_BEST_FOR_NAVIGATION,
			Geolocation.LOCATION_ACCURACY_BEST,
			Geolocation.LOCATION_ACCURACY_NEAREST_TEN_METERS,
			Geolocation.LOCATION_ACCURACY_HUNDRED_METERS,
			Geolocation.LOCATION_ACCURACY_KILOMETER,
			Geolocation.LOCATION_ACCURACY_THREE_KILOMETERS
		])
		{
			geolocation.desiredAccuracy = value;
			Assert.equals(value, geolocation.desiredAccuracy);
		}
		Assert.equals("start 0 1000, start 1 1000, start 2 1000, start 3 1000, start 4 1000, start 5 1000", takeLog());

		geolocation.desiredAccuracy = "x";
		geolocation.desiredAccuracy = null;
		Assert.equals(Geolocation.LOCATION_ACCURACY_THREE_KILOMETERS, geolocation.desiredAccuracy);
		Assert.equals("", takeLog());
	}

	// The device is asked for the finest one that somebody listens for
	public function test_desiredAccuracyOfTwo()
	{
		var other = new Geolocation();
		var silent = new Geolocation();
		silent.desiredAccuracy = Geolocation.LOCATION_ACCURACY_BEST_FOR_NAVIGATION;
		silent.addEventListener(StatusEvent.STATUS, onStatus);
		geolocation.desiredAccuracy = Geolocation.LOCATION_ACCURACY_KILOMETER;
		other.desiredAccuracy = Geolocation.LOCATION_ACCURACY_HUNDRED_METERS;
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		other.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		other.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		Assert.equals("start 4 1000, start 3 1000, start 4 1000", takeLog());

		// The finer one first, and a coarser one after it
		geolocation.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		other.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		Assert.equals("start 3 1000", takeLog());

		// The others hear of the location still when one has gone
		geolocation.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		update(1);
		Assert.equals("update 1", takeLog());
		other.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		silent.removeEventListener(StatusEvent.STATUS, onStatus);
	}

	public function test_refusal()
	{
		geolocation.setRequestedUpdateInterval(1000);
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);
		geolocation.addEventListener(StatusEvent.STATUS, onStatus);
		takeLog();

		// The device cannot tell for now
		@:privateAccess LimeGeolocation.__dispatchError(GeolocationError.POSITION_UNAVAILABLE, null);
		Assert.isTrue(LimeGeolocation.running);
		geolocation.setRequestedUpdateInterval(1000);
		Assert.equals("", takeLog());

		setStatus(DENIED);
		@:privateAccess LimeGeolocation.__dispatchError(GeolocationError.PERMISSION_DENIED, null);
		Assert.isFalse(LimeGeolocation.running);
		Assert.equals("Geolocation.Muted status true", takeLog());

		// The answer comes twice, and changes nothing the second time
		LimeGeolocation.onPermission.dispatch("denied");
		Assert.equals("", takeLog());

		setStatus(GRANTED);
		LimeGeolocation.onPermission.dispatch("granted");
		Assert.equals("start 1 1000, Geolocation.Unmuted status false", takeLog());
		LimeGeolocation.onPermission.dispatch("granted");
		Assert.equals("", takeLog());
	}

	public function test_requestPermission()
	{
		setStatus(DENIED);
		var events:Array<PermissionEvent> = [];
		geolocation.addEventListener(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent) events.push(event));
		geolocation.requestPermission();
		Assert.equals(0, events.length);
		Assert.isFalse(LimeGeolocation.running);

		// Lime polls for the answer, for which the timers of an application are needed
		@:privateAccess NativeGeolocation.poll();
		Assert.equals(1, events.length);
		Assert.equals(PermissionStatus.DENIED, events[0].status);
		Assert.equals("permissionStatus", events[0].type);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		Assert.equals(0, count());
	}
	#end

	#if (js && html5 && lime >= "8.4.0")
	// Through Lime's class for browsers, with a browser that the test stands in for
	public function test_browser()
	{
		var log:Array<String> = [];
		var succeed:Dynamic->Void = null;
		var fail:Dynamic->Void = null;
		var fake = {
			watchPosition: function(success:Dynamic->Void, error:Dynamic->Void, options:Dynamic):Int
			{
				succeed = success;
				fail = error;
				log.push("watch " + options.enableHighAccuracy + " " + options.maximumAge);
				return 7;
			},
			clearWatch: function(id:Int)
			{
				log.push("clear " + id);
			}
		};
		untyped Object.defineProperty(js.Browser.navigator, "geolocation", {configurable: true, value: fake});

		var geolocation = new Geolocation();
		Assert.isTrue(Geolocation.isSupported);
		Assert.isTrue(geolocation.muted);
		geolocation.desiredAccuracy = Geolocation.LOCATION_ACCURACY_KILOMETER;
		geolocation.setRequestedUpdateInterval(500);

		function onStatus(event:StatusEvent)
		{
			log.push(event.code);
		}
		function onUpdate(event:GeolocationEvent)
		{
			log.push("update " + event.latitude + " " + event.longitude + " " + event.horizontalAccuracy + " " + Math.isNaN(event.altitude));
		}
		geolocation.addEventListener(StatusEvent.STATUS, onStatus);
		geolocation.addEventListener(GeolocationEvent.UPDATE, onUpdate);

		var position = {timestamp: 1e12, coords: {latitude: 1.5, longitude: 2.5, accuracy: 10}};
		succeed(position);
		succeed(position);
		Assert.isFalse(geolocation.muted);
		fail({code: 1, message: ""});
		Assert.isTrue(geolocation.muted);
		geolocation.removeEventListener(GeolocationEvent.UPDATE, onUpdate);
		geolocation.removeEventListener(StatusEvent.STATUS, onStatus);
		Assert.equals("watch false 500,Geolocation.Unmuted,update 1.5 2.5 10 true,update 1.5 2.5 10 true,Geolocation.Muted,clear 7", log.join(","));

		untyped #if haxe4 js.Syntax.code #else __js__ #end ("delete {0}.geolocation", js.Browser.navigator);
		@:privateAccess Geolocation.__interval = null;
	}
	#end
}
#end

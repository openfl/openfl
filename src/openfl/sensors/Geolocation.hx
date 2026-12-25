package openfl.sensors;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.errors.ArgumentError;
import openfl.events.EventDispatcher;
import openfl.events.EventType;
import openfl.events.GeolocationEvent;
import openfl.events.StatusEvent;
import openfl.permissions.PermissionStatus;
#if (lime >= "8.4.0")
import lime.system.Geolocation as LimeGeolocation;
import lime.system.GeolocationAccuracy;
import lime.system.GeolocationError;
import lime.system.GeolocationPosition;
import openfl.events.PermissionEvent;
import openfl.Lib;
#end

/**
	The Geolocation class dispatches events in response to the device's location
	sensor.

	If a device supports geolocation, you can use this class to obtain the
	current geographical location of the device. The geographical location is
	displayed on the device in the form of latitudinal and longitudinal
	coordinates (in WGS-84 standard format). When the location of the device
	changes, you can receive updates about the changes. If the device supports
	this feature, you will be able to obtain information about the altitude,
	accuracy, heading, speed, and timestamp of the latest change in the
	location.

	You can test for support at run time using the `Geolocation.isSupported`
	property.

	_OpenFL target support:_ This feature is supported on Android, iOS, macOS,
	and HTML5, and requires Lime 8.4. It is not supported on Windows and Linux.
	Browsers give the location to a page with a secure address only. The
	settings of the project that Android, iOS, and macOS ask for are described in
	`lime.system.Geolocation`.

	The device is asked for its location while a Geolocation object has a
	listener for the `update` event. The user is asked for permission then, if
	they have not answered yet.

	_Adobe AIR profile support:_ This feature is supported only on mobile
	devices. It is not supported on desktop or AIR for TV devices. See
	[AIR Profile Support](https://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
	for more information regarding API support across multiple profiles.

	Note: To enable Geolocation in iOS, ensure that you add a key-value pair to
	the `infoAdditions` element in the application xml file. See
	[iOS Settings](http://help.adobe.com/en_US/air/build/WSfffb011ac560372f7e64a7f12cd2dd1867-8000.html)
	for more information on the `infoAdditions` element.

	@event permissionStatus Dispatched when the user answered what
							`requestPermission()` asked.
	@event status           Dispatched when the user allows or refuses the
							location, so that `muted` changes.
	@event update           Dispatched when the device has a new location.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Geolocation extends EventDispatcher
{
	/**
		The best level of accuracy available.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_BEST:String = "locationAccuracyBest";

	/**
		The highest possible accuracy that uses additional sensor data to
		facilitate navigation apps.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_BEST_FOR_NAVIGATION:String = "locationAccuracyBestForNavigation";

	/**
		Accurate to within one hundred meters.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_HUNDRED_METERS:String = "locationAccuracyHundredMeters";

	/**
		Accurate to the nearest kilometer.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_KILOMETER:String = "locationAccuracyKilometer";

	/**
		Accurate to within ten meters of the desired target.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_NEAREST_TEN_METERS:String = "locationAccuracyNearestTenMeters";

	/**
		Accurate to the nearest three kilometers.
	**/
	public static #if haxe4 final #else var #end LOCATION_ACCURACY_THREE_KILOMETERS:String = "locationAccuracyThreeKilometers";

	/**
		Whether a location sensor is available on the device (`true`);
		otherwise `false`.
	**/
	public static var isSupported(get, never):Bool;

	/**
		Determine whether the application has been granted the permission to
		access Geolocation. As in AIR, it is `GRANTED` on a device that does not
		support geolocation, where `muted` is `true`.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	#if (lime >= "8.4.0")
	// The objects with a listener that the device's location or permission matters to
	@:noCompletion private static var __active:Array<Geolocation> = [];
	@:noCompletion private static var __interval:Null<Int> = null;
	@:noCompletion private static var __lastMuted:Bool;
	// What the device was asked for last
	@:noCompletion private static var __startedAccuracy:Null<GeolocationAccuracy> = null;
	@:noCompletion private static var __startedInterval:Null<Int> = null;
	#end

	/**
		This property determines the accuracy of the geolocation data. When
		several objects listen for updates, the finest accuracy is used. A value
		that is none of the constants is ignored, and so is any value where
		geolocation is not supported.
		Setting `pausesLocationUpdatesAutomatically` to `false` can cause
		battery drain as it keeps fetching geolocation data. Accuracy can be set
		to `LOCATION_ACCURACY_BEST_FOR_NAVIGATION`, `LOCATION_ACCURACY_BEST`,
		`LOCATION_ACCURACY_NEAREST_TEN_METERS`,
		`LOCATION_ACCURACY_HUNDRED_METERS`, `LOCATION_ACCURACY_KILOMETER` or
		`LOCATION_ACCURACY_THREE_KILOMETERS` based on the app's usage scenario.
		Set the property after calling `requestPermission()` and enabling
		location services in background. The default value of the property is
		`LOCATION_ACCURACY_BEST` which is the best level of accuracy available.
	**/
	public var desiredAccuracy(get, set):String;

	/**
		This property determines the access permission type usage of
		geolocation. The permission type can be Always or When In Use. If the
		property is set to `false`, it requests When In Use permission else it
		requests Always use permission. Set the property before calling
		`requestPermission()`. The default value of the property is `false`.

		OpenFL keeps the value, but always requests When In Use permission.
	**/
	public var locationAlwaysUsePermission:Bool = false;

	/**
		Specifies whether the user has denied access to the geolocation (`true`)
		or allowed access (`false`). When this value changes, a `status` event
		is dispatched.
	**/
	public var muted(get, never):Bool;

	/**
		This property determines whether the geolocation services should pause
		due to app inactivity when application goes into background (on iOS).
		The value can be `true` or `false`. If the property is set to `false`,
		it ensures continous updates of geolocation services. Set the property
		after calling `requestPermission()` and enabling location services in
		background. The default value of the property is `true`.

		OpenFL keeps the value, but it has no effect.
	**/
	public var pausesLocationUpdatesAutomatically:Bool = true;

	@:noCompletion private var __desiredAccuracy:String = LOCATION_ACCURACY_BEST;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Geolocation, {
			"isSupported": {get: function() return Geolocation.get_isSupported()},
			"permissionStatus": {get: function() return Geolocation.get_permissionStatus()}
		});
		untyped Object.defineProperties(Geolocation.prototype, {
			"desiredAccuracy": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_desiredAccuracy (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_desiredAccuracy (v); }")
			},
			"muted": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_muted (); }")}
		});
	}
	#end

	/**
		Creates a new Geolocation instance.
	**/
	public function new()
	{
		super();
	}

	#if (lime >= "8.4.0")
	public override function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);
		__updateActive();
	}

	public override function removeEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);
		__updateActive();
	}
	#end

	/**
		Requests permission to access Geolocation. A `permissionStatus` event
		brings the answer. Where geolocation is not supported, nothing happens.
	**/
	public function requestPermission():Void
	{
		#if (lime >= "8.4.0")
		if (!isSupported) return;

		function onPermission(_)
		{
			LimeGeolocation.onPermission.remove(onPermission);
			dispatchEvent(new PermissionEvent(PermissionEvent.PERMISSION_STATUS, false, false, permissionStatus));
		}
		LimeGeolocation.onPermission.add(onPermission);
		LimeGeolocation.requestPermission();
		#end
	}

	/**
		Used to set the time interval for updates, in milliseconds. The update
		interval is only used as a hint to conserve the battery power. The
		actual time between location updates may be greater or lesser than this
		value. Any change in the update interval using this method affects all
		registered update event listeners. The Geolocation class can be used
		without calling the `setRequestedUpdateInterval()` method. In this case,
		the platform will return updates based on its default interval.

		Note: First-generation iPhones, which do not include a GPS unit,
		dispatch `update` events only occasionally. On these devices, a
		Geolocation object initially dispatches one or two `update` events. It
		then dispatches `update` events when information changes noticeably.

		@param interval The requested update interval. If `interval` is set to
						0, then the minimum supported update interval is used.
		@throws ArgumentError The specified `interval` is less than zero.
	**/
	public function setRequestedUpdateInterval(interval:Float):Void
	{
		if (interval < 0) throw new ArgumentError("Error #1508: The value specified for argument interval is invalid.", 1508);

		#if (lime >= "8.4.0")
		// An Int cannot hold more
		__interval = Math.isNaN(interval) ? 0 : Std.int(Math.min(interval, 0x7FFFFFFF));
		__updateLocation();
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private static function __getAccuracy(value:String):Null<GeolocationAccuracy>
	{
		return switch (value)
		{
			case "locationAccuracyBestForNavigation": GeolocationAccuracy.BEST_FOR_NAVIGATION;
			case "locationAccuracyBest": GeolocationAccuracy.BEST;
			case "locationAccuracyNearestTenMeters": GeolocationAccuracy.NEAREST_TEN_METERS;
			case "locationAccuracyHundredMeters": GeolocationAccuracy.HUNDRED_METERS;
			case "locationAccuracyKilometer": GeolocationAccuracy.KILOMETER;
			case "locationAccuracyThreeKilometers": GeolocationAccuracy.THREE_KILOMETERS;
			default: null;
		}
	}

	// Watches the location while an object listens for updates, and asks again when what they want has changed
	@:noCompletion private static function __updateLocation():Void
	{
		// Lime counts from the finest accuracy
		var accuracy:Null<Int> = null;
		for (geolocation in __active)
		{
			if (!geolocation.hasEventListener(GeolocationEvent.UPDATE)) continue;
			var value:Int = __getAccuracy(geolocation.__desiredAccuracy);
			if (accuracy == null || value < accuracy) accuracy = value;
		}

		if (accuracy == null)
		{
			if (__startedAccuracy == null) return;
			__startedAccuracy = null;
			LimeGeolocation.stop();
		}
		else if (isSupported && (__startedAccuracy != accuracy || __startedInterval != __interval))
		{
			__startedAccuracy = accuracy;
			__startedInterval = __interval;
			LimeGeolocation.start({accuracy: accuracy, interval: __interval});
		}
	}

	@:noCompletion private function __updateActive():Void
	{
		var active = hasEventListener(GeolocationEvent.UPDATE) || hasEventListener(StatusEvent.STATUS);

		if (active && __active.indexOf(this) == -1)
		{
			if (__active.length == 0)
			{
				__lastMuted = __isMuted();
				LimeGeolocation.onError.add(geolocation_onError);
				LimeGeolocation.onPermission.add(geolocation_onPermission);
				LimeGeolocation.onUpdate.add(geolocation_onUpdate);
			}
			__active.push(this);
		}
		else if (!active && __active.remove(this) && __active.length == 0)
		{
			LimeGeolocation.onError.remove(geolocation_onError);
			LimeGeolocation.onPermission.remove(geolocation_onPermission);
			LimeGeolocation.onUpdate.remove(geolocation_onUpdate);
		}

		__updateLocation();
	}

	@:noCompletion private static function __updateMuted():Void
	{
		var muted = __isMuted();
		if (muted == __lastMuted) return;
		__lastMuted = muted;

		for (geolocation in __active.copy())
		{
			geolocation.dispatchEvent(new StatusEvent(StatusEvent.STATUS, false, false, muted ? "Geolocation.Muted" : "Geolocation.Unmuted", "status"));
		}
	}

	// Event Handlers
	@:noCompletion private static function geolocation_onError(error:GeolocationError, _):Void
	{
		if (error != PERMISSION_DENIED) return;

		// Lime has ended the watch, which begins again when the user allows the location after all
		__startedAccuracy = null;
		__updateMuted();
	}

	@:noCompletion private static function geolocation_onPermission(_):Void
	{
		if (permissionStatus == PermissionStatus.GRANTED) __updateLocation();
		__updateMuted();
	}

	@:noCompletion private static function geolocation_onUpdate(position:GeolocationPosition):Void
	{
		// Lime gives the time of day, Flash the time since the application began
		var timestamp = Lib.getTimer();

		for (geolocation in __active.copy())
		{
			geolocation.dispatchEvent(new GeolocationEvent(GeolocationEvent.UPDATE, false, false, position.latitude, position.longitude, position.altitude,
				position.horizontalAccuracy, position.verticalAccuracy, position.speed, position.heading, timestamp));
		}
	}
	#end

	@:noCompletion private static function __isMuted():Bool
	{
		return !isSupported || permissionStatus != PermissionStatus.GRANTED;
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return LimeGeolocation.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		#if (lime >= "8.4.0")
		if (isSupported)
		{
			return switch (LimeGeolocation.permissionStatus)
			{
				case GRANTED: PermissionStatus.GRANTED;
				case DENIED: PermissionStatus.DENIED;
				default: PermissionStatus.UNKNOWN;
			}
		}
		#end
		return PermissionStatus.GRANTED;
	}

	@:noCompletion private function get_desiredAccuracy():String
	{
		return __desiredAccuracy;
	}

	@:noCompletion private function set_desiredAccuracy(value:String):String
	{
		#if (lime >= "8.4.0")
		if (isSupported && value != null && __getAccuracy(value) != null)
		{
			__desiredAccuracy = value;
			__updateLocation();
		}
		#end
		return __desiredAccuracy;
	}

	@:noCompletion private function get_muted():Bool
	{
		return __isMuted();
	}
}
#else
#if air
typedef Geolocation = flash.sensors.Geolocation;
#end
#end

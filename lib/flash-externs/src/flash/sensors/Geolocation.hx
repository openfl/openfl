package flash.sensors;

#if flash
#if air
import flash.events.EventDispatcher;
import flash.permissions.PermissionStatus;

@:final extern class Geolocation extends EventDispatcher
{
	public static var LOCATION_ACCURACY_BEST(default, never):String;
	public static var LOCATION_ACCURACY_BEST_FOR_NAVIGATION(default, never):String;
	public static var LOCATION_ACCURACY_HUNDRED_METERS(default, never):String;
	public static var LOCATION_ACCURACY_KILOMETER(default, never):String;
	public static var LOCATION_ACCURACY_NEAREST_TEN_METERS(default, never):String;
	public static var LOCATION_ACCURACY_THREE_KILOMETERS(default, never):String;

	#if (haxe_ver < 4.3)
	public static var isSupported(default, never):Bool;
	public static var permissionStatus(default, never):PermissionStatus;
	public var desiredAccuracy:String;
	public var locationAlwaysUsePermission:Bool;
	public var muted(default, never):Bool;
	public var pausesLocationUpdatesAutomatically:Bool;
	#else
	@:flash.property static var isSupported(get, never):Bool;
	@:flash.property static var permissionStatus(get, never):PermissionStatus;
	@:flash.property var desiredAccuracy(get, set):String;
	@:flash.property var locationAlwaysUsePermission(get, set):Bool;
	@:flash.property var muted(get, never):Bool;
	@:flash.property var pausesLocationUpdatesAutomatically(get, set):Bool;
	#end

	public function new():Void;
	public function requestPermission():Void;
	public function setRequestedUpdateInterval(interval:Float):Void;

	#if (haxe_ver >= 4.3)
	private static function get_isSupported():Bool;
	private static function get_permissionStatus():PermissionStatus;
	private function get_desiredAccuracy():String;
	private function get_locationAlwaysUsePermission():Bool;
	private function get_muted():Bool;
	private function get_pausesLocationUpdatesAutomatically():Bool;
	private function set_desiredAccuracy(value:String):String;
	private function set_locationAlwaysUsePermission(value:Bool):Bool;
	private function set_pausesLocationUpdatesAutomatically(value:Bool):Bool;
	#end
}
#end
#else
typedef Geolocation = openfl.sensors.Geolocation;
#end

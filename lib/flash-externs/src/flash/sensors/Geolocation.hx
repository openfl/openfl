package flash.sensors;

#if flash
import flash.events.EventDispatcher;

@:require(flash10_1) #if air @:final #end extern class Geolocation extends EventDispatcher
{
	#if air
	public static var LOCATION_ACCURACY_BEST(default, never):String;
	public static var LOCATION_ACCURACY_BEST_FOR_NAVIGATION(default, never):String;
	public static var LOCATION_ACCURACY_HUNDRED_METERS(default, never):String;
	public static var LOCATION_ACCURACY_KILOMETER(default, never):String;
	public static var LOCATION_ACCURACY_NEAREST_TEN_METERS(default, never):String;
	public static var LOCATION_ACCURACY_THREE_KILOMETERS(default, never):String;
	#end

	#if (haxe_ver < 4.3)
	public static var isSupported(default, never):Bool;
	public var muted(default, never):Bool;
	#if air
	public static var permissionStatus(default, never):String;
	public var desiredAccuracy:String;
	public var locationAlwaysUsePermission:Bool;
	public var pausesLocationUpdatesAutomatically:Bool;
	#end
	#else
	@:flash.property static var isSupported(get, never):Bool;
	@:flash.property var muted(get, never):Bool;
	#if air
	@:flash.property static var permissionStatus(get, never):String;
	@:flash.property var desiredAccuracy(get, set):String;
	@:flash.property var locationAlwaysUsePermission(get, set):Bool;
	@:flash.property var pausesLocationUpdatesAutomatically(get, set):Bool;
	#end
	#end

	public function new():Void;
	public function setRequestedUpdateInterval(interval:Float):Void;
	#if air
	public function requestPermission():Void;
	#end

	#if (haxe_ver >= 4.3)
	private static function get_isSupported():Bool;
	private function get_muted():Bool;
	#if air
	private static function get_permissionStatus():String;
	private function get_desiredAccuracy():String;
	private function get_locationAlwaysUsePermission():Bool;
	private function get_pausesLocationUpdatesAutomatically():Bool;
	private function set_desiredAccuracy(value:String):String;
	private function set_locationAlwaysUsePermission(value:Bool):Bool;
	private function set_pausesLocationUpdatesAutomatically(value:Bool):Bool;
	#end
	#end
}
#else
typedef Geolocation = openfl.sensors.Geolocation;
#end

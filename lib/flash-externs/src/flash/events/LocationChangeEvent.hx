package flash.events;

#if flash
#if air
import openfl.events.EventType;

extern class LocationChangeEvent extends Event
{
	public static var LOCATION_CHANGE(default, never):EventType<LocationChangeEvent>;
	public static var LOCATION_CHANGING(default, never):EventType<LocationChangeEvent>;

	#if (haxe_ver < 4.3)
	public var location:String;
	#else
	@:flash.property var location(get, set):String;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, location:String = null);
	public override function clone():LocationChangeEvent;

	#if (haxe_ver >= 4.3)
	private function get_location():String;
	private function set_location(value:String):String;
	#end
}
#end
#else
typedef LocationChangeEvent = openfl.events.LocationChangeEvent;
#end

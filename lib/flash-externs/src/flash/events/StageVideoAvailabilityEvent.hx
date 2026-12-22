package flash.events;

#if flash
import openfl.events.EventType;

extern class StageVideoAvailabilityEvent extends Event
{
	public static var STAGE_VIDEO_AVAILABILITY(default, never):EventType<StageVideoAvailabilityEvent>;

	#if (haxe_ver < 4.3)
	public var availability(default, never):String;
	public var driver(default, never):String;
	public var reason(default, never):String;
	#else
	final driver:String;
	final reason:String;
	@:flash.property var availability(get, never):String;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, availability:String = null);
	public override function clone():StageVideoAvailabilityEvent;

	#if (haxe_ver >= 4.3)
	private function get_availability():String;
	#end
}
#else
typedef StageVideoAvailabilityEvent = openfl.events.StageVideoAvailabilityEvent;
#end

package flash.events;

#if flash
import openfl.events.EventType;

@:require(flash11_2) extern class ThrottleEvent extends Event
{
	public static var THROTTLE(default, never):EventType<ThrottleEvent>;

	#if (haxe_ver < 4.3)
	public var state(default, never):ThrottleType;
	public var targetFrameRate(default, never):Float;
	#else
	@:flash.property var state(get, never):ThrottleType;
	@:flash.property var targetFrameRate(get, never):Float;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, state:ThrottleType = null, targetFrameRate:Float = 0);
	public override function clone():ThrottleEvent;

	#if (haxe_ver >= 4.3)
	private function get_state():ThrottleType;
	private function get_targetFrameRate():Float;
	#end
}
#else
typedef ThrottleEvent = openfl.events.ThrottleEvent;
#end

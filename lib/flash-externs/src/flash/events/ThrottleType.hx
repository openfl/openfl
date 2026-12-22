package flash.events;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ThrottleType(String) from String to String
{
	public var PAUSE = "pause";
	public var RESUME = "resume";
	public var THROTTLE = "throttle";
}
#else
typedef ThrottleType = openfl.events.ThrottleType;
#end

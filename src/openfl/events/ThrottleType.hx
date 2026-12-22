package openfl.events;

#if !flash
/**
	The ThrottleType class provides the values of the `state` property of the
	ThrottleEvent class.

	@see `openfl.events.ThrottleEvent`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract ThrottleType(String) from String to String
{
	/**
		Specifies that the application is paused: no frames are shown.
	**/
	public var PAUSE = "pause";

	/**
		Specifies that the application runs again at its own frame rate, after
		it was throttled or paused.
	**/
	public var RESUME = "resume";

	/**
		Specifies that the application runs at a lower frame rate than its own.
	**/
	public var THROTTLE = "throttle";
}
#else
typedef ThrottleType = flash.events.ThrottleType;
#end

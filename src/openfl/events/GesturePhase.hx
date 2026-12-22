package openfl.events;

#if !flash
/**
	The GesturePhase class provides the values of the `phase` property of the
	GestureEvent, TransformGestureEvent and PressAndTapGestureEvent classes. Use
	them to follow the beginning, progress and end of a gesture, or to
	recognize one that is over in a single event.

	@see `openfl.events.GestureEvent`
	@see `openfl.events.TransformGestureEvent`
	@see `openfl.events.PressAndTapGestureEvent`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract GesturePhase(String) from String to String
{
	/**
		The whole of a gesture that is dispatched as a single event, such as a
		swipe or a two-finger tap.
	**/
	public var ALL = "all";

	/**
		The beginning of a gesture, such as when two fingers start to move apart.
	**/
	public var BEGIN = "begin";

	/**
		The end of a gesture, such as when a finger is lifted.
	**/
	public var END = "end";

	/**
		The progress of a gesture, such as when the fingers move on.
	**/
	public var UPDATE = "update";
}
#else
typedef GesturePhase = flash.events.GesturePhase;
#end

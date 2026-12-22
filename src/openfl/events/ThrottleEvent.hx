package openfl.events;

#if !flash
/**
	A ThrottleEvent object is dispatched by the Stage when the frame rate of
	the application is throttled, paused, or resumed, such as when its browser
	tab is hidden or shown again. It is a broadcast event: every display object
	that listens for it receives it, whether or not it is on the display list.

	_OpenFL target support:_ OpenFL does not throttle an application, so it
	does not dispatch this event. `Stage.frameRate` in a hidden browser tab or
	window is up to the browser and the operating system. Listen for
	`Event.DEACTIVATE` and `Event.ACTIVATE` to learn when an application stops
	and starts being the active one.

	@see `openfl.events.ThrottleType`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ThrottleEvent extends Event
{
	/**
		Defines the value of the `type` property of a `throttle` event object.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `state` | What happened to the frame rate; a ThrottleType value. |
		| `target` | The display object with a listener registered for the event. |
		| `targetFrameRate` | The frame rate the application now has, in frames per second. |
	**/
	public static inline var THROTTLE:EventType<ThrottleEvent> = "throttle";

	/**
		What happened to the frame rate of the application: a value of the
		ThrottleType class.
	**/
	public var state(default, null):ThrottleType;

	/**
		The frame rate, in frames per second, that the application has after
		the event.
	**/
	public var targetFrameRate(default, null):Float;

	/**
		Creates an Event object that contains information about throttle events.
		Event objects are passed as parameters to event listeners.

		@param type            The type of the event. There is only one type of
							   throttle event: `ThrottleEvent.THROTTLE`.
		@param bubbles         Determines whether the Event object participates
							   in the bubbling stage of the event flow.
		@param cancelable      Determines whether the Event object can be
							   canceled.
		@param state           What happened to the frame rate: a ThrottleType
							   value.
		@param targetFrameRate The frame rate the application now has.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, state:ThrottleType = null, targetFrameRate:Float = 0)
	{
		super(type, bubbles, cancelable);

		this.state = state;
		this.targetFrameRate = targetFrameRate;
	}

	public override function clone():ThrottleEvent
	{
		var event = new ThrottleEvent(type, bubbles, cancelable, state, targetFrameRate);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("ThrottleEvent", ["type", "bubbles", "cancelable", "eventPhase", "state", "targetFrameRate"]);
	}
}
#else
typedef ThrottleEvent = flash.events.ThrottleEvent;
#end

package openfl.events;

#if !flash
/**
	The stage dispatches a StageVideoAvailabilityEvent object when it is known
	whether `Stage.stageVideos` has StageVideo objects to use, and when that
	changes. A listener that is added later is called too, on its own.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StageVideoAvailabilityEvent extends Event
{
	/**
		The `StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY` constant defines
		the value of the `type` property of a `stageVideoAvailability` event object.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `availability` | Whether there are StageVideo objects. |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the event object with an event listener. |
		| `driver` | What draws the stage. |
		| `reason` | Why there are none. |
		| `target` | The Stage object. |
	**/
	public static inline var STAGE_VIDEO_AVAILABILITY:EventType<StageVideoAvailabilityEvent> = "stageVideoAvailability";

	/**
		Whether there are StageVideo objects, one of the values of the
		StageVideoAvailability class.
	**/
	public var availability(default, null):String;

	/**
		What draws the stage, or `null` when it is not known.
	**/
	public var driver(default, null):String;

	/**
		Why there are no StageVideo objects, one of the values of the
		StageVideoAvailabilityReason class.
	**/
	public var reason(default, null):String;

	/**
		Creates an event object with information about whether StageVideo objects can be used.

		@param type       The type of the event.
		@param bubbles    Whether the event goes up the display list.
		@param cancelable Whether the default behavior can be prevented.
		@param availability Whether there are StageVideo objects.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, availability:String = null)
	{
		super(type, bubbles, cancelable);
		this.availability = availability;
	}

	public override function clone():StageVideoAvailabilityEvent
	{
		var event = new StageVideoAvailabilityEvent(type, bubbles, cancelable, availability);
		event.driver = driver;
		event.reason = reason;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		availability = null;
		driver = null;
		reason = null;
	}
}
#else
typedef StageVideoAvailabilityEvent = flash.events.StageVideoAvailabilityEvent;
#end

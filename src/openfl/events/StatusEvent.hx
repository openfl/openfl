package openfl.events;

#if !flash
/**
	An object dispatches a StatusEvent object when a device, such as a camera
	or microphone, or an object such as a LocalConnection object reports its
	status. There is only one type of status event: `StatusEvent.STATUS`.

	@see `openfl.net.LocalConnection`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StatusEvent extends Event
{
	/**
		The `StatusEvent.STATUS` constant defines the value of the `type`
		property of a `status` event object.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `code` | A description of the object's status. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `level` | The category of the message, such as `"status"`, `"warning"` or `"error"`. |
		| `target` | The object reporting its status. |
	**/
	public static inline var STATUS:EventType<StatusEvent> = "status";

	/**
		A description of the object's status. It is `null` for a
		LocalConnection object, which says all it has to say in `level`.
	**/
	public var code:String;

	/**
		The category of the message, such as `"status"`, `"warning"` or
		`"error"`.
	**/
	public var level:String;

	/**
		Creates an Event object that contains information about status events.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one type of
						  status event: `StatusEvent.STATUS`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param code       A description of the object's status.
		@param level      The category of the message, such as `"status"`,
						  `"warning"` or `"error"`.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, code:String = "", level:String = "")
	{
		super(type, bubbles, cancelable);

		this.code = code;
		this.level = level;
	}

	public override function clone():StatusEvent
	{
		var event = new StatusEvent(type, bubbles, cancelable);
		// Given to the constructor, null would become the default
		event.code = code;
		event.level = level;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("StatusEvent", ["type", "bubbles", "cancelable", "eventPhase", "code", "level"]);
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		code = "";
		level = "";
	}
}
#else
typedef StatusEvent = flash.events.StatusEvent;
#end

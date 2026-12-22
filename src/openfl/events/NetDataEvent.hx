package openfl.events;

#if !flash
/**
	A NetStream object dispatches a NetDataEvent object when it meets a data
	message in the stream it plays, such as its metadata or a cue point.

	_OpenFL target support:_ NetStream calls the methods of its `client` for
	these messages, and does not dispatch this event.

	@see `openfl.net.NetStream`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NetDataEvent extends Event
{
	/**
		Defines the value of the `type` property of a `mediaTypeData` event
		object, which is dispatched when a data message is met by playback.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `info` | An object that describes the message. |
		| `target` | The NetStream object that plays the stream. |
		| `timestamp` | The time of the message in the stream. |
	**/
	public static inline var MEDIA_TYPE_DATA:EventType<NetDataEvent> = "mediaTypeData";

	/**
		An object that describes the message. Its `handler` property is the name
		of the message, such as `"onMetaData"` or `"onCuePoint"`, and its `args`
		property an array of what the message holds.
	**/
	public var info(default, null):Dynamic;

	/**
		The time of the message in the stream, in milliseconds.
	**/
	public var timestamp(default, null):Float;

	/**
		Creates an Event object that contains information about a data message.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one type of net
						  data event: `NetDataEvent.MEDIA_TYPE_DATA`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param timestamp  The time of the message in the stream.
		@param info       An object that describes the message.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, timestamp:Float = 0, info:Dynamic = null)
	{
		super(type, bubbles, cancelable);

		this.timestamp = timestamp;
		this.info = info;
	}

	public override function clone():NetDataEvent
	{
		var event = new NetDataEvent(type, bubbles, cancelable, timestamp, info);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("NetDataEvent", ["type", "bubbles", "cancelable", "eventPhase", "timestamp"]);
	}
}
#else
typedef NetDataEvent = flash.events.NetDataEvent;
#end

package openfl.events;

#if !flash
import openfl.net.NetStream;

/**
	A NetMonitor object dispatches a NetMonitorEvent object when the
	application creates a NetStream object.

	@see `openfl.net.NetMonitor`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NetMonitorEvent extends Event
{
	/**
		The `NetMonitorEvent.NET_STREAM_CREATE` constant defines the value of the
		`type` property of a `netStreamCreate` event object.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the event object with an event listener. |
		| `netStream` | The NetStream object that was created. |
		| `target` | The NetMonitor object. |
	**/
	public static inline var NET_STREAM_CREATE:EventType<NetMonitorEvent> = "netStreamCreate";

	/**
		The NetStream object that was created.
	**/
	public var netStream(default, null):NetStream;

	/**
		Creates an event object that tells of a new NetStream object.

		@param type       The type of the event.
		@param bubbles    Whether the event goes up the display list.
		@param cancelable Whether the default behavior can be prevented.
		@param netStream  The NetStream object that was created.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, netStream:NetStream = null)
	{
		super(type, bubbles, cancelable);
		this.netStream = netStream;
	}

	public override function clone():NetMonitorEvent
	{
		var event = new NetMonitorEvent(type, bubbles, cancelable, netStream);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("NetMonitorEvent", ["type", "bubbles", "cancelable", "eventPhase", "netStream"]);
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		netStream = null;
	}
}
#else
typedef NetMonitorEvent = flash.events.NetMonitorEvent;
#end

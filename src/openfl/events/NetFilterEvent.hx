package openfl.events;

#if !flash
import openfl.utils.ByteArray;

/**
	A NetFilterEvent object holds the header and the data of a message that a
	filter may read or change. The Flash runtimes have this class, but do not
	document it, and OpenFL does not dispatch such an event.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NetFilterEvent extends Event
{
	/**
		The data of the message.
	**/
	public var data:ByteArray;

	/**
		The header of the message.
	**/
	public var header:ByteArray;

	/**
		Creates an Event object that contains the header and the data of a
		message. Event objects are passed as parameters to event listeners.

		@param type       The type of the event.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param header     The header of the message.
		@param data       The data of the message.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, header:ByteArray = null, data:ByteArray = null)
	{
		super(type, bubbles, cancelable);

		this.header = header;
		this.data = data;
	}

	public override function clone():NetFilterEvent
	{
		var event = new NetFilterEvent(type, bubbles, cancelable, header, data);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		// The Flash runtimes give the class this name here
		return __formatToString("NetTransformEvent", ["type", "bubbles", "cancelable", "eventPhase", "header", "data"]);
	}
}
#else
typedef NetFilterEvent = flash.events.NetFilterEvent;
#end

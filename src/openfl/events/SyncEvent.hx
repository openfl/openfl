package openfl.events;

#if !flash
/**
	A remote SharedObject dispatches a SyncEvent object when the server has
	updated it. There is only one type of sync event: `SyncEvent.SYNC`.

	_OpenFL target support:_ OpenFL has local shared objects only, so it does
	not dispatch this event itself.

	@see `openfl.net.SharedObject`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SyncEvent extends Event
{
	/**
		Defines the value of the `type` property of a `sync` event object.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `changeList` | An array with an object for each member of the shared object that changed. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `target` | The SharedObject instance that has been updated by the server. |
	**/
	public static inline var SYNC:EventType<SyncEvent> = "sync";

	/**
		An array of objects, each of which says what became of one member of the
		remote shared object. An object has the properties `code`, `name`, and
		`oldValue`.

		After the client connects for the first time, there may be one object
		whose `code` is `"clear"`: the client starts anew, and every object after
		it is a member the server has. The other codes are:

		| `code` | Meaning |
		| --- | --- |
		| `"change"` | Another client, or the server, changed the member `name`. |
		| `"delete"` | Another client, or the server, deleted the member `name`. |
		| `"success"` | The server took the change this client made to `name`. |
		| `"reject"` | The server refused the change this client made to `name`, and another client's value is there instead. |
	**/
	public var changeList:Array<Dynamic>;

	/**
		Creates an Event object that contains information about sync events.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one type of sync
						  event: `SyncEvent.SYNC`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param changeList An array of objects that say what changed.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, changeList:Array<Dynamic> = null)
	{
		super(type, bubbles, cancelable);

		this.changeList = changeList;
	}

	public override function clone():SyncEvent
	{
		var event = new SyncEvent(type, bubbles, cancelable, changeList);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("SyncEvent", ["type", "bubbles", "cancelable", "eventPhase", "changeList"]);
	}
}
#else
typedef SyncEvent = flash.events.SyncEvent;
#end

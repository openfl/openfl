package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.errors.SQLError;

/**
	A SQLConnection or SQLStatement object dispatches a SQLErrorEvent object when
	an operation on a connection opened by `SQLConnection.openAsync()` failed. An
	operation that was given a Responder object calls its `status` function
	instead, and one on a connection opened by `SQLConnection.open()` throws the
	error.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLErrorEvent extends ErrorEvent
{
	/**
		The `SQLErrorEvent.ERROR` constant defines the value of the `type`
		property of an event object that is dispatched when an operation of a
		SQLConnection or SQLStatement object failed.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `error` | A SQLError object that says what went wrong. |
		| `target` | The SQLConnection or SQLStatement object whose operation failed. |
	**/
	public static inline var ERROR:EventType<SQLErrorEvent> = "error";

	/**
		What went wrong. The event's `errorID` and `text` properties hold the
		error's `errorID` and `message`.
	**/
	public var error(default, null):SQLError;

	/**
		Creates a SQLErrorEvent object to pass as a parameter to event
		listeners.

		@param type       The type of the event. Event listeners can access this
						  information through the inherited `type` property.
		@param bubbles    Determines whether the Event object bubbles. Event
						  listeners can access this information through the
						  inherited `bubbles` property.
		@param cancelable Determines whether the Event object can be canceled.
						  Event listeners can access this information through the
						  inherited `cancelable` property.
		@param error      A SQLError object that says what went wrong.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, error:SQLError = null)
	{
		super(type, bubbles, cancelable);

		this.error = error;
		if (error != null)
		{
			errorID = error.errorID;
			// Given to the constructor, null would become the default
			text = error.message;
		}
	}

	public override function clone():SQLErrorEvent
	{
		var event = new SQLErrorEvent(type, bubbles, cancelable, error);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("SQLErrorEvent", ["type", "bubbles", "cancelable", "error"]);
	}
}
#else
#if air
typedef SQLErrorEvent = flash.events.SQLErrorEvent;
#end
#end

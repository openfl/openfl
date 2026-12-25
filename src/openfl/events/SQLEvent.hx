package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLConnection or SQLStatement object dispatches a SQLEvent object when one
	of its operations succeeded. With a connection opened by
	`SQLConnection.openAsync()` this is how an application learns of it. An
	operation that was given a Responder object calls its `result` function
	instead.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLEvent extends Event
{
	/**
		The `SQLEvent.ANALYZE` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.analyze()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var ANALYZE:EventType<SQLEvent> = "analyze";

	/**
		The `SQLEvent.ATTACH` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.attach()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var ATTACH:EventType<SQLEvent> = "attach";

	/**
		The `SQLEvent.BEGIN` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.begin()` opened a transaction.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var BEGIN:EventType<SQLEvent> = "begin";

	/**
		The `SQLEvent.CANCEL` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.cancel()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var CANCEL:EventType<SQLEvent> = "cancel";

	/**
		The `SQLEvent.CLOSE` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.close()` closed the connection.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var CLOSE:EventType<SQLEvent> = "close";

	/**
		The `SQLEvent.COMMIT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.commit()` ended a transaction.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var COMMIT:EventType<SQLEvent> = "commit";

	/**
		The `SQLEvent.COMPACT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.compact()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var COMPACT:EventType<SQLEvent> = "compact";

	/**
		The `SQLEvent.DEANALYZE` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.deanalyze()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var DEANALYZE:EventType<SQLEvent> = "deanalyze";

	/**
		The `SQLEvent.DETACH` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.detach()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var DETACH:EventType<SQLEvent> = "detach";

	/**
		The `SQLEvent.OPEN` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.open()` or `SQLConnection.openAsync()`
		opened the database.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var OPEN:EventType<SQLEvent> = "open";

	/**
		The `SQLEvent.REENCRYPT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.reencrypt()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var REENCRYPT:EventType<SQLEvent> = "reencrypt";

	/**
		The `SQLEvent.RELEASE_SAVEPOINT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.releaseSavepoint()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var RELEASE_SAVEPOINT:EventType<SQLEvent> = "releaseSavepoint";

	/**
		The `SQLEvent.RESULT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLStatement.execute()` or `SQLStatement.next()` gave a
		result, which `SQLStatement.getResult()` returns.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLStatement object that carried out the operation. |
	**/
	public static inline var RESULT:EventType<SQLEvent> = "result";

	/**
		The `SQLEvent.ROLLBACK` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.rollback()` ended a transaction.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var ROLLBACK:EventType<SQLEvent> = "rollback";

	/**
		The `SQLEvent.ROLLBACK_TO_SAVEPOINT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.rollbackToSavepoint()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var ROLLBACK_TO_SAVEPOINT:EventType<SQLEvent> = "rollbackToSavepoint";

	/**
		The `SQLEvent.SCHEMA` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.loadSchema()` succeeded: its result is
		there for `SQLConnection.getSchemaResult()`.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var SCHEMA:EventType<SQLEvent> = "schema";

	/**
		The `SQLEvent.SET_SAVEPOINT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a call of `SQLConnection.setSavepoint()` succeeded.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var SET_SAVEPOINT:EventType<SQLEvent> = "setSavepoint";

	/**
		Creates a SQLEvent object to pass as a parameter to event listeners.

		@param type       The type of the event. Event listeners can access this
						  information through the inherited `type` property.
		@param bubbles    Determines whether the Event object bubbles. Event
						  listeners can access this information through the
						  inherited `bubbles` property.
		@param cancelable Determines whether the Event object can be canceled.
						  Event listeners can access this information through the
						  inherited `cancelable` property.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false)
	{
		super(type, bubbles, cancelable);
	}

	public override function clone():SQLEvent
	{
		var event = new SQLEvent(type, bubbles, cancelable);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}
}
#else
#if air
typedef SQLEvent = flash.events.SQLEvent;
#end
#end

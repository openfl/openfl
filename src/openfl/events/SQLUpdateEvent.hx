package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A SQLConnection object dispatches a SQLUpdateEvent object for each row that a
	SQL statement on the connection adds, changes or removes, a trigger's changes
	included. There is no event for the rows that a `DELETE` statement without a
	`WHERE` clause removes from its table, nor for a row that an `INSERT OR
	REPLACE` statement removes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SQLUpdateEvent extends Event
{
	/**
		The `SQLUpdateEvent.DELETE` constant defines the value of the `type`
		property of an event object that is dispatched when
		a SQL statement removed a row from a table.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `rowID` | The row id of the row. |
		| `table` | The name of the table. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var DELETE:EventType<SQLUpdateEvent> = "delete";

	/**
		The `SQLUpdateEvent.INSERT` constant defines the value of the `type`
		property of an event object that is dispatched when
		a SQL statement added a row to a table.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `rowID` | The row id of the row. |
		| `table` | The name of the table. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var INSERT:EventType<SQLUpdateEvent> = "insert";

	/**
		The `SQLUpdateEvent.UPDATE` constant defines the value of the `type`
		property of an event object that is dispatched when
		a SQL statement changed a row of a table.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `rowID` | The row id of the row. |
		| `table` | The name of the table. |
		| `target` | The SQLConnection object that carried out the operation. |
	**/
	public static inline var UPDATE:EventType<SQLUpdateEvent> = "update";

	/**
		The row id of the row: the value of its table's `INTEGER PRIMARY KEY`
		column, if it has one.
	**/
	public var rowID(default, null):Float;

	/**
		The name of the table whose row was added, changed or removed.
	**/
	public var table(default, null):String;

	/**
		Creates a SQLUpdateEvent object to pass as a parameter to event
		listeners.

		@param type       The type of the event. Event listeners can access this
						  information through the inherited `type` property.
		@param bubbles    Determines whether the Event object bubbles. Event
						  listeners can access this information through the
						  inherited `bubbles` property.
		@param cancelable Determines whether the Event object can be canceled.
						  Event listeners can access this information through the
						  inherited `cancelable` property.
		@param table      The name of the table.
		@param rowID      The row id of the row.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, table:String = null, rowID:Float = 0)
	{
		super(type, bubbles, cancelable);

		this.table = table;
		this.rowID = rowID;
	}

	public override function clone():SQLUpdateEvent
	{
		var event = new SQLUpdateEvent(type, bubbles, cancelable, table, rowID);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}
}
#else
#if air
typedef SQLUpdateEvent = flash.events.SQLUpdateEvent;
#end
#end

package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	A StageWebView object dispatches a LocationChangeEvent object when the page
	it shows is about to give way to another one, and when its location has
	changed.

	There are two types of location change events:

	* `LocationChangeEvent.LOCATION_CHANGING`
	* `LocationChangeEvent.LOCATION_CHANGE`

	@see `openfl.media.StageWebView`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class LocationChangeEvent extends Event
{
	/**
		The `LocationChangeEvent.LOCATION_CHANGE` constant defines the value of
		the `type` property of a `locationChange` event object. It is dispatched
		after the location has changed.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; the location has changed already. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `location` | The location the object is at now. |
		| `target` | The StageWebView object. |
	**/
	public static inline var LOCATION_CHANGE:EventType<LocationChangeEvent> = "locationChange";

	/**
		The `LocationChangeEvent.LOCATION_CHANGING` constant defines the value
		of the `type` property of a `locationChanging` event object. It is
		dispatched before a page goes to another location by itself, as it does
		when the user follows a link. Call `preventDefault()` to stay at the
		page.

		It is not dispatched for a location the application asked for, as with
		`StageWebView.loadURL()`.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `true` |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `location` | The location the page wants to go to. |
		| `target` | The StageWebView object. |
	**/
	public static inline var LOCATION_CHANGING:EventType<LocationChangeEvent> = "locationChanging";

	/**
		The location the object goes to, or has gone to.
	**/
	public var location:String;

	/**
		Creates a LocationChangeEvent object. Event objects are passed as
		parameters to event listeners.

		@param type       The type of the event:
						  `LocationChangeEvent.LOCATION_CHANGING` or
						  `LocationChangeEvent.LOCATION_CHANGE`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param location   The location the object goes to, or has gone to.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, location:String = null)
	{
		super(type, bubbles, cancelable);

		this.location = location;
	}

	public override function clone():LocationChangeEvent
	{
		var event = new LocationChangeEvent(type, bubbles, cancelable, location);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("LocationChangeEvent", ["type", "bubbles", "cancelable", "eventPhase", "location"]);
	}
}
#else
#if air
typedef LocationChangeEvent = flash.events.LocationChangeEvent;
#end
#end

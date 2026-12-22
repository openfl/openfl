package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.media.MediaPromise;

/**
	CameraRoll and CameraUI objects dispatch a MediaEvent object when there is
	a picture or a video.

	@see `openfl.media.CameraRoll`
	@see `openfl.media.CameraUI`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class MediaEvent extends Event
{
	/**
		The `MediaEvent.COMPLETE` constant defines the value of the `type`
		property of a `complete` event object of CameraUI.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `data` | What the user took. |
		| `target` | The CameraUI object. |
	**/
	public static inline var COMPLETE:EventType<MediaEvent> = "complete";

	/**
		The `MediaEvent.SELECT` constant defines the value of the `type`
		property of a `select` event object of CameraRoll.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `data` | What the user chose. |
		| `target` | The CameraRoll object. |
	**/
	public static inline var SELECT:EventType<MediaEvent> = "select";

	/**
		The picture or the video.
	**/
	public var data(default, null):MediaPromise;

	/**
		Creates an Event object that tells of a picture or a video.

		@param type       The type of the event: `MediaEvent.COMPLETE` or
						  `MediaEvent.SELECT`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param data       The picture or the video.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, data:MediaPromise = null)
	{
		super(type, bubbles, cancelable);

		this.data = data;
	}

	public override function clone():MediaEvent
	{
		var event = new MediaEvent(type, bubbles, cancelable, data);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("MediaEvent", ["type", "bubbles", "cancelable", "data"]);
	}
}
#else
#if air
typedef MediaEvent = flash.events.MediaEvent;
#end
#end

package openfl.events;

#if !flash
/**
	A StageVideo object dispatches a StageVideoEvent object when it begins to
	show a video, or when the way changes in which it is decoded.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StageVideoEvent extends Event
{
	/**
		The `StageVideoEvent.RENDER_STATE` constant defines the value of the `type`
		property of a `renderState` event object. The size of the video is known
		when it is dispatched, so this is the time to set
		`StageVideo.viewPort`.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `codecInfo` | The codec of the video. |
		| `colorSpace` | The color space of the video. |
		| `currentTarget` | The object that is actively processing the event object with an event listener. |
		| `status` | How the video is decoded. |
		| `target` | The StageVideo object. |
	**/
	public static inline var RENDER_STATE:EventType<StageVideoEvent> = "renderState";

	/**
		The hardware decodes and shows the video.
	**/
	public static inline var RENDER_STATUS_ACCELERATED:String = "accelerated";

	/**
		Software decodes the video.
	**/
	public static inline var RENDER_STATUS_SOFTWARE:String = "software";

	/**
		The video cannot be shown.
	**/
	public static inline var RENDER_STATUS_UNAVAILABLE:String = "unavailable";

	/**
		The codec of the video, or `null` when it is not known.
	**/
	public var codecInfo(default, null):String;

	/**
		The color space that the video is shown in, one of
		`StageVideo.colorSpaces`.
	**/
	public var colorSpace(default, null):String;

	/**
		How the video is decoded and shown, one of the `RENDER_STATUS` constants.
	**/
	public var status(default, null):String;

	/**
		Creates an event object with information about how a StageVideo object
		shows its video.

		@param type       The type of the event.
		@param bubbles    Whether the event goes up the display list.
		@param cancelable Whether the default behavior can be prevented.
		@param status     How the video is decoded and shown.
		@param colorSpace The color space of the video.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, status:String = null, colorSpace:String = null)
	{
		super(type, bubbles, cancelable);
		this.colorSpace = colorSpace;
		this.status = status;
	}

	public override function clone():StageVideoEvent
	{
		var event = new StageVideoEvent(type, bubbles, cancelable, status, colorSpace);
		event.codecInfo = codecInfo;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		codecInfo = null;
		colorSpace = null;
		status = null;
	}
}
#else
typedef StageVideoEvent = flash.events.StageVideoEvent;
#end

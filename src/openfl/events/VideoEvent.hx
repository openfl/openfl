package openfl.events;

#if !flash
/**
	A Video object dispatches a VideoEvent object when the way changes in
	which its video is decoded, such as from software to hardware.

	_OpenFL target support:_ The platform does not say how it decodes, so
	OpenFL does not dispatch this event.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class VideoEvent extends Event
{
	/**
		The `VideoEvent.RENDER_STATE` constant defines the value of the `type`
		property of a `renderState` event object.

		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `codecInfo` | The codec of the video. |
		| `currentTarget` | The object that is actively processing the event object with an event listener. |
		| `status` | How the video is decoded. |
		| `target` | The Video object. |
	**/
	public static inline var RENDER_STATE:EventType<VideoEvent> = "renderState";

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
		How the video is decoded and shown, one of the `RENDER_STATUS` constants.
	**/
	public var status(default, null):String;

	/**
		Creates an event object with information about how a video is decoded.

		@param type       The type of the event.
		@param bubbles    Whether the event goes up the display list.
		@param cancelable Whether the default behavior can be prevented.
		@param status     How the video is decoded and shown.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, status:String = null)
	{
		super(type, bubbles, cancelable);
		this.status = status;
	}

	public override function clone():VideoEvent
	{
		var event = new VideoEvent(type, bubbles, cancelable, status);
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
		status = null;
	}
}
#else
typedef VideoEvent = flash.events.VideoEvent;
#end

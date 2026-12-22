package openfl.media;

#if !flash
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.events.StageVideoEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.net.NetStream;
import openfl.Vector;

/**
	A StageVideo object shows a video straight on the stage, behind the Stage3D
	objects and behind everything on the display list. It is not a display
	object, so it has no parent, no filters, no blend mode and no rotation, and
	only a rectangle of the stage to be in.

	There is a fixed number of them, in `Stage.stageVideos`, and none can be made.
	Listen for `StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY` on the stage
	to know whether there are any, and use a Video object when there are none:

	```haxe
	stage.addEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, function(event)
	{
		if (event.availability == StageVideoAvailability.AVAILABLE)
		{
			var video = stage.stageVideos[0];
			video.viewPort = new Rectangle(0, 0, 640, 360);
			video.attachNetStream(stream);
		}
	});
	```

	Nothing on the display list may cover the video, so do not draw a background
	over it.

	_OpenFL target support:_ StageVideo needs Lime 8.4 or later on native
	targets. OpenFL draws the same pictures as a Video object does, so a
	StageVideo object is not faster than that one.

	@event renderState Dispatched when what was attached has a picture, and when
					   another video follows.

	@see `openfl.display.Stage.stageVideos`
	@see `openfl.net.NetStream`
	@see `openfl.media.Video`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.Stage)
@:access(openfl.media.Video)
@:access(openfl.net.NetStream)
class StageVideo extends EventDispatcher
{
	/**
		The names of the color spaces that a video may have and still be shown in
		the right colors. The platforms turn the colors of a video into those of
		the screen themselves, for both `"BT.601"` and `"BT.709"`.
	**/
	public var colorSpaces(default, null):Vector<String>;

	/**
		Which StageVideo object is in front of another: one with a higher depth
		covers one with a lower depth. Those of the same depth are in the order
		of `Stage.stageVideos`. The default value is 0.
	**/
	public var depth(get, set):Int;

	/**
		Which part of the video is shown when `zoom` makes it larger than
		`viewPort`. The middle of the video is at (0,0), which is the default
		value. An `x` of -1 shows the left end and 1 the right end, and a `y` of -1
		the upper end and 1 the lower end.

		@throws RangeError `x` or `y` is not from -1 to 1.
		@throws TypeError  The value is `null`.
	**/
	public var pan(get, set):Point;

	/**
		The height of the video in pixels, or 0 when there is no picture yet.
	**/
	public var videoHeight(default, null):Int = 0;

	/**
		The width of the video in pixels, or 0 when there is no picture yet.
	**/
	public var videoWidth(default, null):Int = 0;

	/**
		Where on the stage the video is. The video is stretched to the size of the
		rectangle, so give it the proportions of the video, which are known when
		`renderState` is dispatched. The rectangle is empty at first, and the video
		is not visible until it has a size.

		@throws RangeError `x` or `y` is not from -8192 to 8191, or `width` or
						   `height` is not from 0 to 8191.
		@throws TypeError  The value is `null`.
	**/
	public var viewPort(get, set):Rectangle;

	/**
		How many times larger than `viewPort` the video is, in each direction. What
		is outside of `viewPort` is not visible. The default value is (1,1), which
		shows all of the video.

		@throws RangeError `x` or `y` is not from 1 to 16.
		@throws TypeError  The value is `null`.
	**/
	public var zoom(get, set):Point;

	@:noCompletion private var __depth:Int = 0;

	// The place on the stage, which cuts off what is outside
	@:noCompletion private var __frame:Sprite;

	// The place in the list, which decides between two of the same depth
	@:noCompletion private var __index:Int;
	@:noCompletion private var __isAttached:Bool = false;

	// Whether no renderState event was about the video yet
	@:noCompletion private var __isNew:Bool = false;
	@:noCompletion private var __pan:Point = new Point();
	@:noCompletion private var __stage:Stage;
	@:noCompletion private var __video:Video;
	@:noCompletion private var __viewPort:Rectangle = new Rectangle();
	@:noCompletion private var __zoom:Point = new Point(1, 1);

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(StageVideo.prototype, {
			"depth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_depth (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_depth (v); }")
			},
			"pan": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_pan (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_pan (v); }")
			},
			"viewPort": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_viewPort (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_viewPort (v); }")
			},
			"zoom": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_zoom (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_zoom (v); }")
			}
		});
	}
	#end

	@:noCompletion private function new(stage:Stage, index:Int)
	{
		super();

		__stage = stage;
		__index = index;
		colorSpaces = Vector.ofArray(["BT.601", "BT.709"]);
	}

	/**
		Shows the pictures of a camera instead of what was shown before.

		@param theCamera The camera, or `null` to show nothing.
	**/
	public function attachCamera(theCamera:Camera):Void
	{
		__detach();
		if (theCamera == null) return;

		__show();
		__video.attachCamera(theCamera);
		__begin();
	}

	/**
		Shows the video of a stream instead of what was shown before. A stream is
		shown in one place only: another StageVideo object or Video object that it
		was attached to loses it, and this one loses it when it is attached to
		another.

		@param netStream The stream, or `null` to show nothing.
	**/
	public function attachNetStream(netStream:NetStream):Void
	{
		if (netStream != null && netStream.__stageVideo == this) return;

		__detach();
		if (netStream == null) return;

		if (netStream.__stageVideo != null) netStream.__stageVideo.__detach();
		if (netStream.__videoObject != null) __remove(netStream.__videoObject);

		__show();
		__video.attachNetStream(netStream);
		netStream.__stageVideo = this;
		__begin();
	}

	@:noCompletion private function __begin():Void
	{
		__isNew = true;
		videoWidth = __video.videoWidth;
		videoHeight = __video.videoHeight;
	}

	@:noCompletion private function __detach():Void
	{
		if (!__isAttached) return;

		if (__video.__stream != null) __video.__stream.__stageVideo = null;
		__remove(__video);
		__isAttached = false;
		__stage.__getStageVideoLayer().remove(this);
		videoWidth = 0;
		videoHeight = 0;
	}

	// Takes away what a Video object shows, and its last picture, which it would keep otherwise
	@:noCompletion private function __remove(video:Video):Void
	{
		video.clear();
		video.attachNetStream(null);
	}

	@:noCompletion private function __show():Void
	{
		if (__video == null)
		{
			__video = new Video();
			__video.smoothing = true;
			__frame = new Sprite();
			__frame.addChild(__video);
			__updateFrame();
		}

		__isAttached = true;
		__stage.__getStageVideoLayer().add(this);
	}

	// Called once a frame while something is attached
	@:noCompletion private function __update():Void
	{
		var width = __video.videoWidth;
		var height = __video.videoHeight;

		if (width == 0 || height == 0)
		{
			// The size stays when a stream closes, and what it plays next is another video
			__isNew = true;
		}
		else if (__isNew || width != videoWidth || height != videoHeight)
		{
			__isNew = false;
			videoWidth = width;
			videoHeight = height;

			// The platforms do not say what they decode with, nor from which color space
			dispatchEvent(new StageVideoEvent(StageVideoEvent.RENDER_STATE, false, false, VideoStatus.SOFTWARE));
		}
	}

	@:noCompletion private function __updateFrame():Void
	{
		if (__video == null) return;

		var width = __viewPort.width * __zoom.x;
		var height = __viewPort.height * __zoom.y;
		__frame.x = __viewPort.x;
		__frame.y = __viewPort.y;
		__frame.scrollRect = new Rectangle(0, 0, __viewPort.width, __viewPort.height);
		__video.x = (__viewPort.width - width) * (__pan.x + 1) / 2;
		__video.y = (__viewPort.height - height) * (__pan.y + 1) / 2;
		__video.scaleX = width / __video.__width;
		__video.scaleY = height / __video.__height;
	}

	// Throws the errors of values that are no numbers or outside of the limits
	@:noCompletion private static function __checkRange(x:Float, y:Float, min:Float, max:Float):Void
	{
		if (!Math.isFinite(x) || !Math.isFinite(y)) throw new RangeError("Error #2004: One of the parameters is invalid.", 2004);
		if (x < min || x > max || y < min || y > max) throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
	}

	// Get & Set Methods
	@:noCompletion private function get_depth():Int
	{
		return __depth;
	}

	@:noCompletion private function set_depth(value:Int):Int
	{
		__depth = value;
		if (__isAttached) __stage.__getStageVideoLayer().sort();
		return value;
	}

	@:noCompletion private function get_pan():Point
	{
		return __pan.clone();
	}

	@:noCompletion private function set_pan(value:Point):Point
	{
		if (value == null) throw new TypeError("Error #2007: Parameter pan must be non-null.", 2007);
		__checkRange(value.x, value.y, -1, 1);

		__pan = value.clone();
		__updateFrame();
		return value;
	}

	@:noCompletion private function get_viewPort():Rectangle
	{
		return __viewPort.clone();
	}

	@:noCompletion private function set_viewPort(value:Rectangle):Rectangle
	{
		if (value == null) throw new TypeError("Error #2007: Parameter rect must be non-null.", 2007);
		if (value.width < 0 || value.height < 0) throw new RangeError("Error #2004: One of the parameters is invalid.", 2004);
		__checkRange(value.x, value.y, -8192, 8191);
		__checkRange(value.width, value.height, 0, 8191);

		__viewPort = value.clone();
		__updateFrame();
		return value;
	}

	@:noCompletion private function get_zoom():Point
	{
		return __zoom.clone();
	}

	@:noCompletion private function set_zoom(value:Point):Point
	{
		if (value == null) throw new TypeError("Error #2007: Parameter zoom must be non-null.", 2007);
		__checkRange(value.x, value.y, 1, 16);

		__zoom = value.clone();
		__updateFrame();
		return value;
	}
}
#else
typedef StageVideo = flash.media.StageVideo;
#end

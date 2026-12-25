package openfl.media;

#if !flash
import openfl.display.BitmapData;
import openfl.errors.TypeError;
import openfl.events.ActivityEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.PermissionEvent;
import openfl.events.StatusEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.media._internal.VideoPicture;
import openfl.permissions.PermissionStatus;
import openfl.utils.ByteArray;
import openfl.Lib;
import openfl.Vector;
#if (lime >= "8.4.0")
import lime.media.CameraInput;
import lime.media.CameraInputDevice;
import lime.media.VideoFrame;
#end

/**
	Use the Camera class to capture video from a camera.

	Get a Camera object with `Camera.getCamera()` and show what it sees with
	`Video.attachCamera()`, or in Stage3D with `VideoTexture.attachCamera()`.
	To work with the pixels, listen to the `videoFrame` event and copy them
	with `Camera.drawToBitmapData()`, `Camera.copyToByteArray()` or
	`Camera.copyToVector()`.

	The camera captures while it is attached to something or has a listener
	for the `videoFrame` event, and is closed when it is neither.

	_OpenFL target support:_ This feature is supported on native targets, and
	on HTML5 where the browser has a camera to give, which needs a page from a
	secure address. It needs Lime 8.4 or newer. The settings of the
	compression are kept but not used, as there is no media server to send
	video to.

	On iOS, macOS and Android, the project file must ask for the camera: see
	`lime.media.CameraInput`.

	@event activity         Dispatched when the camera begins to see motion and
							when it has seen none for `Camera.motionTimeout`
							milliseconds.
	@event permissionStatus Dispatched when the user answered what
							`Camera.requestPermission()` asked.
	@event status           Dispatched when the user allows or refuses the
							camera. The `code` property of the event is
							`"Camera.Unmuted"` or `"Camera.Muted"`.
	@event videoFrame       Dispatched when the camera has a new frame.

	@see `openfl.media.Microphone`
	@see `openfl.media.Video`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Camera extends EventDispatcher
{
	/**
		Whether the platform lets applications use cameras. It is `true` on a
		computer that has none connected.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The names of the cameras that are connected. The array is a new one each
		time. Browsers only tell the names once the user allowed the camera.
	**/
	public static var names(get, never):Array<String>;

	/**
		Whether the user allowed the application to use the camera.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	// The points of the picture that are compared to find motion, and how much brighter or darker one must become to
	// count, so that the noise of a camera is no motion
	@:noCompletion private static inline var MOTION_COLUMNS:Int = 32;
	@:noCompletion private static inline var MOTION_ROWS:Int = 24;
	@:noCompletion private static inline var MOTION_THRESHOLD:Int = 16;
	@:noCompletion private static var __cameras:Array<Camera> = [];

	/**
		How much motion the camera sees, from 0 for none to 100, or -1 while the
		camera is not used. OpenFL gives how much of the picture changed since
		the frame before, in percent.
	**/
	public var activityLevel(get, never):Float;

	/**
		The most bytes a second that the video may use on its way to a media
		server, or 0 when the quality matters more. The default is 16384. Set it
		with `Camera.setQuality()`.
	**/
	public var bandwidth(default, null):Int = 16384;

	/**
		How many frames the camera gave in the last second.
	**/
	public var currentFPS(get, never):Float;

	/**
		The rate the camera is asked for, in frames a second, or the nearest one
		it has once it is used. The default is 15. Set it with
		`Camera.setMode()`.
	**/
	public var fps(default, null):Float = 15;

	/**
		The height of the picture, in pixels. The default is 120. Set it with
		`Camera.setMode()`.
	**/
	public var height(default, null):Int = 120;

	/**
		The index of the camera in `Camera.names`.
	**/
	public var index(default, null):Int = 0;

	/**
		How many frames go to a media server for each that is sent whole. The
		default is 15. Set it with `Camera.setKeyFrameInterval()`.
	**/
	public var keyFrameInterval(default, null):Int = 15;

	/**
		Whether the local picture is to be compressed as for a media server. The
		default is `false`. Set it with `Camera.setLoopback()`.
	**/
	public var loopback(default, null):Bool = false;

	/**
		How much motion there must be for an `activity` event, from 0 to 100.
		The default is 50. Set it with `Camera.setMotionLevel()`.
	**/
	public var motionLevel(default, null):Int = 50;

	/**
		How long the camera must see no motion for an `activity` event that says
		so, in milliseconds. The default is 2000. Set it with
		`Camera.setMotionLevel()`.
	**/
	public var motionTimeout(default, null):Int = 2000;

	/**
		Whether the user refused the camera, or was not asked yet.
	**/
	public var muted(get, never):Bool;

	/**
		The name of the camera.
	**/
	public var name(default, null):String;

	#if (!flash_doc_gen || air_doc_gen)
	/**
		Where the camera is on the device: one of the values of the
		CameraPosition class.
	**/
	public var position(default, null):CameraPosition = CameraPosition.UNKNOWN;
	#end

	/**
		The quality of the compression for a media server, from 1 to 100, or 0
		when the bandwidth matters more. The default is 0. Set it with
		`Camera.setQuality()`.
	**/
	public var quality(default, null):Int = 0;

	/**
		The width of the picture, in pixels. The default is 160. Set it with
		`Camera.setMode()`.
	**/
	public var width(default, null):Int = 160;

	@:noCompletion private var __activityLevel:Float = 0;
	@:noCompletion private var __brightness:Array<Int>;
	@:noCompletion private var __frameTimes:Array<Float> = [];
	@:noCompletion private var __isActive:Bool = false;
	@:noCompletion private var __isWatched:Bool = false;
	@:noCompletion private var __motionTime:Float = 0;
	@:noCompletion private var __picture:VideoPicture = new VideoPicture();
	@:noCompletion private var __users:Int = 0;
	#if (lime >= "8.4.0")
	@:noCompletion private var __device:CameraInputDevice;
	@:noCompletion private var __frame:VideoFrame = new VideoFrame();
	@:noCompletion private var __input:CameraInput;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Camera, {
			"isSupported": {get: function() return Camera.get_isSupported()},
			"names": {get: function() return Camera.get_names()},
			"permissionStatus": {get: function() return Camera.get_permissionStatus()}
		});
		untyped Object.defineProperties(Camera.prototype, {
			"activityLevel": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_activityLevel (); }")},
			"currentFPS": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_currentFPS (); }")},
			"muted": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_muted (); }")}
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();
	}

	/**
		Gives a Camera object for capturing video. It is the same object each
		time for the same camera.

		@param name The index of the camera in `Camera.names`, as a String such
					as `"0"`, or `null` for the default one.
		@return The Camera object, or `null` when there is no such camera.
	**/
	public static function getCamera(name:String = null):Camera
	{
		#if (lime >= "8.4.0")
		// The default camera is Lime's first
		var index = name == null ? 0 : Std.parseInt(name);
		var device = index == null || index < 0 ? null : CameraInput.devices[index];
		if (device == null) return null;

		var camera:Camera = null;
		for (other in __cameras)
		{
			if (other.__device.id == device.id) camera = other;
		}

		if (camera == null)
		{
			camera = new Camera();
			__cameras.push(camera);
		}

		camera.__device = device;
		camera.index = index;
		camera.name = device.name;
		#if (!flash_doc_gen || air_doc_gen)
		camera.position = switch (device.position)
		{
			case BACK: CameraPosition.BACK;
			case FRONT: CameraPosition.FRONT;
			default: CameraPosition.UNKNOWN;
		}
		#end
		return camera;
		#else
		return null;
		#end
	}

	/**
		Writes the pixels of the newest frame into a ByteArray, at its position,
		as 32-bit ARGB values in its byte order. It does nothing before there is
		a frame.

		@param rect        The part of the picture to copy.
		@param destination The ByteArray to write to.
		@throws TypeError `rect` or `destination` is `null`.
	**/
	public function copyToByteArray(rect:Rectangle, destination:ByteArray):Void
	{
		__checkParameter(rect, "rect");
		__checkParameter(destination, "destination");

		var bitmapData = __picture.getBitmapData();
		if (bitmapData != null) bitmapData.copyPixelsToByteArray(rect, destination);
	}

	/**
		Writes the pixels of the newest frame into a Vector as 32-bit ARGB
		values, from its first element on. It does nothing before there is a
		frame.

		@param rect        The part of the picture to copy.
		@param destination The Vector to write to.
		@throws TypeError `rect` or `destination` is `null`.
	**/
	public function copyToVector(rect:Rectangle, destination:Vector<UInt>):Void
	{
		__checkParameter(rect, "rect");
		__checkParameter(destination, "destination");

		var bitmapData = __picture.getBitmapData();
		if (bitmapData == null) return;

		var pixels = bitmapData.getVector(rect);
		for (i in 0...pixels.length)
		{
			destination[i] = pixels[i];
		}
	}

	/**
		Copies the newest frame into a BitmapData object, with the top left
		corners on each other. It does nothing before there is a frame.

		@param destination The BitmapData object to copy to.
		@throws TypeError `destination` is `null`.
	**/
	public function drawToBitmapData(destination:BitmapData):Void
	{
		__checkParameter(destination, "destination");

		var bitmapData = __picture.getBitmapData();
		if (bitmapData != null) destination.copyPixels(bitmapData, bitmapData.rect, new Point());
	}

	/**
		Asks the user to allow the camera, where the platform does that and they
		have not answered yet. A `permissionStatus` event brings the answer.
	**/
	public function requestPermission():Void
	{
		#if (lime >= "8.4.0")
		function onPermission(_)
		{
			CameraInput.onPermission.remove(onPermission);
			dispatchEvent(new PermissionEvent(PermissionEvent.PERMISSION_STATUS, false, false, permissionStatus));
		}
		CameraInput.onPermission.add(onPermission);
		CameraInput.requestPermission();
		#end
	}

	/**
		Whether the camera records the mouse cursor, for a camera that films the
		screen. OpenFL has none, so this does nothing.

		@param value Whether to record it.
	**/
	public function setCursor(value:Bool):Void {}

	/**
		Sets how many frames go to a media server for each that is sent whole.

		@param keyFrameInterval A number from 1, where each frame is whole, to
								300.
	**/
	public function setKeyFrameInterval(keyFrameInterval:Int):Void
	{
		this.keyFrameInterval = __limit(keyFrameInterval, 1, 300);
	}

	/**
		Sets whether the local picture is to be compressed as for a media
		server, to see how it looks there. OpenFL keeps the value but shows the
		picture as it is.

		@param compress Whether to compress it.
	**/
	public function setLoopback(compress:Bool = false):Void
	{
		loopback = compress;
	}

	/**
		Asks for a size and a frame rate. The camera takes the nearest it has,
		which `Camera.width`, `Camera.height` and `Camera.fps` say once it is
		used.

		@param width     The width to ask for, in pixels.
		@param height    The height to ask for, in pixels.
		@param fps       The frame rate to ask for, in frames a second.
		@param favorArea Whether the size matters more than the frame rate when
						 the camera cannot give both. OpenFL leaves that to the
						 system.
	**/
	public function setMode(width:Int, height:Int, fps:Float, favorArea:Bool = true):Void
	{
		this.width = width > 0 ? width : 160;
		this.height = height > 0 ? height : 120;
		this.fps = fps > 0 ? fps : 15;

		#if (lime >= "8.4.0")
		if (__input != null)
		{
			// Lime sets the mode when it opens the camera
			__input.dispose();
			__openInput();
		}
		#end
	}

	/**
		Sets how much motion the camera must see for an `activity` event. One is
		dispatched when it begins to see that much, and another when it has seen
		less for a while.

		@param motionLevel How much motion there must be, from 0, which each
						   frame reaches, to 100, which turns the events off.
		@param timeout     How long the camera must see less before it says so,
						   in milliseconds.
	**/
	public function setMotionLevel(motionLevel:Int, timeout:Int = 2000):Void
	{
		this.motionLevel = __limit(motionLevel, 0, 100);
		motionTimeout = timeout > 0 ? timeout : 0;
	}

	/**
		Sets the compression for a media server.

		@param bandwidth The most bytes a second, or 0 to keep to the quality.
		@param quality   The quality from 1 to 100, or 0 to keep to the
						 bandwidth.
	**/
	public function setQuality(bandwidth:Int, quality:Int):Void
	{
		this.bandwidth = bandwidth > 0 ? bandwidth : 0;
		this.quality = __limit(quality, 0, 100);
	}

	public override function addEventListener<T>(type:openfl.events.EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);
		__updateInput();
	}

	public override function removeEventListener<T>(type:openfl.events.EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);
		__updateInput();
	}

	@:noCompletion private static function __checkParameter(value:Dynamic, name:String):Void
	{
		if (value == null) throw new TypeError("Error #2007: Parameter " + name + " must be non-null.", 2007);
	}

	@:noCompletion private static function __limit(value:Int, min:Int, max:Int):Int
	{
		return value < min ? min : value > max ? max : value;
	}

	// Called by whatever shows the camera when it begins to
	@:noCompletion private function __attach():Void
	{
		__users++;
		__updateInput();
	}

	// Called by whatever shows the camera when it no longer does
	@:noCompletion private function __detach():Void
	{
		__users--;
		__updateInput();
	}

	// Opens the camera while something wants its frames, and closes it after
	@:noCompletion private function __updateInput():Void
	{
		#if (lime >= "8.4.0")
		var wanted = __device != null && (__users > 0 || hasEventListener(Event.VIDEO_FRAME));

		if (wanted && __input == null)
		{
			__isActive = false;

			CameraInput.onPermission.add(input_onPermission);
			Lib.current.addEventListener(Event.ENTER_FRAME, this_onEnterFrame);
			__openInput();
		}
		else if (!wanted && __input != null)
		{
			CameraInput.onPermission.remove(input_onPermission);
			Lib.current.removeEventListener(Event.ENTER_FRAME, this_onEnterFrame);
			__input.dispose();
			__input = null;
		}
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __openInput():Void
	{
		// The times of its frames start anew
		__activityLevel = 0;
		__brightness = null;
		__frameTimes = [];
		__motionTime = 0;

		__input = new CameraInput(__device, width, height, fps, BGRA);
		__input.start();
		__readMode();
	}

	@:noCompletion private function __readMode():Void
	{
		width = __input.width;
		height = __input.height;
		fps = __input.frameRate;
	}

	@:noCompletion private function __addFrame(frame:VideoFrame):Void
	{
		__picture.setFrame(frame);

		__frameTimes.push(frame.time);
		while (__frameTimes[0] <= frame.time - 1)
		{
			__frameTimes.shift();
		}

		if (__isWatched || hasEventListener(ActivityEvent.ACTIVITY)) __updateActivity(frame.time);

		dispatchEvent(new Event(Event.VIDEO_FRAME));
	}

	@:noCompletion private function __updateActivity(time:Float):Void
	{
		var previous = __brightness;
		__brightness = __picture.getBrightness(MOTION_COLUMNS, MOTION_ROWS);
		if (previous == null) return;

		var changed = 0;
		for (i in 0...previous.length)
		{
			if (Math.abs(__brightness[i] - previous[i]) >= MOTION_THRESHOLD) changed++;
		}
		__activityLevel = changed * 100 / previous.length;

		if (__activityLevel >= motionLevel && motionLevel < 100)
		{
			__motionTime = time;
			__setActive(true);
		}
		else if ((time - __motionTime) * 1000 >= motionTimeout)
		{
			__setActive(false);
		}
	}

	@:noCompletion private function __setActive(value:Bool):Void
	{
		if (__isActive == value) return;

		__isActive = value;
		dispatchEvent(new ActivityEvent(ActivityEvent.ACTIVITY, false, false, value));
	}

	// Event Handlers
	@:noCompletion private function input_onPermission(_):Void
	{
		dispatchEvent(new StatusEvent(StatusEvent.STATUS, false, false, muted ? "Camera.Muted" : "Camera.Unmuted", "status"));
	}

	@:noCompletion private function this_onEnterFrame(event:Event):Void
	{
		// Browsers only say what the camera gives once the user allowed it
		if (__input.readFrame(__frame))
		{
			__readMode();
			__addFrame(__frame);
		}
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return CameraInput.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private static function get_names():Array<String>
	{
		#if (lime >= "8.4.0")
		return [for (device in CameraInput.devices) device.name];
		#else
		return [];
		#end
	}

	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		#if (lime >= "8.4.0")
		return switch (CameraInput.permissionStatus)
		{
			case GRANTED: PermissionStatus.GRANTED;
			case DENIED: PermissionStatus.DENIED;
			default: PermissionStatus.UNKNOWN;
		}
		#else
		return PermissionStatus.DENIED;
		#end
	}

	@:noCompletion private function get_activityLevel():Float
	{
		// Finding motion costs time, so it is only done for those who ask
		__isWatched = true;
		#if (lime >= "8.4.0")
		return __input == null ? -1 : __activityLevel;
		#else
		return -1;
		#end
	}

	@:noCompletion private function get_currentFPS():Float
	{
		#if (lime >= "8.4.0")
		return __input == null ? 0 : __frameTimes.length;
		#else
		return 0;
		#end
	}

	@:noCompletion private function get_muted():Bool
	{
		return permissionStatus != PermissionStatus.GRANTED;
	}
}
#else
typedef Camera = flash.media.Camera;
#end

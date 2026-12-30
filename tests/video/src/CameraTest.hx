package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.media.Camera;
import openfl.media.CameraPosition;
import openfl.media.Video;
import openfl.permissions.PermissionStatus;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.events.ActivityEvent;
import openfl.geom.Rectangle;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.Vector;
#end
#if (!flash && lime >= "8.4.0")
import openfl.events.StageVideoEvent;
import openfl.Lib;
import openfl.media._internal.VideoPicture;
import lime.media.CameraInput;
import lime.media.CameraInputDevice;
import lime.media.VideoFrame;
#end
#if (!flash && !js && lime >= "8.4.0")
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoImageSurface;
import openfl.display.CairoRenderer;
import openfl.display._internal.CairoVideo;
#end
#if (neko && lime >= "8.4.0")
import lime._internal.backend.native.NativeCFFI;
import lime.system.PermissionStatus as LimePermissionStatus;
import openfl.events.PermissionEvent;
import openfl.display3D.textures.VideoTexture;
import openfl.events.StatusEvent;
import openfl.net.NetConnection;
import openfl.net.NetStream;
#end

/**
	What the static members and the errors expect was read from Adobe AIR 32 on
	a computer without a camera. The rest follows the ActionScript 3.0
	reference. No test opens a camera: those that need frames make them.
**/
class CameraTest extends Test
{
	private function errorOf(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			return cast(e, Error).errorID;
		}
		return 0;
	}

	// Lime's class for AIR does not turn into a String by itself
	private function stringOf(value:CameraPosition):String
	{
		return #if flash cast #end value;
	}

	public function test_position()
	{
		Assert.equals("back", stringOf(CameraPosition.BACK));
		Assert.equals("front", stringOf(CameraPosition.FRONT));
		Assert.equals("unknown", stringOf(CameraPosition.UNKNOWN));
	}

	public function test_getCamera()
	{
		Assert.isNull(Camera.getCamera("1000"));
		Assert.isNull(Camera.getCamera("-1"));
		Assert.isNull(Camera.getCamera("nothing"));
		Assert.notNull(Camera.names);
		if (Camera.names.length == 0) Assert.isNull(Camera.getCamera());
	}

	#if sys
	public function test_isSupported()
	{
		#if (lime >= "8.4.0")
		if (Sys.systemName() == "Windows") Assert.isTrue(Camera.isSupported);
		else Assert.notNull(Camera.isSupported);
		#else
		Assert.isFalse(Camera.isSupported);
		#end
	}
	#end

	#if air
	public function test_permissionStatus()
	{
		Assert.equals("granted", (Camera.permissionStatus : String));
	}
	#end

	public function test_videoFrame()
	{
		Assert.equals("videoFrame", (Event.VIDEO_FRAME : String));
	}

	#if (!flash && lime >= "8.4.0")
	// A camera that is open as far as the class knows, whose frames the test gives
	private function open():Camera
	{
		var camera = @:privateAccess new Camera();
		@:privateAccess camera.__input = new CameraInput(new CameraInputDevice("Test", "test"));
		return camera;
	}

	private function makeFrame(width:Int, height:Int, time:Float, color:Int->Int->Int):VideoFrame
	{
		var frame = new VideoFrame();
		frame.width = width;
		frame.height = height;
		frame.time = time;
		#if js
		var canvas = js.Browser.document.createCanvasElement();
		canvas.width = width;
		canvas.height = height;
		var context = canvas.getContext2d();
		for (y in 0...height)
		{
			for (x in 0...width)
			{
				context.fillStyle = "#" + StringTools.hex(color(x, y), 6);
				context.fillRect(x, y, 1, 1);
			}
		}
		frame.src = canvas;
		#else
		frame.format = BGRA;
		frame.length = width * height * 4;
		frame.data = new lime.utils.UInt8Array(frame.length);
		for (y in 0...height)
		{
			for (x in 0...width)
			{
				var value = color(x, y);
				var i = (y * width + x) * 4;
				frame.data[i] = value & 0xFF;
				frame.data[i + 1] = (value >> 8) & 0xFF;
				frame.data[i + 2] = (value >> 16) & 0xFF;
				frame.data[i + 3] = 0xFF;
			}
		}
		#end
		return frame;
	}

	private static function colors(x:Int, y:Int):Int
	{
		return 0x102030 + x * 0x100000 + y * 0x001000;
	}

	public function test_defaults()
	{
		var camera = @:privateAccess new Camera();
		Assert.equals(160, camera.width);
		Assert.equals(120, camera.height);
		Assert.equals(15, camera.fps);
		Assert.equals(16384, camera.bandwidth);
		Assert.equals(0, camera.quality);
		Assert.equals(15, camera.keyFrameInterval);
		Assert.isFalse(camera.loopback);
		Assert.equals(50, camera.motionLevel);
		Assert.equals(2000, camera.motionTimeout);
		Assert.equals(-1, camera.activityLevel);
		Assert.equals(0, camera.currentFPS);
		Assert.equals("unknown", (camera.position : String));
		Assert.equals(Camera.permissionStatus != PermissionStatus.GRANTED, camera.muted);
	}

	public function test_settings()
	{
		var camera = @:privateAccess new Camera();

		camera.setMode(640, 480, 30);
		Assert.equals(640, camera.width);
		Assert.equals(480, camera.height);
		Assert.equals(30, camera.fps);
		camera.setMode(0, 1, 0.5);
		Assert.equals(160, camera.width);
		Assert.equals(1, camera.height);
		Assert.equals(0.5, camera.fps);
		camera.setMode(1, 0, 0);
		Assert.equals(1, camera.width);
		Assert.equals(120, camera.height);
		Assert.equals(15, camera.fps);

		camera.setQuality(1000, 100);
		Assert.equals(1000, camera.bandwidth);
		Assert.equals(100, camera.quality);
		camera.setQuality(-1, 101);
		Assert.equals(0, camera.bandwidth);
		Assert.equals(100, camera.quality);
		camera.setQuality(1, -1);
		Assert.equals(1, camera.bandwidth);
		Assert.equals(0, camera.quality);

		camera.setKeyFrameInterval(300);
		Assert.equals(300, camera.keyFrameInterval);
		camera.setKeyFrameInterval(301);
		Assert.equals(300, camera.keyFrameInterval);
		camera.setKeyFrameInterval(0);
		Assert.equals(1, camera.keyFrameInterval);

		camera.setMotionLevel(20, 500);
		Assert.equals(20, camera.motionLevel);
		Assert.equals(500, camera.motionTimeout);
		camera.setMotionLevel(101);
		Assert.equals(100, camera.motionLevel);
		Assert.equals(2000, camera.motionTimeout);
		camera.setMotionLevel(-1, -1);
		Assert.equals(0, camera.motionLevel);
		Assert.equals(0, camera.motionTimeout);

		camera.setLoopback(true);
		Assert.isTrue(camera.loopback);
		camera.setLoopback();
		Assert.isFalse(camera.loopback);
		camera.setCursor(true);
	}

	public function test_withoutFrame()
	{
		var camera = @:privateAccess new Camera();
		var bytes = new ByteArray();
		var vector = new Vector<UInt>();
		var bitmapData = new BitmapData(2, 2, false, 0xABCDEF);

		// AIR looks at the rectangle first
		Assert.equals("Error #2007: Parameter rect must be non-null.", messageOf(function() camera.copyToByteArray(null, null)));
		Assert.equals("Error #2007: Parameter destination must be non-null.", messageOf(function() camera.copyToByteArray(new Rectangle(), null)));
		Assert.equals("Error #2007: Parameter rect must be non-null.", messageOf(function() camera.copyToVector(null, null)));
		Assert.equals("Error #2007: Parameter destination must be non-null.", messageOf(function() camera.copyToVector(new Rectangle(), null)));
		Assert.equals("Error #2007: Parameter destination must be non-null.", messageOf(function() camera.drawToBitmapData(null)));
		Assert.equals(2007, errorOf(function() camera.drawToBitmapData(null)));

		camera.copyToByteArray(new Rectangle(0, 0, 2, 2), bytes);
		camera.copyToVector(new Rectangle(0, 0, 2, 2), vector);
		camera.drawToBitmapData(bitmapData);
		Assert.equals(0, bytes.length);
		Assert.equals(0, vector.length);
		Assert.equals(0xABCDEF, bitmapData.getPixel(0, 0));
	}

	private function messageOf(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			return cast(e, Error).message;
		}
		return null;
	}

	public function test_copy()
	{
		var camera = open();
		var frames = 0;
		camera.addEventListener(Event.VIDEO_FRAME, function(e:Event)
		{
			frames++;
			Assert.equals(camera, e.target);
		});
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0, colors));
		Assert.equals(1, frames);

		var bytes = new ByteArray();
		bytes.endian = Endian.BIG_ENDIAN;
		bytes.writeByte(1);
		camera.copyToByteArray(new Rectangle(1, 1, 2, 2), bytes);
		Assert.equals(17, bytes.length);
		bytes.position = 1;
		for (y in 1...3)
		{
			for (x in 1...3)
			{
				Assert.equals(0xFF000000 | colors(x, y), bytes.readInt());
			}
		}

		var vector = new Vector<UInt>(6);
		vector[4] = 7;
		camera.copyToVector(new Rectangle(1, 1, 2, 2), vector);
		Assert.equals(6, vector.length);
		Assert.equals(0xFF000000 | colors(1, 1), (vector[0] : Int));
		Assert.equals(0xFF000000 | colors(2, 1), (vector[1] : Int));
		Assert.equals(0xFF000000 | colors(1, 2), (vector[2] : Int));
		Assert.equals(0xFF000000 | colors(2, 2), (vector[3] : Int));
		Assert.equals(7, (vector[4] : Int));

		var bitmapData = new BitmapData(5, 2, false, 0xABCDEF);
		camera.drawToBitmapData(bitmapData);
		Assert.equals(colors(0, 0), bitmapData.getPixel(0, 0));
		Assert.equals(colors(3, 1), bitmapData.getPixel(3, 1));
		Assert.equals(0xABCDEF, bitmapData.getPixel(4, 1));
	}

	public function test_copyNewestFrame()
	{
		var camera = open();
		var bitmapData = new BitmapData(2, 2, false);

		// Into the same frame, as Lime reads them
		var frame = makeFrame(2, 2, 0, function(x, y) return 0x112233);
		@:privateAccess camera.__addFrame(frame);
		camera.drawToBitmapData(bitmapData);
		Assert.equals(0x112233, bitmapData.getPixel(1, 1));

		var next = makeFrame(2, 2, 0.1, function(x, y) return 0x445566);
		#if js
		frame.src = next.src;
		#else
		for (i in 0...frame.length) frame.data[i] = next.data[i];
		#end
		@:privateAccess camera.__addFrame(frame);
		camera.drawToBitmapData(bitmapData);
		Assert.equals(0x445566, bitmapData.getPixel(1, 1));

		// The camera turned, so the size changed and the data stayed as large
		@:privateAccess camera.__addFrame(makeFrame(1, 4, 0.2, colors));
		var tall = new BitmapData(1, 4, false);
		camera.drawToBitmapData(tall);
		Assert.equals(colors(0, 3), tall.getPixel(0, 3));
	}

	public function test_currentFPS()
	{
		var camera = open();
		Assert.equals(0, camera.currentFPS);
		for (i in 0...30)
		{
			@:privateAccess camera.__addFrame(makeFrame(1, 1, i / 10, colors));
		}
		Assert.equals(10, camera.currentFPS);
		@:privateAccess camera.__addFrame(makeFrame(1, 1, 60, colors));
		Assert.equals(1, camera.currentFPS);
	}

	public function test_activityLevel()
	{
		var camera = open();

		// Finding motion costs time, so it begins with the first who asks
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0, function(x, y) return 0));
		Assert.isNull(@:privateAccess camera.__brightness);
		Assert.equals(0, camera.activityLevel);

		var half = function(x:Int, y:Int) return x < 32 ? 0x808080 : 0;
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0, function(x, y) return 0));
		Assert.equals(0, camera.activityLevel);
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0.1, half));
		Assert.equals(50, camera.activityLevel);
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0.2, half));
		Assert.equals(0, camera.activityLevel);
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0.3, function(x, y) return 0xFFFFFF));
		Assert.equals(100, camera.activityLevel);

		// As little as the noise of a camera is no motion
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0.4, function(x, y) return 0xF0F0F0));
		Assert.equals(0, camera.activityLevel);
		@:privateAccess camera.__addFrame(makeFrame(64, 48, 0.5, function(x, y) return 0xE0E0E0));
		Assert.equals(100, camera.activityLevel);
	}

	public function test_activity()
	{
		var camera = open();
		var log = [];
		var time = 0.0;
		camera.addEventListener(ActivityEvent.ACTIVITY, function(e:ActivityEvent) log.push((e.activating ? "on " : "off ") + time));
		camera.setMotionLevel(50, 1000);

		function add(at:Float, share:Int, brightness:Int)
		{
			time = at;
			@:privateAccess camera.__addFrame(makeFrame(64, 48, at, function(x, y) return x < share ? brightness * 0x10101 : 0));
		}

		add(10, 0, 0);
		add(11, 30, 100);
		Assert.equals("", log.join(","));
		add(12, 0, 0);
		add(13, 32, 100);
		Assert.equals("on 13", log.join(","));
		add(13.5, 32, 200);
		add(14, 32, 200);
		add(14.4, 32, 200);
		Assert.equals("on 13", log.join(","));
		add(14.5, 32, 200);
		Assert.equals("on 13,off 14.5", log.join(","));

		// 100 turns it off, and 0 has each frame count
		log = [];
		camera.setMotionLevel(100, 1000);
		add(20, 64, 0);
		add(21, 64, 255);
		Assert.equals("", log.join(","));
		camera.setMotionLevel(0, 0);
		add(22, 64, 255);
		Assert.equals("on 22", log.join(","));
	}

	#if neko
	// Only Neko lets a test take the place of static methods
	private function replace(type:Class<Dynamic>, methods:Dynamic):Void->Void
	{
		var saved = [for (name in Reflect.fields(methods)) name => Reflect.field(type, name)];
		for (name in saved.keys())
			Reflect.setField(type, name, Reflect.field(methods, name));

		return function()
		{
			for (name in saved.keys())
				Reflect.setField(type, name, saved[name]);
		}
	}

	public function test_devices()
	{
		function device(name:String, position:lime.media.CameraPosition):CameraInputDevice
			return new CameraInputDevice(name, "id " + name, position);

		var devices = [device("A", FRONT), device("B", BACK), device("C", UNKNOWN)];
		var status = LimePermissionStatus.UNDETERMINED;
		var requests = 0;
		var isSupported = true;
		var restore = replace(CameraInput, {
			get_devices: function() return devices,
			get_isSupported: function() return isSupported,
			get_permissionStatus: function() return status,
			requestPermission: function() requests++
		});
		var cameras = @:privateAccess Camera.__cameras;
		@:privateAccess Camera.__cameras = [];

		function describe(camera:Camera):String
			return camera == null ? "null" : camera.name + " " + camera.index + " " + (camera.position : String);

		Assert.isTrue(Camera.isSupported);
		isSupported = false;
		Assert.isFalse(Camera.isSupported);
		Assert.equals("A B C", Camera.names.join(" "));
		var first = Camera.getCamera();
		Assert.equals("A 0 front", describe(first));
		Assert.isTrue(first == Camera.getCamera("0"));
		Assert.equals("B 1 back", describe(Camera.getCamera("1")));
		Assert.equals("C 2 unknown", describe(Camera.getCamera("2")));
		Assert.equals("null", describe(Camera.getCamera("3")));
		Assert.equals("null", describe(Camera.getCamera("-1")));
		Assert.equals("null", describe(Camera.getCamera("A")));
		Assert.isTrue(Camera.getCamera("1") == Camera.getCamera("1"));
		Assert.equals(3, @:privateAccess Camera.__cameras.length);

		// It stays the same one when the list changes
		devices = [device("C", UNKNOWN), device("A", BACK)];
		Assert.isTrue(first == Camera.getCamera("1"));
		Assert.equals("A 1 back", describe(first));
		devices = [];
		Assert.equals("null", describe(Camera.getCamera()));

		// What the user allowed
		var told = [];
		first.addEventListener(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			told.push((event.status : String));
		});
		Assert.equals("unknown", (Camera.permissionStatus : String));
		Assert.isTrue(first.muted);
		first.requestPermission();
		Assert.equals(1, requests);
		Assert.same([], told);
		status = LimePermissionStatus.GRANTED;
		CameraInput.onPermission.dispatch(status);
		Assert.same(["granted"], told);
		Assert.equals("granted", (Camera.permissionStatus : String));
		Assert.isFalse(first.muted);
		CameraInput.onPermission.dispatch(status);
		Assert.same(["granted"], told);
		status = LimePermissionStatus.DENIED;
		Assert.equals("denied", (Camera.permissionStatus : String));
		Assert.isTrue(first.muted);

		@:privateAccess Camera.__cameras = cameras;
		restore();
	}

	public function test_capture()
	{
		// What Lime's native part would do with a camera of 64 by 48 pixels
		var log = [];
		var values:Array<Float> = [64, 48, 25, 64, 48, 64 * 48 * 4, 0, 0, 0];
		var brightness = 0;
		var isWaiting = false;
		function takeLog():String
		{
			var result = log.join(", ");
			log = [];
			return result;
		}
		var restore = replace(NativeCFFI, {
			lime_camera_capture_open: function(id, width, height, rate)
			{
				log.push("open " + neko.NativeString.toString(id) + " " + width + " " + height + " " + rate);
				return {};
			},
			lime_camera_capture_close: function(_) log.push("close"),
			lime_camera_capture_start: function(_) return true,
			lime_camera_capture_stop: function(_) {},
			lime_camera_capture_is_connected: function(_) return true,
			lime_camera_capture_get_property: function(_, property:Int) return values[property],
			lime_camera_capture_read_frame: function(_, format:Int, data:Dynamic, position:Int, length:Int)
			{
				if (!isWaiting) return 0;
				if (data == null) return -3;

				isWaiting = false;
				var bytes:haxe.io.Bytes = data;
				for (i in 0...length)
					bytes.set(i, i & 3 == 3 ? 0xFF : brightness);
				return length;
			}
		});
		var status = LimePermissionStatus.GRANTED;
		var restoreInput = replace(CameraInput, {get_permissionStatus: function() return status});

		var camera = @:privateAccess new Camera();
		@:privateAccess camera.__device = new CameraInputDevice("Test", "test");
		camera.setMode(60, 40, 20);
		Assert.equals("", takeLog());
		Assert.equals(-1, camera.activityLevel);

		var codes = [];
		var frames = 0;
		function onFrame(_) frames++;
		camera.addEventListener(StatusEvent.STATUS, function(event:StatusEvent)
		{
			Assert.equals("status", event.level);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			codes.push(event.code);
		});
		var activity = [];
		camera.addEventListener(ActivityEvent.ACTIVITY, function(event:ActivityEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			activity.push(event.activating);
		});
		function add(value:Int, time:Float):Void
		{
			brightness = value;
			values[8] = time;
			isWaiting = true;
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		}
		CameraInput.onPermission.dispatch(status);
		add(0, 0);
		Assert.equals(0, frames);
		Assert.equals(0, codes.length);

		// It opens for who wants its frames, once
		camera.addEventListener(Event.VIDEO_FRAME, onFrame);
		Assert.equals("open test 60 40 20", takeLog());
		Assert.equals(64, camera.width);
		Assert.equals(48, camera.height);
		Assert.equals(25, camera.fps);
		Assert.equals(0, camera.activityLevel);
		var video = new Video();
		video.attachCamera(camera);
		Assert.equals("", takeLog());
		CameraInput.onPermission.dispatch(status);
		status = LimePermissionStatus.DENIED;
		CameraInput.onPermission.dispatch(status);
		Assert.same(["Camera.Unmuted", "Camera.Muted"], codes);

		isWaiting = false;
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals(0, frames);
		Assert.equals(0, camera.currentFPS);
		add(0, 1);
		add(200, 1.5);
		Assert.equals(2, frames);
		Assert.equals(2, camera.currentFPS);
		Assert.equals(100, camera.activityLevel);
		Assert.same([true], activity);
		Assert.equals(64, video.videoWidth);
		var bitmapData = new BitmapData(64, 48, false);
		camera.drawToBitmapData(bitmapData);
		Assert.equals(0xC8C8C8, bitmapData.getPixel(63, 47));

		// Another mode opens it again, and what is counted starts anew
		camera.setMode(320, 240, 10);
		Assert.equals("close, open test 320 240 10", takeLog());
		Assert.equals(64, camera.width);
		Assert.equals(25, camera.fps);
		Assert.equals(0, camera.currentFPS);
		Assert.equals(0, camera.activityLevel);
		add(0, 0.1);
		Assert.equals(1, camera.currentFPS);
		Assert.equals(0, camera.activityLevel);

		// The camera gives another size once the user allowed it
		values[0] = 32;
		values[1] = 24;
		values[2] = 30;
		@:privateAccess camera.__input.width = 32;
		@:privateAccess camera.__input.height = 24;
		@:privateAccess camera.__input.frameRate = 30;
		Assert.equals(64, camera.width);
		add(0, 0.2);
		Assert.equals("32 24 30", camera.width + " " + camera.height + " " + camera.fps);

		// It closes when nobody wants them any more
		camera.removeEventListener(Event.VIDEO_FRAME, onFrame);
		Assert.equals("", takeLog());
		video.attachCamera(null);
		Assert.equals("close", takeLog());
		Assert.equals(0, camera.currentFPS);
		Assert.equals(-1, camera.activityLevel);
		var count = frames;
		add(200, 0.3);
		CameraInput.onPermission.dispatch(status);
		Assert.equals(count, frames);
		Assert.equals(2, codes.length);
		// The motion begins again when it opens again
		Assert.same([true], activity);
		video.attachCamera(camera);
		Assert.equals("open test 32 24 30", takeLog());
		add(0, 0);
		add(200, 0.1);
		Assert.same([true, true], activity);
		video.attachCamera(null);

		restoreInput();
		restore();
	}
	#end

	public function test_users()
	{
		var camera = @:privateAccess new Camera();
		var video = new Video();
		var other = new Video();
		video.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		video.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		other.attachCamera(camera);
		Assert.equals(2, @:privateAccess camera.__users);
		video.attachNetStream(null);
		Assert.equals(1, @:privateAccess camera.__users);
		other.attachCamera(null);
		Assert.equals(0, @:privateAccess camera.__users);
		other.attachCamera(null);
		Assert.equals(0, @:privateAccess camera.__users);
	}

	#if neko
	// What it does without a graphics card, whose part StageVideoTest has
	@:access(openfl.display3D.textures.VideoTexture)
	@:access(openfl.display3D.textures.TextureBase)
	public function test_videoTexture()
	{
		var uploads:Array<Int> = [];
		var texture:VideoTexture = Type.createEmptyInstance(VideoTexture);
		texture.__pictureVersion = 0;
		Reflect.setField(texture, "__uploadFromImage", function(image:lime.graphics.Image) uploads.push(image.getPixel(0, 0, ARGB32)));
		var log = [];
		texture.addEventListener(Event.TEXTURE_READY, function(event:Event)
		{
			Assert.equals("textureReady", event.type);
			log.push(texture.videoWidth + "x" + texture.videoHeight);
		});

		var camera = open();
		texture.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		Assert.equals("", log.join(" "));
		texture.__getTexture();
		Assert.equals(0, uploads.length);
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0, colors));
		Assert.equals("4x3", log.join(" "));
		// Once for each picture
		texture.__getTexture();
		texture.__getTexture();
		Assert.equals("" + colors(0, 0), uploads.join(" "));

		// The same one again, and what has a picture already says so at once
		texture.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		Assert.equals("4x3 4x3", log.join(" "));
		texture.__getTexture();
		Assert.equals(2, uploads.length);
		var other = open();
		@:privateAccess other.__addFrame(makeFrame(2, 1, 0, colors));
		texture.attachCamera(other);
		Assert.equals("4x3 4x3 2x1", log.join(" "));
		Assert.equals(0, @:privateAccess camera.__users);
		Assert.equals(1, @:privateAccess other.__users);
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0.1, colors));
		Assert.equals(3, log.length);

		// One that was cleared has nothing to give
		@:privateAccess other.__picture.clear();
		texture.__getTexture();
		Assert.equals(2, uploads.length);

		texture.attachCamera(null);
		Assert.equals(0, @:privateAccess other.__users);
		@:privateAccess other.__addFrame(makeFrame(2, 1, 0.1, colors));
		Assert.equals(3, log.length);
		texture.__getTexture();
		Assert.equals(2, uploads.length);

		// A stream takes the place of a camera
		texture.attachCamera(camera);
		var connection = new NetConnection();
		connection.connect(null);
		var stream = new NetStream(connection);
		texture.attachNetStream(stream);
		Assert.equals(0, @:privateAccess camera.__users);
		Assert.equals(4, log.length);
		@:privateAccess stream.__picture.setFrame(makeFrame(5, 6, 0, colors));
		Assert.equals("5x6", log[4]);
		texture.attachNetStream(null);
		@:privateAccess stream.__picture.setFrame(makeFrame(5, 6, 0, colors));
		Assert.equals(5, log.length);

		texture.attachCamera(camera);
		texture.__textureID = null;
		texture.__memoryUsage = 0;
		Reflect.setField(texture, "__context", {get_gl: function() return null});
		texture.dispose();
		Assert.equals(0, @:privateAccess camera.__users);
	}

	@:access(openfl.display3D.textures.VideoTexture)
	public function test_videoTexturesOfOnePicture()
	{
		var log = [];
		function createTexture(name:String):VideoTexture
		{
			var texture:VideoTexture = Type.createEmptyInstance(VideoTexture);
			texture.__pictureVersion = 0;
			texture.addEventListener(Event.TEXTURE_READY, function(_) log.push(name + " " + texture.videoWidth + "x" + texture.videoHeight));
			return texture;
		}

		var connection = new NetConnection();
		connection.connect(null);
		var stream = new NetStream(connection);
		var other = new NetStream(connection);
		var first = createTexture("first");
		var second = createTexture("second");

		// The listener of one takes the other away
		first.attachNetStream(stream);
		second.attachNetStream(stream);
		function detach(_):Void
			second.attachNetStream(null);
		first.addEventListener(Event.TEXTURE_READY, detach);
		@:privateAccess stream.__picture.setFrame(makeFrame(4, 3, 0, colors));
		Assert.equals("first 4x3", log.join(", "));
		first.removeEventListener(Event.TEXTURE_READY, detach);

		// Or gives it another stream, which has no picture yet
		second.attachNetStream(stream);
		function change(_):Void
			second.attachNetStream(other);
		first.addEventListener(Event.TEXTURE_READY, change);
		log = [];
		@:privateAccess stream.__picture.setFrame(makeFrame(2, 1, 0, colors));
		Assert.equals("first 2x1", log.join(", "));
		first.removeEventListener(Event.TEXTURE_READY, change);
		@:privateAccess other.__picture.setFrame(makeFrame(6, 5, 0, colors));
		Assert.equals("first 2x1, second 6x5", log.join(", "));

		// A texture that takes itself away when it hears of the picture that is there already
		log = [];
		var third = createTexture("third");
		third.addEventListener(Event.TEXTURE_READY, function(_) third.attachNetStream(null));
		third.attachNetStream(stream);
		Assert.equals("third 2x1", log.join(", "));
		@:privateAccess stream.__picture.setFrame(makeFrame(4, 3, 0, colors));
		Assert.equals("third 2x1, first 4x3", log.join(", "));

		first.attachNetStream(null);
		second.attachNetStream(null);
	}
	#end

	public function test_stageVideo()
	{
		var stage = Lib.current.stage;
		if (stage == null || @:privateAccess stage.__renderer == null)
		{
			// Only an application with a window has any
			Assert.isTrue(stage == null || stage.stageVideos.length == 0);
			return;
		}

		var stageVideo = stage.stageVideos[1];
		var camera = open();
		var log = [];
		function listener(event:StageVideoEvent):Void
			log.push(event.type + " " + stageVideo.videoWidth + "x" + stageVideo.videoHeight);
		stageVideo.addEventListener(StageVideoEvent.RENDER_STATE, listener);
		function update():Void
			@:privateAccess stage.__getStageVideoLayer().__enterFrame(0);

		stageVideo.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		update();
		Assert.equals("", log.join(", "));
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0, colors));
		update();
		update();
		Assert.equals("renderState 4x3", log.join(", "));
		stageVideo.attachCamera(camera);
		Assert.equals(1, @:privateAccess camera.__users);
		Assert.equals(4, stageVideo.videoWidth);
		stageVideo.attachCamera(null);
		Assert.equals(0, @:privateAccess camera.__users);
		Assert.equals("0x0", stageVideo.videoWidth + "x" + stageVideo.videoHeight);
		stageVideo.removeEventListener(StageVideoEvent.RENDER_STATE, listener);
	}

	private function draw(video:Video, width:Int, height:Int):BitmapData
	{
		var bitmapData = new BitmapData(width, height, true, 0);
		bitmapData.draw(video);
		return bitmapData;
	}

	public function test_picture()
	{
		var picture = new VideoPicture();
		Assert.equals("0 0 0", picture.width + " " + picture.height + " " + picture.version);
		Assert.isNull(picture.getBitmapData());
		Assert.equals(0, picture.getBrightness(2, 2).length);
		var copy = picture.clone();
		Assert.equals("0 0 1", copy.width + " " + copy.height + " " + copy.version);
		Assert.isNull(copy.getBitmapData());

		// A listener may take itself away
		var log = [];
		function first():Void
		{
			log.push("first " + picture.version);
			picture.onChange.remove(first);
		}
		picture.onChange.push(first);
		picture.onChange.push(function() log.push("second " + picture.width));
		picture.setFrame(makeFrame(2, 1, 0, colors));
		picture.setFrame(makeFrame(3, 2, 0, colors));
		Assert.equals("first 1, second 2, second 3", log.join(", "));

		// A copy stays as it is
		copy = picture.clone();
		picture.setFrame(makeFrame(3, 2, 0, function(x, y) return 0));
		Assert.equals("3 2 1", copy.width + " " + copy.height + " " + copy.version);
		Assert.equals(colors(2, 1), copy.getBitmapData().getPixel(2, 1));
		Assert.equals(0, picture.getBitmapData().getPixel(2, 1));

		picture.clear();
		Assert.equals(4, picture.version);
		Assert.isNull(picture.getBitmapData());
		Assert.equals(0, picture.getBrightness(2, 2).length);
		// The same frame again
		var frame = makeFrame(3, 2, 0, colors);
		picture.setFrame(frame);
		picture.clear();
		picture.setFrame(frame);
		Assert.equals(colors(2, 1), picture.getBitmapData().getPixel(2, 1));
	}

	#if !js
	public function test_pictureOfSameData()
	{
		// Lime writes each frame into the same data, which may be larger than the frame
		var picture = new VideoPicture();
		var frame = makeFrame(4, 3, 0, colors);
		picture.setFrame(frame);
		var bitmapData = picture.getBitmapData();
		Assert.isFalse(bitmapData.transparent);
		var version = bitmapData.image.version;
		picture.setFrame(frame);
		Assert.isTrue(bitmapData == picture.getBitmapData());
		// What was drawn before has to be read again
		Assert.equals(version + 1, bitmapData.image.version);

		frame.width = 2;
		picture.setFrame(frame);
		Assert.equals("2x3", picture.getBitmapData().width + "x" + picture.getBitmapData().height);
		Assert.equals(colors(2, 0), picture.getBitmapData().getPixel(0, 1));
		frame.height = 2;
		picture.setFrame(frame);
		Assert.equals("2x2", picture.getBitmapData().width + "x" + picture.getBitmapData().height);
	}

	@:access(openfl.display.CairoRenderer)
	@:access(openfl.display.DisplayObject)
	public function test_cairo()
	{
		// A red and a blue pixel, each 4 by 4 pixels large
		var camera = open();
		var video = new Video(8, 4);
		video.attachCamera(camera);
		@:privateAccess camera.__addFrame(makeFrame(2, 1, 0, function(x, y) return x == 0 ? 0xFF0000 : 0x0000FF));
		video.__renderable = true;
		video.__worldAlpha = 1;
		video.__renderTransform.setTo(1, 0, 0, 1, 1, 0);

		function render(allowSmoothing:Bool = true):String
		{
			var image = new BitmapData(10, 5, true, 0);
			var renderer = new CairoRenderer(new Cairo(CairoImageSurface.fromImage(image.image)));
			renderer.__allowSmoothing = allowSmoothing;
			CairoVideo.render(video, renderer);
			return [
				for (x in [0, 1, 4, 5, 8, 9])
				{
					var color = image.getPixel32(x, 3);
					var alpha = color >>> 24;
					var name = color & 0xFFFFFF == 0xFF0000 ? "R" : color & 0xFFFFFF == 0x0000FF ? "B" : "mixed";
					alpha == 0 ? "-" : alpha == 0xFF ? name : name + "/" + Math.round(255 / alpha);
				}
			].join(" ");
		}

		Assert.equals("- R R B B -", render());
		Assert.equals("- R R B B -", render(false));
		video.smoothing = true;
		Assert.equals("- R R B B -", render(false));
		// Near its edges a smooth picture fades out as well
		Assert.equals("mixed", render().split(" ")[2].split("/")[0]);
		video.smoothing = false;
		video.__worldAlpha = 0.5;
		Assert.equals("- R/2 R/2 B/2 B/2 -", render());
		video.__worldAlpha = 0;
		Assert.equals("- - - - - -", render());
		video.__worldAlpha = 1;
		video.__renderable = false;
		Assert.equals("- - - - - -", render());
		video.__renderable = true;
		video.clear();
		Assert.equals("- - - - - -", render());
	}

	public function test_mask()
	{
		// A picture fills the whole object
		var camera = open();
		var video = new Video(40, 30);
		video.x = 10;
		video.attachCamera(camera);
		@:privateAccess camera.__addFrame(makeFrame(8, 4, 0, colors));
		var red = new Sprite();
		red.graphics.beginFill(0xFF0000);
		red.graphics.drawRect(0, 0, 100, 100);
		red.mask = video;
		var parent = new Sprite();
		parent.addChild(red);
		parent.addChild(video);
		var image = new BitmapData(100, 100, true, 0);
		image.draw(parent);
		for (point in [[12, 2], [48, 28]])
			Assert.equals("FFFF0000", StringTools.hex(image.getPixel32(point[0], point[1])), "at " + point);
		for (point in [[8, 2], [52, 2], [12, 32]])
			Assert.equals(0, image.getPixel32(point[0], point[1]), "at " + point);
	}

	public function test_3D()
	{
		// As the same picture in a Bitmap object is drawn
		var camera = open();
		var video = new Video(80, 40);
		video.attachCamera(camera);
		@:privateAccess camera.__addFrame(makeFrame(8, 4, 0, colors));
		var bitmap = new Bitmap(@:privateAccess camera.__picture.getBitmapData().clone());
		bitmap.scaleX = bitmap.scaleY = 10;
		var images = [];
		for (object in ([video, bitmap] : Array<DisplayObject>))
		{
			var parent = new Sprite();
			parent.addChild(object);
			object.x = 10;
			object.rotationY = 40;
			var image = new BitmapData(100, 60, true, 0);
			image.draw(parent);
			images.push(image);
		}
		Assert.equals(0, images[0].compare(images[1]));
		Assert.equals(colors(0, 0), images[0].getPixel(12, 2));
		Assert.equals(0, images[0].getPixel32(85, 2));
	}

	public function test_brightness()
	{
		// Green counts twice, and the points are in the middle of equal parts of the picture
		var picture = new VideoPicture();
		picture.setFrame(makeFrame(4, 3, 0, function(x, y) return ((x * 40) << 16) | ((y * 50) << 8) | 80));
		Assert.equals("20 30 40 50, 45 55 65 75, 70 80 90 100", [
			for (y in 0...3) picture.getBrightness(4, 3).slice(y * 4, y * 4 + 4).join(" ")
		].join(", "));
		Assert.equals("30 50 80 100", picture.getBrightness(2, 2).join(" "));
		Assert.equals("65", picture.getBrightness(1, 1).join(" "));
	}

	public function test_video()
	{
		var camera = open();
		var video = new Video(8, 6);
		video.attachCamera(camera);
		Assert.equals(0, video.videoWidth);
		Assert.equals(0, draw(video, 8, 6).getPixel32(0, 0));

		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0, colors));
		Assert.equals(4, video.videoWidth);
		Assert.equals(3, video.videoHeight);

		// The picture fills the object, whatever its own size is
		var image = draw(video, 9, 7);
		Assert.equals(0xFF000000 | colors(0, 0), image.getPixel32(0, 0));
		Assert.equals(0xFF000000 | colors(0, 0), image.getPixel32(1, 1));
		Assert.equals(0xFF000000 | colors(1, 1), image.getPixel32(2, 2));
		Assert.equals(0xFF000000 | colors(3, 2), image.getPixel32(7, 5));
		Assert.equals(0, image.getPixel32(8, 5));
		Assert.equals(0, image.getPixel32(7, 6));

		// Only a new picture is drawn again
		@:privateAccess
		{
			video.__renderable = true;
			video.__enterFrame(0);
			video.__renderDirty = false;
			video.__enterFrame(0);
			Assert.isFalse(video.__renderDirty);
			camera.__addFrame(makeFrame(4, 3, 0, colors));
			video.__renderable = false;
			video.__enterFrame(0);
			Assert.isFalse(video.__renderDirty);
			video.__renderable = true;
			video.__enterFrame(0);
			Assert.isTrue(video.__renderDirty);

			var other = new Video();
			other.__renderable = true;
			other.__renderDirty = false;
			other.__enterFrame(0);
			Assert.isFalse(other.__renderDirty);
		}

		// clear() hides it until there is another
		video.clear();
		Assert.equals(0, draw(video, 8, 6).getPixel32(0, 0));
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0.1, colors));
		Assert.equals(0xFF000000 | colors(0, 0), draw(video, 8, 6).getPixel32(0, 0));

		// The last picture stays without the camera
		video.attachCamera(null);
		@:privateAccess camera.__addFrame(makeFrame(4, 3, 0.2, function(x, y) return 0));
		Assert.equals(0xFF000000 | colors(3, 2), draw(video, 8, 6).getPixel32(7, 5));
		Assert.equals(4, video.videoWidth);
		video.clear();
		Assert.equals(0, draw(video, 8, 6).getPixel32(7, 5));
	}
	#end
	#end
}

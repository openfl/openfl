package;

import openfl.display.BitmapData;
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
import lime.media.CameraInput;
import lime.media.CameraInputDevice;
import lime.media.VideoFrame;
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
		#else
		Assert.isFalse(Camera.isSupported);
		#end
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

	private function draw(video:Video, width:Int, height:Int):BitmapData
	{
		var bitmapData = new BitmapData(width, height, true, 0);
		bitmapData.draw(video);
		return bitmapData;
	}

	#if !js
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

package;

import haxe.Timer;
import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.Stage;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.StageVideoAvailabilityEvent;
import openfl.events.StageVideoEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.media.SoundTransform;
import openfl.media.StageVideo;
import openfl.media.Video;
import openfl.net.NetConnection;
import openfl.net.NetStream;
import openfl.net.NetStreamAppendBytesAction;
import openfl.utils.AGALMiniAssembler;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import lime.graphics.RenderContext;
import openfl.display.Sprite;
import openfl.display.Window;
#if (js && html5)
import js.Browser;
import js.html.CanvasElement;
import openfl.display.CanvasRenderer;
import openfl.display.DisplayObject;
import openfl.display.DOMRenderer;
#else
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoImageSurface;
import openfl.display.CairoRenderer;
#end
#end

/**
	The expected values were read from Adobe AIR 32. How it draws `zoom` and `pan` is from the ActionScript 3.0 reference,
	since AIR draws neither on a machine without a graphics card.
**/
#if !flash
@:access(lime.graphics.RenderContext)
@:access(lime.ui.Window)
@:access(openfl.display.CairoRenderer)
@:access(openfl.display.CanvasRenderer)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DisplayObjectRenderer)
@:access(openfl.display.DOMRenderer)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
#end
class StageVideoTest extends Test
{
	#if !flash
	#if (js && html5)
	private var canvas:CanvasElement;
	#else
	private var bitmapData:BitmapData;
	#end
	private var context:RenderContext;
	#end
	private var stage:Stage;
	private var stageVideo:StageVideo;
	private var stream:NetStream;

	#if flash
	// The first streams of an application that has only just begun play nothing
	@:timeout(5000)
	public function setupClass(async:Async):Void
	{
		Timer.delay(function() async.done(), 1000);
	}
	#end

	public function setup():Void
	{
		#if flash
		stage = Lib.current.stage;
		#else
		if (stage == null)
		{
			stage = Lib.current.stage;
			if (stage == null || stage.__renderer == null) createStage();
		}
		#end
		stageVideo = stage.stageVideos[0];

		var connection = new NetConnection();
		connection.connect(null);
		stream = new NetStream(connection);
		stream.soundTransform = new SoundTransform(0);
		stream.client = {};
	}

	public function teardown():Void
	{
		for (stageVideo in stage.stageVideos)
		{
			stageVideo.attachNetStream(null);
			stageVideo.depth = 0;
			stageVideo.pan = new Point();
			stageVideo.viewPort = new Rectangle();
			stageVideo.zoom = new Point(1, 1);
		}
		stream.close();
	}

	#if !flash
	// A stage that draws into a picture, for tests that run without a window
	private function createStage():Void
	{
		var window:Window = Type.createEmptyInstance(Window);
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		window.onRender = new lime.app.Event<RenderContext->Void>();
		stage = new Stage(window, 0x000080);
		window.stage = stage;
		context = new RenderContext();

		#if (js && html5)
		canvas = cast Browser.document.createElement("canvas");
		canvas.width = 400;
		canvas.height = 300;
		stage.__renderer = new CanvasRenderer(canvas.getContext2d());
		#else
		bitmapData = new BitmapData(400, 300, true, 0);
		context.cairo = new Cairo(CairoImageSurface.fromImage(bitmapData.image));
		stage.__renderer = new CairoRenderer(context.cairo);
		#end

		stage.__renderer.__stage = stage;
		stage.__renderer.__worldTransform = stage.__displayMatrix;
	}

	private function getPixel(x:Int, y:Int):Int
	{
		if (context == null)
		{
			return stage.window.readPixels(new lime.math.Rectangle(x, y, 1, 1)).getPixel32(0, 0, ARGB32) & 0xFFFFFF;
		}

		#if (js && html5)
		var data = canvas.getContext2d().getImageData(x, y, 1, 1).data;
		return (data[0] << 16) | (data[1] << 8) | data[2];
		#else
		return bitmapData.getPixel(x, y);
		#end
	}
	#end

	private function check<T:Error>(type:Class<T>, id:Int, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail("no error", pos);
		}
		catch (e:Dynamic)
		{
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (e, type), Std.string(e), pos);
			Assert.equals(id, (e : Error).errorID, pos);
		}
	}

	// Goes on when something is so, or after some seconds
	private function wait(isSo:Void->Bool, goOn:Void->Void, seconds:Float = 20):Void
	{
		var end = Timer.stamp() + seconds;
		var timer = new Timer(10);
		timer.run = function()
		{
			#if !flash
			#if (sys && haxe_ver >= 4.2)
			@:privateAccess sys.thread.Thread.processEvents();
			#end
			// Without an application, nothing else makes frames
			if (context != null) stage.__onLimeRender(context);
			// A window swaps two pictures, and the one that is read is the older one
			else stage.__setRenderDirty();
			#end

			if (isSo() || Timer.stamp() > end)
			{
				timer.stop();
				goOn();
			}
		}
	}

	private function waitFor(seconds:Float, goOn:Void->Void):Void
	{
		var time = Timer.stamp();
		var frames = 0;
		var onFrame = function(_) frames++;
		stage.addEventListener(Event.ENTER_FRAME, onFrame);
		// Also as many frames as put a change into both pictures of a window, which can take longer on a busy machine
		wait(function() return Timer.stamp() > time + seconds && frames > 3, function()
		{
			stage.removeEventListener(Event.ENTER_FRAME, onFrame);
			goOn();
		});
	}

	private function play():Void
	{
		stream.play(null);
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		stream.appendBytes(SampleVideo.video());
	}

	#if flash
	public function test_new():Void
	{
		check(ArgumentError, 2012, function() Type.createInstance(StageVideo, []));
	}
	#end

	public function test_defaults():Void
	{
		Assert.equals(8, stage.stageVideos.length);
		for (stageVideo in stage.stageVideos)
		{
			Assert.equals(0, stageVideo.depth);
			Assert.equals("(x=0, y=0)", stageVideo.pan.toString());
			Assert.equals(0, stageVideo.videoHeight);
			Assert.equals(0, stageVideo.videoWidth);
			Assert.equals("(x=0, y=0, w=0, h=0)", stageVideo.viewPort.toString());
			Assert.equals("(x=1, y=1)", stageVideo.zoom.toString());
			Assert.isTrue(stageVideo.colorSpaces.indexOf("BT.601") != -1);
			Assert.isTrue(stageVideo.colorSpaces.indexOf("BT.709") != -1);
		}
		Assert.equals(stageVideo, stage.stageVideos[0]);
		Assert.notEquals(stageVideo, stage.stageVideos[1]);
	}

	public function test_viewPort():Void
	{
		for (values in ([
			[10, 20, 300, 200], [-8192, 8191, 0, 0], [8191, -8192, 1, 1], [1.5, 2.7, 3.2, 4.9], [0, 0, 8191, 8191], [0, 0, 0, 10]] : Array<Array<Float>>))
		{
			var rect = new Rectangle(values[0], values[1], values[2], values[3]);
			stageVideo.viewPort = rect;
			Assert.isTrue(rect.equals(stageVideo.viewPort));
		}

		// It is a copy each way
		var rect = new Rectangle(1, 2, 3, 4);
		stageVideo.viewPort = rect;
		rect.x = 5;
		stageVideo.viewPort.y = 6;
		Assert.equals("(x=1, y=2, w=3, h=4)", stageVideo.viewPort.toString());

		for (values in ([
			[-8193, 0, 1, 1], [8192, 0, 1, 1], [0, -8193, 1, 1], [0, 8192, 1, 1], [0, 0, 8192, 1], [0, 0, 1, 8192], [8191.5, 0, 1, 1], [0, 0, 8191.5, 1]] : Array<Array<Float>>))
		{
			check(RangeError, 2006, function() stageVideo.viewPort = new Rectangle(values[0], values[1], values[2], values[3]));
		}
		for (values in ([
			[0, 0, -5, 6], [0, 0, 1, -0.5], [Math.NaN, 0, 1, 1], [0, Math.NaN, 1, 1], [0, 0, Math.NaN, 1], [0, 0, 1, Math.NaN],
			[0, 0, Math.POSITIVE_INFINITY, 1], [0, Math.POSITIVE_INFINITY, 1, 1]] : Array<Array<Float>>))
		{
			check(RangeError, 2004, function() stageVideo.viewPort = new Rectangle(values[0], values[1], values[2], values[3]));
		}
		check(TypeError, 2007, function() stageVideo.viewPort = null);
		Assert.equals("(x=1, y=2, w=3, h=4)", stageVideo.viewPort.toString());
	}

	public function test_zoom():Void
	{
		for (values in ([[2, 3], [16, 16], [1, 1], [1, 15.5]] : Array<Array<Float>>))
		{
			stageVideo.zoom = new Point(values[0], values[1]);
			Assert.isTrue(stageVideo.zoom.equals(new Point(values[0], values[1])));
		}

		var zoom = new Point(3, 3);
		stageVideo.zoom = zoom;
		zoom.x = 4;
		stageVideo.zoom.x = 9;
		Assert.equals("(x=3, y=3)", stageVideo.zoom.toString());

		for (values in ([[0.99, 1], [1, 0.5], [16.5, 1], [1, 17], [-1, 1], [0, 0]] : Array<Array<Float>>))
		{
			check(RangeError, 2006, function() stageVideo.zoom = new Point(values[0], values[1]));
		}
		for (values in ([[Math.NaN, 1], [1, Math.NaN], [1, Math.POSITIVE_INFINITY]] : Array<Array<Float>>))
		{
			check(RangeError, 2004, function() stageVideo.zoom = new Point(values[0], values[1]));
		}
		check(TypeError, 2007, function() stageVideo.zoom = null);
		Assert.equals("(x=3, y=3)", stageVideo.zoom.toString());
	}

	public function test_pan():Void
	{
		for (values in ([[1, -1], [-1, 1], [0.5, 0.5], [0, 0]] : Array<Array<Float>>))
		{
			stageVideo.pan = new Point(values[0], values[1]);
			Assert.isTrue(stageVideo.pan.equals(new Point(values[0], values[1])));
		}

		var pan = new Point(0.25, 0.5);
		stageVideo.pan = pan;
		pan.x = 1;
		stageVideo.pan.x = 1;
		Assert.equals("(x=0.25, y=0.5)", stageVideo.pan.toString());

		for (values in ([[1.01, 0], [0, -1.01], [-1.001, 0], [0, 1.001]] : Array<Array<Float>>))
		{
			check(RangeError, 2006, function() stageVideo.pan = new Point(values[0], values[1]));
		}
		for (values in ([[Math.NaN, 0], [0, Math.NaN]] : Array<Array<Float>>))
		{
			check(RangeError, 2004, function() stageVideo.pan = new Point(values[0], values[1]));
		}
		check(TypeError, 2007, function() stageVideo.pan = null);
		Assert.equals("(x=0.25, y=0.5)", stageVideo.pan.toString());
	}

	public function test_depth():Void
	{
		for (value in [5, -5, 100000, 0])
		{
			stageVideo.depth = value;
			Assert.equals(value, stageVideo.depth);
			Assert.equals(stageVideo, stage.stageVideos[0]);
		}
	}

	#if !flash
	@:access(openfl.media.StageVideo)
	public function test_order():Void
	{
		var layer = stage.__getStageVideoLayer();
		Assert.isTrue(layer.isEmpty);
		var streams = [];
		for (i in 0...4)
		{
			var connection = new NetConnection();
			connection.connect(null);
			var stream = new NetStream(connection);
			streams.push(stream);
			// The later ones are attached first
			stage.stageVideos[3 - i].attachNetStream(stream);
		}
		Assert.isFalse(layer.isEmpty);

		function order():String
		{
			return [
				for (i in 0...layer.numChildren)
					[for (j in 0...8) if (stage.stageVideos[j].__frame == layer.getChildAt(i)) j].join("")
			].join(" ");
		}

		Assert.equals("0 1 2 3", order());
		stage.stageVideos[0].depth = 5;
		Assert.equals("1 2 3 0", order());
		stage.stageVideos[2].depth = -1;
		Assert.equals("2 1 3 0", order());
		stage.stageVideos[3].depth = 5;
		Assert.equals("2 1 0 3", order());
		stage.stageVideos[1].attachNetStream(null);
		Assert.equals("2 0 3", order());
		// What is not shown keeps its depth for later
		stage.stageVideos[1].depth = 9;
		Assert.equals("2 0 3", order());
		stage.stageVideos[1].attachNetStream(streams[2]);
		Assert.equals("2 0 3 1", order());
		Assert.isTrue(stage.stageVideos[1].__video.smoothing);
		for (i in 0...4)
		{
			Assert.isTrue(stage.stageVideos[i].__isAttached);
			stage.stageVideos[i].attachNetStream(null);
			Assert.isFalse(stage.stageVideos[i].__isAttached);
		}
		stage.stageVideos[0].attachCamera(null);
		Assert.isTrue(layer.isEmpty);
		Assert.equals(0, layer.numChildren);

		// A program that shows none has no layer to draw
		if (context != null)
		{
			stage.__stageVideoLayer = null;
			stage.__setRenderDirty();
			stage.__onLimeRender(context);
			Assert.isNull(stage.__stageVideoLayer);
			stage.__stageVideoLayer = layer;
		}
	}
	#end

	#if (neko && lime >= "8.4.0")
	public function test_unavailable():Void
	{
		// Only Neko lets a test take the place of a static method
		var getter = Reflect.field(lime.media.VideoSource, "get_isSupported");
		Reflect.setField(lime.media.VideoSource, "get_isSupported", function() return false);
		var events:Array<StageVideoAvailabilityEvent> = [];
		var listener = function(event) events.push(event);
		stage.addEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, listener);
		stage.__dispatchStageVideoAvailability();
		Assert.equals(0, stage.stageVideos.length);
		Reflect.setField(lime.media.VideoSource, "get_isSupported", getter);
		// The driver depends on how the application draws
		var context3D = stage.context3D;
		Reflect.setField(stage, "context3D", null);
		stage.__dispatchStageVideoAvailability();
		var renderer = stage.__renderer;
		stage.__renderer = null;
		Assert.equals(0, stage.stageVideos.length);
		stage.__renderer = renderer;
		Reflect.setField(stage, "context3D", {driverInfo: "OpenGL"});
		stage.__dispatchStageVideoAvailability();
		Reflect.setField(stage, "context3D", context3D);
		stage.removeEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, listener);
		stage.__stageVideoListenerAdded = false;

		Assert.equals("unavailable unavailable", events[0].availability + " " + events[0].reason);
		Assert.equals("available noError", events[1].availability + " " + events[1].reason);
		Assert.equals("software", events[1].driver);
		Assert.equals("OpenGL", events[2].driver);
	}
	#end

	@:timeout(60000)
	public function test_availability(async:Async):Void
	{
		var events:Array<StageVideoAvailabilityEvent> = [];
		var listener = function(event) events.push(event);
		stage.addEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, listener);
		// Not at once
		Assert.equals(0, events.length);

		wait(function() return events.length > 0, function()
		{
			Assert.equals(1, events.length);
			Assert.equals("stageVideoAvailability", events[0].type);
			Assert.isFalse(events[0].bubbles);
			Assert.isFalse(events[0].cancelable);
			Assert.equals(stage, events[0].target);
			Assert.equals("available", events[0].availability);
			Assert.equals("noError", events[0].reason);
			Assert.notNull(events[0].driver);

			// Another listener is told too, and so is the first one again
			var others = 0;
			var other = function(_) others++;
			stage.addEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, other);
			wait(function() return others > 0, function()
			{
				Assert.equals(1, others);
				Assert.equals(2, events.length);

				// No more without another one, and none for the listeners of other events
				var resize = function(_) {};
				stage.addEventListener(Event.RESIZE, resize);
				waitFor(0.1, function()
				{
					Assert.equals(1, others);
					Assert.equals(2, events.length);
					stage.removeEventListener(Event.RESIZE, resize);
					stage.removeEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, listener);
					stage.removeEventListener(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, other);
					async.done();
				});
			});
		});
	}

	@:timeout(60000)
	public function test_attachNetStream(async:Async):Void
	{
		var events:Array<StageVideoEvent> = [];
		var sizes = [];
		var listener = function(event:StageVideoEvent)
		{
			events.push(event);
			var shown = cast(event.target, StageVideo);
			sizes.push(shown.videoWidth + "x" + shown.videoHeight);
		};
		var second = stage.stageVideos[1];
		stageVideo.addEventListener(StageVideoEvent.RENDER_STATE, listener);
		second.addEventListener(StageVideoEvent.RENDER_STATE, listener);

		stageVideo.attachNetStream(stream);
		Assert.equals(0, stageVideo.videoWidth);
		play();

		wait(function() return events.length > 0, function()
		{
			Assert.equals("320x180", sizes.join(" "));
			Assert.equals("renderState", events[0].type);
			Assert.equals(stageVideo, events[0].target);
			Assert.equals("software", events[0].status);
			Assert.isFalse(events[0].bubbles);
			Assert.isFalse(events[0].cancelable);

			// Another one takes it
			second.attachNetStream(stream);
			Assert.equals(320, second.videoWidth);
			Assert.equals(180, second.videoHeight);
			Assert.equals(0, stageVideo.videoWidth);
			Assert.equals(0, stageVideo.videoHeight);
			Assert.equals(1, events.length);

			wait(function() return events.length > 1, function()
			{
				Assert.equals("320x180 320x180", sizes.join(" "));
				Assert.equals(second, events[events.length - 1].target);

				// It says so again when it comes back
				stageVideo.attachNetStream(null);
				Assert.equals(320, second.videoWidth);
				stageVideo.attachNetStream(stream);
				Assert.equals(320, stageVideo.videoWidth);
				Assert.equals(0, second.videoWidth);

				wait(function() return events.length > 2, function()
				{
					Assert.equals(3, events.length);
					Assert.equals(stageVideo, events[events.length - 1].target);

					// The one that it shows already is nothing new
					stageVideo.attachNetStream(stream);
					Assert.equals(320, stageVideo.videoWidth);
					waitFor(0.1, function()
					{
						Assert.equals(3, events.length);

						// The size stays, and the next video tells its own, which is the same here
						stream.close();
						Assert.equals(320, stageVideo.videoWidth);
						waitFor(0.1, function()
						{
							Assert.equals(320, stageVideo.videoWidth);
							play();

							wait(function() return events.length > 3, function()
							{
								Assert.equals(4, events.length);
								Assert.equals(stageVideo, events[events.length - 1].target);
								Assert.equals(320, stageVideo.videoWidth);

								// A Video object takes it too, and loses it
								var video = new Video();
								video.attachNetStream(stream);
								Assert.equals(320, video.videoWidth);
								Assert.equals(0, stageVideo.videoWidth);
								stageVideo.attachNetStream(stream);
								Assert.equals(320, stageVideo.videoWidth);
								Assert.equals(0, video.videoWidth);
								stageVideo.attachCamera(null);
								Assert.equals(0, stageVideo.videoWidth);

								stageVideo.removeEventListener(StageVideoEvent.RENDER_STATE, listener);
								second.removeEventListener(StageVideoEvent.RENDER_STATE, listener);
								async.done();
							});
						});
					});
				});
			});
		});
	}

	#if !flash
	@:timeout(60000)
	public function test_draw(async:Async):Void
	{
		var other = new NetStream(connect());
		other.client = {};
		var second = stage.stageVideos[1];
		for (item in [stream, other])
		{
			item.play(null);
			item.pause();
			item.appendBytes(SampleVideo.video());
		}

		// The same picture as a Video object shows
		var video = new Video(320, 180);
		video.smoothing = true;
		video.attachNetStream(stream);

		wait(function() return stream.decodedFrames > 0 && other.decodedFrames > 0, function()
		{
			var picture = new BitmapData(320, 180, false, 0);
			picture.draw(video);

			var background = getPixel(5, 5);
			var points = [[50, 20], [160, 90], [250, 100], [100, 150]];
			stageVideo.viewPort = new Rectangle(20, 30, 320, 180);
			stageVideo.attachNetStream(stream);

			var draw = function(goOn:Void->Void) waitFor(0.1, goOn);
			// Whether a point of the picture is where it should be, for a size and a place of all of the picture
			var checkPoints = function(x:Float, y:Float, scale:Float, pos:haxe.PosInfos)
			{
				for (point in points)
				{
					var px = Std.int(x + point[0] * scale);
					var py = Std.int(y + point[1] * scale);
					if (stageVideo.viewPort.contains(px, py))
					{
						var expected = picture.getPixel(point[0], point[1]);
						var actual = getPixel(px, py);
						Assert.isTrue(isNear(expected, actual, 12), StringTools.hex(actual, 6) + " at " + point[0] + ", " + point[1], pos);
					}
				}
			};
			var checkPicture = function(x:Float, y:Float, scale:Float, ?pos:haxe.PosInfos) checkPoints(x, y, scale, pos);

			draw(function()
			{
				checkPicture(20, 30, 1);
				Assert.equals(background, getPixel(18, 28));
				Assert.equals(background, getPixel(342, 212));
				Assert.notEquals(background, getPixel(22, 32));

				// Half of the size in a corner, and then twice as large as its place
				stageVideo.viewPort = new Rectangle(40, 60, 160, 90);
				draw(function()
				{
					checkPicture(40, 60, 0.5);
					Assert.equals(background, getPixel(202, 100));

					stageVideo.zoom = new Point(2, 2);
					draw(function()
					{
						checkPicture(-40, 15, 1);
						Assert.equals(background, getPixel(38, 100));
						Assert.equals(background, getPixel(202, 100));
						Assert.equals(background, getPixel(100, 58));
						Assert.equals(background, getPixel(100, 152));

						stageVideo.pan = new Point(-1, 1);
						draw(function()
						{
							checkPicture(40, -30, 1);

							stageVideo.pan = new Point(1, -1);
							draw(function()
							{
								checkPicture(-120, 60, 1);
								draw_order(async, second, other, background, draw);
							});
						});
					});
				});
			});
		});
	}

	// Which StageVideo object is in front, and that the display list is
	private function draw_order(async:Async, second:StageVideo, other:NetStream, background:Int, draw:(Void->Void)->Void):Void
	{
		// The second one is told by the color of another place of the picture
		stageVideo.pan = new Point();
		stageVideo.zoom = new Point(1, 1);
		stageVideo.viewPort = new Rectangle(0, 0, 320, 180);
		second.viewPort = new Rectangle(0, 0, 320, 180);
		second.zoom = new Point(16, 16);
		second.pan = new Point(-0.771, -0.837);
		second.attachNetStream(other);

		draw(function()
		{
			var secondColor = getPixel(250, 100);
			second.depth = -1;
			draw(function()
			{
				var firstColor = getPixel(250, 100);
				Assert.isFalse(isNear(firstColor, secondColor, 60));

				second.depth = 0;
				draw(function()
				{
					Assert.isTrue(isNear(secondColor, getPixel(250, 100), 2));
					stageVideo.depth = 1;

					var sprite = new Sprite();
					sprite.graphics.beginFill(0x00FF00);
					sprite.graphics.drawRect(100, 100, 50, 50);
					stage.addChild(sprite);
					draw(function()
					{
						Assert.isTrue(isNear(firstColor, getPixel(250, 100), 2));
						Assert.equals(0x00FF00, getPixel(120, 120));

						// It leaves nothing behind
						stageVideo.attachNetStream(null);
						second.attachNetStream(null);
						draw(function()
						{
							Assert.equals(background, getPixel(250, 100));
							Assert.equals(0x00FF00, getPixel(120, 120));
							stage.removeChild(sprite);
							other.close();
							async.done();
						});
					});
				});
			});
		});
	}

	// A Video object and a video texture, over a StageVideo object
	@:timeout(60000)
	public function test_draw_others(async:Async):Void
	{
		var other = new NetStream(connect());
		other.client = {};
		var third = new NetStream(connect());
		third.client = {};
		for (item in [stream, other, third])
		{
			item.play(null);
			item.pause();
			item.appendBytes(SampleVideo.video());
		}

		var video = new Video(160, 90);
		video.smoothing = true;
		video.x = 200;
		video.y = 150;
		video.attachNetStream(other);
		stage.addChild(video);

		wait(function() return stream.decodedFrames > 0 && other.decodedFrames > 0 && third.decodedFrames > 0, function()
		{
			var picture = new BitmapData(160, 90, false, 0);
			picture.draw(video);
			stageVideo.viewPort = new Rectangle(0, 0, 320, 180);
			stageVideo.zoom = new Point(16, 16);
			stageVideo.attachNetStream(stream);

			waitFor(0.2, function()
			{
				var color = getPixel(100, 100);
				for (point in [[25, 10], [80, 45], [125, 50], [50, 75]])
				{
					Assert.isTrue(isNear(picture.getPixel(point[0], point[1]), getPixel(200 + point[0], 150 + point[1]), 12), "at " + point);
				}

				var finish = function()
				{
					stage.removeChild(video);
					other.close();
					third.close();
					async.done();
				};
				if (stage.context3D == null)
				{
					finish();
					return;
				}

				drawTexture(third, function()
				{
					for (point in [[25, 10], [80, 45], [125, 50], [50, 75]])
					{
						Assert.isTrue(isNear(picture.getPixel(point[0], point[1]), getPixel(10 + point[0], 20 + point[1]), 12), "at " + point);
						Assert.isTrue(isNear(picture.getPixel(point[0], point[1]), getPixel(200 + point[0], 150 + point[1]), 12), "at " + point);
					}
					// Beside the Stage3D object
					Assert.isTrue(isNear(color, getPixel(180, 100), 12));

					// A frame with nothing new but the Stage3D object keeps the videos
					var context3D = stage.stage3Ds[0].context3D;
					context3D.clear(0, 0, 1);
					context3D.present();
					stage.__renderDirty = false;
					stage.__onLimeRender(stage.window.context);
					Assert.equals(0x0000FF, getPixel(100, 60));
					Assert.isTrue(isNear(color, getPixel(180, 100), 12));
					context3D.dispose();
					finish();
				});
			});
		});
	}

	// Shows a stream with a video texture at (10,20), 160 by 90 pixels large
	private function drawTexture(stream:NetStream, goOn:Void->Void):Void
	{
		var stage3D = stage.stage3Ds[0];
		stage3D.x = 10;
		stage3D.y = 20;

		var onCreate = null;
		onCreate = function(_)
		{
			stage3D.removeEventListener(Event.CONTEXT3D_CREATE, onCreate);
			var context3D = stage3D.context3D;
			context3D.configureBackBuffer(160, 90, 0, false);

			var isReady = false;
			var texture = context3D.createVideoTexture();
			texture.addEventListener(Event.TEXTURE_READY, function(_) isReady = true);
			texture.attachNetStream(stream);
			Assert.equals(320, texture.videoWidth);
			Assert.equals(180, texture.videoHeight);

			var assembler = new AGALMiniAssembler();
			var program = context3D.createProgram();
			program.upload(assembler.assemble("vertex", "mov op, va0\nmov v0, va1"),
				assembler.assemble("fragment", "tex oc, v0, fs0 <2d, linear, nomip, clamp>"));
			var vertices = context3D.createVertexBuffer(4, 5);
			vertices.uploadFromVector(Vector.ofArray(([-1, -1, 0, 0, 1, 1, -1, 0, 1, 1, -1, 1, 0, 0, 0, 1, 1, 0, 1, 0] : Array<Float>)), 0, 4);
			var indices = context3D.createIndexBuffer(6);
			indices.uploadFromVector(Vector.ofArray(([0, 1, 2, 2, 1, 3] : Array<UInt>)), 0, 6);

			context3D.clear();
			context3D.setProgram(program);
			context3D.setTextureAt(0, texture);
			context3D.setVertexBufferAt(0, vertices, 0, FLOAT_3);
			context3D.setVertexBufferAt(1, vertices, 3, FLOAT_2);
			context3D.drawTriangles(indices);
			context3D.present();

			waitFor(0.2, function()
			{
				Assert.isTrue(isReady);
				goOn();
			});
		};
		stage3D.addEventListener(Event.CONTEXT3D_CREATE, onCreate);
		stage3D.requestContext3D();
	}

	#if (js && html5)
	// There the browser puts the element of the video on the page, below those of the display list
	@:timeout(60000)
	public function test_draw_dom(async:Async):Void
	{
		if (context == null)
		{
			Assert.pass("The application has its renderer");
			async.done();
			return;
		}

		var element = Browser.document.createElement("div");
		element.style.cssText = "position: absolute; left: 0; top: 0; width: 400px; height: 300px";
		Browser.document.body.appendChild(element);
		var before = stage.__renderer;
		stage.__renderer = new DOMRenderer(element);
		stage.__renderer.__stage = stage;
		stage.__renderer.__worldTransform = stage.__displayMatrix;

		var sprite = new Sprite();
		sprite.graphics.beginFill(0x00FF00);
		sprite.graphics.drawRect(0, 0, 50, 50);
		sprite.x = 30;
		sprite.y = 40;
		stage.addChild(sprite);

		stageVideo.viewPort = new Rectangle(20, 30, 160, 90);
		stageVideo.attachNetStream(stream);
		play();
		wait(function() return stageVideo.videoWidth > 0, function()
		{
			waitFor(0.1, function()
			{
				var video = element.querySelector("video");
				var bounds = video.getBoundingClientRect();
				Assert.equals("20 30 160 90", [bounds.left, bounds.top, bounds.width, bounds.height].join(" "));
				var depth = element.querySelector("canvas").style.zIndex;
				Assert.isTrue(Std.parseInt(video.style.zIndex) < Std.parseInt(depth));

				sprite.x++;
				waitFor(0.1, function()
				{
					// Each frame counts from the beginning
					Assert.equals(depth, element.querySelector("canvas").style.zIndex);
					stageVideo.attachNetStream(null);
					waitFor(0.1, function()
					{
						Assert.isNull(element.querySelector("video"));
						Assert.notNull(element.querySelector("canvas"));

						stage.removeChild(sprite);
						stage.__renderer = before;
						DisplayObject.__supportDOM = false;
						element.remove();
						async.done();
					});
				});
			});
		});
	}
	#end

	private function isNear(a:Int, b:Int, distance:Int):Bool
	{
		for (shift in [0, 8, 16])
		{
			if (Math.abs(((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)) > distance) return false;
		}
		return true;
	}

	private function connect():NetConnection
	{
		var connection = new NetConnection();
		connection.connect(null);
		return connection;
	}
	#end
}

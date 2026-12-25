package;

#if (js && html5)
import haxe.io.Bytes;
import js.Browser;
import js.html.CanvasElement;
import openfl.display.CanvasRenderer;
import openfl.display.DisplayObject;
import openfl.display.DOMRenderer;
import openfl.display._internal.CanvasVideo;
import openfl.display._internal.DOMVideo;
import openfl.display3D.textures.VideoTexture;
import openfl.events.Event;
import openfl.events.NetStatusEvent;
import openfl.geom.Rectangle;
import openfl.media.SoundTransform;
import openfl.media.Video;
import openfl.media._internal.VideoPicture;
import openfl.net.NetConnection;
import openfl.net.NetStream;
#if (lime >= "8.4.0")
import openfl.net._internal.AppendPart;
#end
import utest.Assert;
import utest.Test;

/**
	What OpenFL tells the video element of a NetStream object, and how a
	Video object and a VideoTexture object show it. The element here only
	notes what it is told. NetStreamTest and StageVideoTest play real videos.
**/
@:access(openfl.display.CanvasRenderer)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.DOMRenderer)
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display3D.textures.VideoTexture)
@:access(openfl.media.Video)
@:access(openfl.net.NetStream)
class BrowserVideoTest extends Test
{
	private var codes:Array<String>;
	private var connection:NetConnection;
	private var element:Dynamic;
	private var log:Array<String>;
	private var stream:NetStream;

	public function setup():Void
	{
		log = [];
		codes = [];
		connection = new NetConnection();
		connection.connect(null);
		stream = new NetStream(connection);
		stream.client = {};
		stream.addEventListener(NetStatusEvent.NET_STATUS, function(event) codes.push(event.info.code));
		element = createElement();
		stream.__video = element;
	}

	private function createElement():Dynamic
	{
		var element:Dynamic = {
			currentTime: 0,
			duration: 2,
			paused: true,
			playbackRate: 1,
			readyState: 4,
			src: null,
			srcObject: null,
			videoHeight: 180,
			videoWidth: 320,
			volume: 1
		};
		element.addEventListener = function(type:String, _, _) log.push("add " + type);
		element.hasAttribute = function(name:String) return Reflect.field(element, name) != null;
		element.pause = function() log.push("pause");
		element.play = function() log.push("play");
		element.removeAttribute = function(name:String)
		{
			log.push("remove " + name);
			Reflect.setField(element, name, null);
		};
		// One that is not named as it was added stays
		element.removeEventListener = function(type:String, _, capture:Bool) log.push("forget " + type + (capture ? " of capture" : ""));
		return element;
	}

	private function takeLog():String
	{
		var result = log.join(", ");
		log = [];
		return result;
	}

	private function takeCodes():String
	{
		var result = [for (code in codes) code.substr("NetStream.".length)].join(" ");
		codes = [];
		return result;
	}

	public function test_interruptedPlay():Void
	{
		var failed:Dynamic->Void = null;
		element.play = function() return {then: function(_, onError) failed = onError};

		for (play in [function() stream.play("video.mp4"), function() stream.resume(), function() stream.togglePause()])
		{
			failed = null;
			play();
			// A pause or a close before the video began is no error, and another failure is still shown
			failed({name: "AbortError"});
			Assert.raises(function() failed(new js.html.DOMException("", "NotAllowedError")));
		}
	}

	public function test_play():Void
	{
		stream.soundTransform = new SoundTransform(0.5);
		Assert.equals(0.5, element.volume);
		element.volume = 1;
		// Nothing was played yet
		stream.seek(1);
		Assert.equals("", takeCodes());
		Assert.equals(0, element.currentTime);

		stream.play("video.mp4");
		Assert.equals("play", takeLog());
		Assert.equals("video.mp4", element.src);
		Assert.equals("video.mp4", stream.info.resourceName);
		Assert.equals(0.5, element.volume);
		stream.pause();
		Assert.equals("pause", takeLog());
		stream.resume();
		Assert.equals("play", takeLog());
		stream.togglePause();
		Assert.equals("play", takeLog());
		element.paused = false;
		stream.togglePause();
		Assert.equals("pause", takeLog());

		for (values in [[1, 1], [2, 2], [3, 2], [-1, 0]])
		{
			stream.seek(values[0]);
			Assert.equals(values[1], element.currentTime);
			Assert.equals("SeekStart.Notify", takeCodes());
		}

		stream.speed = 2;
		Assert.equals(2, element.playbackRate);
		element.playbackRate = 3;
		Assert.equals(3, stream.speed);

		stream.close();
		Assert.equals("pause", takeLog());
		Assert.equals("", element.src);
		Assert.isNull(stream.info.resourceName);
	}

	public function test_playOfObject():Void
	{
		var media:Dynamic = {};
		stream.play(media);
		Assert.isTrue(media == element.srcObject);
		Assert.isNull(element.src);
		Assert.isNull(stream.info.resourceName);
		stream.seek(1);
		Assert.equals("SeekStart.Notify", takeCodes());
		Assert.equals(1, element.currentTime);
	}

	public function test_events():Void
	{
		var told:Array<String> = [];
		var metaData:Dynamic = null;
		var status:Dynamic = null;
		stream.client = {
			onMetaData: function(value) metaData = value,
			onPlayStatus: function(value)
			{
				status = value;
				told.push(value.code.substr("NetStream.Play.".length));
			}
		};
		function say():Void
		{
			stream.video_onLoadStart(null);
			stream.video_onDurationChange(null);
			stream.video_onLoadMetaData(null);
			stream.video_onCanPlay(null);
			stream.video_onCanPlayThrough(null);
			stream.video_onPlaying(null);
			stream.video_onTimeUpdate(null);
			stream.video_onWaiting(null);
			stream.video_onStalled(null);
			stream.video_onSeeking(null);
			stream.video_onPause(null);
			stream.video_onError(null);
			stream.video_onEnd(null);
		}

		stream.play("video.mp4");
		element.currentTime = 0.5;
		say();
		Assert.equals("loadstart durationchange canplay canplaythrough playing timeupdate waiting stalled seeking pause error Complete", told.join(" "));
		Assert.equals("Play.Start Seek.Complete Play.Stop Play.Stop Play.Complete", takeCodes());
		Assert.equals("320 180 2", metaData.width + " " + metaData.height + " " + metaData.duration);
		Assert.equals("2 0.5 1", status.duration + " " + status.position + " " + status.speed);
		Assert.equals(0.5, stream.time);

		// The element may still have something to say when bytes play
		told = [];
		metaData = null;
		stream.play(null);
		say();
		Assert.equals("", told.join(" "));
		Assert.equals("", takeCodes());
		Assert.isNull(metaData);
		Assert.isNull(stream.info.metaData);
		Assert.equals(0, stream.time);

		// Nor is there anything to say after dispose()
		stream.play("video.mp4");
		stream.dispose();
		takeCodes();
		stream.video_onLoadMetaData(null);
		stream.video_onTimeUpdate(null);
		stream.video_onCanPlay(null);
		Assert.isNull(metaData);
		Assert.equals("", told.join(" "));
		Assert.equals(0, stream.time);

		// A client without the methods, or whose methods throw
		stream.__video = element;
		stream.client = {onMetaData: function(_) throw "it broke", onPlayStatus: function(_) throw "it broke"};
		stream.play("video.mp4");
		stream.video_onLoadMetaData(null);
		stream.video_onCanPlay(null);
		stream.client = {};
		stream.video_onLoadMetaData(null);
		stream.video_onCanPlay(null);
		Assert.equals(320, stream.info.metaData.width);
	}

	public function test_bytesLeaveElement():Void
	{
		stream.play("video.mp4");
		takeLog();
		stream.play(null);
		Assert.equals("pause, remove src", takeLog());
		stream.pause();
		stream.resume();
		stream.togglePause();
		Assert.equals("", takeLog());
		element.src = "video.mp4";
		takeCodes();
		stream.seek(1);
		Assert.equals(0, element.currentTime);
		stream.speed = 2;
		element.playbackRate = 3;
		Assert.equals(2, stream.speed);
	}

	public function test_sizeAfterDispose():Void
	{
		var video = new Video();
		video.attachNetStream(stream);
		Assert.equals("320 180", video.videoWidth + " " + video.videoHeight);
		stream.dispose();
		Assert.equals("0 0", video.videoWidth + " " + video.videoHeight);
	}

	public function test_dispose():Void
	{
		stream.dispose();
		Assert.equals("pause", takeLog());
		Assert.isNull(stream.__video);
		stream.close();
		stream.pause();
		stream.resume();
		stream.togglePause();
		stream.seek(1);
		stream.speed = 2;
		Assert.equals(2, stream.speed);
		stream.soundTransform = new SoundTransform(0.5);
		stream.play("video.mp4");
		Assert.isNull(stream.info.resourceName);
		stream.play(null);
		Assert.equals("", takeLog());
		stream.dispose();
		var video = new Video();
		video.attachNetStream(stream);
		Assert.equals("0 0", video.videoWidth + " " + video.videoHeight);
	}

	public function test_video():Void
	{
		var video = new Video();
		Assert.equals("0 0", video.videoWidth + " " + video.videoHeight);
		Assert.isNull(video.__getElement());
		Assert.equals(-1, video.__getPictureTime());
		video.__renderable = true;
		video.__renderDirty = false;
		video.__enterFrame(0);
		Assert.isFalse(video.__renderDirty);

		video.attachNetStream(stream);
		Assert.equals("play", takeLog());
		Assert.isTrue(element == video.__getElement());
		Assert.equals("320 180", video.videoWidth + " " + video.videoHeight);
		element.currentTime = 0.5;
		Assert.equals(0.5, video.__getPictureTime());

		// A video is another picture each time
		video.__renderDirty = false;
		video.__enterFrame(0);
		Assert.isTrue(video.__renderDirty);
		video.__renderDirty = false;
		video.__renderable = false;
		video.__enterFrame(0);
		Assert.isFalse(video.__renderDirty);

		// Until there is another picture, also at the beginning
		element.currentTime = 0;
		Assert.isFalse(video.__isCleared());
		video.clear();
		Assert.isTrue(video.__isCleared());
		element.currentTime = 0.5;
		Assert.isFalse(video.__isCleared());
		video.clear();
		Assert.isTrue(video.__isCleared());
		element.currentTime = 0.6;
		Assert.isFalse(video.__isCleared());

		// A closed stream does not play again for who shows it
		stream.close();
		takeLog();
		video.attachNetStream(stream);
		Assert.equals("", takeLog());

		// Appended bytes have an element of their own
		stream.play(null);
		takeLog();
		video.attachNetStream(null);
		video.attachNetStream(stream);
		Assert.equals("", takeLog());
		Assert.isNull(video.__getElement());
		Assert.equals("0 0", video.videoWidth + " " + video.videoHeight);
		var other:Dynamic = {currentTime: 1};
		stream.__picture.element = other;
		stream.__picture.width = 5;
		stream.__picture.height = 6;
		Assert.isTrue(other == video.__getElement());
		Assert.equals("5 6", video.videoWidth + " " + video.videoHeight);
	}

	// A WebGL context that notes what it is given
	private function createContext():Dynamic
	{
		var gl:Dynamic = {TEXTURE_2D: 1, RGBA: 2, UNSIGNED_BYTE: 3};
		gl.texImage2D = function(target, level, internalFormat, format, type, source:Dynamic)
		{
			log.push("image " + [target, level, internalFormat, format, type].join(" ") + " " + source.name);
		};
		var context:Dynamic = {gl: gl, __context: {webgl: gl}};
		context.get_gl = function() return gl;
		context.__bindGLTexture2D = function(id:Dynamic) log.push("bind " + id);
		context.createRectangleTexture = function(width:Int, height:Int, format:Dynamic, isTarget:Bool)
		{
			log.push("create " + width + " " + height + " " + isTarget);
			return {__textureID: "own", __context: context};
		};
		return context;
	}

	public function test_texture():Void
	{
		var context = createContext();
		var video = new Video();
		Assert.isNull(video.__getTexture(context));
		element.name = "video";
		video.attachNetStream(stream);
		takeLog();

		var texture = video.__getTexture(context);
		Assert.notNull(texture);
		Assert.equals("create 320 180 false, bind own, image 1 0 2 2 3 video", takeLog());
		// Once for each picture
		Assert.isTrue(texture == video.__getTexture(context));
		Assert.equals("", takeLog());
		element.currentTime = 0.5;
		Assert.isTrue(texture == video.__getTexture(context));
		Assert.equals("bind own, image 1 0 2 2 3 video", takeLog());

		// The texture of a context that was lost goes with it
		var lost = context;
		context = createContext();
		Assert.isFalse(texture == video.__getTexture(context));
		Assert.equals("create 320 180 false, bind own, image 1 0 2 2 3 video", takeLog());
		video.__texture = cast texture;
		context = lost;

		video.clear();
		Assert.isNull(video.__getTexture(context));
		element.currentTime = 0.6;
		stream.close();
		takeLog();
		// Its last picture stays on the graphics card
		Assert.isTrue(texture == video.__getTexture(context));
		Assert.equals("", takeLog());

		// The picture of a camera belongs to no stream
		video.attachNetStream(null);
		video.__picture = stream.__picture;
		stream.__picture.element = {currentTime: 7, name: "camera"};
		Assert.isTrue(texture == video.__getTexture(context));
		Assert.equals("bind own, image 1 0 2 2 3 camera", takeLog());
	}

	public function test_videoTexture():Void
	{
		var texture:VideoTexture = Type.createEmptyInstance(VideoTexture);
		texture.__context = createContext();
		texture.__textureID = cast "id";
		texture.__cacheTime = -1;
		texture.__pictureVersion = 0;
		var ready = 0;
		texture.addEventListener(Event.TEXTURE_READY, function(_) ready++);
		element.name = "video";

		// It has to wait for the first picture
		element.readyState = 1;
		texture.attachNetStream(stream);
		Assert.equals("add canplay", takeLog());
		texture.__getTexture();
		Assert.equals("", takeLog());
		element.readyState = 2;
		texture.__onCanPlay(null);
		Assert.equals("add timeupdate", takeLog());
		Assert.equals(1, ready);
		Assert.equals("320 180", texture.videoWidth + " " + texture.videoHeight);
		texture.__getTexture();
		Assert.equals("bind id, image 1 0 2 2 3 video", takeLog());
		texture.__getTexture();
		Assert.equals("", takeLog());
		texture.__onTimeUpdate(null);
		Assert.equals(1, ready);
		element.currentTime = 0.5;
		element.readyState = 1;
		texture.__onTimeUpdate(null);
		texture.__getTexture();
		Assert.equals(1, ready);
		Assert.equals("", takeLog());
		element.readyState = 2;
		texture.__onTimeUpdate(null);
		Assert.equals(2, ready);
		texture.__getTexture();
		Assert.equals("bind id, image 1 0 2 2 3 video", takeLog());

		texture.attachNetStream(null);
		Assert.equals("forget canplay, forget timeupdate", takeLog());
		element.currentTime = 0.7;
		texture.__onTimeUpdate(null);
		texture.__getTexture();
		Assert.equals(2, ready);
		Assert.equals("", takeLog());

		// Another stream begins with whatever time it has
		element.readyState = 1;
		texture.attachNetStream(stream);
		element.readyState = 2;
		element.currentTime = 0.5;
		takeLog();
		texture.__getTexture();
		Assert.equals("bind id, image 1 0 2 2 3 video", takeLog());
		texture.attachNetStream(null);

		// The picture of a camera, or of bytes
		stream.dispose();
		takeLog();
		stream.__picture.version = 0;
		texture.attachNetStream(stream);
		Assert.equals(2, ready);
		stream.__picture.version = 1;
		texture.__getTexture();
		Assert.equals("", takeLog());
		stream.__picture.element = {name: "bytes"};
		stream.__picture.version = 2;
		texture.__getTexture();
		texture.__getTexture();
		Assert.equals("bind id, image 1 0 2 2 3 bytes", takeLog());
		texture.attachNetStream(null);
		Assert.equals("", takeLog());
	}

	private function createPicture():CanvasElement
	{
		var canvas = Browser.document.createCanvasElement();
		canvas.width = 2;
		canvas.height = 1;
		var context = canvas.getContext2d();
		context.fillStyle = "#FF0000";
		context.fillRect(0, 0, 1, 1);
		context.fillStyle = "#0000FF";
		context.fillRect(1, 0, 1, 1);
		return canvas;
	}

	public function test_canvas():Void
	{
		var video = new Video(8, 4);
		stream.play(null);
		var picture:Dynamic = createPicture();
		picture.currentTime = 1;
		stream.__picture.element = picture;
		video.attachNetStream(stream);
		video.__renderable = true;
		video.__worldAlpha = 1;
		video.__renderTransform.setTo(1, 0, 0, 1, 1, 0);

		function draw():String
		{
			var canvas = Browser.document.createCanvasElement();
			canvas.width = 10;
			canvas.height = 5;
			var context = canvas.getContext2d();
			CanvasVideo.render(video, new CanvasRenderer(context));
			Assert.isTrue(context.imageSmoothingEnabled);
			return [
				for (x in [0, 1, 4, 5, 8, 9])
				{
					var data = context.getImageData(x, 3, 1, 1).data;
					data[3] == 0 ? "-" : data[0] == 255 && data[2] == 0 ? "R" : data[2] == 255 && data[0] == 0 ? "B" : "mixed";
				}
			].join(" ");
		}

		Assert.equals("- R R B B -", draw());
		video.smoothing = true;
		Assert.equals("- R mixed mixed B -", draw());
		video.smoothing = false;
		video.__worldAlpha = 0;
		Assert.equals("- - - - - -", draw());
		video.__worldAlpha = 1;
		video.__renderable = false;
		Assert.equals("- - - - - -", draw());
		video.__renderable = true;
		video.clear();
		Assert.equals("- - - - - -", draw());
		picture.currentTime = 2;
		Assert.equals("- R R B B -", draw());
		stream.__picture.element = null;
		Assert.equals("- - - - - -", draw());
	}

	public function test_canvasInScrollRect():Void
	{
		// The scrollRect of the video and of its parent moves it, whatever the size of its picture
		var video = new Video(4, 1);
		video.smoothing = false;
		stream.play(null);
		stream.__picture.element = cast createPicture();
		video.attachNetStream(stream);
		var parent = new openfl.display.Sprite();
		parent.addChild(video);
		for (object in ([video, parent] : Array<DisplayObject>))
		{
			object.scrollRect = new Rectangle(1, 0, 2, 1);
			var bitmapData = new openfl.display.BitmapData(4, 1, true, 0);
			bitmapData.draw(parent);
			Assert.equals("FFFF0000 FF0000FF 0 0", [for (x in 0...4) StringTools.hex(bitmapData.getPixel32(x, 0))].join(" "));
			object.scrollRect = null;
		}
	}

	public function test_canvasOfScrollRect():Void
	{
		var video = new Video(2, 1);
		stream.play(null);
		stream.__picture.element = cast createPicture();
		video.attachNetStream(stream);
		video.__renderable = true;
		video.__worldAlpha = 1;
		for (rect in [new Rectangle(0, 0, 1, 1), new Rectangle(1, 0, 1, 1), new Rectangle(0, 0, 2, 1)])
		{
			video.scrollRect = rect;
			var canvas = Browser.document.createCanvasElement();
			canvas.width = 3;
			canvas.height = 1;
			var context = canvas.getContext2d();
			CanvasVideo.render(video, new CanvasRenderer(context));
			var data = context.getImageData(0, 0, 3, 1).data;
			for (x in 0...3)
			{
				var isShown = x >= rect.left && x < rect.right;
				Assert.equals(isShown ? (x == 0 ? "255 0 0 255" : "0 0 255 255") : "0 0 0 0", [for (i in 0...4) data[x * 4 + i]].join(" "));
			}
		}
	}

	public function test_picture():Void
	{
		var picture = new VideoPicture();
		picture.element = cast createPicture();
		picture.width = 2;
		picture.height = 1;
		picture.version = 1;
		var bitmapData = picture.getBitmapData();
		Assert.isFalse(bitmapData.transparent);
		Assert.equals("2 1 ff0000 ff", [bitmapData.width, bitmapData.height].join(" ") + " " + StringTools.hex(bitmapData.getPixel(0, 0)).toLowerCase()
			+ " " + StringTools.hex(bitmapData.getPixel(1, 0)).toLowerCase());

		// A stream that was closed has no size, and its last picture stays
		picture.width = 0;
		picture.height = 0;
		picture.version = 2;
		Assert.isTrue(bitmapData == picture.getBitmapData());
	}

	#if (lime >= "8.4.0")
	public function test_part():Void
	{
		Assert.isTrue(new AppendPart({start: 0, end: 100, bytes: Bytes.alloc(0)}, 0).hasFailed);

		var part = new AppendPart({start: 0, end: 100, bytes: Bytes.ofString("no video at all")}, 0);
		Assert.isFalse(part.hasFailed);
		var video = @:privateAccess part.source.__backend.element;
		Assert.notNull(video);
		part.source.onError.dispatch("it broke");
		Assert.isTrue(part.hasFailed);
		part.dispose();
		Assert.isNull(@:privateAccess part.source.__backend.element);
	}
	#end

	public function test_dom():Void
	{
		var supportDOM = DisplayObject.__supportDOM;
		var parent = Browser.document.createElement("div");
		var renderer = new DOMRenderer(parent);
		var video = new Video(80, 40);
		stream.play(null);
		var first = createPicture();
		stream.__picture.element = first;
		video.attachNetStream(stream);
		video.stage = Type.createEmptyInstance(openfl.display.Stage);
		video.__renderable = true;
		video.__worldVisible = true;

		function render():String
		{
			DOMVideo.render(video, renderer);
			return [
				for (child in parent.children)
				{
					var canvas:CanvasElement = cast child;
					(child == first ? "first " : "second ") + canvas.width + "x" + canvas.height;
				}
			].join(", ");
		}

		Assert.equals("first 80x40", render());
		// The size is only set when it is new
		first.width = 7;
		Assert.equals("first 7x40", render());

		var second = createPicture();
		stream.__picture.element = second;
		Assert.equals("second 80x40", render());
		for (change in [
			function(isShown:Bool) video.__worldVisible = isShown,
			function(isShown:Bool) video.__renderable = isShown,
			function(isShown:Bool) stream.__picture.element = isShown ? second : null
		])
		{
			change(false);
			Assert.equals("", render());
			Assert.equals("", render());
			change(true);
			Assert.equals("second 80x40", render());
		}
		var stage = video.stage;
		video.stage = null;
		Assert.equals("", render());
		video.stage = stage;
		(second : Dynamic).currentTime = 1;
		video.clear();
		Assert.equals("", render());
		DisplayObject.__supportDOM = supportDOM;
	}
}
#end

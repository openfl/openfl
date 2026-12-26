package;

import haxe.Timer;
import openfl.display.BitmapData;
#if !flash
import openfl.display.DisplayObject;
import openfl.display.IDisplayObjectLoader;
import openfl.display.LoaderInfo;
import openfl.display.Sprite;
import openfl.system.LoaderContext;
import openfl.utils.Future;
import openfl.utils.Promise;
#end
import openfl.display.JPEGEncoderOptions;
import openfl.display.Loader;
import openfl.display.PNGEncoderOptions;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
#if (haxe4 && (sys || air))
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end
import openfl.net.URLRequest;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;

// The events of a Loader, and what its LoaderInfo has in them. The expected values are those of AIR 32.
class LoaderEventsTest extends Test
{
	private static function picture(width:Int = 4, height:Int = 3, jpeg:Bool = false):ByteArray
	{
		var image = new BitmapData(width, height, false, 0xFF0000);
		return jpeg ? image.encode(image.rect, new JPEGEncoderOptions()) : image.encode(image.rect, new PNGEncoderOptions());
	}

	private static function bytesOf(values:Array<Int>):ByteArray
	{
		var bytes = new ByteArray();
		for (value in values) bytes.writeByte(value);
		return bytes;
	}

	// The events of a load, in the order in which they come, with bytesLoaded, bytesTotal and what is known of the content
	private static function eventsOf(loader:Loader):Array<String>
	{
		var log:Array<String> = [];
		var info = loader.contentLoaderInfo;
		function add(event:Event):Void
		{
			var text = event.type + " " + info.bytesLoaded + "/" + info.bytesTotal;
			// Flash dispatches a complete event without content after a listener of init loaded something else
			if ((event.type == Event.INIT || event.type == Event.COMPLETE) && loader.content != null)
			{
				text += " " + info.width + "x" + info.height + " " + info.contentType + " " + (info.content != null && info.content == loader.content) + loader.numChildren;
			}
			log.push(text);
		}
		for (type in [Event.OPEN, Event.INIT, Event.COMPLETE, Event.UNLOAD]) info.addEventListener(type, add);
		info.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent)
		{
			add(event);
			Assert.equals(info.bytesLoaded, Std.int(event.bytesLoaded));
			Assert.equals(info.bytesTotal, Std.int(event.bytesTotal));
		});
		info.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			log.push("ioError " + event.errorID);
		});
		return log;
	}

	private function eventsOfBytes(length:Int, size:String, type:String = "image/png"):Array<String>
	{
		return [
			"progress 0/" + length,
			"progress " + length + "/" + length,
			"init " + length + "/" + length + " " + size + " " + type + " true1",
			"complete " + length + "/" + length + " " + size + " " + type + " true1"
		];
	}

	private static function wait(async:Async, check:Void->Void):Void
	{
		Timer.delay(function()
		{
			check();
			async.done();
		}, 500);
	}

	@:timeout(10000)
	public function test_loadBytes(async:Async):Void
	{
		var png = picture();
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.loadBytes(png);
		// the progress comes from loadBytes() itself
		Assert.equals("progress 0/" + png.length + ",progress " + png.length + "/" + png.length, log.join(","));
		Assert.equals(png.length, loader.contentLoaderInfo.bytesLoaded);
		Assert.equals(png.length, loader.contentLoaderInfo.bytesTotal);

		var jpeg = picture(5, 6, true);
		var jpegLoader = new Loader();
		var jpegLog = eventsOf(jpegLoader);
		jpegLoader.loadBytes(jpeg);

		#if (js || flash)
		// Lime reads no GIF on native targets
		var gif = bytesOf([
			0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 1, 0, 1, 0, 0x80, 0, 0, 0xFF, 0, 0, 0, 0, 0, 0x2C, 0, 0, 0, 0, 1, 0, 1, 0, 0, 2, 2, 0x44, 1, 0, 0x3B
		]);
		var gifLoader = new Loader();
		var gifLog = eventsOf(gifLoader);
		gifLoader.loadBytes(gif);
		#end

		wait(async, function()
		{
			Assert.equals(eventsOfBytes(png.length, "4x3").join(","), log.join(","));
			Assert.equals(eventsOfBytes(jpeg.length, "5x6", "image/jpeg").join(","), jpegLog.join(","));
			#if (js || flash)
			Assert.equals(eventsOfBytes(gif.length, "1x1", "image/gif").join(","), gifLog.join(","));
			#end
			loader.unload();
			Assert.equals(0, loader.contentLoaderInfo.bytesLoaded);
			Assert.equals(0, loader.contentLoaderInfo.bytesTotal);
			Assert.equals("unload 0/0", log.pop());
			// nothing is left to unload
			loader.unload();
			Assert.equals(4, log.length);
		});
	}

	@:timeout(10000)
	public function test_loadBytes_noPicture(async:Async):Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("this is no picture at all");
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.loadBytes(bytes);
		wait(async, function()
		{
			Assert.equals("progress 0/25,progress 25/25,ioError 2124", log.join(","));
			Assert.isNull(loader.content);
			Assert.equals(0, loader.numChildren);
			Assert.equals(25, loader.contentLoaderInfo.bytesLoaded);
			loader.unload();
			Assert.equals(3, log.length);
			Assert.equals(0, loader.contentLoaderInfo.bytesLoaded);
		});
	}

	#if !flash
	@:timeout(10000)
	public function test_loadBytes_empty(async:Async):Void
	{
		// Flash throws an error for both
		var none = new Loader();
		var noneLog = eventsOf(none);
		none.loadBytes(null);
		var empty = new Loader();
		var emptyLog = eventsOf(empty);
		empty.loadBytes(new ByteArray());
		wait(async, function()
		{
			Assert.equals("ioError", [for (text in noneLog) text.split(" ")[0]].join(","));
			Assert.equals("ioError", [for (text in emptyLog) text.split(" ")[0]].join(","));
			Assert.isNull(none.content);
			Assert.isNull(empty.content);
		});
	}
	#end

	@:timeout(10000)
	public function test_loadBytes_afterError(async:Async):Void
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes("no picture");
		var png = picture();
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.loadBytes(bytes);
		loader.loadBytes(png);
		wait(async, function()
		{
			// Flash and browsers dispatch the error from loadBytes() itself, others later, when it does not count any more
			var expected = ["progress 0/10", "progress 10/10"];
			#if (flash || js)
			expected.push("ioError 2124");
			#end
			Assert.equals(expected.concat(eventsOfBytes(png.length, "4x3")).join(","), log.join(","));
			Assert.notNull(loader.content);
		});
	}

	@:timeout(10000)
	public function test_loadBytes_twice(async:Async):Void
	{
		// Only the last bytes become the content
		var small = picture();
		var large = picture(30, 20);
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.loadBytes(small);
		loader.loadBytes(large);

		// also if something is loaded in an event of the first ones
		var nested = new Loader();
		var nestedLog = eventsOf(nested);
		var isFirst = true;
		nested.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, function(_)
		{
			if (!isFirst) return;
			isFirst = false;
			nested.loadBytes(large);
		});
		nested.loadBytes(small);

		var late = new Loader();
		var lateLog = eventsOf(late);
		late.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, function(_)
		{
			if (lateLog.length == 2) late.loadBytes(large);
		});
		late.loadBytes(small);

		// unload() does not end what is still being read
		var unloaded = new Loader();
		unloaded.loadBytes(small);
		unloaded.unload();

		wait(async, function()
		{
			var expected = eventsOfBytes(small.length, "4x3").slice(0, 2).concat(eventsOfBytes(large.length, "30x20"));
			Assert.equals(expected.join(","), log.join(","));
			Assert.equals(1, loader.numChildren);

			Assert.equals(expected.join(","), lateLog.join(","));
			Assert.equals(1, late.numChildren);

			#if !flash
			// Flash goes on with the progress of the first ones, and gives 161 of 88 bytes
			expected.splice(1, 1);
			Assert.equals(expected.join(","), nestedLog.join(","));
			#end
			Assert.equals(1, [for (text in nestedLog) if (text.indexOf("init") == 0) text].length);
			Assert.equals(1, [for (text in nestedLog) if (text.indexOf("complete") == 0) text].length);
			Assert.equals(30, nested.contentLoaderInfo.width);
			Assert.equals(1, nested.numChildren);

			Assert.notNull(unloaded.content);
			Assert.equals(1, unloaded.numChildren);
		});
	}

	@:timeout(10000)
	public function test_init(async:Async):Void
	{
		// Without its content there is no complete event
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.contentLoaderInfo.addEventListener(Event.INIT, function(_) loader.unload());
		loader.loadBytes(picture());

		var other = new Loader();
		var otherLog = eventsOf(other);
		var isFirst = true;
		other.contentLoaderInfo.addEventListener(Event.INIT, function(_)
		{
			if (!isFirst) return;
			isFirst = false;
			other.loadBytes(picture(30, 20));
		});
		other.loadBytes(picture());

		wait(async, function()
		{
			Assert.equals("progress,progress,init,unload", [for (text in log) text.split(" ")[0]].join(","));
			Assert.isNull(loader.content);
			Assert.equals(1, [for (text in otherLog) if (text.indexOf("complete") == 0) text].length);
			Assert.equals(30, other.contentLoaderInfo.width);
		});
	}

	#if (haxe4 && (sys || air))
	private static function write(name:String, bytes:ByteArray):File
	{
		var file = File.createTempDirectory().resolvePath(name);
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeBytes(bytes);
		stream.close();
		return file;
	}

	private static function urlOf(file:File):String
	{
		return #if flash file.url #else file.nativePath #end;
	}

	@:timeout(10000)
	public function test_load_file(async:Async):Void
	{
		#if sys
		// Run by hxp alone, there is no Application, and Lime loads nothing without one
		if (lime.app.Application.current == null)
		{
			Assert.pass();
			async.done();
			return;
		}
		#end

		var small = picture();
		var large = picture(30, 20);
		var smallFile = write("small.png", small);
		var largeFile = write("large.png", large);
		var loader = new Loader();
		var log = eventsOf(loader);
		loader.load(new URLRequest(urlOf(smallFile)));
		var twice = new Loader();
		var twiceLog = eventsOf(twice);
		twice.load(new URLRequest(urlOf(smallFile)));
		twice.load(new URLRequest(urlOf(largeFile)));

		// a file has the type of its content, whatever its name is
		var namedFile = write("named.jpg", small);
		var named = new Loader();
		var namedLog = eventsOf(named);
		named.load(new URLRequest(urlOf(namedFile)));

		wait(async, function()
		{
			Assert.equals("open 0/0", log[0]);
			var last = eventsOfBytes(small.length, "4x3").slice(1);
			Assert.equals(last.join(","), log.slice(log.length - 3).join(","));

			last = eventsOfBytes(large.length, "30x20").slice(1);
			Assert.equals(last.join(","), twiceLog.slice(twiceLog.length - 3).join(","));
			Assert.equals(1, [for (text in twiceLog) if (text.indexOf("init") == 0) text].length);
			Assert.equals(1, [for (text in twiceLog) if (text.indexOf("complete") == 0) text].length);
			Assert.equals(-1, twiceLog.indexOf("unload 0/0"));
			Assert.equals(1, twice.numChildren);

			Assert.equals(eventsOfBytes(small.length, "4x3").pop(), namedLog.pop());
			Assert.equals("image/png", named.contentLoaderInfo.contentType);

			namedFile.parent.deleteDirectory(true);
			smallFile.parent.deleteDirectory(true);
			largeFile.parent.deleteDirectory(true);
		});
	}
	#end

	#if !flash
	public function test_load_again():Void
	{
		// A load ends the one before it, whose late events count no more
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		slow.context = new LoaderContext();
		var loader = new Loader();
		var log = eventsOf(loader);
		var info = loader.contentLoaderInfo;
		loader.load(new URLRequest("first.png"), slow.context);
		var first = slow.promise;
		first.progress(3, 10);
		slow.promise = new Promise();
		loader.load(new URLRequest("second.jpg"), slow.context);
		Assert.equals("second.jpg", info.url);
		Assert.equals("image/jpeg", info.contentType);
		Assert.equals("open 0/0,progress 3/10,open 0/0", log.join(","));
		first.progress(6, 10);
		first.complete(new Sprite());
		Assert.isNull(loader.content);
		Assert.equals(0, info.bytesLoaded);
		Assert.equals(3, log.length);
		slow.promise.progress(1, 2);
		slow.promise.complete(new Sprite());
		Assert.equals("progress 1/2", log[3]);
		Assert.equals(6, log.length);
		Assert.equals(1, loader.numChildren);

		// bytes end it too, and the other way round
		slow.promise = new Promise();
		loader.load(new URLRequest("third.png"), slow.context);
		var third = slow.promise;
		slow.promise = new Promise();
		loader.loadBytes(picture(), slow.context);
		var bytes = slow.promise;
		slow.promise = new Promise();
		third.error("late");
		Assert.equals(-1, log.indexOf("ioError 0"));
		loader.load(new URLRequest("fourth.png"), slow.context);
		bytes.progress(1, 5);
		bytes.complete(new Sprite());
		Assert.isNull(loader.content);
		Assert.equals(0, info.bytesLoaded);
		slow.promise.complete(new Sprite());
		Assert.notNull(loader.content);

		// after an error there is nothing to unload
		slow.promise = new Promise();
		loader.load(new URLRequest("fifth.png"), slow.context);
		slow.promise.progress(4, 9);
		slow.promise.error("broken");
		Assert.equals(4, info.bytesLoaded);
		log.splice(0, log.length);
		loader.unload();
		Assert.equals(0, log.length);
		Assert.equals(0, info.bytesLoaded);
	}
	#end
}

#if !flash
// Loads what is given this context, when the test says so
private class SlowLoader implements IDisplayObjectLoader
{
	public var context:LoaderContext;
	public var promise:Promise<DisplayObject> = new Promise<DisplayObject>();

	public function new() {}

	public function load(request:URLRequest, context:LoaderContext, contentLoaderInfo:LoaderInfo):Future<DisplayObject>
	{
		return context == this.context ? promise.future : null;
	}

	public function loadBytes(buffer:ByteArray, context:LoaderContext, contentLoaderInfo:LoaderInfo):Future<DisplayObject>
	{
		return context == this.context ? promise.future : null;
	}
}
#end

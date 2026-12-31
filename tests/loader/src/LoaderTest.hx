package;

import haxe.Timer;
import openfl.display.BitmapData;
#if !flash
import lime.utils.AssetLibrary as LimeAssetLibrary;
import lime.utils.AssetManifest;
import lime.utils.Assets as LimeAssets;
import openfl.display.IDisplayObjectLoader;
import openfl.display.LoaderInfo;
import openfl.display.MovieClip;
import openfl.net.URLLoader;
import openfl.utils.AssetLibrary;
import openfl.utils.Future;
import openfl.utils.Promise;
#end
import openfl.display.Loader;
import openfl.display.DisplayObject;
import openfl.display.PNGEncoderOptions;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.events.AsyncErrorEvent;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLRequest;
import openfl.system.LoaderContext;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;

class LoaderTest extends Test
{
	public function test_content()
	{
		Assert.isTrue(true);
	}

	public function test_contentLoaderInfo()
	{
		Assert.isTrue(true);
	}

	#if !flash
	@:timeout(5000)
	public function test_contentHasItsLoaderInfoOffStage(async:Async)
	{
		// As in Flash, the root of what a Loader loaded reports that load's LoaderInfo (its url,
		// frame rate...), on the display list or not
		var image = new BitmapData(2, 2, false, 0xFF0000);
		var bytes = image.encode(image.rect, new PNGEncoderOptions());
		var loader = new Loader();
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			var content = loader.content;
			Assert.notNull(content);
			Assert.isNull(content.stage);
			Assert.equals(loader.contentLoaderInfo, content.loaderInfo);
			async.done();
		});
		loader.loadBytes(bytes);
	}
	#end

	// The expected values from here to test_uncaughtErrorEvents are what AIR 32 gives

	private static function image(width:Int = 4, height:Int = 3):ByteArray
	{
		var bitmapData = new BitmapData(width, height, false, 0xFF0000);
		return bitmapData.encode(bitmapData.rect, new PNGEncoderOptions());
	}

	private static function names(parameters:Dynamic):String
	{
		var names = Reflect.fields(parameters);
		names.sort(Reflect.compare);
		return [for (name in names) name + "=" + Reflect.field(parameters, name)].join("&");
	}

	private static function errorOf(f:Void->Void):String
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.message;
		}
		return "none";
	}

	@:timeout(5000)
	public function test_parameters(async:Async)
	{
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var context = new LoaderContext();
		var given:Dynamic = {a: "1", b: ""};
		context.parameters = given;
		var step = 0;
		info.addEventListener(Event.COMPLETE, function(_)
		{
			step++;
			if (step == 1)
			{
				// a copy, of what they were when loadBytes() was called
				Assert.equals("a=1&b=", names(info.parameters));
				given.d = "4";
				Assert.equals("a=1&b=", names(info.parameters));

				loader.unload();
				Assert.equals("", names(info.parameters));
				loader.loadBytes(image());
				Assert.equals("", names(info.parameters));
			}
			else
			{
				Assert.equals("", names(info.parameters));
				async.done();
			}
		});
		loader.loadBytes(image(), context);
		if (step == 0) Assert.equals("a=1&b=", names(info.parameters));
		given.c = "3";
	}

	#if !flash
	public function test_context_changed()
	{
		// what changes in the context while the content is on its way does not count
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		var context = new LoaderContext();
		slow.context = context;
		context.parameters = {a: "1"};
		var parent = new Sprite();
		context.requestedContentParent = parent;
		var loader = new Loader();
		loader.loadBytes(image(), context);
		Assert.equals("a=1", names(loader.contentLoaderInfo.parameters));
		context.requestedContentParent = null;
		context.parameters = {b: "2"};
		slow.promise.complete(new Sprite());
		Assert.equals("a=1", names(loader.contentLoaderInfo.parameters));
		Assert.equals(parent, loader.content.parent);

		// content that is no image has the properties of a SWF file
		Assert.isTrue(loader.contentLoaderInfo.swfVersion == 43);
		Assert.equals(3, (loader.contentLoaderInfo.actionScriptVersion : Int));
	}

	public function test_progress()
	{
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		slow.context = new LoaderContext();
		var loader = new Loader();
		var log = [];
		loader.addEventListener(ProgressEvent.PROGRESS, function(_) Assert.fail("the loader has no such event"));
		loader.contentLoaderInfo.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent)
		{
			Assert.equals(loader.contentLoaderInfo, event.target);
			log.push(event.bytesLoaded + " of " + event.bytesTotal);
		});
		loader.loadBytes(image(), slow.context);
		slow.promise.progress(3, 10);
		slow.promise.progress(10, 10);
		// after the two events of loadBytes() itself
		Assert.equals("3 of 10,10 of 10", log.slice(2).join(","));
	}

	public function test_load_contentType_without_url()
	{
		// Flash refuses a request without a URL. OpenFL hands one that has a content type to the loader for that type,
		// as it always has
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		slow.context = new LoaderContext();
		var request = new URLRequest();
		request.contentType = "application/x-slow";
		var loader = new Loader();
		loader.load(request, slow.context);
		Assert.equals(request, slow.request);
		Assert.isNull(loader.contentLoaderInfo.url);
		slow.promise.complete(new Sprite());
		Assert.notNull(loader.content);

		request.contentType = "";
		Assert.equals(2007, idOf(function() loader.load(request, slow.context)));
	}
	#end

	public function test_parameters_types()
	{
		var refused = "Error #2196: Parameter LoaderContext.parameters must be an Object with only String values.";
		var context = new LoaderContext();
		var error = function(parameters:Dynamic):String
		{
			context.parameters = parameters;
			return errorOf(function() new Loader().loadBytes(image(), context));
		};
		Assert.equals(refused, error({a: null}));
		Assert.equals(refused, error({a: 5}));
		Assert.equals(refused, error({a: true}));
		Assert.equals(refused, error({a: "1", b: ["2"]}));
		Assert.equals(refused, error([1]));
		Assert.equals(refused, error((["a", 1] : Array<Dynamic>)));
		Assert.equals("none", error(null));
		Assert.equals("none", error({}));
		Assert.equals("none", error([]));
		Assert.equals("none", error(["a", "b"]));
		// what is no plain object has no parameters
		Assert.equals("none", error("a"));
		Assert.equals("none", error(5));
		Assert.equals("none", error(Date.now()));

		context.parameters = {a: 5};
		Assert.equals(refused, errorOf(function() new Loader().load(new URLRequest("image.png"), context)));
	}

	@:timeout(5000)
	public function test_parameters_array(async:Async)
	{
		var loader = new Loader();
		var context = new LoaderContext();
		context.parameters = ["a", "b"];
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.equals("0=a&1=b", names(loader.contentLoaderInfo.parameters));
			async.done();
		});
		loader.loadBytes(image(), context);
	}

	@:timeout(5000)
	public function test_requestedContentParent(async:Async)
	{
		var parent = new Sprite();
		var before = new Sprite();
		parent.addChild(before);
		var loader = new Loader();
		var context = new LoaderContext();
		context.requestedContentParent = parent;
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_)
		{
			var content = loader.content;
			Assert.notNull(content);
			Assert.equals(parent, content.parent);
			Assert.equals(1, parent.getChildIndex(content));
			Assert.equals(0, loader.numChildren);
			Assert.equals(loader.contentLoaderInfo, content.loaderInfo);

			// it stays there
			loader.unload();
			Assert.isNull(loader.content);
			Assert.equals(parent, content.parent);
			Assert.equals(2, parent.numChildren);
			async.done();
		});
		loader.loadBytes(image(), context);
	}

	public function test_requestedContentParent_Loader()
	{
		var refused = "Error #2194: Parameter LoaderContext.requestedContentParent cannot be a Loader.";
		var loader = new Loader();
		var context = new LoaderContext();
		context.requestedContentParent = new Loader();
		Assert.equals(refused, errorOf(function() loader.loadBytes(image(), context)));
		Assert.equals(refused, errorOf(function() loader.load(new URLRequest("image.png"), context)));
	}

	// Which error each call throws, by the order in which AIR 32 looks at what it is given

	private static function idOf(f:Void->Void):Int
	{
		try
		{
			f();
		}
		catch (error:Error)
		{
			return error.errorID;
		}
		return 0;
	}

	private static function badContext(parent:Bool, parameters:Bool):LoaderContext
	{
		var context = new LoaderContext();
		if (parent) context.requestedContentParent = new Loader();
		if (parameters) context.parameters = {a: 1};
		return context;
	}

	public function test_load_errors()
	{
		var loader = new Loader();
		var signed = new URLRequest("image.png");
		signed.digest = "0123456789012345678901234567890123456789012345678901234567890123";
		var noURL = new URLRequest(null);
		var good = new URLRequest("image.png");
		Assert.equals(2007, idOf(function() loader.load(null)));
		Assert.equals(2007, idOf(function() loader.load(null, badContext(true, true))));
		Assert.equals(2042, idOf(function() loader.load(signed)));
		Assert.equals(2042, idOf(function() loader.load(signed, badContext(true, true))));
		Assert.equals(2194, idOf(function() loader.load(noURL, badContext(true, true))));
		Assert.equals(2194, idOf(function() loader.load(good, badContext(true, true))));
		Assert.equals(2196, idOf(function() loader.load(noURL, badContext(false, true))));
		Assert.equals(2007, idOf(function() loader.load(noURL)));
		Assert.equals("Error #2007: Parameter request must be non-null.", errorOf(function() loader.load(null)));
		Assert.equals("Error #2007: Parameter url must be non-null.", errorOf(function() loader.load(noURL)));

		// a file that there is not is no error of the call
		loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, function(_) {});
		Assert.equals(0, idOf(function() loader.load(good)));
	}

	public function test_loadBytes_errors()
	{
		var loader = new Loader();
		var good = image();
		var empty = new ByteArray();
		Assert.equals(2196, idOf(function() loader.loadBytes(null, badContext(true, true))));
		Assert.equals(2196, idOf(function() loader.loadBytes(empty, badContext(true, true))));
		Assert.equals(2196, idOf(function() loader.loadBytes(good, badContext(true, true))));
		Assert.equals(2194, idOf(function() loader.loadBytes(good, badContext(true, false))));
		#if flash
		Assert.equals(2007, idOf(function() loader.loadBytes(null)));
		Assert.equals(2007, idOf(function() loader.loadBytes(null, badContext(true, false))));
		Assert.equals(2100, idOf(function() loader.loadBytes(empty)));
		Assert.equals(2100, idOf(function() loader.loadBytes(empty, badContext(true, false))));
		Assert.equals("Error #2007: Parameter bytes must be non-null.", errorOf(function() loader.loadBytes(null)));
		Assert.equals("Error #2100: The ByteArray parameter in Loader.loadBytes() must have length greater than 0.",
			errorOf(function() loader.loadBytes(empty)));
		#else
		Assert.equals(2194, idOf(function() loader.loadBytes(null, badContext(true, false))));
		Assert.equals(2194, idOf(function() loader.loadBytes(empty, badContext(true, false))));
		#end

		#if (!flash || flash11_4)
		var shareable = new ByteArray();
		shareable.shareable = true;
		Assert.equals(3735, idOf(function() loader.loadBytes(shareable)));
		Assert.equals("Error #3735: This API cannot accept shared ByteArrays.", errorOf(function() loader.loadBytes(shareable)));
		shareable.writeInt(1);
		Assert.equals(2196, idOf(function() loader.loadBytes(shareable, badContext(false, true))));
		Assert.equals(3735, idOf(function() loader.loadBytes(shareable, badContext(true, false))));
		#end
	}

	#if !flash
	@:timeout(5000)
	public function test_loadBytes_nothing(async:Async)
	{
		// Flash throws an error for these, and OpenFL has never thrown one. They end as bytes that are no picture do
		var ended = [];
		for (bytes in [null, new ByteArray(), bytesOfText("this is no picture")])
		{
			var loader = new Loader();
			var info = loader.contentLoaderInfo;
			function end(event:Event):Void
			{
				ended.push(event.type);
				if (ended.length == 3)
				{
					Assert.equals(ended[2], ended[0]);
					Assert.equals(ended[2], ended[1]);
					async.done();
				}
			}
			info.addEventListener(Event.COMPLETE, end);
			info.addEventListener(IOErrorEvent.IO_ERROR, end);
			loader.loadBytes(bytes);
		}
	}

	private static function bytesOfText(text:String):ByteArray
	{
		var bytes = new ByteArray();
		bytes.writeUTFBytes(text);
		return bytes;
	}
	#end

	@:timeout(5000)
	public function test_requestedContentParent_throws(async:Async)
	{
		var parent = new RefusingParent();
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var context = new LoaderContext();
		context.requestedContentParent = parent;
		var error:AsyncErrorEvent = null;
		info.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event:AsyncErrorEvent)
		{
			error = event;
			Assert.notNull(loader.content);
		});
		info.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.notNull(error);
			Assert.equals("Error #2195: Error thrown as Loader called addChild.", error.text);
			Assert.equals(parent.error, error.error);
			Assert.isFalse(error.bubbles);
			Assert.isFalse(error.cancelable);
			Assert.equals(loader, loader.content.parent);
			Assert.equals(1, loader.numChildren);
			async.done();
		});
		loader.loadBytes(image(), context);
	}

	@:timeout(5000)
	public function test_loadBytes_again(async:Async)
	{
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var log:Array<String> = [];
		info.addEventListener(Event.UNLOAD, function(_) log.push("unload " + (loader.content == null)));
		info.addEventListener(Event.COMPLETE, function(_)
		{
			log.push("complete " + loader.numChildren + " " + info.width + "x" + info.height);
			if (log.length == 1)
			{
				// refused, so what is there stays
				var context = new LoaderContext();
				context.parameters = {a: 5};
				var content = loader.content;
				errorOf(function() loader.loadBytes(image(), context));
				errorOf(function() loader.load(new URLRequest("image.png"), context));
				Assert.notNull(content);
				Assert.equals(content, loader.content);

				loader.loadBytes(image(6, 5));
				Assert.isNull(content.parent);
			}
			else
			{
				Assert.equals("complete 1 4x3,unload true,complete 1 6x5", log.join(","));
				async.done();
			}
		});
		// nothing is loaded yet
		loader.unload();
		loader.loadBytes(image());
	}

	public function test_uncaughtErrorEvents()
	{
		Assert.isTrue(true);
	}

	public function test_new_()
	{
		Assert.isTrue(true);
	}

	// The events of a load, in the order in which they come
	private static function eventsOf(loader:Loader):Array<String>
	{
		var log:Array<String> = [];
		var types:Array<String> = [Event.OPEN, ProgressEvent.PROGRESS, Event.COMPLETE, Event.UNLOAD, IOErrorEvent.IO_ERROR];
		for (type in types)
		{
			loader.contentLoaderInfo.addEventListener(type, function(event:Event) log.push(event.type));
		}
		return log;
	}

	@:timeout(5000)
	public function test_close(async:Async)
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

		// a picture that is not there: a load that is not closed ends with an error
		var request = new URLRequest("not-there.png");
		var closed = new Loader();
		var closedLog = eventsOf(closed);
		closed.load(request);
		closed.close();
		Assert.isNull(closed.contentLoaderInfo.url);
		Assert.isNull(closed.contentLoaderInfo.contentType);
		Assert.isNull(closed.content);
		Assert.equals(0, closed.numChildren);

		// in its own open event, which AIR dispatches once a file is there: tried with a server, it is the only event then too
		var opened = new Loader();
		var openedLog = eventsOf(opened);
		opened.contentLoaderInfo.addEventListener(Event.OPEN, function(_) opened.close());
		opened.load(request);

		// closed, then used again: there is nothing to unload
		var again = new Loader();
		var againLog = eventsOf(again);
		again.load(request);
		again.close();
		again.loadBytes(image());

		// content from bytes comes all the same
		var bytes = new Loader();
		var bytesLog = eventsOf(bytes);
		bytes.loadBytes(image());
		#if flash
		Assert.equals(2029, idOf(bytes.close));
		#else
		bytes.close();
		#end

		var other = new Loader();
		function check():Void
		{
			// Flash dispatches the open event later than OpenFL does, which comes from load() itself
			Assert.equals(#if flash "" #else "open" #end, closedLog.join(","));
			#if !flash
			Assert.equals("open", openedLog.join(","));
			#end
			Assert.isTrue(againLog.indexOf(Event.COMPLETE) != -1);
			Assert.equals(-1, againLog.indexOf(Event.UNLOAD));
			Assert.equals(-1, againLog.indexOf(IOErrorEvent.IO_ERROR));
			Assert.equals(1, again.numChildren);
			Assert.isTrue(bytesLog.indexOf(Event.COMPLETE) != -1);
			Assert.equals(1, bytes.numChildren);

			// with nothing in progress, Flash throws an error and OpenFL, which never did, does nothing
			#if flash
			Assert.equals(2029, idOf(closed.close));
			Assert.equals(2029, idOf(other.close));
			Assert.equals(2029, idOf(new Loader().close));
			#else
			bytes.close();
			other.close();
			new Loader().close();
			Assert.equals(1, bytes.numChildren);
			#end
			async.done();
		}
		// the bytes can take longer than the file that is not there
		var tries = 30;
		function wait():Void
		{
			var isLoaded = againLog.indexOf(Event.COMPLETE) != -1 && bytesLog.indexOf(Event.COMPLETE) != -1;
			Timer.delay(isLoaded || tries-- == 0 ? check : wait, 100);
		}
		other.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, function(_) wait());
		other.load(request);
	}

	#if !flash
	public function test_close_progress()
	{
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		slow.context = new LoaderContext();
		var request = new URLRequest("image.png");
		var loader = new Loader();
		var log = eventsOf(loader);
		var info = loader.contentLoaderInfo;

		loader.load(request, slow.context);
		slow.promise.progress(3, 10);
		Assert.equals("open,progress", log.join(","));
		loader.close();
		slow.promise.progress(6, 10);
		slow.promise.complete(new Sprite());
		Assert.equals("open,progress", log.join(","));
		Assert.isNull(loader.content);
		Assert.isNull(info.content);
		Assert.isNull(info.url);

		// an error that comes after close()
		slow.promise = new Promise();
		loader.load(request, slow.context);
		loader.close();
		slow.promise.error("late");
		Assert.equals("open,progress,open", log.join(","));

		// the load after a closed one is another, and only the last one has events
		var first = slow.promise = new Promise();
		loader.load(request, slow.context);
		loader.close();
		slow.promise = new Promise();
		loader.load(request, slow.context);
		Assert.equals("image.png", info.url);
		first.progress(1, 2);
		first.complete(new Sprite());
		Assert.isNull(loader.content);
		slow.promise.complete(new Sprite());
		Assert.notNull(loader.content);
		Assert.equals("open,progress,open,open,open,complete", log.join(","));

		// too late
		loader.close();
		Assert.notNull(loader.content);
		Assert.equals("image.png", info.url);
		loader.unload();
		Assert.isNull(loader.content);
		Assert.equals("unload", log.pop());

		// an error ends a load too
		slow.promise = new Promise();
		loader.load(request, slow.context);
		slow.promise.error("broken");
		loader.close();
		Assert.equals("image.png", info.url);
	}

	public function test_close_bytes()
	{
		// loadBytes() while a load is in progress: close() ends the load alone, and unload() still removes the content
		var slow = new SlowLoader();
		Loader.registerLoader(slow);
		slow.context = new LoaderContext();
		var loader = new Loader();
		loader.load(new URLRequest("image.png"), slow.context);
		var first = slow.promise;
		slow.promise = new Promise();
		loader.loadBytes(image(), slow.context);
		loader.close();
		first.complete(new Sprite());
		Assert.isNull(loader.content);
		slow.promise.complete(new Sprite());
		Assert.equals(1, loader.numChildren);
		loader.unload();
		Assert.equals(0, loader.numChildren);
		Assert.isNull(loader.content);
	}

	// Begins to load a library and hands its manifest over. What it holds comes when the test says so.
	private static function loadLibrary(loader:Loader, url:String):SlowLibrary
	{
		loader.load(new URLRequest(url));
		var requests = @:privateAccess loader.contentLoaderInfo.__requests;
		var request:URLLoader = requests[requests.length - 1];
		// The real one finds nothing
		request.close();

		var manifest = new AssetManifest();
		manifest.libraryType = Type.getClassName(SlowLibrary);
		manifest.libraryArgs = [];
		SlowLibrary.last = null;
		request.data = manifest.serialize();
		request.dispatchEvent(new Event(Event.COMPLETE));
		return SlowLibrary.last;
	}

	// `f` runs with a library of the program itself, which has no name
	private static function withOwnLibrary(f:SlowLibrary->Void):Void
	{
		var before = LimeAssets.getLibrary("default");
		var own = new SlowLibrary();
		var libraries = @:privateAccess LimeAssets.libraries;
		libraries.set("default", own);
		f(own);
		if (before == null) libraries.remove("default");
		else
			libraries.set("default", before);
	}

	public function test_library()
	{
		withOwnLibrary(function(own)
		{
			var loader = new Loader();
			var log = eventsOf(loader);
			var library = loadLibrary(loader, "level1.bundle");
			Assert.notNull(library);
			Assert.isFalse(LimeAssets.hasLibrary("level1.bundle"));
			library.finish();
			Assert.equals("complete", log[log.length - 1]);
			Assert.equals(library, LimeAssets.getLibrary("level1.bundle"));
			Assert.equals(library, loader.contentLoaderInfo.assetLibrary);
			Assert.equals(own, LimeAssets.getLibrary("default"));
			LimeAssets.unloadLibrary("level1.bundle");
		});
	}

	public function test_close_library()
	{
		withOwnLibrary(function(own)
		{
			var loader = new Loader();
			var log = eventsOf(loader);
			var library = loadLibrary(loader, "level2.bundle");
			loader.close();
			log.splice(0, log.length);
			library.finish();

			// as if nothing had been loaded
			Assert.equals(own, LimeAssets.getLibrary("default"));
			Assert.equals(0, own.unloads);
			Assert.isFalse(LimeAssets.hasLibrary("level2.bundle"));
			Assert.equals(1, library.unloads);
			Assert.isNull(loader.contentLoaderInfo.assetLibrary);
			Assert.equals("", log.join(","));
			Assert.equals(0, loader.numChildren);
		});
	}

	public function test_unload_library()
	{
		withOwnLibrary(function(own)
		{
			var loader = new Loader();
			var library = loadLibrary(loader, "level3.bundle");
			loader.unload();
			library.finish();

			// unload() ends no load, so the library comes, under its own name
			Assert.equals(own, LimeAssets.getLibrary("default"));
			Assert.equals(0, own.unloads);
			Assert.equals(library, LimeAssets.getLibrary("level3.bundle"));
			Assert.equals(1, loader.numChildren);
			LimeAssets.unloadLibrary("level3.bundle");
		});
	}

	public function test_load_library_again()
	{
		withOwnLibrary(function(own)
		{
			for (firstIsLast in [false, true])
			{
				var loader = new Loader();
				var first = loadLibrary(loader, "level4.bundle");
				var second = loadLibrary(loader, "level5.bundle");
				if (firstIsLast)
				{
					second.finish();
					first.finish();
				}
				else
				{
					first.finish();
					second.finish();
				}

				Assert.equals(second, LimeAssets.getLibrary("level5.bundle"));
				Assert.equals(second, loader.contentLoaderInfo.assetLibrary);
				Assert.equals(0, second.unloads);
				Assert.isFalse(LimeAssets.hasLibrary("level4.bundle"));
				Assert.equals(1, first.unloads);
				Assert.equals(1, loader.numChildren);
				Assert.equals(own, LimeAssets.getLibrary("default"));
				LimeAssets.unloadLibrary("level5.bundle");
			}
		});
	}
	#end

	public function test_load()
	{
		Assert.isTrue(true);
	}

	public function test_loadBytes()
	{
		Assert.isTrue(true);
	}

	public function test_unload()
	{
		Assert.isTrue(true);
	}

	public function test_unloadAndStop()
	{
		Assert.isTrue(true);
	}
}

#if !flash
// Loads what is given this context, when the test says so
private class SlowLoader implements IDisplayObjectLoader
{
	public var context:LoaderContext;
	public var promise:Promise<DisplayObject> = new Promise<DisplayObject>();
	public var request:URLRequest;

	public function new() {}

	public function load(request:URLRequest, context:LoaderContext, contentLoaderInfo:LoaderInfo):Future<DisplayObject>
	{
		if (context != this.context) return null;

		this.request = request;
		return promise.future;
	}

	public function loadBytes(buffer:ByteArray, context:LoaderContext, contentLoaderInfo:LoaderInfo):Future<DisplayObject>
	{
		return context == this.context ? promise.future : null;
	}
}
#end

#if !flash
@:keep private class SlowLibrary extends AssetLibrary
{
	public static var last:SlowLibrary;

	public var unloads:Int = 0;

	private var loading:Promise<LimeAssetLibrary> = new Promise<LimeAssetLibrary>();

	public function new()
	{
		super();
		last = this;
	}

	public function finish():Void
	{
		loading.complete(this);
	}

	public override function load():Future<LimeAssetLibrary>
	{
		return loading.future;
	}

	public override function unload():Void
	{
		unloads++;
	}

	public override function getMovieClip(id:String):MovieClip
	{
		return new MovieClip();
	}
}
#end

private class RefusingParent extends Sprite
{
	public var error:Error = new Error("no");

	public override function addChild(child:DisplayObject):DisplayObject
	{
		throw error;
	}
}

package;

import openfl.display.BitmapData;
#if !flash
import openfl.display.IDisplayObjectLoader;
import openfl.display.LoaderInfo;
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
		Assert.equals("3 of 10,10 of 10", log.join(","));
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

	public function test_close()
	{
		Assert.isTrue(true);
	}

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

private class RefusingParent extends Sprite
{
	public var error:Error = new Error("no");

	public override function addChild(child:DisplayObject):DisplayObject
	{
		throw error;
	}
}

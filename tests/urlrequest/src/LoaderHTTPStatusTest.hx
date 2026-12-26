package;

import openfl.Lib;
import openfl.display.BitmapData;
import openfl.display.Loader;
import openfl.display.PNGEncoderOptions;
#if !flash
import openfl.display.LoaderInfo;
#end
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What a `Loader` and a `URLLoader` tell of a server of the test. Nothing is loaded without an
	application, so these tests pass there without a check. Expected values are what
	Adobe AIR 32 gives.
**/
class LoaderHTTPStatusTest extends Test
{
	private var server:LocalServer;
	#if !flash
	private var hadLoaderInfo:Bool;
	#end

	public function setup():Void
	{
		#if !flash
		// the one of the program, which there is with a stage only
		hadLoaderInfo = Lib.current.loaderInfo != null;
		if (!hadLoaderInfo) @:privateAccess Lib.current.__loaderInfo = LoaderInfo.create(null);
		#end
	}

	public function teardown():Void
	{
		#if !flash
		if (!hadLoaderInfo) @:privateAccess Lib.current.__loaderInfo = null;
		#end
		if (server != null) server.close();
		server = null;
	}

	private function load(async:Async, status:String, text:String, contentType:String, expected:String):Void
	{
		#if sys
		if (lime.app.Application.current == null)
		{
			Assert.pass();
			async.done();
			return;
		}
		#end

		server = new LocalServer();
		server.answer(status, text);
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var log:Array<String> = [];
		function end(event:Event):Void
		{
			log.push(event.type);
			Assert.equals(expected, log.join(","));
			async.done();
		}
		info.addEventListener(HTTPStatusEvent.HTTP_STATUS, function(event:HTTPStatusEvent)
		{
			Assert.equals(info, event.target);
			log.push("status " + event.status);
		});
		info.addEventListener(Event.COMPLETE, end);
		info.addEventListener(IOErrorEvent.IO_ERROR, end);
		var request = new URLRequest(server.url);
		request.contentType = contentType;
		loader.load(request);
	}

	@:timeout(60000)
	public function test_notFound(async:Async):Void
	{
		load(async, "404 Not Found", "nothing here", null, "status 404,ioError");
	}

	@:timeout(60000)
	public function test_noPicture(async:Async):Void
	{
		load(async, "200 OK", "this is no picture", null, "status 200,ioError");
	}

	#if !js
	// The numbers that `bytesLoaded` and `bytesTotal` have in the last progress event, and then
	private function loadPicture(async:Async, sized:Bool):Void
	{
		#if sys
		if (lime.app.Application.current == null)
		{
			Assert.pass();
			async.done();
			return;
		}
		#end

		var image = new BitmapData(20, 10, false, 0xFF0000);
		var bytes = image.encode(image.rect, new PNGEncoderOptions());
		server = new LocalServer();
		server.answerBytes(bytes, sized);
		var loader = new Loader();
		var info = loader.contentLoaderInfo;
		var progress:Array<String> = [];
		info.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent)
		{
			progress.push(event.bytesLoaded + "/" + event.bytesTotal);
			Assert.equals(progress[progress.length - 1], info.bytesLoaded + "/" + info.bytesTotal);
		});
		info.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			Assert.fail(event.text);
			async.done();
		});
		info.addEventListener(Event.COMPLETE, function(_)
		{
			// Flash gives 0 for a size that is not told, and Lime since 8.4 all that has come
			var total = !sized && info.bytesTotal == 0 ? 0 : bytes.length;
			var last = bytes.length + "/" + total;
			Assert.equals(last, progress[progress.length - 1]);
			Assert.equals(last, info.bytesLoaded + "/" + info.bytesTotal);
			Assert.equals(1, [for (one in progress) if (one == last) one].length);
			// not what the request says
			Assert.equals("image/png", info.contentType);
			Assert.equals(20, info.width);
			async.done();
		});
		var request = new URLRequest(server.url);
		request.contentType = "image/jpeg";
		loader.load(request);
	}

	@:timeout(60000)
	public function test_picture(async:Async):Void
	{
		loadPicture(async, true);
	}

	@:timeout(60000)
	public function test_picture_withoutSize(async:Async):Void
	{
		loadPicture(async, false);
	}

	@:timeout(60000)
	public function test_urlLoader(async:Async):Void
	{
		#if sys
		if (lime.app.Application.current == null)
		{
			Assert.pass();
			async.done();
			return;
		}
		#end

		server = new LocalServer();
		server.answer("200 OK", "twelve bytes");
		var loader = new URLLoader();
		var log:Array<String> = [];
		function add(event:Event):Void
		{
			log.push(event.type + " " + loader.bytesLoaded + "/" + loader.bytesTotal);
		}
		loader.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent)
		{
			add(event);
			Assert.equals(loader.bytesLoaded, Std.int(event.bytesLoaded));
			Assert.equals(loader.bytesTotal, Std.int(event.bytesTotal));
		});
		loader.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			Assert.fail(event.text);
			async.done();
		});
		loader.addEventListener(Event.COMPLETE, function(event:Event)
		{
			add(event);
			Assert.equals("progress 12/12,complete 12/12", log.slice(log.length - 2).join(","));
			if (log.length > 4)
			{
				async.done();
				return;
			}
			// the numbers stay until something has come
			while (log.length < 4) log.push("");
			loader.load(new URLRequest(server.url));
			Assert.equals("12/12", loader.bytesLoaded + "/" + loader.bytesTotal);
		});
		loader.load(new URLRequest(server.url));
		Assert.equals("0/0", loader.bytesLoaded + "/" + loader.bytesTotal);
	}
	#end

	#if !flash
	@:timeout(60000)
	public function test_manifest(async:Async):Void
	{
		// The library of this manifest is none that a Loader can display
		load(async, "200 OK", "{\"name\":\"empty\",\"assets\":\"ah\",\"version\":2}", "application/json", "status 200,ioError");
	}
	#end

	#if (js && html5)
	@:timeout(60000)
	public function test_script(async:Async):Void
	{
		load(async, "200 OK", "window.loaderHTTPStatusTest = 5;", "application/javascript", "status 200,complete");
	}
	#end
}

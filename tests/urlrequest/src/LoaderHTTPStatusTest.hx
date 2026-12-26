package;

import openfl.Lib;
import openfl.display.Loader;
#if !flash
import openfl.display.LoaderInfo;
#end
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	The status that a server of the test gives a `Loader`. Nothing is loaded without an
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

	@:timeout(10000)
	public function test_notFound(async:Async):Void
	{
		load(async, "404 Not Found", "nothing here", null, "status 404,ioError");
	}

	@:timeout(10000)
	public function test_noPicture(async:Async):Void
	{
		load(async, "200 OK", "this is no picture", null, "status 200,ioError");
	}

	#if !flash
	@:timeout(10000)
	public function test_manifest(async:Async):Void
	{
		// The library of this manifest is none that a Loader can display
		load(async, "200 OK", "{\"name\":\"empty\",\"assets\":\"ah\",\"version\":2}", "application/json", "status 200,ioError");
	}
	#end

	#if (js && html5)
	@:timeout(10000)
	public function test_script(async:Async):Void
	{
		load(async, "200 OK", "window.loaderHTTPStatusTest = 5;", "application/javascript", "status 200,complete");
	}
	#end
}

package;

import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.net.URLVariables;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Loads from a server of the test. Nothing is loaded without an application, so
	these tests pass there without a check.

	Expected values are what Adobe AIR 32 gives.
**/
class URLLoaderServerTest extends Test
{
	private static var FORMATS:Array<URLLoaderDataFormat> = [URLLoaderDataFormat.TEXT, URLLoaderDataFormat.BINARY, URLLoaderDataFormat.VARIABLES];

	@:timeout(10000)
	public function test_data(async:Async):Void
	{
		loadAll(async, null, function(loaders, log)
		{
			Assert.equals("complete,complete,complete", log.join(","));
			Assert.equals("a=1&b=2", loaders[0].data);
			Assert.equals("a=1&b=2", Std.string(loaders[1].data));
			var variables:URLVariables = loaders[2].data;
			Assert.equals("1", Reflect.field(variables, "a"));
			Assert.equals("2", Reflect.field(variables, "b"));
		});
	}

	// Nothing that is not signed passes
	@:timeout(10000)
	public function test_digest(async:Async):Void
	{
		loadAll(async, "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF", function(loaders, log)
		{
			Assert.equals("securityError,securityError,securityError", log.join(","));
			for (loader in loaders) Assert.isTrue(loader.data == null);
		});
	}

	private function loadAll(async:Async, digest:String, check:Array<URLLoader>->Array<String>->Void):Void
	{
		#if (!flash && !js)
		if (openfl.Lib.application == null)
		{
			async.done();
			Assert.pass();
			return;
		}
		#end
		var server = new LocalServer();
		server.answer("200 OK", "a=1&b=2");
		var log:Array<String> = [];
		var loaders:Array<URLLoader> = [];
		var onEnd = function(event:Event)
		{
			log.push(event.type);
			if (log.length != FORMATS.length) return;
			// after what else may come
			haxe.Timer.delay(function()
			{
				server.close();
				check(loaders, log);
				async.done();
			}, 100);
		};
		for (format in FORMATS)
		{
			var loader = new URLLoader();
			loaders.push(loader);
			loader.dataFormat = format;
			loader.addEventListener(Event.COMPLETE, onEnd);
			loader.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
			loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
			var request = new URLRequest(server.url);
			request.digest = digest;
			loader.load(request);
		}
	}
}

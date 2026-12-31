package;

import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.net.URLRequestHeader;
import openfl.net.URLVariables;
import openfl.utils.ByteArray;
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

	@:timeout(60000)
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

	#if !js
	@:timeout(60000)
	public function test_data_mark(async:Async):Void
	{
		// The mark that says a text is UTF-8 is no part of it
		loadAll(async, null, function(loaders, log)
		{
			Assert.equals("complete,complete,complete", log.join(","));
			Assert.equals("a=\u00E9", loaders[0].data);
			var bytes:ByteArray = loaders[1].data;
			Assert.equals(7, (bytes.length : Int));
			Assert.equals("a=\u00E9", bytes.readUTFBytes(7));
			Assert.equals("\u00E9", Reflect.field(loaders[2].data, "a"));
		}, [0xEF, 0xBB, 0xBF, "a".code, "=".code, 0xC3, 0xA9]);
	}
	#end

	// Nothing that is not signed passes
	@:timeout(60000)
	public function test_digest(async:Async):Void
	{
		loadAll(async, "0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF0123456789ABCDEF", function(loaders, log)
		{
			Assert.equals("securityError,securityError,securityError", log.join(","));
			for (loader in loaders) Assert.isTrue(loader.data == null);
		});
	}

	private static inline var FORM:String = "application/x-www-form-urlencoded";

	@:timeout(60000)
	public function test_request_data(async:Async):Void
	{
		var variables = new URLVariables("a=1&a=x+y&a=%C3%A9%26");
		var bytes = new ByteArray();
		bytes.writeUTFBytes("b=1");
		sendAll(async, [
			// There is no body for a GET, so the data goes with the address
			{method: "GET", data: variables, line: "GET /upload?a=1&a=x%20y&a=%C3%A9%26"},
			{method: "GET", data: "a=1 2&b=%41%zz\u00E9", line: "GET /upload?a=1%202&b=%41%zz%C3%A9"},
			{method: "GET", data: "a\tb\n!'(c)*", line: "GET /upload?ab!'(c)*"},
			{method: "GET", data: 1.5, line: "GET /upload?1.5"},
			{method: "GET", data: bytes, line: "GET /upload?b=1"},
			{method: "GET", data: "b", query: "?", line: "GET /upload?b"},
			{method: "GET", data: "b", query: "?a&", line: "GET /upload?a&b"},
			{method: "GET", data: null, query: "?a b\u00E9%20", line: "GET /upload?a%20b%C3%A9%20"},
			{method: "POST", data: variables, line: "POST /upload", body: "a=1&a=x%20y&a=%C3%A9%26", type: FORM},
			{method: "POST", data: "a=1 2&b=%41", query: "?q=1", line: "POST /upload?q=1", body: "a=1 2&b=%41", type: FORM},
			{method: "POST", data: 1.5, line: "POST /upload", body: "1.5", type: FORM},
			{method: "PUT", data: "x", line: "PUT /upload", body: "x", type: FORM},
			{method: "DELETE", data: variables, line: "DELETE /upload", body: "a=1&a=x%20y&a=%C3%A9%26", type: FORM},
			{method: "POST", data: "{}", contentType: "application/json", line: "POST /upload", body: "{}", type: "application/json"},
			{method: "POST", data: "{}", header: "text/x", line: "POST /upload", body: "{}", type: "text/x"},
			{method: "POST", data: bytes, contentType: "a/b", line: "POST /upload", body: "b=1", type: "a/b"}
		]);
	}

	private function sendAll(async:Async, requests:Array<SentRequest>):Void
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
		server.answer("200 OK", "");
		function next(_:Event):Void
		{
			var sent = requests.shift();
			if (sent == null)
			{
				server.close();
				async.done();
				return;
			}
			var loader = new URLLoader();
			var request = new URLRequest(server.url + (sent.query != null ? sent.query : ""));
			request.method = sent.method;
			request.data = sent.data;
			if (sent.contentType != null) request.contentType = sent.contentType;
			if (sent.header != null) request.requestHeaders = [new URLRequestHeader("Content-Type", sent.header)];
			function onEnd(event:Event):Void
			{
				Assert.equals(Event.COMPLETE, event.type, sent.line);
				Assert.equals(sent.line, server.requests.pop());
				var hasBody = sent.body != null;
				#if (!flash && !js && lime < "8.4.0")
				// Lime before 8.4 sends a body with POST and PUT only
				if (sent.method == "DELETE") hasBody = false;
				#end
				if (hasBody)
				{
					Assert.equals(sent.body, server.body, sent.line);
					Assert.equals(sent.type, server.headers.get("content-type"), sent.line);
				}
				next(event);
			}
			loader.addEventListener(Event.COMPLETE, onEnd);
			loader.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
			loader.load(request);
		}
		next(null);
	}

	private function loadAll(async:Async, digest:String, check:Array<URLLoader>->Array<String>->Void, answer:Array<Int> = null):Void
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
		#if !js
		if (answer != null)
		{
			var bytes = new ByteArray();
			for (byte in answer) bytes.writeByte(byte);
			server.answerBytes(bytes);
		}
		#end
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

private typedef SentRequest =
{
	var method:String;
	var data:Dynamic;
	var line:String;
	@:optional var query:String;
	@:optional var contentType:String;
	@:optional var header:String;
	@:optional var body:String;
	@:optional var type:String;
}

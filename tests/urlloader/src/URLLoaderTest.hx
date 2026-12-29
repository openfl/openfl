package;

import openfl.Lib;
import openfl.errors.TypeError;
import openfl.net.FileReference;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLStream;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import openfl.utils.ByteArray;
import utest.Async;
#end

class URLLoaderTest extends Test
{
	public function test_bytesLoaded()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.bytesLoaded;

		Assert.notNull(exists);
	}

	public function test_bytesTotal()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.bytesTotal;

		Assert.notNull(exists);
	}

	public function test_data()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.data;

		Assert.isNull(exists);
	}

	public function test_dataFormat()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.dataFormat;

		Assert.notNull(exists);
	}

	#if !flash
	// Loads two URLs at once, and gives what each of the loads dispatched, in the order of the URLs
	private function loadBoth(first:String, second:String, callback:Array<String>->Void):Void
	{
		var loader = new URLLoader();
		var results:Array<String> = [];
		var url:String = null;
		var status = -1;
		var expected = #if openfl_flash_strict 1 #else 2 #end;

		function finish(event:Event):Void
		{
			results.push([url, event.type, event.type == Event.COMPLETE ? loader.data : ""].join(" "));
			url = null;
			// Time for an event that should not come
			if (results.length == expected) haxe.Timer.delay(function()
			{
				results.sort(function(a, b) return a < b ? -1 : 1);
				callback(results);
			}, 300);
		}

		loader.addEventListener(HTTPStatusEvent.HTTP_RESPONSE_STATUS, function(event:HTTPStatusEvent) url = event.responseURL);
		loader.addEventListener(Event.COMPLETE, finish);
		loader.addEventListener(IOErrorEvent.IO_ERROR, finish);
		loader.load(new URLRequest(first));
		loader.load(new URLRequest(second));
	}

	@:timeout(20000)
	public function test_load_twice_errors(async:Async):Void
	{
		if (Lib.current.stage == null)
		{
			Assert.pass();
			async.done();
			return;
		}

		loadBoth("missing-1.txt", "missing-2.txt", function(results)
		{
			var expected = ["missing-1.txt ioError ", "missing-2.txt ioError "];
			#if openfl_flash_strict
			expected.shift();
			#end
			Assert.same(expected, results);
			async.done();
		});
	}

	#if sys
	@:timeout(20000)
	public function test_load_twice(async:Async):Void
	{
		if (Lib.current.stage == null)
		{
			Assert.pass();
			async.done();
			return;
		}

		sys.io.File.saveContent("load-1.txt", "one");
		sys.io.File.saveContent("load-2.txt", "two");

		loadBoth("load-1.txt", "load-2.txt", function(results)
		{
			var expected = ["load-1.txt complete one", "load-2.txt complete two"];
			#if openfl_flash_strict
			expected.shift();
			#end
			Assert.same(expected, results);
			sys.FileSystem.deleteFile("load-1.txt");
			sys.FileSystem.deleteFile("load-2.txt");
			async.done();
		});
	}
	#end
	#end

	public function test_new_()
	{
		var loader = new URLLoader();

		Assert.equals(0, loader.bytesLoaded);
		Assert.equals(0, loader.bytesTotal);

		Assert.equals(URLLoaderDataFormat.TEXT, loader.dataFormat);
	}

	public function test_close()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.close;

		Assert.notNull(exists);
	}

	public function test_load()
	{
		// TODO: Confirm functionality

		var urlLoader = new URLLoader();
		var exists = urlLoader.load;

		Assert.notNull(exists);
	}

	public function test_noRequest()
	{
		var calls:Array<Void->Void> = [
			function() new URLLoader().load(null),
			function() new URLStream().load(null),
			function() new FileReference().download(null),
			function() Lib.navigateToURL(null),
			function() Lib.sendToURL(null)
		];
		for (i in 0...calls.length)
		{
			var text = null;
			try
			{
				calls[i]();
			}
			catch (error:TypeError)
			{
				text = error.errorID + " " + error.message;
			}
			Assert.equals("2007 Error #2007: Parameter request must be non-null.", text, "call " + i);
		}
	}

	#if (lime && !flash)
	// A loader whose request has ended with this answer. Nothing is loaded for real.
	private function answered(format:URLLoaderDataFormat, listener:URLLoader->HTTPStatusEvent->Void = null):URLLoader
	{
		var loader = new URLLoader();
		loader.dataFormat = format;
		loader.load(new URLRequest("missing.bin"));
		loader.close();
		if (listener != null) loader.addEventListener(HTTPStatusEvent.HTTP_STATUS, listener.bind(loader));
		return loader;
	}

	public function test_data_ofError()
	{
		// What the server says with an error has the format that was asked for
		var loader = answered(BINARY);
		var request:Dynamic = @:privateAccess loader.__httpRequest;
		request.responseData = haxe.io.Bytes.ofString("gone");
		var text:String = null;
		var onError = function(_)
		{
			var bytes:ByteArray = loader.data;
			text = bytes.length + " " + bytes.position + " " + bytes.readUTFBytes(bytes.length);
		};
		loader.addEventListener(IOErrorEvent.IO_ERROR, onError);
		@:privateAccess loader.httpRequest_onError(404, request);
		// Older Limes tell of the file that is missing later, though the loader was closed
		loader.removeEventListener(IOErrorEvent.IO_ERROR, onError);
		Assert.equals("4 0 gone", text);
		Assert.isTrue((loader.data is ByteArrayData));

		request.responseData = null;
		loader = answered(BINARY);
		request = @:privateAccess loader.__httpRequest;
		@:privateAccess loader.httpRequest_onError("none", request);
		Assert.isNull(loader.data);
	}

	#if openfl_flash_strict
	public function test_load_inStatusListener()
	{
		// The load that is over tells no more once another one has begun
		var log = [];
		var loads = 0;
		var loader = answered(TEXT, function(loader, event)
		{
			log.push("status");
			loads++;
			if (loads > 1) return;
			loader.load(new URLRequest("second.txt"));
			loader.close();
		});
		loader.addEventListener(IOErrorEvent.IO_ERROR, function(_) log.push("ioError"));
		var request:Dynamic = @:privateAccess loader.__httpRequest;
		request.responseData = "first";
		@:privateAccess loader.httpRequest_onError(404, request);
		Assert.isNull(loader.data);
		// Without an Application, older Limes have ended the second load by now
		if (log.join(" ") == "status") @:privateAccess loader.httpRequest_onError(404, loader.__httpRequest);
		Assert.equals("status status ioError", log.join(" "));
	}
	#end
	#end
}

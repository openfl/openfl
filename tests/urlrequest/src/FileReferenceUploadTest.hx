package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.DataEvent;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.PermissionEvent;
import openfl.events.ProgressEvent;
import openfl.net.FileReference;
import openfl.net.URLRequest;
import openfl.net.URLRequestDefaults;
import openfl.net.URLRequestHeader;
import openfl.net.URLRequestMethod;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !js
import openfl.filesystem.File;
#end
#if flash
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end

/**
	Uploads a file to a server socket of the test. A browser cannot open one, so
	its request object is replaced there. Nothing is loaded without an
	application, so those tests pass there without a check.

	Expected values are what Adobe AIR 32 gives.
**/
class FileReferenceUploadTest extends Test
{
	private static inline var TEXT:String = "hello file";

	#if !js
	private var files:Array<File> = [];
	#end
	private var log:Array<String>;
	private var server:LocalServer;

	public function setup():Void
	{
		log = [];
	}

	public function teardown():Void
	{
		if (server != null) server.close();
		server = null;
		#if !js
		for (file in files)
		{
			if (file.exists) file.deleteFile();
		}
		files = [];
		#end
	}

	public function test_permissionStatus():Void
	{
		Assert.equals("granted", Std.string(FileReference.permissionStatus));
	}

	public function test_requestPermission():Void
	{
		var file = new FileReference();
		file.addEventListener(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent)
		{
			log.push(event.type + " " + Std.string(event.status));
		});
		file.requestPermission();
		Assert.equals("permissionStatus granted", log.join(","));
	}

	public function test_uploadUnencoded_parameters():Void
	{
		var none = watch(new FileReference());
		var get = new URLRequest("http://127.0.0.1:1/");
		Assert.equals("TypeError 2007", errorOf(function() none.uploadUnencoded(null)));
		// GET is the default
		Assert.equals("ArgumentError 2004", errorOf(function() none.uploadUnencoded(get)));
		Assert.equals("Error 2037", errorOf(function() none.uploadUnencoded(put(null))));

		var file = watch(createFile(TEXT));
		Assert.equals("TypeError 2007", errorOf(function() file.uploadUnencoded(null)));
		Assert.equals("TypeError 2007", errorOf(function() file.uploadUnencoded(put(null))));
		get.method = "get";
		Assert.equals("ArgumentError 2004", errorOf(function() file.uploadUnencoded(get)));
		#if !flash
		// where the property already refuses it
		get.method = null;
		Assert.equals("TypeError 2007", errorOf(function() file.uploadUnencoded(get)));
		#end
		Assert.equals("", log.join(","));
	}

	#if !js
	@:timeout(10000)
	public function test_uploadUnencoded_noFile(async:Async):Void
	{
		var directory = File.createTempDirectory();
		directory.createDirectory();
		var missing = directory.resolvePath("missing.txt");
		for (file in [missing, directory])
		{
			watch(file);
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put("http://127.0.0.1:1/"))));
		}
		wait(function() return log.length == 2, async, function()
		{
			Assert.equals("ioError 2038,ioError 2038", log.join(","));
			directory.deleteDirectory();
		});
	}
	#end

	public function test_uploadUnencoded_protocol():Void
	{
		for (url in ["app:/x", "file:///c:/x", "ftp://127.0.0.1/x"])
		{
			log = [];
			var file = watch(createFile(TEXT));
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put(url))));
			Assert.equals("ioError 2039", log.join(","));
			// it is not in progress, so that this is no error either
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put(url))));
		}
	}

	@:timeout(10000)
	public function test_uploadUnencoded(async:Async):Void
	{
		if (!start(async)) return;
		var file = watch(createFile(TEXT));
		var request = put(server.url);
		request.data = "ignored";
		request.contentType = "text/plain";
		request.requestHeaders = [new URLRequestHeader("X-Mine", "1"), new URLRequestHeader("accept", "text/plain")];
		server.answer("200 OK", "the answer");
		file.uploadUnencoded(request);
		Assert.equals("Error 2174", errorOf(function() file.uploadUnencoded(request)));
		// The request belongs to the caller
		Assert.equals("ignored", request.data);
		Assert.equals(2, request.requestHeaders.length);
		request.url = "http://127.0.0.1:1/";

		wait(function() return has("uploadCompleteData"), async, function()
		{
			Assert.equals("open,progress 10/10,httpResponseStatus 200,complete,uploadCompleteData the answer", events());
			Assert.equals(1, server.requests.length);
			Assert.equals("PUT /upload", server.requests[0]);
			Assert.equals(TEXT, server.body);
			Assert.equals("text/plain", server.headers.get("content-type"));
			Assert.equals("text/plain", server.headers.get("accept"));
			Assert.equals("no-cache", server.headers.get("cache-control"));
			Assert.equals("1", server.headers.get("x-mine"));
		});
	}

	#if !flash
	@:timeout(10000)
	public function test_uploadUnencoded_login(async:Async):Void
	{
		if (!start(async)) return;
		server.protect("Basic realm=\"r\"", "Basic dTpw");
		server.answer("200 OK", "");
		var host = server.url.split("/")[2];
		URLRequestDefaults.setLoginCredentialsForHost(host, "u", "p");
		var file = watch(createFile(TEXT));
		var request = put(server.url);
		request.authenticate = false;
		file.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			Assert.equals(1, server.requests.length);
			Assert.isFalse(server.headers.exists("authorization"));
			log = [];
			request.authenticate = true;
			file.uploadUnencoded(request);
		});
		file.uploadUnencoded(request);

		wait(function() return has("complete"), async, function()
		{
			URLRequestDefaults.setLoginCredentialsForHost(host, null, null);
			Assert.equals("open,progress 10/10,httpResponseStatus 200,complete", events());
			// A browser would ask the user, so that it has the login from the start there
			Assert.equals(#if js 2 #else 3 #end, server.requests.length);
			Assert.equals(TEXT, server.body);
		});
	}
	#end

	@:timeout(10000)
	public function test_uploadUnencoded_noAnswer(async:Async):Void
	{
		if (!start(async)) return;
		var file = watch(createFile(TEXT));
		var request = put(server.url);
		request.method = URLRequestMethod.POST;
		server.answer("201 Created", "");
		#if flash
		// AIR takes an upload from a listener of this one, but never tells its end
		var count = 1;
		#else
		var count = 2;
		file.addEventListener(Event.COMPLETE, function(event:Event)
		{
			// It has ended for its listeners
			if (server.requests.length == 1) file.uploadUnencoded(put(server.url));
		});
		#end
		file.uploadUnencoded(request);

		wait(function() return log.filter(function(line) return line == "complete").length == count, async, function()
		{
			var once = "open,progress 10/10,httpResponseStatus 201,complete";
			Assert.equals([for (i in 0...count) once].join(","), events());
			Assert.equals(["POST /upload", "PUT /upload"].slice(0, count).join(","), server.requests.join(","));
			Assert.equals("text/*", server.headers.get("accept"));
		});
	}

	@:timeout(10000)
	public function test_uploadUnencoded_error(async:Async):Void
	{
		if (!start(async)) return;
		var file = watch(createFile(TEXT));
		server.answer("404 Not Found", "no such place");
		file.uploadUnencoded(put(server.url));

		wait(function() return has("ioError"), async, function()
		{
			Assert.equals("open,progress 10/10,httpResponseStatus 404,httpStatus 404,uploadCompleteData no such place,ioError 2038", events());
			// The next one may start
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put("app:/x"))));
		});
	}

	@:timeout(10000)
	public function test_uploadUnencoded_cancel(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var file = watch(createFile(TEXT));
		file.uploadUnencoded(put(server.url));
		file.cancel();
		log = [];
		// Nothing is in progress any more
		file.cancel();
		var other = createFile(TEXT);
		var done = false;
		var end = function(event:Event) done = true;
		other.addEventListener(Event.COMPLETE, end);
		other.addEventListener(IOErrorEvent.IO_ERROR, end);
		other.uploadUnencoded(put(server.url));

		wait(function() return done, async, function()
		{
			Assert.equals("", log.join(","));
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put("app:/x"))));
		});
	}

	#if !js
	public function test_cancel_idle():Void
	{
		// There may be nothing to cancel
		var file = watch(createFile(TEXT));
		file.addEventListener(Event.CANCEL, function(event:Event) log.push("cancel"));
		Assert.equals("none", errorOf(file.cancel));
		Assert.equals("", log.join(","));
	}
	#end

	@:timeout(10000)
	public function test_upload(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var cancelled = watch(createFile("not this one"));
		cancelled.upload(new URLRequest(server.url));
		cancelled.cancel();
		log = [];
		var file = watch(createFile(TEXT));
		file.upload(new URLRequest(server.url), "Field");

		wait(function() return has("uploadCompleteData"), async, function()
		{
			Assert.isTrue(StringTools.endsWith(events(), "httpResponseStatus 200,complete,uploadCompleteData the answer"), events());
			Assert.equals("POST /upload", server.requests[server.requests.length - 1]);
			Assert.isTrue(server.body.indexOf("name=\"Field\"") > -1);
			Assert.isTrue(server.body.indexOf(TEXT) > -1);
			// AIR ends without a new line
			Assert.isTrue(StringTools.endsWith(StringTools.rtrim(server.body), "--"));
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put("app:/x"))));
		});
	}

	private function createFile(text:String):FileReference
	{
		#if js
		var file = new FileReference();
		// What the user does with the file dialog
		js.Syntax.code("var chosen = new DataTransfer(); chosen.items.add(new File([{0}], 'a.txt')); {1}.files = chosen.files", text,
			@:privateAccess file.__inputControl);
		@:privateAccess file.name = "a.txt";
		return file;
		#else
		var file = File.createTempFile();
		#if flash
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(text);
		stream.close();
		#else
		// FileStream needs Haxe 4
		sys.io.File.saveContent(file.nativePath, text);
		#end
		files.push(file);
		return file;
		#end
	}

	private function put(url:String):URLRequest
	{
		var request = new URLRequest(url);
		request.method = URLRequestMethod.PUT;
		return request;
	}

	private function errorOf(call:Void->Void):String
	{
		try
		{
			call();
		}
		catch (error:TypeError)
		{
			return "TypeError " + error.errorID;
		}
		catch (error:ArgumentError)
		{
			return "ArgumentError " + error.errorID;
		}
		catch (error:Error)
		{
			return "Error " + error.errorID;
		}
		return "none";
	}

	// One progress event, at the end, is what every target gives for a small file
	private function events():String
	{
		return log.filter(function(line) return !StringTools.startsWith(line, "progress") || line == "progress 10/10").join(",");
	}

	private function has(type:String):Bool
	{
		return log.filter(function(line) return StringTools.startsWith(line, type)).length > 0;
	}

	private function start(async:Async):Bool
	{
		#if (!flash && !js)
		if (openfl.Lib.application == null)
		{
			async.done();
			Assert.pass();
			return false;
		}
		#end
		server = new LocalServer();
		return true;
	}

	private function wait(until:Void->Bool, async:Async, check:Void->Void):Void
	{
		#if (!flash && !js)
		if (openfl.Lib.application == null)
		{
			// Timers do not run either
			check();
			async.done();
			return;
		}
		#end
		var timer = new haxe.Timer(20);
		var count = 0;
		timer.run = function()
		{
			// The time limit of the test is longer, so that the log shows what is missing
			if (!until() && ++count < 150) return;
			timer.stop();
			// after what else may come
			haxe.Timer.delay(function()
			{
				check();
				async.done();
			}, 150);
		};
	}

	private function watch(file:FileReference):FileReference
	{
		for (type in [Event.OPEN, Event.COMPLETE])
		{
			file.addEventListener(type, function(event:Event) log.push(event.type));
		}
		for (type in [HTTPStatusEvent.HTTP_STATUS, HTTPStatusEvent.HTTP_RESPONSE_STATUS])
		{
			file.addEventListener(type, function(event:HTTPStatusEvent) log.push(event.type + " " + event.status));
		}
		file.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent) log.push("progress " + event.bytesLoaded + "/" + event.bytesTotal));
		file.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push("ioError " + event.errorID));
		file.addEventListener(DataEvent.UPLOAD_COMPLETE_DATA, function(event:DataEvent)
		{
			log.push("uploadCompleteData " + event.data);
			#if (flash || lime >= "8.4.0")
			// Lime before 8.4 gives the bytes of an answer that is an error
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event.data, String));
			#end
		});
		return file;
	}
}

package;

import openfl.errors.Error;
import openfl.events.DataEvent;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.PermissionEvent;
import openfl.events.ProgressEvent;
import openfl.net.FileReference;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.net.URLRequestDefaults;
import openfl.net.URLRequestHeader;
import openfl.net.URLRequestMethod;
import openfl.net.URLVariables;
import openfl.utils.ByteArray;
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
		watch(new FileReference()).requestPermission();
		Assert.equals("permissionStatus granted", log.join(","));
	}

	public function test_uploadUnencoded_parameters():Void
	{
		var get = "ArgumentError 2004 Error #2004: One of the parameters is invalid.";
		var sequence = "Error 2037 Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.";
		var nullRequest = "TypeError 2007 Error #2007: Parameter request must be non-null.";
		var nullUrl = "TypeError 2007 Error #2007: Parameter url must be non-null.";
		var none = watch(new FileReference());
		var request = new URLRequest("http://127.0.0.1:1/");
		Assert.equals(nullRequest, errorOf(function() none.uploadUnencoded(null)));
		// GET is the default
		Assert.equals(get, errorOf(function() none.uploadUnencoded(request)));
		Assert.equals(sequence, errorOf(function() none.uploadUnencoded(put(null))));

		var file = watch(createFile(TEXT));
		Assert.equals(nullRequest, errorOf(function() file.uploadUnencoded(null)));
		Assert.equals(nullUrl, errorOf(function() file.uploadUnencoded(put(null))));
		request.method = "get";
		Assert.equals(get, errorOf(function() file.uploadUnencoded(request)));
		#if !flash
		// where the property already refuses it
		request.method = null;
		Assert.equals("TypeError 2007 Error #2007: Parameter method must be non-null.", errorOf(function() file.uploadUnencoded(request)));
		#end
		Assert.equals("", log.join(","));
	}

	public function test_upload_noRequest():Void
	{
		Assert.equals("TypeError 2007 Error #2007: Parameter request must be non-null.", errorOf(function() createFile(TEXT).upload(null)));
	}

	#if !js
	@:timeout(60000)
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
			var error = "ioError 2038 Error #2038: File I/O Error. URL: http://127.0.0.1:1/";
			Assert.equals([error, error].join(","), log.join(","));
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
			Assert.equals("ioError 2039 Error #2039: Invalid remote URL protocol. The remote URL protocol must be HTTP or HTTPS. URL: " + url, log.join(","));
			// it is not in progress, so that this is no error either
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put(url))));
		}
	}

	@:timeout(60000)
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
		Assert.equals("Error 2174 Error #2174: Only one download, upload, load or save operation can be active at a time on each FileReference.", errorOf(function() file.uploadUnencoded(request)));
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
	@:timeout(60000)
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
			request.requestHeaders = null;
			file.uploadUnencoded(request);
		});
		file.uploadUnencoded(request);

		wait(function() return has("complete"), async, function()
		{
			URLRequestDefaults.setLoginCredentialsForHost(host, null, null);
			Assert.equals("open,progress 10/10,httpResponseStatus 200,complete", events());
			// A browser would ask the user, so that it has the login from the start there
			Assert.equals(#if js 2 #else 3 #end, server.requests.length);
			Assert.equals("text/*", server.headers.get("accept"));
			Assert.equals(TEXT, server.body);
		});
	}
	#end

	@:timeout(60000)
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

	@:timeout(60000)
	public function test_uploadUnencoded_error(async:Async):Void
	{
		if (!start(async)) return;
		var file = watch(createFile(TEXT));
		server.answer("404 Not Found", "no such place");
		file.uploadUnencoded(put(server.url));

		wait(function() return has("ioError"), async, function()
		{
			Assert.equals("open,progress 10/10,httpResponseStatus 404,httpStatus 404,uploadCompleteData no such place,ioError 2038 Error #2038: File I/O Error. URL: "
				+ server.url, events());
			// The next one may start
			Assert.equals("none", errorOf(function() file.uploadUnencoded(put("app:/x"))));
		});
	}

	@:timeout(60000)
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

	@:timeout(60000)
	public function test_uploadUnencoded_otherAnswers(async:Async):Void
	{
		if (!start(async)) return;
		var servers = [server, new LocalServer(), new LocalServer()];
		servers[0].answer("300 Multiple Choices", "one of these");
		servers[1].answer("299 Fine", "");
		// Nobody answers here
		servers[2].close();
		var logs:Array<Array<String>> = [];
		for (other in servers)
		{
			var lines:Array<String> = [];
			logs.push(lines);
			watch(createFile(TEXT), function(line:String) lines.push(line)).uploadUnencoded(put(other.url));
		}

		wait(function() return logs.filter(function(lines) return has("ioError", lines) || has("complete", lines)).length == logs.length, async, function()
		{
			servers[1].close();
			var error = "ioError 2038 Error #2038: File I/O Error. URL: ";
			Assert.equals("open,progress 10/10,httpResponseStatus 300,httpStatus 300,uploadCompleteData one of these," + error + servers[0].url, events(logs[0]));
			Assert.equals("open,progress 10/10,httpResponseStatus 299,complete", events(logs[1]));
			Assert.equals("open," + error + servers[2].url, events(logs[2]));
		});
	}

	#if !flash
	// AIR goes on once the answer is there, or crashes
	@:timeout(60000)
	public function test_uploadUnencoded_cancelInAListener(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var other = new LocalServer();
		other.answer("404 Not Found", "no such place");
		var cases = [
			{url: server.url, events: ["open", "progress 10/10", "httpResponseStatus 200"]},
			{url: other.url, events: ["open", "progress 10/10", "httpResponseStatus 404", "httpStatus 404", "uploadCompleteData no such place"]}
		];
		var logs:Array<Array<String>> = [];
		var expected:Array<String> = [];
		for (group in cases)
		{
			for (i in 0...group.events.length)
			{
				var lines:Array<String> = [];
				logs.push(lines);
				expected.push(group.events.slice(0, i + 1).join(","));
				var file = createFile(TEXT);
				watch(file, function(line:String)
				{
					lines.push(line);
					if (line == group.events[i]) file.cancel();
				}).uploadUnencoded(put(group.url));
			}
		}

		wait(function() return [for (lines in logs) events(lines)].join(";") == expected.join(";"), async, function()
		{
			other.close();
			Assert.same(expected, [for (lines in logs) events(lines)]);
		});
	}
	#end

	#if !flash
	@:access(openfl.net.FileReference)
	public function test_addDefaultHeader():Void
	{
		var request = new URLRequest();
		request.requestHeaders = [new URLRequestHeader(null, "a"), new URLRequestHeader("X-Accept", "b")];
		var file = new FileReference();
		file.__addDefaultHeader(request, "Accept", "text/*");
		file.__addDefaultHeader(request, "accept", "none");
		Assert.equals(3, request.requestHeaders.length);
		Assert.equals("Accept", request.requestHeaders[2].name);
		Assert.equals("text/*", request.requestHeaders[2].value);
	}

	@:access(openfl.net.FileReference)
	public function test_uploadUnencoded_events():Void
	{
		var status = function(type:String, status:Int) return new HTTPStatusEvent(type, false, false, status);
		var progress = function(bytes:Int) return new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytes, 10);
		var file = watch(new FileReference());
		var fails = 0;
		var send = function():ManualLoader
		{
			log = [];
			var loader = new ManualLoader();
			loader.data = "answer";
			file.__uploadLoader = file.__urlLoader = loader;
			file.__sendUnencoded(loader, new URLRequest(), 10, function() fails++);
			return loader;
		};

		// Never less than before, and never more than the file has
		var loader = send();
		Assert.equals(1, loader.loads);
		for (bytes in [0, 0, 4, 4, 3, 14, 15]) loader.dispatchEvent(progress(bytes));
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_RESPONSE_STATUS, 200));
		Assert.equals("open,progress 0/10,progress 4/10,progress 10/10,httpResponseStatus 200", log.join(","));

		// All of it was sent if there is an answer
		loader = send();
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_RESPONSE_STATUS, 500));
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_STATUS, 500));
		Assert.equals("open,progress 10/10,httpResponseStatus 500,httpStatus 500", log.join(","));

		// Without an answer, there is no status
		loader = send();
		loader.data = null;
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_RESPONSE_STATUS, 0));
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_STATUS, 0));
		Assert.equals(0, fails);
		loader.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		Assert.equals("open", log.join(","));
		Assert.equals(1, fails);

		// Nothing comes after cancel()
		loader = send();
		file.cancel();
		loader.dispatchEvent(progress(5));
		for (type in [HTTPStatusEvent.HTTP_RESPONSE_STATUS, HTTPStatusEvent.HTTP_STATUS]) loader.dispatchEvent(status(type, 404));
		loader.dispatchEvent(new Event(Event.COMPLETE));
		loader.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		Assert.equals("open", log.join(","));
		Assert.equals(1, fails);

		// also in a listener, and the file is not even sent then
		var cancel = function(event:Event) file.cancel();
		file.addEventListener(ProgressEvent.PROGRESS, cancel);
		loader = send();
		loader.dispatchEvent(status(HTTPStatusEvent.HTTP_RESPONSE_STATUS, 200));
		Assert.equals("open,progress 10/10", log.join(","));
		file.removeEventListener(ProgressEvent.PROGRESS, cancel);
		file.addEventListener(DataEvent.UPLOAD_COMPLETE_DATA, cancel);
		loader = send();
		loader.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		Assert.equals("open,uploadCompleteData answer", log.join(","));
		Assert.equals(1, fails);
		file.addEventListener(Event.OPEN, cancel);
		Assert.equals(0, send().loads);
	}

	@:access(openfl.net.FileReference)
	public function test_upload_events():Void
	{
		var file = watch(new FileReference());
		file.name = "a.txt";
		var loader = new ManualLoader();
		file.__uploadFileBytes(loader, new URLRequest(), "Filedata", new ByteArray());
		// An upload that has ended does not end the one after it
		var next = file.__uploadLoader = new ManualLoader();
		loader.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 200));
		Assert.isTrue(file.__uploadLoader == next);
		file.__uploadLoader = loader;
		loader.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 500));
		Assert.isNull(file.__uploadLoader);
		// There may be no data
		loader.dispatchEvent(new Event(Event.COMPLETE));
		Assert.equals("complete,httpStatus 500,uploadCompleteData", log.join(","));
	}

	// AIR throws error 2037 without a file
	@:access(openfl.net.FileReference)
	public function test_upload_noFile():Void
	{
		var files:Array<FileReference> = [new FileReference()];
		#if !js
		var directory = File.createTempDirectory();
		directory.createDirectory();
		files.push(directory);
		files.push(directory.resolvePath("missing.txt"));
		#end
		for (file in files)
		{
			file.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push(event.type));
			file.upload(new URLRequest("http://127.0.0.1:1/"));
			// cancel() is still for what went on before
			Assert.isNull(file.__urlLoader);
		}
		// during the call
		Assert.equals(files.length, log.length);
		#if !js
		directory.deleteDirectory();
		#end
	}
	#end

	#if js
	// Data without a file, as a subclass may have it, is sent as well, but a file comes first
	@:timeout(60000)
	public function test_uploadUnencoded_data(async:Async):Void
	{
		if (!start(async)) return;
		var bytes = new ByteArray();
		bytes.writeUTFBytes("some data");
		var other = new LocalServer();
		other.answer("200 OK", "the other answer");
		var file = new FileReference();
		@:privateAccess file.data = bytes;
		watch(file).uploadUnencoded(put(server.url));
		file = createFile(TEXT);
		@:privateAccess file.data = bytes;
		watch(file).uploadUnencoded(put(other.url));
		wait(function() return log.filter(function(line) return line == "complete").length == 2, async, function()
		{
			other.close();
			Assert.equals("some data", server.body);
			Assert.equals(TEXT, other.body);
		});
	}

	@:timeout(60000)
	public function test_unreadableFile(async:Async):Void
	{
		if (!start(async)) return;
		var original = js.Syntax.code("window.FileReader");
		js.Syntax.code("window.FileReader = function() { this.readAsArrayBuffer = function() { setTimeout(this.onerror, 1); }; }");
		var url = server.url;
		var file = watch(createFile(TEXT));
		file.uploadUnencoded(put(url));
		var formFile = createFile(TEXT);
		formFile.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) log.push("upload " + event.type));
		formFile.upload(new URLRequest(url));
		var cancelled = watch(createFile(TEXT));
		cancelled.uploadUnencoded(put(url));
		cancelled.cancel();
		haxe.Timer.delay(function()
		{
			js.Syntax.code("window.FileReader = {0}", original);
			Assert.equals("ioError 2038 Error #2038: File I/O Error. URL: " + url + ",upload ioError", log.join(","));
			// It has ended, so another may begin
			log = [];
			file.uploadUnencoded(put(url));
			wait(function() return has("complete"), async, function() Assert.equals(TEXT, server.body));
		}, 100);
	}
	#end

	@:timeout(60000)
	public function test_upload_getVariables(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var data:Dynamic = new URLVariables();
		Reflect.setField(data, "a b&", ["c d&", "\u00e4+%"]);
		var request = new URLRequest(server.url);
		request.data = data;
		request.requestHeaders = [new URLRequestHeader("X-Mine", "1")];
		watch(createFile(TEXT)).upload(request);
		wait(function() return has("complete"), async, function()
		{
			Assert.equals("POST /upload?a%20b%26=c%20d%26&a%20b%26=%C3%A4%2B%25", server.requests.join(","));
			// The request belongs to the caller, who may use it again. Only its method changes
			Assert.equals(server.url, request.url);
			Assert.equals("POST", request.method);
			Assert.isNull(request.contentType);
			Assert.equals(1, request.requestHeaders.length);
			Assert.isTrue(request.data == data);
		});
	}

	// The name of each part of the body, and what it holds
	private function parts():String
	{
		var boundary = server.body.substr(0, server.body.indexOf("\r\n"));
		var result = [];
		for (part in server.body.split(boundary))
		{
			var start = part.indexOf("name=\"");
			if (start == -1) continue;
			start += 6;
			var name = part.substring(start, part.indexOf("\"", start));
			var value = StringTools.trim(part.substr(part.indexOf("\r\n\r\n")));
			result.push(name == "Filename" ? name : name + "=" + value);
		}
		return result.join(",");
	}

	@:timeout(60000)
	public function test_upload_postVariables(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var data:Dynamic = new URLVariables();
		Reflect.setField(data, "a b&", ["c d&", 2]);
		var request = new URLRequest(server.url);
		request.data = data;
		request.method = URLRequestMethod.POST;
		request.contentType = "text/own";
		request.requestHeaders = [new URLRequestHeader("X-Mine", "1"), new URLRequestHeader("Accept", "text/plain")];
		watch(createFile(TEXT)).upload(request);
		wait(function() return has("complete"), async, function()
		{
			Assert.equals("POST /upload", server.requests.join(","));
			Assert.equals("Filename,a b&=c d&,a b&=2,Filedata=" + TEXT + ",Upload=Submit Query", parts());
			Assert.equals("1", server.headers.get("x-mine"));
			Assert.equals("text/plain", server.headers.get("accept"));
			Assert.equals("no-cache", server.headers.get("cache-control"));
			Assert.isTrue(StringTools.startsWith(server.headers.get("content-type"), "multipart/form-data; boundary="));
			Assert.equals("text/own", request.contentType);
			Assert.equals(2, request.requestHeaders.length);
		});
	}

	@:timeout(60000)
	public function test_upload_postText(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		var request = new URLRequest(server.url);
		request.data = "a=b c&d=e";
		request.method = URLRequestMethod.POST;
		watch(createFile(TEXT)).upload(request);
		wait(function() return has("complete"), async, function()
		{
			Assert.equals("Filename,a=b c,d=e,Filedata=" + TEXT + ",Upload=Submit Query", parts());
		});
	}

	@:timeout(60000)
	public function test_upload_emptyAnswer(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "");
		watch(createFile(TEXT)).upload(new URLRequest(server.url));
		wait(function() return has(#if flash "complete" #else "uploadCompleteData" #end), async, function()
		{
			// AIR has no event for an answer without text, but OpenFL always had
			Assert.equals("httpResponseStatus 200,complete" #if !flash + ",uploadCompleteData" #end, log.filter(function(line) return line != "open"
				&& !StringTools.startsWith(line, "progress")).join(","));
		});
	}

	#if !js
	public function test_cancel_idle():Void
	{
		// There may be nothing to cancel
		var file = watch(createFile(TEXT));
		Assert.equals("none", errorOf(file.cancel));
		Assert.equals("", log.join(","));
	}
	#end

	@:timeout(60000)
	public function test_upload(async:Async):Void
	{
		if (!start(async)) return;
		server.answer("200 OK", "the answer");
		#if (flash || js || lime >= "8.4.0")
		// Lime before 8.4 goes on with a load that was cancelled
		var cancelled = watch(createFile("not this one"));
		cancelled.upload(new URLRequest(server.url));
		cancelled.cancel();
		log = [];
		#end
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
		catch (error:Error)
		{
			return error.name + " " + error.errorID + " " + error.message;
		}
		return "none";
	}

	// One progress event, at the end, is what every target gives for a small file
	private function events(lines:Array<String> = null):String
	{
		return (lines != null ? lines : log).filter(function(line) return !StringTools.startsWith(line, "progress") || line == "progress 10/10").join(",");
	}

	private function has(type:String, lines:Array<String> = null):Bool
	{
		return (lines != null ? lines : log).filter(function(line) return StringTools.startsWith(line, type)).length > 0;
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

	private function watch(file:FileReference, add:String->Void = null):FileReference
	{
		if (add == null) add = function(line:String) log.push(line);
		var watchType = function(type:String, describe:Dynamic->String)
		{
			file.addEventListener(type, function(event:Event)
			{
				Assert.isFalse(event.bubbles || event.cancelable, type);
				var details = describe(event);
				add(event.type + (details != "" ? " " + details : ""));
			});
		};
		for (type in [Event.OPEN, Event.COMPLETE, Event.CANCEL]) watchType(type, function(event:Event) return "");
		for (type in [HTTPStatusEvent.HTTP_STATUS, HTTPStatusEvent.HTTP_RESPONSE_STATUS])
		{
			watchType(type, function(event:HTTPStatusEvent) return Std.string(event.status));
		}
		watchType(ProgressEvent.PROGRESS, function(event:ProgressEvent) return event.bytesLoaded + "/" + event.bytesTotal);
		watchType(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent) return event.errorID + " " + event.text);
		watchType(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent) return Std.string(event.status));
		watchType(DataEvent.UPLOAD_COMPLETE_DATA, function(event:DataEvent)
		{
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event.data, String));
			return event.data;
		});
		return file;
	}
}

#if !flash
// Loads nothing: the test dispatches its events
private class ManualLoader extends URLLoader
{
	public var loads:Int = 0;

	override public function load(request:URLRequest):Void
	{
		loads++;
	}
}
#end

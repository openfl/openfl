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
import openfl.net.URLRequestHeader;
import openfl.net.URLRequestMethod;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !js
import openfl.events.ServerSocketConnectEvent;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
import openfl.net.ServerSocket;
import openfl.net.Socket;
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
	private var server:UploadServer;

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
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(text);
		stream.close();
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
		server = new UploadServer();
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
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (event.data, String));
		});
		return file;
	}
}

#if js
private class UploadServer
{
	public var body:String;
	public var headers:Map<String, String> = new Map();
	public var requests:Array<String> = [];
	public var url:String = "http://127.0.0.1:1/upload";

	private var original:Dynamic;
	private var status:Int;
	private var text:String;

	public function new()
	{
		original = js.Syntax.code("window.XMLHttpRequest");
		var server = this;
		js.Syntax.code("window.XMLHttpRequest = function() { return {0}(); }", function() return server.createRequest());
	}

	public function answer(status:String, text:String):Void
	{
		this.status = Std.parseInt(status);
		this.text = text;
	}

	public function close():Void
	{
		js.Syntax.code("window.XMLHttpRequest = {0}", original);
	}

	private function createRequest():Dynamic
	{
		var request:Dynamic = {readyState: 0, status: 0, response: null, responseText: "", responseType: ""};
		var line = "";
		var aborted = false;
		var sent = new Map<String, String>();
		request.open = function(method:String, url:String) line = method + " /" + url.split("/").pop();
		request.setRequestHeader = function(name:String, value:String) sent.set(name.toLowerCase(), value);
		request.getAllResponseHeaders = function() return "";
		request.getResponseHeader = function(name:String) return null;
		request.addEventListener = function() {};
		request.abort = function() aborted = true;
		request.send = function(data:Dynamic)
		{
			haxe.Timer.delay(function()
			{
				if (aborted) return;
				requests.push(line);
				headers = sent;
				body = js.Syntax.code("new TextDecoder().decode({0})", data);
				request.readyState = 4;
				request.status = status;
				request.response = request.responseType == "arraybuffer" ? js.Syntax.code("new TextEncoder().encode({0}).buffer", text) : text;
				if (request.responseType != "arraybuffer") request.responseText = text;
				if (request.onreadystatechange != null) request.onreadystatechange(null);
			}, 10);
		};
		return request;
	}
}
#else
private class UploadServer
{
	public var body:String;
	public var headers:Map<String, String> = new Map();
	public var requests:Array<String> = [];
	public var url:String;

	private var server:ServerSocket;
	private var sockets:Array<Socket> = [];
	private var status:String;
	private var text:String;

	public function new()
	{
		server = new ServerSocket();
		server.bind(0, "127.0.0.1");
		server.addEventListener(ServerSocketConnectEvent.CONNECT, function(event:ServerSocketConnectEvent) accept(event.socket));
		server.listen();
		url = "http://127.0.0.1:" + server.localPort + "/upload";
	}

	public function answer(status:String, text:String):Void
	{
		this.status = status;
		this.text = text;
	}

	public function close():Void
	{
		server.close();
	}

	private function accept(socket:Socket):Void
	{
		// AIR frees a socket that nothing holds
		sockets.push(socket);
		var input = "";
		socket.addEventListener(ProgressEvent.SOCKET_DATA, function(event:Event)
		{
			while ((socket.bytesAvailable : Int) > 0)
			{
				input += String.fromCharCode(socket.readUnsignedByte());
			}
			var end = input.indexOf("\r\n\r\n");
			if (end == -1) return;
			var lines = input.substr(0, end).split("\r\n");
			var received = new Map<String, String>();
			for (line in lines.slice(1))
			{
				var colon = line.indexOf(":");
				received.set(line.substr(0, colon).toLowerCase(), StringTools.trim(line.substr(colon + 1)));
			}
			if (input.length < end + 4 + Std.parseInt(received.get("content-length"))) return;

			body = input.substr(end + 4);
			headers = received;
			requests.push(lines[0].split(" ").slice(0, 2).join(" "));
			socket.writeUTFBytes("HTTP/1.1 " + status + "\r\nContent-Length: " + text.length + "\r\nConnection: close\r\n\r\n" + text);
			socket.flush();
			socket.close();
		});
	}
}
#end

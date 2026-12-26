package;

#if (lime && !flash)
import lime.net.HTTPRequest;
import lime.net.HTTPRequestHeader;
#end
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.net.URLRequestDefaults;
import openfl.net.URLRequestHeader;
import openfl.net.URLRequestMethod;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Loads from a server of the test that asks for a login. Nothing is loaded without
	an application, so those tests pass there without a check.

	Expected values are what Adobe AIR 32 gives, which ends a load with `complete`
	after status 401, where OpenFL dispatches `ioError`.
**/
class URLRequestAuthenticateTest extends Test
{
	private static inline var BASIC:String = 'Basic realm="r"';
	// u:p
	private static inline var LOGIN:String = "Basic dTpw";

	private var server:LocalServer;

	public function teardown():Void
	{
		URLRequestDefaults.authenticate = true;
		if (server != null)
		{
			#if !flash
			URLRequestDefaults.setLoginCredentialsForHost(host(), null, null);
			#end
			server.close();
		}
		server = null;
	}

	public function test_defaults():Void
	{
		Assert.isTrue(URLRequestDefaults.authenticate);
		var request = new URLRequest("http://127.0.0.1/");
		Assert.isTrue(request.authenticate);
		URLRequestDefaults.authenticate = false;
		Assert.isFalse(new URLRequest("http://127.0.0.1/").authenticate);
		Assert.isTrue(request.authenticate);
	}

	public function test_setLoginCredentialsForHost_null():Void
	{
		// AIR returns undefined
		Assert.isTrue(URLRequestDefaults.setLoginCredentialsForHost(null, "u", "p") == null);
		Assert.isTrue(URLRequestDefaults.setLoginCredentialsForHost("h.invalid", null, "p") == null);
		Assert.isTrue(URLRequestDefaults.setLoginCredentialsForHost("h.invalid", "u", null) == null);
	}

	@:timeout(60000)
	public function test_login(async:Async):Void
	{
		if (!start(async)) return;
		server.protect(BASIC, LOGIN);
		URLRequestDefaults.setLoginCredentialsForHost(host(), "other", "other");
		URLRequestDefaults.setLoginCredentialsForHost(host(), "u", "p");
		var request = new URLRequest(server.url);
		request.method = URLRequestMethod.POST;
		request.data = "some data";
		var log = [];
		load(request, log, function()
		{
			Assert.equals("httpResponseStatus 200,httpStatus 200,complete the answer", log.join(","));
			#if js
			// The browser would ask the user first
			Assert.equals(1, server.requests.length);
			#else
			Assert.equals("POST /upload,POST /upload", server.requests.join(","));
			#end
			Assert.equals("some data", server.body);

			// The host is known by now, so that it does not have to ask
			server.requests = [];
			log = [];
			load(new URLRequest(server.url), log, function()
			{
				Assert.equals("httpResponseStatus 200,httpStatus 200,complete the answer", log.join(","));
				Assert.equals("GET /upload", server.requests.join(","));
				async.done();
			}, URLLoaderDataFormat.BINARY);
		});
		// The next load may have another URL
		request.url = "http://127.0.0.1:1/";
		request.data = null;
	}

	@:timeout(60000)
	public function test_login_bytes(async:Async):Void
	{
		if (!start(async)) return;
		server.protect(BASIC, LOGIN);
		URLRequestDefaults.setLoginCredentialsForHost(host(), "u", "p");
		var bytes = new ByteArray();
		bytes.writeUTFBytes("some ");
		bytes.writeUTFBytes("bytes");
		var request = new URLRequest(server.url);
		request.method = URLRequestMethod.POST;
		request.data = bytes;
		load(request, [], function()
		{
			// No more than that, though a ByteArray may have room for more
			Assert.equals("some bytes", server.body);
			async.done();
		});
	}

	@:timeout(60000)
	public function test_no_login(async:Async):Void
	{
		if (!start(async)) return;
		server.protect(BASIC, LOGIN);
		URLRequestDefaults.setLoginCredentialsForHost(host(), "u", "p");
		var request = new URLRequest(server.url);
		request.authenticate = false;
		var log = [];
		load(request, log, function()
		{
			Assert.equals("httpResponseStatus 401,httpStatus 401," + refused(), log.join(","));
			Assert.equals(1, server.requests.length);
			Assert.isFalse(server.headers.exists("authorization"));
			async.done();
		});
	}

	#if !flash
	// AIR asks the user then
	@:timeout(60000)
	public function test_wrong_login(async:Async):Void
	{
		if (!start(async)) return;
		server.protect("Digest realm=\"r\", Basic realm=\"r\"", LOGIN);
		URLRequestDefaults.setLoginCredentialsForHost(host(), "u", null);
		var log = [];
		load(new URLRequest(server.url), log, function()
		{
			Assert.equals("httpResponseStatus 401,httpStatus 401," + refused(), log.join(","));
			Assert.equals(#if js 1 #else 2 #end, server.requests.length);
			Assert.equals("Basic dTo=", server.headers.get("authorization"));
			async.done();
		}, URLLoaderDataFormat.BINARY);
	}

	// Both loads go on, and each server gets its own login only
	@:timeout(60000)
	public function test_login_of_two_loads(async:Async):Void
	{
		loadTwo(async, URLLoaderDataFormat.TEXT);
	}

	@:timeout(60000)
	public function test_login_of_two_loads_binary(async:Async):Void
	{
		loadTwo(async, URLLoaderDataFormat.BINARY);
	}

	private function loadTwo(async:Async, format:URLLoaderDataFormat):Void
	{
		if (!start(async)) return;
		server.protect(BASIC, LOGIN);
		var other = new LocalServer();
		other.answer("200 OK", "the other answer");
		// x:y
		other.protect(BASIC, "Basic eDp5");
		var otherHost = other.url.split("/")[2];
		URLRequestDefaults.setLoginCredentialsForHost(host(), "u", "p");
		URLRequestDefaults.setLoginCredentialsForHost(otherHost, "x", "y");

		var expected = [#if !openfl_flash_strict "complete the answer", #end "complete the other answer"];
		var log = [];
		var loader = new URLLoader();
		loader.dataFormat = format;
		var onEnd = function(event:Event)
		{
			log.push(event.type + " " + Std.string(loader.data));
			if (log.length != expected.length) return;
			haxe.Timer.delay(function()
			{
				log.sort(Reflect.compare);
				Assert.equals(expected.join(","), log.join(","));
				#if !openfl_flash_strict
				Assert.equals(LOGIN, server.headers.get("authorization"));
				#end
				Assert.equals("Basic eDp5", other.headers.get("authorization"));
				URLRequestDefaults.setLoginCredentialsForHost(otherHost, null, null);
				other.close();
				async.done();
			}, 100);
		};
		loader.addEventListener(Event.COMPLETE, onEnd);
		loader.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
		loader.load(new URLRequest(server.url));
		loader.load(new URLRequest(other.url));
	}

	@:timeout(60000)
	public function test_other_challenge(async:Async):Void
	{
		if (!start(async)) return;
		server.protect('Digest realm="basic", nonce="a"', LOGIN);
		URLRequestDefaults.setLoginCredentialsForHost(host(), "x", "y");
		var log = [];
		load(new URLRequest(server.url), log, function()
		{
			Assert.equals("httpResponseStatus 401,httpStatus 401," + refused(), log.join(","));
			Assert.equals(1, server.requests.length);
			async.done();
		});
	}

	public function test_getLogin():Void
	{
		var login = function(url:String):String return @:privateAccess URLRequestDefaults.__getLogin(new URLRequest(url));
		URLRequestDefaults.setLoginCredentialsForHost("Login.Invalid", "\u00FC", "p:q");
		URLRequestDefaults.setLoginCredentialsForHost("login.invalid:8080", "u", "p");
		var expected = "Basic w7w6cDpx";
		for (url in [
			"http://login.invalid", "http://login.invalid/a", " HTTP://LOGIN.invalid?a", "https://login.invalid#a", "http://login.invalid:80/", "https://login.invalid:443/",
			"http://someone:something@login.invalid/"
		])
		{
			Assert.equals(expected, login(url), url);
		}
		Assert.equals(LOGIN, login("http://login.invalid:8080/a"));
		for (url in ["http://login.invalid:81/", "http://login.invalid:443/", "http://login.invalid.org/", "http://a/login.invalid", "http://a/@login.invalid", "ftp://login.invalid/",
			"login.invalid", null])
		{
			Assert.isNull(login(url), url);
		}

		var request = new URLRequest("http://login.invalid/");
		request.requestHeaders = [new URLRequestHeader("authorization", "mine")];
		Assert.isNull(@:privateAccess URLRequestDefaults.__getLogin(request));
		request.requestHeaders = [new URLRequestHeader(null, "a"), new URLRequestHeader("X-Authorization", "b")];
		Assert.equals(expected, @:privateAccess URLRequestDefaults.__getLogin(request));
		request.requestHeaders = null;
		Assert.equals(expected, @:privateAccess URLRequestDefaults.__getLogin(request));
		request.authenticate = false;
		Assert.isNull(@:privateAccess URLRequestDefaults.__getLogin(request));

		URLRequestDefaults.setLoginCredentialsForHost("login.invalid", null, null);
		Assert.isNull(login("http://login.invalid/"));
		Assert.equals(LOGIN, login("http://login.invalid:8080/a"));

		#if js
		// Without a protocol, it is the host of the page, which has none if it is a file
		var host = js.Browser.location.host;
		URLRequestDefaults.setLoginCredentialsForHost(host, "u", "p");
		for (url in ["a.txt", "/a", "?a:b", "../a://b"]) Assert.equals(LOGIN, login(url), url);
		for (url in ["//other.invalid/a", "ftp://other.invalid/a", " data:,a"]) Assert.isNull(login(url), url);
		URLRequestDefaults.setLoginCredentialsForHost(host, null, null);
		Assert.isNull(login("a.txt"));
		#end
	}

	public function test_challenges():Void
	{
		var url = "http://challenge.invalid/";
		var accepts = function(headers:Array<URLRequestHeader>):Bool return @:privateAccess URLRequestDefaults.__acceptChallenge(url, headers);
		var expects = function():Bool return @:privateAccess URLRequestDefaults.__expectsLogin(url);
		Assert.isFalse(accepts([]));
		for (value in ["Digest realm=\"r\"", "Digest realm=\" basic \"", "Basically realm=\"r\"", ""])
		{
			Assert.isFalse(accepts([new URLRequestHeader("WWW-Authenticate", value)]), value);
		}
		Assert.isFalse(accepts([new URLRequestHeader("X-Authenticate", BASIC), new URLRequestHeader("WWW-Authenticate", "Digest realm=\"r\"")]));
		Assert.equals(#if js true #else false #end, expects());
		Assert.isTrue(accepts([new URLRequestHeader("X-First", "a"), new URLRequestHeader("www-authenticate", "Digest realm=\"r\",basic")]));
		Assert.isTrue(expects());
	}

	#if lime
	@:access(openfl.net.URLLoader)
	public function test_repeatRequest():Void
	{
		var loader = new URLLoader();
		var first = new HTTPRequest<String>("http://127.0.0.1:1/");
		first.contentType = "text/plain";
		first.data = haxe.io.Bytes.ofString("a");
		first.enableResponseHeaders = true;
		first.followRedirects = false;
		first.formData.set("b", "c");
		first.headers.push(new HTTPRequestHeader("X-Mine", "1"));
		first.manageCookies = true;
		first.method = PUT;
		first.timeout = 12;
		first.userAgent = "agent";
		first.withCredentials = true;
		loader.__httpRequest = first;

		var next = new HTTPRequest<String>();
		loader.__repeatRequest(next, first, LOGIN);
		for (name in [
			"contentType", "data", "enableResponseHeaders", "followRedirects", "formData", "manageCookies", "method", "timeout", "uri", "userAgent", "withCredentials"
		])
		{
			Assert.isTrue(Reflect.field(first, name) == Reflect.field(next, name), name);
		}
		Assert.equals("X-Mine 1,Authorization " + LOGIN, [for (header in next.headers) header.name + " " + header.value].join(","));
		// what close() ends
		Assert.isTrue(loader.__httpRequest == next);

		// another load began before the first was answered
		var last = new HTTPRequest<String>();
		loader.__httpRequest = last;
		loader.__repeatRequest(new HTTPRequest<String>(), first, LOGIN);
		Assert.isTrue(loader.__httpRequest == last);
	}
	#end
	#end

	private function host():String
	{
		return server.url.split("/")[2];
	}

	private function refused():String
	{
		return #if flash "complete the answer" #else "ioError the answer" #end;
	}

	private function load(request:URLRequest, log:Array<String>, end:Void->Void, format:URLLoaderDataFormat = null):Void
	{
		var loader = new URLLoader();
		if (format != null) loader.dataFormat = format;
		for (type in [HTTPStatusEvent.HTTP_STATUS, HTTPStatusEvent.HTTP_RESPONSE_STATUS])
		{
			loader.addEventListener(type, function(event:HTTPStatusEvent)
			{
				Assert.isFalse(event.bubbles || event.cancelable);
				log.push(event.type + " " + event.status);
			});
		}
		var onEnd = function(event:Event)
		{
			log.push(event.type + " " + Std.string(loader.data));
			// after what else may come
			haxe.Timer.delay(end, 100);
		};
		loader.addEventListener(Event.COMPLETE, onEnd);
		loader.addEventListener(IOErrorEvent.IO_ERROR, onEnd);
		loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, onEnd);
		loader.load(request);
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
		server.answer("200 OK", "the answer");
		return true;
	}
}

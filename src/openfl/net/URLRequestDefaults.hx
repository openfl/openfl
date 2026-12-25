package openfl.net;

#if !flash
import haxe.crypto.Base64;
import haxe.io.Bytes;

/**
	The URLRequestDefaults class includes static properties that you can set to define
	default values for the properties of the URLRequest class. It also includes a static
	method, `URLRequestDefaults.setLoginCredentialsForHost()`, which lets you define
	default authentication credentials for requests. The URLRequest class defines the
	information to use in an HTTP request.

	Any properties set in a URLRequest object override those static properties set for the
	URLRequestDefaults class.

	URLRequestDefault settings only apply to content in the caller's application domain,
	with one exception: settings made by calling
	`URLRequestDefaults.setLoginCredentialsForHost()` apply to all application domains in
	the currently running application.

	Only Adobe® AIR® content running in the application security sandbox can use the
	URLRequestDefaults class. Other content will result in a SecurityError being thrown
	when accessing the members or properties of this class.

	@see [Loading external data](https://books.openfl.org/openfl-developers-guide/http-communications/loading-external-data.html)
	@see `openfl.net.URLRequest`
	@see `openfl.net.URLLoader`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class URLRequestDefaults
{
	/**
		The default setting for the `authenticate` property of URLRequest objects. Setting
		the `authenticate` property in a URLRequest object overrides this default setting.

		The default value is `true`.
	**/
	public static var authenticate:Bool = true;

	/**
		The default setting for the `cacheResponse` property of URLRequest
		objects. Setting the `cacheResponse` property in a URLRequest object
		overrides this default setting.

		The default value is `true`.
	**/
	public static var cacheResponse:Bool = true;

	/**
		The default setting for the `followRedirects` property of URLRequest objects.
		Setting the `followRedirects` property in a URLRequest object overrides this
		default setting. This setting does not apply to URLRequest objects used in file
		upload or RTMP requests.

		The default value is `true`.
	**/
	public static var followRedirects:Bool = true;

	/**
		The default setting for the `idleTimeout` property of URLRequest objects and
		HTMLLoader objects.

		The idle timeout is the amount of time (in milliseconds) that the client waits for
		a response from the server, after the connection is established, before abandoning
		the request.

		This defines the default idle timeout used by the URLRequest or HTMLLoader object.
		Setting the `idleTimeout` property in a URLRequest object or an HTMLLoader object
		overrides this default setting.

		When this property is set to 0 (the default), the runtime uses the default idle
		timeout value defined by the operating system. The default idle timeout value
		varies between operating systems (such as Mac OS, Linux, or Windows) and between
		operating system versions.

		This setting does not apply to URLRequest objects used in file upload or RTMP
		requests.

		The default value is 0.
	**/
	public static var idleTimeout:Float = 0;

	/**
		The default setting for the manageCookies property of URLRequest objects. Setting
		the manageCookies property in a URLRequest object overrides this default setting.

		**Note:** This setting does not apply to URLRequest objects used in file upload
		or RTMP requests.

		The default value is `true`.
	**/
	public static var manageCookies:Bool = true;

	/**
		The default setting for the `useCache` property of URLRequest objects.
		Setting the `useCache` property in a URLRequest object overrides this
		default setting.

		The default value is `true`.
	**/
	public static var useCache:Bool = true;

	/**
		The default setting for the `userAgent` property of URLRequest objects. Setting the
		`userAgent` property in a URLRequest object overrides this default setting.

		This is also the default user agent string for all HTMLLoader objects (used when
		you call the `load()` method of the HTMLLoader object). Setting the `userAgent`
		property of the HTMLLoader object overrides the `URLRequestDefaults.userAgent`
		setting.

		This default value varies depending on the runtime operating system (such as Mac OS,
		Linux or Windows), the runtime language, and the runtime version, as in the
		following examples:

		* `"Mozilla/5.0 (Macintosh; U; PPC Mac OS X; en) AppleWebKit/526.9+ (KHTML, like Gecko) AdobeAIR/1.5"`
		* `"Mozilla/5.0 (Windows; U; en) AppleWebKit/526.9+ (KHTML, like Gecko) AdobeAIR/1.5"`
		* `"Mozilla/5.0 (X11; U; Linux i686; en-US) AppleWebKit/526.9+ (KHTML, like Gecko) AdobeAIR/1.5"`
	**/
	public static var userAgent:String;

	// The hosts that have asked for a login get one with the first request from then on
	@:noCompletion private static var __challengers:Map<String, Bool> = new Map();
	@:noCompletion private static var __credentials:Map<String, String> = new Map();

	/**
		Sets the user name and the password to give to a host that asks for them, for
		requests whose `authenticate` property is `true`. The last ones that were set
		for a host are used.

		_OpenFL target support:_ When not targeting AIR, basic authentication is
		supported, and digest authentication is not. The user is not asked for a name and
		a password. On HTML5, a web browser would ask the user before the application
		knows that the host wants a login, so the name and the password are sent with
		every request to the host. A host other than the page's needs to allow the
		`Authorization` header.

		@param hostname The name of the host, with a port if the URL has one that is not
						the default of its protocol, such as `"example.com:8080"`.
		@param user     The default user name, or `null` to give none to this host any
						more.
		@param password The default password.
	**/
	public static function setLoginCredentialsForHost(hostname:String, user:String, password:String):Dynamic
	{
		if (hostname == null) return null;

		var host = hostname.toLowerCase();
		if (user == null)
		{
			__credentials.remove(host);
		}
		else
		{
			__credentials.set(host, "Basic " + Base64.encode(Bytes.ofString(user + ":" + (password != null ? password : ""))));
		}
		return null;
	}

	/**
		Whether the login is sent before the host asks for it.
	**/
	@:noCompletion private static function __expectsLogin(url:String):Bool
	{
		#if (js && html5)
		return true;
		#else
		return __challengers.exists(__getHost(url));
		#end
	}

	/**
		The value of the `Authorization` header for a request, or `null` if it gets none.
	**/
	@:noCompletion private static function __getLogin(request:URLRequest):String
	{
		if (!request.authenticate || __hasAuthorization(request)) return null;

		var host = __getHost(request.url);
		return host != null ? __credentials.get(host) : null;
	}

	/**
		Whether an answer with status 401 asks for a login that can be given. If so, the
		next requests to the host have it from the start.
	**/
	@:noCompletion private static function __acceptChallenge(url:String, responseHeaders:Array<URLRequestHeader>):Bool
	{
		for (header in responseHeaders)
		{
			// One header may offer several schemes
			if (header.name.toLowerCase() == "www-authenticate" && ~/(^|,)\s*basic(\s|,|$)/i.match(header.value))
			{
				__challengers.set(__getHost(url), true);
				return true;
			}
		}
		return false;
	}

	@:noCompletion private static function __getHost(url:String):String
	{
		if (url == null) return null;

		var pattern = ~/^\s*(https?):\/\/([^\/?#]*@)?([^\/?#]*)/i;
		if (!pattern.match(url))
		{
			#if (js && html5)
			// A URL without a protocol is relative to the page
			if (!~/^\s*([a-z][a-z0-9+.\-]*:|\/\/)/i.match(url) && js.Browser.location.host != "") return js.Browser.location.host;
			#end
			return null;
		}
		var host = pattern.matched(3).toLowerCase();
		var defaultPort = pattern.matched(1).toLowerCase() == "https" ? ":443" : ":80";
		return StringTools.endsWith(host, defaultPort) ? host.substr(0, host.length - defaultPort.length) : host;
	}

	@:noCompletion private static function __hasAuthorization(request:URLRequest):Bool
	{
		if (request.requestHeaders != null)
		{
			for (header in request.requestHeaders)
			{
				if (header.name != null && header.name.toLowerCase() == "authorization") return true;
			}
		}
		return false;
	}
}
#else
typedef URLRequestDefaults = flash.net.URLRequestDefaults;
#end

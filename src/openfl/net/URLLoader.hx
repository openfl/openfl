package openfl.net;

#if !flash
import haxe.io.Bytes;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.SecurityErrorEvent;
import openfl.utils.ByteArray;
import openfl.utils._internal.CharacterSet;
#if lime
import lime.net.HTTPRequest;
import lime.net.HTTPRequestHeader;
#end

/**
	The URLLoader class downloads data from a URL as text, binary data, or
	URL-encoded variables. It is useful for downloading text files, XML, or
	other information to be used in a dynamic, data-driven application.

	A URLLoader object downloads all of the data from a URL before making it
	available to code in the applications. It sends out notifications about the
	progress of the download, which you can monitor through the
	`bytesLoaded` and `bytesTotal` properties, as well as
	through dispatched events.

	When loading very large video files, such as FLV's, out-of-memory errors
	may occur.

	When you use this class in Flash Player and in AIR application content
	in security sandboxes other than then application security sandbox,
	consider the following security model:


	* A SWF file in the local-with-filesystem sandbox may not load data
	from, or provide data to, a resource that is in the network sandbox.
	*  By default, the calling SWF file and the URL you load must be in
	exactly the same domain. For example, a SWF file at www.adobe.com can load
	data only from sources that are also at www.adobe.com. To load data from a
	different domain, place a URL policy file on the server hosting the
	data.


	For more information related to security, see the Flash Player Developer
	Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

	@event complete           Dispatched after all the received data is decoded
							  and placed in the data property of the URLLoader
							  object. The received data may be accessed once
							  this event has been dispatched.
	@event httpResponseStatus Dispatched if a call to the load() method
							  attempts to access data over HTTP, and Adobe AIR
							  is able to detect and return the status code for
							  the request.
	@event httpStatus         Dispatched if a call to URLLoader.load() attempts
							  to access data over HTTP. For content running in
							  Flash Player, this event is only dispatched if
							  the current Flash Player environment is able to
							  detect and return the status code for the
							  request.(Some browser environments may not be
							  able to provide this information.) Note that the
							  `httpStatus` event (if any) is sent
							  before (and in addition to) any
							  `complete` or `error`
							  event.
	@event ioError            Dispatched if a call to URLLoader.load() results
							  in a fatal error that terminates the download.
	@event open               Dispatched when the download operation commences
							  following a call to the
							  `URLLoader.load()` method.
	@event progress           Dispatched when data is received as the download
							  operation progresses.

							  Note that with a URLLoader object, it is not
							  possible to access the data until it has been
							  received completely. So, the progress event only
							  serves as a notification of how far the download
							  has progressed. To access the data before it's
							  entirely downloaded, use a URLStream object.
	@event securityError      Dispatched if a call to URLLoader.load() attempts
							  to load data from a server outside the security
							  sandbox. Also dispatched if a call to
							  `URLLoader.load()` attempts to load a
							  SWZ file and the certificate is invalid or the
							  digest string does not match the component.

	@see [Loading external data](https://books.openfl.org/openfl-developers-guide/http-communications/loading-external-data.html)
	@see [Web service requests](https://books.openfl.org/openfl-developers-guide/http-communications/web-service-requests.html)
	@see `openfl.net.URLRequest`
	@see `openfl.net.URLStream`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.Event)
@:access(openfl.net.URLRequest)
@:access(openfl.net.URLRequestDefaults)
class URLLoader extends EventDispatcher
{
	/**
		Indicates the number of bytes that have been loaded thus far during the
		load operation.
	**/
	public var bytesLoaded:Int;

	/**
		Indicates the total number of bytes in the downloaded data, as far as it
		is known. A missing Content-Length header will result in bytesTotal being
		indeterminate.
	**/
	public var bytesTotal:Int;

	/**
		The data received from the load operation. This property is populated only
		when the load operation is complete. The format of the data depends on the
		setting of the `dataFormat` property:

		If the `dataFormat` property is
		`URLLoaderDataFormat.TEXT`, the received data is a string
		containing the text of the loaded file.

		If the `dataFormat` property is
		`URLLoaderDataFormat.BINARY`, the received data is a ByteArray
		object containing the raw binary data.

		If the `dataFormat` property is
		`URLLoaderDataFormat.VARIABLES`, the received data is a
		URLVariables object containing the URL-encoded variables.
	**/
	public var data:Dynamic;

	/**
		Controls whether the downloaded data is received as text
		(`URLLoaderDataFormat.TEXT`), raw binary data
		(`URLLoaderDataFormat.BINARY`), or URL-encoded variables
		(`URLLoaderDataFormat.VARIABLES`).

		If the value of the `dataFormat` property is
		`URLLoaderDataFormat.TEXT`, the received data is a string
		containing the text of the loaded file.

		If the value of the `dataFormat` property is
		`URLLoaderDataFormat.BINARY`, the received data is a ByteArray
		object containing the raw binary data.

		If the value of the `dataFormat` property is
		`URLLoaderDataFormat.VARIABLES`, the received data is a
		URLVariables object containing the URL-encoded variables.

		@default URLLoaderDataFormat.TEXT
	**/
	public var dataFormat:URLLoaderDataFormat;

	@:noCompletion private var __httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end; // TODO: Better (non-private) solution
	// What the server gets if it asks for a login, or null if there is nothing to give, or it was given

	/**
		Creates a URLLoader object.

		@param request A URLRequest object specifying the URL to download. If this
					   parameter is omitted, no load operation begins. If
					   specified, the load operation begins immediately (see the
					   `load` entry for more information).
	**/
	public function new(request:URLRequest = null)
	{
		super();

		bytesLoaded = 0;
		bytesTotal = 0;
		dataFormat = URLLoaderDataFormat.TEXT;

		if (request != null)
		{
			load(request);
		}
	}

	/**
		Closes the load operation in progress. Any load operation in progress is
		immediately terminated. If no URL is currently being streamed, an invalid
		stream error is thrown.

	**/
	public function close():Void
	{
		if (__httpRequest != null)
		{
			__httpRequest.cancel();
		}
	}

	/**
		Sends and loads data from the specified URL. The data can be received as
		text, raw binary data, or URL-encoded variables, depending on the value
		you set for the `dataFormat` property. Note that the default
		value of the `dataFormat` property is text. If you want to send
		data to the specified URL, you can set the `data` property in
		the URLRequest object.

		In Flash, a call to this method while another load is in progress ends that
		load, so that only the last one dispatches events. OpenFL does the same with
		the `openfl_flash_strict` define. Without it, both loads go on, and each one
		dispatches its own events.

		**Note:** If a file being loaded contains non-ASCII characters (as
		found in many non-English languages), it is recommended that you save the
		file with UTF-8 or UTF-16 encoding as opposed to a non-Unicode format like
		ASCII.

		 A SWF file in the local-with-filesystem sandbox may not load data
		from, or provide data to, a resource that is in the network sandbox.

		 By default, the calling SWF file and the URL you load must be in
		exactly the same domain. For example, a SWF file at www.adobe.com can load
		data only from sources that are also at www.adobe.com. To load data from a
		different domain, place a URL policy file on the server hosting the
		data.

		You cannot connect to commonly reserved ports. For a complete list of
		blocked ports, see "Restricting Networking APIs" in the _OpenFL
		Developer's Guide_.

		 In Flash Player 10 and later, if you use a multipart Content-Type (for
		example "multipart/form-data") that contains an upload (indicated by a
		"filename" parameter in a "content-disposition" header within the POST
		body), the POST operation is subject to the security rules applied to
		uploads:

		* The POST operation must be performed in response to a user-initiated
		action, such as a mouse click or key press.
		* If the POST operation is cross-domain (the POST target is not on the
		same server as the SWF file that is sending the POST request), the target
		server must provide a URL policy file that permits cross-domain
		access.

		Also, for any multipart Content-Type, the syntax must be valid
		(according to the RFC2046 standards). If the syntax appears to be invalid,
		the POST operation is subject to the security rules applied to
		uploads.

		For more information related to security, see the Flash Player
		Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

		@param request A URLRequest object specifying the URL to download.
		@throws ArgumentError `URLRequest.requestHeader` objects may
							  not contain certain prohibited HTTP request headers.
							  For more information, see the URLRequestHeader class
							  description.
		@throws MemoryError   This error can occur for the following reasons: 1)
							  Flash Player or AIR cannot convert the
							  `URLRequest.data` parameter from UTF8 to
							  MBCS. This error is applicable if the URLRequest
							  object passed to `load()` is set to
							  perform a `GET` operation and if
							  `System.useCodePage` is set to
							  `true`. 2) Flash Player or AIR cannot
							  allocate memory for the `POST` data. This
							  error is applicable if the URLRequest object passed
							  to `load` is set to perform a
							  `POST` operation.
		@throws SecurityError Local untrusted files may not communicate with the
							  Internet. This may be worked around by reclassifying
							  this file as local-with-networking or trusted.
		@throws SecurityError You are trying to connect to a commonly reserved
							  port. For a complete list of blocked ports, see
							  "Restricting Networking APIs" in the _OpenFL
							  Developer's Guide_.
		@throws TypeError     The value of the request parameter or the
							  `URLRequest.url` property of the
							  URLRequest object passed are `null`.
		@event complete           Dispatched after data has loaded successfully.
		@event httpResponseStatus Dispatched if a call to the `load()`
								  method attempts to access data over HTTP and
								  Adobe AIR is able to detect and return the
								  status code for the request.
		@event httpStatus         If access is over HTTP, and the current Flash
								  Player environment supports obtaining status
								  codes, you may receive these events in addition
								  to any `complete` or
								  `error` event.
		@event ioError            The load operation could not be completed.
		@event open               Dispatched when a load operation commences.
		@event progress           Dispatched when data is received as the download
								  operation progresses.
		@event securityError      A load operation attempted to retrieve data from
								  a server outside the caller's security sandbox.
								  This may be worked around using a policy file on
								  the server.
		@event securityError      A load operation attempted to load a SWZ file (a
								  Adobe platform component), but the certificate
								  is invalid or the digest does not match the
								  component.

		@see [Loading external data](https://books.openfl.org/openfl-developers-guide/http-communications/loading-external-data.html)
	**/
	public function load(request:URLRequest):Void
	{
		if (request == null)
		{
			throw new TypeError("Error #2007: Parameter request must be non-null.", 2007);
		}

		#if (lime && !macro)
		#if openfl_flash_strict
		// The loads that are under way go on otherwise, and programs may rely on it
		close();
		#end

		#if openfl_pool_events
		var openEvent = Event.__pool.get();
		openEvent.type = Event.OPEN;
		#else
		var openEvent = new Event(Event.OPEN);
		#end

		dispatchEvent(openEvent);

		#if openfl_pool_events
		Event.__pool.release(openEvent);
		#end

		if (dataFormat == BINARY)
		{
			var httpRequest = new HTTPRequest<ByteArray>();
			__sendBytes(httpRequest, request, __prepareRequest(httpRequest, request));
		}
		else
		{
			var httpRequest = new HTTPRequest<String>();
			__sendString(httpRequest, request, __prepareRequest(httpRequest, request));
		}
		#end
	}

	/**
		Whether the server asks for the login of this request, which is `null` if there
		is none, or if the server got it already.
	**/
	@:noCompletion private function __acceptChallenge(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end, login:String):Bool
	{
		return login != null
			&& !__isReplaced(httpRequest)
			&& httpRequest.responseStatus == 401
			&& URLRequestDefaults.__acceptChallenge(httpRequest.uri, __getResponseHeaders(httpRequest));
	}

	@:noCompletion private function __acceptData(request:URLRequest):Bool
	{
		request.__loaded = true;
		if (request.digest != null)
		{
			// signatures cannot be checked, so nothing passes for signed
			dispatchEvent(new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR, false, false,
				"Error #2046: The loaded file did not have a valid signature.", 2046));
			return false;
		}
		return true;
	}

	/**
		Makes another request the same as the one before, with the login. The URLRequest
		is not asked again, as the application may have changed it for another load.
	**/
	@:noCompletion private function __repeatRequest(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end, previous:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end,
			login:String):Void
	{
		#if lime
		httpRequest.contentType = previous.contentType;
		httpRequest.data = previous.data;
		httpRequest.enableResponseHeaders = previous.enableResponseHeaders;
		httpRequest.followRedirects = previous.followRedirects;
		httpRequest.formData = previous.formData;
		httpRequest.headers = previous.headers;
		#if (lime >= "8.0.0")
		httpRequest.manageCookies = previous.manageCookies;
		#end
		httpRequest.method = previous.method;
		httpRequest.timeout = previous.timeout;
		httpRequest.uri = previous.uri;
		httpRequest.userAgent = previous.userAgent;
		httpRequest.withCredentials = previous.withCredentials;
		httpRequest.headers.push(new HTTPRequestHeader("Authorization", login));
		// close() is for the last load, which may be another one by now
		if (__httpRequest == previous) __httpRequest = httpRequest;
		#end
	}

	@:noCompletion private static function __getAddress(request:URLRequest):String
	{
		var url = request.url;
		if (url == null) return null;
		// anything else may be a path of the system
		if (~/^https?:\/\//i.match(url)) url = __escapeAddress(url);
		if (request.data == null || request.method != URLRequestMethod.GET) return url;

		var query = __escapeAddress(__dataToString(request.data));
		if (query == "") return url;
		if (url.indexOf("?") == -1) return url + "?" + query;
		return url + (StringTools.endsWith(url, "?") || StringTools.endsWith(url, "&") ? "" : "&") + query;
	}

	// As in Flash, only what an address cannot have
	@:noCompletion private static function __escapeAddress(value:String):String
	{
		var result = new StringBuf();
		var bytes = Bytes.ofString(value);
		for (i in 0...bytes.length)
		{
			var code = bytes.get(i);
			if (code > 0x20 && code < 0x7F) result.addChar(code);
			else if (code == 0x20 || code > 0x7F) result.add("%" + StringTools.hex(code, 2));
		}
		return result.toString();
	}

	@:noCompletion private static function __dataToString(data:Dynamic):String
	{
		if (Type.typeof(data) == Type.ValueType.TObject) return (data : URLVariables).toString();
		return @:privateAccess URLVariables.__valueToString(data);
	}

	@:noCompletion private static function __hasContentType(request:URLRequest):Bool
	{
		if (request.requestHeaders != null)
		{
			for (header in request.requestHeaders)
			{
				if (header.name != null && header.name.toLowerCase() == "content-type") return true;
			}
		}
		return false;
	}

	@:noCompletion private function __dispatchResponseStatus(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Void
	{
		var responseStatusEvent = new HTTPStatusEvent(HTTPStatusEvent.HTTP_RESPONSE_STATUS, false, false, httpRequest.responseStatus);
		responseStatusEvent.responseURL = httpRequest.uri;

		responseStatusEvent.responseHeaders = __getResponseHeaders(httpRequest);
		dispatchEvent(responseStatusEvent);
	}

	@:noCompletion private function __dispatchStatus(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Void
	{
		var statusEvent = new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, httpRequest.responseStatus);
		dispatchEvent(statusEvent);
	}

	@:noCompletion private function __getResponseHeaders(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Array<URLRequestHeader>
	{
		var headers = new Array<URLRequestHeader>();
		#if (lime && !display && !macro && !doc_gen)
		if (httpRequest.enableResponseHeaders && httpRequest.responseHeaders != null)
		{
			for (header in httpRequest.responseHeaders)
			{
				headers.push(new URLRequestHeader(header.name, header.value));
			}
		}
		#end
		return headers;
	}

	// Whether another load has ended this one, as in Flash
	@:noCompletion private function __isReplaced(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Bool
	{
		#if openfl_flash_strict
		return httpRequest != __httpRequest;
		#else
		return false;
		#end
	}

	/**
		Returns the login to give if the server asks for it, or `null` for none.
	**/
	@:noCompletion private function __prepareRequest(httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end,
			request:URLRequest):String
	{
		#if lime
		__httpRequest = httpRequest;
		#if hl
		// HashLink cannot cast the error Lime has for null, so this gives the one for a file that is not there
		__httpRequest.uri = request.url != null ? __getAddress(request) : "";
		#else
		__httpRequest.uri = __getAddress(request);
		#end
		__httpRequest.method = request.method;

		__httpRequest.contentType = request.contentType;

		// That of a GET is in the address
		if (request.data != null && request.method != URLRequestMethod.GET)
		{
			if ((request.data is Bytes))
			{
				var bytes:Bytes = request.data;
				#if (js && html5)
				// Lime sends the whole buffer, and that of a ByteArray may have room behind its end
				if (bytes.getData().byteLength > bytes.length) bytes = bytes.sub(0, bytes.length);
				#end
				__httpRequest.data = bytes;
			}
			else
			{
				__httpRequest.data = Bytes.ofString(__dataToString(request.data));
				if (request.contentType == null && !__hasContentType(request)) __httpRequest.contentType = "application/x-www-form-urlencoded";
			}
		}

		if (request.requestHeaders != null)
		{
			for (header in request.requestHeaders)
			{
				__httpRequest.headers.push(new HTTPRequestHeader(header.name, header.value));
			}
		}

		var login = URLRequestDefaults.__getLogin(request);
		if (login != null && URLRequestDefaults.__expectsLogin(request.url))
		{
			__httpRequest.headers.push(new HTTPRequestHeader("Authorization", login));
			login = null;
		}

		__httpRequest.followRedirects = request.followRedirects;
		__httpRequest.timeout = @:privateAccess request.__getTimeout();
		#if (lime >= "8.0.0")
		__httpRequest.manageCookies = request.manageCookies;
		#end
		__httpRequest.withCredentials = request.withCredentials;

		// TODO: Better user agent?
		var userAgent = request.userAgent;
		if (userAgent == null) userAgent = "Mozilla/5.0 (Windows; U; en) AppleWebKit/420+ (KHTML, like Gecko) OpenFL/1.0";

		__httpRequest.userAgent = request.userAgent;
		__httpRequest.enableResponseHeaders = true;
		return login;
		#else
		return null;
		#end
	}

	#if (lime && !macro)
	@:noCompletion private function __sendBytes(httpRequest:HTTPRequest<ByteArray>, request:URLRequest, login:String):Void
	{
		httpRequest.load()
			.onProgress(httpRequest_onProgress.bind(_, _, httpRequest))
			.onError(function(error:Dynamic):Void
			{
				if (__acceptChallenge(httpRequest, login))
				{
					var nextRequest = new HTTPRequest<ByteArray>();
					__repeatRequest(nextRequest, httpRequest, login);
					__sendBytes(nextRequest, request, null);
				}
				else
				{
					httpRequest_onError(error, httpRequest);
				}
			})
			.onComplete(function(data:ByteArray):Void
			{
				if (__isReplaced(httpRequest)) return;

				__dispatchResponseStatus(httpRequest);
				__dispatchStatus(httpRequest);
				// A listener for the status can load something else
				if (__isReplaced(httpRequest)) return;
				if (!__acceptData(request)) return;

				this.data = data;

				#if openfl_pool_events
				var completeEvent = Event.__pool.get();
				completeEvent.type = Event.COMPLETE;
				#else
				var completeEvent = new Event(Event.COMPLETE);
				#end

				dispatchEvent(completeEvent);

				#if openfl_pool_events
				Event.__pool.release(completeEvent);
				#end
			});
	}

	@:noCompletion private function __sendString(httpRequest:HTTPRequest<String>, request:URLRequest, login:String):Void
	{
		httpRequest.load()
			.onProgress(httpRequest_onProgress.bind(_, _, httpRequest))
			.onError(function(error:Dynamic):Void
			{
				if (__acceptChallenge(httpRequest, login))
				{
					var nextRequest = new HTTPRequest<String>();
					__repeatRequest(nextRequest, httpRequest, login);
					__sendString(nextRequest, request, null);
				}
				else
				{
					httpRequest_onError(error, httpRequest);
				}
			})
			.onComplete(function(data:String):Void
			{
				if (__isReplaced(httpRequest)) return;

				__dispatchResponseStatus(httpRequest);
				__dispatchStatus(httpRequest);
				// A listener for the status can load something else
				if (__isReplaced(httpRequest)) return;
				if (!__acceptData(request)) return;

				// null for an empty file on some targets
				if (data != null) data = CharacterSet.withoutMark(data);

				if (dataFormat == VARIABLES)
				{
					this.data = new URLVariables(data);
				}
				else
				{
					this.data = data;
				}

				#if openfl_pool_events
				var completeEvent = Event.__pool.get();
				completeEvent.type = Event.COMPLETE;
				#else
				var completeEvent = new Event(Event.COMPLETE);
				#end

				dispatchEvent(completeEvent);

				#if openfl_pool_events
				Event.__pool.release(completeEvent);
				#end
			});
	}
	#end

	// Event Handlers
	@:noCompletion private function httpRequest_onError(error:Dynamic, httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Void
	{
		if (__isReplaced(httpRequest)) return;

		__dispatchResponseStatus(httpRequest);
		__dispatchStatus(httpRequest);
		if (__isReplaced(httpRequest)) return;

		#if (lime && !doc_gen)
		// some targets won't allow us to cast to HTTPRequest<Dynamic>
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (httpRequest, _HTTPRequest_Bytes))
		{
			var bytesRequest:_HTTPRequest_Bytes<Bytes> = cast httpRequest;
			// Lime gives what comes with an error as it is
			var bytes:Bytes = bytesRequest.responseData;
			data = bytes != null ? ByteArray.fromBytes(bytes) : null;
		}
		else if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (httpRequest, _HTTPRequest_String))
		{
			var stringRequest:_HTTPRequest_String<String> = cast httpRequest;
			data = stringRequest.responseData;
			#if (lime < "8.4.0")
			// Lime before 8.4 leaves the bytes of an answer that is an error
			if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (data, Bytes)) data = (data : Bytes).toString();
			#end
		}
		#end
		#if !hl
		// can't compare a string against an integer in HashLink
		if (error == 403)
		{
			var event = new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR);
			event.text = Std.string(error);
			dispatchEvent(event);
		}
		else
		#end
		{
			var event = new IOErrorEvent(IOErrorEvent.IO_ERROR);
			event.text = Std.string(error);
			dispatchEvent(event);
		}
	}

	@:noCompletion private function httpRequest_onProgress(bytesLoaded:Int, bytesTotal:Int, httpRequest:#if (!lime || display || macro || doc_gen) Dynamic #else _IHTTPRequest #end):Void
	{
		if (__isReplaced(httpRequest)) return;

		this.bytesLoaded = bytesLoaded;
		this.bytesTotal = bytesTotal;

		#if openfl_pool_events
		var progressEvent = ProgressEvent.__pool.get();
		progressEvent.type = ProgressEvent.PROGRESS;
		progressEvent.bytesLoaded = bytesLoaded;
		progressEvent.bytesTotal = bytesTotal;
		#else
		var progressEvent = new ProgressEvent(ProgressEvent.PROGRESS, false, false, bytesLoaded, bytesTotal);
		#end

		dispatchEvent(progressEvent);

		#if openfl_pool_events
		ProgressEvent.__pool.release(progressEvent);
		#end
	}
}
#else
typedef URLLoader = flash.net.URLLoader;
#end

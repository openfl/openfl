package openfl.net;

#if !flash
import haxe.Timer;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.errors.ReferenceError;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.NetStatusEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.net._internal.RemotingGateway;
import openfl.utils._internal.Log;
import openfl.utils.Object;

/**
	The NetConnection class creates a two-way connection between a client and
	a server. The client can be a Flash Player or AIR application. The server
	can be a web server, Flash Media Server, an application server running
	Flash Remoting, or the <a
	href="http://labs.adobe.com/technologies/stratus/" scope="external">Adobe
	Stratus</a> service. Call `NetConnection.connect()` to establish the
	connection. Use the NetStream class to send streams of media and data over
	the connection.
	For security information about loading content and data into Flash Player
	and AIR, see the following:

	* To load content and data into Flash Player from a web server or from a
	local location, see <a href="http://www.adobe.com/go/devnet_security_en"
	scope="external">Flash Player Developer Center: Security</a>.
	* To load content and data into Flash Player and AIR from Flash Media
	Server, see the <a href="http://www.adobe.com/support/flashmediaserver"
	scope="external">Flash Media Server documentation</a>.
	* To load content and data into AIR, see the <a
	href="http://www.adobe.com/devnet/air/" scope="external">Adobe AIR
	Developer Center</a>.

	To write callback methods for this class, extend the class and define the
	callback methods in the subclass, or assign the `client` property to an
	object and define the callback methods on that object.

	OpenFL connects locally (`connect(null)`), for videos of a web server, and
	to a Flash Remoting gateway over HTTP or HTTPS (`connect("http://...")`),
	whose methods `call()` calls. It does not speak RTMP or RTMFP, the
	protocols of Flash Media Server and of peers: connecting with them fails,
	as it does in AIR when no server answers.

	@event asyncError    Dispatched when an exception is thrown asynchronously
						 — that is, from native asynchronous code.
	@event ioError       Dispatched when an input or output error occurs that
						 causes a network operation to fail.
	@event netStatus     Dispatched when a NetConnection object is reporting
						 its status or error condition. The `netStatus` event
						 contains an `info` property, which is an information
						 object that contains specific information about the
						 event, such as whether a connection attempt succeeded
						 or failed.
	@event securityError Dispatched if a call to NetConnection.call() attempts
						 to connect to a server outside the caller's security
						 sandbox.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
class NetConnection extends EventDispatcher
{
	@SuppressWarnings("checkstyle:FieldDocComment")
	@:noCompletion @:dox(hide) public static inline var CONNECT_CLOSED:String = "NetConnection.Connect.Closed";
	@SuppressWarnings("checkstyle:FieldDocComment")
	@:noCompletion @:dox(hide) public static inline var CONNECT_SUCCESS:String = "NetConnection.Connect.Success";

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:noCompletion @:dox(hide) public static inline var CONNECT_FAILED:String = "NetConnection.Connect.Failed";

	// what Flash Media Server speaks, which OpenFL does not
	@:noCompletion private static var __mediaProtocols:Array<String> = ["rtmp", "rtmpe", "rtmps", "rtmpt", "rtmpte"];

	@:noCompletion private var __client:Dynamic;
	@:noCompletion private var __connected:Bool = false;
	@:noCompletion private var __connectTimer:Timer;
	@:noCompletion private var __gateway:RemotingGateway;
	@:noCompletion private var __httpIdleTimeout:Float = 0;
	@:noCompletion private var __objectEncoding:ObjectEncoding;
	@:noCompletion private var __proxyType:String = "none";
	@:noCompletion private var __statusEventCount:Int = 0;
	@:noCompletion private var __uri:String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(NetConnection.prototype, {
			"client": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_client (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_client (v); }")
			},
			"connected": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_connected (); }")},
			"connectedProxyType": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_connectedProxyType (); }")},
			"httpIdleTimeout": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_httpIdleTimeout (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_httpIdleTimeout (v); }")
			},
			"objectEncoding": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_objectEncoding (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_objectEncoding (v); }")
			},
			"protocol": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_protocol (); }")},
			"proxyType": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_proxyType (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_proxyType (v); }")
			},
			"uri": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_uri (); }")},
			"usingTLS": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_usingTLS (); }")},
		});
	}
	#end

	/**
		The default object encoding for NetConnection objects. When an object
		is written to or read from binary data, the `defaultObjectEncoding`
		property indicates which Action Message Format (AMF) version is used
		to serialize the data: the ActionScript 3.0 format
		(`ObjectEncoding.AMF3`) or the ActionScript 1.0 and ActionScript 2.0
		format (`ObjectEncoding.AMF0`).
		The default value is `ObjectEncoding.AMF3`. Changing
		`NetConnection.defaultObjectEncoding` does not affect existing
		NetConnection instances; it affects only instances that are created
		subsequently.

		To set an object's encoding separately (rather than setting object
		encoding for the entire application), set the `objectEncoding`
		property of the NetConnection object instead.

		For more detailed information, see the description of the
		`objectEncoding` property.
	**/
	public static var defaultObjectEncoding:ObjectEncoding = ObjectEncoding.AMF3;

	/**
		Indicates the object on which callback methods are invoked. The
		default is this NetConnection instance. If you set the `client`
		property to another object, callback methods will be invoked on that
		object.

		A Flash Remoting gateway may name a method in the headers of its answers,
		such as `AppendToGatewayUrl`, and in its messages. The method is called
		with what the header or message holds. As in AIR, a client that is an
		instance of a class is only called for a header that must be understood,
		and a client that is a plain object for all of them.

		@throws TypeError The `client` property must be set to a non-null
						  object.
	**/
	public var client(get, set):Dynamic;

	/**
		Indicates whether the application is connected to a server through a
		persistent RTMP connection (`true`) or not (`false`).

		This is `true` from a call to `connect(null)` to a call to `close()`.
		With a Flash Remoting gateway it is `false`, though calls are possible,
		as in AIR.
	**/
	public var connected(get, never):Bool;

	/**
		The proxy type used to make a successful connection to Flash Media
		Server. Possible values are: `"none"`, `"HTTP"`, `"HTTPS"`, or
		`"CONNECT"`.
		The value is `"none"` if the connection is not tunneled or is a native
		SSL connection.

		The value is `"HTTP"` if the connection is tunneled over HTTP.

		The value is `"HTTPS"` if the connection is tunneled over HTTPS,

		The value is `"CONNECT"` if the connection is tunneled using the
		CONNECT method through a proxy server.

		OpenFL is only connected locally (`connect(null)`), so this is `"none"`.

		@throws ArgumentError An attempt was made to access this property when
							  the NetConnection instance was not connected.
	**/
	public var connectedProxyType(get, never):String;

	#if false
	/**
		The identifier of the Flash Media Server instance to which this Flash
		Player or Adobe AIR instance is connected. This property is meaningful
		only for RTMFP connections. The value of this property is available
		only after an RTMFP connection is established.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var farID (default, null):String;
	#end
	#if false
	/**
		A value chosen substantially by Flash Media Server, unique to this
		connection. This value appears to the server as its `client.nearNonce`
		value. This value is defined only for RTMFP, RTMPE, and RTMPTE
		connections.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var farNonce (default, null):String;
	#end
	#if (!flash_doc_gen || air_doc_gen)
	/**
		How long to wait for an answer to `call()` over HTTP, in milliseconds. After
		that time, the call fails with the `NetConnection.Call.Failed` code. If it is 0,
		which is the default, a call waits as long as a URLRequest whose `idleTimeout`
		was not set.

		@throws RangeError If it is set to a negative value.
	**/
	public var httpIdleTimeout(get, set):Float;
	#end

	#if false
	/**
		The total number of inbound and outbound peer connections that this
		instance of Flash Player or Adobe AIR allows. The default value is 8.
		This value does not distinguish between publisher and subscriber
		connections. If this value is reduced while peer connections are
		present, the new value affects new incoming connections only. Existing
		connections are not dropped.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var maxPeerConnections:UInt;
	#end
	#if false
	/**
		The identifier of this Flash Player or Adobe AIR instance for this
		NetConnection instance. This property is meaningful only for RTMFP
		connections.
		Every NetConnection instance has a unique `nearID` property. No Flash
		Player or Adobe AIR instance or NetConnection instance has the same
		identifier.

		Other Flash Player or Adobe AIR instances use this identifier as the
		`peerID` for new NetStream connections to this client. Subsequently,
		this identifier is the `farID` in any peer NetStream that connects to
		this instance.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var nearID (default, null):String;
	#end
	#if false
	/**
		A value chosen substantially by this Flash Player or Adobe AIR
		instance, unique to this connection. This value appears to the server
		as its `client.farNonce` value. This value is defined only for RTMFP,
		RTMPE, and RTMPTE connections.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var nearNonce (default, null):String;
	#end
	/**
		The object encoding for this NetConnection instance.
		When an object is written to or read from binary data, the
		`defaultObjectEncoding` property indicates which Action Message Format
		(AMF) version is used to serialize the data: the ActionScript 3.0
		format (`ObjectEncoding.AMF3`) or the ActionScript 1.0 and
		ActionScript 2.0 format (`ObjectEncoding.AMF0`). Set the
		`objectEncoding` property to set an AMF version for a NetConnection
		instance.

		It's important to understand this property if your application needs
		to communicate with servers released prior to Flash Player 9. The
		following three scenarios are possible:

		* Connecting to a server that supports AMF3 (for example, Flex Data
		Services 2 or Flash Media Server 3). The default value of
		`defaultObjectEncoding` is `ObjectEncoding.AMF3`. All NetConnection
		instances created in this file use AMF3 serialization, so you don't
		need to set the `objectEncoding` property.
		* Connecting to a server that doesn't support AMF3 (for example, Flash
		Media Server 2). In this scenario, set the static
		`NetConnection.defaultObjectEncoding` property to
		`ObjectEncoding.AMF0`. All NetConnection instances created in this SWF
		file use AMF0 serialization. You don't need to set the
		`objectEncoding` property.
		* Connecting to multiple servers that use different encoding versions.
		Instead of using `defaultObjectEncoding`, set the object encoding on a
		per-connection basis using the `objectEncoding` property for each
		connection. Set it to `ObjectEncoding.AMF0` to connect to servers that
		use AMF0 encoding, such as Flash Media Server 2, and set it to
		`ObjectEncoding.AMF3` to connect to servers that use AMF3 encoding,
		such as Flex Data Services 2.

		Once a NetConnection instance is connected, its `objectEncoding`
		property is read-only.

		If you use the wrong encoding to connect to a server, the
		NetConnection object dispatches the `netStatus` event. The
		`NetStatusEvent.info` property contains an information object with a
		`code` property value of `NetConnection.Connect.Failed`, and a
		description explaining that the object encoding is incorrect.

		@throws ArgumentError  This property was set to a value other than
							   `ObjectEncoding.AMF0` or `ObjectEncoding.AMF3`.
		@throws ReferenceError An attempt was made to set the value of the
							   `objectEncoding` property while the
							   NetConnection instance was connected.
	**/
	public var objectEncoding(get, set):ObjectEncoding;

	/**
		The protocol used to establish the connection. This property is
		relevant when using Flash Media Server. Possible values are as
		follows:
		* `"rtmp"`: Real-Time Messaging Protocol (RTMP)
		* `"rtmpe"`: Encrypted RTMP
		* `"rtmpt"`: HTTP tunneling RTMP
		* `"rtmpte"`: HTTP tunneling encrypted RTMP
		* `"rtmps"`: HTTPS-based RTMP
		* `"rtmfp"`: Real-Time Media Flow Protocol (RTMFP)

		OpenFL only connects locally (`connect(null)`), so this is `"rtmp"`, as in
		AIR.

		@throws ArgumentError An attempt was made to access this property when
							  the NetConnection instance was not connected.
	**/
	public var protocol(get, never):String;

	/**
		Determines which fallback methods are tried if an initial connection
		attempt to Flash Media Server fails. Set the `proxyType` property
		before calling the `NetConnection.connect()` method.
		Acceptable values are `"none"`, `"HTTP"`, `"CONNECT"`, and
		`"best"`.The default value is `"none"`.

		To use native SSL, set the property to `"best"`. If the player cannot
		make a direct connection to the server (over the default port of 443
		or over another port that you specify) and a proxy server is in place,
		the player tries to use the CONNECT method. If that attempt fails, the
		player tunnels over HTTPS.

		If the property is set to `"HTTP"` and a direct connection fails, HTTP
		tunneling is used. If the property is set to `"CONNECT"` and a direct
		connection fails, the `CONNECT` method of tunneling is used. If that
		fails, the connection does not fall back to HTTP tunneling.

		This property is applicable only when using RTMP, RTMPS, or RTMPT. The
		`CONNECT` method is applicable only to users who are connected to the
		network by a proxy server.
	**/
	public var proxyType(get, set):String;

	#if false
	/**
		An object that holds all of the peer subscriber NetStream objects that
		are not associated with publishing NetStream objects. Subscriber
		NetStream objects that are associated with publishing NetStream
		objects are in the `NetStream.peerStreams` array.
	**/
	// @:noCompletion @:dox(hide) @:require(flash10) public var unconnectedPeerStreams (default, null):Array<Dynamic>;
	#end
	/**
		The URI passed to the NetConnection.connect() method. If
		`NetConnection.connect()` hasn't been called, or the connection was
		closed, this property is `null`. After `connect(null)` it is the text
		`"null"`, as in AIR.
	**/
	public var uri(get, never):String;

	/**
		Indicates whether a secure connection was made using native Transport
		Layer Security (TLS) rather than HTTPS. This property is valid only
		when a NetConnection object is connected.

		OpenFL only connects locally (`connect(null)`), so this is `false`.

		@throws ArgumentError An attempt was made to access this property when
							  the NetConnection instance was not connected.
	**/
	public var usingTLS(get, never):Bool;

	/**
		Creates a NetConnection object. Call the `connect()` method to make a
		connection.
		If an application needs to communicate with servers released prior to
		Flash Player 9, set the NetConnection object's `objectEncoding`
		property.

		The following code creates a NetConnection object:

		```haxe
		var nc = new NetConnection();
		```
	**/
	public function new()
	{
		super();
		__client = this;
		__objectEncoding = defaultObjectEncoding;
	}

	/**
		Adds a context header to the Action Message Format (AMF) packets that
		are sent to a Flash Remoting gateway. Every packet from this frame on has
		it. A header of the same name, in upper or lower case, is replaced.

		The headers belong to the connection: `connect()` and `close()` remove
		them, and before `connect()` this does nothing.

		@param operation      The name of the header.
		@param mustUnderstand Whether the server must understand and process
							  this header before it handles any of the headers
							  or messages after it.
		@param param          Any object. Without one the header is still sent,
							  and holds `null`.
		@throws ArgumentError The object cannot be written as AMF.
	**/
	public function addHeader(operation:String, mustUnderstand:Bool = false, param:Object = null):Void
	{
		if (__gateway != null) __gateway.addHeader(operation, mustUnderstand, param);
	}

	/**
		Calls a method on an application server that runs Flash Remoting. Before
		this, call `connect()` with the address of its gateway: otherwise
		nothing is called.

		All calls of one frame are sent in one request. The arguments are taken
		as they are now, so what is changed in them later is not sent.

		If the request fails, or its answer cannot be read, the connection
		dispatches a `netStatus` event with the level `"error"`, and the code
		`"NetConnection.Call.Failed"`, `"NetConnection.Call.BadVersion"` or
		`"Client.Data.UnderFlow"`. The responder is not called then.

		In a browser, a gateway on another server must permit the request (CORS)
		with the content type `application/x-amf`.

		@param command   The method, in the form that the server asks for, such
						 as `service.method`.
		@param responder An object with a function for the result and one for
						 the error that the method gives, or `null`.
		@param args      The arguments of the method.
		@throws ArgumentError An argument cannot be written as AMF.

		@see `objectEncoding`
	**/
	#if (haxe_ver >= 4.2)
	public function call(command:String, responder:Responder, args:haxe.Rest<Dynamic>):Void
	{
		if (__gateway != null) __gateway.call(command, responder, args.toArray());
	}
	#else
	public function call(command:String, responder:Responder, p1:Dynamic = null, p2:Dynamic = null, p3:Dynamic = null, p4:Dynamic = null,
			p5:Dynamic = null):Void
	{
		var args:Array<Dynamic> = [p1, p2, p3, p4, p5];

		while (args.length > 0 && args[args.length - 1] == null)
		{
			args.pop();
		}

		if (__gateway != null) __gateway.call(command, responder, args);
	}
	#end

	/**
		Closes the connection that was opened locally or to the server and
		dispatches a `netStatus` event with a `code` property of
		`NetConnection.Connect.Closed`.
		This method disconnects all NetStream objects running over the
		connection. Any queued data that has not been sent is discarded. (To
		terminate local or server streams without closing the connection, use
		`NetStream.close()`.) If you close the connection and then want to
		create a new one, you must create a new NetConnection object and call
		the `connect()` method again.

		The `close()` method also disconnects all remote shared objects
		running over this connection. However, you don't need to recreate the
		shared object to reconnect. Instead, you can just call
		`SharedObject.connect()` to reestablish the connection to the shared
		object. Also, any data in the shared object that was queued when you
		issued `NetConnection.close()` is sent after you reestablish a
		connection to the shared object.

		With Flash Media Server, the best development practice is to call
		`close()` when the client no longer needs the connection to the
		server. Calling `close()` is the fastest way to clean up unused
		connections. You can configure the server to close idle connections
		automatically as a back-up measure. For more information, see the _<a
		href="http://www.adobe.com/support/documentation"
		scope="external">Flash Media Server Configuration and Administration
		Guide</a>_.

		OpenFL does not stop the NetStream objects that use the connection.

		Calls to a Flash Remoting gateway that were made before are still sent
		and answered, as in AIR. Closing such a connection also dispatches
		`netStatus` events with an empty `code`, as in AIR: one, and one for
		each request that has no answer yet.
	**/
	public function close():Void
	{
		var gateway = __gateway;
		__disconnect();
		if (gateway == null) return;

		for (i in 0...gateway.requestCount + 1)
		{
			__dispatchCallStatus("", "status", "", "");
		}
	}

	/**
		Creates a two-way connection to an application on Flash Media Server
		or to Flash Remoting, or creates a two-way network endpoint for RTMFP
		peer-to-peer group communication. To report its status or an error
		condition, a call to `NetConnection.connect()` dispatches a
		`netStatus` event.
		Call `NetConnection.connect()` to do the following:

		* Pass "null" to play video and mp3 files from a local file system or
		from a web server.
		* Pass an "http" URL to connect to an application server running Flash
		Remoting. Use the NetServices class to call functions on and return
		results from application servers over a NetConnection object. For more
		information, see the <a
		href="http://www.adobe.com/support/documentation"
		scope="external">Flash Remoting documentation</a>.
		* Pass an "rtmp/e/s" URL to connect to a Flash Media Server
		application.
		* Pass an "rtmfp" URL to create a two-way network endpoint for RTMFP
		client-server, peer-to-peer, and IP multicast communication.
		* Pass the string "rtmfp:" to create a serverless two-way network
		endpoint for RTMFP IP multicast communication.

		Consider the following security model:

		* By default, Flash Player or AIR denies access between sandboxes. A
		website can enable access to a resource by using a URL policy file.
		* Your application can deny access to a resource on the server. In a
		Flash Media Server application, use Server-Side ActionScript code to
		deny access. See the <a
		href="http://www.adobe.com/go/learn_fms_docs_en"
		scope="external">Flash Media Server documentation</a>.
		* You cannot call `NetConnection.connect()` if the calling file is in
		the local-with-file-system sandbox.
		*  You cannot connect to commonly reserved ports. For a complete list
		of blocked ports, see "Restricting Networking APIs" in the
		_OpenFL Developer's Guide_.
		* To prevent a SWF file from calling this method, set the
		`allowNetworking` parameter of the the `object` and `embed` tags in
		the HTML page that contains the SWF content.

		However, in Adobe AIR, content in the `application` security sandbox
		(content installed with the AIR application) are not restricted by
		these security limitations.

		For more information about security, see the Adobe Flash Player
		Developer Center: [Security](http://www.adobe.com/go/devnet_security_en).

		@param command Use one of the following values for the `command`
					   parameter:
					   * To play video and mp3 files from a local file system
					   or from a web server, pass `null`.
					   * To connect to an application server running Flash
					   Remoting, pass a URL that uses the `http` protocol.
					   This dispatches no event, as the first request goes out
					   with the first `call()`.

					   OpenFL does not support Flash Media Server (`rtmp`,
					   `rtmpe`, `rtmps`, `rtmpt` and `rtmpte`) and peer-to-peer
					   connections (`rtmfp`). For these a `netStatus` event with
					   the code `"NetConnection.Connect.Failed"` follows.
		@param p1      Up to five values for Flash Media Server, which other
					   connections do not use.
		@throws ArgumentError The URI passed to the `command` parameter is
							  improperly formatted.
		@throws Error         `connect()` was called with an address from within
							  a `netStatus` event handler, which is not
							  allowed. In Flash, `null` is not allowed there
							  either.
		@throws SecurityError Local-with-filesystem SWF files cannot
							  communicate with the Internet. You can avoid
							  this problem by reclassifying the SWF file as
							  local-with-networking or trusted.
		@throws SecurityError You cannot connect to commonly reserved ports.
							  For a complete list of blocked ports, see
							  "Restricting Networking APIs" in the
							  _OpenFL Developer's Guide_.
	**/
	public function connect(command:String, p1 = null, p2 = null, p3 = null, p4 = null, p5 = null):Void
	{
		// as in Flash Player, spaces after the protocol count unless it is a media server's
		var address = command != null ? StringTools.ltrim(command) : "null";
		var protocol = address.substring(0, address.indexOf(":")).toLowerCase();
		var isMedia = __mediaProtocols.indexOf(protocol) != -1;
		if (command == ""
			|| ((protocol == "http" || protocol == "https") && address.length == protocol.length + 1)
			|| (isMedia && StringTools.rtrim(address).length == protocol.length + 1))
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}
		if (command != null && __statusEventCount > 0)
		{
			throw new Error("Error #2132: NetConnection.connect cannot be called from a netStatus event handler.", 2132);
		}

		// an open connection is closed first
		__disconnect();
		__uri = command;

		if (command == null)
		{
			__uri = "null";
			__connected = true;
			__dispatchStatus({code: NetConnection.CONNECT_SUCCESS, level: "status"});
		}
		else if (isMedia || protocol == "rtmfp")
		{
			__connectTimer = Timer.delay(function()
			{
				__connectTimer = null;
				__dispatchStatus({code: NetConnection.CONNECT_FAILED, level: "error"});
			}, 1);
		}
		else
		{
			__gateway = new RemotingGateway(this, command, __objectEncoding);
		}
	}

	/**
		Calls a method of the client that a server names.
	**/
	@:noCompletion private function __callClient(name:String, value:Dynamic, mustUnderstand:Bool):Void
	{
		var type = Type.getClass(__client);
		if (type != null && !mustUnderstand) return;

		try
		{
			var method:Dynamic = null;
			if (type == null)
			{
				method = Reflect.field(__client, name);
				if (method == null) return;
			}
			else
			{
				// what ActionScript has no names for is not for a server to call
				if (!~/^(__|get_|set_)/.match(name)) method = Reflect.getProperty(__client, name);
				if (method == null)
				{
					throw new ReferenceError("Error #1069: Property " + name + " not found on " + Type.getClassName(type)
						+ " and there is no default value.", 1069);
				}
			}

			if (!Reflect.isFunction(method)) throw new TypeError("Error #1006: value is not a function.", 1006);
			Reflect.callMethod(__client, method, [value]);
		}
		catch (e:Dynamic)
		{
			__dispatchError(new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false,
				"Error #2095: flash.net.NetConnection was unable to invoke callback "
				+ name + ".", e));
		}
	}

	@:noCompletion private function __checkConnected():Void
	{
		if (!__connected)
		{
			throw new ArgumentError("Error #2126: NetConnection object must be connected.", 2126);
		}
	}

	@:noCompletion private function __disconnect():Void
	{
		if (__connectTimer == null && __gateway == null && !__connected) return;

		if (__connectTimer != null)
		{
			__connectTimer.stop();
			__connectTimer = null;
		}
		__connected = false;
		__gateway = null;
		__uri = null;
		__dispatchStatus({code: NetConnection.CONNECT_CLOSED, level: "status"});
	}

	@:noCompletion private function __dispatchCallStatus(code:String, level:String, description:String, details:String):Void
	{
		__dispatchStatus({
			code: code,
			description: description,
			details: details,
			level: level
		});
	}

	// An error with no listener is an uncaught one, as in AIR
	@:noCompletion private function __dispatchError(event:Event):Void
	{
		if (hasEventListener(event.type))
		{
			dispatchEvent(event);
			return;
		}

		var uncaught = new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR, true, true, event);
		var loaderInfo = Lib.current.__loaderInfo;
		if (loaderInfo != null) loaderInfo.uncaughtErrorEvents.dispatchEvent(uncaught);
		if (!uncaught.isDefaultPrevented()) Log.warn(event.toString());
	}

	@:noCompletion private function __dispatchStatus(info:Dynamic):Void
	{
		var event = new NetStatusEvent(NetStatusEvent.NET_STATUS, false, false, info);
		__statusEventCount++;
		try
		{
			if (info.level == "error")
			{
				__dispatchError(event);
			}
			else
			{
				dispatchEvent(event);
			}
		}
		catch (e:Dynamic)
		{
			__statusEventCount--;
			throw e;
		}
		__statusEventCount--;
	}

	// Get & Set Methods
	@:noCompletion private function get_client():Dynamic
	{
		return __client;
	}

	@:noCompletion private function set_client(value:Dynamic):Dynamic
	{
		// Haxe takes a String for an object
		if (value == null || !Reflect.isObject(value) || (value is String))
		{
			throw new TypeError("Error #2004: One of the parameters is invalid.", 2004);
		}
		return __client = value;
	}

	@:noCompletion private function get_connected():Bool
	{
		return __connected;
	}

	@:noCompletion private function get_connectedProxyType():String
	{
		__checkConnected();
		return "none";
	}

	@:noCompletion private function get_httpIdleTimeout():Float
	{
		return __httpIdleTimeout;
	}

	@:noCompletion private function set_httpIdleTimeout(value:Float):Float
	{
		if (value < 0)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		return __httpIdleTimeout = value;
	}

	@:noCompletion private function get_objectEncoding():ObjectEncoding
	{
		return __objectEncoding;
	}

	@:noCompletion private function set_objectEncoding(value:ObjectEncoding):ObjectEncoding
	{
		if (__connected)
		{
			throw new ReferenceError("Error #1074: Illegal write to read-only property objectEncoding on flash.net.NetConnection.", 1074);
		}
		if (value != ObjectEncoding.AMF0 && value != ObjectEncoding.AMF3)
		{
			throw new ArgumentError("Error #2008: Parameter objectEncoding must be one of the accepted values.", 2008);
		}
		return __objectEncoding = value;
	}

	@:noCompletion private function get_protocol():String
	{
		__checkConnected();
		return "rtmp";
	}

	@:noCompletion private function get_proxyType():String
	{
		return __proxyType;
	}

	@:noCompletion private function set_proxyType(value:String):String
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter proxyType must be non-null.", 2007);
		}
		return __proxyType = value;
	}

	@:noCompletion private function get_uri():String
	{
		return __uri;
	}

	@:noCompletion private function get_usingTLS():Bool
	{
		__checkConnected();
		return false;
	}
}
#else
typedef NetConnection = flash.net.NetConnection;
#end

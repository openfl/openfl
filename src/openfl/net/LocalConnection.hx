package openfl.net;

#if !flash
import haxe.Timer;
import haxe.crypto.Md5;
import haxe.io.Bytes;
import openfl.Lib;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.ErrorEvent;
import openfl.events.EventDispatcher;
import openfl.events.SecurityErrorEvent;
import openfl.events.StatusEvent;
import openfl.events.UncaughtErrorEvent;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils._internal.Log;
#if (lime >= "8.4.0")
import lime.net.LocalServer;
import lime.net.LocalSocket;
#end

/**
	The LocalConnection class lets you create a LocalConnection object that can
	invoke a method in another LocalConnection object, either in the same
	application or in another one running on the same computer.

	The object that receives calls `connect()` with a name, and calls arrive as
	calls of the methods of its `client`. The object that sends calls `send()`
	with that name, the name of the method, and its arguments. Any number of
	objects may send to one name, but only one object may be connected with a
	name at a time.

	```haxe
	// in the application that receives
	var receiver = new LocalConnection();
	receiver.allowDomain("app#com.example.sender");
	receiver.client = { greet: function(name:String) trace("hello, " + name) };
	receiver.connect("_greeter");

	// in the application that sends
	var sender = new LocalConnection();
	sender.addEventListener(StatusEvent.STATUS, function(event) trace(event.level));
	sender.send("_greeter", "greet", "world");
	```

	A name belongs to the domain of the application that connects with it (see
	`domain`), so an application that sends to a name of another domain puts
	that domain and a colon before the name:
	`send("app#com.example.greeter:greeter", "greet", "world")`. A name that
	starts with an underscore, as `_greeter` does, belongs to no domain, and is
	the same for every application. Names ignore case.

	In either case, an object takes calls from another domain only after
	`allowDomain()` has named that domain, or `"*"`.

	The arguments are sent as Action Message Format (AMF) 3, as `ByteArray`
	writes them, so the receiver has copies of them.

	_OpenFL target support:_ Objects in the same application can call each
	other on every target. Calls to another application need Lime 8.4 or newer,
	and are supported on Windows, macOS and Linux, and between pages of the same
	origin on HTML5. `LocalConnection.isSupported` says whether they are. On
	HTML5, `connect()` cannot tell that another page has the name.

	@event asyncError    Dispatched when a method of the `client` throws an
						 exception.
	@event securityError Dispatched when `send()` was called with the name of
						 this object by an application whose domain
						 `allowDomain()` has not named.
	@event status        Dispatched once for each call of `send()`, when it is
						 known what became of it. The `level` of the event is
						 `"status"` if an object was connected with the name,
						 even if it has no such method, or refused the call. It
						 is `"error"` if none was.

	@see `openfl.events.StatusEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
class LocalConnection extends EventDispatcher
{
	// AIR counts the names in the message too, and so allows some 40 bytes less
	@:noCompletion private static inline var MAX_ARGUMENTS_SIZE:Int = 40 * 1024;
	// How long to look for an application that is connected with a name. One that is answers at once.
	@:noCompletion private static inline var REACH_TIMEOUT:Int = 500;

	@:noCompletion private static var __connections:Map<String, LocalConnection> = new Map();
	@:noCompletion private static var __reservedNames:Array<String> = [
		"send", "connect", "close", "allowdomain", "allowinsecuredomain", "domain"
	];

	/**
		Whether calls to other applications are supported on the current
		platform. Objects in the same application can call each other either
		way.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The object whose methods other LocalConnection objects call with
		`send()`. It is this LocalConnection object unless it is set.

		@throws TypeError The value is `null`, or is not an object.
	**/
	public var client(get, set):Dynamic;

	/**
		The domain of this application. It is `"app#"` and the application's
		ID, or on HTML5 the host name of the page. It is `"localhost"` if there
		is none.

		A name passed to `connect()` belongs to this domain, unless it starts
		with an underscore.
	**/
	public var domain(get, never):String;

	/**
		Whether the names this object uses belong to the user that runs the
		application, rather than to every user of the computer. On OpenFL's
		targets names always belong to the user, so the value makes no
		difference.

		@throws ArgumentError The value is changed after a call of `connect()`,
							  `send()` or `close()`.
	**/
	public var isPerUser(get, set):Bool;

	@:noCompletion private var __allowedDomains:Map<String, Bool>;
	@:noCompletion private var __client:Dynamic;
	@:noCompletion private var __isPerUser:Bool;
	@:noCompletion private var __isPerUserLocked:Bool;
	// The calls send() took that have no status yet, the one being sent first
	@:noCompletion private var __messages:Array<LocalConnectionMessage>;
	@:noCompletion private var __name:String;
	#if (lime >= "8.4.0")
	@:noCompletion private var __server:LocalServer;
	@:noCompletion private var __socket:LocalSocket;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(LocalConnection, "isSupported", {get: function() return LocalConnection.get_isSupported()});
		untyped Object.defineProperties(LocalConnection.prototype, {
			"client": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_client (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_client (v); }")
			},
			"domain": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_domain (); }")
			},
			"isPerUser": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_isPerUser (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_isPerUser (v); }")
			}
		});
	}
	#end

	/**
		Creates a LocalConnection object.
	**/
	public function new()
	{
		super();

		__allowedDomains = new Map();
		__client = this;
		__isPerUser = false;
		__isPerUserLocked = false;
		__messages = [];
	}

	#if (haxe_ver >= 4.2)
	/**
		Lets applications of the domains named send to this LocalConnection
		object, besides those of its own domain. `"*"` lets every application.
		Each call adds to the domains named before.

		@param domains The domains, each as the `domain` property of a
					   LocalConnection object of the application gives it.
		@throws ArgumentError One of the arguments is not a String.
	**/
	public function allowDomain(domains:haxe.Rest<Dynamic>):Void
	{
		__allowDomains(domains.toArray());
	}

	/**
		Does the same as `allowDomain()`. In Flash Player, a file loaded over
		HTTPS needed this method to let in one that was not.

		@param domains The domains, each as the `domain` property of a
					   LocalConnection object of the application gives it.
		@throws ArgumentError One of the arguments is not a String.
	**/
	public function allowInsecureDomain(domains:haxe.Rest<Dynamic>):Void
	{
		__allowDomains(domains.toArray());
	}
	#else
	public function allowDomain(p1:String = null, p2:String = null, p3:String = null, p4:String = null, p5:String = null):Void
	{
		__allowDomains([p1, p2, p3, p4, p5].filter(function(domain) return domain != null));
	}

	public function allowInsecureDomain(p1:String = null, p2:String = null, p3:String = null, p4:String = null, p5:String = null):Void
	{
		__allowDomains([p1, p2, p3, p4, p5].filter(function(domain) return domain != null));
	}
	#end

	/**
		Disconnects this LocalConnection object from the name it is connected
		with. The name is free for another object at once.

		@throws ArgumentError The object is not connected.
	**/
	public function close():Void
	{
		__isPerUserLocked = true;

		if (__name == null)
		{
			throw new ArgumentError("Error #2083: Close failed because the object is not connected.", 2083);
		}

		__connections.remove(__name);
		__name = null;

		#if (lime >= "8.4.0")
		if (__server != null)
		{
			__server.close();
			__server = null;
		}
		#end
	}

	/**
		Connects this LocalConnection object with a name, so that calls sent to
		the name arrive at its `client`. Set `client`, and call `allowDomain()`,
		before calling this method.

		@param connectionName The name. It must not have a colon in it. If it
							  starts with an underscore, it belongs to no
							  domain.
		@throws ArgumentError The name is empty or has a colon in it, another
							  object is connected with it, or this object is
							  connected already.
		@throws TypeError The name is `null`.
	**/
	public function connect(connectionName:String):Void
	{
		__checkName(connectionName, "connectionName");

		if (connectionName.indexOf(":") > -1)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		__isPerUserLocked = true;

		var name = __getWholeName(connectionName);

		if (__name != null || __connections.exists(name) || !__listen(name))
		{
			throw new ArgumentError("Error #2082: Connect failed because the object is already connected.", 2082);
		}

		__name = name;
		__connections.set(name, this);
	}

	#if (haxe_ver >= 4.2)
	/**
		Calls a method of the `client` of the LocalConnection object that is
		connected with a name. This method returns at once. A `status` event
		says later whether there was such an object. The calls an object sends
		are made in the order it sent them.

		@param connectionName The name, with the domain it belongs to and a
							  colon before it if that is not the domain of this
							  application.
		@param methodName     The name of the method. It cannot be `send`,
							  `connect`, `close`, `allowDomain`,
							  `allowInsecureDomain` or `domain`.
		@param args           The arguments to call the method with. They must
							  not take more than 40 kilobytes as AMF.
		@throws ArgumentError One of the names is empty, the method name is one
							  of those above, or the arguments are too large.
		@throws TypeError One of the names is `null`.
	**/
	public function send(connectionName:String, methodName:String, args:haxe.Rest<Dynamic>):Void
	{
		__send(connectionName, methodName, args.toArray());
	}
	#else
	public function send(connectionName:String, methodName:String, p1:Dynamic = null, p2:Dynamic = null, p3:Dynamic = null, p4:Dynamic = null,
			p5:Dynamic = null):Void
	{
		var args:Array<Dynamic> = [p1, p2, p3, p4, p5];

		while (args.length > 0 && args[args.length - 1] == null)
		{
			args.pop();
		}

		__send(connectionName, methodName, args);
	}
	#end

	@:noCompletion private function __allowDomains(domains:Array<Dynamic>):Void
	{
		for (domain in domains)
		{
			if (!(domain is String))
			{
				throw new ArgumentError("Error #2052: Only String arguments are permitted for allowDomain and allowInsecureDomain.", 2052);
			}
		}

		for (domain in domains)
		{
			__allowedDomains.set((domain : String).toLowerCase(), true);
		}
	}

	@:noCompletion private static function __checkName(value:String, parameter:String):Void
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter " + parameter + " must be non-null.", 2007);
		}

		if (value == "")
		{
			throw new ArgumentError("Error #2085: Parameter " + parameter + " must be non-empty string.", 2085);
		}
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __closeSocket():Void
	{
		if (__socket != null)
		{
			__socket.close();
			__socket = null;
		}
	}
	#end

	// An error with no listener is an uncaught one, as in AIR
	@:noCompletion private function __dispatchError(event:ErrorEvent):Void
	{
		if (hasEventListener(event.type))
		{
			dispatchEvent(event);
			return;
		}

		var uncaught = new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR, true, true, event);
		var loaderInfo = Lib.current.__loaderInfo;

		if (loaderInfo != null)
		{
			loaderInfo.uncaughtErrorEvents.dispatchEvent(uncaught);
		}

		if (!uncaught.isDefaultPrevented())
		{
			Log.warn(event.toString());
		}
	}

	@:noCompletion private function __dispatchStatus(level:String):Void
	{
		var event = new StatusEvent(StatusEvent.STATUS, false, false, "", level);
		// Given to the constructor, null would become the default
		event.code = null;
		dispatchEvent(event);
	}

	@:noCompletion private function __getWholeName(connectionName:String):String
	{
		if (!StringTools.startsWith(connectionName, "_") && connectionName.indexOf(":") == -1)
		{
			connectionName = domain + ":" + connectionName;
		}

		return connectionName.toLowerCase();
	}

	// Listens for other applications, and returns whether the name was free
	@:noCompletion private function __listen(name:String):Bool
	{
		#if (lime >= "8.4.0")
		if (LocalServer.isSupported)
		{
			var server = new LocalServer();

			server.onConnect.add(function(socket)
			{
				socket.onData.add(function(data)
				{
					// The sender's end closes, and its call has no answer
					if (server != __server || !__receiveBytes(socket, data)) socket.close();
				});
			});

			if (!server.listen(__getSocketName(name))) return false;

			__server = server;
		}
		#end

		return true;
	}

	@:noCompletion private function __receive(senderDomain:String, methodName:String, args:Array<Dynamic>):Void
	{
		if (senderDomain.toLowerCase() != domain.toLowerCase()
			&& !__allowedDomains.exists("*")
			&& !__allowedDomains.exists(senderDomain.toLowerCase()))
		{
			__dispatchError(new SecurityErrorEvent(SecurityErrorEvent.SECURITY_ERROR, false, false,
				"Error #2047: Security sandbox violation: LocalConnection.send: "
				+ senderDomain + " cannot access " + domain + ".", 2047));
			return;
		}

		var method = Reflect.field(__client, methodName);

		if (!Reflect.isFunction(method)) return;

		try
		{
			Reflect.callMethod(__client, method, args);
		}
		catch (e:Dynamic)
		{
			__dispatchError(new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false,
				"Error #2095: flash.net.LocalConnection was unable to invoke callback "
				+ methodName + ".", e));
		}
	}

	#if (lime >= "8.4.0")
	@:noCompletion private static function __getSocketName(name:String):String
	{
		// Pipes and socket files have names with fewer characters, and shorter
		return "openfl-lc-" + Md5.encode(name);
	}

	@:noCompletion private static function __createBytes(data:Bytes = null):ByteArray
	{
		var bytes = data != null ? ByteArray.fromBytes(data) : new ByteArray();
		bytes.endian = Endian.BIG_ENDIAN;
		bytes.objectEncoding = ObjectEncoding.AMF3;
		return bytes;
	}

	// Returns false if another program sent something that is not a call
	@:noCompletion private function __receiveBytes(socket:LocalSocket, data:Bytes):Bool
	{
		var senderDomain:String, methodName:String, args:Dynamic;

		try
		{
			var bytes = __createBytes(data);
			senderDomain = bytes.readUTF();
			methodName = bytes.readUTF();
			args = bytes.readObject();
		}
		catch (e:Dynamic)
		{
			return false;
		}

		if (!(args is Array)) return false;

		// Before the call, which may take long, or throw
		socket.send(Bytes.alloc(1));
		__receive(senderDomain, methodName, args);
		return true;
	}

	@:noCompletion private function __reach(name:String):Void
	{
		__closeSocket();

		var socket = new LocalSocket();
		var reached = false;

		socket.onConnect.add(function() reached = true);
		socket.onData.add(function(_)
		{
			if (socket != __socket) return;

			__takeMessages(1);
			__dispatchStatus("status");
		});
		socket.onClose.add(function()
		{
			if (socket != __socket) return;

			__socket = null;

			var count = 1;

			// With nobody there, the calls that follow to the same name fare no better,
			// and need not wait out the timeout too
			while (!reached && count < __messages.length && __messages[count].name == __messages[0].name)
			{
				count++;
			}

			__takeMessages(count);

			for (i in 0...count)
			{
				__dispatchStatus("error");
			}
		});

		__socket = socket;
		socket.connect(name, REACH_TIMEOUT);
	}
	#end

	@:noCompletion private function __send(connectionName:String, methodName:String, args:Array<Dynamic>):Void
	{
		__isPerUserLocked = true;

		__checkName(connectionName, "connectionName");
		__checkName(methodName, "methodName");

		if (__reservedNames.indexOf(methodName.toLowerCase()) > -1)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		var data = new ByteArray();
		data.objectEncoding = ObjectEncoding.AMF3;
		data.writeObject(args);

		if (data.length > MAX_ARGUMENTS_SIZE)
		{
			throw new ArgumentError("Error #2084: The AMF encoding of the arguments cannot exceed 40K.", 2084);
		}

		__messages.push({name: __getWholeName(connectionName), methodName: methodName, data: data});

		if (__messages.length == 1)
		{
			Timer.delay(__sendNext, 1);
		}
	}

	@:noCompletion private function __sendNext():Void
	{
		var message = __messages[0];
		var receiver = __connections.get(message.name);

		if (receiver != null)
		{
			// The status comes before the call, as in AIR
			__takeMessages(1);
			__dispatchStatus("status");

			if (__connections.get(message.name) == receiver)
			{
				message.data.position = 0;
				receiver.__receive(domain, message.methodName, message.data.readObject());
			}

			return;
		}

		#if (lime >= "8.4.0")
		// Without an application, nothing dispatches what a socket has to say
		if (LocalSocket.isSupported && Lib.application != null)
		{
			var name = __getSocketName(message.name);

			if (__socket == null || __socket.name != name)
			{
				__reach(name);
			}

			var bytes = __createBytes();
			bytes.writeUTF(domain);
			bytes.writeUTF(message.methodName);
			bytes.writeBytes(message.data);
			__socket.send(bytes, 0, bytes.length);
			return;
		}
		#end

		__takeMessages(1);
		__dispatchStatus("error");
	}

	// Before the event, whose listener may send again or throw
	@:noCompletion private function __takeMessages(count:Int):Void
	{
		__messages.splice(0, count);

		if (__messages.length > 0)
		{
			Timer.delay(__sendNext, 1);
		}
		#if (lime >= "8.4.0")
		else
		{
			__closeSocket();
		}
		#end
	}

	// Get & Set Methods
	@:noCompletion private function get_client():Dynamic
	{
		return __client;
	}

	@:noCompletion private function set_client(value:Dynamic):Dynamic
	{
		if (value == null || (value is String) || (value is Float) || (value is Bool))
		{
			throw new TypeError("Error #2004: One of the parameters is invalid.", 2004);
		}

		return __client = value;
	}

	@:noCompletion private function get_domain():String
	{
		#if (js && html5)
		var hostName = js.Browser.location.hostname;
		return hostName != "" ? hostName : "localhost";
		#else
		var application = Lib.application;
		var id = application != null ? application.meta.get("packageName") : null;
		return id != null && id != "" ? "app#" + id : "localhost";
		#end
	}

	@:noCompletion private function get_isPerUser():Bool
	{
		return __isPerUser;
	}

	@:noCompletion private function set_isPerUser(value:Bool):Bool
	{
		if (__isPerUserLocked && value != __isPerUser)
		{
			throw new ArgumentError("Error #3316: The value of LocalConnection.isPerUser cannot be changed because it has already been locked by a call to LocalConnection.connect, .send, or .close.",
				3316);
		}

		return __isPerUser = value;
	}

	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return LocalSocket.isSupported;
		#else
		return false;
		#end
	}
}

private typedef LocalConnectionMessage =
{
	name:String,
	methodName:String,
	data:ByteArray
}
#else
typedef LocalConnection = flash.net.LocalConnection;
#end

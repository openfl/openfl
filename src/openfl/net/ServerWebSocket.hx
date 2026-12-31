package openfl.net;

#if !flash
import openfl.errors.IOError;
import openfl.errors.RangeError;
import openfl.events.EventDispatcher;
import openfl.events.ServerSocketConnectEvent;
#if (!openfl_doc_gen && lime >= "8.4.0")
import lime.net.WebSocket as LimeWebSocket;
import lime.net.WebSocketServer;
#end

/**
	The ServerWebSocket class lets a program be a server that speaks the WebSocket
	protocol, RFC 6455, for browsers, WebSocket objects and any other client of
	that protocol. It is not part of the Flash API.

	It is used as a ServerSocket object is: `bind()` takes a port, and after
	`listen()` a `connect` event is dispatched for each client, whose `socket`
	property is a WebSocket object with an open connection. The program has to
	keep that object for as long as it uses it.

	The connections are not encrypted. A server for `wss://` clients stands
	behind a proxy that does that part, or uses `lime.net.WebSocketServer`.

	ServerWebSocket objects need Lime 8.4.0 or later, and a native target: a
	browser cannot be a server. Elsewhere, `isSupported` is `false`, and `bind()`
	throws an IOError.

	@event connect Dispatched when a client has connected.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.WebSocket)
class ServerWebSocket extends EventDispatcher
{
	/**
		Whether ServerWebSocket objects are supported on the current target.
	**/
	public static var isSupported(get, never):Bool;

	/**
		Whether the object has a port.
	**/
	public var bound(default, null):Bool;

	/**
		Whether the object takes clients.
	**/
	public var listening(default, null):Bool;

	/**
		The address that `bind()` was given, or `null` before.
	**/
	public var localAddress(default, null):String;

	/**
		The port of the object, or 0 before `bind()`.
	**/
	public var localPort(default, null):Int;

	@:noCompletion private var __isClosed:Bool;
	#if (!openfl_doc_gen && lime >= "8.4.0")
	@:noCompletion private var __server:WebSocketServer;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(ServerWebSocket, "isSupported", {get: function() return ServerWebSocket.get_isSupported()});
	}
	#end

	/**
		Creates a ServerWebSocket object.
	**/
	public function new()
	{
		super();

		bound = false;
		listening = false;
		localPort = 0;
		__isClosed = false;
	}

	/**
		Takes a port. Clients that connect before `listen()` is called are turned
		away.

		@param localPort    The port, or 0 for any that is free.
		@param localAddress The IP address of the device on which to be reached:
							`"127.0.0.1"` for programs on the same device alone,
							or `"0.0.0.0"` for all of its addresses.
		@throws RangeError The port is less than 0 or greater than 65535.
		@throws IOError    Another program has the port, the address is none of
						   the device's, the object has a port or is closed, or
						   the target is not supported.
	**/
	public function bind(localPort:Int = 0, localAddress:String = "0.0.0.0"):Void
	{
		if (localPort < 0 || localPort > 65535)
		{
			throw new RangeError("Error #2003: Invalid socket port number specified.", 2003);
		}
		#if (!openfl_doc_gen && lime >= "8.4.0")
		if (!__isClosed && !bound)
		{
			var server = new WebSocketServer();
			if (server.listen(localPort, localAddress))
			{
				server.onConnect.add(server_onConnect);
				__server = server;
				this.localAddress = localAddress;
				this.localPort = server.localPort;
				bound = true;
				return;
			}
		}
		#end
		throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
	}

	/**
		Gives up the port. The connections with clients stay open. A closed
		object cannot be used again.
	**/
	public function close():Void
	{
		#if (!openfl_doc_gen && lime >= "8.4.0")
		if (__server != null)
		{
			__server.close();
			__server = null;
		}
		#end
		bound = false;
		listening = false;
		__isClosed = true;
	}

	/**
		Begins to take clients.

		@throws IOError The object has no port.
	**/
	public function listen():Void
	{
		if (!bound)
		{
			throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
		}
		listening = true;
	}

	// Event Handlers
	#if (!openfl_doc_gen && lime >= "8.4.0")
	@:noCompletion private function server_onConnect(webSocket:LimeWebSocket):Void
	{
		if (!listening)
		{
			// 1013 is "Try Again Later"
			webSocket.close(1013);
			return;
		}
		var socket = new WebSocket();
		socket.__attach(webSocket);
		dispatchEvent(new ServerSocketConnectEvent(ServerSocketConnectEvent.CONNECT, false, false, socket));
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		return #if (!openfl_doc_gen && lime >= "8.4.0") WebSocketServer.isSupported #else false #end;
	}
}
#end

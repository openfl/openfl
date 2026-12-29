package openfl.net;

#if (!flash && !html5)
import haxe.io.Bytes;
import haxe.io.Error;
import openfl.errors.ArgumentError;
import openfl.errors.IOError;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.DatagramSocketDataEvent;
import openfl.events.Event;
import openfl.events.EventType;
import openfl.events.EventDispatcher;
#if !js
import openfl.utils.ByteArray;
import sys.net.Address;
import sys.net.Host;
import sys.net.UdpSocket;
#end

/**
	The DatagramSocket class enables code to send and receive Universal Datagram Protocol (UDP) packets.

	You can test for support at run time using the `DatagramSocket.isSupported`
	property.

	_OpenFL target support:_ This feature is supported on all desktop operating
	systems, on iOS, and on Android. This feature is not supported on the html5
	target or other non-sys targets.

	_Adobe AIR profile support:_ his feature is supported on all desktop
	operating systems, on iOS (starting with AIR 3.8), and on Android (starting
	with AIR 3.8). This feature is not supported on AIR for TV devices. See
	[AIR Profile Support](https://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
	for more information regarding API support across multiple profiles.

	Datagram packets are individually transmitted between the source and destination. Packets can arrive in a different order
	than they were sent. Packets lost in transmission are not retransmitted, or even detected.

	Data sent using a datagram socket is not automatically broken up into packets of transmittable size. If you send a UDP
	packet that exceeds the maximum transmission unit (MTU) size, network discards the packet (without warning). The limiting
	MTU is the smallest MTU of any interface, switch, or router in the transmission path.

	The Socket class uses TCP which provides guaranteed packet delivery and automatically divides and reassembles large packets.
	TCP also provides better network bandwidth management. These features mean that data sent using a TCP socket incurs higher
	latency, but for most uses, the benefits of TCP far outweigh the costs. Most network communication should use the Socket class
	rather than the DatagramSocket class.

	The DatagramSocket class is useful for working with applications where a small transmission latency is important and packet
	loss is tolerable. For example, network operations in voice-over-IP (VoIP) applications and real-time, multiplayer games can
	often benefit from UDP. The DatagramSocket class is also useful for some server-side applications. Since UDP is a stateless
	protocol, a server can handle more requests from more clients than it can with TCP.

	The DatagramSocket class can only be used in targets that support UDP.

	@event data Dispatched when this socket receives a packet of data.
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.Event)
class DatagramSocket extends EventDispatcher
{
	/**
		Indicates whether or not DatagramSocket features are supported in the run-time environment.
	**/
	public static var isSupported(default, null):Bool = #if !js true #else false #end;

	#if !js
	/**
		Indicates whether this socket object is currently bound to a local address and port.
	**/
	public var bound(default, null):Bool = false;

	/**
		Indicates whether this socket object is currently connected to a remote address and port.
	**/
	public var connected(get, null):Bool;

	/**
		The IP address this socket is bound to on the local machine.
	**/
	public var localAddress(default, null):String;

	/**
		The port this socket is bound to on the local machine.
	**/
	public var localPort(default, null):Int = 0;

	/**
		The IP address of the remote machine to which this socket is connected.
	**/
	public var remoteAddress(get, null):String;

	/**
		The port on the remote machine to which this socket is connected.
	**/
	public var remotePort(get, null):Int;

	@:noCompletion private var __udpSocket:UdpSocket;
	@:noCompletion private var __isReceiving:Bool;
	// Longer than any datagram
	@:noCompletion private var __iBytes:Bytes = Bytes.alloc(65536);
	@:noCompletion private var __localAddress:String;

	/**
		Creates a DatagramSocket object
	**/
	public function new()
	{
		super();
		__udpSocket = new UdpSocket();
		__isReceiving = false;
		__udpSocket.setBlocking(false);
	}

	/**
		Binds this socket to the specified local address and port.

		The bind() method executes synchronously. The bind operation completes before the next line of code is executed.

		Once a DatagramSocket is bound, it should be closed with the close() method before disposal to avoid subsequent
		receiving of messages.

		@param localPort The number of the port to bind to on the local computer. If localPort, is set to 0 (the default),
		the next available system port is bound. Permission to connect to a port number below 1024 is subject to the system
		security policy. On Mac and Linux systems, for example, the application must be running with root privileges to
		connect to ports below 1024.
		@param localAddress The IP address on the local machine to bind to. This address can be an IPv4 or IPv6 address.
		If localAddress is set to 0.0.0.0 (the default), the socket listens on all available IPv4 addresses. To listen on
		all available IPv6 addresses, you must specify "::" as the localAddress argument. To use an IPv6 address, the
		computer and network must both be configured to support IPv6. Furthermore, a socket bound to an IPv4 address cannot
		connect to a socket with an IPv6 address. Likewise, a socket bound to an IPv6 address cannot connect to a socket with
		an IPv4 address. The type of address must match.
		@throws IOError This error occurs if the socket cannot be bound, such as when:

		1. localPort is already in use by another socket.
		2. the user account under which the application is running doesn't have sufficient system privileges to bind to the
		specified port. (Privilege issues typically occur when localPort < 1024.)
		3. This DatagramSocket object is already bound.
		4. This DatagramSocket object has been closed.
		@throws ArgumentError This error occurs when localAddress is not a syntactically well-formed IP address.
		@throws RangeError This error occurs when localPort is less than 0 or greater than 65535.
	**/
	public function bind(localPort:Int = 0, localAddress:String = "0.0.0.0"):Void
	{
		if (localPort < 0 || localPort > 65535)
		{
			throw new RangeError("Error #2003: Invalid socket port number specified.", 2003);
		}

		var address:Host = null;
		try
		{
			address = new Host(localAddress);
		}
		catch (e:Dynamic)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		try
		{
			__udpSocket.bind(address, localPort);

			var host = __udpSocket.host();
			// TODO: Reduce GC pressure here? Do we need to do this for other Socket API?
			this.localAddress = localAddress == "0.0.0.0" ? representativeHost() : localAddress;
			this.localPort = host.port;

			bound = true;
		}
		catch (e:Dynamic)
		{
			switch (e)
			{
				case "Bind failed":
					#if openfl_pool_events
					var closeEvent = Event.__pool.get();
					closeEvent.type = Event.CLOSE;
					#else
					var closeEvent = new Event(Event.CLOSE);
					#end

					dispatchEvent(closeEvent);

					#if openfl_pool_events
					Event.__pool.release(closeEvent);
					#end
				case "Unresolved host":
					throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
				default:
					throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
			}
		}
	}

	/**
		Broadcasts a packet on the local network.

		Every socket on the network that is bound to `port` can receive the packet. No DatagramSocket object is needed to
		send it, and the packet comes from a port that the system chooses.

		@param bytes A ByteArray containing the packet data.
		@param offset The zero-based offset into the bytes ByteArray object at which the packet begins.
		@param length The number of bytes in the packet. The default value of 0 causes the entire ByteArray to be sent,
		starting at the value specified by the offset parameter.
		@param address The broadcast address. The default is the local network, `255.255.255.255`, which the system sends on
		one network interface of its choice. Use the broadcast address of a subnet, such as `192.168.1.255`, to choose the
		network.
		@param port The port number to broadcast to. A value greater than 0 and less than 65536 is required.
		@throws ArgumentError If bytes is null, or address is not a well-formed IP address.
		@throws RangeError This error occurs when port is less than 1 or greater than 65535, if offset is greater than the
		length of the ByteArray specified in bytes, or if the amount of data specified to be written by offset plus length
		exceeds the data available.
		@throws Error If the packet could not be sent, or the platform does not support broadcasting.
	**/
	public static function broadcast(bytes:ByteArray, offset:UInt = 0, length:UInt = 0, address:String = "255.255.255.255", port:Int = 0):Void
	{
		if (bytes == null)
		{
			throw new ArgumentError("Parameter bytes must be non-null.");
		}

		if (port < 1 || port > 65535)
		{
			throw new RangeError("Error #2003: Invalid socket port number specified.", 2003);
		}

		if (offset > bytes.length || length > bytes.length - offset)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}

		if (length == 0)
		{
			length = bytes.length - offset;
		}

		var target = new Address();
		target.port = port;

		try
		{
			target.host = new Host(address).ip;
		}
		catch (e:Dynamic)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		var udpSocket = new UdpSocket();
		var sent = -1;

		try
		{
			#if (haxe_ver >= 4.0)
			// Haxe 3 can't allow it, so the system may refuse to send
			udpSocket.setBroadcast(true);
			#end
			sent = udpSocket.sendTo(cast bytes, offset, length, target);
		}
		catch (e:Dynamic) {}

		udpSocket.close();

		if (sent != Std.int(length))
		{
			throw new openfl.errors.Error("The packet could not be broadcast.");
		}
	}

	/**
		Closes the socket.

		The socket is disconnected from the remote machine and unbound from the local machine. A closed socket cannot
		be reused.
	**/
	public function close():Void
	{
		try
		{
			__udpSocket.close();
		}
		catch (e:Dynamic)
		{
			// do nothing
		}
		__isReceiving = false;
		bound = false;
		localAddress = null;
		localPort = 0;
		Lib.current.removeEventListener(Event.ENTER_FRAME, __onFrameUpdate);

		#if openfl_pool_events
		var closeEvent = Event.__pool.get();
		closeEvent.type = Event.CLOSE;
		#else
		var closeEvent = new Event(Event.CLOSE);
		#end

		dispatchEvent(closeEvent);

		#if openfl_pool_events
		Event.__pool.release(closeEvent);
		#end
	}

	/**
		Connects the socket to a specified remote address and port.

		When a datagram socket is "connected," datagram packets can only be sent to and received from the specified
		target. Packets from other sources are ignored. Connecting a datagram socket is not required. Establishing a
		connection can remove the need to filter out extraneous packets from other sources. However, a UDP socket
		connection is not a persistent network connection (as it is for a TCP connection). It is possible that the
		remote end of the socket does not even exist.

		If the bind() method has not been called, the socket is automatically bound to the default local address and port.

		@param remoteAddress The IP address of the remote machine with which to establish a connection. This address
		can be an IPv4 or IPv6 address. If bind() has not been called, the address family of the remoteAddress, IPv4 or IPv6,
		is used when calling the default bind().
		@param remotePort The port number on the remote machine used to establish a connection.
		@throws ArgumentError This error occurs when localAddress is not a syntactically valid address. Or when a default
		route address ('0.0.0.0' or '::') is used.
		@throws RangeError This error occurs when localPort is less than 1 or greater than 65535.
		@throws IOError This error occurs if the socket cannot be connected, such as when bind() has not been called before
		the call to connect() and default binding to the remote address family is not possible.
	**/
	public function connect(remoteAddress:String, remotePort:Int):Void
	{
		if (localPort > 65535 || localPort < 0)
		{
			throw new RangeError("Error #2003: Invalid socket port number specified.", 2003);
		}

		try
		{
			__udpSocket.connect(new Host(remoteAddress), remotePort);
			__setBound();
		}
		catch (e:Dynamic)
		{
			switch (e)
			{
				case "Bind failed":
					throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
				case "Unresolved host":
					throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
			}
		}
	}

	/**
		Enables the DatagramSocket object to receive incoming packets on the bound IP address and port.

		The function returns immediately. The DatagramSocket object dispatches a data event when a data packet is
		received.
	**/
	public function receive():Void
	{
		__isReceiving = true;
	}

	/**
		Sends packet containing the bytes in the ByteArray using UDP.

		If the socket is connected, the packet is sent to the remote address and port specified in the connect()
		method and no destination IP address and port can be specified. If the socket is not connected, the packet
		is sent to the specified address and port and you must supply valid values for address and port. If the bind()
		method has not been called, the socket is automatically bound to the default local address and port.

		Note: Sending data to a broadcast address is not supported. Use the `broadcast()` method instead.

		@param bytes A ByteArray containing the packet data.
		@param offset The zero-based offset into the bytes ByteArray object at which the packet begins.
		@param length The number of bytes in the packet. The default value of 0 causes the entire ByteArray to be sent,
		starting at the value specified by the offset parameter.
		@param address The IPv4 or IPv6 address of the remote machine. An address is required if one has not already
		been specified using the connect() method.
		@param port The port number on the remote machine. A value greater than 0 and less than 65536 is required if the
		port has not already been specified using the connect() method.
		@throws ArgumentError If the socket is not connected and address is not a well-formed IP address.
		@throws RangeError This error occurs when port is less than 1 or greater than 65535.
		@throws IOError This error occurs:

		If bind() has not been called, and when default binding to the destination address family is not possible.
		On some operating systems, an IOError is thrown if the connect() method is called when an ICMP "destination
		unreachable" message has already been received from the target host. (Thus, the error is thrown on the second
		failed attempt to send data, not the first.) Other operating systems, such as Windows, disregard these ICMP messages,
		so no error is thrown.
		@throws RangeError If offset is greater than the length of the ByteArray specified in bytes or if the amount of data
		specified to be written by offset plus length exceeds the data available.
		@throws IllegalOperationError If the address or port parameters are specified when the socket has already been connected.
	**/
	public function send(bytes:ByteArray, offset:UInt = 0, length:UInt = 0, address:String = null, port:Int = 0):Void
	{
		if (bytes == null)
		{
			throw new TypeError("Error #2007: Parameter bytes must be non-null.", 2007);
		}

		if (port < 0 || port > 65535)
		{
			throw new RangeError("Error #2003: Invalid socket port number specified.", 2003);
		}

		if (length == 0)
		{
			// Past the end there is nothing to send, which is no error in AIR
			if (offset > bytes.length) offset = bytes.length;
			length = bytes.length - offset;
		}
		else if (offset > bytes.length || length > bytes.length - offset)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}

		var target:Address = null;
		if (address == null)
		{
			if (!connected)
			{
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
			}
		}
		else
		{
			if (connected)
			{
				throw new IllegalOperationError("Error #3225: Cannot send data to a location when connected.", 3225);
			}

			target = new Address();
			target.port = port;
			try
			{
				target.host = new Host(address).ip;
			}
			catch (e:Dynamic)
			{
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
			}
		}

		try
		{
			if (target == null)
			{
				__udpSocket.output.writeBytes(cast bytes, offset, length);
				__udpSocket.output.flush();
			}
			else
			{
				__udpSocket.sendTo(cast bytes, offset, length, target);
				__setBound();
			}
		}
		catch (e:Dynamic)
		{
			throw new IOError("Error #2002: Operation attempted on invalid socket.", 2002);
		}
	}

	override public function addEventListener<T>(type:EventType<T>, listener:Dynamic->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		var dataEvent = DatagramSocketDataEvent.DATA;

		// Will we have *no* DATA listeners until this call succeeds?
		var needsEnterFrame = (type == dataEvent && !this.hasEventListener(dataEvent));

		super.addEventListener(type, listener, useCapture, priority, useWeakReference);

		if (needsEnterFrame)
		{
			Lib.current.addEventListener(Event.ENTER_FRAME, __onFrameUpdate);
		}
	}

	override public function removeEventListener<T>(type:EventType<T>, listener:Dynamic->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);

		var dataEvent = DatagramSocketDataEvent.DATA;

		// Did we just remove the *last* DATA listener?
		if (type == dataEvent && !this.hasEventListener(dataEvent))
		{
			Lib.current.removeEventListener(Event.ENTER_FRAME, __onFrameUpdate);
		}
	}

	inline function representativeHost():String
	{
		var sock = new sys.net.Socket();
		var result = "127.0.0.1";
		try
		{
			sock.connect(new sys.net.Host("8.8.8.8"), 53);
			var h = sock.host();
			if (h != null) result = h.host.toString();
		}
		catch (e:Dynamic) {}
		sock.close();
		return result;
	}

	// The system gives a socket that was not bound an address and a port when it connects or sends
	@:noCompletion private function __setBound():Void
	{
		if (bound) return;

		bound = true;
		var host = __udpSocket.host();
		if (host == null) return;

		localAddress = host.host.toString();
		localPort = host.port;
	}

	@:noCompletion private function __onFrameUpdate(e:Event):Void
	{
		while (__isReceiving)
		{
			try
			{
				// Todo: Avoid new object creation
				var address:Address = new Address();
				var bytesReady = __udpSocket.readFrom(__iBytes, 0, __iBytes.length, address);
				var data = new ByteArray();
				data.writeBytes(__iBytes, 0, bytesReady);
				data.position = 0;
				dispatchEvent(new DatagramSocketDataEvent(DatagramSocketDataEvent.DATA, false, false, address.getHost().toString(), address.port,
					__udpSocket.host().host.toString(), __udpSocket.host().port, data));
			}
			catch (e:Error)
			{
				break;
			}
			catch (e:Dynamic)
			{
				// do nothing
			}
		}
	}

	@:noCompletion private function get_connected():Bool
	{
		#if neko
		try
		{
			__udpSocket.peer();
			return true;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return (__udpSocket.peer() != null);
		#end
	}

	@:noCompletion private function get_remoteAddress():String
	{
		#if neko
		try
		{
			return __udpSocket.peer().host.host;
		}
		catch (e:Dynamic)
		{
			return null;
		}
		#else
		var host = __udpSocket.peer();

		if (host == null)
		{
			return "";
		}
		return host.host.host;
		#end
	}

	@:noCompletion private function get_remotePort():Int
	{
		if (connected)
		{
			return __udpSocket.peer().port;
		}
		return 0;
	}
	#end
}
#else
#if air
typedef DatagramSocket = flash.net.DatagramSocket;
#end
#end

package openfl.net;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.Vector;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventType;
import openfl.permissions.PermissionStatus;
#if (lime >= "8.4.0")
import lime.net.IPVersion as LimeIPVersion;
import lime.net.NetworkInterface as LimeNetworkInterface;
#end

/**
	The NetworkInfo class tells about the network interfaces of this device.

	There is one NetworkInfo object, which is the value of
	`NetworkInfo.networkInfo`. Its `findInterfaces()` method lists the
	interfaces, and it dispatches an event when the network changes.

	_OpenFL target support:_ With Lime 8.4.0 or later, on Windows, macOS,
	Linux, iOS and Android. In a web browser, the interfaces cannot be listed,
	but the `networkChange` event is dispatched when the browser goes online or
	offline.

	@event networkChange Dispatched when an interface comes, goes, or gets
						 other addresses. That there is a network does not mean
						 that a server can be reached.

	@see `openfl.net.InterfaceAddress`
	@see `openfl.net.NetworkInterface`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class NetworkInfo extends EventDispatcher
{
	/**
		Whether the interfaces of this device can be listed.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The one object of this class.
	**/
	public static var networkInfo(get, never):NetworkInfo;

	/**
		Whether the user let the application read what a system keeps back
		about its networks. `findInterfaces()` does not need it.

		_OpenFL target support:_ When not targeting AIR, no system is asked, and
		this is always `PermissionStatus.DENIED`, as in AIR on a desktop.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	@:noCompletion private static var __networkInfo:NetworkInfo;

	#if (lime >= "8.4.0")
	@:noCompletion private var __watching:Bool = false;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(NetworkInfo, {
			"isSupported": {
				get: function()
				{
					return NetworkInfo.get_isSupported();
				}
			},
			"networkInfo": {
				get: function()
				{
					return NetworkInfo.get_networkInfo();
				}
			},
			"permissionStatus": {
				get: function()
				{
					return NetworkInfo.get_permissionStatus();
				}
			}
		});
	}
	#end

	@:noCompletion private function new()
	{
		super();
	}

	override public function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);

		#if (lime >= "8.4.0")
		// Lime compares the interfaces once a second from here on
		if (!__watching && hasEventListener(Event.NETWORK_CHANGE))
		{
			__watching = true;
			LimeNetworkInterface.onChange.add(network_onChange);
		}
		#end
	}

	/**
		Lists the network interfaces of this device.

		Link-local IPv6 addresses, those that start with `fe80:`, are not in
		the list, as in AIR.

		@return The interfaces, or none when `isSupported` is `false`.
	**/
	public function findInterfaces():Vector<NetworkInterface>
	{
		var interfaces = new Vector<NetworkInterface>();

		#if (lime >= "8.4.0")
		for (source in LimeNetworkInterface.getInterfaces())
		{
			var networkInterface = new NetworkInterface();
			networkInterface.active = source.active;
			networkInterface.displayName = source.displayName;
			networkInterface.hardwareAddress = source.hardwareAddress == null ? "" : source.hardwareAddress;
			networkInterface.mtu = source.mtu;
			networkInterface.name = source.name;
			networkInterface.addresses = new Vector<InterfaceAddress>();

			for (sourceAddress in source.addresses)
			{
				var address = __createAddress(sourceAddress.address, sourceAddress.prefixLength, sourceAddress.broadcast,
					sourceAddress.ipVersion == LimeIPVersion.IPV6);
				if (address != null) networkInterface.addresses.push(address);
			}

			interfaces.push(networkInterface);
		}
		#end

		return interfaces;
	}

	// null for an address that AIR leaves out
	@:noCompletion private static function __createAddress(value:String, prefixLength:Int, broadcast:String, isIPv6:Bool):InterfaceAddress
	{
		// the first ten bits of a link-local address are those of fe80
		if (isIPv6 && ~/^fe[89ab][0-9a-f]:/i.match(value)) return null;

		var address = new InterfaceAddress();
		address.address = value;
		address.prefixLength = prefixLength;
		address.ipVersion = isIPv6 ? "IPv6" : "IPv4";

		if (!isIPv6 && !StringTools.startsWith(value, "127."))
		{
			// a network of one address has no other to broadcast to
			address.broadcast = broadcast != null ? broadcast : prefixLength == 32 ? value : "";
		}
		return address;
	}

	#if (lime >= "8.4.0")
	// Event Handlers
	@:noCompletion private function network_onChange():Void
	{
		dispatchEvent(new Event(Event.NETWORK_CHANGE));
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return LimeNetworkInterface.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private static function get_networkInfo():NetworkInfo
	{
		if (__networkInfo == null) __networkInfo = new NetworkInfo();
		return __networkInfo;
	}

	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		return DENIED;
	}
}
#else
#if air
typedef NetworkInfo = flash.net.NetworkInfo;
#end
#end

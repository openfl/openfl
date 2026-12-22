package openfl.net;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.Vector;

/**
	The NetworkInterface class describes a network interface of this device,
	such as a network card, or one that the system only has in software.

	The interfaces come from the `findInterfaces()` method of the NetworkInfo
	object.

	@see `openfl.net.InterfaceAddress`
	@see `openfl.net.NetworkInfo`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class NetworkInterface
{
	/**
		Whether the interface is active.
	**/
	public var active:Bool = false;

	/**
		The addresses of the interface.
	**/
	public var addresses:Vector<InterfaceAddress> = null;

	/**
		The name for people to read, such as `"Ethernet"`. Only Windows has one
		that is not the same as `name`.
	**/
	public var displayName:String = "";

	/**
		The hardware (MAC) address, such as `"00-1A-2B-3C-4D-5E"`. It is empty
		when the interface has none, or the system does not give it out.
	**/
	public var hardwareAddress:String = "";

	/**
		The size of the largest packet that the interface sends, in bytes, or
		-1 when it is not known.
	**/
	public var mtu:Int = -1;

	/**
		The name that the system knows the interface by.
	**/
	public var name:String = "";

	/**
		The interface that this one is part of, or `null`.

		OpenFL does not find out: it is always `null`, as it is in AIR on
		Windows.
	**/
	public var parent:NetworkInterface = null;

	/**
		The interfaces that are part of this one, or `null`.

		OpenFL does not find out: it is always `null`, as it is in AIR on
		Windows.
	**/
	public var subInterfaces:Vector<NetworkInterface> = null;

	/**
		Creates a NetworkInterface object. Those of this device come from the
		`findInterfaces()` method of the NetworkInfo object.
	**/
	public function new() {}
}
#else
#if air
typedef NetworkInterface = flash.net.NetworkInterface;
#end
#end

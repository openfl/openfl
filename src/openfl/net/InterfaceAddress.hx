package openfl.net;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The InterfaceAddress class holds an address of a network interface on this
	device.

	@see `openfl.net.NetworkInfo`
	@see `openfl.net.NetworkInterface`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class InterfaceAddress
{
	/**
		The Internet Protocol (IP) address, such as `"192.168.1.20"`.
	**/
	public var address:String = "";

	/**
		The broadcast address of the network that an IPv4 address is part of.
		It is empty for an IPv6 address, and for an address by which the device
		only reaches itself.
	**/
	public var broadcast:String = "";

	/**
		The version of the address: `"IPv4"` or `"IPv6"`, the values of the
		constants of the IPVersion class.
	**/
	public var ipVersion:String = "IPv4";

	/**
		The number of bits at the start of the address that name its network.
		It is 24 for a subnet mask of `255.255.255.0`.
	**/
	public var prefixLength:Int = -1;

	/**
		Creates an InterfaceAddress object. The addresses of this device come
		from the `addresses` property of a NetworkInterface object.
	**/
	public function new() {}
}
#else
#if air
typedef InterfaceAddress = flash.net.InterfaceAddress;
#end
#end

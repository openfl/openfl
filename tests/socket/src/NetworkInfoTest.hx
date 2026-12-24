package;

import openfl.Vector;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.net.InterfaceAddress;
import openfl.net.NetworkInfo;
import openfl.net.NetworkInterface;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives, on Windows.
**/
#if !flash
@:access(openfl.net.NetworkInfo)
#end
class NetworkInfoTest extends Test
{
	public function test_networkInfo()
	{
		Assert.notNull(NetworkInfo.networkInfo);
		Assert.equals(NetworkInfo.networkInfo, NetworkInfo.networkInfo);
		Assert.isTrue((NetworkInfo.networkInfo is EventDispatcher));
	}

	public function test_isSupported()
	{
		#if (flash || (lime_cffi && (lime >= "8.4.0")))
		Assert.isTrue(NetworkInfo.isSupported);
		#else
		// no AIR runs there: a browser does not list its interfaces
		Assert.isFalse(NetworkInfo.isSupported);
		Assert.equals(0, (NetworkInfo.networkInfo.findInterfaces().length : Int));
		#end
	}

	#if !flash
	// AIR 32 has it too, but Lime's declaration of the class does not
	public function test_permissionStatus()
	{
		Assert.equals("denied", (NetworkInfo.permissionStatus : String));
	}
	#end

	public function test_findInterfaces()
	{
		var interfaces = NetworkInfo.networkInfo.findInterfaces();
		Assert.isFalse(interfaces.fixed);
		if (!NetworkInfo.isSupported) return;

		var loopback:InterfaceAddress = null;
		for (networkInterface in interfaces)
		{
			Assert.isTrue(networkInterface.name.length > 0);
			Assert.isTrue(networkInterface.displayName.length > 0);
			Assert.isTrue(networkInterface.mtu == -1 || networkInterface.mtu > 0);
			Assert.isNull(networkInterface.parent);
			Assert.isNull(networkInterface.subInterfaces);
			Assert.isTrue(~/^(([0-9A-F]{2}-)+[0-9A-F]{2})?$/.match(networkInterface.hardwareAddress), networkInterface.hardwareAddress);
			Assert.isFalse(networkInterface.addresses.fixed);

			for (address in networkInterface.addresses)
			{
				var isIPv6 = address.address.indexOf(":") != -1;
				Assert.equals(isIPv6 ? "IPv6" : "IPv4", address.ipVersion);
				Assert.isTrue(address.prefixLength >= 0 && address.prefixLength <= (isIPv6 ? 128 : 32));
				Assert.notNull(address.broadcast);
				if (isIPv6) Assert.equals("", address.broadcast);
				Assert.isFalse(StringTools.startsWith(address.address.toLowerCase(), "fe80:"));

				if (address.address == "127.0.0.1")
				{
					loopback = address;
					Assert.isTrue(networkInterface.active);
					Assert.equals("", networkInterface.hardwareAddress);
				}
			}
		}

		Assert.notNull(loopback);
		Assert.equals(8, loopback.prefixLength);
		Assert.equals("", loopback.broadcast);
	}

	public function test_findInterfaces_again()
	{
		if (!NetworkInfo.isSupported)
		{
			Assert.pass();
			return;
		}

		var first = NetworkInfo.networkInfo.findInterfaces();
		var second = NetworkInfo.networkInfo.findInterfaces();
		Assert.isTrue(first.length > 0);
		Assert.isTrue(first[0] != second[0]);
	}

	public function test_new_interface()
	{
		var networkInterface = new NetworkInterface();
		Assert.equals("", networkInterface.name);
		Assert.equals("", networkInterface.displayName);
		Assert.equals("", networkInterface.hardwareAddress);
		Assert.equals(-1, networkInterface.mtu);
		Assert.isFalse(networkInterface.active);
		Assert.isNull(networkInterface.addresses);
		Assert.isNull(networkInterface.parent);
		Assert.isNull(networkInterface.subInterfaces);

		networkInterface.addresses = new Vector<InterfaceAddress>();
		networkInterface.parent = networkInterface;
		Assert.equals(0, (networkInterface.addresses.length : Int));
		Assert.equals(networkInterface, networkInterface.parent);
	}

	public function test_new_address()
	{
		var address = new InterfaceAddress();
		Assert.equals("", address.address);
		Assert.equals("", address.broadcast);
		Assert.equals("IPv4", address.ipVersion);
		Assert.equals(-1, address.prefixLength);

		address.ipVersion = "IPv6";
		Assert.equals("IPv6", address.ipVersion);
	}

	public function test_networkChange()
	{
		var events:Array<Event> = [];
		var listener = function(event:Event)
		{
			events.push(event);
		};
		NetworkInfo.networkInfo.addEventListener(Event.NETWORK_CHANGE, listener);
		NetworkInfo.networkInfo.dispatchEvent(new Event("networkChange"));
		Assert.equals(1, events.length);
		Assert.equals(NetworkInfo.networkInfo, events[0].target);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);

		#if (!flash && (lime >= "8.4.0"))
		// as Lime does it when the network changes
		lime.net.NetworkInterface.onChange.dispatch();
		Assert.equals(2, events.length);
		Assert.equals("networkChange", events[1].type);
		Assert.isFalse(events[1].bubbles);
		Assert.isFalse(events[1].cancelable);
		#end

		NetworkInfo.networkInfo.removeEventListener(Event.NETWORK_CHANGE, listener);
	}

	#if (!flash && (lime >= "8.4.0"))
	@:access(lime.app)
	public function test_networkChange_is_watched_once()
	{
		// Lime compares the interfaces once a second as soon as anything listens
		var listeners = lime.net.NetworkInterface.onChange.__listeners;
		var count = listeners.length;
		var networkInfo = new NetworkInfo();
		var events = 0;
		networkInfo.addEventListener("other", function(_) {});
		Assert.equals(count, listeners.length);
		networkInfo.addEventListener(Event.NETWORK_CHANGE, function(_) events++);
		Assert.equals(count + 1, listeners.length);
		networkInfo.addEventListener(Event.NETWORK_CHANGE, function(_) events++);
		networkInfo.addEventListener("other", function(_) {});
		Assert.equals(count + 1, listeners.length);
		lime.net.NetworkInterface.onChange.dispatch();
		Assert.equals(2, events);
		lime.net.NetworkInterface.onChange.remove(networkInfo.network_onChange);
	}

	public function test_hardwareAddress()
	{
		var hardwareAddresses = [for (source in lime.net.NetworkInterface.getInterfaces()) source.hardwareAddress == null ? "" : source.hardwareAddress];
		var found = [for (networkInterface in NetworkInfo.networkInfo.findInterfaces()) networkInterface.hardwareAddress];
		Assert.equals(hardwareAddresses.join(","), found.join(","));
	}
	#end

	#if (!flash && sys && (lime >= "8.4.0"))
	public function test_networkChange_of_NativeApplication()
	{
		var application = openfl.desktop.NativeApplication.nativeApplication;
		var events:Array<Event> = [];
		var listener = function(event:Event)
		{
			events.push(event);
		};
		application.addEventListener(Event.NETWORK_CHANGE, listener);
		application.addEventListener(Event.NETWORK_CHANGE, function(event:Event) {});
		lime.net.NetworkInterface.onChange.dispatch();
		Assert.equals(1, events.length);
		Assert.equals("networkChange", events[0].type);
		Assert.equals(application, events[0].target);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		application.removeEventListener(Event.NETWORK_CHANGE, listener);
	}
	#end

	#if !flash
	private function assertAddress(expected:String, value:String, prefixLength:Int, broadcast:String, isIPv6:Bool):Void
	{
		var address = NetworkInfo.__createAddress(value, prefixLength, broadcast, isIPv6);
		Assert.equals(expected, address == null ? null : [address.address, "" + address.prefixLength, address.broadcast, address.ipVersion].join(" "));
	}

	public function test_createAddress()
	{
		// what AIR gives for addresses that not every machine has
		assertAddress("192.168.1.20 24 192.168.1.255 IPv4", "192.168.1.20", 24, "192.168.1.255", false);
		assertAddress("100.64.1.2 32 100.64.1.2 IPv4", "100.64.1.2", 32, null, false);
		assertAddress("10.0.0.1 31  IPv4", "10.0.0.1", 31, null, false);
		assertAddress("127.0.0.1 8  IPv4", "127.0.0.1", 8, "127.255.255.255", false);
		assertAddress("127.0.0.2 32  IPv4", "127.0.0.2", 32, null, false);
		assertAddress("::1 128  IPv6", "::1", 128, null, true);
		assertAddress("2001:db8::49 128  IPv6", "2001:db8::49", 128, null, true);
	}

	public function test_createAddress_link_local()
	{
		assertAddress(null, "fe80::1", 64, null, true);
		assertAddress(null, "FE80::1", 64, null, true);
		assertAddress(null, "febf::1", 64, null, true);
		assertAddress("fe7f::1 64  IPv6", "fe7f::1", 64, null, true);
		assertAddress("fec0::1 64  IPv6", "fec0::1", 64, null, true);
		assertAddress("fe8::1 64  IPv6", "fe8::1", 64, null, true);
	}
	#end
}

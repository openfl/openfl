import openfl.errors.IllegalOperationError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Proxy;
import openfl.utils.QName;
import openfl.Lib;
import utest.Assert;
import utest.Test;

/**
	The errors, their ids and texts, and the bytes, are those of AIR 32.
**/
class ProxyTest extends Test
{
	private static function check(id:Int, method:String, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail(method + " did not throw", pos);
		}
		catch (e:IllegalOperationError)
		{
			Assert.equals(id, e.errorID, null, pos);
			Assert.equals("Error #" + id + ": The Proxy class does not implement " + method + ". It must be overridden by a subclass.", e.message, null, pos);
		}
	}

	#if (!flash || haxe4) // Haxe 3 calls these methods as if they were what the proxy stands for
	public function test_errors()
	{
		var proxy = new Proxy();
		check(2088, "getProperty", function() proxy.getProperty("a"));
		check(2088, "getProperty", function() proxy.getProperty(null));
		check(2089, "setProperty", function() proxy.setProperty("a", 1));
		check(2090, "callProperty", function() proxy.callProperty("a"));
		check(2090, "callProperty", function() proxy.callProperty("a", 1, 2));
		check(2091, "hasProperty", function() proxy.hasProperty("a"));
		check(2092, "deleteProperty", function() proxy.deleteProperty("a"));
		check(2093, "getDescendants", function() proxy.getDescendants("a"));
		check(2105, "nextNameIndex", function() proxy.nextNameIndex(0));
		check(2106, "nextName", function() proxy.nextName(1));
		check(2107, "nextValue", function() proxy.nextValue(1));
	}

	public function test_isAttribute()
	{
		var proxy = new Proxy();
		for (name in (["a", "@a", null, 5, new QName("u", "a")] : Array<Dynamic>))
		{
			Assert.isFalse(proxy.isAttribute(name));
		}
	}
	#end

	#if !flash
	@:access(openfl.utils.QName)
	public function test_isAttribute_of_compiler()
	{
		// what a compiler gives for proxy.@a
		var name = new QName("", "a");
		name.__isAttribute = true;
		Assert.isTrue(new Proxy().isAttribute(name));
	}

	// on Flash, Haxe does not override what is in the namespace flash_proxy

	public function test_override()
	{
		var proxy:Proxy = new ProxyListed(2);
		Assert.equals("get a", proxy.getProperty("a"));
		Assert.equals("call a 1,b", proxy.callProperty("a", 1, "b"));

		var listed = [];
		var index = proxy.nextNameIndex(0);
		while (index != 0)
		{
			listed.push(proxy.nextName(index) + "=" + proxy.nextValue(index));
			index = proxy.nextNameIndex(index);
		}
		Assert.equals("n1=v1,n2=v2", listed.join(","));
	}

	private static function toHex(encoding:ObjectEncoding, value:Dynamic):String
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = encoding;
		bytes.writeObject(value);
		var hex = "";
		for (i in 0...bytes.length)
		{
			hex += StringTools.hex(bytes[i], 2).toLowerCase();
		}
		return hex;
	}

	public function test_AMF()
	{
		Assert.equals("0a1b01076c6f670601056e3106057631056e320605763201", toHex(AMF3, new ProxyListed(2)));
		Assert.equals("0300036c6f6702000000026e31020002763100026e320200027632000009", toHex(AMF0, new ProxyListed(2)));
		// the third has an empty name, which AMF3 has no way to write
		Assert.equals("0a1b01076c6f670601056e3106057631056e320605763201", toHex(AMF3, new ProxyListed(3)));
		Assert.equals("0300036c6f6702000000026e31020002763100026e32020002763200000200027633000009", toHex(AMF0, new ProxyListed(3)));
		// the value of the fourth is a function
		Assert.equals(toHex(AMF0, new ProxyListed(3)), toHex(AMF0, new ProxyListed(4)));
		Assert.equals("0a1b01076c6f67060101", toHex(AMF3, new ProxyListed(0)));

		// one that lists none is written as an object of any other class is
		Assert.equals("0a1301036106" + "0378", toHex(AMF3, new ProxySealed()));
		Assert.equals("03000161020001" + "78000009", toHex(AMF0, new ProxySealed()));
	}

	public function test_AMF_error()
	{
		Assert.raises(function() toHex(AMF3, new ProxyThrows()), IllegalOperationError);
	}
	#end
}

#if !flash
private class ProxyListed extends Proxy
{
	public var log:String = "";

	private var _count:Int;

	public function new(count:Int)
	{
		super();
		_count = count;
	}

	override public function getProperty(name:Dynamic):Dynamic
	{
		return "get " + name;
	}

	#if (haxe_ver >= 4.2)
	override public function callProperty(name:Dynamic, ...restArgs:Dynamic):Dynamic
	{
		return "call " + name + " " + restArgs.toArray().join(",");
	}
	#else
	override public function callProperty(name:Dynamic, p1:Dynamic = null, p2:Dynamic = null, p3:Dynamic = null, p4:Dynamic = null, p5:Dynamic = null):Dynamic
	{
		return "call " + name + " " + p1 + "," + p2;
	}
	#end

	override public function nextNameIndex(index:Int):Int
	{
		return index < _count ? index + 1 : 0;
	}

	override public function nextName(index:Int):String
	{
		return index == 3 ? "" : "n" + index;
	}

	override public function nextValue(index:Int):Dynamic
	{
		return index == 4 ? function() {} : "v" + index;
	}
}

private class ProxySealed extends Proxy
{
	public var a:String = "x";
}

private class ProxyThrows extends Proxy
{
	override public function nextNameIndex(index:Int):Int
	{
		throw new IllegalOperationError("mine", 5);
	}
}
#end

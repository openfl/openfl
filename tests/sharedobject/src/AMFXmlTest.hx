package;

#if !flash
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

/**
	A project that does not use the classes of `openfl.xml` reads an Xml of
	Haxe's in their place. No test of this group may use them, which would
	compile them. With the classes, `XMLByteArrayTest` in the group `xml` tests
	this.
**/
class AMFXmlTest extends Test
{
	private function read(encoding:ObjectEncoding, hex:String):Dynamic
	{
		var bytes = new ByteArray();
		for (i in 0...Std.int(hex.length / 2))
		{
			bytes.writeByte(Std.parseInt("0x" + hex.substr(i * 2, 2)));
		}
		bytes.position = 0;
		bytes.objectEncoding = encoding;
		return bytes.readObject();
	}

	public function test_read():Void
	{
		Assert.isNull(Type.resolveClass("openfl.xml.XMLDocument"));
		Assert.isNull(Type.resolveClass("openfl.xml._internal.E4XNode"));

		for (value in [read(AMF3, "0b093c612f3e"), read(AMF3, "07093c612f3e"), read(AMF0, "0f000000043c612f3e")])
		{
			Assert.isTrue((value is Xml));
			Assert.equals("<a/>", Std.string(value));
		}
	}

	public function test_read_malformed():Void
	{
		// AIR has a TypeError for its class XML, and an Error for XMLDocument
		assertMalformed(AMF3, "0b073c613e", true);
		assertMalformed(AMF3, "07073c613e", false);
		assertMalformed(AMF3, "071d3c6120623d2231223eff3c2f6106", false);
		assertMalformed(AMF0, "0f000000033c613e", false);
	}

	private function assertMalformed(encoding:ObjectEncoding, hex:String, isTypeError:Bool):Void
	{
		try
		{
			read(encoding, hex);
			Assert.fail(hex);
		}
		catch (e:Error)
		{
			Assert.equals(1090, e.errorID);
			Assert.equals("Error #1090: XML parser failure: element is malformed.", e.message);
			Assert.equals(isTypeError, (e is TypeError));
		}
	}
}
#end

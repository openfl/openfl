package;

import openfl.errors.Error;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.xml.XML;
import openfl.xml.XMLDocument;
import openfl.xml.XMLList;
import utest.Assert;
import utest.Test;

/**
	What `ByteArray.writeObject()` and `readObject()` do with the classes for
	XML. The bytes, and what is read of them, are those of AIR 32.
**/
class XMLByteArrayTest extends Test
{
	private function write(encoding:ObjectEncoding, value:Dynamic):String
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = encoding;
		bytes.writeObject(value);
		var hex = new StringBuf();
		for (i in 0...(bytes.length : Int))
		{
			hex.add(StringTools.hex(bytes[i], 2).toLowerCase());
		}
		return hex.toString();
	}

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

	private function readErrorID(encoding:ObjectEncoding, hex:String):Int
	{
		try
		{
			read(encoding, hex);
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	public function test_XML():Void
	{
		var xml = new XML("<a b='1'><c>x</c><d/></a>");
		Assert.equals("03000009", write(AMF0, xml));
		Assert.equals("0b413c6120623d2231223e0a20203c633e783c2f633e0a20203c642f3e0a3c2f613e", write(AMF3, xml));
		Assert.equals("0b01", write(AMF3, new XML()));
		Assert.equals("0b1168692026616d703b", write(AMF3, new XML("hi & ")));
		var small = new XML("<a/>");
		Assert.equals("0905010b093c612f3e0b02", write(AMF3, ([small, small] : Array<Dynamic>)));

		var copy:XML = read(AMF3, "0b093c612f3e");
		Assert.equals("<a/>", copy.toXMLString());
		copy = read(AMF3, "0b1168692026616d703b");
		Assert.equals("hi &amp;", copy.toXMLString());
		Assert.equals(1085, readErrorID(AMF3, "0b073c613e"));
		Assert.equals(1088, readErrorID(AMF3, "0b113c612f3e3c622f3e"));
	}

	public function test_XMLList():Void
	{
		var list = new XMLList("<a/><b/>");
		Assert.equals("03000009", write(AMF0, list));
		Assert.equals("0a0301", write(AMF3, list));
	}

	public function test_XMLDocument():Void
	{
		var document = new XMLDocument("<a b='1'><c>x</c></a>");
		Assert.equals("0f000000153c6120623d2231223e3c633e783c2f633e3c2f613e", write(AMF0, document));
		Assert.equals("072b3c6120623d2231223e3c633e783c2f633e3c2f613e", write(AMF3, document));
		Assert.equals("0f000000023c3e", write(AMF0, new XMLDocument()));
		Assert.equals("07053c3e", write(AMF3, new XMLDocument()));
		var small = new XMLDocument("<a/>");
		Assert.equals("08000000020001300f000000053c61202f3e000131070001000009", write(AMF0, ([small, small] : Array<Dynamic>)));
		Assert.equals("090501070b3c61202f3e0702", write(AMF3, ([small, small] : Array<Dynamic>)));

		var copy:XMLDocument = read(AMF3, "070b3c61202f3e");
		Assert.equals("<a />", copy.toString());
		copy = read(AMF0, "0f000000053c61202f3e");
		Assert.equals("<a />", copy.toString());
		copy = read(AMF3, "0701");
		Assert.isFalse(copy.hasChildNodes());
		copy = read(AMF0, "0f00000000");
		Assert.isFalse(copy.hasChildNodes());
	}

	public function test_XMLDocument_malformed():Void
	{
		Assert.equals(1096, readErrorID(AMF3, "07073c613e"));
		Assert.equals(1096, readErrorID(AMF0, "0f000000033c613e"));
		#if !hl // whose strings lose the characters after a byte that is not UTF-8
		Assert.equals(1090, readErrorID(AMF3, "071d3c6120623d2231223eff3c2f6106"));
		#end
		// in an array too, the error is that of the whole value
		Assert.equals(1096, readErrorID(AMF3, "09050107073c613e0401"));
		// "<>", which is what a document without nodes is written as
		Assert.equals(1090, readErrorID(AMF3, "07053c3e"));
	}

	public function test_XMLDocument_escapes():Void
	{
		var document = new XMLDocument("<a b=\"&lt;&quot;\">&amp;&gt;</a>");
		var bytes = new ByteArray();
		bytes.objectEncoding = AMF3;
		bytes.writeObject(document);
		bytes.position = 0;
		var copy:XMLDocument = bytes.readObject();
		Assert.equals("<\"", copy.firstChild.attributes.b);
		Assert.equals("&>", copy.firstChild.firstChild.nodeValue);
	}
}

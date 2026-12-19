package;

#if !flash
import openfl.errors.TypeError;
import openfl.xml.XML;
import openfl.xml.XMLList;
import openfl.xml._internal.E4XList;
import openfl.xml._internal.E4XNode;
import utest.Assert;
import utest.Test;

// The operators and functions of ActionScript 3.0 that compiled code calls on
// XML and XMLList values. Every expected value is what AIR 32 (air-oracle)
// gives for the same ActionScript, compiled with ASC 2.0, with
// XML.prettyPrinting = false.
class XMLOperatorTest extends Test
{
	public function setup():Void
	{
		XML.setSettings(XML.defaultSettings());
		XML.prettyPrinting = false;
	}

	public function teardown():Void
	{
		XML.setSettings(XML.defaultSettings());
	}

	// XML() and XMLList()

	public function test_convert_ofXML_isTheSameObject():Void
	{
		// AIR 32: XML(x) === x is true, new XML(x) === x is false
		var x = new XML("<a/>");
		Assert.isTrue((XML.convert(x) : E4XNode) == (x : E4XNode));
		Assert.isFalse((new XML(x) : E4XNode) == (x : E4XNode));
	}

	public function test_convert_ofXMLListOfOne_isItsItem():Void
	{
		// AIR 32: XML(x.b) === x.b[0] is true for <a><b/></a>
		var x = new XML("<a><b/></a>");
		Assert.isTrue((XML.convert(x.child("b")) : E4XNode) == (x.child("b")[0] : E4XNode));
	}

	public function test_convert_ofOtherXMLList_throws():Void
	{
		// AIR 32: XML(x.b) of <a><b/><b/></a>, and XML(x.c) of <a><b/></a>, throw
		// "TypeError: Error #1088: The markup in the document following the root element must be well-formed."
		var lists = [new XML("<a><b/><b/></a>").child("b"), new XML("<a><b/></a>").child("c")];
		for (list in lists)
		{
			var error:TypeError = null;
			try
			{
				XML.convert(list);
			}
			catch (e:TypeError)
			{
				error = e;
			}
			Assert.notNull(error);
			if (error != null)
			{
				Assert.equals(1088, error.errorID);
				Assert.equals("Error #1088: The markup in the document following the root element must be well-formed.", error.message);
			}
		}
	}

	public function test_convert_ofOtherValues():Void
	{
		// AIR 32: XML(null) and XML(undefined) are an empty text node; XML(5) is the text 5,
		// XML(true) the text true; XML("<a><b/></a>").toXMLString() is <a><b/></a>
		var empty = XML.convert(null);
		Assert.equals("text", empty.nodeKind());
		Assert.equals("", empty.toXMLString());
		Assert.equals("5", XML.convert(5).toXMLString());
		Assert.equals("text", XML.convert(5).nodeKind());
		Assert.equals("true", XML.convert(true).toXMLString());
		Assert.equals("<a><b/></a>", XML.convert("<a><b/></a>").toXMLString());
	}

	public function test_convertList_ofXMLList_isTheSameObject():Void
	{
		// AIR 32: XMLList(l) === l is true, new XMLList(l) === l is false
		var list = new XML("<a><b/></a>").child("b");
		Assert.isTrue((XMLList.convert(list) : E4XList) == (list : E4XList));
		Assert.isFalse((new XMLList(list) : E4XList) == (list : E4XList));
	}

	public function test_convertList_ofXML_holdsIt():Void
	{
		// AIR 32: XMLList(x)[0] === x and new XMLList(x)[0] === x are true
		var x = new XML("<a><b/></a>");
		var list = XMLList.convert(x);
		Assert.equals(1, list.length());
		Assert.isTrue((list[0] : E4XNode) == (x : E4XNode));
	}

	public function test_convertList_ofOtherValues():Void
	{
		// AIR 32: XMLList(null) and XMLList(undefined) have no item; XMLList("<a/><b/>") has 2
		Assert.equals(0, XMLList.convert(null).length());
		Assert.equals(2, XMLList.convert("<a/><b/>").length());
	}

	// Numbers

	public function test_numbers_areWrittenAsActionScriptWritesThem():Void
	{
		// AIR 32: for each value, String(v), x.b = v, x.@c = v and new XML(v) give the same text;
		// Number.MAX_VALUE and 5e-324, which AIR 32 writes with 15 and 17 digits, are left out
		var values:Array<Float> = [0.1 + 0.2, 1e15, 1e21, 1e20, 123456789012345680000.0, 1.5, 1.0, -0.0, 0.000001, 0.0000001, 1 / 3, 100, 2147483648.0,
			4294967296.5, 123e-20, 0.1, 1.2345678901234567];
		var texts = ["0.30000000000000004", "1000000000000000", "1e+21", "100000000000000000000", "123456789012345680000", "1.5", "1", "0",
			"0.000001", "1e-7", "0.3333333333333333", "100", "2147483648", "4294967296.5", "1.23e-18", "0.1", "1.2345678901234567"];
		for (i in 0...values.length)
		{
			var x = new XML("<a/>");
			x.setProperty("b", values[i]);
			x.setProperty("c", values[i], true);
			Assert.equals(texts[i], x.child("b").toString());
			Assert.equals(texts[i], x.attribute("c").toString());
			Assert.equals(texts[i], new XML(values[i]).toString());
		}
	}

	public function test_numbers_inOtherConversions():Void
	{
		// AIR 32: x.appendChild(0.1 + 0.2); x.appendChild(1e20) on <a/> gives
		// <a>0.30000000000000004100000000000000000000</a>
		var x = new XML("<a/>");
		x.appendChild(0.1 + 0.2);
		x.appendChild(1e20);
		Assert.equals("<a>0.30000000000000004100000000000000000000</a>", x.toXMLString());

		// AIR 32: new XMLList(0.1 + 0.2) is 0.30000000000000004, XMLList(1e21) 1e+21
		Assert.equals("0.30000000000000004", new XMLList(0.1 + 0.2).toXMLString());
		Assert.equals("1e+21", XMLList.convert(1e21).toXMLString());

		// AIR 32: x.b[0] = 0.1 + 0.2; x.b[1] = 1e20 on <a><b/></a> gives
		// <a><b>0.30000000000000004</b><b>100000000000000000000</b></a>
		var y = new XML("<a><b/></a>");
		y.child("b")[0] = 0.1 + 0.2;
		y.child("b")[1] = 1e20;
		Assert.equals("<a><b>0.30000000000000004</b><b>100000000000000000000</b></a>", y.toXMLString());

		// AIR 32: x.replace("b", 0.1 + 0.2) and x.setChildren(0.1 + 0.2) on <a><b/></a> give
		// <a>0.30000000000000004</a>
		var z = new XML("<a><b/></a>");
		z.replace("b", 0.1 + 0.2);
		Assert.equals("<a>0.30000000000000004</a>", z.toXMLString());
		var w = new XML("<a><b/></a>");
		w.setChildren(0.1 + 0.2);
		Assert.equals("<a>0.30000000000000004</a>", w.toXMLString());

		// AIR 32: x.insertChildBefore(x.b[0], 1e20); x.prependChild(0.1 + 0.2) on <a><b/></a>
		// gives <a>0.30000000000000004100000000000000000000<b/></a>
		var v = new XML("<a><b/></a>");
		v.insertChildBefore(v.child("b")[0], 1e20);
		v.prependChild(0.1 + 0.2);
		Assert.equals("<a>0.30000000000000004100000000000000000000<b/></a>", v.toXMLString());

		// AIR 32: x.b = -5; x.@c = 1073741824; x.d = 2147483647 on <a/> gives
		// <a c="1073741824"><b>-5</b><d>2147483647</d></a>
		var u = new XML("<a/>");
		u.setProperty("b", -5);
		u.setProperty("c", 1073741824.0, true);
		u.setProperty("d", 2147483647);
		Assert.equals("<a c=\"1073741824\"><b>-5</b><d>2147483647</d></a>", u.toXMLString());
	}
}
#end

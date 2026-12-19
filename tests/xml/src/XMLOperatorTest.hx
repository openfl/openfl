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
}
#end

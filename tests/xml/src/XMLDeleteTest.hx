package;

import openfl.Lib;
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
import utest.Assert;
import utest.Test;

// What the `delete` operator does comes from ECMA-357 sections 9.1.1.3,
// 9.2.1.3 and 11.4.1, and everything here also runs on Flash.
@:build(openfl.utils._internal.DeleteMacro.build())
class XMLDeleteTest extends Test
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

	public function test_delete_byName():Void
	{
		var xml = new XML("<a id=\"1\"><b>1</b><c/><b>2</b></a>");
		Assert.isTrue(Lib.delete(xml, "c"));
		Assert.equals("<a id=\"1\"><b>1</b><b>2</b></a>", xml.toXMLString());
		Lib.delete(xml, "b");
		Assert.equals("<a id=\"1\"/>", xml.toXMLString());
		Assert.isTrue(Lib.delete(xml, "none"));
		Assert.equals("<a id=\"1\"/>", xml.toXMLString());
	}

	public function test_delete_byName_thatIsAlsoAMethod():Void
	{
		var xml = new XML("<a name=\"n\"><name>x</name><text>y</text><b/></a>");
		Lib.delete(xml, "name");
		Lib.delete(xml, "text");
		Assert.equals("<a name=\"n\"><b/></a>", xml.toXMLString());
	}

	public function test_delete_ofAttributesAndWildcards():Void
	{
		var xml = new XML("<a id=\"1\" kind=\"2\"><b>1</b><c/>text</a>");
		Lib.delete(xml, "c");
		Assert.equals("<a id=\"1\" kind=\"2\"><b>1</b>text</a>", xml.toXMLString());
		Lib.delete(xml, "@id");
		Assert.equals("<a kind=\"2\"><b>1</b>text</a>", xml.toXMLString());
		Lib.delete(xml, "*");
		Assert.equals("<a kind=\"2\"/>", xml.toXMLString());
		Lib.delete(xml, "@*");
		Assert.equals("<a/>", xml.toXMLString());
	}

	public function test_delete_byQName():Void
	{
		// the namespace of a QName counts here
		var xml = new XML("<a xmlns:p=\"http://p\"><b>1</b><p:b>2</p:b></a>");
		Lib.delete(xml, new QName("http://p", "b"));
		Assert.equals("<a xmlns:p=\"http://p\"><b>1</b></a>", xml.toXMLString());
	}

	public function test_delete_ofListItem():Void
	{
		var xml = new XML("<a id=\"1\" kind=\"2\"><b>1</b><c/><b>2</b></a>");
		var list:XMLList = xml.child("b");
		Lib.delete(list, 0);
		Assert.equals("<a id=\"1\" kind=\"2\"><c/><b>2</b></a>", xml.toXMLString());
		Assert.equals(1, list.length());
		Assert.equals("2", list.toString());

		var attributes:XMLList = xml.attributes();
		Lib.delete(attributes, 1);
		Assert.equals("<a id=\"1\"><c/><b>2</b></a>", xml.toXMLString());

		var children:XMLList = xml.children();
		Lib.delete(children, 5);
		Assert.equals(2, children.length());
		Lib.delete(children, 0);
		Assert.equals("<a id=\"1\"><b>2</b></a>", xml.toXMLString());
	}

	public function test_delete_throughList():Void
	{
		var xml = new XML("<a><b><c/><d/></b><b><c/></b><e><c/></e></a>");
		var list:XMLList = xml.child("b");
		Lib.delete(list, "c");
		Assert.equals("<a><b><d/></b><b/><e><c/></e></a>", xml.toXMLString());
	}

	public function test_delete_ofNodeInNewList():Void
	{
		var xml = new XML("<a><b><c/><d/></b></a>");
		var node:XML = xml.child("b").child("c")[0];
		var list = new XMLList(node);
		Lib.delete(list, 0);
		Assert.equals("<a><b><d/></b></a>", xml.toXMLString());
	}

	public function test_deleteMetadata():Void
	{
		var xml = new XML("<a id=\"1\"><b>1</b><c/><b>2</b><d/></a>");
		@delete xml.c;
		Assert.equals("<a id=\"1\"><b>1</b><b>2</b><d/></a>", xml.toXMLString());
		@delete xml["@id"];
		Assert.equals("<a><b>1</b><b>2</b><d/></a>", xml.toXMLString());

		var list:XMLList = xml.child("b");
		if (list.length() == 2) @delete list[0];
		Assert.equals("<a><b>2</b><d/></a>", xml.toXMLString());

		var remove = function():Void
		{
			@delete xml.d;
		};
		remove();
		Assert.equals("<a><b>2</b></a>", xml.toXMLString());

		xml = new XML("<a><name>x</name><b><c/></b><b><c/></b></a>");
		@delete xml.name;
		var child = "c";
		@delete xml.b[child];
		Assert.equals("<a><b/><b/></a>", xml.toXMLString());
	}
}

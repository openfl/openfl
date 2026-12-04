package;

import openfl.errors.TypeError;
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
import utest.Assert;
import utest.Test;

// Expectations come from ECMA-357 (E4X), second edition, and from the
// ActionScript 3.0 reference. Everything outside of `#if !flash` also builds
// for Flash Player, where it runs against the player's own XMLList class.
class XMLListTest extends Test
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

	// Constructor

	public function test_new_withoutValue():Void
	{
		var list = new XMLList();
		Assert.equals(0, list.length());
		Assert.equals("", list.toString());
		Assert.equals("", list.toXMLString());
		Assert.isNull(list[0]);
	}

	public function test_new_withEmptyString():Void
	{
		Assert.equals(0, new XMLList("").length());
	}

	public function test_new_withMarkup():Void
	{
		var list = new XMLList("<a>1</a><b/>text<c id=\"2\"/>");
		Assert.equals(4, list.length());
		Assert.equals("<a>1</a>", list[0].toXMLString());
		Assert.equals("<b/>", list[1].toXMLString());
		Assert.equals("text", list[2].nodeKind());
		Assert.equals("<c id=\"2\"/>", list[3].toXMLString());
		Assert.isNull(list[0].parent());
		Assert.isNull(list[4]);
	}

	public function test_new_withText():Void
	{
		var list = new XMLList("hello");
		Assert.equals(1, list.length());
		Assert.equals("text", list[0].nodeKind());
		Assert.equals("hello", list.toString());
	}

	public function test_new_withXML_holdsThatObject():Void
	{
		var xml = new XML("<a/>");
		var list = new XMLList(xml);
		Assert.equals(1, list.length());
		list[0].appendChild(new XML("<b/>"));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_new_withXMLList_holdsTheSameItems():Void
	{
		var xml = new XML("<a><b/><b/></a>");
		var list = new XMLList(xml.child("b"));
		Assert.equals(2, list.length());
		list[1].appendChild("x");
		Assert.equals("<a><b/><b>x</b></a>", xml.toXMLString());
	}

	public function test_new_withMalformedMarkup_throws():Void
	{
		Assert.raises(function():Void
		{
			new XMLList("<a><b></a>");
		}, TypeError);
	}

	// Reading

	public function test_arrayAccess():Void
	{
		var xml = new XML("<a><b>1</b><b>2</b><b>3</b></a>");
		var list = xml.child("b");
		Assert.equals("1", list[0].toString());
		Assert.equals("3", list[2].toString());
		Assert.isNull(list[3]);
		Assert.equals("a", list[1].parent().localName());
	}

	public function test_length():Void
	{
		var xml = new XML("<a><b/><b/><c/></a>");
		Assert.equals(2, xml.child("b").length());
		Assert.equals(1, xml.child("c").length());
		Assert.equals(0, xml.child("d").length());
		Assert.equals(3, xml.children().length());
	}

	public function test_attribute():Void
	{
		var xml = new XML("<a><b id=\"1\"/><b/><b id=\"3\" kind=\"x\"/></a>");
		var ids = xml.child("b").attribute("id");
		Assert.equals(2, ids.length());
		Assert.equals("1", ids[0].toString());
		Assert.equals("3", ids[1].toString());
		Assert.equals("13", ids.toString());
		Assert.equals("1\n3", ids.toXMLString());
		Assert.equals(0, xml.child("b").attribute("none").length());
	}

	public function test_attributes():Void
	{
		var xml = new XML("<a top=\"0\"><b id=\"1\"/><b/><b id=\"3\" kind=\"x\"/></a>");
		var attributes = xml.child("b").attributes();
		Assert.equals(3, attributes.length());
		Assert.equals("id", attributes[0].localName());
		Assert.equals("kind", attributes[2].localName());
	}

	public function test_child_byName():Void
	{
		var xml = new XML("<a><b><c>1</c><d/></b><b><c>2</c><c>3</c></b></a>");
		var list = xml.child("b").child("c");
		Assert.equals(3, list.length());
		Assert.equals("1", list[0].toString());
		Assert.equals("3", list[2].toString());
		Assert.equals(0, xml.child("b").child("none").length());
		Assert.equals(4, xml.child("b").child("*").length());
	}

	public function test_child_byIndex():Void
	{
		var xml = new XML("<a><b><c>1</c><d/></b><b><c>2</c></b></a>");
		var first = xml.child("b").child(0);
		Assert.equals(2, first.length());
		Assert.equals("<c>1</c>", first[0].toXMLString());
		Assert.equals("<c>2</c>", first[1].toXMLString());
		Assert.equals(1, xml.child("b").child(1).length());
	}

	public function test_children():Void
	{
		var xml = new XML("<a><b>one<c/></b><b><d/></b>text</a>");
		var children = xml.child("b").children();
		Assert.equals(3, children.length());
		Assert.equals("one", children[0].toString());
		Assert.equals("<d/>", children[2].toXMLString());
	}

	public function test_elements():Void
	{
		var xml = new XML("<a><b>one<c/></b><b><d/><c/></b></a>");
		Assert.equals(3, xml.child("b").elements().length());
		Assert.equals(2, xml.child("b").elements("c").length());
		Assert.equals(0, xml.child("b").elements("none").length());
	}

	public function test_text():Void
	{
		var xml = new XML("<a><b>one<c/>two</b><b>three</b></a>");
		var text = xml.child("b").text();
		Assert.equals(3, text.length());
		Assert.equals("onetwothree", text.toString());
		Assert.equals("one\ntwo\nthree", text.toXMLString());
	}

	public function test_comments():Void
	{
		XML.ignoreComments = false;
		var xml = new XML("<a><b><!--one--></b><b><!--two--><!--three--></b></a>");
		Assert.equals(3, xml.child("b").comments().length());
		Assert.equals("<!--two-->", xml.child("b").comments()[1].toXMLString());
	}

	public function test_processingInstructions():Void
	{
		XML.ignoreProcessingInstructions = false;
		var xml = new XML("<a><b><?one x?></b><b><?two y?><?one z?></b></a>");
		Assert.equals(3, xml.child("b").processingInstructions().length());
		Assert.equals(2, xml.child("b").processingInstructions("one").length());
	}

	public function test_descendants():Void
	{
		var xml = new XML("<a><b><c>1</c></b><b><d><c>2</c></d></b><c>3</c></a>");
		var list = xml.child("b").descendants("c");
		Assert.equals(2, list.length());
		Assert.equals("1", list[0].toString());
		Assert.equals("2", list[1].toString());
		// c, "1", d, c, "2"
		Assert.equals(5, xml.child("b").descendants().length());
	}

	public function test_contains():Void
	{
		var xml = new XML("<a><b>1</b><b>2</b></a>");
		var list = xml.child("b");
		Assert.isTrue(list.contains(new XML("<b>2</b>")));
		Assert.isFalse(list.contains(new XML("<b>3</b>")));
		Assert.isTrue(list.contains(list[0]));
	}

	public function test_copy():Void
	{
		var xml = new XML("<a><b>1</b><b>2</b></a>");
		var copy = xml.child("b").copy();
		Assert.equals(2, copy.length());
		Assert.isNull(copy[0].parent());
		copy[0].appendChild("more");
		Assert.equals("<b>1more</b>", copy[0].toXMLString());
		Assert.equals("<a><b>1</b><b>2</b></a>", xml.toXMLString());
	}

	public function test_hasSimpleContent_and_hasComplexContent():Void
	{
		var xml = new XML("<a id=\"1\" kind=\"x\"><b>1</b><b>2</b><c><d/></c>text</a>");
		// an empty list
		Assert.isTrue(xml.child("none").hasSimpleContent());
		Assert.isFalse(xml.child("none").hasComplexContent());
		// one item with simple content
		Assert.isTrue(xml.child("b").text().hasSimpleContent());
		Assert.isTrue(new XMLList("<b>1</b>").hasSimpleContent());
		Assert.isFalse(new XMLList("<b>1</b>").hasComplexContent());
		// one item with complex content
		Assert.isFalse(xml.child("c").hasSimpleContent());
		Assert.isTrue(xml.child("c").hasComplexContent());
		// several items, with elements among them
		Assert.isFalse(xml.child("b").hasSimpleContent());
		Assert.isTrue(xml.child("b").hasComplexContent());
		// several items, none of them an element
		Assert.isTrue(xml.attributes().hasSimpleContent());
		Assert.isFalse(xml.attributes().hasComplexContent());
	}

	public function test_parent():Void
	{
		var xml = new XML("<a><b><c/><c/></b><b><c/></b></a>");
		Assert.equals("a", xml.child("b").parent().localName());
		Assert.equals("b", xml.child("b")[0].child("c").parent().localName());
		// items of different parents
		Assert.isNull(xml.child("b").child("c").parent());
		Assert.isNull(xml.child("none").parent());
		Assert.isNull(new XMLList("<a/><b/>").parent());
	}

	public function test_toString_withSimpleContent():Void
	{
		var xml = new XML("<a><b>one</b><c>1</c><c>2</c></a>");
		Assert.equals("one", xml.child("b").toString());
		Assert.equals("12", xml.child("c").text().toString());
		Assert.equals("", xml.child("none").toString());
	}

	public function test_toString_withComplexContent():Void
	{
		var xml = new XML("<a><b>one</b><c>1</c><c>2</c><d><e/></d></a>");
		Assert.equals("<c>1</c>\n<c>2</c>", xml.child("c").toString());
		Assert.equals("<d><e/></d>", xml.child("d").toString());
	}

	public function test_toXMLString():Void
	{
		var xml = new XML("<a><b>one</b><c>1</c><c>2</c></a>");
		Assert.equals("<b>one</b>", xml.child("b").toXMLString());
		Assert.equals("<c>1</c>\n<c>2</c>", xml.child("c").toXMLString());
		Assert.equals("", xml.child("none").toXMLString());
	}

	public function test_toXMLString_withPrettyPrinting():Void
	{
		XML.prettyPrinting = true;
		var xml = new XML("<a><b><c/></b><b>2</b></a>");
		Assert.equals("<b>\n  <c/>\n</b>\n<b>2</b>", xml.child("b").toXMLString());
	}

	public function test_valueOf():Void
	{
		var list = new XMLList("<a/><b/>");
		Assert.equals(2, list.valueOf().length());
	}

	public function test_toJSON():Void
	{
		Assert.equals("XMLList", new XMLList("<a/><b/>").toJSON(""));
	}

	public function test_normalize():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.child("b")[0].appendChild("one");
		xml.child("b")[0].appendChild("two");
		var list = xml.child("b");
		Assert.equals(2, list.children().length());
		var result = list.normalize();
		Assert.equals(1, result.length());
		Assert.equals(1, list.children().length());
		Assert.equals("<a><b>onetwo</b></a>", xml.toXMLString());
	}

	// Equality

	public function test_equality():Void
	{
		var xml = new XML("<a><b>1</b><b>2</b><c>1</c><c>2</c><d>1</d></a>");
		Assert.isTrue(xml.child("b") == new XMLList("<b>1</b><b>2</b>"));
		Assert.isFalse(xml.child("b") != new XMLList("<b>1</b><b>2</b>"));
		Assert.isFalse(xml.child("b") == new XMLList("<b>1</b>"));
		Assert.isFalse(xml.child("b") == new XMLList("<b>1</b><b>3</b>"));
		Assert.isTrue(xml.child("b") != xml.child("d"));
		Assert.isTrue(new XMLList() == new XMLList());
	}

	public function test_equality_withNull():Void
	{
		var list = new XMLList("<a/>");
		var none:XMLList = null;
		Assert.isFalse(list == null);
		Assert.isTrue(list != null);
		Assert.isTrue(none == null);
		Assert.isFalse(none != null);
	}

	// Methods of the one item

	public function test_methodsOfOneItem():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><p:b id=\"1\">text</p:b><c/></a>");
		var list = xml.child(new QName("http://p", "b"));
		Assert.equals(1, list.length());
		Assert.equals("b", list.localName());
		Assert.equals("http://p::b", Std.string(list.name()));
		Assert.equals("http://p", list.namespace().uri);
		Assert.equals("http://p", list.namespace("p").uri);
		Assert.equals("element", list.nodeKind());
		Assert.equals(0, list.childIndex());
		Assert.equals(0, list.namespaceDeclarations().length);
		Assert.isTrue(list.inScopeNamespaces().length >= 1);
	}

	public function test_methodsOfOneItem_change():Void
	{
		var xml = new XML("<a><b><c/></b></a>");
		var list = xml.child("b");
		list.appendChild(new XML("<d/>"));
		list.prependChild(new XML("<e/>"));
		Assert.equals("<a><b><e/><c/><d/></b></a>", xml.toXMLString());

		list.insertChildAfter(list.child("c")[0], new XML("<f/>"));
		list.insertChildBefore(list.child("c")[0], new XML("<g/>"));
		Assert.equals("<a><b><e/><g/><c/><f/><d/></b></a>", xml.toXMLString());

		list.replace("c", new XML("<h/>"));
		Assert.equals("<a><b><e/><g/><h/><f/><d/></b></a>", xml.toXMLString());

		list.setChildren(new XML("<i/>"));
		Assert.equals("<a><b><i/></b></a>", xml.toXMLString());

		list.setLocalName("j");
		Assert.equals("<a><j><i/></j></a>", xml.toXMLString());

		list.setName("k");
		Assert.equals("<a><k><i/></k></a>", xml.toXMLString());

		list.addNamespace(new Namespace("p", "http://p"));
		Assert.equals("<a><k xmlns:p=\"http://p\"><i/></k></a>", xml.toXMLString());

		list.removeNamespace(new Namespace("p", "http://p"));
		Assert.equals("<a><k><i/></k></a>", xml.toXMLString());

		list.setNamespace(new Namespace("q", "http://q"));
		Assert.equals("<a><q:k xmlns:q=\"http://q\"><i/></q:k></a>", xml.toXMLString());
	}

	public function test_methodsOfOneItem_throwWithSeveralItems():Void
	{
		var list = new XMLList("<a/><b/>");
		Assert.raises(function():Void
		{
			list.name();
		}, TypeError);
		Assert.raises(function():Void
		{
			list.localName();
		}, TypeError);
		Assert.raises(function():Void
		{
			list.nodeKind();
		}, TypeError);
		Assert.raises(function():Void
		{
			list.childIndex();
		}, TypeError);
		Assert.raises(function():Void
		{
			list.appendChild(new XML("<c/>"));
		}, TypeError);
		Assert.raises(function():Void
		{
			list.setName("c");
		}, TypeError);
		Assert.raises(function():Void
		{
			list.namespace();
		}, TypeError);
	}

	public function test_methodsOfOneItem_throwWithEmptyList():Void
	{
		var list = new XMLList();
		Assert.raises(function():Void
		{
			list.name();
		}, TypeError);
		Assert.raises(function():Void
		{
			list.appendChild(new XML("<c/>"));
		}, TypeError);
	}

	// Changing

	public function test_arrayWrite_withXML_replacesTheItem():Void
	{
		var xml = new XML("<a><b>1</b><c/><b>2</b></a>");
		var list = xml.child("b");
		list[1] = new XML("<d/>");
		Assert.equals("<a><b>1</b><c/><d/></a>", xml.toXMLString());
		Assert.equals("<d/>", list[1].toXMLString());
		Assert.equals(2, list.length());
	}

	public function test_arrayWrite_pastTheEnd_appendsAfterTheLastItem():Void
	{
		var xml = new XML("<a><b>1</b><c/></a>");
		var list = xml.child("b");
		list[1] = new XML("<b>2</b>");
		Assert.equals("<a><b>1</b><b>2</b><c/></a>", xml.toXMLString());
		Assert.equals(2, list.length());
		Assert.equals(2, xml.child("b").length());
	}

	public function test_arrayWrite_withString_pastTheEndOfChildren():Void
	{
		// Flash Player names the new item after the element the list ends with
		var xml = new XML("<a><b/><c/></a>");
		var list = xml.children();
		#if flash
		untyped list[list.length()] = "one";
		#else
		list[list.length()] = "one";
		#end
		Assert.equals("<a><b/><c/><c>one</c></a>", xml.toXMLString());
		Assert.equals(3, list.length());

		xml = new XML("<a><b/>text</a>");
		list = xml.children();
		#if flash
		untyped list[list.length()] = "one";
		#else
		list[list.length()] = "one";
		#end
		Assert.equals("<a><b/>textone</a>", xml.toXMLString());
	}

	public function test_arrayWrite_withoutTarget():Void
	{
		var list = new XMLList("<a/><b/>");
		list[0] = new XML("<c/>");
		list[2] = new XML("<d/>");
		Assert.equals("<c/>\n<b/>\n<d/>", list.toXMLString());
	}

	#if !flash
	// What follows is not in Haxe's externs for Flash Player.

	public function test_iterator():Void
	{
		var xml = new XML("<a><b>1</b><b>2</b><b>3</b></a>");
		var seen = [];
		for (item in xml.child("b"))
		{
			seen.push(item.toString());
		}
		Assert.equals("1,2,3", seen.join(","));

		for (item in xml.child("none"))
		{
			Assert.fail("an empty list has no items");
		}
	}

	public function test_fieldAccess():Void
	{
		var xml = new XML("<a><b><c>1</c></b><b><c>2</c><d><c>3</c></d></b></a>");
		Assert.equals(2, xml.b.c.length());
		Assert.equals(1, xml.b.d.c.length());
		Assert.equals("3", xml.b.d.c.toString());
		Assert.equals(0, xml.b.none.length());
	}

	public function test_arrayWrite_withString_setsTheContent():Void
	{
		var xml = new XML("<a><b>1</b><b><c/></b></a>");
		var list = xml.child("b");
		list[0] = "one";
		list[1] = "two";
		Assert.equals("<a><b>one</b><b>two</b></a>", xml.toXMLString());
	}

	public function test_arrayWrite_withString_pastTheEnd_createsAnItem():Void
	{
		var xml = new XML("<a><b>1</b><c/></a>");
		var list = xml.child("b");
		list[1] = "two";
		Assert.equals("<a><b>1</b><b>two</b><c/></a>", xml.toXMLString());
	}

	public function test_arrayWrite_ofAttribute():Void
	{
		var xml = new XML("<a id=\"1\"/>");
		var list = xml.attribute("id");
		list[0] = "2";
		Assert.equals("<a id=\"2\"/>", xml.toXMLString());
	}

	public function test_arrayWrite_ofText():Void
	{
		var xml = new XML("<a>one<b/></a>");
		var list = xml.text();
		list[0] = "two";
		Assert.equals("<a>two<b/></a>", xml.toXMLString());
	}

	#if haxe4
	public function test_fieldWrite():Void
	{
		var xml = new XML("<a><b><c>1</c></b></a>");
		xml.b.c = "2";
		xml.b.d = "3";
		Assert.equals("<a><b><c>2</c><d>3</d></b></a>", xml.toXMLString());
	}

	public function test_fieldWrite_withSeveralItems_throws():Void
	{
		var xml = new XML("<a><b/><b/></a>");
		Assert.raises(function():Void
		{
			xml.b.c = "1";
		}, TypeError);
	}
	#end

	public function test_equality_withString():Void
	{
		var xml = new XML("<a id=\"7\"><b>text</b><c>1</c><c>2</c></a>");
		Assert.isTrue(xml.child("b") == "text");
		Assert.isTrue("text" == xml.child("b"));
		Assert.isFalse(xml.child("b") != "text");
		Assert.isTrue(xml.attribute("id") == "7");
		Assert.isFalse(xml.attribute("id") == "8");
		Assert.isFalse(xml.child("c") == "12");
		Assert.isFalse(xml.child("none") == "");
	}

	public function test_equality_withXML():Void
	{
		var xml = new XML("<a><b>1</b><c>1</c><c>2</c></a>");
		Assert.isTrue(xml.child("b") == new XML("<b>1</b>"));
		Assert.isTrue(new XML("<b>1</b>") == xml.child("b"));
		Assert.isFalse(xml.child("c") == new XML("<c>1</c>"));
	}

	public function test_hasOwnProperty():Void
	{
		var xml = new XML("<a><b id=\"1\"><c/></b><b><d/></b></a>");
		var list = xml.child("b");
		Assert.isTrue(list.hasOwnProperty("c"));
		Assert.isTrue(list.hasOwnProperty("d"));
		Assert.isFalse(list.hasOwnProperty("e"));
		Assert.isTrue(list.hasOwnProperty("@id"));
		Assert.isTrue(list.hasOwnProperty(1));
		Assert.isFalse(list.hasOwnProperty(2));
	}

	public function test_propertyIsEnumerable():Void
	{
		var list = new XMLList("<a/><b/>");
		Assert.isTrue(list.propertyIsEnumerable(0));
		Assert.isTrue(list.propertyIsEnumerable("1"));
		Assert.isFalse(list.propertyIsEnumerable(2));
		Assert.isFalse(list.propertyIsEnumerable("a"));
	}

	public function test_dynamicUse():Void
	{
		var value:Dynamic = new XML("<a><b>1</b><b>2</b></a>").child("b");
		Assert.equals("<b>1</b>\n<b>2</b>", Std.string(value));
		Assert.equals(2, value.length());
	}
	#end

	private static function qname(value:Dynamic):QName
	{
		return value;
	}
}

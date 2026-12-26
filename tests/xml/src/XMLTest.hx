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
// for Flash Player, where it runs against the player's own XML class.
class XMLTest extends Test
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
		var xml = new XML();
		Assert.equals("text", xml.nodeKind());
		Assert.equals("", xml.toString());
		Assert.equals("", xml.toXMLString());
		Assert.equals(1, xml.length());
		Assert.isNull(xml.name());
		Assert.isNull(xml.localName());
		Assert.isNull(xml.parent());
		Assert.equals(0, xml.children().length());
	}

	public function test_new_withEmptyString():Void
	{
		var xml = new XML("");
		Assert.equals("text", xml.nodeKind());
		Assert.equals("", xml.toXMLString());
	}

	public function test_new_withText():Void
	{
		var xml = new XML("hello");
		Assert.equals("text", xml.nodeKind());
		Assert.equals("hello", xml.toString());
		Assert.equals("hello", xml.toXMLString());
	}

	public function test_new_withNumber():Void
	{
		var xml = new XML(12);
		Assert.equals("text", xml.nodeKind());
		Assert.equals("12", xml.toString());
	}

	public function test_new_withElement():Void
	{
		var xml = new XML("<a/>");
		Assert.equals("element", xml.nodeKind());
		Assert.equals("a", xml.localName());
		Assert.equals("a", Std.string(xml.name()));
		Assert.equals("<a/>", xml.toXMLString());
		Assert.isNull(xml.parent());
	}

	public function test_new_withXML_copies():Void
	{
		var original = new XML("<a><b/></a>");
		var copy = new XML(original);
		copy.appendChild(new XML("<c/>"));
		Assert.equals("<a><b/></a>", original.toXMLString());
		Assert.equals("<a><b/><c/></a>", copy.toXMLString());
	}

	public function test_new_withXMLListOfOne():Void
	{
		var xml = new XML(new XMLList("<a><b/></a>"));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_new_withXMLListOfTwo_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML(new XMLList("<a/><b/>"));
		}, TypeError);
	}

	public function test_new_withTwoElements_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML("<a/><b/>");
		}, TypeError);
	}

	public function test_new_withUnclosedElement_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML("<a>");
		}, TypeError);
	}

	public function test_new_withMismatchedEndTag_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML("<a><b></a></b>");
		}, TypeError);
	}

	public function test_new_withUnterminatedAttribute_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML("<a b=\"1/>");
		}, TypeError);
	}

	public function test_new_withUnboundPrefix_throws():Void
	{
		Assert.raises(function():Void
		{
			new XML("<p:a/>");
		}, TypeError);
	}

	public function test_new_skipsXMLDeclarationAndDocType():Void
	{
		var xml = new XML("<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!DOCTYPE a [<!ENTITY x \"y\">]>\n<a>1</a>\n");
		Assert.equals("element", xml.nodeKind());
		Assert.equals("<a>1</a>", xml.toXMLString());
	}

	public function test_new_decodesEntities():Void
	{
		var xml = new XML("<a b=\"&lt;&quot;&#65;&#x42;&amp;\">&amp;&lt;&gt;&apos;&quot;&#65;&#x42;</a>");
		Assert.equals("<\"AB&", xml.attribute("b").toString());
		Assert.equals("&<>'\"AB", xml.toString());
	}

	public function test_new_decodesCharacterReferencesBeyondASCII():Void
	{
		var xml = new XML("<a b=\"&#233;\">&#233;&#xE9;&#x65E5;&#26412;</a>");
		Assert.equals("é", xml.attribute("b").toString());
		Assert.equals("éé日本", xml.toString());
		Assert.equals("<a b=\"é\">éé日本</a>", xml.toXMLString());
		Assert.equals("<a b=\"é\">éé日本</a>", new XML("<a b=\"é\">éé日本</a>").toXMLString());
	}

	public function test_new_keepsAttributeOrder():Void
	{
		var xml = new XML("<a z=\"1\" y=\"2\" x=\"3\" w=\"4\" v=\"5\"/>");
		Assert.equals("<a z=\"1\" y=\"2\" x=\"3\" w=\"4\" v=\"5\"/>", xml.toXMLString());
	}

	public function test_new_withSingleQuotedAttribute():Void
	{
		var xml = new XML("<a b='it is \"quoted\"'/>");
		Assert.equals("it is \"quoted\"", xml.attribute("b").toString());
		Assert.equals("<a b=\"it is &quot;quoted&quot;\"/>", xml.toXMLString());
	}

	public function test_new_withCDATA():Void
	{
		var xml = new XML("<a><![CDATA[<b> & ]]></a>");
		Assert.equals(1, xml.children().length());
		Assert.equals("text", xml.children()[0].nodeKind());
		Assert.equals("<b> & ", xml.toString());
		Assert.equals("<a><![CDATA[<b> & ]]></a>", xml.toXMLString());
	}

	// Settings

	public function test_defaultSettings():Void
	{
		var settings = XML.defaultSettings();
		Assert.isTrue(Reflect.field(settings, "ignoreComments"));
		Assert.isTrue(Reflect.field(settings, "ignoreProcessingInstructions"));
		Assert.isTrue(Reflect.field(settings, "ignoreWhitespace"));
		Assert.equals(2, Reflect.field(settings, "prettyIndent"));
		Assert.isTrue(Reflect.field(settings, "prettyPrinting"));
	}

	public function test_settings():Void
	{
		XML.ignoreComments = false;
		XML.prettyIndent = 7;
		var settings = XML.settings();
		Assert.isFalse(Reflect.field(settings, "ignoreComments"));
		Assert.isTrue(Reflect.field(settings, "ignoreWhitespace"));
		Assert.equals(7, Reflect.field(settings, "prettyIndent"));
		Assert.isFalse(Reflect.field(settings, "prettyPrinting"));
	}

	public function test_setSettings():Void
	{
		var settings = XML.settings();
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
		XML.ignoreWhitespace = false;
		XML.prettyIndent = 9;
		XML.prettyPrinting = true;
		XML.setSettings(settings);
		Assert.isTrue(XML.ignoreComments);
		Assert.isTrue(XML.ignoreProcessingInstructions);
		Assert.isTrue(XML.ignoreWhitespace);
		Assert.equals(2, XML.prettyIndent);
		Assert.isFalse(XML.prettyPrinting);
	}

	public function test_ignoreWhitespace():Void
	{
		var xml = new XML("<a>  <b> x </b>\n\t<c/>  </a>");
		Assert.equals(2, xml.children().length());
		Assert.equals("x", xml.child("b").toString());

		XML.ignoreWhitespace = false;
		xml = new XML("<a>  <b> x </b>\n\t<c/>  </a>");
		Assert.equals(5, xml.children().length());
		Assert.equals(" x ", xml.child("b").toString());
		Assert.equals("<a>  <b> x </b>\n\t<c/>  </a>", xml.toXMLString());
	}

	public function test_ignoreComments():Void
	{
		var xml = new XML("<a><!-- note --><b/></a>");
		Assert.equals(1, xml.children().length());
		Assert.equals(0, xml.comments().length());

		XML.ignoreComments = false;
		xml = new XML("<a><!-- note --><b/></a>");
		Assert.equals(2, xml.children().length());
		Assert.equals(1, xml.comments().length());
		Assert.equals("comment", xml.comments()[0].nodeKind());
		Assert.isNull(xml.comments()[0].name());
		Assert.equals("<!-- note -->", xml.comments()[0].toXMLString());
		Assert.equals("<a><!-- note --><b/></a>", xml.toXMLString());
	}

	public function test_ignoreProcessingInstructions():Void
	{
		var xml = new XML("<a><?job run fast?><b/></a>");
		Assert.equals(1, xml.children().length());
		Assert.equals(0, xml.processingInstructions().length());

		XML.ignoreProcessingInstructions = false;
		xml = new XML("<a><?job run fast?><?other x?><b/></a>");
		Assert.equals(3, xml.children().length());
		Assert.equals(2, xml.processingInstructions().length());
		Assert.equals(1, xml.processingInstructions("job").length());
		Assert.equals(0, xml.processingInstructions("none").length());
		Assert.equals("processing-instruction", xml.processingInstructions()[0].nodeKind());
		Assert.equals("job", xml.processingInstructions()[0].localName());
		Assert.equals("<?job run fast?>", xml.processingInstructions()[0].toXMLString());
		Assert.equals("<a><?job run fast?><?other x?><b/></a>", xml.toXMLString());
	}

	// toString and toXMLString

	public function test_toString_withSimpleContent():Void
	{
		Assert.equals("hello", new XML("<a>hello</a>").toString());
		Assert.equals("", new XML("<a/>").toString());
		Assert.equals("1 < 2", new XML("<a b=\"x\">1 &lt; 2</a>").toString());
	}

	public function test_toString_withComplexContent():Void
	{
		Assert.equals("<a><b>hello</b></a>", new XML("<a><b>hello</b></a>").toString());
		Assert.equals("<a>hello<b/></a>", new XML("<a>hello<b/></a>").toString());
	}

	public function test_toString_ofAttribute():Void
	{
		var xml = new XML("<a b=\"1 &lt; 2\"/>");
		Assert.equals("1 < 2", xml.attribute("b")[0].toString());
		Assert.equals("1 &lt; 2", xml.attribute("b")[0].toXMLString());
	}

	public function test_toString_leavesOutCommentsOfSimpleContent():Void
	{
		XML.ignoreComments = false;
		var xml = new XML("<a>x<!-- note -->y</a>");
		Assert.isTrue(xml.hasSimpleContent());
		Assert.equals("xy", xml.toString());
		Assert.equals("<a>x<!-- note -->y</a>", xml.toXMLString());
	}

	public function test_toXMLString_escapesText():Void
	{
		var xml = new XML("<a/>");
		xml.appendChild("1 < 2 & 3 > 2 \"quoted\" 'single'");
		Assert.equals("<a>1 &lt; 2 &amp; 3 &gt; 2 \"quoted\" 'single'</a>", xml.toXMLString());
	}

	public function test_toXMLString_escapesAttributes():Void
	{
		var xml = new XML("<a b=\"&lt;&gt;&amp;&quot;'&#10;&#13;&#9;\"/>");
		Assert.equals("<>&\"'\n\r\t", xml.attribute("b").toString());
		Assert.equals("<a b=\"&lt;>&amp;&quot;'&#xA;&#xD;&#x9;\"/>", xml.toXMLString());
	}

	public function test_toXMLString_withPrettyPrinting():Void
	{
		XML.prettyPrinting = true;
		var xml = new XML("<a><b>1</b><c><d/></c><e x=\"1\">two<f/></e></a>");
		Assert.equals("<a>\n  <b>1</b>\n  <c>\n    <d/>\n  </c>\n  <e x=\"1\">\n    two\n    <f/>\n  </e>\n</a>", xml.toXMLString());
		Assert.equals("<a>\n  <b>1</b>\n  <c>\n    <d/>\n  </c>\n  <e x=\"1\">\n    two\n    <f/>\n  </e>\n</a>", xml.toString());
	}

	public function test_toXMLString_withPrettyIndent():Void
	{
		XML.prettyPrinting = true;
		XML.prettyIndent = 4;
		var xml = new XML("<a><b><c/></b></a>");
		Assert.equals("<a>\n    <b>\n        <c/>\n    </b>\n</a>", xml.toXMLString());

		XML.prettyIndent = 0;
		Assert.equals("<a>\n<b>\n<c/>\n</b>\n</a>", xml.toXMLString());
	}

	public function test_toXMLString_withPrettyPrinting_trimsText():Void
	{
		XML.ignoreWhitespace = false;
		var xml = new XML("<a><b>  x  </b></a>");
		Assert.equals("<a><b>  x  </b></a>", xml.toXMLString());
		XML.prettyPrinting = true;
		Assert.equals("<a>\n  <b>x</b>\n</a>", xml.toXMLString());
	}

	// Reading

	public function test_child_byName():Void
	{
		var xml = new XML("<a><b>1</b><c>2</c><b>3</b></a>");
		var list = xml.child("b");
		Assert.equals(2, list.length());
		Assert.equals("<b>1</b>", list[0].toXMLString());
		Assert.equals("<b>3</b>", list[1].toXMLString());
		Assert.equals(0, xml.child("none").length());
		Assert.equals(3, xml.child("*").length());
	}

	public function test_child_byIndex():Void
	{
		var xml = new XML("<a><b>1</b>text<c>2</c></a>");
		Assert.equals("<b>1</b>", xml.child(0).toXMLString());
		Assert.equals("text", xml.child(1).toXMLString());
		Assert.equals("<c>2</c>", xml.child(2).toXMLString());
		Assert.equals(0, xml.child(3).length());
	}

	public function test_child_byQName():Void
	{
		// child() finds the elements in the namespace of a QName, and the ones in no namespace with them
		var xml = new XML("<a xmlns:p=\"http://p\"><b>1</b><p:b>2</p:b></a>");
		Assert.equals(1, xml.child("b").length());
		Assert.equals("1", xml.child("b").toString());
		var both = xml.child(new QName("http://p", "b"));
		Assert.equals(2, both.length());
		Assert.equals("b", Std.string(both[0].name()));
		Assert.equals("http://p::b", Std.string(both[1].name()));
		Assert.equals("1", xml.child(new QName(null, "b")).toString());
		Assert.equals("1", xml.child(new QName("http://other", "b")).toString());
		Assert.equals("1", xml.child(new QName("", "b")).toString());
		Assert.equals(2, xml.child(new QName("http://p", "*")).length());
		Assert.equals(2, xml.child(new QName(null, "*")).length());
	}

	public function test_elements_byQName():Void
	{
		// elements() compares the namespace of a QName
		var xml = new XML("<a xmlns:p=\"http://p\"><b>1</b><p:b>2</p:b><c/></a>");
		Assert.equals("2", xml.elements(new QName("http://p", "b")).toString());
		Assert.equals("1", xml.elements(new QName("", "b")).toString());
		Assert.equals(0, xml.elements(new QName(null, "b")).length());
		Assert.equals(0, xml.elements(new QName("http://other", "b")).length());
		Assert.equals(3, xml.elements(new QName("http://p", "*")).length());
		Assert.equals(3, xml.elements(new QName("", "*")).length());
		Assert.equals(3, xml.elements(new QName(null, "*")).length());
	}

	public function test_descendants_byQName():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><b>1</b><p:b>2</p:b><c><b>3</b><p:b>4</p:b></c></a>");
		Assert.equals(4, xml.descendants(new QName("http://p", "b")).length());
		Assert.equals(2, xml.descendants(new QName(null, "b")).length());
		Assert.equals(2, xml.descendants(new QName("http://other", "b")).length());
		Assert.equals(2, xml.descendants(new QName("", "b")).length());
		Assert.equals(9, xml.descendants(new QName("http://p", "*")).length());
		Assert.equals(9, xml.descendants(new QName(null, "*")).length());
	}

	public function test_processingInstructions_byQName():Void
	{
		XML.ignoreProcessingInstructions = false;
		var xml = new XML("<a><?one x?><?two y?></a>");
		Assert.equals(1, xml.processingInstructions(new QName("", "two")).length());
		Assert.equals(0, xml.processingInstructions(new QName("http://p", "two")).length());
	}

	public function test_child_withDefaultNamespace_needsQName():Void
	{
		var xml = new XML("<a xmlns=\"http://d\"><b>1</b></a>");
		Assert.equals(0, xml.child("b").length());
		Assert.equals(1, xml.child(new QName("http://d", "b")).length());
		Assert.equals("http://d", qname(xml.name()).uri);
		Assert.equals("http://d::a", Std.string(xml.name()));
	}

	public function test_fieldAccess():Void
	{
		var xml = new XML("<a><b>1</b><c>2</c><b>3</b></a>");
		Assert.equals(2, xml.b.length());
		Assert.equals("2", xml.c.toString());
		Assert.equals(0, xml.none.length());
		Assert.equals("3", xml.b[1].toString());
	}

	public function test_children():Void
	{
		var xml = new XML("<a>one<b/><c/>two</a>");
		var children = xml.children();
		Assert.equals(4, children.length());
		Assert.equals("text", children[0].nodeKind());
		Assert.equals("element", children[1].nodeKind());
		Assert.equals("two", children[3].toString());
		Assert.equals(0, new XML("<a/>").children().length());
		Assert.equals(0, new XML("text").children().length());
	}

	public function test_elements():Void
	{
		var xml = new XML("<a>one<b/><c/>two<b/></a>");
		Assert.equals(3, xml.elements().length());
		Assert.equals(3, xml.elements("*").length());
		Assert.equals(2, xml.elements("b").length());
		Assert.equals(0, xml.elements("none").length());
	}

	public function test_text():Void
	{
		var xml = new XML("<a>one<b>inner</b>two</a>");
		var text = xml.text();
		Assert.equals(2, text.length());
		Assert.equals("one", text[0].toString());
		Assert.equals("two", text[1].toString());
		Assert.equals("text", text[0].nodeKind());
	}

	public function test_attribute():Void
	{
		var xml = new XML("<a id=\"7\" kind=\"x\"><b id=\"8\"/></a>");
		var id = xml.attribute("id");
		Assert.equals(1, id.length());
		Assert.equals("7", id.toString());
		Assert.equals("attribute", id[0].nodeKind());
		Assert.equals("id", id[0].localName());
		Assert.equals("id", Std.string(id[0].name()));
		Assert.equals(0, xml.attribute("none").length());
		Assert.equals(2, xml.attribute("*").length());
	}

	public function test_attribute_withNamespace():Void
	{
		// attribute() finds the attributes in the namespace of a QName, and the ones in no namespace with them
		var xml = new XML("<a xmlns:p=\"http://p\" id=\"1\" p:id=\"2\"/>");
		Assert.equals("1", xml.attribute("id").toString());
		var both = xml.attribute(new QName("http://p", "id"));
		Assert.equals(2, both.length());
		Assert.equals("id", Std.string(both[0].name()));
		Assert.equals("http://p::id", Std.string(both[1].name()));
		Assert.equals("1", xml.attribute(new QName(null, "id")).toString());
		Assert.equals("1", xml.attribute(new QName("http://other", "id")).toString());
		Assert.equals(2, xml.attribute(new QName("http://p", "*")).length());
		Assert.equals(2, xml.attribute(new QName(null, "*")).length());
	}

	public function test_attribute_ignoresDefaultNamespace():Void
	{
		var xml = new XML("<a xmlns=\"http://d\" id=\"1\"/>");
		Assert.equals("1", xml.attribute("id").toString());
		Assert.equals("", qname(xml.attribute("id")[0].name()).uri);
	}

	public function test_attributes():Void
	{
		var xml = new XML("<a id=\"7\" kind=\"x\"><b other=\"8\"/></a>");
		var attributes = xml.attributes();
		Assert.equals(2, attributes.length());
		Assert.equals("id", attributes[0].localName());
		Assert.equals("7", attributes[0].toString());
		Assert.equals("kind", attributes[1].localName());
		Assert.equals("x", attributes[1].toString());
		Assert.equals(0, new XML("<a/>").attributes().length());
	}

	public function test_descendants():Void
	{
		var xml = new XML("<a><b>one<c><b>two</b></c></b><d/></a>");
		var named = xml.descendants("b");
		Assert.equals(2, named.length());
		Assert.equals("<b>one<c><b>two</b></c></b>", named[0].toXMLString());
		Assert.equals("<b>two</b>", named[1].toXMLString());

		// every node below, in document order: b, "one", c, b, "two", d
		var all = xml.descendants();
		Assert.equals(6, all.length());
		Assert.equals("one", all[1].toXMLString());
		Assert.equals("<d/>", all[5].toXMLString());
		Assert.equals(6, xml.descendants("*").length());
		Assert.equals(0, xml.descendants("a").length());
	}

	public function test_descendants_ofAttributes():Void
	{
		var xml = new XML("<a id=\"1\"><b id=\"2\"><c id=\"3\" other=\"x\"/></b></a>");
		var ids = xml.descendants("@id");
		Assert.equals(3, ids.length());
		Assert.equals("1", ids[0].toString());
		Assert.equals("3", ids[2].toString());
	}

	public function test_childIndex():Void
	{
		var xml = new XML("<a id=\"1\"><b/>text<c/></a>");
		Assert.equals(-1, xml.childIndex());
		Assert.equals(0, xml.child("b")[0].childIndex());
		Assert.equals(1, xml.text()[0].childIndex());
		Assert.equals(2, xml.child("c")[0].childIndex());
		Assert.equals(-1, xml.attribute("id")[0].childIndex());
	}

	public function test_parent():Void
	{
		var xml = new XML("<a id=\"1\"><b><c/></b></a>");
		Assert.isNull(xml.parent());
		Assert.equals("a", xml.child("b")[0].parent().localName());
		Assert.equals("b", xml.child("b").child("c")[0].parent().localName());
		Assert.equals("a", xml.attribute("id")[0].parent().localName());
	}

	public function test_name_and_localName():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><p:b p:c=\"1\"/>text</a>");
		var b = xml.child(new QName("http://p", "b"))[0];
		Assert.equals("b", b.localName());
		Assert.equals("http://p", qname(b.name()).uri);
		Assert.equals("b", qname(b.name()).localName);
		Assert.equals("http://p::b", Std.string(b.name()));
		Assert.equals("c", b.attributes()[0].localName());
		Assert.equals("http://p::c", Std.string(b.attributes()[0].name()));
		Assert.isNull(xml.text()[0].name());
		Assert.isNull(xml.text()[0].localName());
		Assert.equals("", qname(xml.name()).uri);
	}

	public function test_nodeKind():Void
	{
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
		var xml = new XML("<a id=\"1\">text<!-- c --><?pi x?><b/></a>");
		Assert.equals("element", xml.nodeKind());
		Assert.equals("attribute", xml.attributes()[0].nodeKind());
		Assert.equals("text", xml.children()[0].nodeKind());
		Assert.equals("comment", xml.children()[1].nodeKind());
		Assert.equals("processing-instruction", xml.children()[2].nodeKind());
		Assert.equals("element", xml.children()[3].nodeKind());
	}

	public function test_hasSimpleContent_and_hasComplexContent():Void
	{
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
		var xml = new XML("<a id=\"1\">text<!-- c --><?pi x?><b>inner</b><c/></a>");
		Assert.isFalse(xml.hasSimpleContent());
		Assert.isTrue(xml.hasComplexContent());

		Assert.isTrue(xml.attributes()[0].hasSimpleContent());
		Assert.isFalse(xml.attributes()[0].hasComplexContent());
		Assert.isTrue(xml.children()[0].hasSimpleContent());
		Assert.isFalse(xml.children()[0].hasComplexContent());
		Assert.isFalse(xml.children()[1].hasSimpleContent());
		Assert.isFalse(xml.children()[1].hasComplexContent());
		Assert.isFalse(xml.children()[2].hasSimpleContent());
		Assert.isFalse(xml.children()[2].hasComplexContent());
		Assert.isTrue(xml.children()[3].hasSimpleContent());
		Assert.isFalse(xml.children()[3].hasComplexContent());
		Assert.isTrue(xml.children()[4].hasSimpleContent());
		Assert.isFalse(xml.children()[4].hasComplexContent());
	}

	public function test_length():Void
	{
		Assert.equals(1, new XML("<a><b/><c/></a>").length());
		Assert.equals(1, new XML().length());
	}

	public function test_valueOf():Void
	{
		var xml = new XML("<a/>");
		xml.valueOf().appendChild(new XML("<b/>"));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_toJSON():Void
	{
		Assert.equals("XML", new XML("<a><b/></a>").toJSON(""));
	}

	public function test_copy():Void
	{
		var xml = new XML("<a id=\"1\"><b><c>text</c></b></a>");
		var b = xml.child("b")[0];
		var copy = b.copy();
		Assert.isNull(copy.parent());
		Assert.equals("<b><c>text</c></b>", copy.toXMLString());

		copy.appendChild(new XML("<d/>"));
		copy.child("c")[0].appendChild("more");
		Assert.equals("<a id=\"1\"><b><c>text</c></b></a>", xml.toXMLString());
		Assert.equals("<b><c>textmore</c><d/></b>", copy.toXMLString());
	}

	public function test_contains():Void
	{
		var xml = new XML("<a><b>1</b></a>");
		Assert.isTrue(xml.contains(new XML("<a><b>1</b></a>")));
		Assert.isFalse(xml.contains(new XML("<a><b>2</b></a>")));
		Assert.isFalse(xml.contains(new XML("<b>1</b>")));
	}

	// Equality

	public function test_equality_isByContent():Void
	{
		Assert.isTrue(new XML("<a id=\"1\"><b>x</b></a>") == new XML("<a id=\"1\"><b>x</b></a>"));
		Assert.isFalse(new XML("<a id=\"1\"><b>x</b></a>") != new XML("<a id=\"1\"><b>x</b></a>"));
		Assert.isFalse(new XML("<a id=\"1\"><b>x</b></a>") == new XML("<a id=\"2\"><b>x</b></a>"));
		Assert.isFalse(new XML("<a><b>x</b></a>") == new XML("<a><b>y</b></a>"));
		Assert.isFalse(new XML("<a><b/></a>") == new XML("<a><b/><b/></a>"));
		Assert.isFalse(new XML("<a><b/></a>") == new XML("<c><b/></c>"));
		Assert.isTrue(new XML("<a><b/></a>") != new XML("<c><b/></c>"));
	}

	public function test_equality_ignoresAttributeOrder():Void
	{
		Assert.isTrue(new XML("<a x=\"1\" y=\"2\"><b/></a>") == new XML("<a y=\"2\" x=\"1\"><b/></a>"));
	}

	public function test_equality_comparesNamespaces():Void
	{
		Assert.isTrue(new XML("<p:a xmlns:p=\"http://p\"><p:b/></p:a>") == new XML("<q:a xmlns:q=\"http://p\"><q:b/></q:a>"));
		Assert.isFalse(new XML("<p:a xmlns:p=\"http://p\"><b/></p:a>") == new XML("<p:a xmlns:p=\"http://q\"><b/></p:a>"));
	}

	public function test_equality_ofSimpleContent_isByText():Void
	{
		var xml = new XML("<a id=\"x\"><b>x</b><c>x</c><d>y</d></a>");
		// an attribute or a text node against anything with simple content
		Assert.isTrue(xml.attribute("id")[0] == xml.child("b")[0]);
		Assert.isTrue(xml.child("b")[0] == xml.attribute("id")[0]);
		Assert.isTrue(xml.attribute("id")[0] == xml.child("b").text()[0]);
		Assert.isTrue(xml.child("c").text()[0] == xml.child("b")[0]);
		Assert.isFalse(xml.attribute("id")[0] == xml.child("d")[0]);
		// two elements are compared as elements, names included
		Assert.isFalse(xml.child("b")[0] == xml.child("c")[0]);
	}

	public function test_equality_withNull():Void
	{
		var xml = new XML("<a/>");
		var none:XML = null;
		Assert.isFalse(xml == null);
		Assert.isTrue(xml != null);
		Assert.isTrue(none == null);
		Assert.isFalse(none != null);
	}

	// Namespaces

	public function test_namespace():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" xmlns=\"http://d\"><p:b p:c=\"1\" d=\"2\"/></a>");
		Assert.equals("http://d", xml.namespace().uri);
		Assert.equals("", xml.namespace().prefix);

		var b = xml.child(new QName("http://p", "b"))[0];
		Assert.equals("http://p", b.namespace().uri);
		Assert.equals("p", b.namespace().prefix);
		Assert.equals("http://p", b.attributes()[0].namespace().uri);
		Assert.equals("p", b.attributes()[0].namespace().prefix);
		Assert.equals("", b.attributes()[1].namespace().uri);
	}

	public function test_namespace_withPrefix():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" xmlns=\"http://d\"><b xmlns:q=\"http://q\"/></a>");
		var b = xml.children()[0];
		Assert.equals("http://p", xml.namespace("p").uri);
		Assert.equals("http://d", xml.namespace("").uri);
		Assert.isNull(xml.namespace("q"));
		Assert.equals("http://p", b.namespace("p").uri);
		Assert.equals("http://q", b.namespace("q").uri);
		Assert.isNull(b.namespace("none"));
	}

	public function test_namespaceDeclarations():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" xmlns:q=\"http://q\" xmlns=\"http://d\"><b xmlns:r=\"http://r\"/><c/></a>");
		var declarations:Array<Namespace> = cast xml.namespaceDeclarations();
		Assert.equals(3, declarations.length);
		Assert.equals("p", declarations[0].prefix);
		Assert.equals("http://p", declarations[0].uri);
		Assert.equals("q", declarations[1].prefix);
		Assert.equals("", declarations[2].prefix);
		Assert.equals("http://d", declarations[2].uri);

		declarations = cast xml.children()[0].namespaceDeclarations();
		Assert.equals(1, declarations.length);
		Assert.equals("r", declarations[0].prefix);
		Assert.equals(0, xml.children()[1].namespaceDeclarations().length);
		Assert.equals(0, new XML("<a/>").namespaceDeclarations().length);
		Assert.equals(0, new XML("text").namespaceDeclarations().length);
	}

	public function test_inScopeNamespaces():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" xmlns=\"http://d\"><b xmlns:q=\"http://q\" xmlns:p=\"http://p2\"/></a>");
		Assert.equals("http://d,http://p", sortedURIs(cast xml.inScopeNamespaces()));
		Assert.equals("http://d,http://p2,http://q", sortedURIs(cast xml.children()[0].inScopeNamespaces()));
	}

	public function test_toXMLString_keepsNamespaces():Void
	{
		var source = "<a xmlns=\"http://d\" xmlns:p=\"http://p\"><p:b p:c=\"1\"/><d><e/></d></a>";
		Assert.equals(source, new XML(source).toXMLString());
	}

	public function test_toXMLString_doesNotWriteAnEmptyDefaultNamespace():Void
	{
		// an element in no namespace is written without xmlns="", as Flash Player writes it
		var xml = new XML("<a xmlns=\"http://d\"><e xmlns=\"\"/><f/></a>");
		Assert.equals("", qname(xml.children()[0].name()).uri);
		Assert.equals("http://d", qname(xml.children()[1].name()).uri);
		Assert.equals(0, xml.children()[0].namespaceDeclarations().length);
		Assert.equals("<a xmlns=\"http://d\"><e/><f/></a>", xml.toXMLString());
		Assert.equals("<e/>", xml.children()[0].toXMLString());

		// xmlns="" still hides the default namespace from what it encloses
		xml = new XML("<a><b xmlns=\"http://d\"><c xmlns=\"\"><d xmlns=\"http://d\"/></c></b></a>");
		Assert.equals("<a><b xmlns=\"http://d\"><c><d xmlns=\"http://d\"/></c></b></a>", xml.toXMLString());

		// a child in no namespace, added under a default namespace
		xml = new XML("<a xmlns=\"http://d\"><b/></a>");
		xml.appendChild(new XML("<c><d/></c>"));
		Assert.equals("", qname(xml.children()[1].name()).uri);
		Assert.equals("<a xmlns=\"http://d\"><b/><c><d/></c></a>", xml.toXMLString());
		Assert.equals("<c xmlns=\"http://d\"><d/></c>", xml.children()[1].toXMLString());
	}

	public function test_toXMLString_writesAttributesBeforeNamespaces():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" id=\"1\"><p:b/></a>");
		Assert.equals("<a id=\"1\" xmlns:p=\"http://p\"><p:b/></a>", xml.toXMLString());
	}

	public function test_toXMLString_ofChild_declaresNamespacesInScope():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><p:b><p:c/></p:b></a>");
		var b = xml.children()[0];
		Assert.equals("<p:b xmlns:p=\"http://p\"><p:c/></p:b>", b.toXMLString());
		Assert.equals("<p:c xmlns:p=\"http://p\"/>", b.children()[0].toXMLString());
	}

	public function test_addNamespace():Void
	{
		var xml = new XML("<a><b/></a>");
		var result = xml.addNamespace(new Namespace("p", "http://p"));
		Assert.equals("<a xmlns:p=\"http://p\"><b/></a>", result.toXMLString());
		Assert.equals("<a xmlns:p=\"http://p\"><b/></a>", xml.toXMLString());
		Assert.equals(1, xml.namespaceDeclarations().length);
		Assert.equals("http://p", xml.namespace("p").uri);

		// the same declaration again changes nothing
		xml.addNamespace(new Namespace("p", "http://p"));
		Assert.equals("<a xmlns:p=\"http://p\"><b/></a>", xml.toXMLString());
	}

	public function test_removeNamespace():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\" xmlns:q=\"http://q\"><p:b/></a>");
		xml.removeNamespace(new Namespace("q", "http://q"));
		Assert.equals("<a xmlns:p=\"http://p\"><p:b/></a>", xml.toXMLString());
	}

	public function test_removeNamespace_ofOwnName():Void
	{
		// the namespace object that is in scope stays while the name uses it
		var xml = new XML("<p:a xmlns:p=\"http://p\"><b/></p:a>");
		xml.removeNamespace(xml.namespace());
		Assert.equals(1, xml.namespaceDeclarations().length);
		Assert.equals("<p:a xmlns:p=\"http://p\"><b/></p:a>", xml.toXMLString());

		// an equal namespace is removed, and the name takes the default namespace when it is written
		xml = new XML("<p:a xmlns:p=\"http://p\"><b/></p:a>");
		xml.removeNamespace(new Namespace("p", "http://p"));
		Assert.equals(0, xml.namespaceDeclarations().length);
		Assert.equals("http://p", qname(xml.name()).uri);
		Assert.equals("<a xmlns=\"http://p\"><b/></a>", xml.toXMLString());

		xml = new XML("<p:a xmlns:p=\"http://p\"><b/></p:a>");
		xml.removeNamespace(new Namespace("http://p"));
		Assert.equals("<a xmlns=\"http://p\"><b/></a>", xml.toXMLString());
	}

	public function test_removeNamespace_withAnotherPrefix_doesNothing():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><d/></a>");
		xml.removeNamespace(new Namespace("zzz", "http://p"));
		Assert.equals(1, xml.namespaceDeclarations().length);
		Assert.equals("<a xmlns:p=\"http://p\"><d/></a>", xml.toXMLString());
	}

	public function test_removeNamespace_usedBelow():Void
	{
		// the names below keep their namespace and lose the prefix
		var xml = new XML("<a xmlns:p=\"http://p\"><p:b/><c p:x=\"1\"/><d/></a>");
		xml.removeNamespace(new Namespace("p", "http://p"));
		Assert.equals(0, xml.namespaceDeclarations().length);
		Assert.equals("http://p", qname(xml.children()[0].name()).uri);
		Assert.equals("<a><b xmlns=\"http://p\"/><c x=\"1\" xmlns=\"http://p\"/><d/></a>", xml.toXMLString());
	}

	public function test_setNamespace():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.setNamespace(new Namespace("p", "http://p"));
		Assert.equals("http://p", qname(xml.name()).uri);
		Assert.equals("a", xml.localName());
		Assert.equals("p", xml.namespace().prefix);
		Assert.equals("<p:a xmlns:p=\"http://p\"><b/></p:a>", xml.toXMLString());
	}

	public function test_setNamespace_ofAttribute():Void
	{
		var xml = new XML("<a id=\"1\"/>");
		xml.attributes()[0].setNamespace(new Namespace("p", "http://p"));
		Assert.equals("http://p::id", Std.string(xml.attributes()[0].name()));
		Assert.equals("<a p:id=\"1\" xmlns:p=\"http://p\"/>", xml.toXMLString());
		Assert.equals(0, xml.attribute("id").length());
		Assert.equals(1, xml.attribute(new QName("http://p", "id")).length());
	}

	public function test_setLocalName():Void
	{
		var xml = new XML("<p:a xmlns:p=\"http://p\" id=\"1\"><b/></p:a>");
		xml.setLocalName("z");
		Assert.equals("<p:z id=\"1\" xmlns:p=\"http://p\"><b/></p:z>", xml.toXMLString());
		xml.attributes()[0].setLocalName("key");
		Assert.equals("<p:z key=\"1\" xmlns:p=\"http://p\"><b/></p:z>", xml.toXMLString());
		Assert.equals("1", xml.attribute("key").toString());
	}

	public function test_setName():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.setName("z");
		Assert.equals("<z><b/></z>", xml.toXMLString());
		xml.children()[0].setName(new QName("", "y"));
		Assert.equals("<z><y/></z>", xml.toXMLString());
		Assert.equals(1, xml.child("y").length());
	}

	public function test_setName_withNamespace():Void
	{
		var xml = new XML("<a xmlns:p=\"http://p\"><b/></a>");
		xml.children()[0].setName(new QName("http://p", "c"));
		Assert.equals("http://p::c", Std.string(xml.children()[0].name()));
		Assert.equals("<a xmlns:p=\"http://p\"><p:c/></a>", xml.toXMLString());
	}

	public function test_toXMLString_afterNamespaceChanges():Void
	{
		// a name that leaves the default namespace its element declares
		var xml = new XML("<a xmlns=\"http://d\"><b/></a>");
		xml.setName("z");
		Assert.equals("", qname(xml.name()).uri);
		Assert.equals("<z xmlns=\"http://d\"><b/></z>", xml.toXMLString());

		// a namespace without a prefix becomes the default namespace
		xml = new XML("<a><b/></a>");
		xml.setNamespace(new Namespace("http://x"));
		Assert.equals("<a xmlns=\"http://x\"><b/></a>", xml.toXMLString());

		// and gets a generated prefix when there is a default namespace already
		xml = new XML("<a id=\"1\" kind=\"2\"><b/><c id=\"3\"/></a>");
		xml.setNamespace(new Namespace("http://x"));
		xml.attributes()[0].setNamespace(new Namespace("http://y"));
		xml.attributes()[1].setNamespace(new Namespace("http://z"));
		xml.child("c")[0].attributes()[0].setNamespace(new Namespace("http://y"));
		Assert.equals("<a aaa:id=\"1\" aab:kind=\"2\" xmlns=\"http://x\" xmlns:aaa=\"http://y\" xmlns:aab=\"http://z\"><b/><c aaa:id=\"3\"/></a>",
			xml.toXMLString());

		xml = new XML("<a xmlns=\"http://d\"><b/></a>");
		xml.children()[0].setNamespace(new Namespace("http://e"));
		Assert.equals("<a xmlns=\"http://d\"><aaa:b xmlns:aaa=\"http://e\"/></a>", xml.toXMLString());

		// an attribute in the default namespace is written without a prefix
		xml = new XML("<a xmlns=\"http://d\" id=\"1\"><b/></a>");
		xml.attributes()[0].setNamespace(new Namespace("http://d"));
		Assert.equals("<a id=\"1\" xmlns=\"http://d\"><b/></a>", xml.toXMLString());

		// a prefix that the parent binds to another namespace
		xml = new XML("<p:a xmlns:p=\"http://p\"><p:b/></p:a>");
		xml.children()[0].setNamespace(new Namespace("p", "http://other"));
		assertReadsBackEqual(xml);

		// a child that moved under another default namespace
		xml = new XML("<a xmlns=\"http://d\"><b/></a>");
		xml.appendChild(new XML("<c><d xmlns=\"http://e\"/></c>"));
		Assert.equals("", qname(xml.children()[1].name()).uri);
		Assert.equals("<a xmlns=\"http://d\"><b/><c><d xmlns=\"http://e\"/></c></a>", xml.toXMLString());
	}

	public function test_toXMLString_readsBackEqual():Void
	{
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
		XML.ignoreWhitespace = false;
		var xml = new XML("<a xmlns=\"http://d\" xmlns:p=\"http://p\" id=\"1 &lt; 2 &amp; &quot;3&quot;\">\n\t<!-- note -->\n\t<p:b p:c=\"x\"> one &amp; two </p:b>"
			+ "<?job run?><c><![CDATA[<raw> & ]]></c>\n</a>");
		assertReadsBackEqual(xml);
		XML.prettyPrinting = true;
		Assert.equals("<a id=\"1 &lt; 2 &amp; &quot;3&quot;\" xmlns=\"http://d\" xmlns:p=\"http://p\">", xml.toXMLString().split("\n")[0]);
	}

	// Changing

	public function test_appendChild():Void
	{
		var xml = new XML("<a><b/></a>");
		var result = xml.appendChild(new XML("<c>1</c>"));
		Assert.equals("<a><b/><c>1</c></a>", xml.toXMLString());
		Assert.equals("<a><b/><c>1</c></a>", result.toXMLString());
		Assert.equals(1, xml.child("c")[0].childIndex());
		Assert.equals("a", xml.child("c")[0].parent().localName());
	}

	public function test_appendChild_doesNotCopy():Void
	{
		var xml = new XML("<a/>");
		var child = new XML("<b/>");
		xml.appendChild(child);
		child.appendChild(new XML("<c/>"));
		Assert.equals("<a><b><c/></b></a>", xml.toXMLString());
		Assert.equals("a", child.parent().localName());
	}

	public function test_appendChild_withString():Void
	{
		var xml = new XML("<a/>");
		xml.appendChild("hello");
		Assert.equals("<a>hello</a>", xml.toXMLString());
		Assert.equals("text", xml.children()[0].nodeKind());

		// after a text node, a comment or a processing instruction it is a text node too
		Assert.equals(2, new XML("<a>text</a>").appendChild("one").children().length());
		Assert.equals("<a><b/>textone</a>", new XML("<a><b/>text</a>").appendChild("one").toXMLString());
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
		Assert.equals("text", new XML("<a><b/><!--c--></a>").appendChild("one").children()[2].nodeKind());
		Assert.equals("text", new XML("<a><b/><?pi x?></a>").appendChild("one").children()[2].nodeKind());
	}

	public function test_appendChild_withString_afterAnElement():Void
	{
		// Flash Player puts the string in a new element with the name of the last child
		Assert.equals("<a><b/><b>one</b></a>", new XML("<a><b/></a>").appendChild("one").toXMLString());
		Assert.equals("<a><b>x</b><c/><c>one</c></a>", new XML("<a><b>x</b><c/></a>").appendChild("one").toXMLString());
		Assert.equals("<a xmlns:p=\"http://p\"><b/><p:b id=\"1\"><c/></p:b><p:b>one</p:b></a>",
			new XML("<a xmlns:p=\"http://p\"><b/><p:b id=\"1\"><c/></p:b></a>").appendChild("one").toXMLString());
		Assert.equals("<a><b/><b>5</b><b>true</b></a>", new XML("<a><b/></a>").appendChild(5).appendChild(true).toXMLString());
		Assert.equals("<a><b/><b>&lt;c/&gt;</b></a>", new XML("<a><b/></a>").appendChild("<c/>").toXMLString());
		Assert.equals("<b></b>", new XML("<a><b/></a>").appendChild("").children()[1].toXMLString());
		Assert.equals("<b>one</b>", new XML("<a><b/></a>").appendChild(new XMLList("one")).children()[1].toXMLString());

		// a text node stays a text node
		var xml = new XML("<a><b/></a>").appendChild(new XML("one"));
		Assert.equals("text", xml.children()[1].nodeKind());
		Assert.equals("<a><b/>one</a>", xml.toXMLString());
	}

	public function test_prependChild_and_insertChild_withString_addText():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		xml.prependChild("one");
		xml.insertChildAfter(xml.children()[1], "two");
		xml.insertChildBefore(xml.children()[3], "three");
		Assert.equals("<a>one<b/>twothree<c/></a>", xml.toXMLString());
		Assert.equals(5, xml.children().length());
	}

	public function test_appendChild_withMarkupString_isText():Void
	{
		var xml = new XML("<a/>");
		xml.appendChild("<b/>");
		Assert.equals("<a>&lt;b/&gt;</a>", xml.toXMLString());
		Assert.equals(0, xml.child("b").length());
	}

	public function test_appendChild_withXMLList():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.appendChild(new XMLList("<c/><d/>"));
		Assert.equals("<a><b/><c/><d/></a>", xml.toXMLString());
	}

	public function test_appendChild_withAncestor_throws():Void
	{
		var xml = new XML("<a><b/></a>");
		Assert.raises(function():Void
		{
			xml.child("b")[0].appendChild(xml);
		}, TypeError);
		Assert.raises(function():Void
		{
			xml.appendChild(xml);
		}, TypeError);
	}

	public function test_appendChild_onText_doesNothing():Void
	{
		var xml = new XML("text");
		xml.appendChild(new XML("<b/>"));
		Assert.equals("text", xml.toXMLString());
	}

	public function test_prependChild():Void
	{
		var xml = new XML("<a><b/></a>");
		var result = xml.prependChild(new XML("<c/>"));
		Assert.equals("<a><c/><b/></a>", xml.toXMLString());
		Assert.equals("<a><c/><b/></a>", result.toXMLString());
		xml.prependChild("text");
		Assert.equals("<a>text<c/><b/></a>", xml.toXMLString());
		xml.prependChild(new XMLList("<d/><e/>"));
		Assert.equals("<a><d/><e/>text<c/><b/></a>", xml.toXMLString());
	}

	public function test_insertChildAfter():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		var result:XML = xml.insertChildAfter(xml.child("b")[0], new XML("<d/>"));
		Assert.equals("<a><b/><d/><c/></a>", xml.toXMLString());
		Assert.equals("<a><b/><d/><c/></a>", result.toXMLString());

		xml.insertChildAfter(null, new XML("<e/>"));
		Assert.equals("<a><e/><b/><d/><c/></a>", xml.toXMLString());

		xml.insertChildAfter(xml.child("c")[0], new XMLList("<f/><g/>"));
		Assert.equals("<a><e/><b/><d/><c/><f/><g/></a>", xml.toXMLString());
	}

	public function test_insertChildAfter_withUnknownChild():Void
	{
		var xml = new XML("<a><b/></a>");
		Assert.isNull(xml.insertChildAfter(new XML("<b/>"), new XML("<c/>")));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_insertChildBefore():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		var result:XML = xml.insertChildBefore(xml.child("c")[0], new XML("<d/>"));
		Assert.equals("<a><b/><d/><c/></a>", xml.toXMLString());
		Assert.equals("<a><b/><d/><c/></a>", result.toXMLString());

		xml.insertChildBefore(null, new XML("<e/>"));
		Assert.equals("<a><b/><d/><c/><e/></a>", xml.toXMLString());
	}

	public function test_insertChildBefore_withUnknownChild():Void
	{
		var xml = new XML("<a><b/></a>");
		Assert.isNull(xml.insertChildBefore(new XML("<b/>"), new XML("<c/>")));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_replace_byName():Void
	{
		var xml = new XML("<a><b>1</b><c/><b>2</b></a>");
		var result = xml.replace("b", new XML("<d/>"));
		Assert.equals("<a><d/><c/></a>", xml.toXMLString());
		Assert.equals("<a><d/><c/></a>", result.toXMLString());
	}

	public function test_replace_byIndex():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		xml.replace(1, new XML("<d/>"));
		Assert.equals("<a><b/><d/></a>", xml.toXMLString());
		xml.replace(0, "text");
		Assert.equals("<a>text<d/></a>", xml.toXMLString());
	}

	public function test_replace_withXMLList():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		xml.replace("b", new XMLList("<d/><e/>"));
		Assert.equals("<a><d/><e/><c/></a>", xml.toXMLString());
	}

	public function test_replace_withEmptyXMLList_removes():Void
	{
		var xml = new XML("<a><b/><c/><b/></a>");
		xml.replace("b", new XMLList());
		Assert.equals("<a><c/></a>", xml.toXMLString());
	}

	public function test_replace_copiesTheValue():Void
	{
		var xml = new XML("<a><b/></a>");
		var value = new XML("<c/>");
		xml.replace("b", value);
		value.appendChild(new XML("<d/>"));
		Assert.equals("<a><c/></a>", xml.toXMLString());
	}

	public function test_replace_withoutMatch():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.replace("none", new XML("<c/>"));
		Assert.equals("<a><b/></a>", xml.toXMLString());
	}

	public function test_setChildren():Void
	{
		var xml = new XML("<a><b/><c/></a>");
		var result = xml.setChildren(new XML("<d/>"));
		Assert.equals("<a><d/></a>", xml.toXMLString());
		Assert.equals("<a><d/></a>", result.toXMLString());

		xml.setChildren(new XMLList("<e/><f/>"));
		Assert.equals("<a><e/><f/></a>", xml.toXMLString());

		xml.setChildren("text");
		Assert.equals("<a>text</a>", xml.toXMLString());
	}

	public function test_name_ofAttribute():Void
	{
		// The name() of an attribute names the attribute, wherever it is used
		var xml = new XML("<foo bar=\"1\"><bar>2</bar><c bar=\"3\"/></foo>");
		var name:QName = cast xml.attribute("bar").name();
		Assert.equals("bar", Std.string(name));
		Assert.equals("bar", name.localName);
		Assert.equals("1", xml.child(name).toXMLString());
		Assert.equals("1", xml.child(new QName(name)).toXMLString());
		Assert.equals("<bar>2</bar>", xml.child(new QName("", name)).toXMLString());
		Assert.equals("<bar>2</bar>", xml.child(new QName(name.uri, name.localName)).toXMLString());
		Assert.equals("1", xml.attribute(name).toXMLString());
		Assert.equals("1\n3", xml.descendants(name).toXMLString());
		Assert.equals(0, xml.elements(name).length());
		Assert.equals("3", xml.child("c").child(name).toXMLString());
		Assert.equals("<bar>2</bar>", xml.child(xml.child("bar").name()).toXMLString());

		// replace() leaves attributes alone, and the elements of the same name
		xml.replace(name, "new");
		xml.replace("@bar", "new");
		Assert.equals("<foo bar=\"1\"><bar>2</bar><c bar=\"3\"/></foo>", xml.toXMLString());
		xml.setName(name);
		Assert.equals("<bar bar=\"1\"><bar>2</bar><c bar=\"3\"/></bar>", xml.toXMLString());
	}

	public function test_normalize():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.appendChild(new XML("one"));
		xml.appendChild(new XML("two"));
		var b = xml.child("b")[0];
		b.appendChild("");
		b.appendChild("three");
		b.appendChild("four");
		Assert.equals(3, xml.children().length());
		Assert.equals(3, b.children().length());

		var result = xml.normalize();
		Assert.equals(2, xml.children().length());
		Assert.equals("onetwo", xml.children()[1].toString());
		Assert.equals(1, b.children().length());
		Assert.equals("<a><b>threefour</b>onetwo</a>", result.toXMLString());
	}

	#if !flash
	// What follows is not in Haxe's externs for Flash Player.

	public function test_fieldAccess_ofXMLList():Void
	{
		var xml = new XML("<a><b><c>1</c></b><b><c>2</c><c>3</c></b></a>");
		Assert.equals(3, xml.b.c.length());
		Assert.equals("3", xml.b.c[2].toString());
		Assert.equals(0, xml.b.none.c.length());
	}

	#if haxe4
	public function test_fieldWrite_setsText():Void
	{
		var xml = new XML("<a><b>1</b><c/><b>2</b></a>");
		xml.b = "new";
		Assert.equals("<a><b>new</b><c/></a>", xml.toXMLString());
	}

	public function test_fieldWrite_createsElement():Void
	{
		var xml = new XML("<a><b/></a>");
		xml.c = "new";
		xml.d = 12;
		Assert.equals("<a><b/><c>new</c><d>12</d></a>", xml.toXMLString());
	}

	public function test_fieldWrite_withXML_replaces():Void
	{
		var xml = new XML("<a><b>1</b><c/></a>");
		var value = new XML("<d>2</d>");
		xml.b = value;
		Assert.equals("<a><d>2</d><c/></a>", xml.toXMLString());

		// the value is copied
		value.appendChild("more");
		Assert.equals("<a><d>2</d><c/></a>", xml.toXMLString());
	}

	public function test_fieldWrite_withXMLList():Void
	{
		var xml = new XML("<a><b>1</b><c/></a>");
		xml.b = new XMLList("<d/><e/>");
		Assert.equals("<a><d/><e/><c/></a>", xml.toXMLString());
	}

	public function test_fieldWrite_throughEmptyList_createsThePath():Void
	{
		var xml = new XML("<a/>");
		xml.b.c.d = "deep";
		Assert.equals("<a><b><c><d>deep</d></c></b></a>", xml.toXMLString());
	}
	#end

	public function test_equality_withString():Void
	{
		var xml = new XML("<a id=\"7\"><b>text</b><c><d/></c></a>");
		Assert.isTrue(xml.child("b")[0] == "text");
		Assert.isTrue("text" == xml.child("b")[0]);
		Assert.isFalse(xml.child("b")[0] != "text");
		Assert.isFalse(xml.child("b")[0] == "other");
		Assert.isTrue(xml.attribute("id")[0] == "7");
		Assert.isFalse(xml.child("c")[0] == "");
	}

	public function test_hasOwnProperty():Void
	{
		var xml = new XML("<a id=\"7\"><b>text</b></a>");
		Assert.isTrue(xml.hasOwnProperty("b"));
		Assert.isFalse(xml.hasOwnProperty("c"));
		Assert.isTrue(xml.hasOwnProperty("@id"));
		Assert.isFalse(xml.hasOwnProperty("@none"));
		Assert.isTrue(xml.hasOwnProperty(0));
		Assert.isFalse(xml.hasOwnProperty(1));
	}

	public function test_propertyIsEnumerable():Void
	{
		var xml = new XML("<a><b/></a>");
		Assert.isTrue(xml.propertyIsEnumerable(0));
		Assert.isTrue(xml.propertyIsEnumerable("0"));
		Assert.isFalse(xml.propertyIsEnumerable(1));
		Assert.isFalse(xml.propertyIsEnumerable("b"));
	}

	public function test_dynamicUse():Void
	{
		var value:Dynamic = new XML("<a>text</a>");
		Assert.equals("text", Std.string(value));
		Assert.equals("<a>text</a>", value.toXMLString());
	}
	#end

	private static function sortedURIs(namespaces:Array<Namespace>):String
	{
		var uris:Array<String> = [];
		for (ns in namespaces)
		{
			var uri:String = ns.uri;
			if (uri != "") uris.push(uri);
		}
		uris.sort(function(a:String, b:String):Int
		{
			return a < b ? -1 : (a > b ? 1 : 0);
		});
		return uris.join(",");
	}

	private static function qname(value:Dynamic):QName
	{
		return value;
	}

	private static function assertReadsBackEqual(xml:XML, ?pos:haxe.PosInfos):Void
	{
		var markup = xml.toXMLString();
		var readBack:XML = null;
		try
		{
			readBack = new XML(markup);
		}
		catch (error:Dynamic)
		{
			Assert.fail("cannot read back " + markup + ": " + Std.string(error), pos);
			return;
		}
		Assert.isTrue(readBack == xml, markup + " reads back as " + readBack.toXMLString(), pos);
	}
}

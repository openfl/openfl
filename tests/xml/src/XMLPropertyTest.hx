package;

#if !flash
import openfl.errors.TypeError;
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
import openfl.xml._internal.E4XList;
import openfl.xml._internal.E4XNode;
import openfl.xml._internal.IE4XObject;
import utest.Assert;
import utest.Test;

// The property access that compiled ActionScript 3.0 code calls for the E4X
// syntax: getProperty(), setProperty(), deleteProperty() and
// getDescendants(). Every expected value is what AIR 32 gives for the same
// ActionScript, compiled with ASC 2.0, with XML.prettyPrinting = false.
class XMLPropertyTest extends Test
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

	// The run-time classes

	public function test_runtimeClasses():Void
	{
		// AIR 32 gives "xml" for typeof of an XML, a list and an empty list
		var xml:Dynamic = new XML("<a><b>1</b></a>");
		var list:Dynamic = (xml : XML).child("b");
		var empty:Dynamic = (xml : XML).child("c");
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (xml, E4XNode));
		Assert.isFalse(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (xml, E4XList));
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (list, E4XList));
		Assert.isFalse(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (list, E4XNode));
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (xml, IE4XObject));
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (list, IE4XObject));
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (empty, IE4XObject));
		Assert.isFalse(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end ("<a/>", IE4XObject));
	}

	public function test_nameOfAttribute():Void
	{
		var xml = new XML("<foo bar=\"1\" xmlns:p=\"u\" p:bar=\"q\"><bar>2</bar><p:bar>3</p:bar></foo>");
		var object:IE4XObject = cast xml;
		var name = xml.attribute("bar").name();
		var qualified = xml.attributes()[1].name();
		Assert.equals("u::bar", qualified.toString());
		Assert.equals("1", Std.string(object.getProperty(name)));
		Assert.equals("q", Std.string(object.getProperty(qualified)));

		object.setProperty(name, "new");
		object.setProperty(qualified, 5);
		Assert.equals("<foo bar=\"new\" p:bar=\"5\" xmlns:p=\"u\"><bar>2</bar><p:bar>3</p:bar></foo>", xml.toXMLString());
		Assert.isTrue(object.deleteProperty(name));
		Assert.equals("<foo p:bar=\"5\" xmlns:p=\"u\"><bar>2</bar><p:bar>3</p:bar></foo>", xml.toXMLString());
		object.setProperty(name, "again");
		Assert.equals("<foo p:bar=\"5\" bar=\"again\" xmlns:p=\"u\"><bar>2</bar><p:bar>3</p:bar></foo>", xml.toXMLString());

		Assert.isTrue((cast xml : E4XNode).hasOwnProperty(name));
		Assert.isFalse((cast new XML("<r><bar/></r>") : E4XNode).hasOwnProperty(name));
		Assert.isTrue((cast new XML("<r bar=\"\"/>") : E4XNode).hasOwnProperty(name));
		Assert.isFalse((cast new XML("<r bar=\"\"/>") : E4XNode).hasOwnProperty(xml.child("bar").name()));

		// the in operator takes the text of the name, so that it finds elements
		Assert.isTrue((cast new XML("<r><bar/></r>") : IE4XObject).hasProperty(name));
		Assert.isFalse((cast new XML("<r bar=\"\"/>") : IE4XObject).hasProperty(name));
		Assert.isTrue(new openfl.utils.Proxy().isAttribute(name));
		Assert.isFalse(new openfl.utils.Proxy().isAttribute(xml.child("bar").name()));
	}

	public function test_untypedAccess():Void
	{
		// AIR 32: var v:* = x; v[0] === x, typeof v[1], v.b, v["b"], v.@c.length(), v.*.length()
		// gives true undefined 1 1 0 1
		var x = new XML("<a><b>1</b></a>");
		var value:Dynamic = x;
		var object:IE4XObject = value;
		Assert.isTrue(object.getProperty(0) == (x : E4XNode));
		Assert.isNull(object.getProperty(1));
		Assert.equals("1", Std.string(object.getProperty("b")));
		Assert.equals(0, (object.getProperty("c", true) : XMLList).length());
		Assert.equals(1, (object.getProperty("*") : XMLList).length());
	}

	// [[Get]]

	public function test_getProperty_index_ofXML():Void
	{
		// AIR 32: x[0] === x and x["0"] === x are true; typeof x[1] and x["1"] are "undefined"
		var x = new XML("<a><b/></a>");
		Assert.isTrue(x.getProperty(0) == (x : E4XNode));
		Assert.isTrue(x.getProperty("0") == (x : E4XNode));
		// AIR 32: x[n] === x with n:Number = 0.0
		Assert.isTrue(x.getProperty(0.0) == (x : E4XNode));
		Assert.isNull(x.getProperty(1));
		Assert.isNull(x.getProperty("1"));

		// AIR 32: x[0] === x for a text node, and x.b of it is empty
		var text = new XML("t");
		Assert.isTrue(text.getProperty(0) == (text : E4XNode));
		Assert.equals(0, (text.getProperty("b") : XMLList).length());
	}

	public function test_getProperty_notAnIndex():Void
	{
		// AIR 32: typeof x[1.5] and x[-1] are "xml", and their text is empty
		var x = new XML("<a><b/></a>");
		var fraction:XMLList = x.getProperty(1.5);
		var negative:XMLList = x.getProperty(-1);
		Assert.equals(0, fraction.length());
		Assert.equals(0, negative.length());
	}

	public function test_getProperty_index_ofXMLList():Void
	{
		// AIR 32: typeof x.b[1] is "undefined", x.b["0"] === x.b[0] is true
		var x = new XML("<a><b/></a>");
		var list:XMLList = x.child("b");
		Assert.isTrue(list.getProperty("0") == (list[0] : E4XNode));
		Assert.isTrue(list.getProperty(0) == (list[0] : E4XNode));
		Assert.isNull(list.getProperty(1));
	}

	public function test_getProperty_byName():Void
	{
		// AIR 32: x.* of <a>t<b/><!--c--></a> has 2 items
		var x = new XML("<a>t<b/><!--c--></a>");
		Assert.equals(2, (x.getProperty("*") : XMLList).length());

		// AIR 32: y.b.toXMLString() of <a><b>1</b><c/><b>2</b></a> is the two lines <b>1</b> and <b>2</b>
		var y = new XML("<a><b>1</b><c/><b>2</b></a>");
		Assert.equals("<b>1</b>\n<b>2</b>", (y.getProperty("b") : XMLList).toXMLString());
	}

	public function test_getProperty_byQName_isStrict():Void
	{
		// AIR 32, <a xmlns:p="P"><b/><p:b/></a>: x.p::b has 1 item, <p:b xmlns:p="P"/>;
		// x[new QName(p, "b")] 1; x[new QName("", "b")] 1; x[new QName(null, "b")] 2;
		// x.*::b 2; x.p::* of the same with a text node 1; x.child(new QName(p, "b")) 2
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\"><b/><p:b/></a>");
		var strict:XMLList = x.getProperty(new QName(p, "b"));
		Assert.equals(1, strict.length());
		Assert.equals("<p:b xmlns:p=\"P\"/>", strict.toXMLString());
		Assert.equals(1, (x.getProperty(new QName("", "b")) : XMLList).length());
		Assert.equals(2, (x.getProperty(new QName(null, "b")) : XMLList).length());
		Assert.equals(1, (new XML("<a xmlns:p=\"P\"><b/><p:b/>t</a>").getProperty(new QName(p, "*")) : XMLList).length());
		Assert.equals(2, x.child(new QName(p, "b")).length());
	}

	public function test_getProperty_ofAttributes():Void
	{
		// AIR 32, <a xmlns:p="P" c="1" p:c="2"/>: x.@p::c has 1 item, "2"; x.@[new QName(p, "c")] 1;
		// x.attribute(new QName(p, "c")) 2; x.@* 2; x.@[e] with e = "c" gives c="1"'s 1;
		// x["@c"] 1; x.@["@c"] 0
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		var strict:XMLList = x.getProperty(new QName(p, "c"), true);
		Assert.equals(1, strict.length());
		Assert.equals("2", strict.toString());
		Assert.equals(2, x.attribute(new QName(p, "c")).length());
		Assert.equals(2, (x.getProperty("*", true) : XMLList).length());
		Assert.equals("1", (x.getProperty("c", true) : XMLList).toXMLString());
		Assert.equals("1", (x.getProperty("@c") : XMLList).toXMLString());
		Assert.equals(0, (x.getProperty("@c", true) : XMLList).length());
		// an attribute has no children: AIR 32 gives 0 for x.@c.b of <a c="1"/>
		Assert.equals(0, (strict.getProperty("b") : XMLList).length());
	}

	public function test_getProperty_ofXMLList():Void
	{
		// AIR 32, l = x.c of <a xmlns:p="P"><c><b/><p:b/></c><c><p:b/></c></a>: l.b has 1 item,
		// l[new QName("P", "b")] 2, l.*::b 3
		var x = new XML("<a xmlns:p=\"P\"><c><b/><p:b/></c><c><p:b/></c></a>");
		var list:XMLList = x.child("c");
		Assert.equals(1, (list.getProperty("b") : XMLList).length());
		Assert.equals(2, (list.getProperty(new QName("P", "b")) : XMLList).length());
		Assert.equals(3, (list.getProperty(new QName(null, "b")) : XMLList).length());
	}

	public function test_attributeFlag_takesAnIndexAsAName():Void
	{
		// AIR 32, x = <a><b/></a>: x.@[0] is an empty XMLList (typeof "xml") and not x; x.b.@[0] is
		// empty; delete x.b.@[0] gives true and leaves the list of 1 and x as they are; x.b.@[0] = "v"
		// leaves the list of 1 and b without a child (AIR 32 gives <a><b 0="v"/></a>, an attribute
		// whose name is not an XML name, which OpenFL does not create)
		var x = new XML("<a><b/></a>");
		var attributes:Dynamic = x.getProperty(0, true);
		Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (attributes, E4XList));
		Assert.equals(0, (attributes : XMLList).length());
		var list = x.child("b");
		Assert.equals(0, (list.getProperty(0, true) : XMLList).length());
		Assert.isTrue(list.deleteProperty(0, true));
		Assert.equals(1, list.length());
		Assert.equals("<a><b/></a>", x.toXMLString());
		list.setProperty(0, "v", true);
		Assert.equals(1, list.length());
		Assert.equals(0, list[0].children().length());
	}

	// [[Put]]

	public function test_setProperty_index_ofXML_throws():Void
	{
		// AIR 32: x[0] = "v", x["0"] = "v" and x[1] = "v" throw
		// "TypeError: Error #1087: Assignment to indexed XML is not allowed."
		var x = new XML("<a><b/></a>");
		for (index in ([0, "0", 1] : Array<Dynamic>))
		{
			var error:TypeError = null;
			try
			{
				x.setProperty(index, "v");
			}
			catch (e:TypeError)
			{
				error = e;
			}
			Assert.notNull(error);
			if (error != null)
			{
				Assert.equals(1087, error.errorID);
				Assert.equals("Error #1087: Assignment to indexed XML is not allowed.", error.message);
			}
		}
		Assert.equals("<a><b/></a>", x.toXMLString());
	}

	public function test_setProperty_byName():Void
	{
		// AIR 32: x["1a"] = "v" leaves <a><b/></a> as it is
		var x = new XML("<a><b/></a>");
		x.setProperty("1a", "v");
		Assert.equals("<a><b/></a>", x.toXMLString());

		// AIR 32: x.b = y copies y: x.c[0] === y is false, <a><c/></a>
		var y = new XML("<c/>");
		x.setProperty("b", y);
		Assert.equals("<a><c/></a>", x.toXMLString());
		Assert.isFalse((x.child("c")[0] : E4XNode) == (y : E4XNode));

		// AIR 32: x.@c = <l><i>1</i><i>2</i></l>.i gives <a c="1 2"/>
		var z = new XML("<a/>");
		z.setProperty("c", new XML("<l><i>1</i><i>2</i></l>").child("i"), true);
		Assert.equals("<a c=\"1 2\"/>", z.toXMLString());
	}

	public function test_setProperty_byQName():Void
	{
		// AIR 32: with <a xmlns:p="P"><b/><p:b/></a>, x[new QName(p, "b")] = "v" gives
		// <a xmlns:p="P"><b/><p:b>v</p:b></a>
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\"><b/><p:b/></a>");
		x.setProperty(new QName(p, "b"), "v");
		Assert.equals("<a xmlns:p=\"P\"><b/><p:b>v</p:b></a>", x.toXMLString());
	}

	public function test_setProperty_createsElementWithPrefix():Void
	{
		// AIR 32, each in a run of its own, with p = new Namespace("p", "P"):
		// x.p::d = "v" on <a xmlns:p="P"/> gives <a xmlns:p="P"><p:d>v</p:d></a>;
		// on <a/> it gives <a><p:d xmlns:p="P">v</p:d></a>, as x[new QName(p, "d")] = "v" does;
		// x[new QName("P", "d")] = "v" and x.n::d = "v" with n = new Namespace("P") give
		// <a><d xmlns="P">v</d></a>; on <a xmlns:p="Other"/>, x.p::d = "v" gives
		// <a xmlns:p="Other"><p:d xmlns:p="P">v</p:d></a>
		var p = new Namespace("p", "P");
		var declared = new XML("<a xmlns:p=\"P\"/>");
		declared.setProperty(new QName(p, "d"), "v");
		Assert.equals("<a xmlns:p=\"P\"><p:d>v</p:d></a>", declared.toXMLString());

		var plain = new XML("<a/>");
		plain.setProperty(new QName(p, "d"), "v");
		Assert.equals("<a><p:d xmlns:p=\"P\">v</p:d></a>", plain.toXMLString());

		var fromURI = new XML("<a/>");
		fromURI.setProperty(new QName("P", "d"), "v");
		Assert.equals("<a><d xmlns=\"P\">v</d></a>", fromURI.toXMLString());

		var fromNamespaceWithoutPrefix = new XML("<a/>");
		fromNamespaceWithoutPrefix.setProperty(new QName(new Namespace("P"), "d"), "v");
		Assert.equals("<a><d xmlns=\"P\">v</d></a>", fromNamespaceWithoutPrefix.toXMLString());

		var clash = new XML("<a xmlns:p=\"Other\"/>");
		clash.setProperty(new QName(p, "d"), "v");
		Assert.equals("<a xmlns:p=\"Other\"><p:d xmlns:p=\"P\">v</p:d></a>", clash.toXMLString());

		// a QName copied from one made with the Namespace keeps the prefix: AIR 32 gives
		// <a><p:d xmlns:p="P">v</p:d></a> for x[new QName(new QName(p, "d"))] = "v"
		var copied = new XML("<a/>");
		copied.setProperty(new QName(new QName(p, "d")), "v");
		Assert.equals("<a><p:d xmlns:p=\"P\">v</p:d></a>", copied.toXMLString());
	}

	public function test_setProperty_throughEmptyList_keepsPrefix():Void
	{
		// AIR 32, p = new Namespace("p", "P"): x.b.p::d = "v" on <a/> gives
		// <a><b><p:d xmlns:p="P">v</p:d></b></a>; var l:XMLList = x.p::d; l[0] = "v" gives
		// <a><d xmlns="P">v</d></a>
		var p = new Namespace("p", "P");
		var x = new XML("<a/>");
		(x.getProperty("b") : XMLList).setProperty(new QName(p, "d"), "v");
		Assert.equals("<a><b><p:d xmlns:p=\"P\">v</p:d></b></a>", x.toXMLString());

		var y = new XML("<a/>");
		var list:XMLList = y.getProperty(new QName(p, "d"));
		list.setProperty(0, "v");
		Assert.equals("<a><d xmlns=\"P\">v</d></a>", y.toXMLString());
	}

	public function test_setProperty_ofAttribute_doesNotDeclarePrefix():Void
	{
		// AIR 32, p = new Namespace("p", "P"): x.@p::e = "v" on <a xmlns:p="P"/> gives
		// <a p:e="v" xmlns:p="P"/>, and on <a/>, in a run of its own, <a e="v" xmlns="P"/>
		var p = new Namespace("p", "P");
		var declared = new XML("<a xmlns:p=\"P\"/>");
		declared.setProperty(new QName(p, "e"), "v", true);
		Assert.equals("<a p:e=\"v\" xmlns:p=\"P\"/>", declared.toXMLString());

		var plain = new XML("<a/>");
		plain.setProperty(new QName(p, "e"), "v", true);
		Assert.equals("<a e=\"v\" xmlns=\"P\"/>", plain.toXMLString());
	}

	public function test_setProperty_ofXMLList():Void
	{
		// AIR 32, <a><c/><c/></a>: x.c[0] = "v" gives <a><c>v</c><c/></a>, x.c[5] = "v"
		// <a><c/><c/><c>v</c></a>, and x.c.b = "v" throws
		// "TypeError: Error #1089: Assignment to lists with more than one item is not supported."
		var x = new XML("<a><c/><c/></a>");
		(x.getProperty("c") : XMLList).setProperty(0, "v");
		Assert.equals("<a><c>v</c><c/></a>", x.toXMLString());

		var y = new XML("<a><c/><c/></a>");
		(y.getProperty("c") : XMLList).setProperty("5", "v");
		Assert.equals("<a><c/><c/><c>v</c></a>", y.toXMLString());

		var error:TypeError = null;
		try
		{
			(y.getProperty("c") : XMLList).setProperty("b", "v");
		}
		catch (e:TypeError)
		{
			error = e;
		}
		Assert.notNull(error);
		if (error != null) Assert.equals(1089, error.errorID);
	}

	// [[Delete]]

	public function test_deleteProperty_index_ofXML_deletesNothing():Void
	{
		// AIR 32: delete x[0], delete x["0"] and delete x[1] give true and leave <a><b/></a>
		var x = new XML("<a><b/></a>");
		Assert.isTrue(x.deleteProperty(0));
		Assert.isTrue(x.deleteProperty("0"));
		Assert.isTrue(x.deleteProperty(1));
		Assert.equals("<a><b/></a>", x.toXMLString());

		// AIR 32: delete x.b gives true and <a/>; delete l[5] gives true
		Assert.isTrue(x.deleteProperty("b"));
		Assert.equals("<a/>", x.toXMLString());
		Assert.isTrue(new XML("<a><b/></a>").child("b").deleteProperty(5));
	}

	public function test_deleteProperty_byQName():Void
	{
		// AIR 32: delete x.p::b of <a xmlns:p="P"><b/><p:b/></a> gives <a xmlns:p="P"><b/></a>,
		// as delete x[new QName(p, "b")] does, and delete x.*::b gives <a xmlns:p="P"/>
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\"><b/><p:b/></a>");
		x.deleteProperty(new QName(p, "b"));
		Assert.equals("<a xmlns:p=\"P\"><b/></a>", x.toXMLString());

		var y = new XML("<a xmlns:p=\"P\"><b/><p:b/></a>");
		y.deleteProperty(new QName(null, "b"));
		Assert.equals("<a xmlns:p=\"P\"/>", y.toXMLString());
	}

	public function test_deleteProperty_ofAttributes():Void
	{
		// AIR 32, <a xmlns:p="P" c="1" p:c="2"/>: delete x.@["c"] gives <a p:c="2" xmlns:p="P"/>,
		// delete x.@*::c and delete x.@* give <a xmlns:p="P"/>
		var x = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		Assert.isTrue(x.deleteProperty("c", true));
		Assert.equals("<a p:c=\"2\" xmlns:p=\"P\"/>", x.toXMLString());

		var y = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		y.deleteProperty(new QName(null, "c"), true);
		Assert.equals("<a xmlns:p=\"P\"/>", y.toXMLString());

		var z = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		z.deleteProperty("*", true);
		Assert.equals("<a xmlns:p=\"P\"/>", z.toXMLString());
	}

	public function test_deleteProperty_ofNamespacedAttribute():Void
	{
		// AIR 32 throws TypeError #1119 for delete x.@p::c and deletes nothing for
		// delete x.@[new QName(p, "c")], so Flash cannot remove one namespaced
		// attribute; this follows ECMA-357 section 9.1.1.3, as the any-namespace
		// form above does in AIR 32
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		x.deleteProperty(new QName(p, "c"), true);
		Assert.equals("<a c=\"1\" xmlns:p=\"P\"/>", x.toXMLString());

		// an element of that name is not an attribute: AIR 32's delete x[q] leaves both
		var y = new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>");
		y.deleteProperty(new QName(p, "c"));
		Assert.equals("<a c=\"1\" p:c=\"2\" xmlns:p=\"P\"/>", y.toXMLString());
	}

	public function test_deleteProperty_ofXMLList():Void
	{
		// AIR 32, l = x.b of <a xmlns:p="P"><b c="1" p:c="2"/><b p:c="3"/><b/></a>: delete l.@*::c
		// gives <a xmlns:p="P"><b/><b/><b/></a>; then delete l["0"] gives
		// <a xmlns:p="P"><b/><b/></a> and a list of 2
		var x = new XML("<a xmlns:p=\"P\"><b c=\"1\" p:c=\"2\"/><b p:c=\"3\"/><b/></a>");
		var list:XMLList = x.child("b");
		list.deleteProperty(new QName(null, "c"), true);
		Assert.equals("<a xmlns:p=\"P\"><b/><b/><b/></a>", x.toXMLString());
		list.deleteProperty("0");
		Assert.equals("<a xmlns:p=\"P\"><b/><b/></a>", x.toXMLString());
		Assert.equals(2, list.length());
	}

	// The in operator

	public function test_hasProperty_ofChildrenAttributesAndIndices():Void
	{
		// AIR 32, x = <a c="1"><b/></a>: "b" in x is true, "c" in x false, "@c" in x true, "@b" in x
		// false; "0" in x and 0 in x true, 1 in x false
		var x = new XML("<a c=\"1\"><b/></a>");
		Assert.isTrue(x.hasProperty("b"));
		Assert.isFalse(x.hasProperty("c"));
		Assert.isTrue(x.hasProperty("@c"));
		Assert.isFalse(x.hasProperty("@b"));
		Assert.isTrue(x.hasProperty("0"));
		Assert.isTrue(x.hasProperty(0));
		Assert.isFalse(x.hasProperty(1));

		// AIR 32, x = <a><b/></a>: with n:uint = 0, n in x is true; 0.5 in x, "00" in x and "-1" in x
		// are false
		var y = new XML("<a><b/></a>");
		Assert.isTrue(y.hasProperty(0.0));
		Assert.isFalse(y.hasProperty(0.5));
		Assert.isFalse(y.hasProperty("00"));
		Assert.isFalse(y.hasProperty("-1"));
	}

	public function test_hasProperty_ofNegativeZero():Void
	{
		// AIR 32, with z:Number = -0 and x = <a><b/></a>: z in x and z in x.b are true, z in x.c false
		var x = new XML("<a><b/></a>");
		Assert.isTrue(x.hasProperty(-0.0));
		Assert.isTrue(x.child("b").hasProperty(-0.0));
		Assert.isFalse(x.child("c").hasProperty(-0.0));
	}

	public function test_hasProperty_ofWildcards():Void
	{
		// AIR 32: "*" in <a/> and "@*" in <a/> are false, "@*" in <a c="1"/> is true; "*" in
		// <a xmlns:p="P"><p:b/></a> is true
		var x = new XML("<a/>");
		Assert.isFalse(x.hasProperty("*"));
		Assert.isFalse(x.hasProperty("@*"));
		Assert.isTrue(new XML("<a c=\"1\"/>").hasProperty("@*"));
		Assert.isTrue(new XML("<a xmlns:p=\"P\"><p:b/></a>").hasProperty("*"));
	}

	public function test_hasProperty_takesAQNameAsItsString():Void
	{
		// AIR 32, x = <a xmlns:p="P"><p:b/></a>: new QName("P", "b") in x and new QName("", "b") in x
		// are false, as their strings "P::b" and "b" name no child; new QName("P", "b") in l is false
		// for l = new XMLList("<r xmlns:p=\"P\"><p:b/></r>")
		var x = new XML("<a xmlns:p=\"P\"><p:b/></a>");
		Assert.isFalse(x.hasProperty(new QName("P", "b")));
		Assert.isFalse(x.hasProperty(new QName("", "b")));
		Assert.isFalse(x.child("b").hasProperty(new QName("P", "b")));
		Assert.isFalse(new XMLList("<r xmlns:p=\"P\"><p:b/></r>").hasProperty(new QName("P", "b")));
	}

	public function test_hasProperty_ofPrototypeNames():Void
	{
		// AIR 32: these names are in an XML and in an XMLList, an empty one included, with no child
		// of the name; hasOwnProperty("toString") is false and hasOwnProperty("b") true for <a><b/></a>
		var names = [
			"addNamespace", "appendChild", "attribute", "attributes", "child", "childIndex", "children", "comments", "contains", "copy",
			"descendants", "elements", "hasComplexContent", "hasOwnProperty", "hasSimpleContent", "inScopeNamespaces", "insertChildAfter",
			"insertChildBefore", "length", "localName", "name", "namespace", "namespaceDeclarations", "nodeKind", "normalize", "parent",
			"processingInstructions", "prependChild", "propertyIsEnumerable", "removeNamespace", "replace", "setChildren", "setLocalName",
			"setName", "setNamespace", "text", "toJSON", "toString", "toXMLString", "valueOf", "constructor", "isPrototypeOf",
			"setPropertyIsEnumerable", "toLocaleString"
		];
		var x = new XML("<a/>");
		var list = new XMLList();
		for (name in names)
		{
			Assert.isTrue(x.hasProperty(name), name);
			Assert.isTrue(list.hasProperty(name), name);
		}

		// AIR 32: none of these is in an XML or an XMLList
		var others = [
			"notification", "setNotification", "prototype", "settings", "setSettings", "defaultSettings", "ignoreComments", "prettyPrinting",
			"__proto__", "hasProperty", "none", "decodeURI", "Object", "XML", "trace"
		];
		for (name in others)
		{
			Assert.isFalse(x.hasProperty(name), name);
			Assert.isFalse(list.hasProperty(name), name);
		}

		// AIR 32: "toString" in new XML("t") and "appendChild" in it are true; for <a><toString/></a>,
		// "toString" in x and x.hasOwnProperty("toString") are true
		Assert.isTrue(new XML("t").hasProperty("toString"));
		Assert.isTrue(new XML("t").hasProperty("appendChild"));
		var y = new XML("<a><b/></a>");
		Assert.isFalse(y.hasOwnProperty("toString"));
		Assert.isTrue(y.hasOwnProperty("b"));
		var z = new XML("<a><toString/></a>");
		Assert.isTrue(z.hasProperty("toString"));
		Assert.isTrue(z.hasOwnProperty("toString"));

	}

	public function test_hasProperty_ofTextNodes():Void
	{
		// AIR 32: "b" in new XML("t") is false, 0 in it true
		var text = new XML("t");
		Assert.isFalse(text.hasProperty("b"));
		Assert.isTrue(text.hasProperty(0));
	}

	public function test_hasProperty_ofXMLList():Void
	{
		// AIR 32, x = <a><b><c/></b></a>: "c" in x.b, 0 in x.b, "toString" in x.b and "length" in x.b
		// are true, 1 in x.b false
		var x = new XML("<a><b><c/></b></a>");
		var list = x.child("b");
		Assert.isTrue(list.hasProperty("c"));
		Assert.isTrue(list.hasProperty(0));
		Assert.isFalse(list.hasProperty(1));
		Assert.isTrue(list.hasProperty("length"));

		// AIR 32, x = <a c="1"><b c="2"/></a>: "@c" in x.b is true, "@d" in x.b false
		var y = new XML("<a c=\"1\"><b c=\"2\"/></a>");
		Assert.isTrue(y.child("b").hasProperty("@c"));
		Assert.isFalse(y.child("b").hasProperty("@d"));

		// AIR 32: for an empty x.b of <a/>, "toString" in x.b is true, 0 and "b" false
		var empty = new XML("<a/>").child("b");
		Assert.isTrue(empty.hasProperty("toString"));
		Assert.isFalse(empty.hasProperty(0));
		Assert.isFalse(empty.hasProperty("b"));
	}

	public function test_hasProperty_inFilter():Void
	{
		// AIR 32: a name in a filter is looked up on the item first, so with a field c = 5 of the
		// class, x.b.(c == 1) of <a><b><c>1</c></b><b><c>5</c></b></a> is <b><c>1</c></b>
		var x = new XML("<a><b><c>1</c></b><b><c>5</c></b></a>");
		var c = 5;
		var found = x.child("b").filter(function(item:XML):Bool
		{
			var object:IE4XObject = (item : E4XNode);
			var value:Dynamic = object.hasProperty("c") ? object.getProperty("c") : c;
			return E4XNode.equals(value, 1);
		});
		Assert.equals("<b><c>1</c></b>", found.toXMLString());
	}

	// [[Descendants]]

	public function test_getDescendants_isStrict():Void
	{
		// AIR 32, <a xmlns:p="P"><b/><p:b/>t</a>: x..p::b has 1 item where
		// x.descendants(new QName(p, "b")) has 2; x..b 1, x..*::b 2, x..* 3
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\"><b/><p:b/>t</a>");
		Assert.equals(1, x.getDescendants(new QName(p, "b")).length());
		Assert.equals(2, x.descendants(new QName(p, "b")).length());
		Assert.equals(1, x.getDescendants("b").length());
		Assert.equals(2, x.getDescendants(new QName(null, "b")).length());
		Assert.equals(3, x.getDescendants("*").length());
	}

	public function test_getDescendants_ofAttributes():Void
	{
		// AIR 32, <a xmlns:p="P" c="1"><b p:c="2"><d c="3"/></b></a>: x..@c is "13", as
		// x.descendants("@c") is; x..@p::c and x.b..@p::c are "2"; x.b..d has 1 item
		var p = new Namespace("p", "P");
		var x = new XML("<a xmlns:p=\"P\" c=\"1\"><b p:c=\"2\"><d c=\"3\"/></b></a>");
		Assert.equals("13", x.getDescendants("c", true).toString());
		Assert.equals("13", x.getDescendants("@c").toString());
		Assert.equals("2", x.getDescendants(new QName(p, "c"), true).toString());
		Assert.equals("2", x.child("b").getDescendants(new QName(p, "c"), true).toString());
		Assert.equals(1, x.child("b").getDescendants("d").length());
	}
}
#end

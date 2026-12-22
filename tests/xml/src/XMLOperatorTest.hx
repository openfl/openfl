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

	// Equality

	public function test_equals_withUndefinedAndNull():Void
	{
		// AIR 32: with v = x.b, an empty list: v == undefined is true, v == null false,
		// v != undefined false; one item <b/>: v == undefined false; v = <a/>: v == undefined and
		// v == null false; new XML("undefined") == undefined, new XML("null") == null and
		// new XMLList("undefined") == undefined are true; new XMLList("null") == null is true
		var x = new XML("<a/>");
		var empty = x.child("b");
		Assert.isTrue(E4XNode.equalsUndefined(empty));
		Assert.isFalse(E4XNode.equals(empty, null));
		Assert.isFalse(E4XNode.equalsUndefined(new XML("<a><b/></a>").child("b")));
		Assert.isFalse(E4XNode.equalsUndefined(x));
		Assert.isFalse(E4XNode.equals(x, null));
		Assert.isFalse(E4XNode.equals(null, x));
		Assert.isTrue(E4XNode.equalsUndefined(new XML("undefined")));
		Assert.isTrue(E4XNode.equals(new XML("null"), null));
		Assert.isTrue(E4XNode.equalsUndefined(new XMLList("undefined")));
		Assert.isTrue(E4XNode.equals(new XMLList("null"), null));

		// AIR 32: x.b == undefined and x.b[0] == undefined are true for <a><b>undefined</b></a>,
		// x.b == undefined false for <a><b><c/></b></a>, and <a><b/></a> == null is false
		var y = new XML("<a><b>undefined</b></a>");
		Assert.isTrue(E4XNode.equalsUndefined(y.child("b")));
		Assert.isTrue(E4XNode.equalsUndefined(y.child("b")[0]));
		Assert.isFalse(E4XNode.equalsUndefined(new XML("<a><b><c/></b></a>").child("b")));
		Assert.isFalse(E4XNode.equals(new XML("<a><b/></a>"), null));

		// null == undefined in ActionScript; a QName and a Namespace are not undefined
		// (AIR 32: new QName("u", "a") == undefined and new Namespace("u") == undefined are false)
		Assert.isTrue(E4XNode.equalsUndefined(null));
		Assert.isFalse(E4XNode.equalsUndefined(new QName("u", "a")));
		Assert.isFalse(E4XNode.equalsUndefined(new Namespace("u")));
		Assert.isFalse(E4XNode.equalsUndefined(new XMLList("<a/><b/>")));
	}

	public function test_equals_ofEmptyLists():Void
	{
		// AIR 32: x.b == x.c is true for <a/>, and x.b == "" false
		var x = new XML("<a/>");
		Assert.isTrue(E4XNode.equals(x.child("b"), x.child("c")));
		Assert.isFalse(E4XNode.equals(x.child("b"), ""));
	}

	public function test_equals_ofQNamesAndNamespaces():Void
	{
		// AIR 32: new QName("u", "a") == new QName("u", "a") is true, == new QName("v", "a") false,
		// QNames from Namespaces of prefixes x and y with URI u are equal, a QName equals
		// "u::a", QName(null, "a") == QName(null, "a") is true and QName(null, "a") == QName("", "a")
		// false; Namespaces p and q of URI u are equal, a Namespace does not equal "u" nor a QName;
		// new QName("u", "a") == null and new Namespace("u") == null are false
		Assert.isTrue(E4XNode.equals(new QName("u", "a"), new QName("u", "a")));
		Assert.isFalse(E4XNode.equals(new QName("u", "a"), new QName("v", "a")));
		Assert.isFalse(E4XNode.equals(new QName("u", "a"), new QName("u", "b")));
		Assert.isTrue(E4XNode.equals(new QName(new Namespace("x", "u"), "a"), new QName(new Namespace("y", "u"), "a")));
		Assert.isTrue(E4XNode.equals(new QName("u", "a"), "u::a"));
		Assert.isTrue(E4XNode.equals("u::a", new QName("u", "a")));
		Assert.isFalse(E4XNode.equals(new QName("u", "a"), "a"));
		Assert.isTrue(E4XNode.equals(new QName(null, "a"), new QName(null, "a")));
		Assert.isFalse(E4XNode.equals(new QName(null, "a"), new QName("", "a")));
		Assert.isTrue(E4XNode.equals(new Namespace("p", "u"), new Namespace("q", "u")));
		Assert.isFalse(E4XNode.equals(new Namespace("p", "u"), new Namespace("p", "v")));
		Assert.isFalse(E4XNode.equals(new Namespace("p", "u"), "u"));
		Assert.isFalse(E4XNode.equals("u", new Namespace("p", "u")));
		Assert.isFalse(E4XNode.equals(new Namespace("p", "u"), new QName("u", "a")));
		Assert.isFalse(E4XNode.equals(new QName("u", "a"), null));
		Assert.isFalse(E4XNode.equals(new Namespace("u"), null));

		// AIR 32: x.name() == "a" is true for <a/>, and the names of <a xmlns="u"><a/></a> and
		// its child are equal
		Assert.isTrue(E4XNode.equals(new XML("<a/>").name(), "a"));
		var y = new XML("<a xmlns=\"u\"><a/></a>");
		Assert.isTrue(E4XNode.equals(y.name(), y.children()[0].name()));

		// AIR 32: true == "true" is false both ways, as neither is a QName, which alone
		// compares as its string
		Assert.isFalse(E4XNode.equals(true, "true"));
		Assert.isFalse(E4XNode.equals("true", true));
	}

	public function test_equals_ofXMLAndOtherValues():Void
	{
		// AIR 32: new XML("5.0") == 5 is false, new XML("5") == 5 true, <a> 5 </a> == 5 true,
		// new XML("true") == true true, new XML("1") == true false, <a>true</a> == false false,
		// <a><b>5</b></a> == 5 and <a><b/></a> == 0 false
		Assert.isFalse(E4XNode.equals(new XML("5.0"), 5));
		Assert.isTrue(E4XNode.equals(new XML("5"), 5));
		Assert.isTrue(E4XNode.equals(5, new XML("5")));
		Assert.isTrue(E4XNode.equals(new XML("<a> 5 </a>"), 5));
		Assert.isTrue(E4XNode.equals(new XML("true"), true));
		Assert.isFalse(E4XNode.equals(new XML("1"), true));
		Assert.isFalse(E4XNode.equals(new XML("<a>true</a>"), false));
		Assert.isFalse(E4XNode.equals(new XML("<a><b>5</b></a>"), 5));
		Assert.isFalse(E4XNode.equals(new XML("<a><b/></a>"), 0));

		// AIR 32: new XML("NaN") == NaN and new XML("1e+21") == 1e21 are true; <a>-0</a> == 0 is
		// false, <a>0</a> == -0 and <a>0</a> == 0 true; x.@c == 0.1 + 0.2 is true for
		// <a c="0.30000000000000004"/>
		Assert.isTrue(E4XNode.equals(new XML("NaN"), Math.NaN));
		Assert.isTrue(E4XNode.equals(new XML("1e+21"), 1e21));
		Assert.isFalse(E4XNode.equals(new XML("<a>-0</a>"), 0));
		Assert.isTrue(E4XNode.equals(new XML("<a>0</a>"), -0.0));
		Assert.isTrue(E4XNode.equals(new XML("<a>0</a>"), 0));
		Assert.isTrue(E4XNode.equals(new XML("<a c=\"0.30000000000000004\"/>").attribute("c"), 0.1 + 0.2));

		// AIR 32: new XML("[object Object]") == {} is false, new XML("a") == new QName("a") false,
		// new XML("u") == new Namespace("u") true
		Assert.isFalse(E4XNode.equals(new XML("[object Object]"), {}));
		Assert.isFalse(E4XNode.equals(new XML("a"), new QName("a")));
		Assert.isTrue(E4XNode.equals(new XML("u"), new Namespace("u")));
		Assert.isTrue(E4XNode.equals(new Namespace("u"), new XML("u")));
	}

	public function test_equals_ofComplexContentAndItsMarkup():Void
	{
		// AIR 32: <a><b/></a> == "<a><b/></a>" is true; with XML.prettyPrinting, it is false and
		// <a><b/></a> == "<a>\n  <b/>\n</a>" true
		Assert.isTrue(E4XNode.equals(new XML("<a><b/></a>"), "<a><b/></a>"));
		Assert.isTrue(E4XNode.equals("<a><b/></a>", new XML("<a><b/></a>")));
		Assert.isTrue(new XML("<a><b/></a>") == "<a><b/></a>");
		XML.prettyPrinting = true;
		Assert.isFalse(E4XNode.equals(new XML("<a><b/></a>"), "<a><b/></a>"));
		Assert.isTrue(E4XNode.equals(new XML("<a><b/></a>"), "<a>\n  <b/>\n</a>"));
	}

	public function test_equals_ofXMLLists():Void
	{
		// AIR 32: x.b == 5 is true for <a><b>5</b></a>; x.b == "55" false for <a><b>5</b><b>5</b></a>;
		// with x and y both <a><b>1</b><b>2</b></a>, x.b == y.b and x.b == x.b.text() are true, and
		// x.b == x false
		Assert.isTrue(E4XNode.equals(new XML("<a><b>5</b></a>").child("b"), 5));
		Assert.isFalse(E4XNode.equals(new XML("<a><b>5</b><b>5</b></a>").child("b"), "55"));
		var x = new XML("<a><b>1</b><b>2</b></a>");
		var y = new XML("<a><b>1</b><b>2</b></a>");
		Assert.isTrue(E4XNode.equals(x.child("b"), y.child("b")));
		Assert.isTrue(E4XNode.equals(x.child("b"), x.child("b").text()));
		Assert.isFalse(E4XNode.equals(x.child("b"), x));
		Assert.isFalse(E4XNode.equals(x, x.child("b")));
	}

	public function test_equals_ofNodes():Void
	{
		// AIR 32: <a><b c="1"/></a> == <a><b c="1"/></a> is true; x.@c == x.text() for
		// <a c="t">t</a>, x.@c[0] == x.b[0] for <a c="t"><b>t</b></a>, x.text()[0] == x.@c[0] for
		// <a c="1">1</a> are true; x.b[0] == x.c[0] is false for <a><b>t</b><c>t</c></a>
		Assert.isTrue(E4XNode.equals(new XML("<a><b c=\"1\"/></a>"), new XML("<a><b c=\"1\"/></a>")));
		var x = new XML("<a c=\"t\">t</a>");
		Assert.isTrue(E4XNode.equals(x.attribute("c"), x.text()));
		var y = new XML("<a c=\"t\"><b>t</b></a>");
		Assert.isTrue(E4XNode.equals(y.attribute("c")[0], y.child("b")[0]));
		Assert.isTrue(E4XNode.equals(y.child("b")[0], y.attribute("c")[0]));
		var z = new XML("<a c=\"1\">1</a>");
		Assert.isTrue(E4XNode.equals(z.text()[0], z.attribute("c")[0]));
		var w = new XML("<a><b>t</b><c>t</c></a>");
		Assert.isFalse(E4XNode.equals(w.child("b")[0], w.child("c")[0]));
	}

	public function test_operator_ofXMLAndXMLList():Void
	{
		// AIR 32, x = <a><b>1</b></a>: x.b[0] != x.b and x.b != x.b[0] are false, x != x.b and
		// x.b != x true
		var x = new XML("<a><b>1</b></a>");
		var b:XML = x.child("b")[0];
		Assert.isFalse(b != x.child("b"));
		Assert.isFalse(x.child("b") != b);
		Assert.isTrue(x != x.child("b"));
		Assert.isTrue(x.child("b") != x);
		Assert.isTrue(b == x.child("b"));
		Assert.isFalse(x == x.child("b"));
	}

	public function test_operator_keepsHaxeNullTest():Void
	{
		// the == of the abstracts keeps Haxe's test for null, which only null passes, where
		// E4XNode.equals() gives AIR 32's true for new XML("null") == null
		var text = new XML("null");
		var none:XML = null;
		Assert.isFalse(text == none);
		Assert.isTrue(text != none);
		Assert.isFalse(new XMLList("null") == (null : XMLList));
		Assert.isTrue(E4XNode.equals(text, null));
	}

	// + and +=

	public function test_concat_ofTwoXML():Void
	{
		// AIR 32: x + y of <a/> and <b/> is an XMLList (typeof "xml") of 2 items, r[0] === x,
		// <a/> and <b/> on two lines
		var x = new XML("<a/>");
		var y = new XML("<b/>");
		var list = XMLList.concat(x, y);
		Assert.equals(2, list.length());
		Assert.isTrue((list[0] : E4XNode) == (x : E4XNode));
		Assert.isTrue((list[1] : E4XNode) == (y : E4XNode));
		Assert.equals("<a/>
<b/>", list.toXMLString());
		Assert.equals("<a/>
<b/>", (x + y).toXMLString());
	}

	public function test_concat_ofListsAndXML():Void
	{
		// AIR 32: x.b + x of <a><b/><b/></a> has 3 items; x + new XMLList() of <a/> 1;
		// x.b + x.c of <a/> is an empty XMLList
		var x = new XML("<a><b/><b/></a>");
		Assert.equals(3, XMLList.concat(x.child("b"), x).length());
		Assert.equals(3, (x.child("b") + x).length());
		var y = new XML("<a/>");
		Assert.equals(1, XMLList.concat(y, new XMLList()).length());
		Assert.equals(1, (y + new XMLList()).length());
		Assert.equals(0, XMLList.concat(y.child("b"), y.child("c")).length());
		Assert.equals(0, (y.child("b") + y.child("c")).length());
	}

	public function test_concat_isANewList():Void
	{
		// AIR 32: var l:XMLList = x.b; l += <c/> gives a list of 2 and leaves <a><b/></a> as it is;
		// x.b += <c/> gives <a><b/><c/></a>
		var x = new XML("<a><b/></a>");
		var list = x.child("b");
		list += new XML("<c/>");
		Assert.equals(2, list.length());
		Assert.equals("<a><b/></a>", x.toXMLString());
		Assert.equals(1, x.child("b").length());

		var y = new XML("<a><b/></a>");
		y.setProperty("b", XMLList.concat(y.getProperty("b"), new XML("<c/>")));
		Assert.equals("<a><b/><c/></a>", y.toXMLString());
	}

	public function test_concat_endingWithXML_hasNoTarget():Void
	{
		// AIR 32: var r:XMLList = x.c + y; r[1] = "v" on x = <a><b/></a> and y = <y/> leaves r of 2
		// and x as it is
		var x = new XML("<a><b/></a>");
		var result = XMLList.concat(x.getProperty("c"), new XML("<y/>"));
		result[1] = "v";
		Assert.equals(2, result.length());
		Assert.equals("<a><b/></a>", x.toXMLString());
	}

	public function test_concat_takesTheTargetOfTheLastList():Void
	{
		// AIR 32: var r:XMLList = x.c + x.d; r.e = "v" on <a><b/></a> gives <a><b/><d><e>v</e></d></a>
		var x = new XML("<a><b/></a>");
		var result = XMLList.concat(x.getProperty("c"), x.getProperty("d"));
		result.setProperty("e", "v");
		Assert.equals("<a><b/><d><e>v</e></d></a>", x.toXMLString());
	}

	// Filters

	public function test_filter():Void
	{
		// AIR 32: x.b.(@id == "2") of <a><b id="1">x</b><b id="2">y</b></a> is <b id="2">y</b>
		var x = new XML("<a><b id=\"1\">x</b><b id=\"2\">y</b></a>");
		var found = x.child("b").filter(function(item:XML):Bool
		{
			return item.attribute("id") == "2";
		});
		Assert.equals("<b id=\"2\">y</b>", found.toXMLString());

		// AIR 32: x.b.(@id == "1")[0] === x.b[0] is true for <a><b id="1"/></a>
		var y = new XML("<a><b id=\"1\"/></a>");
		var same = y.child("b").filter(function(item:XML):Bool
		{
			return item.attribute("id") == "1";
		});
		Assert.isTrue((same[0] : E4XNode) == (y.child("b")[0] : E4XNode));

		// AIR 32: x.b.(true) of <a/> has no item
		Assert.equals(0, new XML("<a/>").child("b").filter(function(item:XML):Bool
		{
			return true;
		}).length());
	}

	public function test_filter_ofXML():Void
	{
		// AIR 32: x.(true) of <a><b/></a> has 1 item, x itself; x.(false) has none
		var x = new XML("<a><b/></a>");
		var all = x.filter(function(item:XML):Bool
		{
			return true;
		});
		Assert.equals(1, all.length());
		Assert.isTrue((all[0] : E4XNode) == (x : E4XNode));
		Assert.equals(0, x.filter(function(item:XML):Bool
		{
			return false;
		}).length());
	}

	public function test_filter_byMethodsOfTheItem():Void
	{
		// AIR 32: x.*.(name() == "c") of <a><b>1</b><c>2</c></a> is <c>2</c>, and
		// x.@*.(toString() == "2") of <a c="1" d="2"/> is 2
		var x = new XML("<a><b>1</b><c>2</c></a>");
		var named = x.children().filter(function(item:XML):Bool
		{
			return E4XNode.equals(item.name(), "c");
		});
		Assert.equals("<c>2</c>", named.toXMLString());
		var y = new XML("<a c=\"1\" d=\"2\"/>");
		Assert.equals("2", y.attributes().filter(function(item:XML):Bool
		{
			return item.toString() == "2";
		}).toXMLString());
	}

	public function test_filter_resultIsTheSameNodes():Void
	{
		// AIR 32: x.b.(@id == "2").@v = "z" on <a><b id="1"/><b id="2"/></a> gives
		// <a><b id="1"/><b id="2" v="z"/></a>
		var x = new XML("<a><b id=\"1\"/><b id=\"2\"/></a>");
		x.child("b").filter(function(item:XML):Bool
		{
			return item.attribute("id") == "2";
		}).setProperty("v", "z", true);
		Assert.equals("<a><b id=\"1\"/><b id=\"2\" v=\"z\"/></a>", x.toXMLString());
	}

	public function test_filter_resultHasNoTarget():Void
	{
		// AIR 32: var l:XMLList = x.b.(@id == "9"); l.c = "v" leaves <a><b id="1"/></a> as it is
		var x = new XML("<a><b id=\"1\"/></a>");
		var none = x.child("b").filter(function(item:XML):Bool
		{
			return item.attribute("id") == "9";
		});
		none.setProperty("c", "v");
		Assert.equals("<a><b id=\"1\"/></a>", x.toXMLString());
		var fromXML = x.filter(function(item:XML):Bool
		{
			return false;
		});
		fromXML.setProperty("c", "v");
		Assert.equals("<a><b id=\"1\"/></a>", x.toXMLString());
	}

	public function test_filter_untyped():Void
	{
		// AIR 32: x.b.(@id == "2") of <a><b id="1">x</b><b id="2">y</b></a> is <b id="2">y</b>
		var x = new XML("<a><b id=\"1\">x</b><b id=\"2\">y</b></a>");
		var value:Dynamic = x.child("b");
		var object:IE4XObject = value;
		var found = object.filter(function(item:E4XNode):Bool
		{
			return E4XNode.equals(item.getProperty("id", true), "2");
		});
		Assert.equals("<b id=\"2\">y</b>", found.toXMLString());
	}

	// Literals: compiled code builds the markup of <a c={v}>{v}</a> around the
	// escaped values and parses it

	public function test_literal_escapesStrings():Void
	{
		// AIR 32, s = "<b/>&\"'>": <a c={s}>{s}</a> is <a c="&lt;b/>&amp;&quot;'>">&lt;b/&gt;&amp;"'&gt;</a>,
		// and its x.@c and x.text() are s
		var s = "<b/>&\"'>";
		var x = literal(s, s);
		Assert.equals("<a c=\"&lt;b/>&amp;&quot;'>\">&lt;b/&gt;&amp;\"'&gt;</a>", x.toXMLString());
		Assert.equals(s, x.attribute("c").toString());
		Assert.equals(s, x.text().toString());
		Assert.equals(1, x.children().length());

		// AIR 32, s = "&amp;": <a c="&amp;amp;">&amp;amp;</a>, x.@c and x.text() are &amp;
		var amp = literal("&amp;", "&amp;");
		Assert.equals("<a c=\"&amp;amp;\">&amp;amp;</a>", amp.toXMLString());
		Assert.equals("&amp;", amp.attribute("c").toString());
		Assert.equals("&amp;", amp.text().toString());

		// AIR 32, s = ">": <a c={s}/> is <a c=">"/>
		Assert.equals("<a c=\">\"/>", new XML("<a c=\"" + XML.escapeAttributeValue(">") + "\"/>").toXMLString());
	}

	public function test_literal_keepsWhitespaceOfAttributes():Void
	{
		// AIR 32, s = "1\n2\t3\r4": <a c={s}>{s}</a> has 38 characters of markup and x.@c == s
		var s = "1\n2\t3\r4";
		var x = literal(s, s);
		Assert.equals(38, x.toXMLString().length);
		Assert.equals(s, x.attribute("c").toString());
	}

	public function test_literal_ofXMLValues():Void
	{
		// AIR 32: <a>{y}</a> with y = <b c="1">t</b> is <a><b c="1">t</b></a>, and x.b[0] === y is false
		var y = new XML("<b c=\"1\">t</b>");
		var x = new XML("<a>" + XML.escapeElementValue(y) + "</a>");
		Assert.equals("<a><b c=\"1\">t</b></a>", x.toXMLString());
		Assert.isFalse((x.child("b")[0] : E4XNode) == (y : E4XNode));

		// AIR 32: <a>{l}</a> with l = <l><i>1</i><i>2</i></l>.i is <a><i>1</i><i>2</i></a>
		var list = new XML("<l><i>1</i><i>2</i></l>").child("i");
		Assert.equals("<a><i>1</i><i>2</i></a>", new XML("<a>" + XML.escapeElementValue(list) + "</a>").toXMLString());

		// AIR 32: <a>{y.@c}</a> with y = <b c="1&amp;2"/>, and <a>{y.text()[0]}</a> with
		// y = <b>1&amp;2</b>, are <a>1&amp;2</a>
		var attribute = new XML("<b c=\"1&amp;2\"/>").attribute("c")[0];
		Assert.equals("<a>1&amp;2</a>", new XML("<a>" + XML.escapeElementValue(attribute) + "</a>").toXMLString());
		var text = new XML("<b>1&amp;2</b>").text()[0];
		Assert.equals("<a>1&amp;2</a>", new XML("<a>" + XML.escapeElementValue(text) + "</a>").toXMLString());

		// AIR 32: <a>{y.text()}</a> with y = <b>1</b> is <a>1</a>; <a>{y.c}</a> with y = <b/> is <a/>
		Assert.equals("<a>1</a>", new XML("<a>" + XML.escapeElementValue(new XML("<b>1</b>").text()) + "</a>").toXMLString());
		Assert.equals("<a/>", new XML("<a>" + XML.escapeElementValue(new XML("<b/>").child("c")) + "</a>").toXMLString());

		// AIR 32: <a>{y}</a> with y = <p:b xmlns:p="P"/> is <a><p:b xmlns:p="P"/></a>
		var named = new XML("<p:b xmlns:p=\"P\"/>");
		Assert.equals("<a><p:b xmlns:p=\"P\"/></a>", new XML("<a>" + XML.escapeElementValue(named) + "</a>").toXMLString());
	}

	public function test_literal_ofXMLValues_withPrettyPrinting():Void
	{
		// AIR 32: with XML.prettyPrinting, <a>{y}</a> with y = <b><c/></b> is <a><b><c/></b></a>
		XML.prettyPrinting = true;
		var markup = "<a>" + XML.escapeElementValue(new XML("<b><c/></b>")) + "</a>";
		XML.prettyPrinting = false;
		Assert.equals("<a><b><c/></b></a>", new XML(markup).toXMLString());

		// AIR 32, with comments kept: <a>{y.comments()[0]}</a> with y = <b><!--c--></b> is <a><!--c--></a>
		XML.ignoreComments = false;
		var comment = new XML("<b><!--c--></b>").comments()[0];
		Assert.equals("<a><!--c--></a>", new XML("<a>" + XML.escapeElementValue(comment) + "</a>").toXMLString());
	}

	public function test_literal_ofXMLValuesInAttributes():Void
	{
		// AIR 32: <a c={l}/> with l = <l><i>1</i><i>2</i></l>.i is <a c="&lt;i>1&lt;/i>&#xA;&lt;i>2&lt;/i>"/>;
		// with y = <b>t</b> it is <a c="t"/>, with y = <b><c/></b> <a c="&lt;b>&lt;c/>&lt;/b>"/>
		var list = new XML("<l><i>1</i><i>2</i></l>").child("i");
		Assert.equals("<a c=\"&lt;i>1&lt;/i>&#xA;&lt;i>2&lt;/i>\"/>", attributeLiteral(list).toXMLString());
		Assert.equals("<a c=\"t\"/>", attributeLiteral(new XML("<b>t</b>")).toXMLString());
		Assert.equals("<a c=\"&lt;b>&lt;c/>&lt;/b>\"/>", attributeLiteral(new XML("<b><c/></b>")).toXMLString());
	}

	public function test_literal_ofOtherValues():Void
	{
		// AIR 32: <a c={0.1 + 0.2}>{1e21}</a> is <a c="0.30000000000000004">1e+21</a>; with null,
		// <a c="null">null</a>; <a c={true}>{false}</a> is <a c="true">false</a>
		Assert.equals("<a c=\"0.30000000000000004\">1e+21</a>", literal(0.1 + 0.2, 1e21).toXMLString());
		Assert.equals("<a c=\"null\">null</a>", literal(null, null).toXMLString());
		Assert.equals("<a c=\"true\">false</a>", literal(true, false).toXMLString());
	}

	public function test_literal_ofXMLList():Void
	{
		// AIR 32 does not escape {s} in an XMLList literal (ASC 2.0 writes String(s) as it is,
		// so <><a c={s}/></> with s = 'x"y<z' fails to parse); the markup an escaped literal
		// gives is parsed as AIR 32 parses it: new XMLList("<a>&lt;i/&gt;</a><b/>&lt;i/&gt;") has
		// 3 items, the last a text node, written <a>&lt;i/&gt;</a>, <b/> and &lt;i/&gt;; and
		// new XMLList("<a c=\"x&quot;y&lt;z\"/>t") has 2, with x.@c x"y<z
		var s = "<i/>";
		var list = new XMLList("<a>" + XML.escapeElementValue(s) + "</a><b/>" + XML.escapeElementValue(s));
		Assert.equals(3, list.length());
		Assert.equals("text", list[2].nodeKind());
		Assert.equals("<a>&lt;i/&gt;</a>\n<b/>\n&lt;i/&gt;", list.toXMLString());

		var withAttribute = new XMLList("<a c=\"" + XML.escapeAttributeValue("x\"y<z") + "\"/>t");
		Assert.equals(2, withAttribute.length());
		Assert.equals("x\"y<z", withAttribute[0].attribute("c").toString());
		Assert.equals("<a c=\"x&quot;y&lt;z\"/>\nt", withAttribute.toXMLString());
	}

	private static function literal(attribute:Dynamic, content:Dynamic):XML
	{
		return new XML("<a c=\"" + XML.escapeAttributeValue(attribute) + "\">" + XML.escapeElementValue(content) + "</a>");
	}

	private static function attributeLiteral(value:Dynamic):XML
	{
		return new XML("<a c=\"" + XML.escapeAttributeValue(value) + "\"/>");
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

		// AIR 32: String(v) for more values gives these; it gives 9.881312916824931e-324 for 1e-323
		// and 1e+308 for 8.98846567431158e307, which do not read back, and those are left out
		var more:Array<Float> = [1e100, 1.5e300, 0.7, 2 / 3, 1e-300, 123.456, 5e-7, 1e-5, 1.25e-7, 4.35, 1e22, 1152921504606846976.0,
			9.999999999999999e22, 0.9999999999999999, 99.99999999999999, 1e-6 * 9.99, 7e-10, 1234567890123.4567, 0.000999, 3e21, 1 / 7, 1e16,
			12345678901234567.0, 0.30000000000000004, 2.2250738585072014e-308];
		var moreTexts = [
			"1e+100", "1.5e+300", "0.7", "0.6666666666666666", "1e-300", "123.456", "5e-7", "0.00001", "1.25e-7", "4.35", "1e+22",
			"1152921504606847000", "1e+23", "0.9999999999999999", "99.99999999999999", "0.00000999", "7e-10", "1234567890123.4568", "0.000999",
			"3e+21", "0.14285714285714285", "10000000000000000", "12345678901234568", "0.30000000000000004", "2.2250738585072014e-308"
		];
		for (i in 0...more.length)
		{
			Assert.equals(moreTexts[i], new XML(more[i]).toString());
			Assert.equals(moreTexts[i], new XML(-more[i]).toString().substr(1));
			Assert.equals("-", new XML(-more[i]).toString().charAt(0));
		}

		// AIR 32: String(Math.pow(2, -44)), String(Math.pow(2, -77)) and String(Math.pow(2, -97)) are
		// 5.684341886080802e-14, 6.617444900424222e-24 and 6.310887241768095e-30, which round to
		// 16 digits away from the nearer candidate, since a power of 2 is closer to the number below
		// it; and 9.876543210987654e200 and 3.141592653589793e160 are written as they are
		var powers = [Math.pow(2, -44), Math.pow(2, -77), Math.pow(2, -97), 9.876543210987654e200, 3.141592653589793e160];
		var powerTexts = ["5.684341886080802e-14", "6.617444900424222e-24", "6.310887241768095e-30", "9.876543210987654e+200", "3.141592653589793e+160"];
		for (i in 0...powers.length)
		{
			Assert.equals(powerTexts[i], new XML(powers[i]).toString());
		}

		// AIR 32: new XML(v) of NaN, Infinity and -Infinity is NaN, Infinity and -Infinity, and of a
		// negative value its text after a minus sign (-1e+100, -0.7, -2.2250738585072014e-308,
		// -1152921504606847000)
		Assert.equals("NaN", new XML(Math.NaN).toString());
		Assert.equals("Infinity", new XML(Math.POSITIVE_INFINITY).toString());
		Assert.equals("-Infinity", new XML(Math.NEGATIVE_INFINITY).toString());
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

		// AIR 32: x.@c[0] = 0.1 + 0.2 on <a c="1"/> gives <a c="0.30000000000000004"/>
		var t = new XML("<a c=\"1\"/>");
		t.attribute("c")[0] = 0.1 + 0.2;
		Assert.equals("<a c=\"0.30000000000000004\"/>", t.toXMLString());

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

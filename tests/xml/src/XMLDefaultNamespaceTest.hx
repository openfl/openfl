package;

#if !flash
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
import openfl.xml._internal.E4XNode;
import utest.Assert;
import utest.Test;

// E4XNode.defaultNamespace, which compiled ActionScript 3.0 code sets for
// `default xml namespace = ns`. Every expected value is what AIR 32
// (air-oracle) gives for the same ActionScript, compiled with ASC 2.0, with
// XML.prettyPrinting = false and the statement run where these set the URI.
class XMLDefaultNamespaceTest extends Test
{
	private static inline var SOURCE = "<a xmlns=''><b>0</b><b xmlns='U'>1</b><b xmlns='P'>2</b><c><b xmlns='U'>3</b></c></a>";

	public function setup():Void
	{
		XML.setSettings(XML.defaultSettings());
		XML.prettyPrinting = false;
		E4XNode.defaultNamespace = "";
	}

	public function teardown():Void
	{
		E4XNode.defaultNamespace = "";
		XML.setSettings(XML.defaultSettings());
	}

	public function test_defaultNamespace_isEmptyAtFirst():Void
	{
		E4XNode.defaultNamespace = null;
		Assert.equals("", E4XNode.defaultNamespace);
		E4XNode.defaultNamespace = "U";
		Assert.equals("U", E4XNode.defaultNamespace);
	}

	public function test_parse():Void
	{
		// AIR 32: <a c="1"><b/></a> is in U, x.b has 1 item, x.@c 1, and it is written
		// <a c="1" xmlns="U"><b/></a>
		E4XNode.defaultNamespace = "U";
		var x = new XML("<a c=\"1\"><b/></a>");
		Assert.equals("U", x.name().uri);
		Assert.equals(1, (x.getProperty("b") : XMLList).length());
		Assert.equals(1, (x.getProperty("c", true) : XMLList).length());
		Assert.equals("<a c=\"1\" xmlns=\"U\"><b/></a>", x.toXMLString());

		// AIR 32: new XML("<z><y/></z>"), XML("<z/>") and new XMLList("<z/>")[0] are in U
		Assert.equals("U", new XML("<z><y/></z>").name().uri);
		Assert.equals("U", XML.convert("<z/>").name().uri);
		Assert.equals("U", new XMLList("<z/>")[0].name().uri);
	}

	public function test_parse_keepsWhatMarkupBinds():Void
	{
		// AIR 32: <p:a xmlns:p="P"><b/></p:a> has b in U, written <p:a xmlns:p="P"><b xmlns="U"/></p:a>;
		// <a xmlns=""><b/></a> is in no namespace, and the name of its b is b
		E4XNode.defaultNamespace = "U";
		var x = new XML("<p:a xmlns:p=\"P\"><b/></p:a>");
		Assert.equals("U", x.child("b").name().uri);
		Assert.equals("<p:a xmlns:p=\"P\"><b xmlns=\"U\"/></p:a>", x.toXMLString());
		var y = new XML("<a xmlns=\"\"><b/></a>");
		Assert.equals("", y.name().uri);
		Assert.equals("b", Std.string(y.child("b").name()));
	}

	public function test_qname():Void
	{
		// AIR 32: new QName("q"), new QName() and new QName(undefined) are in U; new QName("*") and
		// new QName(null, "q") have a null URI; new QName("", "q") and a copy of new QName("", "b")
		// have the URI ""
		E4XNode.defaultNamespace = "U";
		Assert.equals("U", new QName("q").uri);
		Assert.equals("U", new QName().uri);
		Assert.isNull(new QName("*").uri);
		Assert.isNull(new QName(null, "q").uri);
		Assert.equals("", new QName("", "q").uri);
		Assert.equals("", new QName(new QName("", "b")).uri);
	}

	public function test_names_matchTheDefaultNamespaceOrNone():Void
	{
		// AIR 32, y = new XML(SOURCE), with no default namespace: y.b, y.child("b"),
		// y.descendants("b"), y..b and y.elements("b") are 0, the b in no namespace
		var y = new XML(SOURCE);
		Assert.equals("0", Std.string(y.getProperty("b")));
		Assert.equals("0", y.child("b").toString());
		Assert.equals("0", y.descendants("b").toString());
		Assert.equals("0", y.getDescendants("b").toString());
		Assert.equals("0", y.elements("b").toString());

		// AIR 32, then with U: y.b and y.child("b") are <b>0</b> and <b xmlns="U">1</b>,
		// y.descendants("b") and y..b add <b xmlns="U">3</b>; y.elements("b") is 0; "b" in y and
		// y.hasOwnProperty("b") are true
		E4XNode.defaultNamespace = "U";
		Assert.equals("<b>0</b>\n<b xmlns=\"U\">1</b>", (y.getProperty("b") : XMLList).toXMLString());
		Assert.equals("<b>0</b>\n<b xmlns=\"U\">1</b>", y.child("b").toXMLString());
		Assert.equals("<b>0</b>\n<b xmlns=\"U\">1</b>\n<b xmlns=\"U\">3</b>", y.descendants("b").toXMLString());
		Assert.equals("<b>0</b>\n<b xmlns=\"U\">1</b>\n<b xmlns=\"U\">3</b>", y.getDescendants("b").toXMLString());
		Assert.equals("0", y.elements("b").toString());
		Assert.isTrue(y.hasProperty("b"));
		Assert.isTrue(y.hasOwnProperty("b"));

		// AIR 32, with P: y.b, y.child("b"), y.descendants("b"), y..b and y["b"] are <b>0</b> and
		// <b xmlns="P">2</b>, and y.c.b is empty; y.* and y.child("*") have 4 items
		E4XNode.defaultNamespace = "P";
		Assert.equals("<b>0</b>\n<b xmlns=\"P\">2</b>", (y.getProperty("b") : XMLList).toXMLString());
		Assert.equals("<b>0</b>\n<b xmlns=\"P\">2</b>", y.child("b").toXMLString());
		Assert.equals("<b>0</b>\n<b xmlns=\"P\">2</b>", y.descendants("b").toXMLString());
		Assert.equals(0, y.child("c").child("b").length());
		Assert.equals(4, (y.getProperty("*") : XMLList).length());
		Assert.equals(4, y.child("*").length());

		// AIR 32, with U: y.c.b of a list is 3
		E4XNode.defaultNamespace = "U";
		Assert.equals("3", Std.string((y.child("c") : XMLList).getProperty("b")));
	}

	public function test_qnames_ofTheMethods():Void
	{
		// AIR 32, x = <a xmlns:p="P"><b>0</b><p:b>1</p:b></a> made before P: x.child(new QName("b"))
		// is 1, x.child("b") both, x.child(new QName("P", "b")) 1
		var x = new XML("<a xmlns:p=\"P\"><b>0</b><p:b>1</p:b></a>");
		E4XNode.defaultNamespace = "P";
		Assert.equals("1", x.child(new QName("b")).toString());
		Assert.equals(2, x.child("b").length());
		Assert.equals("1", x.child(new QName("P", "b")).toString());

		// AIR 32, y = new XML(SOURCE) made before U: y.child(new QName("b")) and y[new QName("b")] are 1
		E4XNode.defaultNamespace = "";
		var y = new XML(SOURCE);
		E4XNode.defaultNamespace = "U";
		Assert.equals("1", y.child(new QName("b")).toString());
		Assert.equals("1", Std.string(y.getProperty(new QName("b"))));
	}

	public function test_qnames_ofDescendantsAndReplace():Void
	{
		// AIR 32, x = <a xmlns:p="P"><b>0</b><p:b>1</p:b><c><b>2</b><p:b>3</p:b></c></a> made before P:
		// x.descendants("b") has all four, x.descendants(new QName("b")) the two in P, x.elements("b")
		// is 0, and x.replace("b", "r") gives <a xmlns:p="P"><b>0</b>r<c><b>2</b><p:b>3</p:b></c></a>
		var x = new XML("<a xmlns:p=\"P\"><b>0</b><p:b>1</p:b><c><b>2</b><p:b>3</p:b></c></a>");
		E4XNode.defaultNamespace = "P";
		Assert.equals("0,1 P,2,3 P", describe(x.descendants("b")));
		Assert.equals("1 P,3 P", describe(x.descendants(new QName("b"))));
		Assert.equals("0", x.elements("b").toString());
		x.replace("b", "r");
		Assert.equals("<a xmlns:p=\"P\"><b>0</b>r<c><b>2</b><p:b>3</p:b></c></a>", x.toXMLString());
	}

	public function test_attributes():Void
	{
		// AIR 32, y = new XML("<a xmlns:u='U' c='0' u:c='1'/>") with U: y.@c is 01,
		// y.attribute("c") 1, "@c" in y true
		var y = new XML("<a xmlns:u='U' c='0' u:c='1'/>");
		E4XNode.defaultNamespace = "U";
		Assert.equals("01", Std.string(y.getProperty("c", true)));
		Assert.equals("01", Std.string(y.getProperty("@c")));
		Assert.equals("1", y.attribute("c").toString());
		Assert.isTrue(y.hasProperty("@c"));

		// AIR 32, x = <a xmlns:p="P" c="0" p:c="1"/> made before P: x.attribute("c") is 1,
		// x.attribute(new QName("P", "c")) 1, x.@c 01
		E4XNode.defaultNamespace = "";
		var x = new XML("<a xmlns:p=\"P\" c=\"0\" p:c=\"1\"/>");
		E4XNode.defaultNamespace = "P";
		Assert.equals("1", x.attribute("c").toString());
		Assert.equals("1", x.attribute(new QName("P", "c")).toString());
		Assert.equals("01", Std.string(x.getProperty("c", true)));
	}

	public function test_wildcards_ofTheMethods_matchEveryNamespace():Void
	{
		// AIR 32: x.attribute("*") of <a xmlns:p="P" c="1" p:c="2"/> has 2 items, and
		// x.elements("*") of <a xmlns:p="P"><b/><p:b/>t</a> 2
		Assert.equals(2, new XML("<a xmlns:p=\"P\" c=\"1\" p:c=\"2\"/>").attribute("*").length());
		Assert.equals(2, new XML("<a xmlns:p=\"P\"><b/><p:b/>t</a>").elements("*").length());
	}

	public function test_delete():Void
	{
		// AIR 32, y = new XML(SOURCE) with U: delete y.b gives
		// <a><b xmlns="P">2</b><c><b xmlns="U">3</b></c></a>
		var y = new XML(SOURCE);
		E4XNode.defaultNamespace = "U";
		y.deleteProperty("b");
		Assert.equals("<a><b xmlns=\"P\">2</b><c><b xmlns=\"U\">3</b></c></a>", y.toXMLString());

		// AIR 32: with y = <a xmlns="U"><b/></a>, "b" in y and y.hasOwnProperty("b") are true and
		// delete y.b gives <a xmlns="U"/>
		var z = new XML("<a xmlns=\"U\"><b/></a>");
		Assert.isTrue(z.hasProperty("b"));
		Assert.isTrue(z.hasOwnProperty("b"));
		z.deleteProperty("b");
		Assert.equals("<a xmlns=\"U\"/>", z.toXMLString());
	}

	public function test_put():Void
	{
		// AIR 32, y = new XML(SOURCE) with U: y.b = "v" gives
		// <a><b>v</b><b xmlns="P">2</b><c><b xmlns="U">3</b></c></a>
		var y = new XML(SOURCE);
		E4XNode.defaultNamespace = "U";
		y.setProperty("b", "v");
		Assert.equals("<a><b>v</b><b xmlns=\"P\">2</b><c><b xmlns=\"U\">3</b></c></a>", y.toXMLString());
	}

	public function test_put_createsInTheDefaultNamespace():Void
	{
		// AIR 32: with U, x = <a/>; x.c = "v" gives <a xmlns="U"><c>v</c></a>, and x.c has 1 item;
		// on y = <a/> made before, y.c = "v" gives <a><c xmlns="U">v</c></a>
		var y = new XML("<a/>");
		var z = new XML("<a><b/></a>");
		E4XNode.defaultNamespace = "U";
		var x = new XML("<a/>");
		x.setProperty("c", "v");
		Assert.equals("<a xmlns=\"U\"><c>v</c></a>", x.toXMLString());
		Assert.equals(1, (x.getProperty("c") : XMLList).length());
		y.setProperty("c", "v");
		Assert.equals("<a><c xmlns=\"U\">v</c></a>", y.toXMLString());

		// AIR 32: on y = <a><b/></a> made before, y.b.c = "v" gives <a><b><c xmlns="U">v</c></b></a>
		(z.getProperty("b") : XMLList).setProperty("c", "v");
		Assert.equals("<a><b><c xmlns=\"U\">v</c></b></a>", z.toXMLString());
	}

	public function test_put_ofAttributes_isInNoNamespace():Void
	{
		// AIR 32: with U, x = <a c="1"/>; x.@d = "2" gives <a c="1" d="2" xmlns="U"/>, x.@c has
		// 1 item; on x = new XML("<a/>") made before, x.@c = "1"; x.d = "2" gives
		// <a c="1"><d xmlns="U">2</d></a>, x.attribute("c") has none and x.@c 1
		E4XNode.defaultNamespace = "U";
		var x = new XML("<a c=\"1\"/>");
		x.setProperty("d", "2", true);
		Assert.equals("<a c=\"1\" d=\"2\" xmlns=\"U\"/>", x.toXMLString());
		Assert.equals(1, (x.getProperty("c", true) : XMLList).length());

		E4XNode.defaultNamespace = "";
		var y = new XML("<a/>");
		E4XNode.defaultNamespace = "U";
		y.setProperty("c", "1", true);
		y.setProperty("d", "2");
		Assert.equals("<a c=\"1\"><d xmlns=\"U\">2</d></a>", y.toXMLString());
		Assert.equals(0, y.attribute("c").length());
		Assert.equals(1, (y.getProperty("@c") : XMLList).length());

		// AIR 32: y = <e><f/></e> made with U is <e xmlns="U"><f/></e>, y.f and y.child("f") have
		// 1 item, y.elements("f") none, y.descendants("f") 1
		var z = new XML("<e><f/></e>");
		Assert.equals("<e xmlns=\"U\"><f/></e>", z.toXMLString());
		Assert.equals(1, (z.getProperty("f") : XMLList).length());
		Assert.equals(1, z.child("f").length());
		Assert.equals(0, z.elements("f").length());
		Assert.equals(1, z.descendants("f").length());
	}

	public function test_otherMethods():Void
	{
		// AIR 32, with U: <a><b/></a> made with U has no elements("b") and no
		// processingInstructions("b"); new XML("<a xmlns=''/>").setName("z") puts it in U;
		// new XML("<a xmlns=''><b/></a>").appendChild("s") gives <a><b/><b>s</b></a>
		E4XNode.defaultNamespace = "U";
		var x = new XML("<a><b/></a>");
		Assert.equals(0, x.elements("b").length());
		Assert.equals(0, x.processingInstructions("b").length());
		var y = new XML("<a xmlns=''/>");
		y.setName("z");
		Assert.equals("U", y.name().uri);
		var z = new XML("<a xmlns=''><b/></a>");
		z.appendChild("s");
		Assert.equals("<a><b/><b>s</b></a>", z.toXMLString());

		// AIR 32: y.* of <a><b/>t</a> made before U has 2 items, and y[0] === y
		E4XNode.defaultNamespace = "";
		var w = new XML("<a><b/>t</a>");
		E4XNode.defaultNamespace = "U";
		Assert.equals(2, (w.getProperty("*") : XMLList).length());
		Assert.isTrue(w.getProperty(0) == (w : E4XNode));
	}

	private static function describe(list:XMLList):String
	{
		var items = [];
		for (item in list)
		{
			var uri = item.name().uri;
			items.push(uri == "" ? item.toString() : item.toString() + " " + uri);
		}
		return items.join(",");
	}
}
#end

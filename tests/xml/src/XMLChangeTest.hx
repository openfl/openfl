package;

import openfl.errors.TypeError;
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
#if !flash
import openfl.xml._internal.IE4XObject;
#end
import utest.Assert;
import utest.Test;

// What a change to XML does to the nodes it takes and to the names it is
// given. Every expected value is what AIR 32 gives, which runs these tests too.
class XMLChangeTest extends Test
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

	// x[name], as ActionScript has it
	private static function get(xml:Dynamic, name:Dynamic):Dynamic
	{
		#if flash
		return untyped xml[name];
		#else
		return (xml : IE4XObject).getProperty(name);
		#end
	}

	// x[name] = value
	private static function put(xml:Dynamic, name:Dynamic, value:Dynamic):Void
	{
		#if flash
		untyped xml[name] = value;
		#else
		(xml : IE4XObject).setProperty(name, value);
		#end
	}

	private static function first(xml:XML, name:String):XML
	{
		return get(get(xml, name), 0);
	}

	public function test_appendChild_moves():Void
	{
		var from = new XML("<a>t<b/><c/></a>");
		var to = new XML("<x><y/></x>");
		var node = first(from, "b");
		to.appendChild(node);
		Assert.equals("<a>t<c/></a>", from.toXMLString());
		Assert.equals("<x><y/><b/></x>", to.toXMLString());
		Assert.equals("x", node.parent().localName());
		Assert.equals(1, node.childIndex());

		// a text too
		to.appendChild(first(from, "*"));
		Assert.equals("<a><c/></a>", from.toXMLString());
		Assert.equals("<x><y/><b/>t</x>", to.toXMLString());
	}

	public function test_appendChild_ofItsOwn():Void
	{
		var xml = new XML("<a><b/><c/><d/></a>");
		xml.appendChild(first(xml, "b"));
		Assert.equals("<a><c/><d/><b/></a>", xml.toXMLString());
		Assert.equals(2, first(xml, "b").childIndex());
		xml.prependChild(first(xml, "d"));
		Assert.equals("<a><d/><c/><b/></a>", xml.toXMLString());
	}

	public function test_insertChild_moves():Void
	{
		var from = new XML("<a>t<b/><c/></a>");
		var to = new XML("<x><y/></x>");
		to.insertChildAfter(first(to, "y"), first(from, "b"));
		to.insertChildBefore(first(to, "y"), first(from, "c"));
		to.prependChild(first(from, "*"));
		Assert.equals("<a/>", from.toXMLString());
		Assert.equals("<x>t<c/><y/><b/></x>", to.toXMLString());
	}

	public function test_insertChild_ofItsOwn():Void
	{
		var xml = new XML("<a><b/><c/><d/></a>");
		xml.insertChildAfter(first(xml, "c"), first(xml, "b"));
		Assert.equals("<a><c/><b/><d/></a>", xml.toXMLString());
		xml.insertChildBefore(first(xml, "c"), first(xml, "d"));
		Assert.equals("<a><d/><c/><b/></a>", xml.toXMLString());
		xml.insertChildAfter(null, first(xml, "b"));
		Assert.equals("<a><b/><d/><c/></a>", xml.toXMLString());
		xml.insertChildBefore(null, first(xml, "b"));
		Assert.equals("<a><d/><c/><b/></a>", xml.toXMLString());
	}

	public function test_insertChild_whereNothingIs():Void
	{
		// the node leaves its parent before the place is looked for
		var from = new XML("<a><b/></a>");
		var to = new XML("<x><y/></x>");
		to.insertChildAfter(new XML("<z/>"), first(from, "b"));
		Assert.equals("<a/>", from.toXMLString());
		Assert.equals("<x><y/></x>", to.toXMLString());
	}

	public function test_appendChild_list_staysToo():Void
	{
		// what a list holds is not taken from its parent, though it gets another
		var from = new XML("<a><b/><c/></a>");
		var to = new XML("<x/>");
		to.appendChild(new XML("<y/>"));
		to.appendChild(from.children());
		Assert.equals("<a><b/><c/></a>", from.toXMLString());
		Assert.equals("<x><y/><b/><c/></x>", to.toXMLString());
		Assert.equals("x", first(from, "b").parent().localName());

		to = new XML("<x/>");
		to.prependChild(from.child("c"));
		Assert.equals("<a><b/><c/></a>", from.toXMLString());
	}

	public function test_attribute_staysToo():Void
	{
		var xml = new XML("<a k=\"1\"/>");
		xml.appendChild(first(xml, "@k"));
		Assert.equals("<a k=\"1\">1</a>", xml.toXMLString());
	}

	public function test_replace_copies():Void
	{
		var from = new XML("<a><b/></a>");
		var to = new XML("<x><y/></x>");
		to.replace("y", first(from, "b"));
		Assert.equals("<a><b/></a>", from.toXMLString());
		Assert.equals("<x><b/></x>", to.toXMLString());
		to.setChildren(first(from, "b"));
		Assert.equals("<a><b/></a>", from.toXMLString());
		Assert.isFalse(first(from, "b").parent() == first(to, "b").parent());
	}

	public function test_appendChild_ancestor():Void
	{
		var xml = new XML("<a><b><c/></b></a>");
		var node = first(xml, "b");
		try
		{
			first(node, "c").appendChild(node);
			Assert.fail();
		}
		catch (e:TypeError)
		{
			Assert.equals(1118, e.errorID);
		}
		Assert.equals("<a/>", xml.toXMLString());
	}

	public function test_put_listOfOneText():Void
	{
		var xml = new XML("<a k=\"7\"><b n=\"1\"><c/></b><b/></a>");
		put(xml, "b", new XMLList("s"));
		Assert.equals("<a k=\"7\"><b n=\"1\">s</b></a>", xml.toXMLString());
		// x.b = x.@k, and a name that is not there
		put(xml, "b", xml.attribute("k"));
		put(xml, "d", xml.attribute("k"));
		Assert.equals("<a k=\"7\"><b n=\"1\">7</b><d>7</d></a>", xml.toXMLString());
		put(xml, "b", new XMLList("s<c/>"));
		Assert.equals("<a k=\"7\">s<c/><d>7</d></a>", xml.toXMLString());
		put(xml, "*", new XMLList("t"));
		Assert.equals("<a k=\"7\">t</a>", xml.toXMLString());
	}

	public function test_qnameOfAnAttribute():Void
	{
		// a QName whose local name starts with "@" names an attribute
		var xml = new XML("<a p:k=\"1\" k=\"2\" xmlns:p=\"u\"><k>3</k></a>");
		Assert.equals("1", (get(xml, new QName("u", "@k")) : XMLList).toXMLString());
		Assert.equals("2", (get(xml, new QName("@k")) : XMLList).toXMLString());
		Assert.equals("2", (get(xml, new QName("", "@k")) : XMLList).toXMLString());
		Assert.equals("1", (get(xml, new QName("u", "@*")) : XMLList).toXMLString());
		Assert.equals("1\n2", (get(xml, new QName("@*")) : XMLList).toXMLString());
		Assert.equals("3", (get(xml, new QName("k")) : XMLList).toString());

		put(xml, new QName("u", "@k"), 5);
		put(xml, new QName("@k"), 6);
		put(xml, new QName("@n"), 7);
		Assert.equals("<a p:k=\"5\" k=\"6\" n=\"7\" xmlns:p=\"u\"><k>3</k></a>", xml.toXMLString());
	}

	public function test_child_qnameOfAnAttribute():Void
	{
		// the methods look in the namespace of the name and in none, as they do for an element
		var xml = new XML("<a p:k=\"1\" k=\"2\" xmlns:p=\"u\"/>");
		Assert.equals("1\n2", xml.child(new QName("u", "@k")).toXMLString());
		Assert.equals("2", xml.child(new QName("@k")).toXMLString());
		Assert.equals("1\n2", xml.descendants(cast new QName("u", "@k")).toXMLString());
		Assert.equals("2", xml.descendants(cast new QName("@k")).toXMLString());
		Assert.equals("", xml.attribute(cast new QName("@k")).toXMLString());
	}
}

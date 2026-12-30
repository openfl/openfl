package;

import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.xml.XML;
import openfl.xml.XMLList;
#if !flash
import openfl.xml._internal.IE4XObject;
#end
import utest.Assert;
import utest.Test;

// XML.setNotification() and XML.notification(). Every expected value is what
// AIR 32 gives, which runs these tests too.
class XMLNotificationTest extends Test
{
	private var log:Array<String>;

	public function setup():Void
	{
		XML.setSettings(XML.defaultSettings());
		XML.prettyPrinting = false;
		log = [];
	}

	public function teardown():Void
	{
		XML.setSettings(XML.defaultSettings());
	}

	private static function get(xml:Dynamic, name:Dynamic):Dynamic
	{
		#if flash
		return untyped xml[name];
		#else
		return (xml : IE4XObject).getProperty(name);
		#end
	}

	private static function put(xml:Dynamic, name:Dynamic, value:Dynamic):Void
	{
		#if flash
		untyped xml[name] = value;
		#else
		(xml : IE4XObject).setProperty(name, value);
		#end
	}

	private static function remove(xml:Dynamic, name:Dynamic):Void
	{
		#if flash
		untyped __delete__(xml, name);
		#else
		(xml : IE4XObject).deleteProperty(name);
		#end
	}

	private static function first(xml:XML, name:String):XML
	{
		return get(get(xml, name), 0);
	}

	private static function setNotification(xml:XML, f:Dynamic):Dynamic
	{
		#if flash
		return (cast xml : NotifyingXML).setNotification(f);
		#else
		return xml.setNotification(f);
		#end
	}

	private static function notification(xml:XML):Dynamic
	{
		#if flash
		return (cast xml : NotifyingXML).notification();
		#else
		return xml.notification();
		#end
	}

	private static function isXML(value:Dynamic):Bool
	{
		var type:Dynamic = #if flash flash.xml.XML #else openfl.xml._internal.E4XNode #end;
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (value, type);
	}

	private static function isList(value:Dynamic):Bool
	{
		var type:Dynamic = #if flash flash.xml.XMLList #else openfl.xml._internal.E4XList #end;
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (value, type);
	}

	private static function isA(value:Dynamic, type:Dynamic):Bool
	{
		return #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (value, type);
	}

	private static function write(value:Dynamic):String
	{
		if (value == null) return "-";
		if (isXML(value))
		{
			var xml:XML = value;
			return xml.toXMLString();
		}
		if (isList(value))
		{
			var list:XMLList = value;
			return "list " + list.toXMLString().split("\n").join("");
		}
		if (isA(value, Namespace))
		{
			var ns:Namespace = value;
			return ns.prefix + "=" + ns.uri;
		}
		if (isA(value, QName))
		{
			var name:QName = value;
			return "{" + name.uri + "}" + name.localName;
		}
		return "'" + value + "'";
	}

	// what the function hears of a change: the kind, the XML that changed, the value and the detail
	private function listen(xml:XML, who:String = ""):Void
	{
		setNotification(xml, function(own:Dynamic, kind:Dynamic, target:Dynamic, value:Dynamic, detail:Dynamic):Void
		{
			log.push(who + kind + " " + write(target) + " " + write(value) + " " + write(detail));
		});
	}

	private function hears(markup:String, change:XML->Void, expected:Array<String>, after:String, ?pos:haxe.PosInfos):Void
	{
		var xml = new XML(markup);
		log = [];
		listen(xml);
		change(xml);
		Assert.equals(expected.join("\n"), log.join("\n"), null, pos);
		Assert.equals(after, xml.toXMLString(), null, pos);
	}

	public function test_function():Void
	{
		var xml = new XML("<a k=\"1\">t<b/></a>");
		Assert.isNull(notification(xml));
		var heard:Array<Dynamic> = null;
		var f:Dynamic = function(own:Dynamic, kind:Dynamic, target:Dynamic, value:Dynamic, detail:Dynamic):Void
		{
			heard = [own, kind, target, value, detail];
		};
		Assert.isTrue(setNotification(xml, f) == null);
		Assert.isTrue(notification(xml) == f);
		Assert.isNull(notification(first(xml, "b")));

		put(first(xml, "b"), "@n", 2);
		Assert.isTrue(heard[0] == xml);
		Assert.equals("attributeAdded", heard[1]);
		Assert.isTrue(heard[2] == first(xml, "b"));
		Assert.equals("n", heard[3]);
		Assert.equals("2", heard[4]);

		heard = null;
		setNotification(xml, null);
		Assert.isNull(notification(xml));
		put(xml, "@n", 2);
		Assert.isNull(heard);

		// only an element keeps one
		setNotification(first(xml, "@k"), f);
		Assert.isNull(notification(first(xml, "@k")));
		setNotification(first(xml, "*"), f);
		Assert.isNull(notification(first(xml, "*")));
	}

	public function test_copy():Void
	{
		var xml = new XML("<a><b/></a>");
		listen(xml);
		listen(first(xml, "b"));
		var copy = xml.copy();
		Assert.isNull(notification(copy));
		Assert.isNull(notification(first(copy, "b")));
		put(copy, "@k", 1);
		Assert.equals(0, log.length);
	}

	public function test_order():Void
	{
		var xml = new XML("<a><b><c/></b></a>");
		var b = first(xml, "b");
		var c = first(b, "c");
		listen(xml, "a ");
		listen(b, "b ");
		listen(c, "c ");
		put(c, "@k", 1);
		put(b, "@k", 2);
		Assert.equals([
			"c attributeAdded <c k=\"1\"/> 'k' '1'",
			"b attributeAdded <c k=\"1\"/> 'k' '1'",
			"a attributeAdded <c k=\"1\"/> 'k' '1'",
			"b attributeAdded <b k=\"2\"><c k=\"1\"/></b> 'k' '2'",
			"a attributeAdded <b k=\"2\"><c k=\"1\"/></b> 'k' '2'"
		].join("\n"), log.join("\n"));
	}

	public function test_afterItLeft():Void
	{
		// b still has its function, but nothing above it any more
		var xml = new XML("<a><b/></a>");
		var b = first(xml, "b");
		listen(xml, "a ");
		listen(b, "b ");
		remove(xml, "b");
		put(b, "@k", 1);
		Assert.equals("a nodeRemoved <a/> <b/> -\nb attributeAdded <b k=\"1\"/> 'k' '1'", log.join("\n"));

		// a node that is moved is heard of where it goes
		xml = new XML("<a><b/></a>");
		var other = new XML("<x/>");
		listen(xml, "a ");
		listen(other, "x ");
		log = [];
		other.appendChild(first(xml, "b"));
		Assert.equals("x nodeAdded <x><b/></x> <b/> -", log.join("\n"));
		Assert.equals("<a/>", xml.toXMLString());
	}

	public function test_errorOfAFunction():Void
	{
		// the ones above are not called, and the change stays
		var xml = new XML("<a><b/></a>");
		listen(xml);
		setNotification(first(xml, "b"), function(own:Dynamic, kind:Dynamic, target:Dynamic, value:Dynamic, detail:Dynamic):Void
		{
			throw new openfl.errors.RangeError("no", 9);
		});
		try
		{
			put(first(xml, "b"), "@k", 1);
			Assert.fail();
		}
		catch (e:openfl.errors.RangeError)
		{
			Assert.equals(9, e.errorID);
		}
		Assert.equals(0, log.length);
		Assert.equals("<a><b k=\"1\"/></a>", xml.toXMLString());
	}

	public function test_changeInAFunction():Void
	{
		var xml = new XML("<a/>");
		var count = 0;
		setNotification(xml, function(own:Dynamic, kind:Dynamic, target:Dynamic, value:Dynamic, detail:Dynamic):Void
		{
			log.push(kind + " " + write(value));
			if (count++ < 2) put(own, "@k" + count, count);
		});
		xml.appendChild(new XML("<c/>"));
		Assert.equals("nodeAdded <c/>\nattributeAdded 'k1'\nattributeAdded 'k2'", log.join("\n"));
		Assert.equals("<a k1=\"1\" k2=\"2\"><c/></a>", xml.toXMLString());
	}

	// The list of the children is gone through while the function takes one of them away
	public function test_removeInAFunction():Void
	{
		var hearsAndRemoves = function(markup:String, child:Dynamic, change:XML->Void, kinds:String, after:String):Void
		{
			var xml = new XML(markup);
			log = [];
			setNotification(xml, function(own:Dynamic, kind:Dynamic, target:Dynamic, value:Dynamic, detail:Dynamic):Void
			{
				log.push(kind);
				if (log.length > 1) return;
				if (child == "first") remove(get(own, "*"), 0);
				else remove(own, child);
			});
			change(xml);
			Assert.equals(kinds, log.join(" "));
			Assert.equals(after, xml.toXMLString());
		}
		var replace = function(xml:XML) xml.replace("b", new XML("<n/>"));
		hearsAndRemoves("<a><b>1</b><c/><b>2</b><d/></a>", "d", replace, "nodeRemoved nodeRemoved nodeChanged", "<a><n/><c/></a>");
		hearsAndRemoves("<a><b>1</b><c/><b>2</b><d/></a>", "first", replace, "nodeRemoved nodeRemoved nodeChanged", "<a><n/><d/></a>");

		var set = function(xml:XML) put(xml, "b", "v");
		hearsAndRemoves("<a><b>1</b><c/><b>2</b><b>3</b><d/></a>", "d", set, "nodeRemoved nodeRemoved nodeRemoved textSet", "<a><b>v</b><c/></a>");
		hearsAndRemoves("<a><b>1</b><c/><b>2</b><b>3</b><d/></a>", "first", set, "nodeRemoved nodeRemoved nodeRemoved textSet",
			"<a><c/><b>v</b></a>");
	}

	public function test_appendChild():Void
	{
		hears("<a/>", function(x) x.appendChild(new XML("<b/>")), ["nodeAdded <a><b/></a> <b/> -"], "<a><b/></a>");
		hears("<a>s</a>", function(x) x.appendChild("t"), ["textSet t 't' -", "nodeAdded <a>st</a> t -"], "<a>st</a>");
		hears("<a><b/></a>", function(x) x.appendChild(5), ["textSet 5 '5' -", "nodeAdded <b>5</b> 5 -"], "<a><b/><b>5</b></a>");
		hears("<a k=\"1\"/>", function(x) x.appendChild(first(x, "@k")), ["textSet 1 '1' -", "nodeAdded <a k=\"1\">1</a> 1 -"], "<a k=\"1\">1</a>");
	}

	public function test_appendChild_list():Void
	{
		// for the first of a list Flash gives an element that was never there
		hears("<a><b k=\"1\"/></a>", function(x) x.appendChild(new XMLList("<c/><d/>")), [
			"nodeChanged <a><b k=\"1\"/><c/><d/></a> <c/> <b/>",
			"nodeAdded <a><b k=\"1\"/><c/><d/></a> <d/> -"
		], "<a><b k=\"1\"/><c/><d/></a>");
		hears("<a><b/></a>", function(x) x.appendChild(new XMLList("")), [], "<a><b/></a>");
	}

	public function test_insert():Void
	{
		hears("<a><b/></a>", function(x) x.prependChild(new XML("<c/>")), ["nodeAdded <a><c/><b/></a> <c/> -"], "<a><c/><b/></a>");
		hears("<a><b/></a>", function(x) x.prependChild("t"), ["textSet t 't' -"], "<a>t<b/></a>");
		hears("<a><b/></a>", function(x) x.prependChild(new XMLList("<c/><d/>")), ["nodeAdded <a><c/><d/><b/></a> list <c/><d/> -"], "<a><c/><d/><b/></a>");
		hears("<a k=\"1\"/>", function(x) x.prependChild(first(x, "@k")), ["textSet 1 '1' -", "nodeAdded <a k=\"1\">1</a> 1 -"], "<a k=\"1\">1</a>");
		hears("<a><b/></a>", function(x) x.insertChildAfter(first(x, "b"), new XML("<c/>")), ["nodeAdded <a><b/><c/></a> <c/> -"], "<a><b/><c/></a>");
		hears("<a><b/></a>", function(x) x.insertChildBefore(first(x, "b"), "t"), ["textSet t 't' -"], "<a>t<b/></a>");
		hears("<a><b/></a>", function(x) x.insertChildBefore(new XML("<b/>"), "t"), [], "<a><b/></a>");
	}

	public function test_replace():Void
	{
		hears("<a><b>t</b></a>", function(x) x.replace("b", new XML("<c/>")), ["nodeChanged <a><c/></a> <c/> <b>t</b>"], "<a><c/></a>");
		hears("<a><b>1</b><d/><b>2</b></a>", function(x) x.replace("b", new XMLList("<c/>")), [
			"nodeRemoved <a><b>1</b><d/></a> <b>2</b> -",
			"nodeChanged <a><c/><d/></a> list <c/> <b>1</b>"
		], "<a><c/><d/></a>");
		hears("<a><b>t</b></a>", function(x) x.replace("b", "s"), ["textSet s 's' -"], "<a>s</a>");
		hears("<a>t</a>", function(x) x.replace(0, "s"), ["textSet s 's' 't'"], "<a>s</a>");
		hears("<a><b/></a>", function(x) x.replace(3, new XML("<c/>")), ["nodeChanged <a><b/><c/></a> <c/> -"], "<a><b/><c/></a>");
		hears("<a><b/></a>", function(x) x.replace("n", "s"), [], "<a><b/></a>");
	}

	public function test_setChildren():Void
	{
		hears("<a/>", function(x) x.setChildren(new XML("<c/>")), ["nodeAdded <a><c/></a> <c/> -"], "<a><c/></a>");
		hears("<a><b/><d/></a>", function(x) x.setChildren(new XMLList("<e/><f/>")), [
			"nodeRemoved <a><b/></a> <d/> -",
			"nodeChanged <a><e/><f/></a> <e/> <b/>"
		], "<a><e/><f/></a>");
		hears("<a>s</a>", function(x) x.setChildren("t"), ["textSet t 't' 's'", "nodeChanged <a>t</a> t s"], "<a>t</a>");
	}

	public function test_put():Void
	{
		hears("<a/>", function(x) put(x, "b", 5), ["textSet 5 '5' -"], "<a><b>5</b></a>");
		// here the detail is the child that was there, not its text
		hears("<a><b>t<c/></b></a>", function(x) put(x, "b", 5), ["nodeRemoved <b>t<c/></b> <c/> -", "textSet 5 '5' t"], "<a><b>5</b></a>");
		hears("<a><b>t</b></a>", function(x) put(x, "b", ""), [], "<a><b/></a>");
		hears("<a/>", function(x) put(x, "b", new XML("<c/>")), ["nodeAdded <a><c/></a> <c/> -"], "<a><c/></a>");
		hears("<a><b>1</b><d/><b>2</b></a>", function(x) put(x, "b", new XML("<c/>")), [
			"nodeRemoved <a><b>1</b><d/></a> <b>2</b> -",
			"nodeChanged <a><c/><d/></a> <c/> <b>1</b>"
		], "<a><c/><d/></a>");
	}

	public function test_put_inAList():Void
	{
		hears("<a><b>t</b></a>", function(x) put(get(x, "b"), 0, 5), ["textSet 5 '5' 't'", "nodeChanged <b>5</b> 5 t"], "<a><b>5</b></a>");
		hears("<a><b>t</b></a>", function(x) put(get(x, "b"), 0, new XML("<c/>")), ["nodeAdded <a><c/></a> <c/> -"], "<a><c/></a>");
		hears("<a><b>t</b></a>", function(x) put(get(x, "b"), 1, 5), ["textSet 5 '5' -", "nodeAdded <b>5</b> 5 -"], "<a><b>t</b><b>5</b></a>");
		hears("<a><b/></a>", function(x) put(get(x, "b"), 0, new XMLList("<c/><d/>")), [
			"nodeChanged <a><c/><d/></a> <c/> <b/>",
			"nodeAdded <a><c/><d/></a> <d/> -"
		], "<a><c/><d/></a>");
		hears("<a>t</a>", function(x) put(get(x, "*"), 0, 5), ["textSet 5 '5' 't'", "nodeAdded <a>5</a> 5 -"], "<a>5</a>");
		hears("<a k=\"1\"/>", function(x) put(get(x, "@k"), 0, 5), ["attributeChanged <a k=\"5\"/> 'k' '1'"], "<a k=\"5\"/>");
		hears("<a/>", function(x) put(get(x, "@k"), 0, 5), ["attributeAdded <a/> 'k' -", "attributeAdded <a k=\"5\"/> 'k' '5'"], "<a k=\"5\"/>");
	}

	public function test_attribute():Void
	{
		hears("<a/>", function(x) put(x, "@k", ""), ["attributeAdded <a k=\"\"/> 'k' ''"], "<a k=\"\"/>");
		hears("<a k=\"1\"/>", function(x) put(x, "@k", 1), ["attributeChanged <a k=\"1\"/> 'k' '1'"], "<a k=\"1\"/>");
		hears("<a k=\"1\" m=\"2\"/>", function(x) remove(x, "@*"), [
			"attributeRemoved <a m=\"2\"/> 'k' '1'",
			"attributeRemoved <a/> 'm' '2'"
		], "<a/>");
		hears("<a k=\"1\"/>", function(x) remove(get(x, "@k"), 0), ["attributeRemoved <a/> 'k' '1'"], "<a/>");
		hears("<a k=\"1\"/>", function(x) remove(x, "@n"), [], "<a k=\"1\"/>");
	}

	public function test_remove():Void
	{
		hears("<a><b>1</b><d/><b>2</b></a>", function(x) remove(x, "b"), [
			"nodeRemoved <a><d/><b>2</b></a> <b>1</b> -",
			"nodeRemoved <a><d/></a> <b>2</b> -"
		], "<a><d/></a>");
		// nothing is said of a text
		hears("<a><b/>t</a>", function(x) remove(x, "*"), ["nodeRemoved <a>t</a> <b/> -"], "<a/>");
		hears("<a><b>t</b><b>s</b></a>", function(x) remove(get(x, "b"), 0), ["nodeRemoved <a><b>s</b></a> <b>t</b> -"], "<a><b>s</b></a>");
		hears("<a><b><c/></b></a>", function(x) remove(get(x, "b"), "c"), ["nodeRemoved <b/> <c/> -"], "<a><b/></a>");
	}

	public function test_normalize():Void
	{
		var add = function(x:XML, texts:Array<String>):Void
		{
			for (text in texts) x.insertChildBefore(null, text);
			log = [];
			x.normalize();
		};
		hears("<a/>", function(x) add(x, ["1", "2", "3"]), ["nodeRemoved <a>123</a> 2 -", "nodeRemoved <a>123</a> 3 -", "textSet 123 '123' '1'"], "<a>123</a>");
		hears("<a/>", function(x) add(x, [""]), ["nodeRemoved <a/>  -"], "<a/>");
		hears("<a/>", function(x) add(x, ["1"]), [], "<a>1</a>");
	}

	public function test_name():Void
	{
		hears("<a/>", function(x) x.setName("z"), ["nameSet <z/> 'z' 'a'"], "<z/>");
		hears("<a/>", function(x) x.setLocalName(new QName("u", "z")), ["nameSet <z/> 'z' 'a'"], "<z/>");
		// Flash gives the new name for the old one here
		hears("<a/>", function(x) x.setName(new QName("u", "z")), ["nameSet <z xmlns=\"u\"/> {u}z 'z'"], "<z xmlns=\"u\"/>");
		hears("<a/>", function(x) x.setName(new QName("", "z")), ["nameSet <z/> {}z 'a'"], "<z/>");
		hears("<a k=\"1\"/>", function(x) first(x, "@k").setName("m"), ["nameSet 1 'm' 'k'"], "<a m=\"1\"/>");
		hears("<a>t</a>", function(x) first(x, "*").setName("m"), [], "<a>t</a>");
	}

	public function test_namespace():Void
	{
		var ns = new Namespace("p", "u");
		// also when it is there already, and for what has none
		hears("<a xmlns:p=\"u\"/>", function(x) x.addNamespace(ns), ["namespaceAdded <a xmlns:p=\"u\"/> p=u -"], "<a xmlns:p=\"u\"/>");
		hears("<a>t</a>", function(x) first(x, "*").addNamespace(ns), ["namespaceAdded t p=u -"], "<a>t</a>");
		hears("<a/>", function(x) x.setNamespace(ns), ["namespaceSet <p:a xmlns:p=\"u\"/> p=u -"], "<p:a xmlns:p=\"u\"/>");
		hears("<a>t</a>", function(x) first(x, "*").setNamespace(ns), [], "<a>t</a>");
		hears("<a xmlns:p=\"u\"><b><c/>t</b></a>", function(x) x.removeNamespace(ns), [
			"namespaceRemoved <c/> p=u -",
			"namespaceRemoved <b><c/>t</b> p=u -",
			"namespaceRemoved <a><b><c/>t</b></a> p=u -"
		], "<a><b><c/>t</b></a>");
		hears("<p:a xmlns:p=\"u\"/>", function(x) x.removeNamespace(x.namespace()), [], "<p:a xmlns:p=\"u\"/>");
	}
}

#if flash
// Haxe's own class has these two in no namespace, where Flash has none
@:native("XML") extern class NotifyingXML
{
	@:ns("http://adobe.com/AS3/2006/builtin") public function notification():Dynamic;
	@:ns("http://adobe.com/AS3/2006/builtin") public function setNotification(f:Dynamic):Dynamic;
}
#end

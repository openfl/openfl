package;

import openfl.errors.Error;
import openfl.utils.Namespace;
import openfl.xml.XML;
import openfl.xml.XMLList;
import utest.Assert;
import utest.Test;

// What XML and XMLList make of markup, well-formed or not, and what they write.
// Every expected value is what AIR 32 gives, with XML.prettyPrinting = false.
class XMLMarkupTest extends Test
{
	public function setup():Void
	{
		XML.setSettings(XML.defaultSettings());
		XML.prettyPrinting = false;
		XML.ignoreComments = false;
		XML.ignoreProcessingInstructions = false;
	}

	public function teardown():Void
	{
		XML.setSettings(XML.defaultSettings());
	}

	private function read(markup:String, asList:Bool = false):String
	{
		try
		{
			return asList ? new XMLList(markup).toXMLString() : new XML(markup).toXMLString();
		}
		catch (e:Error)
		{
			return Std.string(e.errorID);
		}
	}

	// Pairs of a markup and what is written of it, or the number of the error
	private function assertRead(pairs:Array<Array<String>>, ?pos:haxe.PosInfos):Void
	{
		for (pair in pairs)
		{
			Assert.equals(pair[1], read(pair[0]), pair[0], pos);
			Assert.equals(pair[1], read(pair[0], true), "XMLList " + pair[0], pos);
		}
	}

	private function getMessage(markup:String):String
	{
		try
		{
			new XML(markup);
		}
		catch (e:Error)
		{
			return e.message;
		}
		return "no error";
	}

	private function getCodes(text:String):String
	{
		return [for (i in 0...text.length) StringTools.fastCodeAt(text, i)].join(" ");
	}

	public function test_endTag():Void
	{
		assertRead([
			["<a></a/>", "<a/>"], ["<a></a />", "<a/>"], ["<a></a hello=\"world\">", "<a/>"], ["<a></a b='>'>", "<a/>"],
			["<a></a b='1' b='2'>", "<a/>"], ["<a></a p:b='1' :c=''>", "<a/>"], ["<a>text</a/>", "<a>text</a>"],
			["<r><a></a/><t/></r>", "<r><a/><t/></r>"], ["<r><a>x</a b=\"c\"></r>", "<r><a>x</a></r>"],
			["<a:b xmlns:a='u'></a:b/>", "<a:b xmlns:a=\"u\"/>"],
			["<a></a//>", "1085"], ["<a></b/>", "1085"], ["<a></b//>", "1085"], ["<a></b hello=\"world\">", "1085"], ["<a></ >", "1085"],
			["<a></a<b>", "1085"], ["<a></a=b>", "1085"], ["<a></ab>", "1085"], ["<a:b xmlns:a='u'></b/>", "1085"],
			["<a></a b>", "1090"], ["<a></a <b/>>", "1090"], ["<a></b c", "1090"], ["<a></a", "1090"], ["<a></a ", "1090"], ["<a></a/", "1090"],
			["<a></", "1090"], ["<a></ a>", "1090"], ["<a></>", "1090"]
		]);
	}

	public function test_endTag_withoutStart():Void
	{
		assertRead([
			["</a>", "1088"], ["</a/>", "1088"], ["x</a>", "1088"], ["<a/></a>", "1088"], ["</a b>", "1090"], ["</>", "1090"], ["<a/></b c>", "1090"],
			["<a/></b", "1090"]
		]);
	}

	public function test_startTag_withoutEnd():Void
	{
		assertRead([
			["<xm", "1090"], ["<xm ", "1090"], ["<xm a", "1090"], ["<xm a=", "1090"], ["<xm a='b'", "1090"], ["<xm a='b' c", "1090"], ["<xm/", "1090"],
			["<a><b", "1090"], ["x<a", "1090"], ["<", "1090"], ["<>", "1090"], ["< a>", "1090"], ["<!", "1090"], ["<!-", "1090"], ["<![CDATA", "1090"],
			["<xm a='", "1095"], ["<xm a='b", "1095"], ["<a>", "1085"], ["<a><b>", "1085"], ["<1>", "1085"]
		]);
	}

	public function test_names():Void
	{
		// A name goes up to the next white space, whatever it has
		assertRead([
			["<a<b/>", "<a<b/>"], ["<r/a></r/a>", "<r/a/>"], ["<r//>", "<r//>"], ["<!a/>", "<!a/>"], ["<r a<b='1'/>", "<r a<b=\"1\"/>"],
			["<r a/b='1'/>", "<r a/b=\"1\"/>"], ["<r a='1'b='2'/>", "<r a=\"1\" b=\"2\"/>"], ["<a:b:c xmlns:a='u'/>", "<a:b:c xmlns:a=\"u\"/>"],
			["<a: xmlns:a='u'/>", "<a: xmlns:a=\"u\"/>"], ["<r/ >", "1085"], ["<r/a>", "1085"], ["<!a>", "1085"], ["<r / a='1'>", "1090"],
			["<r a='1' / >", "1090"], ["<r =''/>", "1090"], ["<r a=='1'/>", "1090"], ["<r a='1' =/>", "1090"], ["<r a='<'/>", "1095"], ["<:r>", "1084"],
			["<r :a=''>", "1084"], ["<r xmlns:='u'/>", "1084"], ["<a:/>", "1083"], ["<a:b:c/>", "1083"]
		]);
		Assert.equals("b:c", new XML("<a:b:c xmlns:a='u'/>").localName());
	}

	public function test_attributes_twice():Void
	{
		assertRead([
			["<r a='' a=''/>", "1104"], ["<r a='1' a='2'><", "1104"], ["<r a='' a=''></s>", "1104"], ["<r a = '' b='' a  = '' />", "1104"],
			["<p:r a='' a=''>", "1104"], ["<:r a='' a=''/>", "1104"], ["<r xmlns:p='u' xmlns:q='u' p:a='' q:a=''>", "1104"],
			["<r xmlns:p='' a='' a=''>", "1104"], ["<r b='' b='' p:a=''>", "1104"],
			// the tag has to have an end first
			["<r a='' a=''", "1090"], ["<r a='' a='' ", "1090"], ["<r a='' a='' /", "1090"], ["<r a='' a='' b>", "1090"], ["<r a='' a='' b=c>", "1090"],
			["<r><s a='' a=''", "1090"], ["<p:r a='' a=''", "1090"], ["<r a='' a='' b='", "1095"],
			// one after the other
			["<r p:a='' b='' b=''>", "1083"], ["<q:r a='' :b=''/>", "1084"]
		]);
		#if !flash
		// Flash Player without a debugger has no texts of errors
		Assert.equals("Error #1104: Attribute \"a\" was already specified for element \"p:r\".", getMessage("<p:r xmlns:p='u' p:a='' p:a=''/>"));
		Assert.equals("Error #1083: The prefix \"p\" for element \"a\" is not bound.", getMessage("<r p:a=''/>"));
		Assert.equals("Error #1090: XML parser failure: element is malformed.", getMessage("<r"));
		#end
	}

	public function test_declarations():Void
	{
		for (pair in [
			["<r xmlns:p='u' xmlns:p='v'/>", "<r xmlns:p=\"v\"/>"], ["<r xmlns='u' xmlns='v'/>", "<r xmlns=\"v\"/>"], ["<r xmlns='u' xmlns=''/>", "<r/>"],
			["<r xmlns:p='u' xmlns:p='v' p:a='1'><p:b/></r>", "<r p:a=\"1\" xmlns:p=\"v\"><p:b/></r>"], ["<r xmlns:p=''/>", "<r/>"],
			["<r xmlns:p='u' xmlns:p=''/>", "<r xmlns:p=\"u\"/>"],
			["<r xmlns:p='u'><s xmlns:p=''><p:a/></s></r>", "<r xmlns:p=\"u\"><s><p:a/></s></r>"], ["<r xmlns:p=''><p:a/></r>", "1083"],
			["<p:r xmlns:p=''/>", "1083"]
		])
		{
			Assert.equals(pair[1], read(pair[0]), pair[0]);
		}
	}

	private function getNames(namespaces:Array<Namespace>):String
	{
		return [for (namespace in namespaces) namespace.prefix + "=" + namespace.uri].join(" ");
	}

	public function test_declarations_order():Void
	{
		// a prefix that is declared again has the place of the last one
		for (pair in [
			["p=u q=w", "p=u q=w"], ["q=w p=u", "q=w p=u"], ["p=u q=w p=v", "q=w p=v"], ["p=u p=v q=w", "p=v q=w"], ["p=u q=w r=x p=v", "q=w r=x p=v"],
			["p=u q=w q=x r=y p=v", "q=x r=y p=v"], ["=d p=u =e", "p=u =e"], ["p=u =d p=", "p=u =d"], ["p=u q=w p=v q=x", "p=v q=x"],
			["p=u q=w =d p=v p=z", "q=w =d p=z"], ["p= p=u q=w", "p=u q=w"]
		])
		{
			var markup = "<r";
			for (declaration in pair[0].split(" "))
			{
				var parts = declaration.split("=");
				markup += " xmlns" + (parts[0] == "" ? "" : ":" + parts[0]) + "='" + parts[1] + "'";
			}
			var xml = new XML(markup + "/>");
			Assert.equals(pair[1], getNames(cast xml.namespaceDeclarations()), pair[0]);
			Assert.equals(pair[1], getNames(cast xml.inScopeNamespaces()), pair[0]);
		}
		Assert.equals("p=u q=w", getNames(cast new XML("<r xmlns:p='u' xmlns:q='w' xmlns:p='u'/>").inScopeNamespaces()));
	}

	public function test_inScopeNamespaces():Void
	{
		// the empty namespace is only there if there is no other
		Assert.equals("=", getNames(cast new XML("<r/>").inScopeNamespaces()));
		Assert.equals("=", getNames(cast new XML("text").inScopeNamespaces()));
		Assert.equals("=", getNames(cast new XMLList("<r/>").inScopeNamespaces()));
		Assert.equals("=d", getNames(cast new XML("<r xmlns='d'/>").inScopeNamespaces()));
		Assert.equals("=", getNames(cast new XML("<r xmlns='d'><s xmlns=''/></r>").children()[0].inScopeNamespaces()));

		var children = new XML("<r xmlns:p='u'><s/><t xmlns='d'/><p:v/><w xmlns:q='x' xmlns:p='y'/>text</r>").children();
		Assert.equals("p=u,=d p=u,p=u,q=x p=y,p=u", [for (i in 0...5) getNames(cast children[i].inScopeNamespaces())].join(","));

		var xml = new XML("<r a='1'><s/></r>");
		Assert.equals("=", getNames(cast xml.children()[0].inScopeNamespaces()));
		Assert.equals("=", getNames(cast xml.attributes()[0].inScopeNamespaces()));
		xml.addNamespace(new Namespace("p", "u"));
		Assert.equals("p=u", getNames(cast xml.inScopeNamespaces()));
		xml = new XML("<r/>");
		xml.setNamespace(new Namespace("u"));
		Assert.equals("=", getNames(cast xml.inScopeNamespaces()));
		xml.setNamespace(new Namespace("p", "u"));
		Assert.equals("p=u", getNames(cast xml.inScopeNamespaces()));
	}

	public function test_declarations_ofDocument():Void
	{
		assertRead([
			["<![cdata[a]]>", "<![CDATA[a]]>"], ["<!DocType a><a/>", "<a/>"], ["<a><!DOCTYPE b></a>", "<a/>"], ["<![CDATA[", "1091"], ["<!DOCTYPE", "1093"],
			["<!--->", "1094"], ["<!---->", "<!---->"], ["<?xml ", "1092"], ["<?xmlx", "1097"], ["<a><?x</a>", "1097"]
		]);
	}

	public function test_entities():Void
	{
		// What starts no entity takes the text up to the next semicolon with it
		for (pair in [
			["A &&amp; B", "A &&amp; B"], ["A & &amp; B", "A & &amp; B"], ["A &x&amp; B", "A &x&amp; B"], ["A &&&thing; B", "A &&&thing; B"],
			["&&lt;", "&&lt;"], ["&a &lt;&lt;", "&a &lt;<"], ["&&#65;", "&&#65;"], ["&;", "&;"], ["&&;&amp;", "&&;&"], ["&thing;&amp;", "&thing;&"],
			["&something with more than ten characters;&amp;", "&something with more than ten characters;&"], ["A &amp;&amp; B", "A && B"],
			["&amp;amp;", "&amp;"], ["A &", "A &"], ["A &&amp", "A &&amp"], ["&AMP;", "&AMP;"], ["&apos;&quot;&gt;", "'\">"], ["&#65;&#x42;", "AB"],
			["&#0000000065;&#00000000000000000065;&#x0000000041;", "AAA"], ["&#X41;", "&#X41;"], ["&#;", "&#;"], ["&#x;", "&#x;"], ["&#xG;", "&#xG;"],
			["&#-1;", "&#-1;"], ["&a65;", "&a65;"], ["&x41;", "&x41;"], ["&#6a;", "&#6a;"], ["&#65 ;", "&#65 ;"], ["&# 65;", "&# 65;"],
			["&#4294967361;", "&#4294967361;"], ["&#x110000;", "&#x110000;"]
		])
		{
			Assert.equals(pair[1], new XML("<d>" + pair[0] + "</d>").toString(), pair[0]);
			Assert.equals(pair[1], new XML("<d a=\"" + pair[0] + "\"/>").attribute("a").toString(), "attribute " + pair[0]);
		}
		Assert.equals("<d a=\"&amp;&amp;amp;\">&amp;&amp;amp;</d>", read("<d a='&&amp;'>&&amp;</d>"));
		var nbsp = new XML("<d>&nbsp;</d>").toString();
		Assert.isTrue(nbsp == new XML("<d>&#xFFA0;</d>").toString());
		#if !flash
		// Flash Player only has those of 16 bits, and leaves this as it is
		Assert.equals("😀", new XML("<d>&#x1F600;&#128512;</d>").toString().substr(0, "😀".length));
		Assert.notEquals("&#x10FFFF;", new XML("<d>&#x10FFFF;</d>").toString());
		#end
	}

	public function test_halvesOfCharacter():Void
	{
		// As a text is written whose UTF-16 units are escaped one by one
		for (reference in ["&#55357;&#56832;", "&#xD83D;&#xDE00;", "&#xD83D;&#56832;"])
		{
			var xml = new XML("<a b=\"" + reference + "\">x" + reference + "y</a>");
			Assert.equals("x😀y", xml.toString(), reference);
			Assert.equals("😀", xml.attribute("b").toString(), reference);
		}
		Assert.equals("😀😀", new XML("<a>&#55357;&#56832;&#55357;&#56832;</a>").toString());

		// One without the other is no error, and what follows it stays
		for (pair in [["&#55357;", ""], ["&#56832;", ""], ["&#56832;&#55357;", ""], ["&#55357;&#65;", "A"], ["&#55357;&amp;", "&"], ["&#55357;&what;", "&what;"], ["&#55357;x;", "x;"]])
		{
			var text = new XML("<a>" + pair[0] + "</a>").toString();
			Assert.isTrue(text.length > pair[1].length, pair[0]);
			Assert.equals(pair[1], text.substr(text.length - pair[1].length), pair[0]);
		}
	}

	public function test_nul():Void
	{
		for (reference in ["&#0;", "&#00;", "&#x0;", "&#x00;"])
		{
			var xml = new XML("<d a=\"" + reference + "A\">" + reference + "A</d>");
			Assert.equals("0 65", getCodes(xml.toString()), reference);
			Assert.equals("0 65", getCodes(xml.attribute("a").toString()), reference);
			Assert.equals("<d a=\"&#x0;A\">&#x0;A</d>", xml.toXMLString(), reference);
		}
		Assert.equals("<d>A&#x0;B&lt;&#x0;</d>", read("<d>A&#0;B&lt;&#0;</d>"));
		// what is not text stays as it was written
		Assert.equals("<d><!--A&#0;B&amp;--><?t A&#0;B&amp;?></d>", read("<d><!--A&#0;B&amp;--><?t A&#0;B&amp;?></d>"));
		Assert.equals(1, new XML("<d>" + String.fromCharCode(1) + "</d>").toString().length);
	}

	public function test_processingInstructions():Void
	{
		assertRead([
			["<? processing instruction! ?>", "<? processing instruction! ?>"], ["<?a b ?>", "<?a b ?>"], ["<?a  b  ?>", "<?a b  ?>"], ["<?a b\t?>", "<?a b\t?>"],
			["<?a \t\r\n b?>", "<?a b?>"], ["<?a?>", "<?a ?>"], ["<?a   ?>", "<?a ?>"], ["<??>", "<? ?>"], ["<?a\tb\t?>", "<?a\tb\t ?>"],
			["<?a\t b?>", "<?a\t b?>"], ["<?a b=\"c\" ?>", "<?a b=\"c\" ?>"], ["<?a??>", "<?a? ?>"], ["<?a:b c?>", "<?a:b c?>"]
		]);
		Assert.equals("", new XML("<? a?>").localName());
		Assert.equals("a\tb", new XML("<?a\tb?>").localName());
		Assert.isTrue(new XML("<?a b?>").contains(new XML("<?a  b?>")));
		Assert.isFalse(new XML("<?a b?>").contains(new XML("<?a b ?>")));
	}

	public function test_whitespace():Void
	{
		// References to white space are white space too, but leave a text without characters
		Assert.equals("x", new XML("<a>&#32;x&#x20;</a>").toString());
		var xml = new XML("<a>&#32;</a>");
		Assert.equals(1, xml.children().length());
		Assert.equals("", xml.children()[0].toString());
		Assert.equals("<a></a>", xml.toXMLString());
		Assert.equals(0, new XML("<a> </a>").children().length());

		XML.ignoreWhitespace = false;
		Assert.equals(" x ", new XML("<a>&#32;x&#x20;</a>").toString());
		XML.ignoreWhitespace = true;

		// and nothing but space, tab and line breaks is
		XML.prettyPrinting = true;
		for (code in [1, 11, 12])
		{
			var character = String.fromCharCode(code);
			Assert.equals("<a>" + character + "x" + character + "</a>", read("<a>" + character + "x" + character + "</a>"), "code " + code);
		}
	}

	private function make(parts:Array<Dynamic>):XML
	{
		var xml = new XML("<r/>");
		for (part in parts)
		{
			// appendChild() of a text puts it in an element where the last child is one
			var length = xml.children().length();
			xml.insertChildAfter(length == 0 ? null : xml.children()[length - 1], part);
		}
		return xml;
	}

	private function getChildren(xml:XML):String
	{
		return [for (i in 0...xml.children().length()) xml.children()[i].toXMLString()].join("|");
	}

	private function assertNormalized(expected:String, expectedOfList:String, create:Void->XML, ?pos:haxe.PosInfos):Void
	{
		var xml = create();
		xml.normalize();
		Assert.equals(expected, getChildren(xml), pos);

		xml = create();
		var list = xml.children();
		list.normalize();
		Assert.equals(expectedOfList, [for (i in 0...list.length()) list[i].toXMLString()].join("|"), "XMLList", pos);
		Assert.equals(expectedOfList, getChildren(xml), "parent of the XMLList", pos);
	}

	public function test_normalize_whitespace():Void
	{
		// XML removes texts of white space, and XMLList only does so in its elements
		assertNormalized("", "  \t \n", function() return make(["  ", "\t \n"]));
		assertNormalized("", "", function() return make(["", "", ""]));
		assertNormalized(" a", " a", function() return make([" ", "a"]));
		assertNormalized("a ", "a ", function() return make(["a", " "]));
		assertNormalized("<e/>", " |<e/>|\n", function() return make([" ", new XML("<e/>"), "\n"]));
		assertNormalized("ab|<e/>|c ", "ab|<e/>|c ", function() return make(["a", "b", new XML("<e/>"), "c", " "]));
		assertNormalized("<!--c-->", " |<!--c-->| ", function() return make([" ", new XML("<!--c-->"), " "]));
		assertNormalized("<r>xy</r>|<r/>|<r/>", "<r>xy</r>|<r/>|<r/>", function() return make([make(["x", "y"]), make([" ", " "]), make([" "])]));
		assertNormalized("<r><r/>ab</r>", "<r><r/>ab</r>", function() return make([make([make([" ", " "]), "a", "b"])]));
		assertNormalized("", "<![CDATA[ ]]>", function() return make([new XML("<![CDATA[ ]]>")]));
		assertNormalized("&#x0;", "&#x0;", function() return make([String.fromCharCode(0)]));
		assertNormalized(String.fromCharCode(11), String.fromCharCode(11), function() return make([String.fromCharCode(11)]));

		XML.ignoreWhitespace = false;
		var xml = new XML("<r> <a> </a> </r>");
		Assert.equals(3, xml.children().length());
		xml.normalize();
		Assert.equals("<r><a/></r>", xml.toXMLString());
	}
}

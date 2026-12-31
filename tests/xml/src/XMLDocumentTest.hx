package;

import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.xml.XMLDocument;
import openfl.xml.XMLNode;
import openfl.xml.XMLNodeType;
import utest.Assert;
import utest.Test;
#if lime
import lime.system.System;
#end

class XMLDocumentTest extends Test
{
	public function test_new():Void
	{
		var xmlDocument = new XMLDocument();
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isFalse(xmlDocument.hasChildNodes());
		Assert.equals(0, xmlDocument.childNodes.length);
		Assert.isNull(xmlDocument.firstChild);
		Assert.isNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("<>", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);
	}

	public function test_new_withElement():Void
	{
		var xmlDocument = new XMLDocument("<root/>");
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("<root />", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(ELEMENT_NODE, firstChild.nodeType);
		Assert.equals("root", firstChild.nodeName);
		Assert.equals("root", firstChild.localName);
		Assert.equals("", firstChild.prefix);
		Assert.isNull(firstChild.namespaceURI);
		Assert.isNull(firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(0, Reflect.fields(firstChild.attributes).length);
		Assert.equals("<root />", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_new_withElement_withPrefix():Void
	{
		var xmlDocument = new XMLDocument("<z:root/>");
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("<z:root />", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(ELEMENT_NODE, firstChild.nodeType);
		Assert.equals("z:root", firstChild.nodeName);
		Assert.equals("root", firstChild.localName);
		Assert.equals("z", firstChild.prefix);
		Assert.isNull(firstChild.namespaceURI);
		Assert.isNull(firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(0, Reflect.fields(firstChild.attributes).length);
		Assert.equals("<z:root />", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_new_withElement_withPrefixAndXmlns():Void
	{
		var xmlDocument = new XMLDocument("<z:root xmlns:z=\"https://ns.example.com/\"/>");
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("<z:root xmlns:z=\"https://ns.example.com/\" />", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(ELEMENT_NODE, firstChild.nodeType);
		Assert.equals("z:root", firstChild.nodeName);
		Assert.equals("root", firstChild.localName);
		Assert.equals("z", firstChild.prefix);
		Assert.equals("https://ns.example.com/", firstChild.namespaceURI);
		Assert.isNull(firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(1, Reflect.fields(firstChild.attributes).length);
		Assert.isTrue(Reflect.hasField(firstChild.attributes, "xmlns:z"));
		Assert.equals("https://ns.example.com/", Reflect.field(firstChild.attributes, "xmlns:z"));
		Assert.equals("<z:root xmlns:z=\"https://ns.example.com/\" />", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_new_withText():Void
	{
		var xmlDocument = new XMLDocument("hello");
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("hello", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(TEXT_NODE, firstChild.nodeType);
		Assert.isNull(firstChild.nodeName);
		Assert.isNull(firstChild.localName);
		Assert.isNull(firstChild.prefix);
		Assert.isNull(firstChild.namespaceURI);
		Assert.equals("hello", firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(0, Reflect.fields(firstChild.attributes).length);
		Assert.equals("hello", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_new_withCData():Void
	{
		var xmlDocument = new XMLDocument("<![CDATA[hello]]>");
		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("hello", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(TEXT_NODE, firstChild.nodeType);
		Assert.isNull(firstChild.nodeName);
		Assert.isNull(firstChild.localName);
		Assert.isNull(firstChild.prefix);
		Assert.isNull(firstChild.namespaceURI);
		Assert.equals("hello", firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(0, Reflect.fields(firstChild.attributes).length);
		Assert.equals("hello", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_attributes():Void
	{
		var xmlDocument = new XMLDocument("<root attr1=\"abc\" attr2=\"xyz\"/>");
		var rootElement = xmlDocument.firstChild;
		Assert.notNull(rootElement);
		Assert.equals(2, Reflect.fields(rootElement.attributes).length);
		Assert.equals("abc", Reflect.field(rootElement.attributes, "attr1"));
		Assert.equals("xyz", Reflect.field(rootElement.attributes, "attr2"));
		Assert.isNull(Reflect.field(rootElement.attributes, "attr3"));
		Assert.isTrue(("<root attr1=\"abc\" attr2=\"xyz\" />" == rootElement.toString())
			|| ("<root attr2=\"xyz\" attr1=\"abc\" />" == rootElement.toString()));
	}

	public function test_createElement():Void
	{
		var xmlDocument = new XMLDocument();

		var elementNode = xmlDocument.createElement("abc");
		Assert.notNull(elementNode);
		Assert.equals(ELEMENT_NODE, elementNode.nodeType);
		Assert.equals("abc", elementNode.nodeName);
		Assert.equals("abc", elementNode.localName);
		Assert.equals("", elementNode.prefix);
		Assert.isNull(elementNode.namespaceURI);
		Assert.isNull(elementNode.nodeValue);
		Assert.isNull(elementNode.parentNode);
		Assert.isFalse(elementNode.hasChildNodes());
		Assert.equals(0, elementNode.childNodes.length);
		Assert.isNull(elementNode.firstChild);
		Assert.isNull(elementNode.lastChild);
		Assert.isNull(elementNode.previousSibling);
		Assert.isNull(elementNode.nextSibling);
		Assert.equals(0, Reflect.fields(elementNode.attributes).length);
		Assert.equals("<abc />", elementNode.toString());

		// not added to the document
		Assert.isNull(xmlDocument.firstChild);
		Assert.isNull(xmlDocument.lastChild);
		Assert.equals(0, xmlDocument.childNodes.length);
	}

	public function test_createTextNode():Void
	{
		var xmlDocument = new XMLDocument();

		var textNode = xmlDocument.createTextNode("abc");
		Assert.notNull(textNode);
		Assert.equals(TEXT_NODE, textNode.nodeType);
		Assert.isNull(textNode.nodeName);
		Assert.isNull(textNode.localName);
		Assert.isNull(textNode.prefix);
		Assert.isNull(textNode.namespaceURI);
		Assert.equals("abc", textNode.nodeValue);
		Assert.isNull(textNode.parentNode);
		Assert.isFalse(textNode.hasChildNodes());
		Assert.equals(0, textNode.childNodes.length);
		Assert.isNull(textNode.firstChild);
		Assert.isNull(textNode.lastChild);
		Assert.isNull(textNode.previousSibling);
		Assert.isNull(textNode.nextSibling);
		Assert.equals(0, Reflect.fields(textNode.attributes).length);
		Assert.equals("abc", textNode.toString());

		// not added to the document
		Assert.isNull(xmlDocument.firstChild);
		Assert.isNull(xmlDocument.lastChild);
		Assert.equals(0, xmlDocument.childNodes.length);
	}

	public function test_idMap():Void
	{
		var xmlDocument = new XMLDocument("<root id=\"abc\"><child id=\"def\"/><child/><child id=\"ghi\"/><child/></root>");

		Assert.equals(3, Reflect.fields(xmlDocument.idMap).length);
		Assert.equals(xmlDocument.firstChild, xmlDocument.idMap.abc);
		Assert.equals(xmlDocument.firstChild.childNodes[0], xmlDocument.idMap.def);
		Assert.equals(xmlDocument.firstChild.childNodes[2], xmlDocument.idMap.ghi);
		Assert.isNull(xmlDocument.idMap.xyz);
	}

	public function test_parseXML():Void
	{
		var xmlDocument = new XMLDocument("<root attr=\"abc\">text text<child/>\n123</root>");
		xmlDocument.parseXML("<root/>");

		Assert.equals(ELEMENT_NODE, xmlDocument.nodeType);
		Assert.isNull(xmlDocument.nodeName);
		Assert.isNull(xmlDocument.localName);
		Assert.isNull(xmlDocument.prefix);
		Assert.isNull(xmlDocument.namespaceURI);
		Assert.isNull(xmlDocument.nodeValue);
		Assert.isNull(xmlDocument.parentNode);
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length);
		Assert.notNull(xmlDocument.firstChild);
		Assert.notNull(xmlDocument.lastChild);
		Assert.isNull(xmlDocument.previousSibling);
		Assert.isNull(xmlDocument.nextSibling);
		Assert.equals(0, Reflect.fields(xmlDocument.attributes).length);
		Assert.equals("<root />", xmlDocument.toString());
		Assert.equals(0, Reflect.fields(xmlDocument.idMap).length);

		var firstChild = xmlDocument.firstChild;
		Assert.equals(ELEMENT_NODE, firstChild.nodeType);
		Assert.equals("root", firstChild.nodeName);
		Assert.equals("root", firstChild.localName);
		Assert.equals("", firstChild.prefix);
		Assert.isNull(firstChild.namespaceURI);
		Assert.isNull(firstChild.nodeValue);
		Assert.equals(xmlDocument, firstChild.parentNode);
		Assert.isFalse(firstChild.hasChildNodes());
		Assert.equals(0, firstChild.childNodes.length);
		Assert.isNull(firstChild.firstChild);
		Assert.isNull(firstChild.lastChild);
		Assert.isNull(firstChild.previousSibling);
		Assert.isNull(firstChild.nextSibling);
		Assert.equals(0, Reflect.fields(firstChild.attributes).length);
		Assert.equals("<root />", firstChild.toString());

		Assert.equals(xmlDocument.firstChild, xmlDocument.lastChild);
	}

	public function test_ignoreWhite():Void
	{
		var xmlDocument = new XMLDocument();
		xmlDocument.ignoreWhite = true;
		xmlDocument.parseXML("<root>   </root>");

		var rootElement = xmlDocument.firstChild;
		Assert.equals(0, rootElement.childNodes.length);
		Assert.isNull(rootElement.firstChild);
		Assert.isNull(rootElement.lastChild);

		var xmlDocument = new XMLDocument();
		xmlDocument.ignoreWhite = false;
		xmlDocument.parseXML("<root>   </root>");

		var rootElement = xmlDocument.firstChild;
		Assert.equals(1, rootElement.childNodes.length);
		Assert.notNull(rootElement.firstChild);
		Assert.notNull(rootElement.lastChild);

		var textNode = rootElement.firstChild;
		Assert.equals(TEXT_NODE, textNode.nodeType);
		Assert.isNull(textNode.nodeName);
		Assert.isNull(textNode.localName);
		Assert.isNull(textNode.prefix);
		Assert.isNull(textNode.namespaceURI);
		Assert.equals("   ", textNode.nodeValue);
		Assert.equals(rootElement, textNode.parentNode);
		Assert.isFalse(textNode.hasChildNodes());
		Assert.equals(0, textNode.childNodes.length);
		Assert.isNull(textNode.firstChild);
		Assert.isNull(textNode.lastChild);
		Assert.isNull(textNode.previousSibling);
		Assert.isNull(textNode.nextSibling);
		Assert.equals(0, Reflect.fields(textNode.attributes).length);
		Assert.equals("   ", textNode.toString());
	}

	public function test_docTypeDecl():Void
	{
		var xmlDocument = new XMLDocument();
		xmlDocument.parseXML("<!DOCTYPE html><!DOCTYPE greeting SYSTEM \"hello.dtd\">hello");
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length); // only the text node
		Assert.equals("<!DOCTYPE greeting SYSTEM \"hello.dtd\">", xmlDocument.docTypeDecl);
		Assert.equals("<!DOCTYPE greeting SYSTEM \"hello.dtd\">hello", xmlDocument.toString());
	}

	public function test_xmlDecl():Void
	{
		var xmlDocument = new XMLDocument();
		xmlDocument.parseXML("<?xml version=\"1.0\" encoding=\"utf-8\"?><?xml version=\"1.0\"?>hello<?xml?><?xml ?>");
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length); // only the text node
		Assert.equals("<?xml version=\"1.0\" encoding=\"utf-8\"?><?xml version=\"1.0\"?><?xml ?>", xmlDocument.xmlDecl);
		Assert.equals("<?xml version=\"1.0\" encoding=\"utf-8\"?><?xml version=\"1.0\"?><?xml ?>hello", xmlDocument.toString());
	}

	public function test_comments():Void
	{
		var xmlDocument = new XMLDocument();
		xmlDocument.parseXML("<!-- comment before --><root><!-- comment between --></root><!-- comment after -->");
		Assert.isTrue(xmlDocument.hasChildNodes());
		Assert.equals(1, xmlDocument.childNodes.length); // only the element node
		Assert.equals("<root />", xmlDocument.toString());
	}

	// what AIR 32 throws
	public function test_parseXML_malformed():Void
	{
		var errors:Array<{id:Int, texts:Array<String>}> = [
			{
				id: 1090,
				texts: [
					"<", "<>", "< a/>", "< />", "<a", "<a ", "<a/", "<a b", "<a b/>", "<a b>", "<a b=", "<a b=/>", "<a b=c/>", "<a b=\"1\"", "<a b=\"1\"/",
					"<a b=\"1\" c>", "<a =\"1\"/>", "<a \"1\"/>", "<a b\"1\"/>", "<a b==\"1\"/>", "<a b=\"1\"=\"2\"/>", "<a b>=\"1\"/>",
					"<a / b=\"1\">", "<a b=\"1\"/ >", "<a /x/>", "<a><", "</", "</>", "</a", "<a></a", "<a></b", "<a></ a>", "<a></a b>",
					"<a></a b=1>", "<a></b c>", "<a/><", "<!", "<!-", "<!DOCTY", "<!DOCTY a><b/>", "<!x"
				]
			},
			{id: 1091, texts: ["<![CDATA[", "<![CDATA[x", "<![CDATA[x]]", "<![CDATA[x]>"]},
			{id: 1092, texts: ["<?xml ", "<?xml a", "<?xml a?", "<?xml a>"]},
			{id: 1093, texts: ["<!DOCTYPE a", "<!DOCTYP", "<!DOCTYPE a [<!ELEMENT a (b)>]", "<!DOCTYPE <a>"]},
			{id: 1094, texts: ["<!--", "<!-- x", "<!-->", "<!--->", "<!-- x->"]},
			{id: 1095, texts: ["<a b=\"1", "<a b=\"1/>", "<a b='1\"/>", "<a b=\"<\"/>", "<a b='a<b'>"]},
			{
				id: 1096,
				texts: [
					"<a>", "<a >", "<a>x", "<a>>", "<a/ >", "<a b=\"1\"/c=\"2\">", "<a></b>", "<a></A>", "<a></aa>", "<a></a//>", "<a><b></a>",
					"<a><b></b>", "<a><b></c></a>", "<a/><b>", "<!x>", "<!>", "<![CDAT[a]]>"
				]
			},
			{id: 2070, texts: ["</a>", "text</a>", "<a/></a>", "<a><b/></a></c>"]},
			// What comes after an end tag in the wrong place counts too, and the last error is the one that is thrown
			{id: 2070, texts: ["<a></b></a>", "<a></b></b></a>", "<a></a><b></c></b>"]},
			{id: 1096, texts: ["</a><b>", "</a><b></c>", "<a></a></c><b></a>"]},
			{id: 1090, texts: ["</a><b", "<a></b><c d>"]},
			{id: 1094, texts: ["</a><!--"]},
			{id: 2071, texts: ["<?", "<?>", "<?x y", "<?xml", "<?xml\ta"]}
		];

		for (error in errors)
		{
			for (text in error.texts)
			{
				Assert.equals(error.id, parseErrorID(text), text);
			}
		}

		try
		{
			new XMLDocument("<a>");
			Assert.fail();
		}
		catch (e:Error)
		{
			Assert.equals("Error #1096: XML parser failure: Unterminated element.", e.message);
			Assert.isFalse((e is TypeError));
		}
	}

	public function test_parseXML_malformed_document():Void
	{
		// what came before the error is there, but for the nodes
		var xmlDocument = new XMLDocument("<?xml a?><!DOCTYPE b><a id=\"x\"/>");
		Assert.equals(1096, errorID(function() xmlDocument.parseXML("<?xml z?><!DOCTYPE y><b id=\"q\"><c/><d>")));
		Assert.equals("<?xml z?>", xmlDocument.xmlDecl);
		Assert.equals("<!DOCTYPE y>", xmlDocument.docTypeDecl);
		Assert.equals("a", xmlDocument.idMap.x.nodeName);
		Assert.equals("b", xmlDocument.idMap.q.nodeName);
		Assert.isNull(xmlDocument.firstChild);
		Assert.isNull(xmlDocument.lastChild);
		Assert.equals(0, xmlDocument.childNodes.length);
	}

	public function test_parseXML_null():Void
	{
		var xmlDocument = new XMLDocument("<a/>");
		try
		{
			xmlDocument.parseXML(null);
			Assert.fail();
		}
		catch (e:TypeError)
		{
			Assert.equals("Error #2007: Parameter source must be non-null.", e.message);
			Assert.equals(2007, e.errorID);
		}
		Assert.equals("<>", xmlDocument.toString());
	}

	// markup that is not well formed, or that parsers read in different ways, and the nodes that AIR 32 makes of it
	public function test_parseXML_nodes():Void
	{
		assertNodes("", "");
		assertNodes(" ", "' '");
		assertNodes(">", "'>'");
		assertNodes(" <a/> ", "' '<a{}>' '");
		assertNodes("<a/><b/>", "<a{}><b{}>");
		assertNodes("<a><b></b><c><d/></c></a>", "<a{}<b{}><c{}<d{}>>>");
		assertNodes("x<a>y</a>z", "'x'<a{}'y'>'z'");
		assertNodes("<a>]]></a>", "<a{}']]>'>");
		assertNodes("<a//>", "<a/{}>");
		assertNodes("<1/>", "<1{}>");
		assertNodes("<=/>", "<={}>");
		assertNodes("<a<b/>", "<a<b{}>");
		assertNodes("<&lt;/>", "<<{}>");
		assertNodes("<a:b c:d=\"1\"/>", "<a:b{c:d=1}>");
		assertNodes("<a></a/>", "<a{}>");
		assertNodes("<a></a \n>", "<a{}>");
		assertNodes("<a></a b=\"1\">", "<a{}>");

		assertNodes("<a b='1\"'/>", "<a{b=1\"}>");
		assertNodes("<a b=\"\"/>", "<a{b=}>");
		assertNodes("<a\nb\t=\r \"1\"  c=\"2\" />", "<a{b=1,c=2}>");
		assertNodes("<a b=\"1\"c=\"2\"/>", "<a{b=1,c=2}>");
		assertNodes("<a b=\"1\" b=\"2\" c=\"3\"/>", "<a{b=2,c=3}>");
		assertNodes("<a b=\"1\"/c=\"2\"/>", "<a{/c=2,b=1}>");
		assertNodes("<a b/=\"1\"/>", "<a{b/=1}>");
		assertNodes("<a b<c=\"1\"/>", "<a{b<c=1}>");
		assertNodes("<a &lt;=\"1\"/>", "<a{<=1}>");
		assertNodes("<a b=\"a>b\"/>", "<a{b=a>b}>");

		assertNodes("<!---->x", "'x'");
		assertNodes("<!--a-- b-->x", "'x'");
		assertNodes("<a>x<!--b-->y</a>", "<a{}'x''y'>");
		assertNodes("<![CDATA[]]>", "''");
		assertNodes("<![cdata[a]]>", "'a'");
		assertNodes("<a>1<![CDATA[x<y>&amp;]]>3</a>", "<a{}'1''x<y>&amp;''3'>");
		assertNodes("<??><? a?><?x y?>?>", "'?>'");
		assertNodes("<?xml?><?xmlx a?><?xml\ta?>", "");
		assertNodes("<?XML a>b?><b/>", "<b{}>", "<?XML a>b?>");
		assertNodes("<a><?xml a?></a><?xml b?>", "<a{}>", "<?xml a?><?xml b?>");
		assertNodes("<!DOCTYPE a [<!ELEMENT a (b)>]><a/>", "<a{}>", null, "<!DOCTYPE a [<!ELEMENT a (b)>]>");
		assertNodes("<!doctyp><a><!DOCTYPE b></a>", "<a{}>", null, "<!DOCTYPE b>");
		assertNodes("<!DOCTYPE a \">\">x", "'\">x'", null, "<!DOCTYPE a \">");
	}

	public function test_parseXML_entities():Void
	{
		assertNodes("&lt;&gt;&amp;&quot;&apos;", "'<>&\"''");
		assertNodes("<a b=\"&lt;&#65;&#x42;\"/>", "<a{b=<AB}>");
		assertNodes("&#65;&#x4a;&#x4A;&#00065;&#0000000000000065;", "'AJJAA'");
		assertNodes("&#233;&#x20ac;&#xffff;", "'\u00e9\u20ac\uffff'");
		// not U+00A0, but what AIR gives
		assertNodes("&nbsp;", "'\uffa0'");

		// these stay as they are
		for (text in [
			"&", "&;", "a&", "a&lt", "&bad;", "&LT;", "& lt;", "&copy;", "&#;", "&#x;", "&#zz;", "&#x4g;", "&#6a;", "&#X43;", "&#-5;", "&#+5;", "&# 65;", "&#65 ;",
			"&#65536;", "&#x10000;", "&#4294967361;", "&&lt;", "AT&T &amp; co"
		])
		{
			assertNodes(text, "'" + text + "'");
		}
		assertNodes("&amp;lt;", "'&lt;'");
		assertNodes("AT&T &amp; co &lt;", "'AT&T &amp; co <'");
		assertNodes("&a &lt;&gt;", "'&a &lt;>'");
	}

	public function test_parseXML_again():Void
	{
		var xmlDocument = new XMLDocument("<?xml a?><!DOCTYPE b><a id=\"x\"/><a/>");
		var idMap = xmlDocument.idMap;
		var parent = new XMLNode(ELEMENT_NODE, "p");
		parent.appendChild(xmlDocument);
		xmlDocument.parseXML("<b id=\"y\"/>");

		Assert.isNull(xmlDocument.xmlDecl);
		Assert.isNull(xmlDocument.docTypeDecl);
		Assert.isTrue(xmlDocument.idMap == idMap);
		Assert.equals("a", xmlDocument.idMap.x.nodeName);
		Assert.equals("b", xmlDocument.idMap.y.nodeName);
		Assert.isTrue(xmlDocument.parentNode == parent);
		Assert.equals("<p><b id=\"y\" /></p>", parent.toString());
	}

	public function test_idMap_sameID():Void
	{
		var xmlDocument = new XMLDocument("<a id=\"1\"><b id=\"1\"/></a><c id=\"\"/>");
		Assert.equals("b", Reflect.field(xmlDocument.idMap, "1").nodeName);
		Assert.equals("c", Reflect.field(xmlDocument.idMap, "").nodeName);
	}

	public function test_ignoreWhite_text():Void
	{
		// the reference says that white space around a text stays, but AIR takes that before it
		assertNodes("<a> x </a>", "<a{}'x '>", null, null, true);
		assertNodes(" \t\r\n<a> <b/> </a> ", "<a{}<b{}>>", null, null, true);
		assertNodes("<a> &#32;</a>", "<a{}' '>", null, null, true);
		assertNodes("<a> <![CDATA[ x]]> </a>", "<a{}' x'>", null, null, true);
		assertNodes("<a>\u00a0</a>", "<a{}'\u00a0'>", null, null, true);
		assertNodes(" <?xml a?> <!DOCTYPE b> <c/>", "<c{}>", "<?xml a?>", "<!DOCTYPE b>", true);
	}

	public function test_toString_escapes():Void
	{
		var text = "<>&\"'\u00a0\u20ac\n";
		var escaped = "&lt;&gt;&amp;&quot;&apos;\u00a0\u20ac\n";
		Assert.equals(escaped, new XMLNode(TEXT_NODE, text).toString());
		var element = new XMLNode(ELEMENT_NODE, "a<b");
		element.attributes.c = text;
		Assert.equals("<a<b c=\"" + escaped + "\" />", element.toString());
		element.attributes.c = 1.5;
		Assert.equals("<a<b c=\"1.5\" />", element.toString());
		element.attributes.c = null;
		Assert.equals("<a<b c=\"null\" />", element.toString());
		Assert.equals("<a>&lt;x&gt;&amp;</a>", new XMLDocument("<a><![CDATA[<x>&]]></a>").toString());
		Assert.equals("<>", new XMLDocument("").toString());
	}

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	private function parseErrorID(text:String):Int
	{
		return errorID(function() new XMLDocument(text));
	}

	private function assertNodes(text:String, expected:String, xmlDecl:String = null, docTypeDecl:String = null, ignoreWhite:Bool = false):Void
	{
		var xmlDocument = new XMLDocument();
		xmlDocument.ignoreWhite = ignoreWhite;
		xmlDocument.parseXML(text);
		Assert.equals(expected, [for (node in childrenOf(xmlDocument)) describe(node)].join(""), text);
		Assert.equals(xmlDecl, xmlDocument.xmlDecl, text);
		Assert.equals(docTypeDecl, xmlDocument.docTypeDecl, text);
	}

	private function childrenOf(node:XMLNode):Array<XMLNode>
	{
		var children:Array<XMLNode> = [];
		var child = node.firstChild;
		while (child != null)
		{
			Assert.isTrue(child.parentNode == node);
			children.push(child);
			child = child.nextSibling;
		}
		Assert.equals(node.childNodes.length, children.length);
		return children;
	}

	private function describe(node:XMLNode):String
	{
		if (node.nodeType == TEXT_NODE) return "'" + node.nodeValue + "'";

		var attributes = [for (name in Reflect.fields(node.attributes)) name + "=" + Reflect.field(node.attributes, name)];
		attributes.sort(function(a, b) return a < b ? -1 : 1);
		return "<" + node.nodeName + "{" + attributes.join(",") + "}" + [for (child in childrenOf(node)) describe(child)].join("") + ">";
	}
}

package openfl.xml;

#if !flash
import openfl.errors.TypeError;
import openfl.xml._internal.XMLDocumentParser;

/**
	The XMLDocument class represents the legacy XML object that was present in
	ActionScript 2.0. It was renamed in ActionScript 3.0 to XMLDocument to avoid
	name conflicts with the new XML class in ActionScript 3.0. In Haxe, it is
	recommmended that you use the `Xml` class.

	**Warning!** These legacy `openfl.xml` classes should be avoided in new
	OpenFL projects. Developers should prefer Haxe's `Xml` class to parse and
	generate XML data. The classes in the `openfl.xml` package are provided as a
	convenience to assist developers porting legacy code from either
	ActionScript 2.0 or ActionScript 3.0 to OpenFL and Haxe.

	@see [Haxe Manual: Getting started with Xml](https://haxe.org/manual/std-Xml-getting-started.html)
	@see https://api.haxe.org/Xml.html
**/
class XMLDocument extends XMLNode
{
	/**
		An Object containing the nodes of the XML that have an `id` attribute
		assigned. The names of the properties of the object (each containing a
		node) match the values of the `id` attributes.

		If there is more than one XMLNode with the same id value, the matching
		property of the `idNode` object is that of the last node parsed.
	**/
	public var idMap:Dynamic = {};

	/**
		When set to `true`, text nodes that contain only white space are
		discarded during the parsing process. Text nodes with leading or
		trailing white space are unaffected. The default setting is `false`.

		You can set the `ignoreWhite` property for individual XMLDocument
		objects, as the following code shows:

		```haxe
		my_xml.ignoreWhite = true;
		```
	**/
	public var ignoreWhite:Bool = false;

	/**
		Specifies information about the XML document's `DOCTYPE` declaration.
		After the XML text has been parsed into an XMLDocument object, the
		`XMLDocument.docTypeDecl` property of the XMLDocument object is set to
		the text of the XML document's `DOCTYPE` declaration (for example,
		`<!DOCTYPE greeting SYSTEM "hello.dtd">`). This property is set using a
		string representation of the `DOCTYPE` declaration, not an XMLNode
		object.

		The legacy ActionScript XML parser is not a validating parser. The
		`DOCTYPE` declaration is read by the parser and stored in the
		`XMLDocument.docTypeDecl` property, but no DTD validation is performed.

		If no `DOCTYPE` declaration was encountered during a parse operation,
		the `XMLDocument.docTypeDecl` property is set to `null`. The
		`XML.toString()` method outputs the contents of `XML.docTypeDecl`
		immediately after the XML declaration stored in `XML.xmlDecl`, and
		before any other text in the XML object. If `XMLDocument.docTypeDecl` is
		null, no `DOCTYPE` declaration is output.
	**/
	public var docTypeDecl:Dynamic = null;

	/**
		A string that specifies information about a document's XML declaration.
		After the XML document is parsed into an XMLDocument object, this
		property is set to the text of the document's XML declaration. This
		property is set using a string representation of the XML declaration,
		not an XMLNode object. If no XML declaration is encountered during a
		parse operation, the property is set to null. The
		`XMLDocument.toString()` method outputs the contents of the
		`XML.xmlDecl` property before any other text in the XML object. If the
		`XML.xmlDecl` property contains `null`, no XML declaration is output.
	**/
	public var xmlDecl:Dynamic = null;

	/**
		Creates a new XMLDocument object. You must use the constructor to create
		an XMLDocument object before you call any of the methods of the
		XMLDocument class.

		Note: Use the `createElement()` and `createTextNode()` methods to add
		elements and text nodes to an XML document tree.
	**/
	@:keep // AMF finds the class by its name
	public function new(source:String = null)
	{
		super(ELEMENT_NODE, null);
		if (source != null)
		{
			parseXML(source);
		}
	}

	/**
		Creates a new XMLNode object with the name specified in the parameter.
		The new node initially has no parent, no children, and no siblings. Th
		method returns a reference to the newly created XMLNode object that
		represents the element. This method and the
		`XMLDocument.createTextNode()` method are the constructor methods for
		creating nodes for an XMLDocument object.
	**/
	public function createElement(name:String):XMLNode
	{
		return new XMLNode(ELEMENT_NODE, name);
	}

	/**
		Creates a new XML text node with the specified text. The new node
		initially has no parent, and text nodes cannot have children or
		siblings. This method returns a reference to the XMLDocument object that
		represents the new text node. This method and the
		`XMLDocument.createElement()` method are the constructor methods for
		creating nodes for an XMLDocument object.
	**/
	public function createTextNode(text:String):XMLNode
	{
		return new XMLNode(TEXT_NODE, text);
	}

	/**
		Parses the XML text specified in the value parameter and populates the
		specified XMLDocument object with the resulting XML tree. Any existing
		trees in the XMLDocument object are discarded.
	**/
	public function parseXML(source:String):Void
	{
		// `idMap` keeps the nodes of what was parsed before, as in AIR
		firstChild = null;
		lastChild = null;
		xmlDecl = null;
		docTypeDecl = null;
		#if haxe4
		__childNodes.resize(0);
		#else
		__childNodes = [];
		#end

		if (source == null)
		{
			throw new TypeError("Error #2007: Parameter source must be non-null.", 2007);
		}

		for (node in XMLDocumentParser.parse(this, source))
		{
			appendChild(node);
		}
	}

	/**
		Returns a string representation of the XML object.
	**/
	override public function toString():String
	{
		var result = "";
		if (xmlDecl != null)
		{
			result += xmlDecl;
		}
		if (docTypeDecl != null)
		{
			result += docTypeDecl;
		}
		if (firstChild == null && __childNodes.length == 0)
		{
			return result + "<>";
		}
		for (xmlNode in __childNodes)
		{
			result += xmlNode.toString();
		}
		if (firstChild == null)
		{
			return result + "<>";
		}
		return result;
	}
}
#else
typedef XMLDocument = flash.xml.XMLDocument;
#end

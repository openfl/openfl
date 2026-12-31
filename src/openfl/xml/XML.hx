package openfl.xml;

#if !flash
import openfl.utils.Function;
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.xml._internal.E4XList;
import openfl.xml._internal.E4XName;
import openfl.xml._internal.E4XNode;

/**
	The XML class contains methods and properties for working with XML objects.
	It implements the data types of the ECMAScript for XML (E4X) specification,
	ECMA-357 edition 2, as ActionScript 3.0 does. Together with the XMLList,
	Namespace and QName classes it lets code that was written against E4X run
	in OpenFL.

	An XML object is one node: an element, an attribute, a text node, a comment
	or a processing instruction. Use the `toXMLString()` method to get the
	markup of an XML object, whatever its content.

	Haxe has no E4X syntax, so the E4X operators are written as method calls:

	| ActionScript 3.0 | Haxe |
	| --- | --- |
	| `xml.item` | `xml.item` or `xml.child("item")` |
	| `xml.item[0]` | `xml.item[0]` |
	| `xml.@id` | `xml.attribute("id")` |
	| `xml.@*` | `xml.attributes()` |
	| `xml.*` | `xml.children()` |
	| `xml..item` | `xml.descendants("item")` |
	| `xml.ns::item` | `xml.elements(new QName(ns, "item"))` |
	| `xml.item = value` | `xml.item = value` (Haxe 4 or newer) |
	| `xml.item.(@id == "1")` | `xml.item.filter(item -> item.attribute("id") == "1")` |
	| `for each (var item:XML in xml.item)` | `for (item in xml.item)` |
	| `delete xml.item` | `Lib.delete(xml, "item")` |

	A name that is also the name of a method, such as `name` or `text`, refers
	to the method. Use `child()` to read the elements of that name.

	The `==` operator compares XML objects as E4X does: two XML objects are
	equal when their content is, and an XML object with simple content is equal
	to a string with the same text. The `+` operator joins XML and XMLList
	objects into a new XMLList object, as in ActionScript 3.0.

	Because XML is an abstract in Haxe, a value cannot be tested with
	`Std.isOfType(value, XML)`.

	**Warning!** These `openfl.xml` classes are provided to assist developers
	porting code from ActionScript 3.0 to OpenFL and Haxe. New OpenFL projects
	should prefer Haxe's `Xml` class to parse and generate XML data.

	@see `openfl.xml.XMLList`
	@see `openfl.Lib.delete()`
	@see `openfl.utils.Namespace`
	@see `openfl.utils.QName`
	@see [Haxe Manual: Getting started with Xml](https://haxe.org/manual/std-Xml-getting-started.html)
**/
@:access(openfl.xml._internal.E4XNode)
abstract XML(E4XNode) from E4XNode to E4XNode
{
	/**
		Determines whether XML comments are ignored when XML objects parse the
		source XML data. By default, the comments are ignored (`true`). To
		include XML comments, set this property to `false`.
	**/
	public static var ignoreComments(get, set):Bool;

	/**
		Determines whether XML processing instructions are ignored when XML
		objects parse the source XML data. By default, the processing
		instructions are ignored (`true`). To include XML processing
		instructions, set this property to `false`.
	**/
	public static var ignoreProcessingInstructions(get, set):Bool;

	/**
		Determines whether white space characters at the beginning and end of
		text nodes are ignored during parsing. By default, white space is
		ignored (`true`). If a text node is 100% white space and the
		`ignoreWhitespace` property is set to `true`, then the node is not
		created.
	**/
	public static var ignoreWhitespace(get, set):Bool;

	/**
		Determines the amount of indentation applied by the `toString()` and
		`toXMLString()` methods when the `XML.prettyPrinting` property is set
		to `true`. Indentation is applied with the space character. The
		default value is `2`.
	**/
	public static var prettyIndent(get, set):Int;

	/**
		Determines whether the `toString()` and `toXMLString()` methods
		normalize white space characters between some tags. The default value
		is `true`.
	**/
	public static var prettyPrinting(get, set):Bool;

	/**
		Creates a new XML object. You must use the constructor to create an
		XML object before you call any of the methods of the XML class.

		@param value Any object that can be converted to XML: a string of
		markup, an XML object, which is copied, or an XMLList object with one
		item. A value that is not markup becomes a text node. If no value is
		passed, the XML object is an empty text node.
		@throws TypeError The markup is not well-formed, or holds more than
		one element.
	**/
	public inline function new(?value:Dynamic)
	{
		this = E4XNode.create(value);
	}

	/**
		The `XML()` function of ActionScript 3.0, which converts without
		copying: an XML object is returned as it is, and the one item of an
		XMLList object; any other value is converted as by `new XML(value)`.

		Serves compiled ActionScript 3.0 code.

		@throws TypeError The value is an XMLList object that does not hold
		exactly one item (#1088), or markup that is not well-formed.
	**/
	@:noCompletion public static inline function convert(value:Dynamic):XML
	{
		return E4XNode.convert(value);
	}

	/**
		The text of a value written with `{}` into an attribute value of an
		ActionScript 3.0 XML or XMLList literal: the value's string, escaped
		so that the attribute reads back as that string.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public static inline function escapeAttributeValue(value:Dynamic):String
	{
		return E4XNode.escapeAttributeValue(value);
	}

	/**
		The text of a value written with `{}` into the content of an
		ActionScript 3.0 XML or XMLList literal: the markup of an XML or
		XMLList object, and the string of any other value, escaped so that it
		is read as text.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public static inline function escapeElementValue(value:Dynamic):String
	{
		return E4XNode.escapeElementValue(value);
	}

	/**
		Returns an object with the following properties set to the default
		values: `ignoreComments`, `ignoreProcessingInstructions`,
		`ignoreWhitespace`, `prettyIndent`, and `prettyPrinting`.
	**/
	public static inline function defaultSettings():Dynamic
	{
		return E4XNode.defaultSettings();
	}

	/**
		Sets values for the following XML properties: `ignoreComments`,
		`ignoreProcessingInstructions`, `ignoreWhitespace`, `prettyIndent`,
		and `prettyPrinting`.

		@param settings An object with each of those properties. A property
		the object does not have keeps its value. If no object is passed, the
		properties return to their default values.
	**/
	public static inline function setSettings(?settings:Dynamic):Void
	{
		E4XNode.setSettings(settings);
	}

	/**
		Retrieves the following properties: `ignoreComments`,
		`ignoreProcessingInstructions`, `ignoreWhitespace`, `prettyIndent`,
		and `prettyPrinting`.
	**/
	public static inline function settings():Dynamic
	{
		return E4XNode.settings();
	}

	/**
		Adds a namespace to the set of in-scope namespaces for the XML object.
		If the namespace already exists in the in-scope namespaces for the XML
		object (with a prefix matching that of the given parameter), then the
		prefix of the existing namespace is set to undefined. If the input
		parameter is a Namespace object, it's used directly. If it's a QName
		object, the input parameter's URI is used to create a new namespace;
		otherwise, it's converted to a String and a namespace is created from
		the String.

		@param ns The namespace to add to the XML object.
		@return The XML object, with the namespace added.
	**/
	public inline function addNamespace(ns:Dynamic):XML
	{
		return this.addNamespace(ns);
	}

	/**
		Appends the given child to the end of the XML object's properties.
		The `appendChild()` method takes an XML object, an XMLList object, or
		any other data type that is then converted to a String.

		An XML object is appended as it is, not as a copy, and leaves the
		parent it had. Call `copy()` first to keep the two apart.

		A value that is converted to a String is appended as a text node,
		unless the last child of the XML object is an element. In that case
		it becomes the content of a new element with the name of that last
		child, as it does in Flash Player: `<a><b/></a>` with `"one"` appended
		is `<a><b/><b>one</b></a>`. Append `new XML("one")` to add a text
		node there.

		@param child The XML object to append.
		@return The XML object.
	**/
	public inline function appendChild(child:Dynamic):XML
	{
		return this.appendChild(child);
	}

	/**
		Returns the XML value of the attribute that has the name matching the
		`attributeName` parameter. This is the method to use where
		ActionScript 3.0 uses the attribute identifier (`@`) operator.

		A QName object matches the attributes in its namespace and the ones
		in no namespace alike, as it does in Flash Player.

		@param attributeName The name of the attribute, as a string or a
		QName object. `"*"` matches every attribute.
		@return An XMLList object of the attributes that match. It is empty
		when no attribute does.
	**/
	public inline function attribute(attributeName:Dynamic):XMLList
	{
		return this.attribute(attributeName);
	}

	/**
		Returns a list of attribute values for the given XML object. Use the
		`name()` method of an item to find its name.
	**/
	public inline function attributes():XMLList
	{
		return this.attributes();
	}

	/**
		Lists the children of an XML object. An XML child is an XML element,
		text node, comment, or processing instruction.

		Use the `propertyName` parameter to list the contents of a specific
		XML child. For example, to return the contents of a child named
		`<first>`, call `child("first")`. You can generate the same result by
		using the child's index number: `child(0)` returns the first child.

		Use an asterisk (`*`) to output all the children in an XML document.

		A QName object matches the elements in its namespace and the ones in
		no namespace alike, as it does in Flash Player. Use `elements()` to
		match the namespace only.

		@param propertyName The element name or integer of the XML child.
		@return An XMLList object of child nodes that match the parameter.
	**/
	public inline function child(propertyName:Dynamic):XMLList
	{
		return this.child(propertyName);
	}

	/**
		Identifies the zero-indexed position of this XML object within the
		context of its parent.

		@return The position of the object. Returns -1 as well as positive
		integers.
	**/
	public inline function childIndex():Int
	{
		return this.childIndex();
	}

	/**
		Lists the children of the XML object in the sequence in which they
		appear. An XML child is an XML element, text node, comment, or
		processing instruction.
	**/
	public inline function children():XMLList
	{
		return this.children();
	}

	/**
		Lists the properties of the XML object that contain XML comments.
		Comments are only kept when `XML.ignoreComments` is `false` at the
		time the XML is parsed.
	**/
	public inline function comments():XMLList
	{
		return this.comments();
	}

	/**
		Compares the XML object against the given `value` parameter.

		@param value A value to compare against the current XML object.
		@return If the XML object matches the `value` parameter, then `true`;
		otherwise `false`.
	**/
	public inline function contains(value:Dynamic):Bool
	{
		return this.contains(value);
	}

	/**
		Returns a copy of the given XML object. The copy is a duplicate of the
		entire tree of nodes. The copied XML object has no parent and returns
		`null` if you attempt to call the `parent()` method.
	**/
	public inline function copy():XML
	{
		return this.copy();
	}

	/**
		The `delete` operator, as `openfl.Lib.delete()`: removes the
		properties of the given name. With `attribute`, a QName or a String is
		the name of an attribute.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, or field access, which this is the same as.
	**/
	@:noCompletion public inline function deleteProperty(name:Dynamic, attribute:Bool = false):Bool
	{
		return this.deleteProperty(name, attribute);
	}

	/**
		Returns all descendants (children, grandchildren, great-grandchildren,
		and so on) of the XML object that have the given `name` parameter.
		The `name` parameter is optional. The `name` parameter can be a QName
		object, a String data type or any other data type that is then
		converted to a String data type.

		To return all descendants, use the `"*"` parameter. If no parameter
		is passed, the string `"*"` is passed and returns all descendants of
		the XML object. A name that starts with `@` returns the attributes of
		that name of the XML object and its descendants.

		This is the method to use where ActionScript 3.0 uses the descendant
		accessor (`..`) operator.

		A QName object matches the elements in its namespace and the ones in
		no namespace alike, as it does in Flash Player.

		@param name The name of the element to match.
		@return An XMLList object of matching descendants. If there are no
		descendants, returns an empty XMLList object.
	**/
	public inline function descendants(?name:Dynamic):XMLList
	{
		return this.descendants(name);
	}

	/**
		Lists the elements of an XML object. An element consists of a start
		and an end tag, like `<first></first>`. The `name` parameter is
		optional. The `name` parameter can be a QName object, a String data
		type, or any other data type that is then converted to a String data
		type. Use the `name` parameter to list a specific element.

		To list all elements, use the asterisk (`*`) as the parameter. The
		asterisk is also the default parameter.

		A QName object matches the elements in its namespace only, and a
		QName object without a namespace matches none, as in Flash Player.

		@param name The name of the element.
		@return An XMLList object of the element's content.
	**/
	public inline function elements(?name:Dynamic):XMLList
	{
		return this.elements(name);
	}

	/**
		The filtering predicate operator of ActionScript 3.0,
		`xml.(predicate)`: an XMLList object of this XML object if `predicate`
		returns `true` for it, and an empty one if not.

		This method is not available when targeting Flash.

		@param predicate The test, given the XML object.
		@return A new XMLList object.
	**/
	public inline function filter(predicate:XML->Bool):XMLList
	{
		return this.filter(cast predicate);
	}

	/**
		The descendant accessor (`..`) of ActionScript 3.0: the descendants of
		the given name, a QName matching its namespace only.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, or field access, which this is the same as.
	**/
	@:noCompletion public inline function getDescendants(name:Dynamic, attribute:Bool = false):XMLList
	{
		return this.getDescendants(name, attribute);
	}

	/**
		The value of a property, as ActionScript 3.0 reads `xml.name`,
		`xml.@name`, `xml[name]` or `xml.ns::name`: an XMLList object for a
		name, a QName matching its namespace only, and for an index the XML
		object itself (index 0) or `null`.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, or field access, which this is the same as.
	**/
	@:noCompletion public inline function getProperty(name:Dynamic, attribute:Bool = false):Dynamic
	{
		return this.getProperty(name, attribute);
	}

	/**
		Checks to see whether the XML object contains complex content. An XML
		object contains complex content if it has child elements. XML objects
		that represent attributes, comments, processing instructions, and
		text nodes do not have complex content.
	**/
	public inline function hasComplexContent():Bool
	{
		return this.hasComplexContent();
	}

	/**
		Checks to see whether the object has the property specified by the
		`name` parameter.

		This method is not part of Haxe's externs for Flash Player, so it is
		not available when targeting Flash.

		@param name The property to match: an element name, an attribute name
		that starts with `@`, or an index.
		@return If the property exists, `true`; otherwise `false`.
	**/
	public inline function hasOwnProperty(name:Dynamic):Bool
	{
		return this.hasOwnProperty(name);
	}

	/**
		The `in` operator of ActionScript 3.0, `name in object`: whether the
		XML object has a property of the name, as `hasOwnProperty()`
		tells, or the name is one that the prototype of XML has in Flash
		Player, such as `"toString"`. A QName is taken as its string.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public inline function hasProperty(name:Dynamic):Bool
	{
		return this.hasProperty(name);
	}

	/**
		Checks to see whether the XML object contains simple content. An XML
		object contains simple content if it represents a text node, an
		attribute node, or an XML element that has no child elements. XML
		objects that represent comments and processing instructions do not
		contain simple content.
	**/
	public inline function hasSimpleContent():Bool
	{
		return this.hasSimpleContent();
	}

	/**
		Lists the namespaces for the XML object, based on the object's parent.

		@return An array of Namespace objects.
	**/
	public inline function inScopeNamespaces():Array<Namespace>
	{
		return this.inScopeNamespaces();
	}

	/**
		Inserts the given `child2` parameter after the `child1` parameter in
		this XML object and returns the resulting object. If the `child1`
		parameter is `null`, the method inserts the contents of `child2`
		before all children of the XML object (in other words, after none). If
		`child1` is provided, but it does not exist in the XML object, the XML
		object is not modified and `null` is returned.

		If you call this method on an XML child that is not an element (text,
		attributes, comments, pi, and so on) `null` is returned.

		@param child1 The object in the source object that you insert before
		`child2`.
		@param child2 The object to insert. An XML object leaves the parent it
		had.
		@return The resulting XML object or `null`.
	**/
	public inline function insertChildAfter(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return this.insertChildAfter(child1, child2);
	}

	/**
		Inserts the given `child2` parameter before the `child1` parameter in
		this XML object and returns the resulting object. If the `child1`
		parameter is `null`, the method inserts the contents of `child2` after
		all children of the XML object (in other words, before none). If
		`child1` is provided, but it does not exist in the XML object, the XML
		object is not modified and `null` is returned.

		If you call this method on an XML child that is not an element (text,
		attributes, comments, pi, and so on) `null` is returned.

		@param child1 The object in the source object that you insert after
		`child2`.
		@param child2 The object to insert. An XML object leaves the parent it
		had.
		@return The resulting XML object or `null`.
	**/
	public inline function insertChildBefore(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return this.insertChildBefore(child1, child2);
	}

	/**
		For XML objects, this method always returns the integer `1`. The
		`length()` method of the XMLList class returns a value of `1` for an
		XMLList object that contains only one value.
	**/
	public inline function length():Int
	{
		return this.length();
	}

	/**
		Gives the local name portion of the qualified name of the XML object.

		@return The local name, or `null` for a text node or a comment.
	**/
	public inline function localName():String
	{
		return this.localName();
	}

	/**
		Gives the qualified name for the XML object.

		@return The qualified name, or `null` for a text node or a comment.
	**/
	public inline function name():QName
	{
		return this.name();
	}

	/**
		If no parameter is provided, gives the namespace associated with the
		qualified name of this XML object. If a `prefix` parameter is
		specified, the method returns the namespace that matches the `prefix`
		parameter and that is in scope for the XML object. If there is no such
		namespace, the method returns `null`.

		@param prefix The prefix you want to match.
		@return The namespace, or `null`.
	**/
	public inline function namespace(?prefix:Dynamic):Namespace
	{
		return this.namespace(prefix);
	}

	/**
		Lists namespace declarations associated with the XML object in the
		context of its parent.

		@return An array of Namespace objects.
	**/
	public inline function namespaceDeclarations():Array<Namespace>
	{
		return this.namespaceDeclarations();
	}

	/**
		Specifies the type of node: `"text"`, `"comment"`,
		`"processing-instruction"`, `"attribute"`, or `"element"`.
	**/
	public inline function nodeKind():String
	{
		return this.nodeKind();
	}

	/**
		For the XML object and all descendant XML objects, merges adjacent
		text nodes and eliminates empty text nodes.

		@return The resulting normalized XML object.
	**/
	public inline function normalize():XML
	{
		return this.normalize();
	}

	/**
		Returns the function that `setNotification()` was given for this XML
		object, or `null`.
	**/
	public inline function notification():Function
	{
		return this.notification();
	}

	/**
		Returns the parent of the XML object. If the XML object has no parent,
		the method returns `null`.
	**/
	public inline function parent():XML
	{
		return this.parent();
	}

	/**
		Inserts a copy of the provided `child` object into the XML element
		before any existing XML properties for that element.

		An XML object is inserted as it is, not as a copy, and leaves the
		parent it had. Call `copy()` first to keep the two apart.

		@param value The object to insert.
		@return The resulting XML object.
	**/
	public inline function prependChild(value:Dynamic):XML
	{
		return this.prependChild(value);
	}

	/**
		If a `name` parameter is provided, lists all the children of the XML
		object that contain processing instructions with that name. With no
		parameters, the method lists all the children of the XML object that
		contain any processing instructions. Processing instructions are only
		kept when `XML.ignoreProcessingInstructions` is `false` at the time
		the XML is parsed.

		@param name The name of the processing instructions to match.
		@return A list of matching child objects.
	**/
	public inline function processingInstructions(?name:Dynamic):XMLList
	{
		return this.processingInstructions(name);
	}

	/**
		Checks whether the property `name` is in the set of properties that
		can be iterated. For an XML object, that is the property `0` only.

		This method is not part of Haxe's externs for Flash Player, so it is
		not available when targeting Flash.

		@param name The property that you want to check.
	**/
	public inline function propertyIsEnumerable(name:Dynamic):Bool
	{
		return this.propertyIsEnumerable(name);
	}

	/**
		Removes the given namespace for this object and all descendants. The
		`removeNamespace()` method does not remove a namespace if it is
		referenced by the object's qualified name or the qualified name of the
		object's attributes.

		As in Flash Player, that only holds for the Namespace object that is
		in scope, the one `namespace()` and `namespaceDeclarations()` return.
		A Namespace object that is equal to it is removed, and the names that
		used its prefix are then written in the default namespace or with a
		generated prefix.

		@param ns The namespace to remove.
		@return A copy of the resulting XML object.
	**/
	public inline function removeNamespace(ns:Dynamic):XML
	{
		return this.removeNamespace(ns);
	}

	/**
		Replaces the properties specified by the `propertyName` parameter with
		the given `value` parameter. If no properties match `propertyName`,
		the XML object is left unmodified.

		Replacing a property with an empty XMLList object removes it.

		@param propertyName Can be a numeric value, an unqualified name for a
		set of XML elements, a qualified name for a set of XML elements, or
		the asterisk wildcard (`"*"`). Use an unqualified name to identify XML
		elements in the default namespace.
		@param value The replacement value. This can be an XML object, an
		XMLList object, or any value that can be converted with `toString()`.
		An XML or XMLList object is copied.
		@return The resulting XML object, with the matching properties
		replaced.
	**/
	public inline function replace(propertyName:Dynamic, value:Dynamic):XML
	{
		return this.replace(propertyName, value);
	}

	/**
		Replaces the child properties of the XML object with the specified set
		of XML properties, provided in the `value` parameter.

		@param value The replacement XML properties. Can be a single XML
		object or an XMLList object.
		@return The resulting XML object.
	**/
	public inline function setChildren(value:Dynamic):XML
	{
		return this.setChildren(value);
	}

	/**
		Changes the local name of the XML object to the given `name`
		parameter.

		@param name The replacement name for the local name.
	**/
	public inline function setLocalName(name:Dynamic):Void
	{
		this.setLocalName(name);
	}

	/**
		Sets the name of the XML object to the given qualified name or
		attribute name.

		@param name The new name for the object.
	**/
	public inline function setName(name:Dynamic):Void
	{
		this.setName(name);
	}

	/**
		Sets the namespace associated with the XML object.

		@param ns The new namespace.
	**/
	public inline function setNamespace(ns:Dynamic):Void
	{
		this.setNamespace(ns);
	}

	/**
		Sets a function that is called each time this XML object, or anything
		below it, changes. The function of the object that changed is called
		first, then that of its parent, and so on up. A copy has no function,
		and neither has an XML object that is not an element.

		The function is given five arguments: the XML object it was set on, the
		kind of change, the XML object that changed, and a value and a detail
		that depend on the kind.

		| Kind | Value | Detail |
		| --- | --- | --- |
		| `"attributeAdded"` | the name | the value |
		| `"attributeChanged"` | the name | the value it had |
		| `"attributeRemoved"` | the name | the value it had |
		| `"nameSet"` | the new name | the name it had |
		| `"namespaceAdded"` | the Namespace | `null` |
		| `"namespaceRemoved"` | the Namespace | `null` |
		| `"namespaceSet"` | the Namespace | `null` |
		| `"nodeAdded"` | the new child, or an XMLList object | `null` |
		| `"nodeChanged"` | the new child, or an XMLList object | the child that was in its place |
		| `"nodeRemoved"` | the child it had | `null` |
		| `"textSet"` | the new text | the text it had, or the child that was in its place |

		@param f The function, or `null` to take away the one that is set.
		@return `null`
	**/
	public inline function setNotification(f:Function):Dynamic
	{
		return this.setNotification(f);
	}

	/**
		Assigns a property, as ActionScript 3.0 assigns `xml.name`,
		`xml.@name`, `xml[name]` or `xml.ns::name`.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, or field access, which this is the same as.

		@throws TypeError The name is an index (#1087).
	**/
	@:noCompletion public inline function setProperty(name:Dynamic, value:Dynamic, attribute:Bool = false):Void
	{
		this.setProperty(name, value, attribute);
	}

	/**
		Returns an XMLList object of all XML properties of the XML object that
		represent XML text nodes.
	**/
	public inline function text():XMLList
	{
		return this.text();
	}

	/**
		Provides an overridable method for customizing the JSON encoding of
		values in an XML object. By default, the value is the string `"XML"`.

		@param k The key of the property that is being encoded.
	**/
	public inline function toJSON(k:String):Dynamic
	{
		return this.toJSON(k);
	}

	/**
		Returns a string representation of the XML object. The rules for this
		conversion depend on whether the XML object has simple content or
		complex content:

		- If the XML object has simple content, `toString()` returns the
		String contents of the XML object with the start tag, attributes,
		namespace declarations, and end tag stripped.
		- If the XML object has complex content, `toString()` returns an XML
		encoded String representing the entire XML object, including the start
		tag, attributes, namespace declarations, and end tag.

		To return the entire XML object every time, use `toXMLString()`.
	**/
	public inline function toString():String
	{
		return this.toString();
	}

	/**
		Returns a string representation of the XML object. Unlike the
		`toString()` method, the `toXMLString()` method always returns the
		start tag, attributes, and end tag of the XML object, regardless of
		whether the XML object has simple content or complex content.

		Namespaces are written as Flash Player writes them. An element in no
		namespace is never given `xmlns=""`, so one that is inside an element
		with a default namespace is read back in that namespace. A namespace
		without a prefix in scope is declared as the default namespace, or
		with a generated prefix such as `aaa` when a default namespace is
		in scope already.
	**/
	public inline function toXMLString():String
	{
		return this.toXMLString();
	}

	/**
		Returns the XML object.
	**/
	public inline function valueOf():XML
	{
		return this;
	}

	@:op(A == B) @:noCompletion private static inline function __equals(a:XML, b:XML):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A == B) @:noCompletion private static inline function __equalsList(a:XML, b:XMLList):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A == B) @:commutative @:noCompletion private static inline function __equalsString(a:XML, b:String):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:noCompletion private static inline function __notEquals(a:XML, b:XML):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:noCompletion private static inline function __notEqualsList(a:XML, b:XMLList):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:commutative @:noCompletion private static inline function __notEqualsString(a:XML, b:String):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A + B) @:noCompletion private static inline function __concat(a:XML, b:XML):XMLList
	{
		return E4XList.concat(a, b);
	}

	@:op(A + B) @:noCompletion private static inline function __concatList(a:XML, b:XMLList):XMLList
	{
		return E4XList.concat(a, b);
	}

	@:op(a.b) @:noCompletion private inline function __fieldRead(name:String):XMLList
	{
		return this.__getProperty(E4XName.from(name));
	}

	#if haxe4
	@:op(a.b) @:noCompletion private inline function __fieldWrite(name:String, value:Dynamic):Dynamic
	{
		this.__setProperty(E4XName.from(name), value);
		return value;
	}
	#end

	// Get & Set Methods

	@:noCompletion private static inline function get_ignoreComments():Bool
	{
		return E4XNode.ignoreComments;
	}

	@:noCompletion private static inline function set_ignoreComments(value:Bool):Bool
	{
		return E4XNode.ignoreComments = value;
	}

	@:noCompletion private static inline function get_ignoreProcessingInstructions():Bool
	{
		return E4XNode.ignoreProcessingInstructions;
	}

	@:noCompletion private static inline function set_ignoreProcessingInstructions(value:Bool):Bool
	{
		return E4XNode.ignoreProcessingInstructions = value;
	}

	@:noCompletion private static inline function get_ignoreWhitespace():Bool
	{
		return E4XNode.ignoreWhitespace;
	}

	@:noCompletion private static inline function set_ignoreWhitespace(value:Bool):Bool
	{
		return E4XNode.ignoreWhitespace = value;
	}

	@:noCompletion private static inline function get_prettyIndent():Int
	{
		return E4XNode.prettyIndent;
	}

	@:noCompletion private static inline function set_prettyIndent(value:Int):Int
	{
		return E4XNode.prettyIndent = value;
	}

	@:noCompletion private static inline function get_prettyPrinting():Bool
	{
		return E4XNode.prettyPrinting;
	}

	@:noCompletion private static inline function set_prettyPrinting(value:Bool):Bool
	{
		return E4XNode.prettyPrinting = value;
	}
}
#else
typedef XML = flash.xml.XML;
#end

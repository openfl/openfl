package openfl.xml;

#if !flash
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.xml._internal.E4XList;
import openfl.xml._internal.E4XName;
import openfl.xml._internal.E4XNode;

/**
	The XMLList class contains methods for working with one or more XML
	elements. An XMLList object can represent one or more XML objects or
	elements (including multiple nodes or attributes), so you can call methods
	on the elements as a group or on the individual elements in the
	collection.

	If an XMLList object has only one XML element, you can use the XML class
	methods on the XMLList object directly. If you attempt to use XML class
	methods with an XMLList object containing more than one XML object, an
	exception is thrown.

	Read an item with array access, `list[0]`, which returns `null` when the
	list has no item at that index, and loop over the items with
	`for (item in list)`. Assigning to an index replaces that item where it
	is, in the list and in its parent.

	Outside of Flash Player, an XMLList object also resolves the names of
	child elements, so `xml.order.item` reads the `item` elements of every
	`order` element. Haxe's externs for Flash Player do not have this, nor the
	iterator: there, call `child()` and loop over the indices.

	The `==` operator compares XMLList objects as E4X does: two lists are
	equal when their items are, and a list with one item is equal to whatever
	that item is equal to. The `+` operator joins XMLList and XML objects into
	a new XMLList object, as in ActionScript 3.0: `list += xml` adds an item
	to `list` without changing where the items are.

	Because XMLList is an abstract in Haxe, a value cannot be tested with
	`Std.isOfType(value, XMLList)`.

	**Warning!** These `openfl.xml` classes are provided to assist developers
	porting code from ActionScript 3.0 to OpenFL and Haxe. New OpenFL projects
	should prefer Haxe's `Xml` class to parse and generate XML data.

	@see `openfl.xml.XML`
	@see `openfl.utils.Namespace`
	@see `openfl.utils.QName`
	@see [Haxe Manual: Getting started with Xml](https://haxe.org/manual/std-Xml-getting-started.html)
**/
@:access(openfl.xml._internal.E4XList)
@:access(openfl.xml._internal.E4XNode)
abstract XMLList(E4XList) from E4XList to E4XList
{
	/**
		Creates a new XMLList object.

		@param value Any object that can be converted to an XMLList object: a
		string of markup, which may hold any number of nodes, an XML object,
		or an XMLList object. If no value is passed, the list is empty.
		@throws TypeError The markup is not well-formed.
	**/
	public inline function new(?value:Dynamic)
	{
		this = E4XList.create(value);
	}

	/**
		The `+` operator of ActionScript 3.0 for two XML or XMLList objects: a
		new XMLList object of the items of `a`, then those of `b`. They are
		the same XML objects, not copies. The `+` operator of XMLList does the
		same.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public static inline function concat(a:Dynamic, b:Dynamic):XMLList
	{
		return E4XList.concat(a, b);
	}

	/**
		The `XMLList()` function of ActionScript 3.0, which converts without
		copying: an XMLList object is returned as it is, an XML object is put
		in a new list, and any other value is converted as by
		`new XMLList(value)`.

		Serves compiled ActionScript 3.0 code.

		@throws TypeError The value is markup that is not well-formed.
	**/
	@:noCompletion public static inline function convert(value:Dynamic):XMLList
	{
		return E4XList.convert(value);
	}

	/**
		Calls the `addNamespace()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.addNamespace()`
	**/
	public inline function addNamespace(ns:Dynamic):XML
	{
		return this.addNamespace(ns);
	}

	/**
		Calls the `appendChild()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.appendChild()`
	**/
	public inline function appendChild(child:Dynamic):XML
	{
		return this.appendChild(child);
	}

	/**
		Calls the `attribute()` method of each XML object and returns an
		XMLList object of the results. The results match the given
		`attributeName` parameter. If there is no match, the `attribute()`
		method returns an empty XMLList object.

		@param attributeName The name of the attribute that you want to
		include in an XMLList object.
	**/
	public inline function attribute(attributeName:Dynamic):XMLList
	{
		return this.attribute(attributeName);
	}

	/**
		Calls the `attributes()` method of each XML object and returns an
		XMLList object of attributes for each XML object.
	**/
	public inline function attributes():XMLList
	{
		return this.attributes();
	}

	/**
		Calls the `child()` method of each XML object and returns an XMLList
		object that contains the results in order.

		@param propertyName The element name or integer of the XML child.
	**/
	public inline function child(propertyName:Dynamic):XMLList
	{
		return this.child(propertyName);
	}

	/**
		Calls the `childIndex()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.childIndex()`
	**/
	public inline function childIndex():Int
	{
		return this.childIndex();
	}

	/**
		Calls the `children()` method of each XML object and returns an
		XMLList object that contains the results.
	**/
	public inline function children():XMLList
	{
		return this.children();
	}

	/**
		Calls the `comments()` method of each XML object and returns an
		XMLList of comments.
	**/
	public inline function comments():XMLList
	{
		return this.comments();
	}

	/**
		Checks whether the XMLList object contains an XML object that is equal
		to the given `value` parameter.

		@param value An XML object to compare against the current XMLList
		object.
	**/
	public inline function contains(value:Dynamic):Bool
	{
		return this.contains(value);
	}

	/**
		Returns a copy of the given XMLList object. The copy is a duplicate of
		the entire tree of nodes. The copied XML objects have no parent.
	**/
	public inline function copy():XMLList
	{
		return this.copy();
	}

	/**
		The `delete` operator, as `openfl.Lib.delete()`: removes an item of
		the list, for an index, or the properties of the given name of each
		XML object. With `attribute`, a QName or a String is the name of an
		attribute.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, array access or field access, which this is the same as.
	**/
	@:noCompletion public inline function deleteProperty(name:Dynamic, attribute:Bool = false):Bool
	{
		return this.deleteProperty(name, attribute);
	}

	/**
		Returns all descendants (children, grandchildren, great-grandchildren,
		and so on) of the XML objects that have the given `name` parameter.
		To return all descendants, use the asterisk (`*`) parameter. If no
		parameter is passed, the string `"*"` is passed and returns all
		descendants of the XML objects.

		@param name The name of the element to match.
	**/
	public inline function descendants(?name:Dynamic):XMLList
	{
		return this.descendants(name);
	}

	/**
		Calls the `elements()` method of each XML object and returns an
		XMLList object that contains the results. If no parameter is passed,
		the string `"*"` is passed and every element is returned.

		@param name The name of the elements to match.
	**/
	public inline function elements(?name:Dynamic):XMLList
	{
		return this.elements(name);
	}

	/**
		The filtering predicate operator of ActionScript 3.0,
		`list.(predicate)`: an XMLList object of the XML objects of the list
		for which `predicate` returns `true`, in order. They are the same XML
		objects, not copies.

		This method is not available when targeting Flash.

		```haxe
		var item = xml.child("item").filter(item -> item.attribute("id") == "1");
		```

		@param predicate The test, given each XML object.
		@return A new XMLList object.
	**/
	public inline function filter(predicate:XML->Bool):XMLList
	{
		return this.filter(cast predicate);
	}

	/**
		The descendant accessor (`..`) of ActionScript 3.0: the descendants of
		the given name of each XML object, a QName matching its namespace only.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, array access or field access, which this is the same as.
	**/
	@:noCompletion public inline function getDescendants(name:Dynamic, attribute:Bool = false):XMLList
	{
		return this.getDescendants(name, attribute);
	}

	/**
		The value of a property, as ActionScript 3.0 reads `list.name`,
		`list.@name`, `list[name]` or `list.ns::name`: an XMLList object for a
		name, a QName matching its namespace only, and for an index the XML
		object at that index or `null`.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, array access or field access, which this is the same as.
	**/
	@:noCompletion public inline function getProperty(name:Dynamic, attribute:Bool = false):Dynamic
	{
		return this.getProperty(name, attribute);
	}

	/**
		Checks whether the XMLList object contains complex content. An XMLList
		object is considered to contain complex content if it is not empty and
		either of the following conditions is true: it contains a single XML
		item with complex content, or it contains elements.
	**/
	public inline function hasComplexContent():Bool
	{
		return this.hasComplexContent();
	}

	/**
		Checks for the property specified by `name`.

		This method is not part of Haxe's externs for Flash Player, so it is
		not available when targeting Flash.

		@param name The property to match: an element name, an attribute name
		that starts with `@`, or an index.
	**/
	public inline function hasOwnProperty(name:Dynamic):Bool
	{
		return this.hasOwnProperty(name);
	}

	/**
		The `in` operator of ActionScript 3.0, `name in object`: whether the
		XML objects of the list have a property of the name, as `hasOwnProperty()`
		tells, or the name is one that the prototype of XML has in Flash
		Player, such as `"toString"`. A QName is taken as its string.

		Serves compiled ActionScript 3.0 code.
	**/
	@:noCompletion public inline function hasProperty(name:Dynamic):Bool
	{
		return this.hasProperty(name);
	}

	/**
		Checks whether the XMLList object contains simple content. An XMLList
		object is considered to contain simple content if it is empty, if it
		contains a single XML item with simple content, or if it contains no
		elements.
	**/
	public inline function hasSimpleContent():Bool
	{
		return this.hasSimpleContent();
	}

	/**
		Calls the `inScopeNamespaces()` method of the one XML object in the
		list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.inScopeNamespaces()`
	**/
	public inline function inScopeNamespaces():Array<Namespace>
	{
		return this.inScopeNamespaces();
	}

	/**
		Calls the `insertChildAfter()` method of the one XML object in the
		list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.insertChildAfter()`
	**/
	public inline function insertChildAfter(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return this.insertChildAfter(child1, child2);
	}

	/**
		Calls the `insertChildBefore()` method of the one XML object in the
		list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.insertChildBefore()`
	**/
	public inline function insertChildBefore(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return this.insertChildBefore(child1, child2);
	}

	/**
		An iterator over the XML objects of the list, so that it can be used
		in a `for` loop, where ActionScript 3.0 uses `for each`.

		This method is not available when targeting Flash.
	**/
	public inline function iterator():Iterator<XML>
	{
		return cast this.iterator();
	}

	/**
		Returns the number of properties in the XMLList object.
	**/
	public inline function length():Int
	{
		return this.length();
	}

	/**
		Calls the `localName()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.localName()`
	**/
	public inline function localName():String
	{
		return this.localName();
	}

	/**
		Calls the `name()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.name()`
	**/
	public inline function name():QName
	{
		return this.name();
	}

	/**
		Calls the `namespace()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.namespace()`
	**/
	public inline function namespace(?prefix:Dynamic):Namespace
	{
		return this.namespace(prefix);
	}

	/**
		Calls the `namespaceDeclarations()` method of the one XML object in
		the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.namespaceDeclarations()`
	**/
	public inline function namespaceDeclarations():Array<Namespace>
	{
		return this.namespaceDeclarations();
	}

	/**
		Calls the `nodeKind()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.nodeKind()`
	**/
	public inline function nodeKind():String
	{
		return this.nodeKind();
	}

	/**
		Merges adjacent text nodes and eliminates empty text nodes for each of
		the following: all text nodes in the XMLList, all the XML objects
		contained in the XMLList, and the descendants of all the XML objects
		in the XMLList.

		@return The normalized XMLList object.
	**/
	public inline function normalize():XMLList
	{
		return this.normalize();
	}

	/**
		Returns the parent of the XMLList object if all items in the XMLList
		object have the same parent. If the XMLList object has no parent or
		different parents, the method returns `null`.
	**/
	public inline function parent():XML
	{
		return this.parent();
	}

	/**
		Calls the `prependChild()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.prependChild()`
	**/
	public inline function prependChild(value:Dynamic):XML
	{
		return this.prependChild(value);
	}

	/**
		If a `name` parameter is provided, lists all the children of the
		XMLList object that contain processing instructions with that name.
		With no parameters, the method lists all the children of the XMLList
		object that contain any processing instructions.

		@param name The name of the processing instructions to match.
	**/
	public inline function processingInstructions(?name:Dynamic):XMLList
	{
		return this.processingInstructions(name);
	}

	/**
		Checks whether the property `name` is in the set of properties that
		can be iterated: the indices of the list.

		This method is not part of Haxe's externs for Flash Player, so it is
		not available when targeting Flash.

		@param name The property to check.
	**/
	public inline function propertyIsEnumerable(name:Dynamic):Bool
	{
		return this.propertyIsEnumerable(name);
	}

	/**
		Calls the `removeNamespace()` method of the one XML object in the
		list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.removeNamespace()`
	**/
	public inline function removeNamespace(ns:Dynamic):XML
	{
		return this.removeNamespace(ns);
	}

	/**
		Calls the `replace()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.replace()`
	**/
	public inline function replace(propertyName:Dynamic, value:Dynamic):XML
	{
		return this.replace(propertyName, value);
	}

	/**
		Calls the `setChildren()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.setChildren()`
	**/
	public inline function setChildren(value:Dynamic):XML
	{
		return this.setChildren(value);
	}

	/**
		Calls the `setLocalName()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.setLocalName()`
	**/
	public inline function setLocalName(name:Dynamic):Void
	{
		this.setLocalName(name);
	}

	/**
		Calls the `setName()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.setName()`
	**/
	public inline function setName(name:Dynamic):Void
	{
		this.setName(name);
	}

	/**
		Calls the `setNamespace()` method of the one XML object in the list.

		@throws TypeError The list does not contain exactly one item.
		@see `openfl.xml.XML.setNamespace()`
	**/
	public inline function setNamespace(ns:Dynamic):Void
	{
		this.setNamespace(ns);
	}

	/**
		Assigns a property, as ActionScript 3.0 assigns `list.name`,
		`list.@name`, `list[index]` or `list.ns::name`.

		Serves compiled ActionScript 3.0 code. In Haxe, use the methods of the
		class, array access or field access, which this is the same as.

		@throws TypeError The name is not an index and the list holds more
		than one item (#1089).
	**/
	@:noCompletion public inline function setProperty(name:Dynamic, value:Dynamic, attribute:Bool = false):Void
	{
		this.setProperty(name, value, attribute);
	}

	/**
		Calls the `text()` method of each XML object and returns an XMLList
		object that contains the results.
	**/
	public inline function text():XMLList
	{
		return this.text();
	}

	/**
		Provides an overridable method for customizing the JSON encoding of
		values in an XMLList object. By default, the value is the string
		`"XMLList"`.

		@param k The key of the property that is being encoded.
	**/
	public inline function toJSON(k:String):Dynamic
	{
		return this.toJSON(k);
	}

	/**
		Returns a string representation of all the XML objects in an XMLList
		object. The rules for this conversion depend on whether the XML object
		has simple content or complex content:

		- If the XMLList object has simple content, `toString()` returns the
		text of its items, one after another, without tags.
		- If the XMLList object has complex content, `toString()` returns the
		markup of its items, one per line, as `toXMLString()` does.
	**/
	public inline function toString():String
	{
		return this.toString();
	}

	/**
		Returns a string representation of all the XML objects in an XMLList
		object. Unlike the `toString()` method, the `toXMLString()` method
		always returns the start tag, attributes, and end tag of the XML
		object, regardless of whether the XML object has simple content or
		complex content. The items are separated by a newline.
	**/
	public inline function toXMLString():String
	{
		return this.toXMLString();
	}

	/**
		Returns the XMLList object.
	**/
	public inline function valueOf():XMLList
	{
		return this;
	}

	@:op(A == B) @:noCompletion private static inline function __equals(a:XMLList, b:XMLList):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A == B) @:noCompletion private static inline function __equalsXML(a:XMLList, b:XML):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A == B) @:commutative @:noCompletion private static inline function __equalsString(a:XMLList, b:String):Bool
	{
		return E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:noCompletion private static inline function __notEquals(a:XMLList, b:XMLList):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:noCompletion private static inline function __notEqualsXML(a:XMLList, b:XML):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A != B) @:commutative @:noCompletion private static inline function __notEqualsString(a:XMLList, b:String):Bool
	{
		return !E4XNode.__operatorEquals(a, b);
	}

	@:op(A + B) @:noCompletion private static inline function __concat(a:XMLList, b:XMLList):XMLList
	{
		return E4XList.concat(a, b);
	}

	@:op(A + B) @:noCompletion private static inline function __concatXML(a:XMLList, b:XML):XMLList
	{
		return E4XList.concat(a, b);
	}

	@:arrayAccess @:noCompletion private inline function __arrayRead(index:Int):XML
	{
		return this.__getByIndex(index);
	}

	@:arrayAccess @:noCompletion private inline function __arrayWrite(index:Int, value:Dynamic):Dynamic
	{
		this.__putByIndex(index, value);
		return value;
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
}
#else
typedef XMLList = flash.xml.XMLList;
#end

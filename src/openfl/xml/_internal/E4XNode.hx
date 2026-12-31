package openfl.xml._internal;

#if !flash
import openfl.errors.TypeError;
import openfl.utils.Function;
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.utils._internal.AS3Number;

/**
	One node of an E4X tree, and the object an `openfl.xml.XML` value holds.

	The public methods are the ones `XML` has in ActionScript 3.0, and they
	follow ECMA-357 (ECMAScript for XML), second edition. Section numbers in
	the comments below refer to it.

	It is the class of XML values at run time, and is kept whole in every
	build, so that code that handles values of unknown type, such as compiled
	ActionScript 3.0, can find an XML value with `Std.isOfType(value, E4XNode)`
	and reach its properties through `IE4XObject`.
**/
@:access(openfl.utils.Namespace)
@:access(openfl.utils.QName)
@:access(openfl.xml._internal.E4XList)
@:access(openfl.xml._internal.E4XParser)
@:keep
@:noCompletion
@SuppressWarnings(["checkstyle:FieldDocComment", "checkstyle:Dynamic"])
class E4XNode implements IE4XObject
{
	public static inline var ELEMENT:Int = 1;
	public static inline var ATTRIBUTE:Int = 2;
	public static inline var TEXT:Int = 3;
	public static inline var COMMENT:Int = 4;
	public static inline var PROCESSING_INSTRUCTION:Int = 5;
	public static inline var XML_NAMESPACE:String = "http://www.w3.org/XML/1998/namespace";

	// the properties that XML.prototype and XMLList.prototype have in Flash
	// Player, which the in operator finds
	@:noCompletion private static var __prototypeNames:Array<String> = [
		"addNamespace", "appendChild", "attribute", "attributes", "child", "childIndex", "children", "comments", "contains", "copy", "descendants",
		"elements", "hasComplexContent", "hasOwnProperty", "hasSimpleContent", "inScopeNamespaces", "insertChildAfter", "insertChildBefore",
		"length", "localName", "name", "namespace", "namespaceDeclarations", "nodeKind", "normalize", "parent", "processingInstructions",
		"prependChild", "propertyIsEnumerable", "removeNamespace", "replace", "setChildren", "setLocalName", "setName", "setNamespace", "text",
		"toJSON", "toString", "toXMLString", "valueOf", "constructor", "isPrototypeOf", "setPropertyIsEnumerable", "toLocaleString"
	];

	/**
		The URI of the default XML namespace, `""` (no namespace) unless it is
		set. While it is set, a name without a namespace matches an element or
		an attribute in it as well as one in no namespace, an element created
		under such a name, or parsed without a namespace, goes in it, and so
		does `new QName(name)`, as `default xml namespace = ns` does in
		ActionScript 3.0.

		Serves compiled ActionScript 3.0 code. ActionScript's default
		namespace belongs to the code that sets it, so that code puts back
		the value it found when it returns, and around calls out of it.
	**/
	public static var defaultNamespace(get, set):String;

	public static var ignoreComments:Bool = true;
	public static var ignoreProcessingInstructions:Bool = true;
	public static var ignoreWhitespace:Bool = true;
	public static var prettyIndent:Int = 2;
	public static var prettyPrinting:Bool = true;

	@:noCompletion private var __attributes:Array<E4XNode>;
	@:noCompletion private var __cdata:Bool;
	@:noCompletion private var __children:Array<E4XNode>;
	@:noCompletion private var __kind:Int;
	@:noCompletion private var __localName:String;

	// the namespaces this element declares, in the order they were declared
	@:noCompletion private var __namespaces:Array<Namespace>;
	@:noCompletion private var __notification:Function;
	@:noCompletion private var __parent:E4XNode;

	// null when the name has no prefix of its own, so one is looked up or made
	@:noCompletion private var __prefix:String;
	@:noCompletion private var __uri:String;
	@:noCompletion private var __value:String;

	// whether a program has ever called setNotification(), so that the others
	// don't look for functions at every change
	@:noCompletion private static var __watched:Bool = false;

	@:noCompletion private function new(kind:Int)
	{
		__kind = kind;
		if (kind == ELEMENT)
		{
			__attributes = [];
			__children = [];
		}
	}

	/**
		The `XML()` function: section 13.4.1. An XML value is returned as it
		is, and the one item of an XMLList; anything else is converted as
		`new XML(value)` converts it.
	**/
	public static function convert(value:Dynamic):E4XNode
	{
		if ((value is E4XNode))
		{
			return cast value;
		}
		if ((value is E4XList))
		{
			var list:E4XList = cast value;
			if (list.__nodes.length == 1) return list.__nodes[0];
			throw __markupError();
		}
		return create(value);
	}

	/**
		`new XML(value)`: section 13.4.2.
	**/
	public static function create(?value:Dynamic):E4XNode
	{
		if (value == null)
		{
			return __createText("");
		}
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			return node.copy();
		}
		if ((value is E4XList))
		{
			var list:E4XList = cast value;
			if (list.__nodes.length == 1)
			{
				return list.__nodes[0].copy();
			}
			throw __markupError();
		}

		var nodes = E4XParser.parse(__toString(value));
		if (nodes.length > 1)
		{
			// what stands beside the root element is not part of the XML object
			var elements = [];
			for (node in nodes)
			{
				if (node.__kind == ELEMENT) elements.push(node);
			}
			if (elements.length == 1)
			{
				return elements[0];
			}
			if (elements.length == 0)
			{
				var others = [];
				for (node in nodes)
				{
					if (node.__kind != TEXT || node.__cdata || !__isWhitespace(node.__value)) others.push(node);
				}
				nodes = others;
			}
			if (nodes.length > 1)
			{
				throw __markupError();
			}
		}
		if (nodes.length == 0)
		{
			return __createText("");
		}
		return nodes[0];
	}

	public static function defaultSettings():Dynamic
	{
		return {
			ignoreComments: true,
			ignoreProcessingInstructions: true,
			ignoreWhitespace: true,
			prettyIndent: 2,
			prettyPrinting: true
		};
	}

	/**
		The `==` operator of section 11.5.1, for any pair of values, as
		Flash Player applies it: an XML value with simple content is compared
		as text with a primitive value, `null` included, and with a
		Namespace; one with complex content is equal to its own markup; QNames
		compare their URI and local name, Namespaces their URI; and an XML or
		XMLList value is not equal to an object of another class.

		Serves compiled ActionScript 3.0 code for `==` where either value is
		an XML, XMLList, QName or Namespace value, as the `==` of the XML and
		XMLList abstracts does; for two other values, it gives Haxe's `==`.
		`null` stands for ActionScript's `null`: use `equalsUndefined()` for
		`undefined`, which is not equal to it here.
	**/
	public static function equals(a:Dynamic, b:Dynamic):Bool
	{
		if ((a is E4XList))
		{
			var list:E4XList = cast a;
			return list.__equals(b);
		}
		if ((b is E4XList))
		{
			var list:E4XList = cast b;
			return list.__equals(a);
		}
		if ((a is E4XNode))
		{
			var x:E4XNode = cast a;
			return x.__equalsValue(b);
		}
		if ((b is E4XNode))
		{
			var y:E4XNode = cast b;
			return y.__equalsValue(a);
		}
		if ((a is QName) && (b is QName))
		{
			var x:QName = cast a;
			var y:QName = cast b;
			return x.uri == y.uri && x.localName == y.localName;
		}
		if ((a is Namespace) || (b is Namespace))
		{
			// a Namespace is not equal to its URI, unlike a QName to its string
			return (a is Namespace) && (b is Namespace) && (a : Namespace).uri == (b : Namespace).uri;
		}
		if ((a is QName) && (b is String))
		{
			return Std.string(a) == b;
		}
		if ((b is QName) && (a is String))
		{
			return Std.string(b) == a;
		}
		return a == b;
	}

	/**
		The text of a value written with `{}` into an attribute value of an
		XML or XMLList literal, as Flash Player's `esc_xattr` writes it: the
		value's string, with `&`, `<`, `"`, tab, carriage return and line feed
		escaped, so that the attribute reads back as that string. A number is
		written as ActionScript 3.0 writes it.

		Serves compiled ActionScript 3.0 code, which builds a literal's markup
		around this and parses it with `create()` or `E4XList.create()`.
	**/
	public static function escapeAttributeValue(value:Dynamic):String
	{
		return __escapeAttribute(__toString(value));
	}

	/**
		The text of a value written with `{}` into the content of an XML or
		XMLList literal, as Flash Player's `esc_xelem` writes it: an XML or
		XMLList value as its markup, which is parsed back as a copy of its
		nodes, and any other value as its string, with `&`, `<` and `>`
		escaped, so that it is read as text and not as markup. A number is
		written as ActionScript 3.0 writes it.

		Serves compiled ActionScript 3.0 code, which builds a literal's markup
		around this and parses it with `create()` or `E4XList.create()`.
	**/
	public static function escapeElementValue(value:Dynamic):String
	{
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			return node.toXMLString();
		}
		if ((value is E4XList))
		{
			var list:E4XList = cast value;
			return list.toXMLString();
		}
		return __escapeText(__toString(value));
	}

	/**
		ActionScript's `value == undefined`, for any value: true for `null`,
		for an empty XMLList, and for an XML value, or an XMLList of one,
		with the simple content `"undefined"`.

		Serves compiled ActionScript 3.0 code, which gives `undefined` to
		OpenFL as `null` and so cannot pass it to `equals()`.
	**/
	public static function equalsUndefined(value:Dynamic):Bool
	{
		if (value == null) return true;
		if ((value is E4XList))
		{
			var list:E4XList = cast value;
			if (list.__nodes.length != 1) return list.__nodes.length == 0;
			value = list.__nodes[0];
		}
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			return node.hasSimpleContent() && node.toString() == "undefined";
		}
		return false;
	}

	public static function setSettings(?settings:Dynamic):Void
	{
		if (settings == null)
		{
			settings = defaultSettings();
		}
		if ((Reflect.field(settings, "ignoreComments") is Bool))
		{
			ignoreComments = Reflect.field(settings, "ignoreComments");
		}
		if ((Reflect.field(settings, "ignoreProcessingInstructions") is Bool))
		{
			ignoreProcessingInstructions = Reflect.field(settings, "ignoreProcessingInstructions");
		}
		if ((Reflect.field(settings, "ignoreWhitespace") is Bool))
		{
			ignoreWhitespace = Reflect.field(settings, "ignoreWhitespace");
		}
		if ((Reflect.field(settings, "prettyIndent") is Int))
		{
			prettyIndent = Reflect.field(settings, "prettyIndent");
		}
		if ((Reflect.field(settings, "prettyPrinting") is Bool))
		{
			prettyPrinting = Reflect.field(settings, "prettyPrinting");
		}
	}

	public static function settings():Dynamic
	{
		return {
			ignoreComments: ignoreComments,
			ignoreProcessingInstructions: ignoreProcessingInstructions,
			ignoreWhitespace: ignoreWhitespace,
			prettyIndent: prettyIndent,
			prettyPrinting: prettyPrinting
		};
	}

	public function addNamespace(ns:Dynamic):E4XNode
	{
		var value = __toNamespace(ns);
		__addInScopeNamespace(value);
		if (__watched) __notify("namespaceAdded", value);
		return this;
	}

	public function appendChild(child:Dynamic):E4XNode
	{
		if (__kind != ELEMENT) return this;
		__takeAway(child);

		if ((child is E4XNode))
		{
			// a text or attribute node is appended as its string: section 9.2.1.2, step 2d
			var node:E4XNode = cast child;
			if (node.__kind == TEXT || node.__kind == ATTRIBUTE)
			{
				child = node.toString();
			}
			__insert(__children.length, child);
			__notifyAdded(__children[__children.length - 1]);
			return this;
		}

		if ((child is E4XList))
		{
			var list:E4XList = cast child;
			var single = list.__nodes.length == 1 ? list.__nodes[0] : null;
			if (single == null || (single.__kind != TEXT && single.__kind != ATTRIBUTE))
			{
				var index = __children.length;
				var last = index > 0 ? __children[index - 1] : null;
				__insert(index, child);
				if (__watched)
				{
					// Flash Player puts the list in place of an empty element
					// that it makes first, named after the last child
					var added = __children.slice(index);
					var empty = last != null
						&& last.__kind == ELEMENT ? __createElement(last.__uri, last.__localName, last.__prefix) : __createText("");
					for (i in 0...added.length)
					{
						if (i == 0) __notify("nodeChanged", added[i], empty);
						else __notify("nodeAdded", added[i]);
					}
				}
				return this;
			}
			child = single.toString();
		}

		__appendPrimitive(__toString(child));
		return this;
	}

	public function attribute(arg:Dynamic):E4XList
	{
		return __getProperty(E4XName.fromArgument(arg, true));
	}

	public function attributes():E4XList
	{
		return __getProperty(new E4XName(null, "*", true));
	}

	public function child(propertyName:Dynamic):E4XList
	{
		var index = E4XName.toIndex(propertyName);
		if (index >= 0)
		{
			var list = new E4XList();
			if (__kind == ELEMENT && index < __children.length)
			{
				list.__nodes.push(__children[index]);
			}
			return list;
		}
		return __getProperty(E4XName.fromArgument(propertyName, false));
	}

	public function childIndex():Int
	{
		if (__parent == null || __kind == ATTRIBUTE) return -1;
		return __parent.__children.indexOf(this);
	}

	public function children():E4XList
	{
		return __getProperty(E4XName.any());
	}

	public function comments():E4XList
	{
		return __childrenOfKind(COMMENT, null);
	}

	public function contains(value:Dynamic):Bool
	{
		return equals(this, value);
	}

	public function copy():E4XNode
	{
		var node = new E4XNode(__kind);
		node.__uri = __uri;
		node.__localName = __localName;
		node.__prefix = __prefix;
		node.__value = __value;
		node.__cdata = __cdata;
		if (__namespaces != null)
		{
			node.__namespaces = __namespaces.copy();
		}
		if (__kind == ELEMENT)
		{
			for (attribute in __attributes)
			{
				var copied = attribute.copy();
				copied.__parent = node;
				node.__attributes.push(copied);
			}
			for (child in __children)
			{
				var copied = child.copy();
				copied.__parent = node;
				node.__children.push(copied);
			}
		}
		return node;
	}

	public function deleteProperty(name:Dynamic, attribute:Bool = false):Bool
	{
		// an index deletes nothing, as in Flash Player, which does not throw
		// the TypeError of section 9.1.1.3
		__deleteProperty(E4XName.fromProperty(name, attribute));
		return true;
	}

	public function descendants(?name:Dynamic):E4XList
	{
		var list = new E4XList();
		__descendants(name == null ? E4XName.any() : E4XName.fromArgument(name, false), list.__nodes);
		return list;
	}

	public function elements(?name:Dynamic):E4XList
	{
		var elementName = name == null ? E4XName.any() : E4XName.fromElementArgument(name);

		var list = new E4XList();
		list.__targetObject = this;
		list.__targetProperty = elementName;
		if (__kind == ELEMENT)
		{
			for (child in __children)
			{
				if (elementName.matchesElement(child)) list.__nodes.push(child);
			}
		}
		return list;
	}

	public function filter(predicate:Dynamic->Bool):E4XList
	{
		return E4XList.create(this).filter(predicate);
	}

	public function getDescendants(name:Dynamic, attribute:Bool = false):E4XList
	{
		var list = new E4XList();
		__descendants(E4XName.fromProperty(name, attribute), list.__nodes);
		return list;
	}

	public function getProperty(name:Dynamic, attribute:Bool = false):Dynamic
	{
		// section 9.1.1.1, step 1: an index is one of ToXMLList(x)
		var index = attribute ? -1 : E4XName.toIndex(name);
		if (index >= 0)
		{
			return index == 0 ? this : null;
		}
		return __getProperty(E4XName.fromProperty(name, attribute));
	}

	public function hasComplexContent():Bool
	{
		if (__kind != ELEMENT) return false;
		for (child in __children)
		{
			if (child.__kind == ELEMENT) return true;
		}
		return false;
	}

	public function hasOwnProperty(name:Dynamic):Bool
	{
		var index = E4XName.toIndex(name);
		if (index >= 0) return index == 0;
		return __hasProperty(E4XName.from(name));
	}

	public function hasProperty(name:Dynamic):Bool
	{
		if ((name is QName)) name = Std.string(name);
		var index = E4XName.toIndex(name);
		if (index >= 0) return index == 0;
		return __prototypeNames.indexOf(Std.string(name)) != -1 || __hasProperty(E4XName.from(name));
	}

	public function hasSimpleContent():Bool
	{
		if (__kind == COMMENT || __kind == PROCESSING_INSTRUCTION) return false;
		if (__kind != ELEMENT) return true;
		for (child in __children)
		{
			if (child.__kind == ELEMENT) return false;
		}
		return true;
	}

	public function inScopeNamespaces():Array<Namespace>
	{
		var result = __collectInScopeNamespaces();
		// as in Flash Player, the empty namespace is only there alone
		if (result.length == 0) result.push(__createNamespace("", ""));
		return result;
	}

	public function insertChildAfter(child1:Dynamic, child2:Dynamic):Dynamic
	{
		if (__kind != ELEMENT) return null;
		__takeAway(child2);
		if (child1 == null)
		{
			__insertChild(0, child2);
			return this;
		}
		var index = __indexOfChild(child1);
		if (index == -1) return null;
		__insertChild(index + 1, child2);
		return this;
	}

	public function insertChildBefore(child1:Dynamic, child2:Dynamic):Dynamic
	{
		if (__kind != ELEMENT) return null;
		__takeAway(child2);
		if (child1 == null)
		{
			__insertChild(__children.length, child2);
			return this;
		}
		var index = __indexOfChild(child1);
		if (index == -1) return null;
		__insertChild(index, child2);
		return this;
	}

	public function length():Int
	{
		return 1;
	}

	public function localName():String
	{
		return __localName;
	}

	public function name():QName
	{
		if (__kind == TEXT || __kind == COMMENT) return null;
		var name = new QName(__uri, __localName);
		// so that xml[attribute.name()] is the attribute, and not an element
		name.__isAttribute = __kind == ATTRIBUTE;
		return name;
	}

	public function namespace(?prefix:Dynamic):Namespace
	{
		if (prefix == null)
		{
			if (__kind != ELEMENT && __kind != ATTRIBUTE) return null;
			return __getNamespace();
		}

		var wanted = Std.string(prefix);
		var scope = __kind == ELEMENT ? this : __parent;
		if (scope != null)
		{
			for (ns in scope.__collectInScopeNamespaces())
			{
				if (ns.__prefix == wanted) return ns;
			}
		}
		return null;
	}

	public function namespaceDeclarations():Array<Namespace>
	{
		var result = [];
		if (__kind != ELEMENT || __namespaces == null) return result;

		for (ns in __namespaces)
		{
			// Flash Player does not list xmlns=""
			if (ns.__uri == "") continue;

			// a declaration that only repeats what the parent has in scope is not one
			var inherited = __parent != null ? __parent.__lookupPrefix(ns.__prefix) : (ns.__prefix == "" ? "" : null);
			if (inherited != ns.__uri) result.push(ns);
		}
		return result;
	}

	public function nodeKind():String
	{
		if (__kind == ELEMENT) return "element";
		if (__kind == ATTRIBUTE) return "attribute";
		if (__kind == COMMENT) return "comment";
		if (__kind == PROCESSING_INSTRUCTION) return "processing-instruction";
		return "text";
	}

	public function normalize():E4XNode
	{
		if (__kind != ELEMENT) return this;

		var i = 0;
		while (i < __children.length)
		{
			var child = __children[i];
			if (child.__kind == ELEMENT)
			{
				child.normalize();
				i++;
			}
			else if (child.__kind == TEXT)
			{
				var old = child.__value;
				while (i + 1 < __children.length && __children[i + 1].__kind == TEXT)
				{
					var next = __children[i + 1];
					child.__value += next.__value;
					__deleteByIndex(i + 1);
					if (__watched) __notify("nodeRemoved", next);
				}
				// Flash Player removes white space too, which E4X does not say
				if (__isWhitespace(child.__value))
				{
					__deleteByIndex(i);
					if (__watched) __notify("nodeRemoved", child);
				}
				else
				{
					if (__watched && child.__value != old) child.__notify("textSet", child.__value, old);
					i++;
				}
			}
			else
			{
				i++;
			}
		}
		return this;
	}

	public function notification():Function
	{
		return __notification;
	}

	public function parent():E4XNode
	{
		return __parent;
	}

	public function prependChild(value:Dynamic):E4XNode
	{
		if (__kind != ELEMENT) return this;
		__takeAway(value);
		__insertChild(0, value);
		return this;
	}

	public function processingInstructions(?name:Dynamic):E4XList
	{
		return __childrenOfKind(PROCESSING_INSTRUCTION, name == null ? E4XName.any() : E4XName.fromElementArgument(name));
	}

	public function propertyIsEnumerable(name:Dynamic):Bool
	{
		return E4XName.toIndex(name) == 0;
	}

	public function removeNamespace(ns:Dynamic):E4XNode
	{
		if (__kind != ELEMENT) return this;
		__removeNamespace(__toNamespace(ns));
		return this;
	}

	public function replace(propertyName:Dynamic, value:Dynamic):E4XNode
	{
		if (__kind != ELEMENT) return this;

		var content:Dynamic;
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			content = node.copy();
		}
		else if ((value is E4XList))
		{
			var list:E4XList = cast value;
			content = list.copy();
		}
		else
		{
			content = __toString(value);
		}

		var index = E4XName.toIndex(propertyName);
		if (index >= 0)
		{
			__replaceChild(index, content);
			return this;
		}

		// a name without a namespace is in the default namespace here, and
		// only there, as in Flash Player
		var name = E4XName.from(propertyName);
		if (name.attribute) return this;
		name.alsoURI = null;
		var found = -1;
		var k = __children.length - 1;
		while (k >= 0)
		{
			if (name.matchesChild(__children[k]))
			{
				if (found != -1) __removeChild(found);
				found = k;
			}
			k--;
		}
		if (found != -1)
		{
			__replaceChild(found, content);
		}
		return this;
	}

	public function setChildren(value:Dynamic):E4XNode
	{
		__setProperty(E4XName.any(), value);
		return this;
	}

	public function setLocalName(name:Dynamic):Void
	{
		if (__kind == TEXT || __kind == COMMENT) return;
		var old = __localName;
		if ((name is QName))
		{
			var qname:QName = cast name;
			__localName = qname.localName;
		}
		else
		{
			__localName = Std.string(name);
		}
		if (__watched) __notify("nameSet", __localName, old);
	}

	public function setName(name:Dynamic):Void
	{
		if (__kind == TEXT || __kind == COMMENT) return;

		var old = __localName;
		var uri = "";
		if ((name is QName))
		{
			var qname:QName = cast name;
			if (qname.uri != null) uri = qname.uri;
			__localName = qname.localName;
		}
		else
		{
			// as new QName(name), in the default namespace
			uri = QName.__defaultNamespace;
			__localName = Std.string(name);
		}
		if (__kind == PROCESSING_INSTRUCTION) uri = "";

		__uri = uri;
		__prefix = uri == "" ? "" : null;
		if (__watched)
		{
			// Flash Player gives the new name for the old one if it has a namespace
			__notify("nameSet", (name is QName) ? new QName(uri, __localName) : __localName, uri == "" ? old : __localName);
		}
	}

	public function setNamespace(ns:Dynamic):Void
	{
		if (__kind != ELEMENT && __kind != ATTRIBUTE) return;

		var value = __toNamespace(ns);
		__uri = value.__uri;
		__prefix = value.__prefix;
		if (__kind == ELEMENT)
		{
			__addInScopeNamespace(value);
		}
		else if (__parent != null)
		{
			__parent.__addInScopeNamespace(value);
		}
		if (__watched) __notify("namespaceSet", value);
	}

	public function setNotification(f:Function):Dynamic
	{
		// only an element keeps one
		if (__kind != ELEMENT) return null;
		__notification = f;
		if (f != null) __watched = true;
		return null;
	}

	public function setProperty(name:Dynamic, value:Dynamic, attribute:Bool = false):Void
	{
		if (!attribute && E4XName.toIndex(name) >= 0)
		{
			throw new TypeError("Error #1087: Assignment to indexed XML is not allowed.", 1087);
		}
		__setProperty(E4XName.fromProperty(name, attribute), value);
	}

	public function text():E4XList
	{
		return __childrenOfKind(TEXT, null);
	}

	public function toJSON(k:String):Dynamic
	{
		return "XML";
	}

	public function toString():String
	{
		if (__kind == TEXT || __kind == ATTRIBUTE)
		{
			return __value;
		}
		if (hasSimpleContent())
		{
			var result = "";
			for (child in __children)
			{
				if (child.__kind == TEXT) result += child.__value;
			}
			return result;
		}
		return toXMLString();
	}

	public function toXMLString():String
	{
		var buffer = new StringBuf();
		__write(buffer, null, 0);
		return buffer.toString();
	}

	public function valueOf():E4XNode
	{
		return this;
	}

	@:noCompletion private static function __createElement(uri:String, localName:String, prefix:String):E4XNode
	{
		var node = new E4XNode(ELEMENT);
		node.__uri = uri;
		node.__localName = localName;
		node.__prefix = prefix;
		return node;
	}

	@:noCompletion private static function __createNamespace(prefix:String, uri:String):Namespace
	{
		var ns = new Namespace();
		ns.__prefix = prefix;
		ns.__uri = uri;
		return ns;
	}

	@:noCompletion private static function __createText(value:String):E4XNode
	{
		var node = new E4XNode(TEXT);
		node.__value = value;
		return node;
	}

	/**
		The `==` of the XML and XMLList abstracts, which keeps Haxe's test for
		`null`: only `null` is equal to `null` there.
	**/
	@:noCompletion private static function __operatorEquals(a:Dynamic, b:Dynamic):Bool
	{
		if (a == null || b == null) return a == b;
		return equals(a, b);
	}

	@:noCompletion private static function __escapeAttribute(value:String):String
	{
		var result:StringBuf = null;
		var start = 0;
		for (i in 0...value.length)
		{
			var code = StringTools.fastCodeAt(value, i);
			var escaped:String = null;
			if (code == "&".code) escaped = "&amp;";
			else if (code == "\"".code) escaped = "&quot;";
			else if (code == "<".code) escaped = "&lt;";
			else if (code == 10) escaped = "&#xA;";
			else if (code == 13) escaped = "&#xD;";
			else if (code == 9) escaped = "&#x9;";
			else if (code == 0) escaped = "&#x0;";
			if (escaped != null)
			{
				if (result == null) result = new StringBuf();
				result.add(value.substring(start, i));
				result.add(escaped);
				start = i + 1;
			}
		}
		if (result == null) return value;
		result.add(value.substr(start));
		return result.toString();
	}

	@:noCompletion private static function __escapeText(value:String):String
	{
		var result:StringBuf = null;
		var start = 0;
		for (i in 0...value.length)
		{
			var code = StringTools.fastCodeAt(value, i);
			var escaped:String = null;
			if (code == "&".code) escaped = "&amp;";
			else if (code == "<".code) escaped = "&lt;";
			else if (code == ">".code) escaped = "&gt;";
			else if (code == 0) escaped = "&#x0;";
			if (escaped != null)
			{
				if (result == null) result = new StringBuf();
				result.add(value.substring(start, i));
				result.add(escaped);
				start = i + 1;
			}
		}
		if (result == null) return value;
		result.add(value.substr(start));
		return result.toString();
	}

	@:noCompletion private static function __isWhitespace(value:String):Bool
	{
		for (i in 0...value.length)
		{
			var code = StringTools.fastCodeAt(value, i);
			if (code != 32 && code != 9 && code != 10 && code != 13) return false;
		}
		return true;
	}

	/**
		Whether a property can be created under this name: an XML name without
		a colon.
	**/
	@:noCompletion private static function __isValidName(name:String):Bool
	{
		if (name == null || name.length == 0) return false;
		for (i in 0...name.length)
		{
			var code = StringTools.fastCodeAt(name, i);
			var letter = (code >= "a".code && code <= "z".code)
				|| (code >= "A".code && code <= "Z".code)
				|| code == "_".code
				|| code > 127;
			if (letter) continue;
			var other = (code >= "0".code && code <= "9".code) || code == "-".code || code == ".".code;
			if (i == 0 || !other) return false;
		}
		return true;
	}

	@:noCompletion private static function __markupError():TypeError
	{
		return new TypeError("Error #1088: The markup in the document following the root element must be well-formed.", 1088);
	}

	@:noCompletion private static function __qualify(prefix:String, localName:String):String
	{
		return (prefix == null || prefix == "") ? localName : prefix + ":" + localName;
	}

	/**
		The namespace bound to a prefix in a serializer scope, or null.
		Later entries hide earlier ones.
	**/
	@:noCompletion private static function __scopeURI(scope:Array<Namespace>, prefix:String):String
	{
		var i = scope.length - 1;
		while (i >= 0)
		{
			if (scope[i].__prefix == prefix) return scope[i].__uri;
			i--;
		}
		return prefix == "" ? "" : null;
	}

	/**
		A prefix that is bound to a namespace in a serializer scope, or null.
	**/
	@:noCompletion private static function __scopePrefix(scope:Array<Namespace>, uri:String, preferred:String):String
	{
		var seen:Array<String> = [];
		var found:String = null;
		var i = scope.length - 1;
		while (i >= 0)
		{
			var ns = scope[i];
			i--;
			if (seen.indexOf(ns.__prefix) != -1) continue;
			seen.push(ns.__prefix);
			if (ns.__uri != uri) continue;
			if (ns.__prefix == preferred) return preferred;
			if (found == null) found = ns.__prefix;
		}
		return found;
	}

	@:noCompletion private static function __toNamespace(value:Dynamic):Namespace
	{
		if ((value is Namespace))
		{
			return cast value;
		}
		return new Namespace(value);
	}

	/**
		ToString: section 10.1.1, which writes a number as ActionScript 3.0's
		`String()` does: `0.1 + 0.2` is
		`0.30000000000000004` and `1e20` is `100000000000000000000`, where
		`Std.string()` gives 15 digits on some targets.
	**/
	@:noCompletion private static function __toString(value:Dynamic):String
	{
		if ((value is String))
		{
			return cast value;
		}
		if ((value is Float))
		{
			return AS3Number.toString(value);
		}
		return Std.string(value);
	}

	/**
		[[AddInScopeNamespace]]: section 9.1.1.13.
	**/
	@:noCompletion private function __addInScopeNamespace(ns:Namespace):Void
	{
		if (__kind != ELEMENT || ns.__prefix == null) return;
		if (ns.__prefix == "" && __uri == "") return;

		if (__namespaces == null) __namespaces = [];
		var i = __namespaces.length - 1;
		while (i >= 0)
		{
			var existing = __namespaces[i];
			if (existing.__prefix == ns.__prefix)
			{
				if (existing.__uri == ns.__uri) return;
				__namespaces.splice(i, 1);
			}
			i--;
		}
		__namespaces.push(ns);

		// a name that used this prefix for another namespace gets a new prefix
		if (__prefix == ns.__prefix && __uri != ns.__uri) __prefix = null;
		for (attribute in __attributes)
		{
			if (attribute.__prefix == ns.__prefix && attribute.__uri != ns.__uri) attribute.__prefix = null;
		}
	}

	/**
		Appends a value that is not XML. Flash Player assigns it past the end
		of the list of children, and a list that ends with an element creates
		the new item with that element's name, so the string becomes the
		content of a new element when the last child is one, and a text node
		when it is not.
	**/
	@:noCompletion private function __appendPrimitive(value:String):Void
	{
		var last = __children.length > 0 ? __children[__children.length - 1] : null;
		if (last == null || last.__kind != ELEMENT)
		{
			__insert(__children.length, value);
			__notifyAdded(__children[__children.length - 1]);
			return;
		}

		var element = __createElement(last.__uri, last.__localName, last.__prefix);
		element.__insert(0, value);
		element.__parent = this;
		__children.push(element);
		element.__notifyAdded(element.__children[0]);
	}

	@:noCompletion private function __checkCycle(node:E4XNode):Void
	{
		if (node.__kind != ELEMENT) return;
		var ancestor = this;
		while (ancestor != null)
		{
			if (ancestor == node)
			{
				throw new TypeError("Error #1118: Illegal cyclical loop between nodes.", 1118);
			}
			ancestor = ancestor.__parent;
		}
	}

	@:noCompletion private function __childrenOfKind(kind:Int, name:E4XName):E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		if (__kind == ELEMENT)
		{
			for (child in __children)
			{
				if (child.__kind == kind && (name == null || kind != PROCESSING_INSTRUCTION || name.matchesProcessingInstruction(child)))
				{
					list.__nodes.push(child);
				}
			}
		}
		return list;
	}

	/**
		Declares a namespace that markup has. The last one of a prefix counts,
		and has its place.
	**/
	@:noCompletion private function __declare(prefix:String, uri:String):Void
	{
		if (__namespaces == null) __namespaces = [];
		for (ns in __namespaces)
		{
			if (ns.__prefix == prefix)
			{
				if (ns.__uri == uri) return;
				__namespaces.remove(ns);
				break;
			}
		}
		__namespaces.push(__createNamespace(prefix, uri));
	}

	/**
		The namespaces in scope here, the nearest declaration of each prefix
		first.
	**/
	@:noCompletion private function __collectInScopeNamespaces():Array<Namespace>
	{
		var result:Array<Namespace> = [];
		var node = __kind == ELEMENT ? this : __parent;
		while (node != null)
		{
			if (node.__namespaces != null)
			{
				var i = node.__namespaces.length - 1;
				var first = result.length;
				while (i >= 0)
				{
					var ns = node.__namespaces[i];
					i--;
					var hidden = false;
					for (other in result)
					{
						if (other.__prefix == ns.__prefix)
						{
							hidden = true;
							break;
						}
					}
					// keeps the order of the declarations of one element
					if (!hidden) result.insert(first, ns);
				}
			}
			node = node.__parent;
		}
		return result;
	}

	/**
		[[Equals]]: section 9.1.1.9.
	**/
	@:noCompletion private function __deepEquals(other:E4XNode):Bool
	{
		if (__kind != other.__kind) return false;
		if (__localName != other.__localName || __uri != other.__uri) return false;
		if (__kind != ELEMENT)
		{
			return __value == other.__value;
		}

		if (__attributes.length != other.__attributes.length) return false;
		if (__children.length != other.__children.length) return false;
		for (attribute in __attributes)
		{
			var found = false;
			for (candidate in other.__attributes)
			{
				if (candidate.__localName == attribute.__localName && candidate.__uri == attribute.__uri)
				{
					found = candidate.__value == attribute.__value;
					break;
				}
			}
			if (!found) return false;
		}
		for (i in 0...__children.length)
		{
			if (!__children[i].__deepEquals(other.__children[i])) return false;
		}
		return true;
	}

	/**
		The `==` of this XML value and any other value.
	**/
	@:noCompletion private function __equalsValue(value:Dynamic):Bool
	{
		if ((value is E4XNode))
		{
			var other:E4XNode = cast value;
			if (other == this) return true;
			var isValue = __kind == TEXT || __kind == ATTRIBUTE;
			var otherIsValue = other.__kind == TEXT || other.__kind == ATTRIBUTE;
			if ((isValue && other.hasSimpleContent()) || (otherIsValue && hasSimpleContent()))
			{
				return toString() == other.toString();
			}
			return __deepEquals(other);
		}
		if (hasSimpleContent())
		{
			// section 11.5.1, step 4, with what Flash Player does not treat as
			// an object: a primitive value, null, or a Namespace
			var primitive = value == null || (value is String) || (value is Float) || (value is Bool) || (value is Namespace);
			return primitive && toString() == __toString(value);
		}
		// complex content becomes its markup as a primitive value
		return (value is String) && toString() == value;
	}

	/**
		[[Delete]]: section 9.1.1.3. Stands in for the `delete` operator.
	**/
	@:noCompletion private function __deleteProperty(name:E4XName):Void
	{
		if (__kind != ELEMENT) return;

		if (name.attribute)
		{
			var i = 0;
			while (i < __attributes.length)
			{
				if (name.matchesAttribute(__attributes[i])) __removeAttribute(i);
				else i++;
			}
			return;
		}

		if (__watched)
		{
			// Flash Player tells of the first one first
			var i = 0;
			while (i < __children.length)
			{
				if (name.matchesChild(__children[i])) __removeChild(i);
				else i++;
			}
			return;
		}

		// From the end, where the fewest have to move up
		var i = __children.length - 1;
		while (i >= 0)
		{
			if (name.matchesChild(__children[i])) __deleteByIndex(i);
			i--;
		}
	}

	/**
		[[DeleteByIndex]]: section 9.1.1.11.
	**/
	@:noCompletion private function __deleteByIndex(index:Int):Void
	{
		if (__kind != ELEMENT || index < 0 || index >= __children.length) return;
		var child = __children[index];
		if (child.__parent == this) child.__parent = null;
		__children.splice(index, 1);
	}

	/**
		[[Descendants]]: section 9.1.1.8.
	**/
	@:noCompletion private function __descendants(name:E4XName, result:Array<E4XNode>):Void
	{
		if (__kind != ELEMENT) return;

		if (name.attribute)
		{
			for (attribute in __attributes)
			{
				if (name.matchesAttribute(attribute)) result.push(attribute);
			}
		}
		for (child in __children)
		{
			if (!name.attribute && name.matchesChild(child)) result.push(child);
			child.__descendants(name, result);
		}
	}

	/**
		[[Get]]: section 9.1.1.1.
	**/
	@:noCompletion private function __getProperty(name:E4XName):E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		list.__targetProperty = name;
		if (__kind != ELEMENT) return list;

		if (name.attribute)
		{
			for (attribute in __attributes)
			{
				if (name.matchesAttribute(attribute)) list.__nodes.push(attribute);
			}
		}
		else
		{
			for (child in __children)
			{
				if (name.matchesChild(child)) list.__nodes.push(child);
			}
		}
		return list;
	}

	/**
		[[HasProperty]] for a name: section 9.1.1.5.
	**/
	@:noCompletion private function __hasProperty(name:E4XName):Bool
	{
		if (__kind != ELEMENT) return false;
		if (name.attribute)
		{
			for (attribute in __attributes)
			{
				if (name.matchesAttribute(attribute)) return true;
			}
			return false;
		}
		for (child in __children)
		{
			if (name.matchesChild(child)) return true;
		}
		return false;
	}

	/**
		The namespace of this node's name, with the prefix it has in scope.
	**/
	@:noCompletion private function __getNamespace():Namespace
	{
		if (__uri == "") return __createNamespace("", "");
		if (__uri == XML_NAMESPACE) return __createNamespace("xml", __uri);

		var attribute = __kind == ATTRIBUTE;
		var found:Namespace = null;
		var scope = attribute ? __parent : this;
		if (scope != null)
		{
			for (ns in scope.__collectInScopeNamespaces())
			{
				if (ns.__uri != __uri || (attribute && ns.__prefix == "")) continue;
				if (ns.__prefix == __prefix) return ns;
				if (found == null) found = ns;
			}
		}
		if (found != null) return found;
		return __createNamespace(__prefix, __uri);
	}

	@:noCompletion private function __indexOfChild(child:Dynamic):Int
	{
		var node:E4XNode = null;
		if ((child is E4XNode))
		{
			node = cast child;
		}
		else if ((child is E4XList))
		{
			var list:E4XList = cast child;
			if (list.__nodes.length == 1) node = list.__nodes[0];
		}
		return node == null ? -1 : __children.indexOf(node);
	}

	/**
		[[Insert]]: section 9.1.1.11. An XML value goes in as it is, not as a
		copy.
	**/
	@:noCompletion private function __insert(index:Int, value:Dynamic):Void
	{
		if (__kind != ELEMENT) return;
		if (index > __children.length) index = __children.length;

		if ((value is E4XList))
		{
			var list:E4XList = cast value;
			var nodes = list.__nodes.copy();
			for (node in nodes)
			{
				__checkCycle(node);
			}
			for (node in nodes)
			{
				if (node.__kind == ATTRIBUTE) node = __createText(node.__value);
				node.__parent = this;
				__children.insert(index++, node);
			}
			return;
		}

		var node:E4XNode;
		if ((value is E4XNode))
		{
			node = cast value;
			if (node.__kind == ATTRIBUTE)
			{
				node = __createText(node.__value);
			}
			else
			{
				__checkCycle(node);
			}
		}
		else
		{
			node = __createText(__toString(value));
		}
		node.__parent = this;
		__children.insert(index, node);
	}

	/**
		[[Insert]] for prependChild(), insertChildAfter() and
		insertChildBefore().
	**/
	@:noCompletion private function __insertChild(index:Int, value:Dynamic):Void
	{
		__insert(index, value);
		if (!__watched) return;
		if ((value is E4XList))
		{
			__notify("nodeAdded", value);
			return;
		}
		var node = __children[index];
		var isXML = (value is E4XNode);
		if (!isXML || node != value) node.__notifyText(null);
		if (isXML) __notify("nodeAdded", node);
	}

	/**
		The namespace a prefix stands for here, or null when it is not bound.
	**/
	@:noCompletion private function __lookupPrefix(prefix:String, defaultURI:String = ""):String
	{
		if (prefix == "xml") return XML_NAMESPACE;
		var node = this;
		while (node != null)
		{
			if (node.__namespaces != null)
			{
				var i = node.__namespaces.length - 1;
				while (i >= 0)
				{
					if (node.__namespaces[i].__prefix == prefix) return node.__namespaces[i].__uri;
					i--;
				}
			}
			node = node.__parent;
		}
		return prefix == "" ? defaultURI : null;
	}

	/**
		Calls the functions that a program gave to setNotification(), here
		first and then above, for a change of this node. A function that
		throws an error keeps the ones above from being called, and one that
		takes the node out of its parent does too.
	**/
	@:noCompletion private function __notify(kind:String, value:Dynamic, detail:Dynamic = null):Void
	{
		var node = this;
		while (node != null)
		{
			if (node.__notification != null)
			{
				var f:Dynamic = node.__notification;
				f(node, kind, this, value, detail);
			}
			node = node.__parent;
		}
	}

	/**
		A node was added at the end. Flash Player says of a text first that
		its value was set.
	**/
	@:noCompletion private function __notifyAdded(node:E4XNode):Void
	{
		if (!__watched) return;
		if (node.__kind == TEXT) node.__notifyText(null);
		__notify("nodeAdded", node);
	}

	/**
		This text node stands in place of `old`, whose value counts if it was
		a text too.
	**/
	@:noCompletion private function __notifyText(old:E4XNode):Void
	{
		__notify("textSet", __value, old != null && old.__kind == TEXT ? old.__value : null);
	}

	/**
		[[Put]]: section 9.1.1.2.
	**/
	@:noCompletion private function __setProperty(name:E4XName, value:Dynamic):Void
	{
		if (__kind != ELEMENT) return;

		var content:Dynamic;
		var isXML = false;
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			if (node.__kind == TEXT || node.__kind == ATTRIBUTE)
			{
				content = node.toString();
			}
			else
			{
				content = node.copy();
				isXML = true;
			}
		}
		else if ((value is E4XList))
		{
			var list:E4XList = cast value;
			var single = list.__nodes.length == 1 ? list.__nodes[0] : null;
			if (single != null && (single.__kind == TEXT || single.__kind == ATTRIBUTE))
			{
				// as the node itself: x.b = y.@c puts the text in b
				content = single.toString();
			}
			else
			{
				content = list.copy();
				isXML = true;
			}
		}
		else
		{
			content = __toString(value);
		}

		if (name.attribute)
		{
			if (!__isValidName(name.localName)) return;

			var string:String;
			if ((content is E4XList))
			{
				var list:E4XList = cast content;
				var parts = [];
				for (node in list.__nodes)
				{
					parts.push(node.toString());
				}
				string = parts.join(" ");
			}
			else
			{
				string = Std.string(content);
			}

			var target:E4XNode = null;
			var i = 0;
			while (i < __attributes.length)
			{
				var attribute = __attributes[i];
				if (name.matchesAttribute(attribute))
				{
					if (target == null)
					{
						target = attribute;
					}
					else
					{
						__removeAttribute(i);
						continue;
					}
				}
				i++;
			}
			var old = target == null ? null : target.__value;
			if (target == null)
			{
				target = new E4XNode(ATTRIBUTE);
				target.__uri = name.uri == null ? "" : name.uri;
				target.__localName = name.localName;
				target.__prefix = target.__uri == "" ? "" : null;
				target.__parent = this;
				__attributes.push(target);
			}
			target.__value = string;
			if (__watched)
			{
				var changed = name.localName == "*" ? null : name.localName;
				if (old == null) __notify("attributeAdded", changed, string);
				else __notify("attributeChanged", changed, old);
			}
			return;
		}

		if (!__isValidName(name.localName) && name.localName != "*") return;

		var primitive = !isXML && name.localName != "*";
		var found = -1;
		var k = __children.length - 1;
		while (k >= 0)
		{
			if (name.matchesChild(__children[k]))
			{
				if (found != -1) __removeChild(found);
				found = k;
			}
			k--;
		}
		if (found == -1)
		{
			found = __children.length;
			if (primitive)
			{
				var uri = name.uri == null ? "" : name.uri;
				var element = __createElement(uri, name.localName, uri == "" ? "" : null);
				if (uri != "" && name.prefix != null)
				{
					// section 9.1.1.2, step 12.e.iv: the name's namespace is declared
					element.__addInScopeNamespace(__createNamespace(name.prefix, uri));
				}
				element.__parent = this;
				__children.push(element);
			}
		}
		if (primitive)
		{
			var element = __children[found];
			if (element.__kind == ELEMENT)
			{
				var old = element.__children.length > 0 ? element.__children[0] : null;
				if (__watched)
				{
					for (child in element.__children.copy())
					{
						if (child.__kind == ELEMENT) element.__notify("nodeRemoved", child);
					}
				}
				while (element.__children.length > 0)
				{
					element.__deleteByIndex(element.__children.length - 1);
				}
				var string:String = cast content;
				if (string != "")
				{
					element.__replace(0, string);
					if (__watched) element.__children[0].__notify("textSet", string, old);
				}
			}
		}
		else
		{
			var old = __children[found];
			__replace(found, content);
			if (!__watched || found >= __children.length) return;
			if ((content is E4XList) && (cast content : E4XList).__nodes.length == 0) return;
			var node = __children[found];
			if (!isXML) node.__notifyText(old);
			if (old == null) __notify("nodeAdded", node);
			else __notify("nodeChanged", node, old);
		}
	}

	@:noCompletion private function __removeAttribute(index:Int):Void
	{
		var attribute = __attributes[index];
		attribute.__parent = null;
		__attributes.splice(index, 1);
		if (__watched) __notify("attributeRemoved", attribute.__localName, attribute.__value);
	}

	/**
		Deletes a child, and says so if it is an element, as Flash Player
		does.
	**/
	@:noCompletion private function __removeChild(index:Int):Void
	{
		var child = __children[index];
		__deleteByIndex(index);
		if (__watched && child != null && child.__kind == ELEMENT) __notify("nodeRemoved", child);
	}

	@:noCompletion private function __removeNamespace(ns:Namespace):Void
	{
		// Flash Player keeps a namespace that a name here uses only when it is
		// given the very object that is in scope, the one namespace() and
		// namespaceDeclarations() return, and removes an equal one
		if (__uri != "" && __getNamespace() == ns) return;
		for (attribute in __attributes)
		{
			if (attribute.__uri != "" && attribute.__getNamespace() == ns) return;
		}

		if (__namespaces != null)
		{
			var i = __namespaces.length - 1;
			while (i >= 0)
			{
				var existing = __namespaces[i];
				if (existing.__uri == ns.__uri && (ns.__prefix == null || existing.__prefix == ns.__prefix))
				{
					__namespaces.splice(i, 1);
				}
				i--;
			}
		}
		for (child in __children)
		{
			if (child.__kind == ELEMENT) child.__removeNamespace(ns);
		}
		if (__watched) __notify("namespaceRemoved", ns);
	}

	/**
		[[Replace]]: section 9.1.1.12. An XML value goes in as it is, not as a
		copy.
	**/
	@:noCompletion private function __replace(index:Int, value:Dynamic):Void
	{
		if (__kind != ELEMENT) return;
		if (index > __children.length) index = __children.length;

		if ((value is E4XList))
		{
			__deleteByIndex(index);
			__insert(index, value);
			return;
		}

		var node:E4XNode = null;
		if ((value is E4XNode))
		{
			node = cast value;
			if (node.__kind == ATTRIBUTE)
			{
				node = __createText(node.__value);
			}
			else
			{
				__checkCycle(node);
			}
		}
		else
		{
			node = __createText(__toString(value));
		}

		node.__parent = this;
		if (index < __children.length)
		{
			var old = __children[index];
			if (old != node && old.__parent == this) old.__parent = null;
			node.__parent = this;
			__children[index] = node;
		}
		else
		{
			__children.push(node);
		}
	}

	/**
		[[Replace]] for replace().
	**/
	@:noCompletion private function __replaceChild(index:Int, value:Dynamic):Void
	{
		if (index > __children.length) index = __children.length;
		var old = __children[index];
		__replace(index, value);
		if (!__watched) return;
		if ((value is E4XList))
		{
			__notify("nodeChanged", value, old);
			return;
		}
		var node = __children[index];
		var isXML = (value is E4XNode);
		if (!isXML || node != value) node.__notifyText(old);
		if (isXML) __notify("nodeChanged", node, old);
	}

	/**
		Takes a node that a program gives to appendChild(), prependChild(),
		insertChildAfter() or insertChildBefore() from the parent it has. In
		E4X it would be a child of both, but Flash Player moves it, even if it
		finds no place for it afterwards. The nodes of a list, and an
		attribute, stay where they are.
	**/
	@:noCompletion private static function __takeAway(value:Dynamic):Void
	{
		if (!(value is E4XNode)) return;
		var node:E4XNode = cast value;
		if (node.__kind == ATTRIBUTE || node.__parent == null) return;
		node.__parent.__children.remove(node);
		node.__parent = null;
	}

	/**
		ToXMLString: section 10.2.1. `scope` holds the namespaces the
		enclosing output has declared, or is null at the start of the output.
	**/
	@:noCompletion private function __write(buffer:StringBuf, scope:Array<Namespace>, indentLevel:Int):Void
	{
		if (prettyPrinting)
		{
			for (i in 0...indentLevel)
			{
				buffer.add(" ");
			}
		}

		if (__kind == ELEMENT)
		{
			__writeElement(buffer, scope, indentLevel);
		}
		else if (__kind == TEXT)
		{
			if (__cdata)
			{
				buffer.add("<![CDATA[");
				buffer.add(__value);
				buffer.add("]]>");
			}
			else
			{
				buffer.add(__escapeText(prettyPrinting ? E4XParser.__trim(__value) : __value));
			}
		}
		else if (__kind == ATTRIBUTE)
		{
			buffer.add(__escapeAttribute(__value));
		}
		else if (__kind == COMMENT)
		{
			buffer.add("<!--");
			buffer.add(__value);
			buffer.add("-->");
		}
		else
		{
			buffer.add("<?");
			buffer.add(__localName);
			buffer.add(" ");
			buffer.add(__value);
			buffer.add("?>");
		}
	}

	@:noCompletion private function __writeElement(buffer:StringBuf, scope:Array<Namespace>, indentLevel:Int):Void
	{
		// the namespaces visible in the output: the enclosing ones, then this element's
		var visible:Array<Namespace>;
		var own:Array<Namespace>;
		if (scope == null)
		{
			// nothing encloses the output, so it declares what the ancestors declared
			visible = [];
			own = __collectInScopeNamespaces();
		}
		else
		{
			visible = scope.copy();
			own = __namespaces;
		}

		var declared = visible.length;
		if (own != null)
		{
			for (ns in own)
			{
				if (__scopeURI(visible, ns.__prefix) != ns.__uri) visible.push(ns);
			}
		}

		var prefix = __writePrefix(this, visible);
		var attributeNames = [];
		for (attribute in __attributes)
		{
			attributeNames.push(__qualify(__writePrefix(attribute, visible), attribute.__localName));
		}
		var name = __qualify(prefix, __localName);

		buffer.add("<");
		buffer.add(name);
		for (i in 0...__attributes.length)
		{
			buffer.add(" ");
			buffer.add(attributeNames[i]);
			buffer.add("=\"");
			buffer.add(__escapeAttribute(__attributes[i].__value));
			buffer.add("\"");
		}
		for (i in declared...visible.length)
		{
			var ns = visible[i];
			// xmlns="" is in scope without being written, as in Flash Player
			if (ns.__uri == "") continue;
			buffer.add(ns.__prefix == "" ? " xmlns" : " xmlns:" + ns.__prefix);
			buffer.add("=\"");
			buffer.add(__escapeAttribute(ns.__uri));
			buffer.add("\"");
		}

		if (__children.length == 0)
		{
			buffer.add("/>");
			return;
		}
		buffer.add(">");

		var indentChildren = prettyPrinting && (__children.length > 1 || __children[0].__kind != TEXT);
		var nextIndent = indentChildren ? indentLevel + prettyIndent : 0;
		for (child in __children)
		{
			if (indentChildren) buffer.add("\n");
			child.__write(buffer, visible, nextIndent);
		}
		if (indentChildren)
		{
			buffer.add("\n");
			for (i in 0...indentLevel)
			{
				buffer.add(" ");
			}
		}
		buffer.add("</");
		buffer.add(name);
		buffer.add(">");
	}

	/**
		The prefix a name is written with: section 10.2.1, step 11, as Flash
		Player applies it. A name in no namespace has no prefix and never has
		xmlns="" written for it. A namespace that nothing visible binds is
		declared on the element being written, as the default namespace when
		no default is visible yet, and with a generated prefix when one is.
		This holds for the name of an attribute too.
	**/
	@:noCompletion private function __writePrefix(node:E4XNode, visible:Array<Namespace>):String
	{
		var uri = node.__uri;
		if (uri == XML_NAMESPACE) return "xml";
		if (uri == "") return "";

		var prefix = __scopePrefix(visible, uri, node.__prefix);
		if (prefix != null) return prefix;

		prefix = "";
		for (ns in visible)
		{
			if (ns.__prefix == "")
			{
				prefix = null;
				break;
			}
		}
		if (prefix == null)
		{
			var count = 0;
			do
			{
				prefix = String.fromCharCode("a".code + Std.int(count / 676) % 26)
					+ String.fromCharCode("a".code + Std.int(count / 26) % 26)
					+ String.fromCharCode("a".code + count % 26);
				count++;
			}
			while (__scopeURI(visible, prefix) != null);
		}
		visible.push(__createNamespace(prefix, uri));
		return prefix;
	}

	// Get & Set Methods

	@:noCompletion private static function get_defaultNamespace():String
	{
		return QName.__defaultNamespace;
	}

	@:noCompletion private static function set_defaultNamespace(value:String):String
	{
		return QName.__defaultNamespace = value == null ? "" : value;
	}
}
#end

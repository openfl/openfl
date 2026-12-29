package openfl.xml._internal;

#if !flash
import openfl.errors.TypeError;
import openfl.utils.Namespace;
import openfl.utils.QName;

/**
	An ordered list of E4X nodes, and the object an `openfl.xml.XMLList` value
	holds.

	The public methods are the ones `XMLList` has in ActionScript 3.0, and
	they follow ECMA-357 (ECMAScript for XML), second edition. Section numbers
	in the comments below refer to it.

	It is the class of XMLList values at run time, and is kept whole in every
	build, so that code that handles values of unknown type, such as compiled
	ActionScript 3.0, can find an XMLList value with
	`Std.isOfType(value, E4XList)` and reach its properties through
	`IE4XObject`.
**/
@:access(openfl.xml._internal.E4XNode)
@:keep
@:noCompletion
@SuppressWarnings(["checkstyle:FieldDocComment", "checkstyle:Dynamic"])
class E4XList implements IE4XObject
{
	@:noCompletion private var __nodes:Array<E4XNode>;

	// where the list came from, so that a value assigned to an empty list
	// can be created there: an E4XNode, an E4XList or null
	@:noCompletion private var __targetObject:Dynamic;
	@:noCompletion private var __targetProperty:E4XName;

	@:noCompletion private function new()
	{
		__nodes = [];
	}

	/**
		The `+` operator of two XML or XMLList values: section 11.4.1. A new
		list of the items of `a` then those of `b`, the same nodes, not
		copies, with the target of `b`, as in Flash Player: when `b` is an
		XMLList, a name assigned through an empty result is created where `b`
		was read, and when it is an XML value, the result has no target.

		Serves compiled ActionScript 3.0 code, for `+` and `+=`.
	**/
	public static function concat(a:Dynamic, b:Dynamic):E4XList
	{
		var list = new E4XList();
		list.__append(convert(a));
		list.__append(convert(b));
		return list;
	}

	/**
		The `XMLList()` function: section 13.5.1. An XMLList value is returned
		as it is; anything else is converted as `new XMLList(value)` converts
		it, an XML value into a new list that holds it.
	**/
	public static function convert(value:Dynamic):E4XList
	{
		if ((value is E4XList))
		{
			return cast value;
		}
		return create(value);
	}

	/**
		`new XMLList(value)`: section 13.5.2.
	**/
	public static function create(?value:Dynamic):E4XList
	{
		var list = new E4XList();
		if (value == null) return list;

		if ((value is E4XNode))
		{
			list.__nodes.push(cast value);
		}
		else if ((value is E4XList))
		{
			list.__append(cast value);
		}
		else
		{
			list.__nodes = E4XParser.parse(E4XNode.__toString(value));
		}
		return list;
	}

	public function addNamespace(ns:Dynamic):E4XNode
	{
		return __single("addNamespace").addNamespace(ns);
	}

	public function appendChild(child:Dynamic):E4XNode
	{
		return __single("appendChild").appendChild(child);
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
		var list = new E4XList();
		list.__targetObject = this;
		for (node in __nodes)
		{
			for (found in node.child(propertyName).__nodes)
			{
				list.__nodes.push(found);
			}
		}
		return list;
	}

	public function childIndex():Int
	{
		return __single("childIndex").childIndex();
	}

	public function children():E4XList
	{
		return __getProperty(E4XName.any());
	}

	public function comments():E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		for (node in __nodes)
		{
			for (found in node.comments().__nodes)
			{
				list.__nodes.push(found);
			}
		}
		return list;
	}

	public function contains(value:Dynamic):Bool
	{
		for (node in __nodes)
		{
			if (E4XNode.equals(node, value)) return true;
		}
		return false;
	}

	public function copy():E4XList
	{
		var list = new E4XList();
		for (node in __nodes)
		{
			list.__nodes.push(node.copy());
		}
		return list;
	}

	public function deleteProperty(name:Dynamic, attribute:Bool = false):Bool
	{
		var index = attribute ? -1 : E4XName.toIndex(name);
		if (index >= 0)
		{
			__deleteByIndex(index);
		}
		else
		{
			__deleteProperty(E4XName.fromProperty(name, attribute));
		}
		return true;
	}

	public function descendants(?name:Dynamic):E4XList
	{
		var list = new E4XList();
		var descendantName = name == null ? E4XName.any() : E4XName.fromArgument(name, false);
		for (node in __nodes)
		{
			node.__descendants(descendantName, list.__nodes);
		}
		return list;
	}

	public function elements(?name:Dynamic):E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		for (node in __nodes)
		{
			var found = node.elements(name);
			list.__targetProperty = found.__targetProperty;
			for (element in found.__nodes)
			{
				list.__nodes.push(element);
			}
		}
		return list;
	}

	public function filter(predicate:Dynamic->Bool):E4XList
	{
		var list = new E4XList();
		for (node in __nodes.copy())
		{
			if (predicate(node)) list.__nodes.push(node);
		}
		return list;
	}

	public function getDescendants(name:Dynamic, attribute:Bool = false):E4XList
	{
		var list = new E4XList();
		var descendantName = E4XName.fromProperty(name, attribute);
		for (node in __nodes)
		{
			node.__descendants(descendantName, list.__nodes);
		}
		return list;
	}

	public function getProperty(name:Dynamic, attribute:Bool = false):Dynamic
	{
		var index = attribute ? -1 : E4XName.toIndex(name);
		if (index >= 0)
		{
			return __getByIndex(index);
		}
		return __getProperty(E4XName.fromProperty(name, attribute));
	}

	public function hasComplexContent():Bool
	{
		if (__nodes.length == 1) return __nodes[0].hasComplexContent();
		for (node in __nodes)
		{
			if (node.__kind == E4XNode.ELEMENT) return true;
		}
		return false;
	}

	public function hasOwnProperty(name:Dynamic):Bool
	{
		var index = E4XName.toIndex(name);
		if (index >= 0) return index < __nodes.length;
		for (node in __nodes)
		{
			if (node.hasOwnProperty(name)) return true;
		}
		return false;
	}

	public function hasProperty(name:Dynamic):Bool
	{
		if ((name is QName)) name = Std.string(name);
		var index = E4XName.toIndex(name);
		if (index >= 0) return index < __nodes.length;
		if (E4XNode.__prototypeNames.indexOf(Std.string(name)) != -1) return true;
		var property = E4XName.from(name);
		for (node in __nodes)
		{
			if (node.__hasProperty(property)) return true;
		}
		return false;
	}

	public function hasSimpleContent():Bool
	{
		if (__nodes.length == 1) return __nodes[0].hasSimpleContent();
		for (node in __nodes)
		{
			if (node.__kind == E4XNode.ELEMENT) return false;
		}
		return true;
	}

	public function inScopeNamespaces():Array<Namespace>
	{
		return __single("inScopeNamespaces").inScopeNamespaces();
	}

	public function insertChildAfter(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return __single("insertChildAfter").insertChildAfter(child1, child2);
	}

	public function insertChildBefore(child1:Dynamic, child2:Dynamic):Dynamic
	{
		return __single("insertChildBefore").insertChildBefore(child1, child2);
	}

	public function iterator():Iterator<E4XNode>
	{
		return __nodes.iterator();
	}

	public function length():Int
	{
		return __nodes.length;
	}

	public function localName():String
	{
		return __single("localName").localName();
	}

	public function name():QName
	{
		return __single("name").name();
	}

	public function namespace(?prefix:Dynamic):Namespace
	{
		return __single("namespace").namespace(prefix);
	}

	public function namespaceDeclarations():Array<Namespace>
	{
		return __single("namespaceDeclarations").namespaceDeclarations();
	}

	public function nodeKind():String
	{
		return __single("nodeKind").nodeKind();
	}

	public function normalize():E4XList
	{
		var i = 0;
		while (i < __nodes.length)
		{
			var node = __nodes[i];
			if (node.__kind == E4XNode.ELEMENT)
			{
				node.normalize();
				i++;
			}
			else if (node.__kind == E4XNode.TEXT)
			{
				while (i + 1 < __nodes.length && __nodes[i + 1].__kind == E4XNode.TEXT)
				{
					node.__value += __nodes[i + 1].__value;
					__deleteByIndex(i + 1);
				}
				if (node.__value.length == 0)
				{
					__deleteByIndex(i);
				}
				else
				{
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

	public function parent():E4XNode
	{
		if (__nodes.length == 0) return null;
		var parent = __nodes[0].__parent;
		for (node in __nodes)
		{
			if (node.__parent != parent) return null;
		}
		return parent;
	}

	public function prependChild(value:Dynamic):E4XNode
	{
		return __single("prependChild").prependChild(value);
	}

	public function processingInstructions(?name:Dynamic):E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		for (node in __nodes)
		{
			for (found in node.processingInstructions(name).__nodes)
			{
				list.__nodes.push(found);
			}
		}
		return list;
	}

	public function propertyIsEnumerable(name:Dynamic):Bool
	{
		var index = E4XName.toIndex(name);
		return index >= 0 && index < __nodes.length;
	}

	public function removeNamespace(ns:Dynamic):E4XNode
	{
		return __single("removeNamespace").removeNamespace(ns);
	}

	public function replace(propertyName:Dynamic, value:Dynamic):E4XNode
	{
		return __single("replace").replace(propertyName, value);
	}

	public function setChildren(value:Dynamic):E4XNode
	{
		return __single("setChildren").setChildren(value);
	}

	public function setLocalName(name:Dynamic):Void
	{
		__single("setLocalName").setLocalName(name);
	}

	public function setName(name:Dynamic):Void
	{
		__single("setName").setName(name);
	}

	public function setNamespace(ns:Dynamic):Void
	{
		__single("setNamespace").setNamespace(ns);
	}

	public function setProperty(name:Dynamic, value:Dynamic, attribute:Bool = false):Void
	{
		var index = attribute ? -1 : E4XName.toIndex(name);
		if (index >= 0)
		{
			__putByIndex(index, value);
		}
		else
		{
			__setProperty(E4XName.fromProperty(name, attribute), value);
		}
	}

	public function text():E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		for (node in __nodes)
		{
			for (found in node.text().__nodes)
			{
				list.__nodes.push(found);
			}
		}
		return list;
	}

	public function toJSON(k:String):Dynamic
	{
		return "XMLList";
	}

	public function toString():String
	{
		if (hasSimpleContent())
		{
			var result = "";
			for (node in __nodes)
			{
				if (node.__kind != E4XNode.COMMENT && node.__kind != E4XNode.PROCESSING_INSTRUCTION) result += node.toString();
			}
			return result;
		}
		return toXMLString();
	}

	public function toXMLString():String
	{
		var parts = [];
		for (node in __nodes)
		{
			parts.push(node.toXMLString());
		}
		return parts.join("\n");
	}

	public function valueOf():E4XList
	{
		return this;
	}

	/**
		[[Append]]: section 9.2.1.6.
	**/
	@:noCompletion private function __append(list:E4XList):Void
	{
		__targetObject = list.__targetObject;
		__targetProperty = list.__targetProperty;
		for (node in list.__nodes)
		{
			__nodes.push(node);
		}
	}

	/**
		[[Delete]] for a name: section 9.2.1.3. Stands in for the `delete`
		operator.
	**/
	@:noCompletion private function __deleteProperty(name:E4XName):Void
	{
		for (node in __nodes)
		{
			node.__deleteProperty(name);
		}
	}

	/**
		[[Delete]] for an index: section 9.2.1.3. The node leaves its parent
		too.
	**/
	@:noCompletion private function __deleteByIndex(index:Int):Void
	{
		if (index < 0 || index >= __nodes.length) return;

		var node = __nodes[index];
		var parent = node.__parent;
		if (parent != null)
		{
			if (node.__kind == E4XNode.ATTRIBUTE)
			{
				var position = parent.__attributes.indexOf(node);
				if (position != -1) parent.__removeAttribute(position);
			}
			else
			{
				parent.__removeChild(parent.__children.indexOf(node));
			}
		}
		__nodes.splice(index, 1);
	}

	/**
		[[Equals]]: section 9.2.1.9.
	**/
	@:noCompletion private function __equals(value:Dynamic):Bool
	{
		if ((value is E4XList))
		{
			var other:E4XList = cast value;
			if (other.__nodes.length != __nodes.length) return false;
			for (i in 0...__nodes.length)
			{
				if (!E4XNode.equals(__nodes[i], other.__nodes[i])) return false;
			}
			return true;
		}
		if (__nodes.length == 1)
		{
			return E4XNode.equals(__nodes[0], value);
		}
		return false;
	}

	/**
		[[Get]] for a name: section 9.2.1.1.
	**/
	@:noCompletion private function __getProperty(name:E4XName):E4XList
	{
		var list = new E4XList();
		list.__targetObject = this;
		list.__targetProperty = name;
		for (node in __nodes)
		{
			if (node.__kind != E4XNode.ELEMENT) continue;
			for (found in node.__getProperty(name).__nodes)
			{
				list.__nodes.push(found);
			}
		}
		return list;
	}

	@:noCompletion private function __getByIndex(index:Int):E4XNode
	{
		return (index >= 0 && index < __nodes.length) ? __nodes[index] : null;
	}

	/**
		[[Put]] for a name: section 9.2.1.2, step 3.
	**/
	@:noCompletion private function __setProperty(name:E4XName, value:Dynamic):Void
	{
		if (__nodes.length == 0)
		{
			var resolved = __resolveValue();
			if (resolved == null || resolved.__nodes.length != 1) return;
			__append(resolved);
		}
		if (__nodes.length > 1)
		{
			throw new TypeError("Error #1089: Assignment to lists with more than one item is not supported.", 1089);
		}
		__nodes[0].__setProperty(name, value);
	}

	/**
		[[Put]] for an index: section 9.2.1.2, step 2.
	**/
	@:noCompletion private function __putByIndex(index:Int, value:Dynamic):Void
	{
		if (index < 0) return;

		if ((value is E4XList))
		{
			// a list that holds one text or attribute node is assigned as its string
			var list:E4XList = cast value;
			var single = list.__nodes.length == 1 ? list.__nodes[0] : null;
			if (single != null && (single.__kind == E4XNode.TEXT || single.__kind == E4XNode.ATTRIBUTE)) value = single.toString();
		}

		var base:E4XNode = null;
		if (__targetObject != null)
		{
			if ((__targetObject is E4XNode))
			{
				base = cast __targetObject;
			}
			else
			{
				var target:E4XList = cast __targetObject;
				var resolved = target.__resolveValue();
				if (resolved == null) return;
				if (index >= __nodes.length)
				{
					if (resolved.__nodes.length != 1) return;
					base = resolved.__nodes[0];
				}
			}
		}

		var isNew = index >= __nodes.length;
		if (isNew)
		{
			if (base != null && base.__kind != E4XNode.ELEMENT) return;

			// a new property of the object the list came from
			var created:E4XNode;
			var property = __targetProperty;
			if (property != null && property.attribute)
			{
				if (base != null && base.__getProperty(property).__nodes.length > 0) return;
				created = new E4XNode(E4XNode.ATTRIBUTE);
				created.__uri = property.uri == null ? "" : property.uri;
				created.__localName = property.localName;
				created.__prefix = created.__uri == "" ? "" : null;
				created.__value = "";
			}
			else if (property == null || property.localName == "*")
			{
				// Flash Player names the new item after the element the list ends
				// with, unless the value is a text or attribute node
				var last = __nodes.length > 0 ? __nodes[__nodes.length - 1] : null;
				var text = false;
				if ((value is E4XNode))
				{
					var node:E4XNode = cast value;
					text = node.__kind == E4XNode.TEXT || node.__kind == E4XNode.ATTRIBUTE;
				}
				if (last != null && last.__kind == E4XNode.ELEMENT && !text)
				{
					created = E4XNode.__createElement(last.__uri, last.__localName, last.__prefix);
				}
				else
				{
					created = E4XNode.__createText("");
				}
			}
			else
			{
				var uri = property.uri == null ? "" : property.uri;
				created = E4XNode.__createElement(uri, property.localName, uri == "" ? "" : null);
			}
			created.__parent = base;

			index = __nodes.length;
			if (created.__kind != E4XNode.ATTRIBUTE)
			{
				if (base != null)
				{
					var position = base.__children.length;
					if (index > 0)
					{
						var previous = base.__children.indexOf(__nodes[index - 1]);
						if (previous != -1) position = previous + 1;
					}
					base.__children.insert(position, created);
				}
				if ((value is E4XNode))
				{
					var node:E4XNode = cast value;
					if (created.__kind == E4XNode.ELEMENT && node.__kind == E4XNode.ELEMENT)
					{
						created.__uri = node.__uri;
						created.__localName = node.__localName;
						created.__prefix = node.__prefix;
					}
				}
			}
			else if (base != null)
			{
				if (E4XNode.__watched) base.__notify("attributeAdded", created.__localName);
				base.__attributes.push(created);
			}
			__nodes.push(created);
		}

		var content:Dynamic = value;
		if ((value is E4XNode))
		{
			var node:E4XNode = cast value;
			if (node.__kind == E4XNode.TEXT || node.__kind == E4XNode.ATTRIBUTE) content = node.toString();
		}
		else if (!(value is E4XList))
		{
			content = E4XNode.__toString(value);
		}

		var current = __nodes[index];
		var parent = current.__parent;
		if (current.__kind == E4XNode.ATTRIBUTE)
		{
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
			var old = current.__value;
			current.__value = string;
			if (E4XNode.__watched && parent != null)
			{
				if (isNew) parent.__notify("attributeAdded", current.__localName, string);
				else parent.__notify("attributeChanged", current.__localName, old);
			}
		}
		else if ((content is E4XList))
		{
			var list:E4XList = cast content;
			var nodes = list.__nodes.copy();
			var position = parent != null ? parent.__children.indexOf(current) : -1;
			if (position != -1)
			{
				parent.__replace(position, list);
				for (j in 0...nodes.length)
				{
					nodes[j] = parent.__children[position + j];
				}
			}
			__nodes.splice(index, 1);
			for (j in 0...nodes.length)
			{
				__nodes.insert(index + j, nodes[j]);
			}
			if (E4XNode.__watched && position != -1)
			{
				for (j in 0...nodes.length)
				{
					if (j == 0) parent.__notify("nodeChanged", nodes[j], current);
					else parent.__notify("nodeAdded", nodes[j]);
				}
			}
		}
		else if ((content is E4XNode) || current.__kind != E4XNode.ELEMENT)
		{
			var position = parent != null ? parent.__children.indexOf(current) : -1;
			if (position != -1)
			{
				parent.__replace(position, content);
				var node = parent.__children[position];
				__nodes[index] = node;
				if (E4XNode.__watched)
				{
					if (!(content is E4XNode)) node.__notifyText(isNew ? null : current);
					parent.__notify("nodeAdded", node);
				}
			}
			else if ((content is E4XNode))
			{
				__nodes[index] = cast content;
			}
			else
			{
				__nodes[index] = E4XNode.__createText(Std.string(content));
			}
		}
		else
		{
			current.__setProperty(E4XName.any(), content);
		}
	}

	/**
		[[ResolveValue]]: section 9.2.1.10. Creates the property an empty list
		stands for, so that a value can be assigned through it.
	**/
	@:noCompletion private function __resolveValue():E4XList
	{
		if (__nodes.length > 0) return this;
		if (__targetObject == null || __targetProperty == null || __targetProperty.attribute || __targetProperty.localName == "*")
		{
			return null;
		}

		if ((__targetObject is E4XNode))
		{
			var base:E4XNode = cast __targetObject;
			var target = base.__getProperty(__targetProperty);
			if (target.__nodes.length == 0)
			{
				base.__setProperty(__targetProperty, "");
				target = base.__getProperty(__targetProperty);
			}
			return target;
		}

		var list:E4XList = cast __targetObject;
		var base = list.__resolveValue();
		if (base == null) return null;
		var target = base.__getProperty(__targetProperty);
		if (target.__nodes.length == 0)
		{
			if (base.__nodes.length > 1) return null;
			base.__setProperty(__targetProperty, "");
			target = base.__getProperty(__targetProperty);
		}
		return target;
	}

	@:noCompletion private function __single(method:String):E4XNode
	{
		if (__nodes.length != 1)
		{
			throw new TypeError("Error #1086: The " + method + " method only works on lists containing one item.", 1086);
		}
		return __nodes[0];
	}
}
#end

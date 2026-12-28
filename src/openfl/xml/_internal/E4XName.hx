package openfl.xml._internal;

#if !flash
import openfl.utils.QName;

/**
	The name an E4X operation looks for. A `uri` of `null` matches every
	namespace, and a `localName` of `"*"` matches every name.
**/
@:access(openfl.utils.QName)
@:access(openfl.xml._internal.E4XNode)
@:noCompletion
@SuppressWarnings("checkstyle:FieldDocComment")
class E4XName
{
	public var attribute:Bool;
	public var localName:String;

	/**
		Set when the name can match no node at all.
	**/
	public var nothing:Bool;

	/**
		A second namespace the name matches a node in, or null. A node created
		under the name takes `uri`.
	**/
	public var alsoURI:String;

	/**
		The prefix of the Namespace a QName was made from, or null. An element
		created under this name declares it.
	**/
	public var prefix:String;

	public var uri:String;

	public function new(uri:String, localName:String, attribute:Bool)
	{
		this.uri = uri;
		this.localName = localName;
		this.attribute = attribute;
		this.nothing = false;
	}

	public static function any():E4XName
	{
		return new E4XName(null, "*", false);
	}

	/**
		The name of a property, as the E4X syntax gives it: a QName, or a
		string. A string that starts with `@` names an attribute. A string
		without a namespace matches a node in no namespace, and, when a
		default namespace is set, one in it as well, as in Flash Player; an
		element created under it goes in the default namespace.
	**/
	public static function from(value:Dynamic):E4XName
	{
		if ((value is QName))
		{
			return fromQName(cast value, false);
		}

		var name = Std.string(value);
		if (name.length > 0 && StringTools.fastCodeAt(name, 0) == "@".code)
		{
			return fromAttribute(name.substr(1));
		}
		if (name == "*")
		{
			return new E4XName(null, name, false);
		}
		var defaultURI = QName.__defaultNamespace;
		var result = new E4XName(defaultURI, name, false);
		if (defaultURI != "") result.alsoURI = "";
		return result;
	}

	/**
		The name of an attribute: a QName, or a string without the `@`. A
		string matches an attribute in no namespace, and, when a default
		namespace is set, one in it as well, as in Flash Player; an attribute
		created under it is in no namespace.
	**/
	public static function fromAttribute(value:Dynamic):E4XName
	{
		if ((value is QName))
		{
			return fromQName(cast value, true);
		}

		var name = Std.string(value);
		if (name == "*")
		{
			return new E4XName(null, name, true);
		}
		var result = new E4XName("", name, true);
		if (QName.__defaultNamespace != "") result.alsoURI = QName.__defaultNamespace;
		return result;
	}

	/**
		The name that the E4X syntax looks for, as `x.a`, `x.@a`, `x[e]` and
		`x.ns::a` do: a QName is matched strictly, and `attribute` makes the
		name an attribute name, taking a string as it is.
	**/
	public static function fromProperty(value:Dynamic, attribute:Bool):E4XName
	{
		return attribute ? fromAttribute(value) : from(value);
	}

	/**
		A QName matched strictly: a null URI matches every namespace. The
		`name()` of an attribute names an attribute, wherever it is used, and
		so does a QName whose local name starts with `@`.
	**/
	public static function fromQName(qname:QName, attribute:Bool):E4XName
	{
		var uri = qname.uri;
		var localName = qname.localName;
		if (!attribute && !qname.__isAttribute && StringTools.startsWith(localName, "@"))
		{
			attribute = true;
			localName = localName.substr(1);
			// new QName("@*") is every attribute, as new QName("*") is every child
			if (localName == "*" && uri == QName.__defaultNamespace) uri = null;
		}
		var name = new E4XName(uri, localName, attribute || qname.__isAttribute);
		name.prefix = qname.__prefix;
		return name;
	}

	/**
		The name that `child()`, `attribute()` and `descendants()` look for.

		Flash Player does not treat a QName given to these methods as a
		qualified name: it finds the nodes in the QName's namespace and the
		nodes in the default namespace alike, which is no namespace unless
		one is set, a QName without a namespace finds the nodes in no
		namespace and the default one, and a local name of `"*"` finds every
		node. A string is a name of the E4X syntax, but `attribute()` looks
		for one in the default namespace only.
	**/
	public static function fromArgument(value:Dynamic, attribute:Bool):E4XName
	{
		if (!(value is QName))
		{
			if (!attribute) return from(value);
			var attributeName = Std.string(value);
			return new E4XName(attributeName == "*" ? null : QName.__defaultNamespace, attributeName, true);
		}

		var qname:QName = cast value;
		var localName = qname.localName;
		if (qname.__isAttribute)
		{
			attribute = true;
		}
		else if (!attribute && StringTools.startsWith(localName, "@"))
		{
			attribute = true;
			localName = localName.substr(1);
		}
		if (localName == "*")
		{
			return new E4XName(null, "*", attribute);
		}
		var name = new E4XName(qname.uri == null ? "" : qname.uri, localName, attribute);
		name.alsoURI = QName.__defaultNamespace;
		return name;
	}

	/**
		The name that `elements()` and `processingInstructions()` look for.

		Flash Player compares the namespace of a QName here, so that a QName
		without a namespace finds nothing, but a local name of `"*"` still
		finds every node. A string finds the nodes in no namespace, whatever
		the default namespace is.
	**/
	public static function fromElementArgument(value:Dynamic):E4XName
	{
		var name = from(value);
		// the name() of an attribute names no element
		if ((value is QName) && name.attribute) name.nothing = true;
		name.attribute = false;
		if ((value is QName))
		{
			if (name.localName == "*")
			{
				name.uri = null;
			}
			else if (name.uri == null)
			{
				name.uri = "";
				name.nothing = true;
			}
		}
		else
		{
			if (name.uri != null) name.uri = "";
			name.alsoURI = null;
		}
		return name;
	}

	public static function ofNode(node:E4XNode):E4XName
	{
		return new E4XName(node.__uri, node.__localName, node.__kind == E4XNode.ATTRIBUTE);
	}

	/**
		The array index a property name stands for, or -1 when it is a name.
	**/
	public static function toIndex(value:Dynamic):Int
	{
		if ((value is Int))
		{
			var index:Int = cast value;
			return index >= 0 ? index : -1;
		}
		if ((value is Float))
		{
			var number:Float = cast value;
			var index = Std.int(number);
			return (index >= 0 && index == number) ? index : -1;
		}
		if ((value is String))
		{
			var string:String = cast value;
			var length = string.length;
			if (length == 0 || length > 9) return -1;
			if (length > 1 && StringTools.fastCodeAt(string, 0) == "0".code) return -1;
			for (i in 0...length)
			{
				var code = StringTools.fastCodeAt(string, i);
				if (code < "0".code || code > "9".code) return -1;
			}
			return Std.parseInt(string);
		}
		return -1;
	}

	public function matchesAttribute(node:E4XNode):Bool
	{
		return (localName == "*" || localName == node.__localName) && matchesURI(node.__uri);
	}

	public function matchesChild(node:E4XNode):Bool
	{
		var element = node.__kind == E4XNode.ELEMENT;
		return (localName == "*" || (element && localName == node.__localName)) && (uri == null || (element && matchesURI(node.__uri)));
	}

	public function matchesElement(node:E4XNode):Bool
	{
		return node.__kind == E4XNode.ELEMENT && (localName == "*" || localName == node.__localName) && matchesURI(node.__uri);
	}

	/**
		Whether a processing instruction has this name. Its name is in no
		namespace.
	**/
	public function matchesProcessingInstruction(node:E4XNode):Bool
	{
		return node.__kind == E4XNode.PROCESSING_INSTRUCTION && (localName == "*" || localName == node.__localName) && matchesURI("");
	}

	private function matchesURI(nodeURI:String):Bool
	{
		if (nothing) return false;
		return uri == null || uri == nodeURI || (alsoURI != null && nodeURI == alsoURI);
	}
}
#end

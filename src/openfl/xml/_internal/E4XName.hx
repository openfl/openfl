package openfl.xml._internal;

#if !flash
import openfl.utils.QName;

/**
	The name an E4X operation looks for. A `uri` of `null` matches every
	namespace, and a `localName` of `"*"` matches every name.
**/
@:access(openfl.xml._internal.E4XNode)
@:noCompletion
@SuppressWarnings("checkstyle:FieldDocComment")
class E4XName
{
	public var attribute:Bool;
	public var localName:String;
	public var uri:String;

	public function new(uri:String, localName:String, attribute:Bool)
	{
		this.uri = uri;
		this.localName = localName;
		this.attribute = attribute;
	}

	public static function any():E4XName
	{
		return new E4XName(null, "*", false);
	}

	/**
		The name of a property: a QName, or a string. A string that starts with
		`@` names an attribute, and one without a namespace names an element in
		no namespace.
	**/
	public static function from(value:Dynamic):E4XName
	{
		if ((value is QName))
		{
			var qname:QName = cast value;
			return new E4XName(qname.uri, qname.localName, false);
		}

		var name = Std.string(value);
		if (name.length > 0 && StringTools.fastCodeAt(name, 0) == "@".code)
		{
			return fromAttribute(name.substr(1));
		}
		return new E4XName(name == "*" ? null : "", name, false);
	}

	/**
		The name of an attribute: a QName, or a string without the `@`.
	**/
	public static function fromAttribute(value:Dynamic):E4XName
	{
		if ((value is QName))
		{
			var qname:QName = cast value;
			return new E4XName(qname.uri, qname.localName, true);
		}

		var name = Std.string(value);
		return new E4XName(name == "*" ? null : "", name, true);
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
		return (localName == "*" || localName == node.__localName) && (uri == null || uri == node.__uri);
	}

	public function matchesChild(node:E4XNode):Bool
	{
		var element = node.__kind == E4XNode.ELEMENT;
		return (localName == "*" || (element && localName == node.__localName)) && (uri == null || (element && uri == node.__uri));
	}

	public function matchesElement(node:E4XNode):Bool
	{
		return node.__kind == E4XNode.ELEMENT && (localName == "*" || localName == node.__localName) && (uri == null || uri == node.__uri);
	}
}
#end

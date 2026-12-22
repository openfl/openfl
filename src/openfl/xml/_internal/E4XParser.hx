package openfl.xml._internal;

#if !flash
import openfl.errors.TypeError;
import openfl.utils.Namespace;
import openfl.utils.QName;

/**
	Reads XML markup into E4X nodes. It keeps attributes and namespace
	declarations in the order they were written, resolves prefixes, and applies
	`XML.ignoreComments`, `XML.ignoreProcessingInstructions` and
	`XML.ignoreWhitespace`.
**/
@:access(openfl.utils.Namespace)
@:access(openfl.utils.QName)
@:access(openfl.xml._internal.E4XNode)
@:noCompletion
@SuppressWarnings("checkstyle:FieldDocComment")
class E4XParser
{
	#if (haxe_ver >= 4.0)
	// true where a string is a sequence of UTF-8 bytes, as on Neko
	@:noCompletion private static var __byteStrings:Bool = "é".length > 1;
	#end

	@:noCompletion private var __length:Int;
	@:noCompletion private var __position:Int;
	@:noCompletion private var __source:String;

	@:noCompletion private function new(source:String)
	{
		__source = source;
		__length = source.length;
		__position = 0;
	}

	/**
		The nodes of a piece of markup, which may hold any number of them.
	**/
	public static function parse(source:String):Array<E4XNode>
	{
		var parser = new E4XParser(source);
		var nodes = [];
		parser.__parseContent(null, null, nodes);
		return nodes;
	}

	@:noCompletion private static function __decode(value:String):String
	{
		var start = value.indexOf("&");
		if (start == -1) return value;

		var result = new StringBuf();
		var position = 0;
		while (start != -1)
		{
			result.add(value.substring(position, start));
			position = start;

			var end = value.indexOf(";", start);
			var replacement:String = null;
			if (end != -1 && end - start <= 10)
			{
				var entity = value.substring(start + 1, end);
				if (entity == "lt") replacement = "<";
				else if (entity == "gt") replacement = ">";
				else if (entity == "amp") replacement = "&";
				else if (entity == "quot") replacement = "\"";
				else if (entity == "apos") replacement = "'";
				else if (entity.length > 1 && StringTools.fastCodeAt(entity, 0) == "#".code)
				{
					var hex = StringTools.fastCodeAt(entity, 1) == "x".code || StringTools.fastCodeAt(entity, 1) == "X".code;
					var code = __parseNumber(entity.substr(hex ? 2 : 1), hex ? 16 : 10);
					if (code >= 0) replacement = __fromCharCode(code);
				}
			}

			if (replacement != null)
			{
				result.add(replacement);
				position = end + 1;
				start = value.indexOf("&", position);
			}
			else
			{
				// an entity this parser does not know stays as it was written
				start = value.indexOf("&", start + 1);
			}
		}
		result.add(value.substr(position));
		return result.toString();
	}

	@:noCompletion private static function __error(id:Int, message:String):TypeError
	{
		return new TypeError("Error #" + id + ": " + message, id);
	}

	@:noCompletion private static function __fromCharCode(code:Int):String
	{
		#if (haxe_ver >= 4.0)
		var buffer = new StringBuf();
		if (code < 0x80 || !__byteStrings)
		{
			buffer.addChar(code);
		}
		else if (code < 0x800)
		{
			buffer.addChar(0xC0 | (code >> 6));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		else if (code < 0x10000)
		{
			buffer.addChar(0xE0 | (code >> 12));
			buffer.addChar(0x80 | ((code >> 6) & 0x3F));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		else
		{
			buffer.addChar(0xF0 | (code >> 18));
			buffer.addChar(0x80 | ((code >> 12) & 0x3F));
			buffer.addChar(0x80 | ((code >> 6) & 0x3F));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		return buffer.toString();
		#else
		var utf8 = new haxe.Utf8();
		utf8.addChar(code);
		return utf8.toString();
		#end
	}

	@:noCompletion private static inline function __isSpace(code:Int):Bool
	{
		return code == 32 || code == 9 || code == 10 || code == 13;
	}

	@:noCompletion private static function __malformed():TypeError
	{
		return __error(1090, "XML parser failure: element is malformed.");
	}

	@:noCompletion private static function __parseNumber(digits:String, radix:Int):Int
	{
		if (digits.length == 0 || digits.length > 8) return -1;
		var result = 0;
		for (i in 0...digits.length)
		{
			var code = StringTools.fastCodeAt(digits, i);
			var digit = -1;
			if (code >= "0".code && code <= "9".code) digit = code - "0".code;
			else if (code >= "a".code && code <= "f".code) digit = code - "a".code + 10;
			else if (code >= "A".code && code <= "F".code) digit = code - "A".code + 10;
			if (digit < 0 || digit >= radix) return -1;
			result = result * radix + digit;
		}
		return result;
	}

	@:noCompletion private static function __trim(value:String):String
	{
		var start = 0;
		var end = value.length;
		while (start < end && __isSpace(StringTools.fastCodeAt(value, start)))
		{
			start++;
		}
		while (end > start && __isSpace(StringTools.fastCodeAt(value, end - 1)))
		{
			end--;
		}
		return (start == 0 && end == value.length) ? value : value.substring(start, end);
	}

	@:noCompletion private inline function __at(offset:Int):Int
	{
		return __position + offset < __length ? StringTools.fastCodeAt(__source, __position + offset) : -1;
	}

	@:noCompletion private function __lookingAt(text:String):Bool
	{
		return __source.substr(__position, text.length) == text;
	}

	/**
		Reads nodes up to the end tag of `parent`, or to the end of the markup
		when there is no parent.
	**/
	@:noCompletion private function __parseContent(parent:E4XNode, parentName:String, nodes:Array<E4XNode>):Void
	{
		while (true)
		{
			if (__position >= __length)
			{
				if (parent != null)
				{
					throw __error(1085, "The element type \"" + parentName + "\" must be terminated by the matching end-tag \"</" + parentName + ">\".");
				}
				return;
			}

			if (__at(0) != "<".code)
			{
				var end = __source.indexOf("<", __position);
				if (end == -1) end = __length;
				var text = __source.substring(__position, end);
				__position = end;
				if (E4XNode.ignoreWhitespace) text = __trim(text);
				if (text.length > 0)
				{
					var node = E4XNode.__createText(__decode(text));
					node.__parent = parent;
					nodes.push(node);
				}
			}
			else if (__at(1) == "/".code)
			{
				__position += 2;
				var name = __readName();
				__skipSpace();
				if (__at(0) != ">".code) throw __malformed();
				__position++;
				if (parent == null) throw __malformed();
				if (name != parentName)
				{
					throw __error(1085, "The element type \"" + parentName + "\" must be terminated by the matching end-tag \"</" + parentName + ">\".");
				}
				return;
			}
			else if (__at(1) != "!".code && __at(1) != "?".code)
			{
				nodes.push(__parseElement(parent));
			}
			else if (__lookingAt("<!--"))
			{
				var end = __source.indexOf("-->", __position + 4);
				if (end == -1) throw __error(1094, "XML parser failure: Unterminated comment.");
				if (!E4XNode.ignoreComments)
				{
					var node = new E4XNode(E4XNode.COMMENT);
					node.__value = __source.substring(__position + 4, end);
					node.__parent = parent;
					nodes.push(node);
				}
				__position = end + 3;
			}
			else if (__lookingAt("<![CDATA["))
			{
				var end = __source.indexOf("]]>", __position + 9);
				if (end == -1) throw __error(1091, "XML parser failure: Unterminated CDATA section.");
				var node = E4XNode.__createText(__source.substring(__position + 9, end));
				node.__cdata = true;
				node.__parent = parent;
				nodes.push(node);
				__position = end + 3;
			}
			else if (__lookingAt("<?"))
			{
				var end = __source.indexOf("?>", __position + 2);
				var declaration = __lookingAt("<?xml") && (__at(5) == "?".code || __isSpace(__at(5)));
				if (end == -1)
				{
					if (declaration) throw __error(1092, "XML parser failure: Unterminated XML declaration.");
					throw __error(1097, "XML parser failure: Unterminated processing instruction.");
				}
				if (!declaration && !E4XNode.ignoreProcessingInstructions)
				{
					var content = __source.substring(__position + 2, end);
					var split = 0;
					while (split < content.length && !__isSpace(StringTools.fastCodeAt(content, split)))
					{
						split++;
					}
					var node = new E4XNode(E4XNode.PROCESSING_INSTRUCTION);
					node.__uri = "";
					node.__localName = content.substr(0, split);
					node.__value = __trim(content.substr(split));
					node.__parent = parent;
					nodes.push(node);
				}
				__position = end + 2;
			}
			else if (__lookingAt("<!DOCTYPE"))
			{
				__skipDocType();
			}
			else
			{
				throw __malformed();
			}
		}
	}

	@:noCompletion private function __parseElement(parent:E4XNode):E4XNode
	{
		__position++;
		var name = __readName();
		if (name.length == 0) throw __malformed();

		var node = new E4XNode(E4XNode.ELEMENT);
		node.__parent = parent;

		var attributeNames:Array<String> = [];
		var attributeValues:Array<String> = [];
		var empty = false;
		while (true)
		{
			__skipSpace();
			var code = __at(0);
			if (code == -1) throw __error(1096, "XML parser failure: Unterminated element.");
			if (code == ">".code)
			{
				__position++;
				break;
			}
			if (code == "/".code)
			{
				if (__at(1) != ">".code) throw __malformed();
				__position += 2;
				empty = true;
				break;
			}

			var attributeName = __readName();
			if (attributeName.length == 0) throw __malformed();
			__skipSpace();
			if (__at(0) != "=".code) throw __malformed();
			__position++;
			__skipSpace();
			var quote = __at(0);
			if (quote != "\"".code && quote != "'".code) throw __malformed();
			var end = __source.indexOf(quote == "\"".code ? "\"" : "'", __position + 1);
			if (end == -1) throw __error(1095, "XML parser failure: Unterminated attribute.");
			var value = __decode(__source.substring(__position + 1, end));
			__position = end + 1;

			if (attributeNames.indexOf(attributeName) != -1)
			{
				throw __error(1104, "Attribute \"" + attributeName + "\" was already specified for element \"" + name + "\".");
			}

			if (attributeName == "xmlns" || StringTools.startsWith(attributeName, "xmlns:"))
			{
				var prefix = attributeName == "xmlns" ? "" : attributeName.substr(6);
				if (prefix != "" && value == "") throw __error(1098, "Illegal prefix " + prefix + " for no namespace.");
				if (node.__namespaces == null) node.__namespaces = [];
				for (ns in node.__namespaces)
				{
					if (ns.__prefix == prefix)
					{
						throw __error(1104, "Attribute \"" + attributeName + "\" was already specified for element \"" + name + "\".");
					}
				}
				node.__namespaces.push(E4XNode.__createNamespace(prefix, value));
			}
			else
			{
				attributeNames.push(attributeName);
				attributeValues.push(value);
			}
		}

		// the declarations of the element itself are in scope for its own name
		var colon = name.indexOf(":");
		if (colon == -1)
		{
			node.__prefix = "";
			node.__localName = name;
		}
		else
		{
			node.__prefix = name.substr(0, colon);
			node.__localName = name.substr(colon + 1);
			if (node.__prefix.length == 0 || node.__localName.length == 0 || node.__localName.indexOf(":") != -1)
			{
				throw __error(1084, "Element or attribute (\"" + name + "\") does not match QName production: QName::=(NCName':')?NCName.");
			}
		}
		// a name without a prefix that no xmlns binds is in the default namespace
		node.__uri = node.__lookupPrefix(node.__prefix, QName.__defaultNamespace);
		if (node.__uri == null)
		{
			throw __error(1083, "The prefix \"" + node.__prefix + "\" for element \"" + node.__localName + "\" is not bound.");
		}

		for (i in 0...attributeNames.length)
		{
			var attributeName = attributeNames[i];
			var attribute = new E4XNode(E4XNode.ATTRIBUTE);
			attribute.__parent = node;
			attribute.__value = attributeValues[i];

			colon = attributeName.indexOf(":");
			if (colon == -1)
			{
				// an attribute without a prefix is in no namespace, whatever the default is
				attribute.__prefix = "";
				attribute.__localName = attributeName;
				attribute.__uri = "";
			}
			else
			{
				attribute.__prefix = attributeName.substr(0, colon);
				attribute.__localName = attributeName.substr(colon + 1);
				if (attribute.__prefix.length == 0 || attribute.__localName.length == 0 || attribute.__localName.indexOf(":") != -1)
				{
					throw __error(1084, "Element or attribute (\"" + attributeName + "\") does not match QName production: QName::=(NCName':')?NCName.");
				}
				attribute.__uri = node.__lookupPrefix(attribute.__prefix);
				if (attribute.__uri == null)
				{
					throw __error(1083, "The prefix \"" + attribute.__prefix + "\" for element \"" + node.__localName + "\" is not bound.");
				}
			}

			for (other in node.__attributes)
			{
				if (other.__localName == attribute.__localName && other.__uri == attribute.__uri)
				{
					throw __error(1104, "Attribute \"" + attributeName + "\" was already specified for element \"" + name + "\".");
				}
			}
			node.__attributes.push(attribute);
		}

		if (!empty)
		{
			__parseContent(node, name, node.__children);
		}
		return node;
	}

	@:noCompletion private function __readName():String
	{
		var start = __position;
		while (__position < __length)
		{
			var code = StringTools.fastCodeAt(__source, __position);
			if (__isSpace(code) || code == ">".code || code == "/".code || code == "=".code || code == "<".code) break;
			__position++;
		}
		return __source.substring(start, __position);
	}

	@:noCompletion private function __skipDocType():Void
	{
		var depth = 0;
		var quote = -1;
		while (__position < __length)
		{
			var code = StringTools.fastCodeAt(__source, __position++);
			if (quote != -1)
			{
				if (code == quote) quote = -1;
			}
			else if (code == "\"".code || code == "'".code)
			{
				quote = code;
			}
			else if (code == "[".code)
			{
				depth++;
			}
			else if (code == "]".code)
			{
				depth--;
			}
			else if (code == ">".code && depth <= 0)
			{
				return;
			}
		}
		throw __error(1093, "XML parser failure: Unterminated DOCTYPE declaration.");
	}

	@:noCompletion private function __skipSpace():Void
	{
		while (__position < __length && __isSpace(StringTools.fastCodeAt(__source, __position)))
		{
			__position++;
		}
	}
}
#end

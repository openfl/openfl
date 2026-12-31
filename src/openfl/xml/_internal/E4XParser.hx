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

	@:noCompletion private static function __badName(name:String):TypeError
	{
		return __error(1084, "Element or attribute (\"" + name + "\") does not match QName production: QName::=(NCName':')?NCName.");
	}

	@:noCompletion private static function __decode(value:String):String
	{
		var start = value.indexOf("&");
		if (start == -1) return value;

		var result = new StringBuf();
		var position = 0;
		while (start != -1)
		{
			var end = value.indexOf(";", start);
			if (end == -1) break;

			var entity = value.substring(start + 1, end);
			var character:String = null;
			var code = __getNumber(entity);

			// A character above U+FFFF can be written as two references, one for each half of it in UTF-16
			if (code >= 0xD800 && code <= 0xDBFF && value.charAt(end + 1) == "&")
			{
				var nextEnd = value.indexOf(";", end + 1);
				var next = nextEnd == -1 ? -1 : __getNumber(value.substring(end + 2, nextEnd));
				if (next >= 0xDC00 && next <= 0xDFFF)
				{
					character = __fromCharCode(0x10000 + ((code - 0xD800) << 10) + next - 0xDC00);
					end = nextEnd;
				}
			}

			if (character == null) character = code == -1 ? __decodeEntity(entity) : __fromCharCode(code);
			if (character != null)
			{
				result.add(value.substring(position, start));
				result.add(character);
				position = end + 1;
			}
			// An entity this parser does not know stays as it was written, up to the semicolon, so that the "&amp;"
			// of "AT&T &amp; co" does too, as in Flash Player
			start = value.indexOf("&", end + 1);
		}
		result.add(value.substr(position));
		return result.toString();
	}

	@:noCompletion private static function __decodeEntity(entity:String):String
	{
		return switch (entity)
		{
			case "lt": "<";
			case "gt": ">";
			case "amp": "&";
			case "quot": "\"";
			case "apos": "'";
			// not U+00A0: Flash Player takes the byte A0 for a negative number
			case "nbsp": __fromCharCode(0xFFA0);
			default: null;
		}
	}

	// The number that a reference gives, or -1 if it is none
	@:noCompletion private static function __getNumber(entity:String):Int
	{
		if (StringTools.startsWith(entity, "#x")) return __parseNumber(entity.substr(2), 16);
		if (StringTools.startsWith(entity, "#")) return __parseNumber(entity.substr(1), 10);
		return -1;
	}

	@:noCompletion private static function __error(id:Int, message:String):TypeError
	{
		return new TypeError("Error #" + id + ": " + message, id);
	}

	@:noCompletion private static function __fromCharCode(code:Int):String
	{
		#if hl
		// HashLink's strings throw an error for one half of a character without the other
		if (code >= 0xD800 && code <= 0xDFFF) code = 0xFFFD;
		#end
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

	@:noCompletion private static function __isDeclaration(attributeName:String):Bool
	{
		return attributeName == "xmlns" || StringTools.startsWith(attributeName, "xmlns:");
	}

	@:noCompletion private static inline function __isSpace(code:Int):Bool
	{
		return code == 32 || code == 9 || code == 10 || code == 13;
	}

	@:noCompletion private static function __malformed():TypeError
	{
		return __error(1090, "XML parser failure: element is malformed.");
	}

	// -1 if it is no number, or none of a character
	@:noCompletion private static function __parseNumber(digits:String, radix:Int):Int
	{
		if (digits.length == 0) return -1;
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
			if (result > 0x10FFFF) return -1;
		}
		return result;
	}

	@:noCompletion private static function __setName(node:E4XNode, name:String):Void
	{
		var colon = name.indexOf(":");
		if (colon == 0) throw __badName(name);
		node.__prefix = colon == -1 ? "" : name.substr(0, colon);
		node.__localName = name.substr(colon + 1);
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

	@:noCompletion private static function __unbound(node:E4XNode):TypeError
	{
		return __error(1083, "The prefix \"" + node.__prefix + "\" for element \"" + node.__localName + "\" is not bound.");
	}

	@:noCompletion private inline function __at(offset:Int):Int
	{
		return __position + offset < __length ? StringTools.fastCodeAt(__source, __position + offset) : -1;
	}

	@:noCompletion private function __lookingAt(text:String, ignoreCase:Bool = false):Bool
	{
		var part = __source.substr(__position, text.length);
		return part == text || (ignoreCase && part.toUpperCase() == text);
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
					text = __decode(text);
					// what was written as &#32; goes as well, but leaves a text without characters
					if (E4XNode.ignoreWhitespace) text = __trim(text);
					var node = E4XNode.__createText(text);
					node.__parent = parent;
					nodes.push(node);
				}
			}
			else if (__at(1) == "/".code)
			{
				// An end tag is read as any other, so it may have attributes, which nobody sees, and a "/" at its end
				__position++;
				var name = __readTagName();
				__readAttributes(null, null);
				if (parent == null)
				{
					throw __error(1088, "The markup in the document following the root element must be well-formed.");
				}
				if (name != "/" + parentName)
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
			else if (__lookingAt("<![CDATA[", true))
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
					// Only a space ends the name, and white space at the end of the rest stays
					var split = content.indexOf(" ");
					if (split == -1) split = content.length;
					var node = new E4XNode(E4XNode.PROCESSING_INSTRUCTION);
					node.__uri = "";
					node.__localName = content.substr(0, split);
					while (split < content.length && __isSpace(StringTools.fastCodeAt(content, split)))
					{
						split++;
					}
					node.__value = content.substr(split);
					node.__parent = parent;
					nodes.push(node);
				}
				__position = end + 2;
			}
			else if (__lookingAt("<!DOCTYPE", true))
			{
				__skipDocType();
			}
			else
			{
				// Flash Player has no other declarations: they are elements with a "!" in their name
				nodes.push(__parseElement(parent));
			}
		}
	}

	@:noCompletion private function __parseElement(parent:E4XNode):E4XNode
	{
		__position++;
		var name = __readTagName();
		var node = new E4XNode(E4XNode.ELEMENT);
		node.__parent = parent;

		var attributeNames:Array<String> = [];
		var attributeValues:Array<String> = [];
		var empty = __readAttributes(attributeNames, attributeValues);

		// Only a tag that has an end is looked at: its declarations, its attributes, and then its own name
		for (i in 0...attributeNames.length)
		{
			var attributeName = attributeNames[i];
			if (attributeName == "xmlns") node.__declare("", attributeValues[i]);
			else if (attributeName == "xmlns:") throw __badName(attributeName);
			// a declaration without a URI is none
			else if (__isDeclaration(attributeName) && attributeValues[i] != "") node.__declare(attributeName.substr(6), attributeValues[i]);
		}

		for (i in 0...attributeNames.length)
		{
			var attributeName = attributeNames[i];
			if (__isDeclaration(attributeName)) continue;

			var attribute = new E4XNode(E4XNode.ATTRIBUTE);
			attribute.__parent = node;
			attribute.__value = attributeValues[i];
			__setName(attribute, attributeName);
			// an attribute without a prefix is in no namespace, whatever the default is
			attribute.__uri = attribute.__prefix == "" ? "" : node.__lookupPrefix(attribute.__prefix);
			if (attribute.__uri == null) throw __unbound(attribute);

			for (other in node.__attributes)
			{
				if (other.__localName == attribute.__localName && other.__uri == attribute.__uri)
				{
					throw __error(1104, "Attribute \"" + attribute.__localName + "\" was already specified for element \"" + name + "\".");
				}
			}
			node.__attributes.push(attribute);
		}

		__setName(node, name);
		// a name without a prefix that no xmlns binds is in the default namespace
		node.__uri = node.__lookupPrefix(node.__prefix, QName.__defaultNamespace);
		if (node.__uri == null) throw __unbound(node);

		if (!empty)
		{
			__parseContent(node, name, node.__children);
		}
		return node;
	}

	/**
		Reads the attributes of a tag and its end, and gives whether it ends with
		`/>`. A name has any characters but white space and `=`.
	**/
	@:noCompletion private function __readAttributes(names:Array<String>, values:Array<String>):Bool
	{
		while (true)
		{
			__skipSpace();
			var code = __at(0);
			if (code == ">".code)
			{
				__position++;
				return false;
			}
			if (code == "/".code && __at(1) == ">".code)
			{
				__position += 2;
				return true;
			}

			var start = __position;
			while (code != -1 && code != "=".code && code != ">".code && !__isSpace(code))
			{
				__position++;
				code = __at(0);
			}
			var name = __source.substring(start, __position);
			__skipSpace();
			if (name.length == 0 || __at(0) != "=".code) throw __malformed();
			__position++;
			__skipSpace();
			var quote = __at(0);
			if (quote != "\"".code && quote != "'".code) throw __malformed();
			var end = __source.indexOf(quote == "\"".code ? "\"" : "'", __position + 1);
			var value = end == -1 ? null : __source.substring(__position + 1, end);
			if (value == null || value.indexOf("<") != -1) throw __error(1095, "XML parser failure: Unterminated attribute.");
			__position = end + 1;

			if (names != null)
			{
				names.push(name);
				values.push(__decode(value));
			}
		}
	}

	/**
		Reads the name of a tag, with the `/` of an end tag. It has any characters
		but white space.
	**/
	@:noCompletion private function __readTagName():String
	{
		var start = __position;
		while (true)
		{
			var code = __at(0);
			if (code == -1 || code == ">".code || __isSpace(code) || (code == "/".code && __at(1) == ">".code)) break;
			__position++;
		}
		if (__position == start) throw __malformed();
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

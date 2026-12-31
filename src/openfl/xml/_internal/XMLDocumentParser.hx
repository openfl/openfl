package openfl.xml._internal;

#if !flash
import openfl.errors.Error;
import openfl.xml.XMLDocument;
import openfl.xml.XMLNode;
import openfl.xml.XMLNodeType;

/**
	Reads markup for `XMLDocument`, as Flash Player does. It takes some markup
	that is not well formed, such as an attribute that is there twice, and has
	other errors than Haxe's `Xml.parse()`. The rules are not those of the E4X
	classes either: this parser knows no namespaces.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion
@SuppressWarnings("checkstyle:FieldDocComment")
class XMLDocumentParser
{
	@:noCompletion private var __document:XMLDocument;
	// whether the last tag that was read ends with "/>"
	@:noCompletion private var __isEmptyTag:Bool;
	@:noCompletion private var __length:Int;
	@:noCompletion private var __position:Int;
	@:noCompletion private var __source:String;

	@:noCompletion private function new(document:XMLDocument, source:String)
	{
		__document = document;
		__source = source;
		__length = source.length;
		__position = 0;
	}

	/**
		Returns the nodes that the document is to have. The other things that
		are in the markup go into the document as they are read, so they are
		there after an error too, as in AIR.
	**/
	public static function parse(document:XMLDocument, source:String):Array<XMLNode>
	{
		return new XMLDocumentParser(document, source).__parse();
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

			var character = __decodeEntity(value.substring(start + 1, end));
			if (character != null)
			{
				result.add(value.substring(position, start));
				result.add(character);
				position = end + 1;
			}
			// AIR goes on after the semicolon in either case, so that the "&amp;" of "AT&T &amp; co" stays as it is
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
			// not U+00A0: AIR takes the byte A0 for a negative number
			case "nbsp": __fromCharCode(0xFFA0);
			default:
				var code = -1;
				if (StringTools.startsWith(entity, "#x")) code = __parseNumber(entity.substr(2), 16);
				else if (StringTools.startsWith(entity, "#")) code = __parseNumber(entity.substr(1), 10);
				code == -1 ? null : __fromCharCode(code);
		}
	}

	@:noCompletion private static function __error(id:Int, message:String):Error
	{
		return new Error("Error #" + id + ": " + message, id);
	}

	@:noCompletion private static function __fromCharCode(code:Int):String
	{
		#if neko
		// strings are UTF-8 bytes on Neko
		var buffer = new StringBuf();
		if (code < 0x80)
		{
			buffer.addChar(code);
		}
		else if (code < 0x800)
		{
			buffer.addChar(0xC0 | (code >> 6));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		else
		{
			buffer.addChar(0xE0 | (code >> 12));
			buffer.addChar(0x80 | ((code >> 6) & 0x3F));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		return buffer.toString();
		#else
		return String.fromCharCode(code);
		#end
	}

	@:noCompletion private static function __isSpace(code:Int):Bool
	{
		return code == " ".code || code == "\t".code || code == "\n".code || code == "\r".code;
	}

	@:noCompletion private static function __malformed():Error
	{
		return __error(1090, "XML parser failure: element is malformed.");
	}

	// -1 if it is no number, or none of 16 bits
	@:noCompletion private static function __parseNumber(digits:String, radix:Int):Int
	{
		if (digits == "") return -1;

		var result = 0;
		for (i in 0...digits.length)
		{
			var digit = "0123456789abcdef".indexOf(digits.charAt(i).toLowerCase());
			if (digit == -1 || digit >= radix) return -1;
			result = result * radix + digit;
			if (result > 0xFFFF) return -1;
		}
		return result;
	}

	@:noCompletion private static function __unterminatedElement():Error
	{
		return __error(1096, "XML parser failure: Unterminated element.");
	}

	// -1 at the end
	@:noCompletion private function __at(position:Int):Int
	{
		return position < __length ? StringTools.fastCodeAt(__source, position) : -1;
	}

	// AIR takes these words in small letters too
	@:noCompletion private function __lookingAt(text:String):Bool
	{
		return __source.substr(__position, text.length).toUpperCase() == text;
	}

	@:noCompletion private function __parse():Array<XMLNode>
	{
		var nodes:Array<XMLNode> = [];
		var parents:Array<XMLNode> = [];
		// AIR reads on after an end tag in the wrong place, and says what it finds last
		var error:Error = null;

		while (true)
		{
			// this takes the white space before a text too, but not that after it
			if (__document.ignoreWhite) __skipSpace();
			if (__position >= __length) break;

			var node:XMLNode = null;
			var isParent = false;

			if (__at(__position) != "<".code)
			{
				var end = __source.indexOf("<", __position);
				if (end == -1) end = __length;
				node = new XMLNode(XMLNodeType.TEXT_NODE, __decode(__source.substring(__position, end)));
				__position = end;
			}
			else if (__lookingAt("<?"))
			{
				__readInstruction();
			}
			else if (__lookingAt("<!--"))
			{
				__readUntil(4, "-->", 1094, "XML parser failure: Unterminated comment.");
			}
			else if (__lookingAt("<![CDATA["))
			{
				var section = __readUntil(9, "]]>", 1091, "XML parser failure: Unterminated CDATA section.");
				node = new XMLNode(XMLNodeType.TEXT_NODE, section.substring(9, section.length - 3));
			}
			// all that AIR looks at
			else if (__lookingAt("<!DOCTYP"))
			{
				__readDocType();
			}
			else if (__lookingAt("</"))
			{
				__position += 2;
				// an end tag may have attributes, and end with "/>"
				var name = __readTag().nodeName;
				if (parents.length == 0)
				{
					// AIR's number for this is that of another error
					error = __error(2070, "Security sandbox violation: caller  cannot access Stage owned by .");
				}
				else if (parents.pop().nodeName != name)
				{
					error = __unterminatedElement();
				}
			}
			else
			{
				__position++;
				node = __readTag();
				isParent = !__isEmptyTag;
				if (Reflect.hasField(node.attributes, "id"))
				{
					Reflect.setField(__document.idMap, Reflect.field(node.attributes, "id"), node);
				}
			}

			if (node != null)
			{
				if (parents.length == 0) nodes.push(node);
				else parents[parents.length - 1].appendChild(node);
				if (isParent) parents.push(node);
			}
		}

		if (parents.length != 0) error = __unterminatedElement();
		if (error != null) throw error;
		return nodes;
	}

	@:noCompletion private function __readDocType():Void
	{
		var start = __position;
		var depth = 0;
		do
		{
			var code = __at(__position++);
			if (code == -1) throw __error(1093, "XML parser failure: Unterminated DOCTYPE declaration.");
			if (code == "<".code) depth++;
			else if (code == ">".code) depth--;
		}
		while (depth != 0);
		// the last one counts
		__document.docTypeDecl = __source.substring(start, __position);
	}

	@:noCompletion private function __readInstruction():Void
	{
		if (__lookingAt("<?XML "))
		{
			var declaration = __readUntil(2, "?>", 1092, "XML parser failure: Unterminated XML declaration.");
			__document.xmlDecl = __document.xmlDecl == null ? declaration : __document.xmlDecl + declaration;
		}
		else
		{
			// AIR's number for this is that of another error
			__readUntil(2, "?>", 2071, "The Stage class does not implement this property or method.");
		}
	}

	// a name in a tag, which may have any character but those that end it
	@:noCompletion private function __readName(isAttribute:Bool):String
	{
		var start = __position;
		while (__position < __length)
		{
			var code = __at(__position);
			if (code == ">".code || __isSpace(code)) break;
			if (isAttribute ? code == "=".code : code == "/".code && __at(__position + 1) == ">".code) break;
			__position++;
		}
		if (__position == start) throw __malformed();
		return __decode(__source.substring(start, __position));
	}

	// from the name of the tag to its end
	@:noCompletion private function __readTag():XMLNode
	{
		var node = new XMLNode(XMLNodeType.ELEMENT_NODE, __readName(false));
		while (true)
		{
			__skipSpace();
			__isEmptyTag = __at(__position) == "/".code && __at(__position + 1) == ">".code;
			if (__isEmptyTag) __position++;
			if (__at(__position) == ">".code)
			{
				__position++;
				return node;
			}

			var name = __readName(true);
			__skipSpace();
			if (__at(__position++) != "=".code) throw __malformed();
			__skipSpace();
			var quote = __at(__position++);
			if (quote != "\"".code && quote != "'".code) throw __malformed();

			var start = __position;
			while (__at(__position) != quote)
			{
				if (__position >= __length || __at(__position) == "<".code)
				{
					throw __error(1095, "XML parser failure: Unterminated attribute.");
				}
				__position++;
			}
			// of two attributes with the same name the last one counts
			Reflect.setField(node.attributes, name, __decode(__source.substring(start, __position++)));
		}
	}

	// from here to the end of `mark`, which is `offset` characters away at least
	@:noCompletion private function __readUntil(offset:Int, mark:String, errorID:Int, message:String):String
	{
		var start = __position;
		var end = __source.indexOf(mark, start + offset);
		if (end == -1) throw __error(errorID, message);
		__position = end + mark.length;
		return __source.substring(start, __position);
	}

	@:noCompletion private function __skipSpace():Void
	{
		while (__isSpace(__at(__position)))
		{
			__position++;
		}
	}
}
#end

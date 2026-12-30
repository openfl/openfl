package openfl.text._internal;

#if !flash
import haxe.ds.StringMap;
import openfl.text.StyleSheet;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.Vector;

/**
	Reads the HTML of `TextField.htmlText`.

	A closing tag counts only if it closes the tag that was opened last, and an
	unknown tag is left out, but not what is in it, as in Flash. Flash ends the
	text at a tag that is malformed, such as one whose attribute has no quotes.
	Here, the text goes on after it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.StyleSheet)
@:access(openfl.text.TextFormat)
@SuppressWarnings("checkstyle:FieldDocComment")
class HTMLParser
{
	private static var __regexAttribute:EReg = ~/([^\s=<>"']+)\s*=\s*("([^"]*)"|'([^']*)')/;
	private static var __regexDecimalDigits:EReg = ~/^[0-9]+/;
	private static var __regexFloat:EReg = ~/^\s*([+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+))/;
	private static var __regexHexDigits:EReg = ~/^\s*([0-9a-fA-F]+)/;
	private static var __regexInt:EReg = ~/^\s*([+-]?[0-9]+)/;
	private static var __regexSeparator:EReg = ~/[,\s]+/g;
	private static var __regexSpaces:EReg = ~/[ \t\r\n]+/g;

	private var condenseWhite:Bool;
	private var defaultFormat:TextFormat;
	private var elements:Array<HTMLElement>;
	private var format:TextFormat;
	private var hidden:Bool;
	private var inBlock:Bool;
	private var isLineEnd:Bool;
	private var length:Int;
	private var lineEndFormat:TextFormat;
	private var multiline:Bool;
	private var ranges:Vector<TextFormatRange>;
	private var source:String;
	private var spaceBefore:Bool;
	private var styleSheet:StyleSheet;
	private var text:StringBuf;

	private function new(source:String, multiline:Bool, styleSheet:StyleSheet, textFormat:TextFormat, ranges:Vector<TextFormatRange>, condenseWhite:Bool)
	{
		this.source = source;
		this.multiline = multiline;
		this.styleSheet = styleSheet;
		this.ranges = ranges;
		this.condenseWhite = condenseWhite;

		defaultFormat = textFormat.clone();
		format = defaultFormat;
		lineEndFormat = defaultFormat;
		elements = [];
		hidden = false;
		inBlock = false;
		isLineEnd = false;
		length = 0;
		spaceBefore = true;
		text = new StringBuf();
	}

	/**
		Reads HTML, and returns its text.

		@param textFormatRanges Is filled with the runs of the text.
	**/
	public static function parse(value:String, multiline:Bool, styleSheet:StyleSheet, textFormat:TextFormat, textFormatRanges:Vector<TextFormatRange>,
			condenseWhite:Bool = false):String
	{
		textFormatRanges.splice(0, textFormatRanges.length);

		var parser = new HTMLParser(value, multiline, styleSheet, textFormat, textFormatRanges, condenseWhite);
		parser.read();

		if (textFormatRanges.length == 0)
		{
			textFormatRanges.push(new TextFormatRange(textFormat.clone(), 0, 0));
		}

		return parser.text.toString();
	}

	private function read():Void
	{
		var index = 0;

		while (index < source.length)
		{
			var tagIndex = source.indexOf("<", index);
			if (tagIndex == -1) tagIndex = source.length;

			if (tagIndex > index)
			{
				addText(source.substring(index, tagIndex));
			}

			index = tagIndex < source.length ? readTag(tagIndex) : tagIndex;
		}
	}

	// Reads the tag at an index, and returns the index after it
	private function readTag(tagIndex:Int):Int
	{
		var index = tagIndex + 1;

		if (source.substr(index, 3) == "!--") return getIndexAfter("-->", index + 3);
		if (source.substr(index, 8) == "![CDATA[") return getIndexAfter("]]>", index + 8);

		var char = getChar(index);
		if (char == "!".code || char == "?".code) return getIndexAfter(">", index);

		var isClosingTag = char == "/".code;
		if (isClosingTag) index++;

		var nameIndex = index;
		while (index < source.length && !isSpace(getChar(index)) && getChar(index) != ">".code && !isTagEnd(index)) index++;

		var tagName = source.substring(nameIndex, index).toLowerCase();
		var attributes = new StringMap<String>();
		var end = tagName == "" ? -1 : readAttributes(index, attributes);

		if (end == -1)
		{
			end = source.indexOf(">", tagIndex);
			var nextTagIndex = source.indexOf("<", tagIndex + 1);

			// This is no tag
			if (end == -1 || (nextTagIndex != -1 && nextTagIndex < end)) return tagIndex + 1;

			var rest = source.substring(index, end);

			while (__regexAttribute.match(rest))
			{
				var value = __regexAttribute.matched(3) != null ? __regexAttribute.matched(3) : __regexAttribute.matched(4);
				attributes.set(__regexAttribute.matched(1).toLowerCase(), decode(value));
				rest = __regexAttribute.matchedRight();
			}

			end++;
		}

		if (isClosingTag)
		{
			closeTag(tagName);
		}
		else
		{
			openTag(tagName, attributes);
		}

		return end;
	}

	// Reads the attributes of a tag, and returns the index after the tag, or -1 if it is malformed
	private function readAttributes(index:Int, attributes:StringMap<String>):Int
	{
		while (true)
		{
			index = skipSpaces(index);

			if (index >= source.length) return -1;
			if (getChar(index) == ">".code) return index + 1;
			if (isTagEnd(index)) return index + 2;

			var nameIndex = index;

			while (index < source.length && !isSpace(getChar(index)) && getChar(index) != "=".code && getChar(index) != ">".code)
			{
				index++;
			}

			var name = source.substring(nameIndex, index).toLowerCase();
			index = skipSpaces(index);
			if (name == "" || getChar(index) != "=".code) return -1;

			index = skipSpaces(index + 1);
			var quote = getChar(index);
			if (quote != "\"".code && quote != "'".code) return -1;

			var end = source.indexOf(quote == "'".code ? "'" : "\"", index + 1);
			if (end == -1) return -1;

			var value = source.substring(index + 1, end);
			if (value.indexOf("<") != -1) return -1;

			attributes.set(name, decode(value));
			index = end + 1;
		}

		return -1;
	}

	private function openTag(tagName:String, attributes:StringMap<String>):Void
	{
		switch (tagName)
		{
			case "br":
				if (multiline) addLineEnd(format);
				return;

			case "sbr":
				addLineEnd(format);
				return;

			case "tab":
				add("\t", format);
				return;

			case "li":
				if (multiline && length > 0 && !isLineEnd) addLineEnd(format);

			default:
		}

		var element = new HTMLElement(tagName, format.clone());
		var isKnown = switch (tagName)
		{
			case "a", "b", "em", "font", "i", "li", "p", "span", "textformat", "u": true;
			default: false;
		}

		if (styleSheet != null)
		{
			var display = styleSheet.__getDisplay(tagName);

			if (styleSheet.__applyStyle(tagName, element.format))
			{
				element.isStyled = true;
				element.isBlock = !isKnown && display != "inline";
			}

			// TODO: support hover, visited, active (requires partnership with renderer)
			if (tagName == "a" && styleSheet.__applyStyle("a:link", element.format))
			{
				element.isStyled = true;
			}

			var className = attributes.get("class");

			if (className != null)
			{
				for (styleName in ["." + className, tagName + "." + className])
				{
					if (styleSheet.__applyStyle(styleName, element.format))
					{
						element.isStyled = true;

						var classDisplay = styleSheet.__getDisplay(styleName);
						if (classDisplay != null) display = classDisplay;
					}
				}
			}

			hidden = hidden || display == "none";
		}

		if (!isKnown && !element.isStyled) return;

		applyAttributes(tagName, attributes, element.format);

		if (tagName == "p" || element.isBlock) inBlock = true;

		element.isHidden = hidden;
		elements.push(element);
		format = element.format;
	}

	private function applyAttributes(tagName:String, attributes:StringMap<String>, format:TextFormat):Void
	{
		inline function applyInt(name:String, apply:Int->Void):Void
		{
			if (attributes.exists(name)) apply(getInt(attributes.get(name), 0));
		}

		switch (tagName)
		{
			case "a":
				format.url = attributes.exists("href") ? attributes.get("href") : "";
				if (attributes.exists("target")) format.target = attributes.get("target");

			case "b":
				format.bold = true;

			case "em", "i":
				format.italic = true;

			case "u":
				format.underline = true;

			case "li":
				format.bullet = true;

			case "p":
				if (attributes.exists("align"))
				{
					switch (attributes.get("align").toLowerCase())
					{
						case "left": format.align = LEFT;
						case "right": format.align = RIGHT;
						case "center": format.align = CENTER;
						case "justify": format.align = JUSTIFY;
						default:
					}
				}

			case "font":
				if (attributes.exists("face")) format.font = attributes.get("face");

				var size = attributes.get("size");

				if (size != null && __regexInt.match(size))
				{
					var value = Std.parseInt(__regexInt.matched(1));
					var isRelative = StringTools.startsWith(size, "+") || StringTools.startsWith(size, "-");
					if (isRelative) value += format.size;
					format.size = value < 1 ? 1 : value;
				}

				var color = attributes.get("color");

				if (color != null && StringTools.startsWith(color, "#"))
				{
					// The last 24 bits of the number that the color begins with
					var digits = __regexHexDigits.match(color.substr(1)) ? __regexHexDigits.matched(1) : "0";
					if (digits.length > 6) digits = digits.substr(digits.length - 6);
					format.color = Std.parseInt("0x" + digits);
				}

				var letterSpacing = attributes.get("letterspacing");

				if (letterSpacing != null)
				{
					format.letterSpacing = __regexFloat.match(letterSpacing) ? Std.parseFloat(__regexFloat.matched(1)) : 0;
				}

				var kerning = attributes.get("kerning");

				if (kerning != null)
				{
					format.kerning = kerning.toLowerCase() == "true" || getInt(kerning, 0) != 0;
				}

			case "textformat":
				applyInt("blockindent", function(value) format.blockIndent = value);
				applyInt("indent", function(value) format.indent = value);
				applyInt("leading", function(value) format.leading = value);
				applyInt("leftmargin", function(value) format.leftMargin = value);
				applyInt("rightmargin", function(value) format.rightMargin = value);

				var tabStops = attributes.get("tabstops");

				if (tabStops != null)
				{
					format.tabStops = [];

					for (stop in __regexSeparator.split(StringTools.trim(tabStops)))
					{
						if (stop != "") format.tabStops.push(Std.int(Math.abs(getInt(stop, 0))));
					}
				}
		}
	}

	private function closeTag(tagName:String):Void
	{
		var element = elements.length > 0 ? elements[elements.length - 1] : null;

		if (element == null || element.name != tagName)
		{
			// The end of a paragraph ends the formats of the tags that are still open in it
			if (tagName == "p" && inBlock)
			{
				format = getParagraphFormat(defaultFormat, format);
				endBlock(getParagraphFormat(lineEndFormat, format), multiline);
			}

			return;
		}

		elements.pop();

		var parent = elements.length > 0 ? elements[elements.length - 1] : null;
		format = parent != null ? parent.format : defaultFormat;
		hidden = parent != null && parent.isHidden;

		switch (tagName)
		{
			case "p":
				endBlock(element.isStyled ? element.format : getParagraphFormat(lineEndFormat, element.format), multiline);

			case "li":
				if (multiline) addLineEnd(element.format);

			case "font", "span":
				lineEndFormat = element.format;

			case "a", "b", "em", "i", "textformat", "u":

			default:
				lineEndFormat = element.format;
				if (element.isBlock) endBlock(element.format, true);
		}
	}

	// A block that ends right after another one in it adds no other line end
	private function endBlock(format:TextFormat, endsLine:Bool):Void
	{
		if (endsLine && inBlock) addLineEnd(format);
		inBlock = false;
	}

	private function addLineEnd(format:TextFormat):Void
	{
		add("\n", format);
		spaceBefore = true;
	}

	private function addText(value:String):Void
	{
		if (condenseWhite)
		{
			value = __regexSpaces.replace(value, " ");
			if (spaceBefore && StringTools.startsWith(value, " ")) value = value.substr(1);
			if (value == "") return;
			spaceBefore = StringTools.endsWith(value, " ");
		}

		add(decode(value), format);
	}

	private function add(value:String, format:TextFormat):Void
	{
		if (hidden || value == "") return;

		text.add(value);
		isLineEnd = StringTools.endsWith(value, "\n") || StringTools.endsWith(value, "\r");

		var characters:UTF8String = value;
		var last = ranges.length > 0 ? ranges[ranges.length - 1] : null;

		if (last != null && last.format.__equals(format))
		{
			last.end += characters.length;
		}
		else
		{
			ranges.push(new TextFormatRange(format.clone(), length, length + characters.length));
		}

		length += characters.length;
	}

	// The format of a line end, which has the look of the first format and the lines of the second one
	private static function getParagraphFormat(characters:TextFormat, paragraph:TextFormat):TextFormat
	{
		var format = characters.clone();
		format.align = paragraph.align;
		format.blockIndent = paragraph.blockIndent;
		format.bullet = paragraph.bullet;
		format.indent = paragraph.indent;
		format.leading = paragraph.leading;
		format.leftMargin = paragraph.leftMargin;
		format.rightMargin = paragraph.rightMargin;
		format.tabStops = paragraph.tabStops;
		return format;
	}

	private function getChar(index:Int):Int
	{
		return index < source.length ? StringTools.fastCodeAt(source, index) : -1;
	}

	private function getIndexAfter(value:String, index:Int):Int
	{
		var end = source.indexOf(value, index);
		return end == -1 ? source.length : end + value.length;
	}

	private function isTagEnd(index:Int):Bool
	{
		return getChar(index) == "/".code && getChar(index + 1) == ">".code;
	}

	private function skipSpaces(index:Int):Int
	{
		while (isSpace(getChar(index))) index++;
		return index;
	}

	private static function isSpace(char:Int):Bool
	{
		return char == " ".code || char == "\t".code || char == "\n".code || char == "\r".code;
	}

	private static function getInt(value:String, defaultValue:Int):Int
	{
		return __regexInt.match(value) ? Std.parseInt(__regexInt.matched(1)) : defaultValue;
	}

	private static function decode(value:String):String
	{
		if (value.indexOf("&") == -1) return value;

		var result = new StringBuf();
		var index = 0;

		while (true)
		{
			var entityIndex = value.indexOf("&", index);
			var end = entityIndex == -1 ? -1 : value.indexOf(";", entityIndex);

			if (end == -1) break;

			var char = getEntity(value.substring(entityIndex + 1, end));

			if (char == null)
			{
				end = entityIndex;
				result.add(value.substring(index, entityIndex + 1));
			}
			else
			{
				result.add(value.substring(index, entityIndex));
				result.add(char);
			}

			index = end + 1;
		}

		result.add(value.substr(index));
		return result.toString();
	}

	private static function getEntity(name:String):String
	{
		if (StringTools.startsWith(name, "#"))
		{
			var code = 0;

			if (StringTools.startsWith(name, "#x"))
			{
				if (__regexHexDigits.match(name.substr(2))) code = Std.parseInt("0x" + __regexHexDigits.matched(1));
			}
			else if (__regexDecimalDigits.match(name.substr(1)))
			{
				code = Std.parseInt(__regexDecimalDigits.matched(0));
			}

			return code > 0 && code <= 0x10FFFF ? fromCharCode(code) : null;
		}

		return switch (name.toLowerCase())
		{
			case "amp": "&";
			case "apos": "'";
			case "gt": ">";
			case "lt": "<";
			case "nbsp": fromCharCode(0xA0);
			case "quot": "\"";
			default: null;
		}
	}

	private static function fromCharCode(code:Int):String
	{
		#if (neko || (cpp && haxe_ver < 4.0))
		// Strings are UTF-8
		if (code < 0x80) return String.fromCharCode(code);

		var result = new StringBuf();

		if (code < 0x800)
		{
			result.addChar(0xC0 | (code >> 6));
		}
		else
		{
			if (code < 0x10000)
			{
				result.addChar(0xE0 | (code >> 12));
			}
			else
			{
				result.addChar(0xF0 | (code >> 18));
				result.addChar(0x80 | ((code >> 12) & 0x3F));
			}

			result.addChar(0x80 | ((code >> 6) & 0x3F));
		}

		result.addChar(0x80 | (code & 0x3F));
		return result.toString();
		#else
		return String.fromCharCode(code);
		#end
	}
}

private class HTMLElement
{
	public var format:TextFormat;
	public var isBlock:Bool = false;
	public var isHidden:Bool = false;
	public var isStyled:Bool = false;
	public var name:String;

	public function new(name:String, format:TextFormat)
	{
		this.name = name;
		this.format = format;
	}
}
#end

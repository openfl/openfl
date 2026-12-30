package openfl.text._internal;

#if !flash
import openfl.text.TextFormat;
import openfl.Vector;

/**
	Writes the HTML that `TextField.htmlText` returns, as Flash does: a `p` or
	`li` element for each paragraph, and `font`, `a`, `b`, `i` and `u` elements
	for the runs in it.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class HTMLWriter
{
	public static function stringify(text:UTF8String, ranges:Vector<TextFormatRange>):String
	{
		var result = new StringBuf();
		var index = 0;
		var rangeIndex = 0;

		while (index < text.length)
		{
			var end = getLineEnd(text, index);
			var next = end;

			if (next < text.length)
			{
				next += text.charAt(end) == "\r" && text.charAt(end + 1) == "\n" ? 2 : 1;
			}

			while (rangeIndex < ranges.length - 1 && ranges[rangeIndex].end <= index) rangeIndex++;

			addParagraph(result, text, ranges, rangeIndex, index, end, next);
			index = next;
		}

		return result.toString();
	}

	private static function addParagraph(result:StringBuf, text:UTF8String, ranges:Vector<TextFormatRange>, rangeIndex:Int, start:Int, end:Int, next:Int):Void
	{
		var paragraph = ranges[rangeIndex].format;
		var attributes = getParagraphAttributes(paragraph);
		var fonts = [paragraph];

		if (attributes != "") result.add("<TEXTFORMAT" + attributes + ">");
		result.add(paragraph.bullet == true ? "<LI>" : '<P ALIGN="' + (paragraph.align == null ? "left" : (paragraph.align : String)).toUpperCase() + '">');
		result.add("<FONT" + getFontAttributes(paragraph, null) + ">");

		while (rangeIndex < ranges.length && ranges[rangeIndex].start < next)
		{
			var range = ranges[rangeIndex];
			var format = range.format;
			var runStart = range.start > start ? range.start : start;
			var runEnd = range.end < end ? range.end : end;

			var font = fonts[fonts.length - 1];
			var changes = getFontAttributes(format, font);

			if (changes != "")
			{
				// A font that is still open is used again only for a run that looks as its first one
				var openIndex = fonts.length - 1;
				while (openIndex >= 0 && !looksLike(fonts[openIndex], format)) openIndex--;

				if (openIndex == -1)
				{
					result.add("<FONT" + changes + ">");
					fonts.push(format);
				}
				else
				{
					while (fonts.length - 1 > openIndex)
					{
						result.add("</FONT>");
						fonts.pop();
					}
				}
			}

			// Runs that differ only in what is not written here are written as one
			while (rangeIndex + 1 < ranges.length && ranges[rangeIndex + 1].start < next && looksLike(ranges[rangeIndex + 1].format, format))
			{
				rangeIndex++;
				runEnd = ranges[rangeIndex].end < end ? ranges[rangeIndex].end : end;
			}

			var hasLink = format.url != null && format.url != "";

			if (hasLink) result.add('<A HREF="' + format.url + '" TARGET="' + (format.target == null ? "" : format.target) + '">');
			if (format.bold == true) result.add("<B>");
			if (format.italic == true) result.add("<I>");
			if (format.underline == true) result.add("<U>");

			if (runEnd > runStart) result.add(escape(text.substring(runStart, runEnd)));

			if (format.underline == true) result.add("</U>");
			if (format.italic == true) result.add("</I>");
			if (format.bold == true) result.add("</B>");
			if (hasLink) result.add("</A>");

			rangeIndex++;
		}

		for (font in fonts) result.add("</FONT>");
		result.add(paragraph.bullet == true ? "</LI>" : "</P>");
		if (attributes != "") result.add("</TEXTFORMAT>");
	}

	private static function escape(value:String):String
	{
		return value.split("&").join("&amp;").split("<").join("&lt;").split(">").join("&gt;").split('"').join("&quot;").split("'").join("&apos;");
	}

	private static function getLineEnd(text:UTF8String, index:Int):Int
	{
		while (index < text.length)
		{
			var char = text.charCodeAt(index);
			if (char == "\n".code || char == "\r".code) break;
			index++;
		}

		return index;
	}

	// The attributes that differ from those of another format, or all of them
	private static function getFontAttributes(format:TextFormat, other:TextFormat):String
	{
		var result = "";

		if (other == null || format.font != other.font) result += ' FACE="' + format.font + '"';
		if (other == null || format.size != other.size) result += ' SIZE="' + format.size + '"';
		if (other == null || format.color != other.color) result += ' COLOR="#' + StringTools.hex(format.color & 0xFFFFFF, 6) + '"';
		if (other == null || format.letterSpacing != other.letterSpacing)
		{
			result += ' LETTERSPACING="' + (format.letterSpacing == null ? 0 : format.letterSpacing) + '"';
		}
		if (other == null || (format.kerning == true) != (other.kerning == true)) result += ' KERNING="' + (format.kerning == true ? "1" : "0") + '"';

		return result;
	}

	private static function getParagraphAttributes(format:TextFormat):String
	{
		var result = "";

		inline function add(name:String, value:Null<Int>):Void
		{
			if (value != null && value != 0) result += " " + name + '="' + value + '"';
		}

		add("LEFTMARGIN", format.leftMargin);
		add("RIGHTMARGIN", format.rightMargin);
		add("INDENT", format.indent);
		add("LEADING", format.leading);
		add("BLOCKINDENT", format.blockIndent);

		if (format.tabStops != null && format.tabStops.length > 0) result += ' TABSTOPS="' + format.tabStops.join(",") + '"';

		return result;
	}

	private static function looksLike(format:TextFormat, other:TextFormat):Bool
	{
		return format == other
			|| (getFontAttributes(format, other) == "" && format.bold == other.bold && format.italic == other.italic && format.underline == other.underline
				&& (format.url == other.url || isLinkless(format) && isLinkless(other)) && format.target == other.target);
	}

	private static function isLinkless(format:TextFormat):Bool
	{
		return format.url == null || format.url == "";
	}
}
#end

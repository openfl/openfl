package openfl.text._internal;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.text.TextRun;

/**
	Reads and writes the XML of `TextField.getXMLText()` and
	`TextField.insertXMLText()`: a `flashrichtext` element with a `textformat`
	element for each run of text, whose characters are between parentheses, so
	that spaces at the ends are kept.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class RichText
{
	private static inline var VERSION:String = "1";

	/**
		Reads the runs, whose formats have `null` for what the XML does not set.
	**/
	public static function parse(value:String):Array<RichTextRun>
	{
		var root:Xml = null;

		try
		{
			root = Xml.parse(value).firstElement();
		}
		catch (e:Dynamic) {}

		#if (haxe_ver < 4.0)
		// Haxe 3 takes a text that ends before its elements do
		if (root != null && root.firstChild() != null && value.indexOf("</" + root.nodeName) == -1) root = null;
		#end

		// Any name will do for Flash
		if (root == null || root.get("version") != VERSION)
		{
			throw new Error("Error #2138: Rich text XML could not be parsed.", 2138);
		}

		var runs = [];
		addRuns(root, runs);
		return runs;
	}

	/**
		Writes runs of the text, whose lines end with a line feed each.
	**/
	public static function stringify(runs:Array<TextRun>, text:String):String
	{
		if (runs.length == 0) return '<flashrichtext version="$VERSION"/>';

		var result = '<flashrichtext version="$VERSION">\n';

		for (run in runs)
		{
			result += "  <textformat" + getAttributes(run.textFormat) + ">(" + escape(text.substring(run.beginIndex, run.endIndex)).split(">").join("&gt;") + ")</textformat>\n";
		}

		return result + "</flashrichtext>";
	}

	private static function addRuns(parent:Xml, runs:Array<RichTextRun>):Void
	{
		for (element in parent.elements())
		{
			if (element.nodeName == "textformat")
			{
				runs.push({text: getText(element), format: getFormat(element)});
			}
			else
			{
				addRuns(element, runs);
			}
		}
	}

	private static function escape(value:String):String
	{
		return value.split("&").join("&amp;").split("<").join("&lt;");
	}

	private static function escapeAttribute(value:String):String
	{
		return escape(value).split('"').join("&quot;").split("\n").join("&#xA;").split("\r").join("&#xD;").split("\t").join("&#x9;");
	}

	private static function getAttributes(format:TextFormat):String
	{
		var result = "";

		inline function add(name:String, value:Dynamic):Void
		{
			result += " " + name + '="' + (value == null ? "" : escapeAttribute(Std.string(value))) + '"';
		}

		// bullet and tabStops are not among them in Flash either
		add("font", format.font);
		add("size", format.size);
		add("color", format.color & 0xFFFFFF);
		add("bold", format.bold);
		add("italic", format.italic);
		add("underline", format.underline);
		add("url", format.url);
		add("target", format.target);
		add("align", (format.align : String));
		add("leftMargin", format.leftMargin);
		add("rightMargin", format.rightMargin);
		add("indent", format.indent);
		add("leading", format.leading);
		add("blockIndent", format.blockIndent);
		add("kerning", format.kerning);
		add("letterSpacing", format.letterSpacing);
		add("display", (format.display : String));

		return result;
	}

	private static function getFormat(element:Xml):TextFormat
	{
		var format = new TextFormat();

		if (element.get("font") != "") format.font = element.get("font");
		format.url = element.get("url");
		format.target = element.get("target");

		if (element.exists("size"))
		{
			var size = getNumber(element, "size");
			format.size = size < 1 ? 1 : Math.round(size);
		}

		// A color that is not a number is black, as in Flash
		if (element.exists("color")) format.color = getInt(element, "color") & 0xFFFFFF;

		format.bold = getBool(element, "bold");
		format.italic = getBool(element, "italic");
		format.underline = getBool(element, "underline");
		// Flash reads any text as true here, "false" as well, which getXMLText() writes
		format.kerning = getBool(element, "kerning");
		format.bullet = getBool(element, "bullet");

		if (element.exists("align"))
		{
			var name = element.get("align");
			var align:TextFormatAlign = name;

			// The type is a string on some targets, where any text would do
			if (align == null || ["center", "end", "justify", "left", "right", "start"].indexOf(name) == -1)
			{
				throw new ArgumentError("Error #2008: Parameter align must be one of the accepted values.", 2008);
			}

			format.align = align;
		}

		if (element.exists("leftMargin")) format.leftMargin = getInt(element, "leftMargin");
		if (element.exists("rightMargin")) format.rightMargin = getInt(element, "rightMargin");
		if (element.exists("indent")) format.indent = getInt(element, "indent");
		if (element.exists("leading")) format.leading = getInt(element, "leading");
		if (element.exists("blockIndent")) format.blockIndent = getInt(element, "blockIndent");
		if (element.exists("letterSpacing")) format.letterSpacing = getNumber(element, "letterSpacing");

		return format;
	}

	private static function getBool(element:Xml, name:String):Null<Bool>
	{
		return element.exists(name) ? element.get(name) == "true" : null;
	}

	private static function getInt(element:Xml, name:String):Int
	{
		return Std.int(getNumber(element, name));
	}

	private static function getNumber(element:Xml, name:String):Float
	{
		var value = StringTools.trim(element.get(name));
		var number:Null<Float> = ~/^0x[0-9a-f]+$/i.match(value) ? Std.parseInt(value) : Std.parseFloat(value);
		return number == null || Math.isNaN(number) ? 0 : number;
	}

	private static function getNodeText(node:Xml):String
	{
		var result = "";

		for (child in node)
		{
			switch (child.nodeType)
			{
				case Element: result += getNodeText(child);
				case PCData, CData: result += child.nodeValue;
				default:
			}
		}

		return result;
	}

	private static function getText(element:Xml):String
	{
		var text = StringTools.trim(getNodeText(element).split("\r").join(""));
		return StringTools.startsWith(text, "(") || StringTools.endsWith(text, ")") ? text.substring(1, text.length - 1) : text;
	}
}

private typedef RichTextRun =
{
	var text:String;
	var format:TextFormat;
}
#end

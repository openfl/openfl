package;

import openfl.text.StyleSheet;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.utils.Object;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class StyleSheetTest extends Test
{
	private function getFields(object:Object):String
	{
		var fields = [for (field in Reflect.fields(object)) field + "=" + Reflect.field(object, field)];
		fields.sort(Reflect.compare);
		return fields.join(";");
	}

	private function getNames(styleSheet:StyleSheet):String
	{
		// Flash has them in no order
		var names = styleSheet.styleNames.copy();
		names.sort(Reflect.compare);
		return names.join(" ");
	}

	private function parse(css:String):StyleSheet
	{
		var styleSheet = new StyleSheet();
		styleSheet.parseCSS(css);
		return styleSheet;
	}

	private function transform(name:String, value:Dynamic):TextFormat
	{
		var style = new Object();
		Reflect.setField(style, name, value);
		return new StyleSheet().transform(style);
	}

	public function test_parseCSS()
	{
		var styleSheet = parse("p { color: #ff0000; font-size:12px;font-family: Arial, Helvetica; margin-right:3; }\n.Big{x-y-zz:1}");
		Assert.equals(".big p", getNames(styleSheet));
		Assert.equals("color=#ff0000;fontFamily=Arial, Helvetica;fontSize=12px;marginRight=3", getFields(styleSheet.getStyle("p")));
		Assert.equals("xYZz=1", getFields(styleSheet.getStyle(".BIG")));
	}

	public function test_parseCSS_selectors()
	{
		var styleSheet = parse("p, .x , a:link{a:1}");
		Assert.equals(".x a:link p", getNames(styleSheet));
		Assert.equals("a=1", getFields(styleSheet.getStyle(".x")));
		Assert.equals("a=1", getFields(styleSheet.getStyle("a:link")));
	}

	public function test_parseCSS_values()
	{
		Assert.equals("a=b:c;u=http://x/y", getFields(parse("p{u:http://x/y;a:b:c}").getStyle("p")));
		Assert.equals("fontFamily=\"Times New Roman\"", getFields(parse("p{font-family:\"Times New Roman\"}").getStyle("p")));
		Assert.equals("a=2", getFields(parse("p{a:1;a:2}").getStyle("p")));
		Assert.equals("", getFields(parse("p{}").getStyle("p")));
	}

	public function test_parseCSS_nothing()
	{
		Assert.equals(0, parse("").styleNames.length);
		Assert.equals(0, parse(null).styleNames.length);
		Assert.equals(0, parse("p{color:#ff0000").styleNames.length);
	}

	#if !flash
	public function test_parseCSS_extensions()
	{
		// Flash reads nothing of a style sheet with one of these
		var styleSheet = parse("/* a{} */ @import url(x); @media print { p { a:1 } b { a:1 } } i { /* b:1; */ c:2; d }");
		Assert.equals("i", getNames(styleSheet));
		Assert.equals("c=2", getFields(styleSheet.getStyle("i")));

		// A style that there is keeps what it had, as the documentation says, but not in Flash
		styleSheet.parseCSS("i{e:3}");
		Assert.equals("c=2;e=3", getFields(styleSheet.getStyle("i")));
	}
	#end

	public function test_getStyle()
	{
		var styleSheet = parse("p{a:1}");
		var style = styleSheet.getStyle("p");
		Reflect.setField(style, "a", "2");
		Assert.equals("a=1", getFields(styleSheet.getStyle("p")));

		Assert.notNull(styleSheet.getStyle("missing"));
		Assert.equals("", getFields(styleSheet.getStyle("missing")));
		Assert.equals("p", getNames(styleSheet));
	}

	public function test_setStyle()
	{
		var styleSheet = parse("p{a:1}");
		var style = new Object();
		Reflect.setField(style, "b", 2);
		styleSheet.setStyle("P", style);
		styleSheet.setStyle("New", style);
		Reflect.setField(style, "b", 3);
		Assert.equals("new p", getNames(styleSheet));
		Assert.equals("b=2", getFields(styleSheet.getStyle("p")));

		styleSheet.setStyle("p", null);
		styleSheet.setStyle("q", null);
		Assert.equals("new p q", getNames(styleSheet));
		Assert.equals("", getFields(styleSheet.getStyle("p")));
	}

	public function test_clear()
	{
		var styleSheet = parse("p{a:1}");
		styleSheet.clear();
		Assert.equals(0, styleSheet.styleNames.length);
		Assert.equals("", getFields(styleSheet.getStyle("p")));
	}

	public function test_transform()
	{
		Assert.isNull(new StyleSheet().transform(null));

		var format = new StyleSheet().transform(new Object());
		Assert.isNull(format.color);
		Assert.isNull(format.font);
		Assert.isNull(format.align);
		Assert.isNull(format.indent);
		Assert.isFalse(format.kerning);
	}

	public function test_transform_color()
	{
		Assert.equals(0xFF0000, transform("color", "#ff0000").color);
		Assert.equals(0xF00, transform("color", "#f00").color);
		Assert.isNull(transform("color", "").color);

		for (color in ["red", "blue", "#ff0000zz", "#1234567890", "0xff", "#", "#-5"])
		{
			Assert.equals(0, transform("color", color).color, color);
		}
	}

	public function test_transform_fontFamily()
	{
		Assert.equals("Arial", transform("fontFamily", "Arial").font);
		Assert.equals("Arial,Helvetica", transform("fontFamily", "Arial, Helvetica").font);
		Assert.equals("_typewriter", transform("fontFamily", "Mono").font);
		Assert.equals("_serif,Arial", transform("fontFamily", "serif,Arial").font);
		Assert.equals("_sans", transform("fontFamily", "sans-serif").font);
		Assert.equals("Times New Roman", transform("fontFamily", "\"Times New Roman\"").font);
	}

	public function test_transform_fontSize()
	{
		Assert.equals(12, transform("fontSize", "12").size);
		Assert.equals(12, transform("fontSize", "12.7pt").size);
		Assert.equals(12, transform("fontSize", 12).size);
		Assert.equals(5, transform("fontSize", "+5").size);
		Assert.isNull(transform("fontSize", "-3").size);
		Assert.isNull(transform("fontSize", "0").size);
		Assert.isNull(transform("fontSize", "x").size);
	}

	public function test_transform_words()
	{
		Assert.isTrue(transform("fontStyle", "italic").italic);
		Assert.isFalse(transform("fontStyle", "normal").italic);
		Assert.isNull(transform("fontStyle", "oblique").italic);
		Assert.isTrue(transform("fontWeight", "bold").bold);
		Assert.isFalse(transform("fontWeight", "normal").bold);
		Assert.isNull(transform("fontWeight", "700").bold);
		Assert.isTrue(transform("textDecoration", "underline").underline);
		Assert.isFalse(transform("textDecoration", "none").underline);
		Assert.equals(TextFormatAlign.JUSTIFY, transform("textAlign", "justify").align);
		Assert.isTrue(transform("kerning", "true").kerning);
		Assert.isTrue(transform("kerning", "1").kerning);
		Assert.isFalse(transform("kerning", "0").kerning);
		Assert.isFalse(transform("kerning", "x").kerning);
	}

	public function test_transform_numbers()
	{
		Assert.equals(-3, transform("leading", "-3px").leading);
		Assert.equals(-1.5, transform("letterSpacing", "-1.5px").letterSpacing);
		Assert.equals(0.5, transform("letterSpacing", ".5").letterSpacing);
		Assert.equals(3, transform("marginLeft", "3.6px").leftMargin);
		Assert.equals(-4, transform("marginRight", "-4").rightMargin);
		Assert.equals(-5, transform("textIndent", "-5px").indent);
		Assert.isNull(transform("textIndent", "-5px").blockIndent);
	}

	#if (!flash || haxe4)
	// AIR refuses the class that Haxe 3 makes for this: the argument of its transform() has another type than Flash's
	public function test_transform_isOverridden()
	{
		var styleSheet = new CustomStyleSheet();
		styleSheet.parseCSS("p{size:20}");
		var textField = new TextField();
		textField.styleSheet = styleSheet;
		textField.htmlText = "<p>a</p>";
		Assert.equals(20, textField.getTextFormat().size);
	}
	#end
}

#if (!flash || haxe4)
private class CustomStyleSheet extends StyleSheet
{
	public function new()
	{
		super();
	}

	public override function transform(formatObject:Object):TextFormat
	{
		var format = super.transform(formatObject);
		if (format != null) format.size = Std.parseInt(Reflect.field(formatObject, "size"));
		return format;
	}
}
#end

package openfl.text;

#if !flash
import openfl.events.EventDispatcher;
import openfl.utils.Object;

/**
	The StyleSheet class lets you create a StyleSheet object that contains text formatting rules
	for font size, color, and other styles. You can then apply styles defined by a style sheet to
	a TextField object that contains HTML- or XML-formatted text. The text in the TextField object
	is automatically formatted according to the tag styles defined by the StyleSheet object. You
	can use text styles to define new formatting tags, redefine built-in HTML tags, or create style
	classes that you can apply to certain HTML tags.

	To apply styles to a TextField object, assign the StyleSheet object to a TextField object's
	`styleSheet` property.

	*Note:* A text field with a style sheet is not editable. In other words, a text field with the
	type property set to TextFieldType.INPUT applies the StyleSheet to the default text for the text
	field, but the content will no longer be editable by the user. Consider using the TextFormat
	class to assign styles to input text fields.

	Flash Player supports a subset of properties in the original CSS1 specification
	([https://www.w3.org/TR/REC-CSS1](www.w3.org/TR/REC-CSS1)). The following table shows the
	supported Cascading Style Sheet (CSS) properties and values, as well as their corresponding
	Haxe property names. (Each Haxe property name is derived from the corresponding
	CSS property name; if the name contains a hyphen, the hyphen is omitted and the subsequent
	character is capitalized.)

	| CSS property | Haxe property | Usage and supported values |
	| --- | --- | --- |
	| `color` | `color` | Only hexadecimal color values are supported. Named colors (such as blue) are not supported. Colors are written in the following format: `#FF0000`. |
	| `display` | `display` | Supported values are `inline`, `block`, and `none`. |
	| `font-family` | `fontFamily` | A comma-separated list of fonts to use, in descending order of desirability. Any font family name can be used. If you specify a generic font name, it is converted to an appropriate device font. The following font conversions are available: `mono` is converted to `_typewriter`, `sans-serif` is converted to `_sans`, and `serif` is converted to `_serif`. |
	| `font-size` | `fontSize` | Only the numeric part of the value is used. Units (px, pt) are not parsed; pixels and points are equivalent. |
	| `font-style` | `fontStyle` | Recognized values are `normal` and `italic`. |
	| `font-weight` | `fontWeight` | Recognized values are `normal` and `bold`. |
	| `kerning` | `kerning` | Recognized values are `true` and `false`. Kerning is supported for embedded fonts only. Certain fonts, such as Courier New, do not support kerning. The kerning property is only supported in SWF files created in Windows, not in SWF files created on the Macintosh. However, these SWF files can be played in non-Windows versions of Flash Player and the kerning still applies. |
	| `leading` | `leading` | The amount of space that is uniformly distributed between lines. The value specifies the number of pixels that are added after each line. A negative value condenses the space between lines. Only the numeric part of the value is used. Units (px, pt) are not parsed; pixels and points are equivalent. |
	| `letter-spacing` | `letterSpacing` | The amount of space that is uniformly distributed between characters. The value specifies the number of pixels that are added after each character. A negative value condenses the space between characters. Only the numeric part of the value is used. Units (px, pt) are not parsed; pixels and points are equivalent. |
	| `margin-left` | `marginLeft` | Only the numeric part of the value is used. Units (px, pt) are not parsed; pixels and points are equivalent. |
	| `text-align` | `textAlign` | Recognized values are `left`, `center`, `right`, and `justify`. |
	| `text-decoration` | `textDecoration` | Recognized values are `none` and `underline`. |
	| `text-indent` | `textIndent` | Only the numeric part of the value is used. Units (px, pt) are not parsed; pixels and points are equivalent. |

	@see [Formatting text](https://books.openfl.org/openfl-developers-guide/using-the-textfield-class/formatting-text.html)
	@see `openfl.text.TextField`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.TextFormat)
class StyleSheet extends EventDispatcher /*implements Dynamic*/
{
	/**
		An array that contains the names (as strings) of all of the styles registered in this style sheet.
	**/
	public var styleNames(get, never):Array<String>;

	@:noCompletion private static var __regexColor:EReg = ~/^#?([0-9A-Fa-f]{1,6})$/;
	@:noCompletion private static var __regexComment:EReg = ~/\/\*[\s\S]*?\*\//g;
	@:noCompletion private static var __regexNumber:EReg = ~/^\s*([+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+))/;

	@:noCompletion private var __styleNames:Array<String>;
	@:noCompletion private var __styles:Map<String, Object>;

	/**
		Creates a new StyleSheet object.
	**/
	public function new()
	{
		super();
		clear();
	}

	/**
		Removes all styles from the style sheet object.
	**/
	public function clear():Void
	{
		__styleNames = [];
		__styles = new Map();
	}

	/**
		Returns a copy of the style object associated with the style named `styleName`.
		If there is no style object associated with `styleName`, an object with no
		properties is returned.

		@param styleName A string that specifies the name of the style to retrieve.
		@return An object.
	**/
	public function getStyle(styleName:String):Object
	{
		return __copy(__styles.get(styleName.toLowerCase()));
	}

	/**
		Parses the CSS in `CSSText` and loads the style sheet with it. If a style
		in `CSSText` is already in `styleSheet`, the properties in `styleSheet` are
		retained, and only the ones in `CSSText` are added or changed in `styleSheet`.

		To extend the native CSS parsing capability, you can override this method
		by creating a subclass of the StyleSheet class.

		@param CSSText The CSS text to parse (a string).
	**/
	public function parseCSS(CSSText:String):Void
	{
		if (CSSText == null) return;

		var source = __regexComment.replace(CSSText, "");
		var index = 0;

		while (true)
		{
			var bodyIndex = source.indexOf("{", index);
			var end = bodyIndex == -1 ? -1 : source.indexOf("}", bodyIndex);

			if (end == -1) break;

			var selectors = source.substring(index, bodyIndex);

			// A rule without a body, such as @import, ends with a semicolon
			selectors = StringTools.trim(selectors.substr(selectors.lastIndexOf(";") + 1));

			if (StringTools.startsWith(selectors, "@"))
			{
				// There are rules in this one, which are not for a text field
				index = __getBlockEnd(source, bodyIndex);
				continue;
			}

			var declarations = source.substring(bodyIndex + 1, end).split(";");

			for (selector in selectors.split(","))
			{
				selector = StringTools.trim(selector).toLowerCase();
				if (selector == "") continue;

				var style = __styles.exists(selector) ? __styles.get(selector) : new Object();

				for (declaration in declarations)
				{
					var colonIndex = declaration.indexOf(":");
					if (colonIndex == -1) continue;

					Reflect.setField(style, __getPropertyName(StringTools.trim(declaration.substr(0, colonIndex))),
						StringTools.trim(declaration.substr(colonIndex + 1)));
				}

				__setStyle(selector, style);
			}

			index = end + 1;
		}
	}

	/**
		Adds a new style with the specified name to the style sheet object. If
		the named style does not already exist in the style sheet, it is added.
		If the named style already exists in the style sheet, it is replaced.
		If the styleObject parameter is null, the named style has no properties.

		Flash Player creates a copy of the style object that you pass to this method.

		For a list of supported styles, see the table in the description for the
		StyleSheet class.

		@param styleName A string that specifies the name of the style to add to the style sheet.
		@param styleObject An object that describes the style, or `null`.
	**/
	public function setStyle(styleName:String, styleObject:Object):Void
	{
		__setStyle(styleName.toLowerCase(), __copy(styleObject));
	}

	/**
		Extends the CSS parsing capability. Advanced developers can override this
		method by extending the StyleSheet class.

		@param formatObject An object that describes the style, containing style rules as properties of the object, or `null`.
		@return A TextFormat object containing the result of the mapping of CSS rules to text format properties.
	**/
	public function transform(formatObject:Object):TextFormat
	{
		if (formatObject == null) return null;

		var format = new TextFormat();
		var color = __getValue(formatObject, "color");
		if (color != null)
		{
			// A color that is not a number, such as "red", is black
			format.color = __regexColor.match(color) ? Std.parseInt("0x" + __regexColor.matched(1)) : 0;
		}

		var fontFamily = __getValue(formatObject, "fontFamily");
		if (fontFamily != null) format.font = __parseFont(fontFamily);

		var fontSize = __getInt(formatObject, "fontSize");
		if (fontSize != null && fontSize > 0) format.size = fontSize;

		switch (__getValue(formatObject, "fontStyle"))
		{
			case "normal":
				format.italic = false;
			case "italic":
				format.italic = true;
			default:
		}

		switch (__getValue(formatObject, "fontWeight"))
		{
			case "normal":
				format.bold = false;
			case "bold":
				format.bold = true;
			default:
		}

		var kerning = __getInt(formatObject, "kerning");
		format.kerning = __getValue(formatObject, "kerning") == "true" || (kerning != null && kerning != 0);

		var leading = __getInt(formatObject, "leading");
		if (leading != null) format.leading = leading;

		var letterSpacing = __getNumber(formatObject, "letterSpacing");
		if (letterSpacing != null) format.letterSpacing = letterSpacing;

		var marginLeft = __getInt(formatObject, "marginLeft");
		if (marginLeft != null) format.leftMargin = marginLeft;

		var marginRight = __getInt(formatObject, "marginRight");
		if (marginRight != null) format.rightMargin = marginRight;

		switch (__getValue(formatObject, "textAlign"))
		{
			case "left":
				format.align = TextFormatAlign.LEFT;
			case "right":
				format.align = TextFormatAlign.RIGHT;
			case "center":
				format.align = TextFormatAlign.CENTER;
			case "justify":
				format.align = TextFormatAlign.JUSTIFY;
			default:
		}

		switch (__getValue(formatObject, "textDecoration"))
		{
			case "none":
				format.underline = false;
			case "underline":
				format.underline = true;
			default:
		}

		var textIndent = __getInt(formatObject, "textIndent");
		if (textIndent != null) format.indent = textIndent;

		// A style that leaves it empty has the default
		var display = __getValue(formatObject, "display");
		if (display != null) format.display = display;
		return format;
	}

	// Returns whether there is a style of that name
	@:noCompletion private function __applyStyle(styleName:String, textFormat:TextFormat):Bool
	{
		styleName = styleName.toLowerCase();
		if (!__styles.exists(styleName)) return false;

		var format = transform(__copy(__styles.get(styleName)));
		if (format != null) textFormat.__merge(format);

		return true;
	}

	@:noCompletion private static function __copy(styleObject:Object):Object
	{
		var object = new Object();

		if (styleObject != null)
		{
			for (field in Reflect.fields(styleObject))
			{
				Reflect.setField(object, field, Reflect.field(styleObject, field));
			}
		}

		return object;
	}

	// The index after the block that begins with a brace, and may have others in it
	@:noCompletion private static function __getBlockEnd(source:String, index:Int):Int
	{
		var depth = 0;

		while (index < source.length)
		{
			switch (source.charAt(index++))
			{
				case "{":
					depth++;
				case "}":
					depth--;
					if (depth == 0) return index;
				default:
			}
		}

		return index;
	}

	@:noCompletion private function __getDisplay(styleName:String):String
	{
		return __getValue(__styles.get(styleName.toLowerCase()), "display");
	}

	@:noCompletion private static function __getInt(styleObject:Object, name:String):Null<Int>
	{
		var number = __getNumber(styleObject, name);
		return number == null ? null : Std.int(number);
	}

	@:noCompletion private static function __getNumber(styleObject:Object, name:String):Null<Float>
	{
		var value = __getValue(styleObject, name);
		return value != null && __regexNumber.match(value) ? Std.parseFloat(__regexNumber.matched(1)) : null;
	}

	// "font-size" is "fontSize"
	@:noCompletion private static function __getPropertyName(name:String):String
	{
		var words = name.split("-");
		var result = words[0];

		for (i in 1...words.length)
		{
			result += words[i].charAt(0).toUpperCase() + words[i].substr(1);
		}

		return result;
	}

	// The value of a property, or null if it is not set
	@:noCompletion private static function __getValue(styleObject:Object, name:String):String
	{
		var value:Dynamic = styleObject == null ? null : Reflect.field(styleObject, name);
		return value == null || value == "" ? null : Std.string(value);
	}

	@:noCompletion private function __setStyle(styleName:String, style:Object):Void
	{
		if (!__styles.exists(styleName)) __styleNames.push(styleName);
		__styles.set(styleName, style);
	}

	@:noCompletion private function __parseFont(fontFamily:String):String
	{
		var fonts = [];

		for (font in fontFamily.split("\"").join("").split(","))
		{
			font = StringTools.trim(font);

			switch (font.toLowerCase())
			{
				case "":
				case "mono":
					fonts.push("_typewriter");
				case "sans-serif":
					fonts.push("_sans");
				case "serif":
					fonts.push("_serif");
				default:
					fonts.push(font);
			}
		}

		return fonts.join(",");
	}

	// Get & Set Methods

	@:noCompletion private function get_styleNames():Array<String>
	{
		return __styleNames.copy();
	}
}
#else
typedef StyleSheet = flash.text.StyleSheet;
#end

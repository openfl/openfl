package openfl.text;

#if !flash
import openfl.errors.TypeError;

/**
	The TextRenderer class holds settings for the anti-aliasing of the text of
	all text fields.

	OpenFL keeps the values as Flash does, but does not use them: they do not
	change how text is drawn. Use the `antiAliasType`, `sharpness`, and
	`gridFitType` properties of a text field instead.

	@see `openfl.text.TextField.antiAliasType`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TextRenderer
{
	/**
		Whether advanced anti-aliasing is used for all text: `"on"`, `"off"`, or
		`"default"`, which leaves it to the `antiAliasType` property of each text
		field. These are not the constants of the AntiAliasType class: those, like
		any other word, turn it off.

		The value has no effect on drawing in OpenFL.

		@default "default"
		@throws TypeError The value is `null` (#2007).
	**/
	public static var antiAliasType(get, set):String;

	/**
		The display that text with advanced anti-aliasing is smoothed for, one of
		the constants of the TextDisplayMode class. The player takes
		`TextDisplayMode.DEFAULT` for `TextDisplayMode.LCD`, as any other word, and
		ignores `null`.

		The value has no effect on drawing in OpenFL.

		@default TextDisplayMode.LCD
	**/
	public static var displayMode(get, set):TextDisplayMode;

	/**
		The quality of the distance fields for advanced anti-aliasing: `3`, `4`,
		or `7`. A higher one is better for large glyphs, and needs more memory.
		Other values are ignored.

		The value has no effect on drawing in OpenFL.

		@default 4
	**/
	public static var maxLevel(get, set):Int;

	@:noCompletion private static var __antiAliasType:String = "default";
	@:noCompletion private static var __displayMode:TextDisplayMode = TextDisplayMode.LCD;
	@:noCompletion private static var __maxLevel:Int = 4;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(TextRenderer, {
			"antiAliasType": {
				get: function()
				{
					return TextRenderer.get_antiAliasType();
				},
				set: function(value)
				{
					return TextRenderer.set_antiAliasType(value);
				}
			},
			"displayMode": {
				get: function()
				{
					return TextRenderer.get_displayMode();
				},
				set: function(value)
				{
					return TextRenderer.set_displayMode(value);
				}
			},
			"maxLevel": {
				get: function()
				{
					return TextRenderer.get_maxLevel();
				},
				set: function(value)
				{
					return TextRenderer.set_maxLevel(value);
				}
			}
		});
	}
	#end

	/**
		Sets how a font is drawn with advanced anti-aliasing at each size.

		The table has no effect on drawing in OpenFL.

		@param fontName                  The name of the font.
		@param fontStyle                 The style of the font, one of the
										 constants of the FontStyle class.
		@param colorType                 Whether the text is dark or light, one of
										 the constants of the TextColorType class.
		@param advancedAntiAliasingTable An Array of CSMSettings objects, one for
										 each size.

		@throws TypeError `fontName`, `fontStyle` or `colorType` is `null` (#2007),
						  or the Array holds something else than CSMSettings
						  objects (#2005).
	**/
	public static function setAdvancedAntiAliasingTable(fontName:String, fontStyle:FontStyle, colorType:TextColorType,
			advancedAntiAliasingTable:Array<Dynamic>):Void
	{
		if (fontName == null) throw __missing("fontName");
		if (fontStyle == null) throw __missing("fontStyle");
		if (colorType == null) throw __missing("colorType");
		if (advancedAntiAliasingTable == null) return;
		for (settings in advancedAntiAliasingTable)
		{
			if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (settings, CSMSettings))
			{
				throw new TypeError("Error #2005: Parameter 0 is of the incorrect type. Should be type CSMSettings.", 2005);
			}
		}
	}

	@:noCompletion private static function __missing(name:String):TypeError
	{
		return new TypeError("Error #2007: Parameter " + name + " must be non-null.", 2007);
	}

	// Get & Set Methods
	@:noCompletion private static function get_antiAliasType():String
	{
		return __antiAliasType;
	}

	@:noCompletion private static function set_antiAliasType(value:String):String
	{
		if (value == null) throw __missing("antiAliasType");
		return __antiAliasType = (value == "on" || value == "default") ? value : "off";
	}

	@:noCompletion private static function get_displayMode():TextDisplayMode
	{
		return __displayMode;
	}

	@:noCompletion private static function set_displayMode(value:TextDisplayMode):TextDisplayMode
	{
		if (value == null) return value;
		return __displayMode = value == TextDisplayMode.CRT ? TextDisplayMode.CRT : TextDisplayMode.LCD;
	}

	@:noCompletion private static function get_maxLevel():Int
	{
		return __maxLevel;
	}

	@:noCompletion private static function set_maxLevel(value:Int):Int
	{
		if (value == 3 || value == 4 || value == 7) __maxLevel = value;
		return value;
	}
}
#else
typedef TextRenderer = flash.text.TextRenderer;
#end

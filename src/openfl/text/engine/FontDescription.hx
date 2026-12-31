package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;
import openfl.text.engine._internal.EngineFont;

/**
	The FontDescription class says which font an ElementFormat uses: its name, weight and
	posture, where it is looked up, and how its glyphs are drawn.

	A FontDescription is locked once it is assigned to an ElementFormat. To change the font
	from then on, change a clone, and assign it to a clone of the format.

	@see `openfl.text.engine.ElementFormat.fontDescription`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class FontDescription
{
	/**
		How the stems of the glyphs are fitted to the pixels. It counts only with
		`RenderingMode.CFF`.

		OpenFL keeps this value, but its glyphs do not depend on it.

		@default CFFHinting.HORIZONTAL_STEM
		@throws ArgumentError         The value is no constant of CFFHinting (#2008).
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var cffHinting(get, set):CFFHinting;

	/**
		Where the font is looked up: on the device, or among the fonts that the program brings
		with it and has registered.

		@default FontLookup.DEVICE
		@throws ArgumentError         The value is no constant of FontLookup (#2008).
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var fontLookup(get, set):FontLookup;

	/**
		The name of the font, or a list of names separated by commas, of which the first one
		that is found counts. The names `"_sans"`, `"_serif"` and `"_typewriter"` stand for a
		font of that kind on the device.

		@default "_serif"
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var fontName(get, set):String;

	/**
		Whether the font is italic: a constant of the FontPosture class.

		@default FontPosture.NORMAL
		@throws ArgumentError         The value is no constant of FontPosture (#2008).
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var fontPosture(get, set):FontPosture;

	/**
		Whether the font is bold: a constant of the FontWeight class.

		@default FontWeight.NORMAL
		@throws ArgumentError         The value is no constant of FontWeight (#2008).
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var fontWeight(get, set):FontWeight;

	/**
		Whether the description can no longer be changed. Once it is `true`, nothing sets it
		to `false` again. `clone()` gives a copy that is not locked.

		@default false
		@throws IllegalOperationError The description is locked (#2185).
	**/
	public var locked(get, set):Bool;

	/**
		How the glyphs are drawn. OpenFL keeps this value, but its glyphs do not depend on it.

		@default RenderingMode.CFF
		@throws ArgumentError         The value is no constant of RenderingMode (#2008).
		@throws IllegalOperationError The description is locked (#2185).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var renderingMode(get, set):RenderingMode;

	@:noCompletion private var __cffHinting:CFFHinting;
	@:noCompletion private var __fontLookup:FontLookup;
	@:noCompletion private var __fontName:String;
	@:noCompletion private var __fontPosture:FontPosture;
	@:noCompletion private var __fontWeight:FontWeight;
	@:noCompletion private var __locked:Bool;
	@:noCompletion private var __renderingMode:RenderingMode;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(FontDescription.prototype, {
			"cffHinting": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_cffHinting (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_cffHinting (v); }")
			},
			"fontLookup": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontLookup (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontLookup (v); }")
			},
			"fontName": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontName (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontName (v); }")
			},
			"fontPosture": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontPosture (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontPosture (v); }")
			},
			"fontWeight": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontWeight (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontWeight (v); }")
			},
			"locked": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_locked (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_locked (v); }")
			},
			"renderingMode": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_renderingMode (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_renderingMode (v); }")
			}
		});
	}
	#end

	/**
		Creates a new FontDescription object.

		@param fontName      The name of the font, or a list of names separated by commas.
		@param fontWeight    A constant of the FontWeight class.
		@param fontPosture   A constant of the FontPosture class.
		@param fontLookup    A constant of the FontLookup class.
		@param renderingMode A constant of the RenderingMode class.
		@param cffHinting    A constant of the CFFHinting class.

		@throws ArgumentError A value is no constant of its class (#2008).
	**/
	public function new(fontName:String = "_serif", fontWeight:FontWeight = FontWeight.NORMAL, fontPosture:FontPosture = FontPosture.NORMAL,
			fontLookup:FontLookup = DEVICE, renderingMode:RenderingMode = RenderingMode.CFF, cffHinting:CFFHinting = HORIZONTAL_STEM)
	{
		__locked = false;
		this.fontName = fontName;
		this.fontWeight = fontWeight;
		this.fontPosture = fontPosture;
		this.fontLookup = fontLookup;
		this.renderingMode = renderingMode;
		this.cffHinting = cffHinting;
	}

	/**
		Returns a copy of this description that is not locked.
	**/
	public function clone():FontDescription
	{
		return new FontDescription(__fontName, __fontWeight, __fontPosture, __fontLookup, __renderingMode, __cffHinting);
	}

	/**
		Whether a font that is installed on the device has this name, weight and posture.

		A bold or an italic face can be made from any other, so as in AIR 32 these do not change
		the result.

		A browser does not tell which fonts there are, so on HTML5 the result is `true` for
		a font that text would be drawn with, as far as the browser lets it be measured, unless
		the program has registered it.

		@param fontName    The name of one font.
		@param fontWeight  A constant of the FontWeight class.
		@param fontPosture A constant of the FontPosture class.

		@throws ArgumentError `fontWeight` or `fontPosture` is no constant of its class (#2008).
		@throws TypeError     A parameter is `null` (#2007).
	**/
	public static function isDeviceFontCompatible(fontName:String, fontWeight:FontWeight, fontPosture:FontPosture):Bool
	{
		if (fontName == null) throw EngineError.missing("fontName");
		__checkStyle(fontWeight, fontPosture);
		return EngineFont.hasDevice(fontName);
	}

	/**
		Whether a font that the program brings with it and has registered has this name, weight
		and posture.

		@param fontName    The name of one font. No font has an empty name or `null`.
		@param fontWeight  A constant of the FontWeight class.
		@param fontPosture A constant of the FontPosture class.

		@throws ArgumentError `fontWeight` or `fontPosture` is no constant of its class (#2008).
		@throws TypeError     `fontWeight` or `fontPosture` is `null` (#2007).
	**/
	public static function isFontCompatible(fontName:String, fontWeight:FontWeight, fontPosture:FontPosture):Bool
	{
		// AIR 32 does not look at the style then
		if (fontName == null || fontName == "") return false;
		__checkStyle(fontWeight, fontPosture);
		return EngineFont.hasEmbedded(fontName, fontWeight == FontWeight.BOLD, fontPosture == FontPosture.ITALIC);
	}

	@:noCompletion private static function __checkStyle(fontWeight:FontWeight, fontPosture:FontPosture):Void
	{
		if (fontWeight == null) throw EngineError.missing("fontWeight");
		if (fontPosture == null) throw EngineError.missing("fontPosture");
		if (fontWeight != FontWeight.BOLD && fontWeight != FontWeight.NORMAL) throw EngineError.constant("fontWeight", fontWeight);
		if (fontPosture != FontPosture.ITALIC && fontPosture != FontPosture.NORMAL) throw EngineError.constant("fontPosture", fontPosture);
	}

	// Getters & Setters
	@:noCompletion private function get_cffHinting():CFFHinting
	{
		return __cffHinting;
	}

	@:noCompletion private function set_cffHinting(value:CFFHinting):CFFHinting
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value != HORIZONTAL_STEM && value != NONE) throw EngineError.constant("cffHinting", value);
		return __cffHinting = value;
	}

	@:noCompletion private function get_fontLookup():FontLookup
	{
		return __fontLookup;
	}

	@:noCompletion private function set_fontLookup(value:FontLookup):FontLookup
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value != DEVICE && value != EMBEDDED_CFF) throw EngineError.constant("fontLookup", value);
		return __fontLookup = value;
	}

	@:noCompletion private function get_fontName():String
	{
		return __fontName;
	}

	@:noCompletion private function set_fontName(value:String):String
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value == null) throw EngineError.missing("fontName");
		return __fontName = value;
	}

	@:noCompletion private function get_fontPosture():FontPosture
	{
		return __fontPosture;
	}

	@:noCompletion private function set_fontPosture(value:FontPosture):FontPosture
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value != FontPosture.ITALIC && value != FontPosture.NORMAL) throw EngineError.constant("fontPosture", value);
		return __fontPosture = value;
	}

	@:noCompletion private function get_fontWeight():FontWeight
	{
		return __fontWeight;
	}

	@:noCompletion private function set_fontWeight(value:FontWeight):FontWeight
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value != FontWeight.BOLD && value != FontWeight.NORMAL) throw EngineError.constant("fontWeight", value);
		return __fontWeight = value;
	}

	@:noCompletion private function get_renderingMode():RenderingMode
	{
		return __renderingMode;
	}

	@:noCompletion private function set_renderingMode(value:RenderingMode):RenderingMode
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		if (value != RenderingMode.CFF && value != RenderingMode.NORMAL) throw EngineError.constant("renderingMode", value);
		return __renderingMode = value;
	}

	@:noCompletion private function get_locked():Bool
	{
		return __locked;
	}

	@:noCompletion private function set_locked(value:Bool):Bool
	{
		if (__locked) throw EngineError.locked("FontDescription", 2185);
		return __locked = value;
	}
}
#else
typedef FontDescription = flash.text.engine.FontDescription;
#end

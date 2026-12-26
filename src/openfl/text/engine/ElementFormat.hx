package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;
import openfl.text.engine._internal.EngineFont;

/**
	The ElementFormat class holds the format of a ContentElement: its font, size, color,
	baselines, spacing and the way its letters and digits are shown.

	A format that is assigned to an element is locked, so that no line changes without
	notice. To change the format of an element, change a clone and assign that.

	OpenFL keeps all of these values. Which of them show depends on the target and on what
	the font has.

	@see `openfl.text.engine.ContentElement.elementFormat`
	@see `openfl.text.engine.FontDescription`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.engine.FontDescription)
@:final class ElementFormat
{
	/**
		The baseline of the surrounding text at which the dominant baseline of this element
		stands. Where the font sizes differ, it says which of the baselines of the line meets
		the element.

		@default TextBaseline.USE_DOMINANT_BASELINE
		@throws ArgumentError         The value is no constant of TextBaseline (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var alignmentBaseline(get, set):TextBaseline;

	/**
		The opacity of the text, from 0 to 1. Values outside are brought to the nearest of the
		two.

		@default 1.0
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var alpha(get, set):Float;

	/**
		How far the element is moved from its baseline, in pixels. A positive value moves
		horizontal text down and vertical text to the right, a negative one up and to the left.
		It can place a subscript or superscript: FontMetrics has what the font suggests.

		@default 0.0
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var baselineShift(get, set):Float;

	/**
		Where a line may end inside the text.

		@default BreakOpportunity.AUTO
		@throws ArgumentError         The value is no constant of BreakOpportunity (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var breakOpportunity(get, set):BreakOpportunity;

	/**
		The color of the text: red, green and blue, of 8 bits each, such as `0xFF0000` for red.

		@default 0x000000
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var color(get, set):UInt;

	/**
		Which kind of digits the font uses, if it has more than one: lining or old style.

		@default DigitCase.DEFAULT
		@throws ArgumentError         The value is no constant of DigitCase (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var digitCase(get, set):DigitCase;

	/**
		Whether the digits are all of the same width, if the font has both kinds.

		@default DigitWidth.DEFAULT
		@throws ArgumentError         The value is no constant of DigitWidth (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var digitWidth(get, set):DigitWidth;

	/**
		The baseline of this element that is placed at the alignment baseline. It takes the
		constants of TextBaseline, except `USE_DOMINANT_BASELINE`.

		@default TextBaseline.ROMAN
		@throws ArgumentError         The value is `USE_DOMINANT_BASELINE` or no
		                              constant of TextBaseline (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var dominantBaseline(get, set):TextBaseline;

	/**
		The font of the text. A FontDescription that is assigned is locked from then on.

		@default a new FontDescription
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var fontDescription(get, set):FontDescription;

	/**
		The size of the text, in pixels.

		@default 12.0
		@throws ArgumentError         The value is below 0 (#2004).
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var fontSize(get, set):Float;

	/**
		Whether the kerning pairs of the font are used.

		@default Kerning.ON
		@throws ArgumentError         The value is no constant of Kerning (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var kerning(get, set):Kerning;

	/**
		Which ligatures of the font are used.

		@default LigatureLevel.COMMON
		@throws ArgumentError         The value is no constant of LigatureLevel (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var ligatureLevel(get, set):LigatureLevel;

	/**
		The locale of the text, such as `"en"`, `"ja"` or `"zh-CN"`. The rules by which letters
		change their case and glyphs are chosen can depend on it.

		@default "en"
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var locale(get, set):String;

	/**
		Whether the format can no longer be changed. Once it is `true`, nothing sets it to
		`false` again. `clone()` gives a copy that is not locked. A format is also locked when
		it is assigned to a ContentElement.

		@default false
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var locked(get, set):Bool;

	/**
		The rotation of each glyph. With `TextRotation.AUTO`, only full width and wide
		characters are turned, as vertical text needs it. `ContentElement.textRotation` turns
		the whole element instead.

		@default TextRotation.AUTO
		@throws ArgumentError         The value is no constant of TextRotation (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var textRotation(get, set):TextRotation;

	/**
		The space that is added to the left of each character, in pixels. A negative value
		brings the characters closer together.

		@default 0.0
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var trackingLeft(get, set):Float;

	/**
		The space that is added to the right of each character, in pixels. A negative value
		brings the characters closer together.

		@default 0.0
		@throws IllegalOperationError The format is locked (#2184).
	**/
	public var trackingRight(get, set):Float;

	/**
		Whether the text is shown in uppercase, in lowercase or in small capitals. The text of
		the element stays as it is.

		@default TypographicCase.DEFAULT
		@throws ArgumentError         The value is no constant of TypographicCase (#2008).
		@throws IllegalOperationError The format is locked (#2184).
		@throws TypeError             The value is `null` (#2007).
	**/
	public var typographicCase(get, set):TypographicCase;

	@:noCompletion private var __alignmentBaseline:TextBaseline;
	@:noCompletion private var __alpha:Float;
	@:noCompletion private var __baselineShift:Float;
	@:noCompletion private var __breakOpportunity:BreakOpportunity;
	@:noCompletion private var __color:UInt;
	@:noCompletion private var __digitCase:DigitCase;
	@:noCompletion private var __digitWidth:DigitWidth;
	@:noCompletion private var __dominantBaseline:TextBaseline;
	@:noCompletion private var __fontDescription:FontDescription;
	@:noCompletion private var __fontSize:Float;
	@:noCompletion private var __kerning:Kerning;
	@:noCompletion private var __ligatureLevel:LigatureLevel;
	@:noCompletion private var __locale:String;
	@:noCompletion private var __locked:Bool;
	@:noCompletion private var __textRotation:TextRotation;
	@:noCompletion private var __trackingLeft:Float;
	@:noCompletion private var __trackingRight:Float;
	@:noCompletion private var __typographicCase:TypographicCase;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(ElementFormat.prototype, {
			"alignmentBaseline": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alignmentBaseline (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alignmentBaseline (v); }")
			},
			"alpha": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alpha (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alpha (v); }")
			},
			"baselineShift": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_baselineShift (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_baselineShift (v); }")
			},
			"breakOpportunity": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_breakOpportunity (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_breakOpportunity (v); }")
			},
			"color": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_color (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_color (v); }")
			},
			"digitCase": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_digitCase (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_digitCase (v); }")
			},
			"digitWidth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_digitWidth (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_digitWidth (v); }")
			},
			"dominantBaseline": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_dominantBaseline (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_dominantBaseline (v); }")
			},
			"fontDescription": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontDescription (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontDescription (v); }")
			},
			"fontSize": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fontSize (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fontSize (v); }")
			},
			"kerning": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_kerning (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_kerning (v); }")
			},
			"ligatureLevel": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ligatureLevel (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ligatureLevel (v); }")
			},
			"locale": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_locale (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_locale (v); }")
			},
			"locked": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_locked (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_locked (v); }")
			},
			"textRotation": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textRotation (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_textRotation (v); }")
			},
			"trackingLeft": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_trackingLeft (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_trackingLeft (v); }")
			},
			"trackingRight": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_trackingRight (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_trackingRight (v); }")
			},
			"typographicCase": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_typographicCase (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_typographicCase (v); }")
			}
		});
	}
	#end

	/**
		Creates a new ElementFormat object.

		@param fontDescription   The font, which is locked from then on. `null` gives a new
		                         FontDescription.
		@param fontSize          The size of the text, in pixels.
		@param color             The color of the text.
		@param alpha             The opacity of the text, from 0 to 1.
		@param textRotation      The rotation of each glyph.
		@param dominantBaseline  The baseline that is placed at the alignment baseline.
		@param alignmentBaseline The baseline of the surrounding text at which it stands.
		@param baselineShift     How far the text is moved from the baseline, in pixels.
		@param kerning           Whether the kerning pairs of the font are used.
		@param trackingRight     The space added to the right of each character, in pixels.
		@param trackingLeft      The space added to the left of each character, in pixels.
		@param locale            The locale of the text.
		@param breakOpportunity  Where a line may end inside the text.
		@param digitCase         Which kind of digits the font uses.
		@param digitWidth        Whether the digits are all of the same width.
		@param ligatureLevel     Which ligatures of the font are used.
		@param typographicCase   In which case the text is shown.

		@throws ArgumentError `fontSize` is below 0 (#2004), or a value is no accepted constant
		                      of its class (#2008).
	**/
	public function new(fontDescription:FontDescription = null, fontSize:Float = 12.0, color:UInt = 0x000000, alpha:Float = 1.0,
			textRotation:TextRotation = TextRotation.AUTO, dominantBaseline:TextBaseline = ROMAN, alignmentBaseline:TextBaseline = USE_DOMINANT_BASELINE,
			baselineShift:Float = 0.0, kerning:Kerning = ON, trackingRight:Float = 0.0, trackingLeft:Float = 0.0, locale:String = "en",
			breakOpportunity:BreakOpportunity = BreakOpportunity.AUTO, digitCase:DigitCase = DigitCase.DEFAULT, digitWidth:DigitWidth = DigitWidth.DEFAULT,
			ligatureLevel:LigatureLevel = COMMON, typographicCase:TypographicCase = TypographicCase.DEFAULT)
	{
		__locked = false;
		this.fontDescription = fontDescription == null ? new FontDescription() : fontDescription;
		this.fontSize = fontSize;
		this.color = color;
		this.alpha = alpha;
		this.textRotation = textRotation;
		this.dominantBaseline = dominantBaseline;
		this.alignmentBaseline = alignmentBaseline;
		this.baselineShift = baselineShift;
		this.kerning = kerning;
		this.trackingRight = trackingRight;
		this.trackingLeft = trackingLeft;
		this.locale = locale;
		this.breakOpportunity = breakOpportunity;
		this.digitCase = digitCase;
		this.digitWidth = digitWidth;
		this.ligatureLevel = ligatureLevel;
		this.typographicCase = typographicCase;
	}

	/**
		Returns a copy of this format that is not locked. The copy has a copy of the font
		description, which is locked, as every one is that a format has.
	**/
	public function clone():ElementFormat
	{
		return new ElementFormat(__fontDescription.clone(), __fontSize, __color, __alpha, __textRotation, __dominantBaseline, __alignmentBaseline, __baselineShift,
			__kerning, __trackingRight, __trackingLeft, __locale, __breakOpportunity, __digitCase, __digitWidth, __ligatureLevel, __typographicCase);
	}

	/**
		Returns the measures of the font at this size.

		They come from the font's own tables. Where OpenFL cannot read these, such as for fonts
		of the device on HTML5, and for a font that is not found, they are those that AIR 32
		gives for a font that it does not find.
	**/
	public function getFontMetrics():FontMetrics
	{
		return EngineFont.getMetrics(__fontDescription, __fontSize);
	}

	// Getters & Setters
	@:noCompletion private function get_alignmentBaseline():TextBaseline
	{
		return __alignmentBaseline;
	}

	@:noCompletion private function set_alignmentBaseline(value:TextBaseline):TextBaseline
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != USE_DOMINANT_BASELINE && value != ROMAN && value != ASCENT && value != DESCENT && value != IDEOGRAPHIC_TOP
			&& value != IDEOGRAPHIC_CENTER && value != IDEOGRAPHIC_BOTTOM)
		{
			throw EngineError.constant("alignmentBaseline", value);
		}
		return __alignmentBaseline = value;
	}

	@:noCompletion private function get_alpha():Float
	{
		return __alpha;
	}

	@:noCompletion private function set_alpha(value:Float):Float
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		// NaN is not 0 or more, so it gives 0, as in AIR
		return __alpha = value >= 0 ? (value > 1 ? 1 : value) : 0;
	}

	@:noCompletion private function get_baselineShift():Float
	{
		return __baselineShift;
	}

	@:noCompletion private function set_baselineShift(value:Float):Float
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		return __baselineShift = value;
	}

	@:noCompletion private function get_breakOpportunity():BreakOpportunity
	{
		return __breakOpportunity;
	}

	@:noCompletion private function set_breakOpportunity(value:BreakOpportunity):BreakOpportunity
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != AUTO && value != ANY && value != NONE && value != ALL) throw EngineError.constant("breakOpportunity", value);
		return __breakOpportunity = value;
	}

	@:noCompletion private function get_color():UInt
	{
		return __color;
	}

	@:noCompletion private function set_color(value:UInt):UInt
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		return __color = value;
	}

	@:noCompletion private function get_digitCase():DigitCase
	{
		return __digitCase;
	}

	@:noCompletion private function set_digitCase(value:DigitCase):DigitCase
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != DEFAULT && value != LINING && value != OLD_STYLE) throw EngineError.constant("digitCase", value);
		return __digitCase = value;
	}

	@:noCompletion private function get_digitWidth():DigitWidth
	{
		return __digitWidth;
	}

	@:noCompletion private function set_digitWidth(value:DigitWidth):DigitWidth
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != DEFAULT && value != PROPORTIONAL && value != TABULAR) throw EngineError.constant("digitWidth", value);
		return __digitWidth = value;
	}

	@:noCompletion private function get_dominantBaseline():TextBaseline
	{
		return __dominantBaseline;
	}

	@:noCompletion private function set_dominantBaseline(value:TextBaseline):TextBaseline
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != ROMAN && value != ASCENT && value != DESCENT && value != IDEOGRAPHIC_TOP && value != IDEOGRAPHIC_CENTER && value != IDEOGRAPHIC_BOTTOM)
		{
			throw EngineError.constant("dominantBaseline", value);
		}
		return __dominantBaseline = value;
	}

	@:noCompletion private function get_fontDescription():FontDescription
	{
		return __fontDescription;
	}

	@:noCompletion private function set_fontDescription(value:FontDescription):FontDescription
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value == null) throw EngineError.missing("fontDescription");
		value.__locked = true;
		return __fontDescription = value;
	}

	@:noCompletion private function get_fontSize():Float
	{
		return __fontSize;
	}

	@:noCompletion private function set_fontSize(value:Float):Float
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value < 0) throw EngineError.invalid();
		// a value that is no number counts as 0, as in AIR
		return __fontSize = Math.isNaN(value) ? 0 : value;
	}

	@:noCompletion private function get_kerning():Kerning
	{
		return __kerning;
	}

	@:noCompletion private function set_kerning(value:Kerning):Kerning
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != ON && value != OFF && value != AUTO) throw EngineError.constant("kerning", value);
		return __kerning = value;
	}

	@:noCompletion private function get_ligatureLevel():LigatureLevel
	{
		return __ligatureLevel;
	}

	@:noCompletion private function set_ligatureLevel(value:LigatureLevel):LigatureLevel
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != COMMON && value != NONE && value != MINIMUM && value != UNCOMMON && value != EXOTIC)
		{
			throw EngineError.constant("ligatureLevel", value);
		}
		return __ligatureLevel = value;
	}

	@:noCompletion private function get_locale():String
	{
		return __locale;
	}

	@:noCompletion private function set_locale(value:String):String
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value == null) throw EngineError.missing("locale");
		return __locale = value;
	}

	@:noCompletion private function get_locked():Bool
	{
		return __locked;
	}

	@:noCompletion private function set_locked(value:Bool):Bool
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		return __locked = value;
	}

	@:noCompletion private function get_textRotation():TextRotation
	{
		return __textRotation;
	}

	@:noCompletion private function set_textRotation(value:TextRotation):TextRotation
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != AUTO && value != ROTATE_0 && value != ROTATE_90 && value != ROTATE_180 && value != ROTATE_270)
		{
			throw EngineError.constant("textRotation", value);
		}
		return __textRotation = value;
	}

	@:noCompletion private function get_trackingLeft():Float
	{
		return __trackingLeft;
	}

	@:noCompletion private function set_trackingLeft(value:Float):Float
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		// a value that is no number counts as 0, as in AIR
		return __trackingLeft = Math.isNaN(value) ? 0 : value;
	}

	@:noCompletion private function get_trackingRight():Float
	{
		return __trackingRight;
	}

	@:noCompletion private function set_trackingRight(value:Float):Float
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		// a value that is no number counts as 0, as in AIR
		return __trackingRight = Math.isNaN(value) ? 0 : value;
	}

	@:noCompletion private function get_typographicCase():TypographicCase
	{
		return __typographicCase;
	}

	@:noCompletion private function set_typographicCase(value:TypographicCase):TypographicCase
	{
		if (__locked) throw EngineError.locked("ElementFormat", 2184);
		if (value != DEFAULT && value != CAPS && value != SMALL_CAPS && value != CAPS_AND_SMALL_CAPS && value != UPPERCASE && value != LOWERCASE
			&& value != TITLE)
		{
			throw EngineError.constant("typographicCase", value);
		}
		return __typographicCase = value;
	}
}
#else
typedef ElementFormat = flash.text.engine.ElementFormat;
#end

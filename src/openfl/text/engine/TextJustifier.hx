package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;

/**
	The TextJustifier class is the base class of the justifiers, which say how the lines
	of a TextBlock are made to fill their width: SpaceJustifier for most languages, and
	EastAsianJustifier for Chinese, Japanese and Korean.

	TextJustifier cannot be instantiated: `new TextJustifier()` throws an ArgumentError.
	Use `getJustifierForLocale()` or one of the subclasses.

	@see `openfl.text.engine.TextBlock.textJustifier`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TextJustifier
{
	/**
		Which lines are justified: a constant of the LineJustification class.

		@throws ArgumentError The value is no constant of LineJustification (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var lineJustification(get, set):LineJustification;

	/**
		The locale by whose rules the lines are justified.
	**/
	public var locale(get, never):String;

	@:noCompletion private var __lineJustification:LineJustification;
	@:noCompletion private var __locale:String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(TextJustifier.prototype, {
			"lineJustification": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lineJustification (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_lineJustification (v); }")
			},
			"locale": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_locale (); }")
			}
		});
	}
	#end

	/**
		Called by the subclasses. TextJustifier itself cannot be instantiated.

		@param locale            The locale, such as `"en"` or `"ja"`: at least two characters.
		@param lineJustification Which lines are justified.

		@throws ArgumentError The object is no subclass's (#2012), `locale` is too short
		                      (#2004), or `lineJustification` is no constant of
		                      LineJustification (#2008).
		@throws TypeError     A parameter is `null` (#2007).
	**/
	public function new(locale:String, lineJustification:LineJustification)
	{
		if (Type.getClass(this) == TextJustifier) throw EngineError.noInstance("TextJustifier");
		if (locale == null) throw EngineError.missing("locale");

		this.lineJustification = lineJustification;
		if (locale.length < 2) throw EngineError.invalid();
		__locale = locale;
	}

	/**
		Returns a copy of this justifier. The subclasses override it.
	**/
	public function clone():TextJustifier
	{
		return null;
	}

	/**
		Creates the usual justifier for a locale, with its default settings: an
		EastAsianJustifier if the locale starts with `"ja"`, `"ko"` or `"zh"`, in lowercase,
		and a SpaceJustifier for all others.

		@param locale The locale, such as `"en"` or `"ja_JP"`.

		@throws ArgumentError `locale` is `null` or shorter than two characters (#2004).
	**/
	public static function getJustifierForLocale(locale:String):TextJustifier
	{
		if (locale == null || locale.length < 2) throw EngineError.invalid();

		return switch (locale.substr(0, 2))
		{
			case "ja", "ko", "zh": new EastAsianJustifier(locale);
			default: new SpaceJustifier(locale);
		}
	}

	// Getters & Setters
	@:noCompletion private function get_lineJustification():LineJustification
	{
		return __lineJustification;
	}

	@:noCompletion private function set_lineJustification(value:LineJustification):LineJustification
	{
		if (value != UNJUSTIFIED && value != ALL_BUT_LAST && value != ALL_INCLUDING_LAST && value != ALL_BUT_MANDATORY_BREAK)
		{
			throw EngineError.constant("lineJustification", value);
		}
		return __lineJustification = value;
	}

	@:noCompletion private function get_locale():String
	{
		return __locale;
	}
}
#else
typedef TextJustifier = flash.text.engine.TextJustifier;
#end

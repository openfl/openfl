package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;

/**
	The EastAsianJustifier class justifies lines of Chinese, Japanese and Korean text, by
	changing the space around its characters and by the Kinsoku rules, which say what may
	not start or end a line.

	@see `openfl.text.engine.TextBlock.textJustifier`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class EastAsianJustifier extends TextJustifier
{
	/**
		Whether ideographic spaces (U+3000) at the end of a line take part in the
		justification. If not, they stand outside the width of the line.

		@default false
	**/
	public var composeTrailingIdeographicSpaces(get, set):Bool;

	/**
		What happens to a character that may not start a line: a constant of the
		JustificationStyle class.

		@default JustificationStyle.PUSH_IN_KINSOKU
		@throws ArgumentError The value is no constant of JustificationStyle (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var justificationStyle(get, set):JustificationStyle;

	@:noCompletion private var __composeTrailingIdeographicSpaces:Bool;
	@:noCompletion private var __justificationStyle:JustificationStyle;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(EastAsianJustifier.prototype, {
			"composeTrailingIdeographicSpaces": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_composeTrailingIdeographicSpaces (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_composeTrailingIdeographicSpaces (v); }")
			},
			"justificationStyle": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_justificationStyle (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_justificationStyle (v); }")
			}
		});
	}
	#end

	/**
		Creates a new EastAsianJustifier object.

		@param locale             The locale by whose rules the lines are justified.
		@param lineJustification  Which lines are justified.
		@param justificationStyle What happens to a character that may not start a line.

		@throws ArgumentError `locale` is shorter than two characters (#2004), or another value
		                      is no constant of its class (#2008).
	**/
	public function new(locale:String = "ja", lineJustification:LineJustification = ALL_BUT_LAST, justificationStyle:JustificationStyle = PUSH_IN_KINSOKU)
	{
		super(locale, lineJustification);

		__composeTrailingIdeographicSpaces = false;
		this.justificationStyle = justificationStyle;
	}

	/**
		Returns a copy of this justifier.
	**/
	public override function clone():TextJustifier
	{
		var justifier = new EastAsianJustifier(__locale, __lineJustification, __justificationStyle);
		justifier.__composeTrailingIdeographicSpaces = __composeTrailingIdeographicSpaces;
		return justifier;
	}

	// Getters & Setters
	@:noCompletion private function get_composeTrailingIdeographicSpaces():Bool
	{
		return __composeTrailingIdeographicSpaces;
	}

	@:noCompletion private function set_composeTrailingIdeographicSpaces(value:Bool):Bool
	{
		return __composeTrailingIdeographicSpaces = value;
	}

	@:noCompletion private function get_justificationStyle():JustificationStyle
	{
		return __justificationStyle;
	}

	@:noCompletion private function set_justificationStyle(value:JustificationStyle):JustificationStyle
	{
		if (value != PUSH_IN_KINSOKU && value != PUSH_OUT_ONLY && value != PRIORITIZE_LEAST_ADJUSTMENT)
		{
			throw EngineError.constant("justificationStyle", value);
		}
		return __justificationStyle = value;
	}
}
#else
typedef EastAsianJustifier = flash.text.engine.EastAsianJustifier;
#end

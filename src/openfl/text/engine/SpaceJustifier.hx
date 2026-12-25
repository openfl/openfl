package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;

/**
	The SpaceJustifier class justifies lines by changing the spaces between the words and,
	with `letterSpacing`, between the letters.

	@see `openfl.text.engine.TextBlock.textJustifier`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class SpaceJustifier extends TextJustifier
{
	/**
		Whether the space between the letters grows too, where the line is too short.

		@default false
	**/
	public var letterSpacing(get, set):Bool;

	/**
		The widest that a space between words should get, as a part of the width of the space.

		@default 1.5
		@throws ArgumentError The value is below `optimumSpacing` (#2004).
	**/
	public var maximumSpacing(get, set):Float;

	/**
		The narrowest that a space between words gets, as a part of the width of the space.

		@default 0.5
		@throws ArgumentError The value is below 0 or above `optimumSpacing` (#2004).
	**/
	public var minimumSpacing(get, set):Float;

	/**
		The best width of a space between words, as a part of the width of the space.

		@default 1.0
		@throws ArgumentError The value is below `minimumSpacing` or above `maximumSpacing`
		                      (#2004).
	**/
	public var optimumSpacing(get, set):Float;

	@:noCompletion private var __letterSpacing:Bool;
	@:noCompletion private var __maximumSpacing:Float;
	@:noCompletion private var __minimumSpacing:Float;
	@:noCompletion private var __optimumSpacing:Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(SpaceJustifier.prototype, {
			"letterSpacing": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_letterSpacing (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_letterSpacing (v); }")
			},
			"maximumSpacing": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_maximumSpacing (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_maximumSpacing (v); }")
			},
			"minimumSpacing": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_minimumSpacing (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_minimumSpacing (v); }")
			},
			"optimumSpacing": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_optimumSpacing (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_optimumSpacing (v); }")
			}
		});
	}
	#end

	/**
		Creates a new SpaceJustifier object.

		@param locale            The locale by whose rules the lines are justified.
		@param lineJustification Which lines are justified.
		@param letterSpacing     Whether the space between the letters grows too.

		@throws ArgumentError `locale` is shorter than two characters (#2004), or
		                      `lineJustification` is no constant of LineJustification (#2008).
	**/
	public function new(locale:String = "en", lineJustification:LineJustification = UNJUSTIFIED, letterSpacing:Bool = false)
	{
		super(locale, lineJustification);

		__letterSpacing = letterSpacing;
		__maximumSpacing = 1.5;
		__minimumSpacing = 0.5;
		__optimumSpacing = 1.0;
	}

	/**
		Returns a copy of this justifier.
	**/
	public override function clone():TextJustifier
	{
		var justifier = new SpaceJustifier(__locale, __lineJustification, __letterSpacing);
		justifier.__maximumSpacing = __maximumSpacing;
		justifier.__minimumSpacing = __minimumSpacing;
		justifier.__optimumSpacing = __optimumSpacing;
		return justifier;
	}

	// Getters & Setters
	@:noCompletion private function get_letterSpacing():Bool
	{
		return __letterSpacing;
	}

	@:noCompletion private function set_letterSpacing(value:Bool):Bool
	{
		return __letterSpacing = value;
	}

	@:noCompletion private function get_maximumSpacing():Float
	{
		return __maximumSpacing;
	}

	@:noCompletion private function set_maximumSpacing(value:Float):Float
	{
		if (value < __optimumSpacing) throw EngineError.invalid();
		return __maximumSpacing = value;
	}

	@:noCompletion private function get_minimumSpacing():Float
	{
		return __minimumSpacing;
	}

	@:noCompletion private function set_minimumSpacing(value:Float):Float
	{
		if (value < 0 || value > __optimumSpacing) throw EngineError.invalid();
		return __minimumSpacing = value;
	}

	@:noCompletion private function get_optimumSpacing():Float
	{
		return __optimumSpacing;
	}

	@:noCompletion private function set_optimumSpacing(value:Float):Float
	{
		if (value < __minimumSpacing || value > __maximumSpacing) throw EngineError.invalid();
		return __optimumSpacing = value;
	}
}
#else
typedef SpaceJustifier = flash.text.engine.SpaceJustifier;
#end

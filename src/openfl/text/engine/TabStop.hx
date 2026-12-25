package openfl.text.engine;

#if !flash
import openfl.text.engine._internal.EngineError;

/**
	The TabStop class is a tab stop of a TextBlock: a place on the line to which a tab
	character moves the text after it.

	@see `openfl.text.engine.TextBlock.tabStops`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class TabStop
{
	/**
		How the text stands at the tab stop.

		@default TabAlignment.START
		@throws ArgumentError The value is no constant of TabAlignment (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var alignment(get, set):TabAlignment;

	/**
		The string that is placed at the tab stop with `TabAlignment.DECIMAL`. If it is empty or
		the text does not have it, the text ends at the tab stop.

		@default ""
		@throws TypeError The value is `null` (#2007).
	**/
	public var decimalAlignmentToken(get, set):String;

	/**
		The distance of the tab stop from the start of the line, in pixels.

		@default 0.0
		@throws ArgumentError The value is below 0 (#2004).
	**/
	public var position(get, set):Float;

	@:noCompletion private var __alignment:TabAlignment;
	@:noCompletion private var __decimalAlignmentToken:String;
	@:noCompletion private var __position:Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(TabStop.prototype, {
			"alignment": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alignment (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alignment (v); }")
			},
			"decimalAlignmentToken": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_decimalAlignmentToken (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_decimalAlignmentToken (v); }")
			},
			"position": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_position (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_position (v); }")
			}
		});
	}
	#end

	/**
		Creates a new TabStop object.

		@param alignment             How the text stands at the tab stop.
		@param position              The distance from the start of the line, in pixels.
		@param decimalAlignmentToken The string that is placed at the tab stop with
		                             `TabAlignment.DECIMAL`.

		@throws ArgumentError `alignment` is no constant of TabAlignment (#2008), or `position`
		                      is below 0 (#2004).
	**/
	public function new(alignment:TabAlignment = START, position:Float = 0.0, decimalAlignmentToken:String = "")
	{
		this.alignment = alignment;
		this.position = position;
		this.decimalAlignmentToken = decimalAlignmentToken;
	}

	// Getters & Setters
	@:noCompletion private function get_alignment():TabAlignment
	{
		return __alignment;
	}

	@:noCompletion private function set_alignment(value:TabAlignment):TabAlignment
	{
		if (value != START && value != CENTER && value != END && value != DECIMAL) throw EngineError.constant("alignment", value);
		return __alignment = value;
	}

	@:noCompletion private function get_decimalAlignmentToken():String
	{
		return __decimalAlignmentToken;
	}

	@:noCompletion private function set_decimalAlignmentToken(value:String):String
	{
		if (value == null) throw EngineError.missing("decimalAlignmentToken");
		return __decimalAlignmentToken = value;
	}

	@:noCompletion private function get_position():Float
	{
		return __position;
	}

	@:noCompletion private function set_position(value:Float):Float
	{
		if (value < 0) throw EngineError.invalid();
		return __position = value;
	}
}
#else
typedef TabStop = flash.text.engine.TabStop;
#end

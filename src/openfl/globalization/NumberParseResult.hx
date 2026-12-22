package openfl.globalization;

#if !flash
/**
	A data structure that holds the number found in a string by the
	`NumberFormatter.parse()` method, and the place where it was found.

	@see `openfl.globalization.NumberFormatter.parse()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class NumberParseResult
{
	/**
		The index of the character after the last character of the number in the
		input string, or `0x7fffffff` if no number was found.
	**/
	public var endIndex(get, never):Int;

	/**
		The index of the first character of the number in the input string, or
		`0x7fffffff` if no number was found.
	**/
	public var startIndex(get, never):Int;

	/**
		The number found, or `NaN` if no number was found.
	**/
	public var value(get, never):Float;

	@:noCompletion private var __endIndex:Int;
	@:noCompletion private var __startIndex:Int;
	@:noCompletion private var __value:Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(NumberParseResult.prototype, {
			"endIndex": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_endIndex (); }")
			},
			"startIndex": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_startIndex (); }")
			},
			"value": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_value (); }")
			}
		});
	}
	#end

	/**
		Creates a number parse result object. The `NumberFormatter` class makes
		these objects, so there is seldom a need to.

		@param	value	The number found.
		@param	startIndex	The index of the number's first character.
		@param	endIndex	The index after the number's last character.
	**/
	public function new(?value:Float, startIndex:Int = 0x7fffffff, endIndex:Int = 0x7fffffff)
	{
		__value = value == null ? Math.NaN : value;
		__startIndex = startIndex;
		__endIndex = endIndex;
	}

	// Get & Set Methods
	@:noCompletion private function get_endIndex():Int
	{
		return __endIndex;
	}

	@:noCompletion private function get_startIndex():Int
	{
		return __startIndex;
	}

	@:noCompletion private function get_value():Float
	{
		return __value;
	}
}
#else
typedef NumberParseResult = flash.globalization.NumberParseResult;
#end

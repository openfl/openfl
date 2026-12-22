package openfl.globalization;

#if !flash
/**
	A data structure that holds the amount and the currency read from a string by
	the `CurrencyFormatter.parse()` method.

	@see `openfl.globalization.CurrencyFormatter.parse()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class CurrencyParseResult
{
	/**
		The part of the input string in the place of the currency, a symbol or
		an ISO code. It is empty if the string is a number alone, and if it is
		no amount at all.
	**/
	public var currencyString(get, never):String;

	/**
		The amount, or `NaN` if the string is none.
	**/
	public var value(get, never):Float;

	@:noCompletion private var __currencyString:String;
	@:noCompletion private var __value:Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(CurrencyParseResult.prototype, {
			"currencyString": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_currencyString (); }")
			},
			"value": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_value (); }")
			}
		});
	}
	#end

	/**
		Creates a currency parse result object. The `CurrencyFormatter` class
		makes these objects, so there is seldom a need to.

		@param	value	The amount.
		@param	symbol	The currency's symbol or ISO code.
	**/
	public function new(?value:Float, symbol:String = "")
	{
		__value = value == null ? Math.NaN : value;
		__currencyString = symbol;
	}

	// Get & Set Methods
	@:noCompletion private function get_currencyString():String
	{
		return __currencyString;
	}

	@:noCompletion private function get_value():Float
	{
		return __value;
	}
}
#else
typedef CurrencyParseResult = flash.globalization.CurrencyParseResult;
#end

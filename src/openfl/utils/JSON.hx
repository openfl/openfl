package openfl.utils;

#if !flash
import openfl.utils._internal.JSONParser;

/**
	The JSON class lets applications import and export data using JavaScript
	Object Notation (JSON) format. JSON is an industry-standard data
	interchange format that is described at http://www.json.org.

	As a rule, the JSON class follows the ECMA-262 specification, as
	ActionScript 3.0's JSON class does in Flash Player and AIR, and gives the
	same values and errors on every target:

	- `parse()` throws a SyntaxError (error ID 1132) for text that is not
	JSON, and a TypeError (error ID 1034) when the `reviver` is not a
	function.
	- Numbers are read as ActionScript 3.0 reads them.

	`parse()` gives anonymous objects for JSON objects, Haxe arrays for JSON
	arrays, and Int values for numbers that are whole and fit in an Int.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class JSON
{
	/**
		For a runtime that holds ActionScript 3.0's `undefined` as a value of
		its own: that value. A `reviver` that returns it deletes the property,
		or leaves a hole in an array, where any other value replaces it. When
		`null`, no value is `undefined`.
	**/
	@:noCompletion public static var __undefined:Dynamic = null;

	/**
		For a runtime with an array class of its own: given a Haxe array of
		the elements of a JSON array, gives the array that `parse()` returns in
		its place. The runtime is expected to use the Haxe array as its
		storage, or else to give its live storage through `__arrayElements`.
		When `null`, `parse()` gives Haxe arrays.
	**/
	@:noCompletion public static var __makeArray:Array<Dynamic>->Dynamic = null;

	/**
		For a runtime with an array class of its own: given any value, gives
		the live storage of one of the runtime's arrays, with holes as
		`__undefined`, or `null` for any other value. A `reviver`'s walk reads
		and writes through it.
	**/
	@:noCompletion public static var __arrayElements:Dynamic->Array<Dynamic> = null;

	/**
		Accepts a JSON-formatted String and returns a value that represents
		it. JSON objects, arrays, strings, numbers, Booleans, and null map to
		anonymous objects, arrays, Strings, Int or Float values, Bool values
		and `null`.

		The `reviver` parameter is a function that takes two parameters: a
		key and a value. You can use this function to transform or filter each
		key/value pair as it is parsed. It is called for the deepest values
		first, and last with the key `""` for the whole result, and its `this`,
		where the target has one, is the object or array that holds the key.
		What it returns replaces the value. When `parse()` encounters
		duplicate keys within an object, the duplicate key encountered last
		provides the value.

		@param	text	The JSON string to be parsed.
		@param	reviver	(Optional) A function that transforms each key/value
		pair that is parsed.
		@return	The value that the text represents.
		@throws	SyntaxError	When the text is `null` or is not JSON, with error
		ID 1132.
		@throws	TypeError	When the `reviver` is not `null` and not a
		function, with error ID 1034.
	**/
	public static function parse(text:String, reviver:Dynamic = null):Dynamic
	{
		return JSONParser.parse(text, reviver);
	}

}
#else
typedef JSON = flash.utils.JSON;
#end

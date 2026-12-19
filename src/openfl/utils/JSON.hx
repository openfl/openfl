package openfl.utils;

#if !flash
import openfl.utils._internal.JSONParser;
import openfl.utils._internal.JSONWriter;

/**
	The JSON class lets applications import and export data using JavaScript
	Object Notation (JSON) format. JSON is an industry-standard data
	interchange format that is described at http://www.json.org.

	As a rule, the JSON class follows the ECMA-262 specification, as
	ActionScript 3.0's JSON class does in Flash Player and AIR, and gives the
	same text, values and errors on every target:

	- `parse()` throws a SyntaxError (error ID 1132) for text that is not
	JSON, and a TypeError (error ID 1034) when the `reviver` is not a
	function.
	- `stringify()` throws a TypeError (error ID 1131) when the `replacer` is
	neither an array nor a function, and a TypeError (error ID 1129) when it
	meets a cyclic structure.
	- When `space` is neither a String nor a Number, it is ignored.
	- Besides the fields of anonymous objects, `stringify()` writes the
	readable properties of class instances: their variables first, then their
	getters. It writes a Vector as an array.
	- Some classes have a default encoding of their own, as Flash's
	`toJSON()` methods give it: a Date is written as `Date.toString()` gives
	it in Flash, and a ByteArray, a Dictionary (any Haxe map), an XML object
	and an XMLList object are written as the strings `"ByteArray"`,
	`"Dictionary"`, `"XML"` and `"XMLList"`. An object with a `toJSON()`
	method is written as what that method returns.
	- Numbers are read and written as ActionScript 3.0 reads and writes them,
	so `0.1 + 0.2` is written `0.30000000000000004`, and `NaN` and the
	infinities are written as `null`.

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
		its own: that value. `stringify()` leaves out a property that holds it,
		and writes `null` for it in an array. A `reviver` that returns it
		deletes the property, or leaves a hole in an array, where any other
		value replaces it. It is not a valid `replacer`. When `null`, no value
		is `undefined`.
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
		`__undefined`, or `null` for any other value. `stringify()` writes what
		it gives as a JSON array, a `replacer` may be one, and a `reviver`'s
		walk reads and writes through it.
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

	/**
		Returns a String, in JSON format, that represents a value.

		The `value` parameter is typically an anonymous object or an array,
		but it can also be a String, Bool, number or `null`, an instance of a
		class or a Vector. Functions are left out: a property that holds one is
		not written, and an element of an array that is one is written as
		`null`. When the value itself gives no output, `stringify()` returns
		`null`.

		The optional `replacer` parameter can be either a function or an
		array of strings or numbers. If it is a function, it takes two
		parameters, a key and a value, and what it returns is written in place
		of the value; its `this`, where the target has one, is the object or
		array that holds the key. If it is an array, it lists the names of the
		properties to write, in that order, at every level of objects.

		The optional `space` parameter is a String or number that allows white
		space to be injected into the returned string to improve human
		readability. Entries in generated JSON objects and JSON arrays are
		separated by a gap derived from the `space` parameter. This gap is
		always 0 to 10 characters wide. If `space` is a string, then the
		derived gap is the first ten characters of that string. If `space` is
		a non-negative number _x_, then the gap is _x_ space characters, to a
		maximum of ten spaces.

		@param	value	The value to be converted into a JSON string.
		@param	replacer	(Optional) A function or an array that transforms
		or filters key/value pairs in the output.
		@param	space	(Optional) A string or number that controls added
		white space in the returned String.
		@return	The JSON text, or `null` when the value gives none.
		@throws	TypeError	When the `replacer` is neither `null`, a function
		nor an array, with error ID 1131, or when the value holds a cyclic
		structure, with error ID 1129.
		@throws	ReferenceError	When a `replacer` array names a property that an
		instance of a class does not have, with error ID 1069.
	**/
	public static function stringify(value:Dynamic, replacer:Dynamic = null, space:Dynamic = null):String
	{
		return JSONWriter.stringify(value, replacer, space);
	}
}
#else
typedef JSON = flash.utils.JSON;
#end

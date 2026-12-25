package openfl.utils._internal;

import openfl.errors.StackOverflowError;
import openfl.errors.SyntaxError;
import openfl.errors.TypeError;
import openfl.utils.JSON;

/**
	JSON.parse() as Flash Player and AIR have it: the grammar of ECMA-262
	section 15.12.1 with leading zeros allowed in numbers, only tab, line
	feed, carriage return and space as white space, numbers read as
	ActionScript 3.0 reads them, and error 1132 for anything else.

	The text is read without recursion, so that deep nesting cannot exhaust
	the stack, as it does not in Flash.
**/
@:noCompletion class JSONParser
{
	// the deepest reviver walk, kept well within the stack of every target
	@:noCompletion private static inline var MAX_DEPTH:Int = 1000;

	@:noCompletion private static inline var END:Int = 0;
	@:noCompletion private static inline var STRING:Int = 1;
	@:noCompletion private static inline var NUMBER:Int = 2;
	@:noCompletion private static inline var LITERAL:Int = 3;

	@:noCompletion private var __index:Int;
	@:noCompletion private var __length:Int;
	// The strings of JavaScript and C++ are of UTF-16 units, and hold a surrogate that is not one of a pair
	#if !(js || (cpp && haxe4 && !disable_unicode_strings))
	// a high surrogate given as an escape, waiting for its low surrogate
	@:noCompletion private var __surrogate:Int = -1;
	#end
	@:noCompletion private var __text:String;
	@:noCompletion private var __token:Int;
	@:noCompletion private var __value:Dynamic;

	@:noCompletion private function new(text:String)
	{
		__text = text;
		__index = 0;
		__length = text.length;
	}

	public static function parse(text:String, reviver:Dynamic):Dynamic
	{
		var undefined = JSON.__undefined;
		if (reviver != null && undefined != null && reviver == undefined) reviver = null;
		if (reviver != null && !Reflect.isFunction(reviver))
		{
			throw new TypeError("Error #1034: Type Coercion failed: cannot convert " + __describe(reviver) + " to Function.", 1034);
		}
		var value:Dynamic = text;
		if (value == null || (undefined != null && value == undefined)) throw __syntaxError();
		// a number given as the text through Dynamic reads as ActionScript 3.0
		// writes it, as JSON.parse(1e21) is 1e21
		if (!(value is String)) text = (value is Float) ? AS3Number.toString(value) : Std.string(value);

		var result = new JSONParser(text).__parseText();
		if (reviver == null) return result;

		var holder:Dynamic = {};
		Reflect.setField(holder, "", result);
		return __walk(holder, "", reviver, 0);
	}

	@:noCompletion private static function __describe(value:Dynamic):String
	{
		return (value is String) ? "\"" + value + "\"" : Std.string(value);
	}

	@:noCompletion private static function __syntaxError():SyntaxError
	{
		return new SyntaxError("Error #1132: Invalid JSON parse input.", 1132);
	}

	/**
		The walk of ECMA-262 section 15.12.2: each property is revived after
		its own properties, and the reviver is called with the holder as
		`this`.
	**/
	@:noCompletion private static function __walk(holder:Dynamic, key:String, reviver:Dynamic, depth:Int):Dynamic
	{
		if (depth > MAX_DEPTH) throw new StackOverflowError("Error #1023: Stack overflow occurred.", 1023);

		var value = __read(holder, key);
		var undefined = JSON.__undefined;
		var elements = __elements(value);
		if (elements != null)
		{
			// as in Flash, elements added by the reviver are not walked
			var length = elements.length;
			for (i in 0...length)
			{
				var revived = __walk(value, Std.string(i), reviver, depth + 1);
				elements = __elements(value);
				elements[i] = revived;
			}
		}
		else if (value != null
			&& (undefined == null || value != undefined)
			&& !(value is String)
			&& !(value is Float)
			&& !(value is Bool)
			&& !Reflect.isFunction(value))
		{
			for (field in Reflect.fields(value))
			{
				// as in Flash, a property deleted by the reviver is not walked
				if (!Reflect.hasField(value, field)) continue;
				var revived = __walk(value, field, reviver, depth + 1);
				if (undefined != null && revived == undefined)
				{
					Reflect.deleteField(value, field);
				}
				else
				{
					Reflect.setField(value, field, revived);
				}
			}
		}

		return Reflect.callMethod(holder, reviver, [key, value]);
	}

	@:noCompletion private static function __elements(value:Dynamic):Array<Dynamic>
	{
		var arrayElements = JSON.__arrayElements;
		if (arrayElements != null)
		{
			var elements = arrayElements(value);
			if (elements != null) return elements;
		}
		return (value is Array) ? value : null;
	}

	@:noCompletion private static function __read(holder:Dynamic, key:String):Dynamic
	{
		var elements = __elements(holder);
		if (elements != null)
		{
			var index = Std.parseInt(key);
			// as in Flash, an element the reviver took away reads as null
			return index < elements.length ? elements[index] : null;
		}
		return Reflect.field(holder, key);
	}

	@:noCompletion private function __array(elements:Array<Dynamic>):Dynamic
	{
		var makeArray = JSON.__makeArray;
		return makeArray != null ? makeArray(elements) : elements;
	}

	@:noCompletion private function __code(index:Int):Int
	{
		return StringTools.fastCodeAt(__text, index);
	}

	/**
		Reads the next token into `__token` and `__value`: a punctuation
		character, a string, a number, a literal, or the end of the text.
	**/
	@:noCompletion private function __next():Void
	{
		while (__index < __length)
		{
			var c = __code(__index);
			switch (c)
			{
				case "\t".code, "\n".code, "\r".code, " ".code:
					__index++;

				case ",".code, ":".code, "{".code, "}".code, "[".code, "]".code:
					__index++;
					__token = c;
					return;

				case "\"".code:
					__readString();
					return;

				case "-".code, "0".code, "1".code, "2".code, "3".code, "4".code, "5".code, "6".code, "7".code, "8".code, "9".code:
					__readNumber();
					return;

				case "t".code:
					__readLiteral("true", true);
					return;

				case "f".code:
					__readLiteral("false", false);
					return;

				case "n".code:
					__readLiteral("null", null);
					return;

				default:
					throw __syntaxError();
			}
		}
		__token = END;
	}

	@:noCompletion private function __parseText():Dynamic
	{
		// the open arrays and objects, innermost last, and each object's key
		var containers:Array<Dynamic> = [];
		var keys:Array<String> = [];
		var value:Dynamic = null;

		__next();
		while (true)
		{
			// a value starts here
			switch (__token)
			{
				case "{".code:
					__next();
					if (__token == "}".code)
					{
						__next();
						value = {};
					}
					else
					{
						containers.push({});
						keys.push(__readKey());
						continue;
					}

				case "[".code:
					__next();
					if (__token == "]".code)
					{
						__next();
						value = __array([]);
					}
					else
					{
						var elements:Array<Dynamic> = [];
						containers.push(elements);
						keys.push(null);
						continue;
					}

				case STRING, NUMBER, LITERAL:
					value = __value;
					__next();

				default:
					throw __syntaxError();
			}

			// the value is complete: close every container it completes
			while (true)
			{
				if (containers.length == 0)
				{
					if (__token != END) throw __syntaxError();
					return value;
				}
				var container:Dynamic = containers[containers.length - 1];
				var key = keys[keys.length - 1];
				if (key == null)
				{
					var elements:Array<Dynamic> = container;
					elements.push(value);
					if (__token == ",".code)
					{
						__next();
						break;
					}
					if (__token != "]".code) throw __syntaxError();
					__next();
					value = __array(elements);
				}
				else
				{
					Reflect.setField(container, key, value);
					if (__token == ",".code)
					{
						__next();
						keys[keys.length - 1] = __readKey();
						break;
					}
					if (__token != "}".code) throw __syntaxError();
					__next();
					value = container;
				}
				containers.pop();
				keys.pop();
			}
		}
	}

	/**
		Reads a key and its colon, leaving the token after them.
	**/
	@:noCompletion private function __readKey():String
	{
		if (__token != STRING) throw __syntaxError();
		var key:String = __value;
		__next();
		if (__token != ":".code) throw __syntaxError();
		__next();
		return key;
	}

	@:noCompletion private function __readLiteral(word:String, value:Dynamic):Void
	{
		if (__text.substr(__index, word.length) != word) throw __syntaxError();
		__index += word.length;
		__token = LITERAL;
		__value = value;
	}

	@:noCompletion private function __readDigits():Void
	{
		var start = __index;
		while (__index < __length)
		{
			var c = __code(__index);
			if (c < "0".code || c > "9".code) break;
			__index++;
		}
		if (__index == start) throw __syntaxError();
	}

	@:noCompletion private function __readNumber():Void
	{
		var start = __index;
		if (__code(__index) == "-".code) __index++;
		__readDigits();
		if (__index < __length && __code(__index) == ".".code)
		{
			__index++;
			__readDigits();
		}
		if (__index < __length)
		{
			var c = __code(__index);
			if (c == "e".code || c == "E".code)
			{
				__index++;
				if (__index < __length)
				{
					c = __code(__index);
					if (c == "+".code || c == "-".code) __index++;
				}
				__readDigits();
			}
		}

		var number = AS3Number.parse(__text.substring(start, __index));
		__token = NUMBER;
		__value = number;
		// a whole number in the Int range is an Int, as in Haxe's own parser
		if (number == Math.ffloor(number) && number >= -2147483648 && number <= 2147483647 && (number != 0 || 1 / number > 0))
		{
			__value = Std.int(number);
		}
	}

	@:noCompletion private function __readString():Void
	{
		var buffer:StringBuf = null;
		__index++;
		var start = __index;
		while (true)
		{
			if (__index >= __length) throw __syntaxError();
			var c = __code(__index);
			if (c == "\"".code) break;
			if (c < 0x20) throw __syntaxError();
			if (c != "\\".code)
			{
				__index++;
				continue;
			}

			if (buffer == null) buffer = new StringBuf();
			__addText(buffer, start, __index);
			__index++;
			if (__index >= __length) throw __syntaxError();
			var unit = switch (__code(__index))
			{
				case "\"".code: "\"".code;
				case "/".code: "/".code;
				case "\\".code: "\\".code;
				case "b".code: 8;
				case "f".code: 12;
				case "n".code: 10;
				case "r".code: 13;
				case "t".code: 9;
				case "u".code:
					var value = 0;
					for (i in 1...5)
					{
						var digit = __index + i < __length ? __hexValue(__code(__index + i)) : -1;
						if (digit < 0) throw __syntaxError();
						value = value * 16 + digit;
					}
					__index += 4;
					value;
				default:
					throw __syntaxError();
			}
			__addUnit(buffer, unit);
			__index++;
			start = __index;
		}

		if (buffer == null)
		{
			__value = __text.substring(start, __index);
		}
		else
		{
			__addText(buffer, start, __index);
			#if !(js || (cpp && haxe4 && !disable_unicode_strings))
			__flushSurrogate(buffer);
			#end
			__value = buffer.toString();
		}
		__index++;
		__token = STRING;
	}

	@:noCompletion private function __addText(buffer:StringBuf, start:Int, end:Int):Void
	{
		if (end == start) return;
		#if !(js || (cpp && haxe4 && !disable_unicode_strings))
		__flushSurrogate(buffer);
		#end
		buffer.addSub(__text, start, end - start);
	}

	/**
		Adds a UTF-16 code unit given as an escape. Flash keeps a surrogate
		that is not one of a pair as it is.
	**/
	@:noCompletion private function __addUnit(buffer:StringBuf, unit:Int):Void
	{
		#if (js || (cpp && haxe4 && !disable_unicode_strings))
		buffer.addChar(unit);
		#else
		// a pair of escapes is one character here
		if (unit >= 0xDC00 && unit <= 0xDFFF && __surrogate >= 0)
		{
			__addCode(buffer, 0x10000 + ((__surrogate - 0xD800) << 10) + (unit - 0xDC00));
			__surrogate = -1;
			return;
		}
		__flushSurrogate(buffer);
		if (unit >= 0xD800 && unit <= 0xDBFF)
		{
			__surrogate = unit;
		}
		else
		{
			__addCode(buffer, unit);
		}
		#end
	}

	#if !(js || (cpp && haxe4 && !disable_unicode_strings))
	@:noCompletion private static function __addCode(buffer:StringBuf, code:Int):Void
	{
		#if neko
		// strings are UTF-8 bytes on Neko, where StringBuf.addChar() takes a byte
		if (code < 0x80)
		{
			buffer.addChar(code);
		}
		else if (code < 0x800)
		{
			buffer.addChar(0xC0 | (code >> 6));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		else if (code < 0x10000)
		{
			buffer.addChar(0xE0 | (code >> 12));
			buffer.addChar(0x80 | ((code >> 6) & 0x3F));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		else
		{
			buffer.addChar(0xF0 | (code >> 18));
			buffer.addChar(0x80 | ((code >> 12) & 0x3F));
			buffer.addChar(0x80 | ((code >> 6) & 0x3F));
			buffer.addChar(0x80 | (code & 0x3F));
		}
		#elseif hl
		// a string of HashLink cannot have half of a pair
		buffer.addChar(code >= 0xD800 && code < 0xE000 ? 0xFFFD : code);
		#else
		buffer.addChar(code);
		#end
	}

	@:noCompletion private function __flushSurrogate(buffer:StringBuf):Void
	{
		if (__surrogate >= 0) __addCode(buffer, __surrogate);
		__surrogate = -1;
	}
	#end

	@:noCompletion private static function __hexValue(c:Int):Int
	{
		if (c >= "0".code && c <= "9".code) return c - "0".code;
		if (c >= "a".code && c <= "f".code) return c - "a".code + 10;
		if (c >= "A".code && c <= "F".code) return c - "A".code + 10;
		return -1;
	}
}

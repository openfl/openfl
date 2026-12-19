package;

import openfl.errors.Error;
import openfl.utils.JSON;
import openfl.utils._internal.AS3Number;
import utest.Assert;
import utest.Test;

/**
	Expected values are Flash's: those of Ruffle's json_* tests come from
	Flash Player (their output.txt), the others from AIR 32 (air-oracle), each
	marked where it is used.
**/
class JSONTest extends Test
{
	private static inline var INVALID_INPUT:String = "Error #1132: Invalid JSON parse input.";

	public function teardown():Void
	{
		#if !flash
		JSON.__undefined = null;
		JSON.__makeArray = null;
		JSON.__arrayElements = null;
		#end
	}

	// Ruffle's json_parse, with Flash Player's output

	public function test_parseObject()
	{
		var parsed:Dynamic = JSON.parse('{"test": "value", "another": [1, 2, 3], "example": {"recursive": "test"}}');
		Assert.equals("value", parsed.test);
		Assert.same([1, 2, 3], parsed.another);
		Assert.equals("test", parsed.example.recursive);
	}

	public function test_parseReviverOrder()
	{
		var calls:Array<String> = [];
		var parsed:Dynamic = JSON.parse('{"test": "value", "another": [1, 2, 3], "example": {"recursive": "test"}}', function(key:String, value:Dynamic):Dynamic
		{
			calls.push(key + " " + describe(value));
			return value;
		});

		// Flash Player: every value once, each after the values it holds, the
		// whole result last with the key ""; the order of an object's keys is
		// Flash's hash order, which Haxe targets do not share
		Assert.equals(8, calls.length);
		Assert.equals(" object", calls[7]);
		Assert.isTrue(calls.indexOf("test value") >= 0);
		Assert.isTrue(calls.indexOf("0 1") < calls.indexOf("1 2"));
		Assert.isTrue(calls.indexOf("1 2") < calls.indexOf("2 3"));
		Assert.isTrue(calls.indexOf("2 3") < calls.indexOf("another 1,2,3"));
		Assert.isTrue(calls.indexOf("recursive test") < calls.indexOf("example object"));
		Assert.isTrue(calls.indexOf("example object") >= 0);
		Assert.same([1, 2, 3], parsed.another);
		Assert.equals("test", parsed.example.recursive);
	}

	public function test_parseReviverReplaces()
	{
		var parsed:Dynamic = JSON.parse('{"test": "value", "another": [1, 2, 3], "example": {"recursive": "test"}}', function(key:String, value:Dynamic):Dynamic
		{
			return (value is Int) ? "custom" : value;
		});

		// Flash Player: value custom,custom,custom [object Object] test
		Assert.equals("value", parsed.test);
		Assert.same(["custom", "custom", "custom"], parsed.another);
		Assert.equals("test", parsed.example.recursive);
	}

	// Ruffle's json_parse_errors, with Flash Player's output

	public function test_parseErrors()
	{
		assertSyntaxError(null);
		for (text in [
			"", " ", "?", "-", "=", "+", "x", "{", "}", "{}}", "{}{}", "{null}", "[", "]", "[]]", "undefined", "Null", "NULL"
		])
		{
			assertSyntaxError(text);
		}
	}

	public function test_parseValid()
	{
		Assert.same({}, JSON.parse("{}"));
		Assert.isNull(JSON.parse("null"));
		Assert.same([], JSON.parse("[]"));
		Assert.same([null], JSON.parse("[null]"));
	}

	#if !flash
	public function test_parseUndefinedText()
	{
		// Flash Player: undefined -> SyntaxError #1132, as null
		JSON.__undefined = new Undefined();
		assertSyntaxError(null);
	}
	#end

	// Ruffle's json_parse_numbers, with Flash Player's output: each number
	// read and written back as Flash writes it

	public function test_parseNumbers()
	{
		var cases = [
			["1782219299000", "1782219299000"], ["2147483647", "2147483647"], ["2147483648", "2147483648"], ["-2147483648", "-2147483648"],
			["-2147483649", "-2147483649"], ["0", "0"], ["-0", "0"], ["4294967295", "4294967295"], ["4294967296", "4294967296"], ["-1", "-1"],
			["9007199254740991", "9007199254740991"], ["9007199254740992", "9007199254740992"], ["9007199254740993", "9007199254740992"],
			["-9007199254740991", "-9007199254740991"], ["-9007199254740992", "-9007199254740992"], ["-9007199254740993", "-9007199254740992"],
			["1.7976931348623157e308", "Infinity"], ["1.7976931348623159e308", "Infinity"], ["5e-324", "4.9406564584124654e-324"],
			["1e-400", "0"], ["9223372036854775807", "9223372036854776000"], ["9223372036854775808", "9223372036854776000"],
			["18446744073709551615", "18446744073709552000"], ["18446744073709551616", "18446744073709552000"],
			["-9223372036854775808", "-9223372036854776000"], ["-9223372036854775809", "-9223372036854776000"], ["1.0", "1"],
			["2147483647.0", "2147483647"], ["100.00", "100"], ["1e21", "1e+21"], ["1e2", "100"], ["0.1", "0.1"], ["1.5", "1.5"],
			["16777216", "16777216"], ["16777217", "16777217"], ["3.4028235e38", "3.4028235e+38"], ["3.4028236e38", "3.4028236e+38"],
			["1.1754944e-38", "1.1754943999999998e-38"], ["1.401298464324817e-45", "1.401298464324817e-45"],
			["123456789.123456789", "123456789.12345679"], ["1E5", "100000"], ["1e+5", "100000"], ["1e-5", "0.00001"], ["1e05", "100000"],
			["1.5E+2", "150"], ["2e0", "2"], ["0e10", "0"], ["-1e5", "-100000"], ["-0e0", "0"], ["-5000000000", "-5000000000"], ["01", "1"],
			["007", "7"], ["010", "10"],
			[
				"111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111",
				"1.11111111111111e+275"
			],
			[
				"1.111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111",
				"1.1111111111111105"
			]
		];
		for (item in cases)
		{
			var parsed:Dynamic = JSON.parse('{"t": ' + item[0] + '}');
			Assert.equals(item[1], numberText(parsed.t), item[0]);
		}
	}

	public function test_parseNumberErrors()
	{
		for (text in [
			"+5", "+5.5", ".5", "-.5", "5.", "-5.", "5e", "5e+", "5e-", "0x1F", "0o17", "0b101", "1_000_000", "Infinity", "-Infinity", "NaN",
			"\uFF15", "1 . 5", "1e 5"
		])
		{
			assertSyntaxError('{"t": ' + text + '}');
		}
	}

	// AIR 32 (air-oracle), probes parse_numbers and parse_numbers_edge: Flash's
	// own reading, which is not always the nearest double

	public function test_parseNumbersAsFlashReads()
	{
		var cases = [
			["1.7976931348623158e308", "Infinity"], ["1.797693134862315e308", "Infinity"], ["1.79769313486231e308", "1.79769313486231e+308"],
			["1e308", "1.00000000000000e+308"], ["9e307", "9.00000000000000e+307"], ["2.5e-324", "4.9406564584124654e-324"], ["2e-324", "0"],
			["1e-323", "9.881312916824931e-324"], ["2.2250738585072014e-308", "2.2250738585072004e-308"], ["1e-307", "9.999999999999995e-308"],
			["123456789012345678", "123456789012345680"], ["123456789012345678901234567890", "1.23456789012345e+29"],
			["0.123456789012345678", "0.12345678901234568"], ["9007199254740995", "9007199254740996"], ["0e400", "NaN"], ["0e-400", "0"],
			["1e400", "Infinity"], ["-1e400", "-Infinity"], ["00000000000000001", "1"], ["0000000000000000.1", "0.1"],
			["1.00000000000000000000001", "1.0000000000000002"], ["1.602176634e-19", "1.6021766340000001e-19"],
			["3.14159265358979323846", "3.1415926535897936"], ["1e300", "1.00000000000000e+300"], ["1e-300", "9.999999999999994e-301"],
			["7e-310", "6.999999999999979e-310"], ["1e2147483647", "Infinity"], ["1e2147483648", "0"], ["1e4294967296", "1"],
			["1e4294967297", "10"], ["12345678901234567e300", "Infinity"], ["12345678901234567e309", "12641975194864198000"],
			["1234567890123456e400", "1264197519486419000"], ["1234567890123456789e290", "1.23456789012345e+308"],
			["1234567890123456789e-330", "1.2345678901242477e-312"], ["123456789012345678e-340", "9.881312916824931e-324"],
			["9007199254740993.0", "9007199254740994"], ["4503599627370496.5", "4503599627370497"], ["36028797018963971", "36028797018963970"],
			["2.4703282292062328e-324", "0"], ["9.999999999999999e22", "1e+23"], ["1e-320", "9.99988867182683e-321"],
			["1.23e-315", "1.2300000021344028e-315"], ["1" + zeros(30), "1e+30"], ["0." + zeros(400) + "1", "0"]
		];
		for (item in cases)
		{
			Assert.equals(item[1], numberText(JSON.parse(item[0])), item[0]);
		}
	}

	// AIR 32 (air-oracle), probe parse_grammar

	public function test_parseWhiteSpace()
	{
		// tab, line feed, carriage return and space, and no other
		Assert.equals(1, JSON.parse(" \t\n\r1\r\n\t "));
		for (space in ["\x0C", "\x0B", "\u00A0", "\u2028", "\uFEFF"])
		{
			assertSyntaxError(space + "1");
		}
		assertSyntaxError("1" + String.fromCharCode(0));
	}

	public function test_parseLiterals()
	{
		Assert.isTrue(JSON.parse("true"));
		Assert.isFalse(JSON.parse(" false "));
		Assert.same([true, false, null], JSON.parse("[true,false,null]"));
		for (text in ["truex", "true1", "nul", "nulll", "True", "tru", "fals", "[true false]", "null null"])
		{
			assertSyntaxError(text);
		}
	}

	public function test_parseStrings()
	{
		Assert.equals("abc", JSON.parse('"abc"'));
		Assert.equals("", JSON.parse('""'));
		Assert.equals("A", JSON.parse('"\\u0041"'));
		Assert.equals("\u00E9\u00E9", JSON.parse('"\\u00e9\\u00E9"'));
		Assert.equals("\u00FF", JSON.parse('"\\u00FF"'));
		Assert.equals("/", JSON.parse('"\\/"'));
		Assert.equals("\x08\x0C\n\r\t", JSON.parse('"\\b\\f\\n\\r\\t"'));
		Assert.equals("\"", JSON.parse('"\\""'));
		Assert.equals("\\", JSON.parse('"\\\\"'));
		Assert.equals("x\"y\\z", JSON.parse('"x\\"y\\\\z"'));
		Assert.equals(" ", JSON.parse('" "'));
		Assert.equals("\x7F\u00E9\u2028\u2029", JSON.parse('"\x7F\u00E9\u2028\u2029"'));
		Assert.equals("a" + String.fromCharCode(0) + "b", JSON.parse('"a\\u0000b"'));
		Assert.equals("\u{1F600}", JSON.parse('"\\uD83D\\uDE00"'));
		Assert.equals("\u{1F600}x", JSON.parse('"\u{1F600}x"'));
	}

	#if target.utf16
	public function test_parseLoneSurrogates()
	{
		// AIR 32 (air-oracle): a surrogate given alone as an escape is kept
		var high:String = JSON.parse('"\\ud800"');
		Assert.equals(1, high.length);
		Assert.equals(0xD800, high.charCodeAt(0));
		var low:String = JSON.parse('"\\udc00x"');
		Assert.equals(2, low.length);
		Assert.equals(0xDC00, low.charCodeAt(0));
		var highThenText:String = JSON.parse('"\\ud800x\\ude00"');
		Assert.equals(3, highThenText.length);
		Assert.equals(0xD800, highThenText.charCodeAt(0));
		Assert.equals(0xDE00, highThenText.charCodeAt(2));
	}
	#end

	public function test_parseStringErrors()
	{
		for (text in [
			'"\\u004"', '"\\u00g1"', '"\\x41"', '"\\a"', '"\\\'"', '"\\U0041"', '"\\0"', '"\\v"', '"\\ "', '"\\"', '"a', "'a'", '"\\', '"\\u',
			'"\\u12', '"a"b', '"a" "b"', '"\t"', '"\n"', '"\x01"', '"\x1F"'
		])
		{
			assertSyntaxError(text);
		}
	}

	public function test_parseNumberGrammar()
	{
		Assert.equals(-1, JSON.parse("-01"));
		Assert.equals(0, JSON.parse("00"));
		Assert.equals(1500, JSON.parse("1.5e3"));
		Assert.equals(0.00001, JSON.parse("1e-5"));
		for (text in ["- 1", "1.", ".1", "1e", "1e+", "+1", "0x10", "1.2.3", "1e5e5", "1-1", "1.e5", "1e1.5", "1 .5", "--1", "1e+-1"])
		{
			assertSyntaxError(text);
		}
	}

	public function test_parseIntegers()
	{
		// whole numbers in the Int range are Ints, as Haxe's own parser gives them
		Assert.isTrue((JSON.parse("2147483647") is Int));
		Assert.isTrue((JSON.parse("-2147483648") is Int));
		Assert.isTrue((JSON.parse("1.5e3") is Int));
		Assert.isTrue((JSON.parse("1.5") is Float));
		Assert.equals(2147483648.0, JSON.parse("2147483648"));
		Assert.equals(-2147483649.0, JSON.parse("-2147483649"));
		// AIR 32 (air-oracle): -0 keeps its sign
		var negativeZero:Float = JSON.parse("-0");
		Assert.equals(0, negativeZero);
		Assert.isTrue(1 / negativeZero < 0);
		var zero:Float = JSON.parse("0");
		Assert.isTrue(1 / zero > 0);
	}

	public function test_parseStructures()
	{
		Assert.same([[[]]], JSON.parse("[[[]]]"));
		Assert.same({x: ([1, {y: null}] : Array<Dynamic>)}, JSON.parse('{"x":[1,{"y":null}]}'));
		Assert.same({a: 2}, JSON.parse('{"a":1,"a":2}'));
		Assert.same({b: 3, a: 2}, JSON.parse('{"b":1,"a":2,"b":3}'));
		Assert.same({toString: 1}, JSON.parse('{"toString":1}'));
		var numbered:Dynamic = JSON.parse('{"0":1,"1":2}');
		Assert.equals(1, Reflect.field(numbered, "0"));
		Assert.equals(2, Reflect.field(numbered, "1"));
		var empty:Dynamic = JSON.parse('{"":[]}');
		Assert.same([], Reflect.field(empty, ""));
		for (text in [
			"[1,]", "[,1]", "[1,,2]", "[,]", '{"a":1,}', "{,}", '{"a" 1}', '{"a":}', "{a:1}", "{1:1}", '{"a":1 "b":2}', "[1 2]", "1 2",
			"[] []", "{}x", "1,", "[1]]", '{"a":1}}', '{"a"', '{"a":', '{"a":1', "[1", "[1,", ":", ",", "[:]", '{"a"::1}', '{"a":1:2}', "[1:2]",
			"{true:1}", "{1.5:1}", "{[]:1}", '{{}:1}'
		])
		{
			assertSyntaxError(text);
		}
	}

	public function test_parseDeepNesting()
	{
		// AIR 32 (air-oracle), probe misc: 100000 nested arrays parse
		var open = new StringBuf();
		var close = new StringBuf();
		for (i in 0...100000)
		{
			open.add("[");
			close.add("]");
		}
		var parsed:Array<Dynamic> = JSON.parse(open.toString() + close.toString());
		var depth = 0;
		while (parsed.length > 0)
		{
			parsed = parsed[0];
			depth++;
		}
		Assert.equals(99999, depth);
		assertSyntaxError(open.toString());
	}

	// AIR 32 (air-oracle), probe reviver

	#if !flash
	public function test_reviverDeletes()
	{
		JSON.__undefined = new Undefined();
		var keys:Array<String> = [];
		var parsed:Dynamic = JSON.parse('{"a":1,"b":[10,20,{"c":true}],"d":{"e":"x","f":null},"g":"del","h":[1,2,3]}', function(key:String, value:Dynamic):Dynamic
		{
			keys.push(key);
			if (key == "g") return JSON.__undefined;
			if (key == "1" && value == 2) return JSON.__undefined;
			if (key == "f") return "notnull";
			if (value == 20) return 21;
			return value;
		});
		Assert.equals(15, keys.length);
		Assert.isFalse(Reflect.hasField(parsed, "g"));
		Assert.equals("notnull", parsed.d.f);
		Assert.same(([10, 21, {c: true}] : Array<Dynamic>), parsed.b);
		var h:Array<Dynamic> = parsed.h;
		Assert.equals(3, h.length);
		Assert.equals(JSON.__undefined, h[1]);
	}

	public function test_reviverTopLevelUndefined()
	{
		JSON.__undefined = new Undefined();
		var result:Dynamic = JSON.parse("5", function(key:String, value:Dynamic):Dynamic
		{
			return JSON.__undefined;
		});
		Assert.equals(JSON.__undefined, result);
	}
	#end

	public function test_reviverKeepsNull()
	{
		// without a runtime's undefined, returning null keeps the property
		var parsed:Dynamic = JSON.parse('{"a":1}', function(key:String, value:Dynamic):Dynamic
		{
			return key == "a" ? null : value;
		});
		Assert.isTrue(Reflect.hasField(parsed, "a"));
		Assert.isNull(parsed.a);
		Assert.isNull(JSON.parse('{"a":1}', function(key:String, value:Dynamic):Dynamic
		{
			return null;
		}));
	}

	public function test_reviverVisits()
	{
		var visits:Array<String> = [];
		var grown:Array<Dynamic> = JSON.parse("[1,2]", function(key:String, value:Dynamic):Dynamic
		{
			visits.push(key);
			return key == "0" ? [value, 9] : value;
		});
		Assert.same(["0", "1", ""], visits);
		Assert.same([[1, 9], 2], grown);

		visits = [];
		var removed:Dynamic = JSON.parse('{"a":{"x":1,"y":2,"z":3}}', function(key:String, value:Dynamic):Dynamic
		{
			visits.push(key);
			return value;
		});
		Assert.equals(5, visits.length);
		Assert.equals("", visits[4]);
		Assert.equals("a", visits[3]);
	}

	public function test_reviverErrors()
	{
		// AIR 32 (air-oracle): the reviver's error comes through, and a reviver
		// that is not a function is a coercion error
		var error = catchError(function()
		{
			JSON.parse("1", function(key:String, value:Dynamic):Dynamic
			{
				throw new Error("boom", 77);
			});
		});
		Assert.equals(77, error.errorID);
		#if !flash
		var notFunction = catchError(function() JSON.parse("1", "notfunction"));
		Assert.equals("TypeError", notFunction.name);
		Assert.equals(1034, notFunction.errorID);
		Assert.equals("Error #1034: Type Coercion failed: cannot convert \"notfunction\" to Function.", notFunction.message);
		#end
	}

	private static function assertSyntaxError(text:String, ?pos:haxe.PosInfos):Void
	{
		var error = catchError(function() JSON.parse(text));
		Assert.notNull(error, pos);
		if (error != null)
		{
			Assert.equals("SyntaxError", error.name, pos);
			Assert.equals(1132, error.errorID, pos);
			Assert.equals(INVALID_INPUT, error.message, pos);
		}
	}

	private static function catchError(callback:Void->Void):Error
	{
		try
		{
			callback();
		}
		catch (error:Error)
		{
			return error;
		}
		return null;
	}

	private static function describe(value:Dynamic):String
	{
		if ((value is Array)) return (value : Array<Dynamic>).join(",");
		if (Reflect.isObject(value) && !(value is String)) return "object";
		return Std.string(value);
	}

	private static function numberText(value:Float):String
	{
		if (Math.isNaN(value)) return "NaN";
		if (value == Math.POSITIVE_INFINITY) return "Infinity";
		if (value == Math.NEGATIVE_INFINITY) return "-Infinity";
		return AS3Number.toString(value);
	}

	private static function zeros(count:Int):String
	{
		return StringTools.lpad("", "0", count);
	}
}

private class Undefined
{
	public function new() {}
}

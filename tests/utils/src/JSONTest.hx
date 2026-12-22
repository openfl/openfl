package;

import openfl.errors.Error;
import openfl.geom.Point;
import openfl.utils.ByteArray;
import openfl.utils.Dictionary;
import openfl.utils.JSON;
import openfl.utils.Namespace;
import openfl.utils.QName;
import openfl.Vector;
import openfl.xml.XML;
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
		assertSyntaxError(JSON.__undefined);
	}

	public function test_parseTextOfOtherTypes()
	{
		// AIR 32 (air-oracle), probe reviver: text that is not a String is
		// converted to one, as JSON.parse(123) gives 123
		var number:Dynamic = 123;
		Assert.equals(123, JSON.parse(number));
		var large:Dynamic = 1e21;
		Assert.equals(1e21, JSON.parse(large));
		var boolean:Dynamic = true;
		Assert.isTrue(JSON.parse(boolean));
		// probe open_misc: the text has every digit of the number
		var third:Dynamic = 1 / 3;
		Assert.equals(1 / 3, JSON.parse(third));
		var sum:Dynamic = 0.1 + 0.2;
		Assert.equals("0.30000000000000004", numberText(JSON.parse(sum)));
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

	public function test_parseNumberLimits()
	{
		// AIR 32 (air-oracle), probe open_parse: the exponent wraps at 32 bits,
		// and only a number of more than 15 digits is read as a big integer
		var cases = [
			["1.5e-2147483648", "Infinity"], ["1e-2147483648", "0"], ["1e-2147483649", "Infinity"], ["123456789012345e400", "Infinity"],
			["12345678901234e400", "Infinity"]
		];
		for (item in cases)
		{
			Assert.equals(item[1], numberText(JSON.parse(item[0])), item[0]);
		}
		#if !flash
		// not as AIR, which overruns its buffer here: as many digits as there are
		Assert.equals("Infinity", numberText(JSON.parse(ones(1300))));
		#end
	}

	public function test_parseBigIntegerRounding()
	{
		// AIR 32 (air-oracle), probe rounding: over 15 digits Flash rounds the
		// integer to 53 bits to even, but looks for the bits that break a tie
		// only down to the 32-bit word below the last bit it keeps
		var low = Math.pow(2, 152);
		var high = Math.pow(2, 152) + Math.pow(2, 100);
		// 2^152 + 2^99 + 1: the 1 is below that word, so a tie to even
		Assert.equals(low, JSON.parse("5708990770823840158058443991912681293882589185"));
		// 2^152 + 2^99 + 2^70: the 2^70 is in it, so up
		Assert.equals(high, JSON.parse("5708990770823840158058445172504302011293892608"));
		// 2^152 + 2^99, a tie, to even
		Assert.equals(low, JSON.parse("5708990770823840158058443991912681293882589184"));
		// 2^152 + 2^100 + 2^99, a tie, to even
		Assert.equals(Math.pow(2, 152) + Math.pow(2, 101), JSON.parse("5708990770823841425709044220142082790585794560"));
		// probe open_lowest: 2^84 + 2^31, the same and 1, and one less than it
		Assert.equals(Math.pow(2, 84), JSON.parse("19342813113834068942782464"));
		Assert.equals(Math.pow(2, 84) + Math.pow(2, 32), JSON.parse("19342813113834068942782465"));
		Assert.equals(Math.pow(2, 84), JSON.parse("19342813113834068942782463"));
		// 2^116 + 2^63 and 2^31, below that word, or 2^32, its last bit
		Assert.equals(Math.pow(2, 116), JSON.parse("83076749736557251279859980269780992"));
		Assert.equals(Math.pow(2, 116) + Math.pow(2, 64), JSON.parse("83076749736557251279859982417264640"));
	}

	public function test_parseBigIntegerLimit()
	{
		// AIR 32 (air-oracle), probe words_limit: digits and a power of ten that
		// together need more than the 130 words of Flash's big integers read as NaN
		Assert.equals(Math.POSITIVE_INFINITY, JSON.parse(ones(1200) + "e48"));
		Assert.isTrue(Math.isNaN(JSON.parse(ones(1200) + "e49")));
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

	public function test_parseSurrogateEscapes()
	{
		// a surrogate escape that is not one of a pair is kept, as one UTF-16
		// unit where strings are UTF-16 and as its three UTF-8 bytes on Neko
		var unit = #if target.utf16 1 #else 3 #end;
		Assert.equals(unit, (JSON.parse('"\\ud83d"') : String).length);
		Assert.equals(unit + 1, (JSON.parse('"\\ud83dx"') : String).length);
		Assert.equals(unit + 1, (JSON.parse('"\\ud83d\\u0041"') : String).length);
		Assert.equals(unit, (JSON.parse('"\\ude00"') : String).length);
		Assert.equals(2 * unit, (JSON.parse('"\\ud83d\\ud83d"') : String).length);
		Assert.equals(unit + #if target.utf16 2 #else 4 #end, (JSON.parse('"\\ud83d\\ud83d\\ude00"') : String).length);
		Assert.equals("x" + JSON.parse('"\\ud83d\\ude00"'), JSON.parse('"x\\ud83d\\ude00"'));
	}

	public function test_parseEscapeLimits()
	{
		// AIR 32 (air-oracle), probe open_parse: the first and last characters
		// of each length in UTF-8 and UTF-16, and the first and last hex digits
		Assert.equals("\u007F\u0080\u07FF\u0800\uFFFF", JSON.parse('"\\u007f\\u0080\\u07ff\\u0800\\uffff"'));
		Assert.equals("\u{10000}\u{10FFFF}", JSON.parse('"\\ud800\\udc00\\udbff\\udfff"'));
		Assert.equals("\uD7FF\uE000", JSON.parse('"\\ud7ff\\ue000"'));
		Assert.equals("\uAAFF\uAF90", JSON.parse('"\\uaafF\\uAF90"'));
		// only a high surrogate makes a pair with a low one
		var low:String = JSON.parse('"\\udc00"');
		Assert.equals("A" + low, JSON.parse('"\\u0041\\udc00"'));
		Assert.equals("\uE000" + low, JSON.parse('"\\ue000\\udc00"'));
	}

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
		#if !js
		// `is` takes a whole Float for an Int, its type does not
		for (text in ["2147483647", "-2147483648", "1.5e3", "0", "5", "-5"])
		{
			Assert.same(Type.ValueType.TInt, Type.typeof(JSON.parse(text)), text);
		}
		#end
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
			"{true:1}", "{1.5:1}", "{[]:1}", '{{}:1}', '{"a",1}', '{"a","b":1}', '{"a"{"b":1}'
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
		Assert.equals('{"a":1,"b":[10,21,{"c":true}],"d":{"e":"x","f":"notnull"},"h":[1,null,3]}', sorted(parsed));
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

	#if !flash
	public function test_reviverChangesHolder()
	{
		// AIR 32 (air-oracle), probe open_misc: an element the reviver took
		// away is revived as null, and a property it deleted is not revived
		JSON.__undefined = new Undefined();
		var made:Array<RuntimeArray> = [];
		JSON.__makeArray = function(elements:Array<Dynamic>):Dynamic
		{
			made.push(new RuntimeArray(elements));
			return made[made.length - 1];
		};
		JSON.__arrayElements = function(value:Dynamic):Array<Dynamic> return (value is RuntimeArray) ? (value : RuntimeArray).elements : null;
		var visits:Array<String> = [];
		JSON.parse("[1,2,3]", function(key:String, value:Dynamic):Dynamic
		{
			visits.push(key + "=" + ((value is RuntimeArray) ? "array" : Std.string(value)));
			if (key == "0") made[0].elements.pop();
			return value;
		});
		Assert.same(["0=1", "1=2", "2=null", "=array"], visits);

		made = [];
		visits = [];
		JSON.parse('[{"a":1,"b":2}]', function(key:String, value:Dynamic):Dynamic
		{
			visits.push(key);
			if (key == "a") Reflect.deleteField(made[0].elements[0], "b");
			if (key == "b") Reflect.deleteField(made[0].elements[0], "a");
			return value;
		});
		Assert.equals(3, visits.length);
		Assert.same(["0", ""], visits.slice(1));
	}

	public function test_reviverUndefined()
	{
		// AIR 32 (air-oracle), probe open_misc: undefined for the reviver is as none
		JSON.__undefined = new Undefined();
		Assert.same([1], JSON.parse("[1]", JSON.__undefined));

		// the walk does not look inside the runtime's undefined
		var visits:Array<String> = [];
		JSON.__makeArray = function(elements:Array<Dynamic>):Dynamic return new RuntimeArray([JSON.__undefined]);
		JSON.__arrayElements = function(value:Dynamic):Array<Dynamic> return (value is RuntimeArray) ? (value : RuntimeArray).elements : null;
		JSON.parse("[1]", function(key:String, value:Dynamic):Dynamic
		{
			visits.push(key);
			return value;
		});
		Assert.same(["0", ""], visits);
	}
	#end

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
		Assert.equals("Error #1034: Type Coercion failed: cannot convert 5 to Function.", catchError(function() JSON.parse("1", 5)).message);
		Assert.equals("Error #1034: Type Coercion failed: cannot convert true to Function.", catchError(function() JSON.parse("1", true)).message);
		#end
	}

	public function test_reviverDepth()
	{
		// the walk recurses, and stops with Flash's stack overflow error past
		// 1000 levels, well within the stack of every target
		var revive = function(key:String, value:Dynamic):Dynamic return value;
		Assert.notNull(JSON.parse(nested(1000), revive));
		#if flash
		// Flash goes on for as long as its stack lasts
		var error = catchError(function() JSON.parse(nested(100000), revive));
		#else
		var error = catchError(function() JSON.parse(nested(1001), revive));
		#end
		Assert.notNull(error);
		#if !flash
		// Flash's own has no number when Haxe code catches it
		Assert.equals(1023, error.errorID);
		Assert.equals("Error #1023: Stack overflow occurred.", error.message);
		var objects = StringTools.rpad("", '{"a":', 5 * 1001) + "1" + StringTools.rpad("", "}", 1001);
		Assert.equals(1023, catchError(function() JSON.parse(objects, revive)).errorID);
		#end
		// without a reviver there is no limit
		Assert.notNull(JSON.parse(nested(5000)));
	}

	// Ruffle's json_stringify, with Flash Player's output

	public function test_stringifyRuffle()
	{
		#if !flash
		JSON.__undefined = new Undefined();
		#end
		var obj:Dynamic = {
			toJSON: function(key:String):Dynamic
			{
				return {e: "test"};
			}
		};
		var test:Dynamic = {
			a: "b",
			c: 2,
			d: [1, 2, 3],
			e: {
				f: #if flash null #else JSON.__undefined #end,
				g: null,
				h: "i"
			},
			j: obj,
			k: 5.3
		};
		#if flash
		Reflect.deleteField(test.e, "f");
		#end

		var plain = JSON.stringify(test);
		Assert.equals(75, plain.length);
		checkRuffleProperties(plain, "b", "i");

		var replaced = JSON.stringify(test, function(key:String, value:Dynamic):Dynamic
		{
			return (value == "b" || value == "i") ? "replacement" : value;
		});
		Assert.equals(95, replaced.length);
		checkRuffleProperties(replaced, "replacement", "replacement");

		var spaced = JSON.stringify(test, null, 1);
		Assert.equals(121, spaced.length);
		checkRuffleProperties(spaced, "b", "i");

		var clamped = JSON.stringify(test, null, 20);
		Assert.equals(310, clamped.length);
		checkRuffleProperties(clamped, "b", "i");

		Assert.equals(226, JSON.stringify(test, null, "custom").length);
		Assert.equals(16, JSON.stringify(test, ["a", "e", "f"]).length);
	}

	public function test_stringifySealedClass()
	{
		// Flash Player: any order of the variables, the getter last
		var text = JSON.stringify(new SealedClass("Hello", true));
		text = StringTools.replace(text, '"prop1":"Hello"', "1");
		text = StringTools.replace(text, '"prop2":true', "2");
		text = StringTools.replace(text, '"MY_CONST":"Const val"', "3");
		text = StringTools.replace(text, '"myGetter":"Getter value"', "g");
		Assert.isTrue(["{1,2,3,g}", "{1,3,2,g}", "{2,1,3,g}", "{2,3,1,g}", "{3,1,2,g}", "{3,2,1,g}"].indexOf(text) >= 0, text);
	}

	#if !flash
	public function test_stringifyDynamicClass()
	{
		// Flash Player: the variables and the added properties, in any order;
		// Haxe classes take new properties on Neko and JavaScript, not on C++
		var dynamicObject = new DynamicClass("Dynamic", false);
		#if cpp
		Assert.isTrue(['{"prop1":"Dynamic","prop2":false}', '{"prop2":false,"prop1":"Dynamic"}'].indexOf(JSON.stringify(dynamicObject)) >= 0);
		return;
		#end
		Reflect.setField(dynamicObject, "dyn1", "Dyn prop");
		var text = JSON.stringify(dynamicObject);
		text = StringTools.replace(text, '"prop1":"Dynamic"', "1");
		text = StringTools.replace(text, '"prop2":false', "2");
		text = StringTools.replace(text, '"dyn1":"Dyn prop"', "3");
		Assert.isTrue(["{1,2,3}", "{1,3,2}", "{2,1,3}", "{2,3,1}", "{3,1,2}", "{3,2,1}"].indexOf(text) >= 0, text);
	}

	// Ruffle's json_stringify_order, with Flash Player's output

	public function test_stringifyOrder()
	{
		var struct = new Struct();
		#if cpp
		Assert.equals('{"sX":X,"sX":X,"sX":X,"sX":X,"sX":X,"sX":X,"mX":X,"mX":X,"mX":X}', ~/[0-9]/g.replace(JSON.stringify(struct), "X"));
		#else
		Reflect.setField(struct, "d1", 0);
		Reflect.setField(struct, "d3", 0);
		Reflect.setField(struct, "d2", 0);
		var text = ~/[0-9]/g.replace(JSON.stringify(struct), "X");
		Assert.equals('{"sX":X,"sX":X,"sX":X,"sX":X,"sX":X,"sX":X,"mX":X,"mX":X,"mX":X,"dX":X,"dX":X,"dX":X}', text);
		#end
	}
	#end

	// Ruffle's json_stringify_function, with Flash Player's output

	public function test_stringifyFunctions()
	{
		var escape = function(value:String):String return value;
		var method = test_stringifyFunctions;
		#if !flash
		// a class is written as Flash writes one: its prototype, an empty object
		Assert.equals('{"prototype":{}}', JSON.stringify(Point));
		Assert.equals('{"a":{"prototype":{}}}', JSON.stringify({a: Point}));
		#end
		Assert.isNull(JSON.stringify(escape));
		Assert.isNull(JSON.stringify(method));
		Assert.equals("{}", JSON.stringify({a: escape}));
		Assert.equals("{}", JSON.stringify({a: method}));
		Assert.equals('{"b":true}', JSON.stringify({a: escape, b: true}));
		Assert.equals('{"b":true}', JSON.stringify({a: method, b: true}));
		Assert.equals("[1,null,3]", JSON.stringify(([1, escape, 3] : Array<Dynamic>)));
		Assert.equals("[1,null,3]", JSON.stringify(([1, method, 3] : Array<Dynamic>)));
	}

	// Ruffle's json_errors, with Flash Player's output

	public function test_stringifyErrors()
	{
		var recursive:Dynamic = {a: 8};
		recursive.self = recursive;
		var invalid = catchError(function() JSON.parse("{"));
		Assert.equals("SyntaxError|1132", invalid.name + "|" + invalid.errorID);
		var cycle = catchError(function() JSON.stringify(recursive));
		Assert.equals("TypeError|1129", cycle.name + "|" + cycle.errorID);
		Assert.equals("Error #1129: Cyclic structure cannot be converted to JSON string.", cycle.message);
		var replacer = catchError(function() JSON.stringify({a: 8}, 5));
		Assert.equals("TypeError|1131", replacer.name + "|" + replacer.errorID);
		Assert.equals("Error #1131: Replacer argument to JSON stringifier must be an array or a two parameter function.", replacer.message);
		var both = catchError(function() JSON.stringify(recursive, 5));
		Assert.equals("TypeError|1131", both.name + "|" + both.errorID);
		var objectReplacer = catchError(function() JSON.stringify(recursive, {}));
		Assert.equals("TypeError|1131", objectReplacer.name + "|" + objectReplacer.errorID);
		Assert.equals("{}", JSON.stringify(recursive, ["somethingElse"]));
		var withNull = catchError(function() JSON.stringify(recursive, null));
		Assert.equals("TypeError|1129", withNull.name + "|" + withNull.errorID);
		Assert.equals('{"a":8}', JSON.stringify({a: 8}, null));
		#if !flash
		JSON.__undefined = new Undefined();
		var undefinedReplacer = catchError(function() JSON.stringify({a: 8}, JSON.__undefined));
		Assert.equals("TypeError|1131", undefinedReplacer.name + "|" + undefinedReplacer.errorID);
		#end
	}

	// AIR 32 (air-oracle), probe stringify_basic

	public function test_stringifyPrimitives()
	{
		Assert.equals("null", JSON.stringify(null));
		Assert.equals("true", JSON.stringify(true));
		Assert.equals("false", JSON.stringify(false));
		Assert.equals("5", JSON.stringify(5));
		Assert.equals("-5", JSON.stringify(-5));
		Assert.equals("0", JSON.stringify(-0.0));
		Assert.equals("null", JSON.stringify(Math.NaN));
		Assert.equals("null", JSON.stringify(Math.POSITIVE_INFINITY));
		Assert.equals("null", JSON.stringify(Math.NEGATIVE_INFINITY));
		Assert.equals('"abc"', JSON.stringify("abc"));
		Assert.equals('""', JSON.stringify(""));
		Assert.equals("4294967295", JSON.stringify(4294967295.0));
		Assert.equals("-2147483648", JSON.stringify(-2147483648));
		Assert.equals('[1,"a",null,true,null]', JSON.stringify(([1, "a", null, true, Math.NaN] : Array<Dynamic>)));
		Assert.equals('{"a":1}', JSON.stringify({a: 1}));
		Assert.equals('[[],{},[[]],[{}]]', JSON.stringify(([[], {}, [[]], [{}]] : Array<Dynamic>)));
	}

	#if !flash
	public function test_stringifyUndefined()
	{
		JSON.__undefined = new Undefined();
		var undefined = JSON.__undefined;
		Assert.isNull(JSON.stringify(undefined));
		Assert.equals('{"b":2,"d":null,"e":null}', sorted({a: undefined, b: 2, d: Math.NaN, e: null}));
		Assert.equals("[null,1]", JSON.stringify(([undefined, 1] : Array<Dynamic>)));
		Assert.equals("{}", JSON.stringify({a: undefined}, null, 2));
		Assert.equals("[\n  null,\n  null\n]", JSON.stringify(([undefined, function() {}] : Array<Dynamic>), null, 2));
	}
	#end

	public function test_stringifyEscapes()
	{
		var text = new StringBuf();
		for (i in 0...0x30)
		{
			text.addChar(i);
		}
		text.add("\\\"/\x7F\u00E9\u2028\u2029\uFFFF");
		Assert.equals("\"\\u0000\\u0001\\u0002\\u0003\\u0004\\u0005\\u0006\\u0007\\b\\t\\n\\u000b\\f\\r\\u000e\\u000f\\u0010\\u0011"
			+ "\\u0012\\u0013\\u0014\\u0015\\u0016\\u0017\\u0018\\u0019\\u001a\\u001b\\u001c\\u001d\\u001e\\u001f !\\\"#$%&'()*+,-./\\\\\\\"/\x7F\u00E9\u2028\u2029\uFFFF\"",
			JSON.stringify(text.toString()));
		Assert.equals('"\u{1F600}"', JSON.stringify("\u{1F600}"));
		Assert.equals('{"\\n":2,"a\\"b":1}', sorted(JSON.parse('{"a\\"b":1,"\\n":2}')));
	}

	#if target.utf16
	public function test_stringifyLoneSurrogates()
	{
		// AIR 32 (air-oracle): a surrogate that is not one of a pair is written as U+FFFD
		Assert.equals('"\uFFFD"', JSON.stringify(String.fromCharCode(0xD800)));
		Assert.equals('"\uFFFDx"', JSON.stringify(String.fromCharCode(0xDC00) + "x"));
		Assert.equals('"a\uFFFD"', JSON.stringify("a" + String.fromCharCode(0xD83D)));
		Assert.equals('"\uFFFD\u{10000}"', JSON.stringify(String.fromCharCode(0xD800) + String.fromCharCode(0xD800) + String.fromCharCode(0xDC00)));
		Assert.equals('"\uFFFD\uFFFD"', JSON.stringify(String.fromCharCode(0xDC00) + String.fromCharCode(0xD800)));
		Assert.equals('"\uFFFDa"', JSON.stringify(String.fromCharCode(0xD800) + "a"));
	}
	#end

	public function test_stringifyCycles()
	{
		var cyclic:Dynamic = {};
		cyclic.self = cyclic;
		Assert.equals(1129, catchError(function() JSON.stringify(cyclic)).errorID);
		var array:Array<Dynamic> = [1];
		array.push(array);
		Assert.equals(1129, catchError(function() JSON.stringify(array)).errorID);
		var deep:Dynamic = {a: {b: {}}};
		deep.a.b.c = deep.a;
		Assert.equals(1129, catchError(function() JSON.stringify(deep)).errorID);
		// the same object twice is no cycle
		var same = {x: 1};
		Assert.equals('{"a":{"x":1},"b":{"x":1},"c":[{"x":1},{"x":1}]}', sorted({a: same, b: same, c: ([same, same] : Array<Dynamic>)}));
		Assert.equals("{}", JSON.stringify(cyclic, ["x"]));
		Assert.equals("{}", JSON.stringify(cyclic, function(key:String, value:Dynamic):Dynamic
		{
			return key == "self" ? function() {} : value;
		}));
		// a toJSON() that gives back an object that holds it
		var inner:Dynamic = {x: 1};
		var holder:Dynamic = {a: inner};
		inner.toJSON = function(key:String):Dynamic return holder;
		Assert.equals(1129, catchError(function() JSON.stringify(holder)).errorID);
	}

	public function test_stringifyDepth()
	{
		// the writer recurses, and stops with Flash's stack overflow error past
		// 1000 levels (AIR 32 gives #1023 for 100000), well within the stack of
		// every target
		var text = nested(999);
		Assert.equals(text, JSON.stringify(JSON.parse(text)));
		#if flash
		// Flash goes on for as long as its stack lasts
		var error = catchError(function() JSON.stringify(JSON.parse(nested(100000))));
		#else
		var error = catchError(function() JSON.stringify(JSON.parse(nested(1000))));
		#end
		Assert.notNull(error);
		#if !flash
		// Flash's own has no number when Haxe code catches it
		Assert.equals(1023, error.errorID);
		Assert.equals("Error #1023: Stack overflow occurred.", error.message);
		#end
	}

	// AIR 32 (air-oracle), probe stringify_space

	public function test_stringifySpace()
	{
		var value:Dynamic = {a: ([1, {b: 2}] : Array<Dynamic>)};
		var none = '{"a":[1,{"b":2}]}';
		var two = '{\n  "a": [\n    1,\n    {\n      "b": 2\n    }\n  ]\n}';
		var ten = '{\n          "a": [\n                    1,\n                    {\n                              "b": 2\n                    }\n          ]\n}';
		Assert.equals(none, JSON.stringify(value, null, 0));
		Assert.equals('{\n "a": [\n  1,\n  {\n   "b": 2\n  }\n ]\n}', JSON.stringify(value, null, 1));
		Assert.equals(two, JSON.stringify(value, null, 2));
		Assert.equals(two, JSON.stringify(value, null, 2.9));
		Assert.equals(ten, JSON.stringify(value, null, 10));
		Assert.equals(ten, JSON.stringify(value, null, 11));
		Assert.equals(ten, JSON.stringify(value, null, 100));
		Assert.equals(ten, JSON.stringify(value, null, Math.POSITIVE_INFINITY));
		Assert.equals('{\n         "a": [\n                  1,\n                  {\n                           "b": 2\n                  }\n         ]\n}',
			JSON.stringify(value, null, 9.99));
		for (space in ([-1, -5, Math.NaN, Math.NEGATIVE_INFINITY, 0.5, -0.0, "", true, false, {}, null, [1, 2]] : Array<Dynamic>))
		{
			Assert.equals(none, JSON.stringify(value, null, space));
		}
		Assert.equals('{\nab"a": [\nabab1,\nabab{\nababab"b": 2\nabab}\nab]\n}', JSON.stringify(value, null, "ab"));
		Assert.equals('{\n\t"a": [\n\t\t1,\n\t\t{\n\t\t\t"b": 2\n\t\t}\n\t]\n}', JSON.stringify(value, null, "\t"));
		Assert.equals("[\nabcdefghij1\n]", JSON.stringify([1], null, "abcdefghijklmn"));
		Assert.equals("[\n1234567890[]\n]", JSON.stringify(([[]] : Array<Dynamic>), null, "1234567890"));
		Assert.equals('{\n "a": {},\n "b": []\n}', JSON.stringify({a: {}, b: []}, ["a", "b"], " "));
		Assert.equals("[\n  1,\n  [\n    2,\n    []\n  ],\n  {}\n]", JSON.stringify(([1, ([2, []] : Array<Dynamic>), {}] : Array<Dynamic>), null, 2));
		Assert.equals("5", JSON.stringify(5, null, 2));
		Assert.equals("[]", JSON.stringify([], null, 2));
		Assert.equals("{}", JSON.stringify({}, null, 2));
	}

	// AIR 32 (air-oracle), probe stringify_replacer

	public function test_stringifyReplacerFunction()
	{
		var calls:Array<String> = [];
		var value:Dynamic = {b: ([1, 2, {c: 3}] : Array<Dynamic>), d: {e: 6}};
		var text = JSON.stringify(value, function(key:String, item:Dynamic):Dynamic
		{
			calls.push(key);
			if (key == "e") return function() {};
			if (item == 2) return function() {};
			if (item == 3) return "three";
			return item;
		});
		Assert.equals("", calls[0]);
		Assert.equals(8, calls.length);
		Assert.isTrue(calls.indexOf("0") < calls.indexOf("1"));
		Assert.isTrue(calls.indexOf("b") < calls.indexOf("0"));
		Assert.isTrue(calls.indexOf("c") > calls.indexOf("2"));
		Assert.equals('{"b":[1,null,{"c":"three"}],"d":{}}', sortedText(text));
		Assert.isNull(JSON.stringify(value, function(key:String, item:Dynamic):Dynamic
		{
			return function() {};
		}));
		Assert.equals("[1,2]", JSON.stringify(value, function(key:String, item:Dynamic):Dynamic
		{
			return key == "" ? [1, 2] : item;
		}));
		var thrown = catchError(function() JSON.stringify(value, function(key:String, item:Dynamic):Dynamic
		{
			throw new Error("rep", 55);
		}));
		Assert.equals(55, thrown.errorID);
	}

	public function test_stringifyToJSONOrder()
	{
		var order:Array<String> = [];
		JSON.stringify({
			x: {
				toJSON: function(key:String):Dynamic
				{
					order.push("toJSON " + key);
					return {y: 1};
				}
			}
		}, function(key:String, item:Dynamic):Dynamic
		{
			order.push("replacer " + key + " " + (Reflect.isObject(item) && Reflect.hasField(item, "y") ? "fromToJSON" : "other"));
			return item;
		});
		Assert.same(["replacer  other", "toJSON x", "replacer x fromToJSON", "replacer y other"], order);
	}

	public function test_stringifyReplacerArray()
	{
		var value:Dynamic = {
			a: 1,
			b: 2,
			d: {a: 3, e: 4, d: 5},
			arr: [{a: 6, b: 7}]
		};
		Reflect.setField(value, "1", "one");
		Reflect.setField(value, "1.5", "onehalf");
		Reflect.setField(value, "0", "zero");
		Assert.equals('{"a":1,"d":{"a":3,"d":5}}', JSON.stringify(value, ["a", "d"]));
		Assert.equals('{"d":{"d":5,"a":3},"a":1}', JSON.stringify(value, ["d", "a"]));
		Assert.equals('{"a":1,"d":{"e":4,"a":3,"d":5}}', JSON.stringify(value, ["e", "a", "d"]));
		Assert.equals('{"1":"one","b":2}', JSON.stringify(value, ([1, "b"] : Array<Dynamic>)));
		Assert.equals('{"a":1,"d":{"a":3,"d":5}}', JSON.stringify(value, ["a", "a", "d"]));
		Assert.equals('{"a":1,"d":{"a":3,"d":5}}', JSON.stringify(value, ([true, null, {}, "a", "d"] : Array<Dynamic>)));
		Assert.equals("{}", JSON.stringify(value, []));
		Assert.equals('{"0":"zero","1":"one"}', JSON.stringify(value, ["0", "1"]));
		Assert.equals('{"1.5":"onehalf"}', JSON.stringify(value, ([1.5, "x"] : Array<Dynamic>)));
		Assert.equals('{"arr":[{"a":6}],"a":1}', JSON.stringify(value, ["arr", "a"]));
		Assert.equals('[{"a":1},[{"a":3}]]', JSON.stringify(([{a: 1, b: 2}, [{a: 3, b: 4}]] : Array<Dynamic>), ["a"]));
		Assert.equals('{"a":1}', JSON.stringify({a: 1}, ["a", "zz"]));
		// AIR 32 (air-oracle), probe misc: numbers as Flash writes them
		var numbers:Dynamic = {};
		for (key in ["1e+21", "0.1", "100", "0", "NaN", "1e-7"])
		{
			Reflect.setField(numbers, key, key);
		}
		Assert.equals('{"1e+21":"1e+21","0.1":"0.1","100":"100","0":"0","NaN":"NaN","1e-7":"1e-7"}',
			JSON.stringify(numbers, ([1e21, 0.1, 100, -0.0, 0, Math.NaN, 1e-7] : Array<Dynamic>)));
	}

	public function test_stringifyInfiniteNames()
	{
		// AIR 32 (air-oracle), probe open_misc
		var value:Dynamic = {a: 3};
		Reflect.setField(value, "Infinity", 1);
		Reflect.setField(value, "-Infinity", 2);
		Assert.equals('{"Infinity":1,"-Infinity":2}', JSON.stringify(value, [Math.POSITIVE_INFINITY, Math.NEGATIVE_INFINITY]));
	}

	public function test_stringifyInvalidReplacers()
	{
		var replacers:Array<Dynamic> = [1, "x", {}, true, Date.fromTime(0), 0, ""];
		#if !openfljs
		// there a Vector is a JavaScript Array, and cannot be told from one
		replacers.push(new Vector<String>());
		#end
		for (replacer in replacers)
		{
			var error = catchError(function() JSON.stringify({a: 1}, replacer));
			Assert.equals(1131, error.errorID);
		}
	}

	// AIR 32 (air-oracle), probe stringify_tojson

	public function test_stringifyToJSON()
	{
		var keys:Array<String> = [];
		var value:Dynamic = {v: 9};
		value.toJSON = function(key:String):Dynamic
		{
			keys.push(key);
			return "T" + key;
		};
		Assert.equals('"T"', JSON.stringify(value));
		Assert.equals('{"a":"Ta"}', JSON.stringify({a: value}));
		Assert.equals('["T0","T1"]', JSON.stringify(([value, value] : Array<Dynamic>)));
		Assert.same(["", "a", "0", "1"], keys);
		Assert.equals('{"a":{"b":1,"toJSON":5}}', JSON.stringify({a: {toJSON: 5, b: 1}}, ["a", "b", "toJSON"]));
		Assert.equals('{"a":{"z":[1]}}', JSON.stringify({a: {toJSON: function(key:String):Dynamic return {z: [1]}}}));
		Assert.equals('{"b":1}', JSON.stringify({a: {toJSON: function(key:String):Dynamic return function() {}}, b: 1}));
		Assert.equals('{"w":"custom w"}', JSON.stringify({w: new WithToJSON()}));
		var thrown = catchError(function() JSON.stringify({toJSON: function(key:String):Dynamic throw new Error("tj", 66)}));
		Assert.equals(66, thrown.errorID);
	}

	public function test_stringifyBuiltIns()
	{
		var bytes = new ByteArray();
		bytes.writeUTF("hi");
		Assert.equals('"ByteArray"', JSON.stringify(bytes));
		var dictionary = new Dictionary<String, Int>();
		dictionary["a"] = 1;
		Assert.equals('{"d":"Dictionary"}', JSON.stringify({d: dictionary}));
		var xml = new XML("<a><b>1</b></a>");
		Assert.equals('"XML"', JSON.stringify(xml));
		Assert.equals('{"x":"XML"}', JSON.stringify({x: xml}));
		Assert.equals('"XMLList"', JSON.stringify(xml.child("b")));
		// the default encoding comes before the replacer, as a toJSON() does
		Assert.equals('"dictionary"', JSON.stringify(dictionary, function(key:String, item:Dynamic):Dynamic
		{
			return (item is String) ? (item : String).toLowerCase() : item;
		}));
		#if !flash
		Assert.isNull(JSON.stringify(new Namespace("p", "http://x")));
		Assert.equals('{"b":1}', JSON.stringify({a: new Namespace("p", "http://x"), b: 1}));
		#end
		Assert.equals('{"localName":"n","uri":"http://x"}', sortedText(JSON.stringify(new QName("http://x", "n"))));
	}

	public function test_stringifyDates()
	{
		// AIR 32 (air-oracle): Date.toString(), as Date's toJSON() gives it,
		// "Sat Feb 3 04:05:06 GMT-0500 2001" where the time zone is 5 hours west
		var date = new Date(2001, 1, 3, 4, 5, 6);
		var text:String = JSON.parse(JSON.stringify(date));
		var pattern = ~/^Sat Feb 3 04:05:06 GMT[+-][0-9]{4} 2001$/;
		Assert.isTrue(pattern.match(text), text);
		var offset = -date.getTimezoneOffset();
		var zone = (offset < 0 ? "-" : "+") + StringTools.lpad(Std.string(Std.int(Math.abs(offset) / 60)), "0", 2)
			+ StringTools.lpad(Std.string(Std.int(Math.abs(offset) % 60)), "0", 2);
		Assert.equals("Sat Feb 3 04:05:06 GMT" + zone + " 2001", text);
		var late:String = JSON.parse(JSON.stringify(new Date(1999, 11, 31, 23, 59, 59)));
		Assert.isTrue(StringTools.startsWith(late, "Fri Dec 31 23:59:59 GMT"), late);
	}

	public function test_stringifyDateNames()
	{
		// AIR 32 (air-oracle), probe open_misc: each month, every day of the
		// week, and hours, minutes and seconds of two digits
		var expected = [
			"Wed Jan 10", "Sun Feb 11", "Mon Mar 12", "Fri Apr 13", "Mon May 14", "Fri Jun 15", "Mon Jul 16", "Fri Aug 17", "Tue Sep 18", "Fri Oct 19",
			"Tue Nov 20", "Fri Dec 21", "Thu Jan 10", "Sat Feb 9"
		];
		for (i in 0...expected.length)
		{
			var date = i < 12 ? new Date(2001, i, 10 + i, 10, 10, 10) : new Date(2002, i - 12, 22 - i, 10, 10, 10);
			var text:String = JSON.parse(JSON.stringify(date));
			Assert.isTrue(StringTools.startsWith(text, expected[i] + " 10:10:10 GMT"), text);
		}
	}

	public function test_stringifyInvalidDate()
	{
		// AIR 32 (air-oracle), probe misc2: {"d":"Invalid Date"}
		var invalid = Date.fromTime(Math.NaN);
		if (Math.isNaN(invalid.getTime()))
		{
			Assert.equals('{"d":"Invalid Date"}', JSON.stringify({d: invalid}));
		}
		else
		{
			Assert.pass("this target's Date holds no invalid time");
		}
	}

	public function test_stringifyVectors()
	{
		Assert.equals("[1,2,3]", JSON.stringify(new Vector<Int>([1, 2, 3])));
		Assert.equals("[1.5,null,null,0]", JSON.stringify(new Vector<Float>([1.5, Math.NaN, Math.POSITIVE_INFINITY, -0.0])));
		Assert.equals('["a",null]', JSON.stringify(new Vector<String>(["a", null])));
		Assert.equals("[true,false]", JSON.stringify(new Vector<Bool>([true, false])));
		Assert.equals('[{"x":1,"y":2}]', JSON.stringify(new Vector<Point>([new Point(1, 2)]), ["x", "y"]));
		#if !openfljs
		// there a Vector made with a length has no numbers in it yet
		Assert.equals("[0,0]", JSON.stringify(new Vector<Int>(2, true)));
		#end
		Assert.equals("[]", JSON.stringify(new Vector<Int>(), null, 2));
		Assert.equals("[\n  1,\n  2\n]", JSON.stringify(new Vector<Int>([1, 2]), null, 2));
		Assert.equals("[10,20]", JSON.stringify(new Vector<Int>([1, 2]), function(key:String, item:Dynamic):Dynamic
		{
			return key != "" ? item * 10 : item;
		}));
	}

	public function test_stringifyClassInstances()
	{
		// AIR 32 (air-oracle), probe stringify_classes: the variables (null
		// ones too, functions and undefined left out), then the getters
		var derived = JSON.stringify(new Derived());
		var parsed:Dynamic = JSON.parse(derived);
		Assert.same(["aGetter", "alpha", "baseConst", "baseGetter", "baseVar", "derivedGetter", "nul", "zGetter", "zeta"], sortedFields(parsed));
		Assert.equals(11, parsed.alpha);
		Assert.equals("bg", parsed.baseGetter);
		Assert.isNull(parsed.nul);
		Assert.isTrue(derived.indexOf('"zeta"') < derived.indexOf('"aGetter"'));
		Assert.isTrue(derived.indexOf('"baseVar"') < derived.indexOf('"baseGetter"'));
		Assert.equals('{"before":1}', JSON.stringify(new Thrower(), ["before"]));
		Assert.equals(99, catchError(function() JSON.stringify(new Thrower())).errorID);
		Assert.equals('{"child":{"baseConst":"bc","baseGetter":"bg","baseVar":1},"list":[1,2]}', sorted(JSON.parse(JSON.stringify(new Nested()))));
		var point:Dynamic = JSON.parse(JSON.stringify(new Point(1, 2)));
		Assert.same(["length", "x", "y"], sortedFields(point));
		Assert.equals(2.23606797749979, point.length);
	}

	public function test_stringifyClassNames()
	{
		// AIR 32 (air-oracle), probe open_misc: a class's own members are
		// written whatever they are called, and a toJSON that is no method is one
		Assert.equals('{"details":"d","getter":6,"native_":2,"previous":7,"stack":1,"toJSON":5}', sortedText(JSON.stringify(new Fields())));
		Assert.equals('{"details":"d","stack":1,"toJSON":5}', JSON.stringify(new Fields(), ["details", "stack", "toJSON"]));
		Assert.equals('{"getter":6}', JSON.stringify(new Fields(), ["getter"]));
		Assert.equals('{"length":3,"size":4}', sortedText(JSON.stringify(new ListVector())));
		// a getter that has a variable behind it is one property, not two
		var stored = JSON.stringify(new Stored());
		Assert.equals('{"first":7,"second":8}', sortedText(stored));
		// parsing took a second one away, the length does not
		Assert.equals('{"first":7,"second":8}'.length, stored.length);
		#if !flash
		// only a set_ method makes a write-only property
		Assert.equals(1069, catchError(function() JSON.stringify(new Fields(), ["od"])).errorID);
		#end
	}

	#if js
	public function test_stringifyNativeObjects()
	{
		// not Flash API: JavaScript's own objects, as the browser's JSON writes them
		var map = new js.lib.Map<String, Int>();
		map.set("a", 1);
		var bytes = new js.lib.Uint8Array(2);
		bytes[1] = 7;
		var url = new js.html.URL("http://localhost/a");
		Assert.equals("{}", JSON.stringify(map));
		Assert.equals('{"0":0,"1":7}', JSON.stringify(bytes));
		Assert.equals('["http://localhost/a"]', JSON.stringify(([url] : Array<Dynamic>)));
		// one class does not take the fields of another
		Assert.equals('[{},{"0":0,"1":7},{}]', JSON.stringify(([map, bytes, new js.lib.ArrayBuffer(4)] : Array<Dynamic>)));
		Assert.equals('{"b":{"1":7}}', JSON.stringify({b: bytes}, ["b", "1", "none"]));
	}

	public function test_stringifyErrorStack()
	{
		// a browser without captureStackTrace(), as Firefox was before 138, has
		// Haxe keep the stack in a property like any other
		var native:Dynamic = js.lib.Error;
		var capture = native.captureStackTrace;
		native.captureStackTrace = null;
		var error = new Error("text", 5);
		native.captureStackTrace = capture;
		// AIR 32 (air-oracle): these three
		Assert.equals('{"errorID":5,"message":"text","name":"Error"}', sortedText(JSON.stringify(error)));
	}

	public function test_stringifyHolder()
	{
		// AIR 32 (air-oracle): the replacer's `this` is {"": value} for the value itself
		var holders:Array<Dynamic> = [];
		JSON.stringify(5, function(key:String, value:Dynamic):Dynamic
		{
			holders.push(js.Lib.nativeThis);
			return value;
		});
		Assert.equals(1, holders.length);
		Assert.same([""], Reflect.fields(holders[0]));
		Assert.equals(5, Reflect.field(holders[0], ""));
	}
	#end

	#if !flash
	public function test_stringifyClassFilters()
	{
		// AIR 32 (air-oracle): a replacer array that names what a sealed class
		// does not have, or a write-only property, is an error
		Assert.equals('{"alpha":11,"baseGetter":"bg","zeta":10}', JSON.stringify(new Derived(), ["alpha", "baseGetter", "fn", "zeta"]));
		Assert.equals("{}", JSON.stringify(new Derived(), ["method"]));
		var missing = catchError(function() JSON.stringify(new Derived(), ["nope"]));
		Assert.equals("ReferenceError", missing.name);
		Assert.equals(1069, missing.errorID);
		Assert.equals("Error #1069: Property nope not found on " + Type.getClassName(Derived) + " and there is no default value.", missing.message);
		// a name that starts with _ is private, as Flash's private members are
		Assert.equals(1069, catchError(function() JSON.stringify(new Derived(), ["__hiddenSetter"])).errorID);
		var writeOnly = catchError(function() JSON.stringify(new Derived(), ["onlySetter"]));
		Assert.equals(1077, writeOnly.errorID);
		Assert.equals("Error #1077: Illegal read of write-only property onlySetter on " + Type.getClassName(Derived) + ".", writeOnly.message);
	}

	public function test_stringifyErrorObjects()
	{
		// AIR 32 (air-oracle): {"message":"m","name":"Error","errorID":5}
		Assert.equals('{"errorID":5,"message":"m","name":"Error"}', sortedText(JSON.stringify(new Error("m", 5))));
		Assert.equals('{"errorID":0,"message":"t","name":"TypeError"}', sortedText(JSON.stringify(new openfl.errors.TypeError("t"))));
	}

	public function test_stringifyEnums()
	{
		// as Haxe's own JSON writer writes them
		Assert.equals("[1]", JSON.stringify(([Kind.Second] : Array<Dynamic>)));
		// an enum itself is written as a class is
		Assert.equals('{"prototype":{}}', JSON.stringify(Kind));
	}
	#end

	// AIR 32 (air-oracle), probe number_format: String() and JSON.stringify() of each

	public function test_stringifyNumbers()
	{
		var cases:Array<Array<Dynamic>> = [
			[0.1, "0.1"], [0.1 + 0.2, "0.30000000000000004"], [1 / 3, "0.3333333333333333"], [2 / 3, "0.6666666666666666"],
			[1e20, "100000000000000000000"], [1e21, "1e+21"], [1e-6, "0.000001"], [1e-7, "1e-7"], [123456789012345680000.0, "123456789012345680000"],
			[1.5e-7, "1.5e-7"], [5e-324, "4.9406564584124654e-324"], [1.7976931348623157e308, "1.79769313486231e+308"], [1e300, "1e+300"],
			[1e308, "1e+308"], [1.2345678901234567e300, "1.23456789012345e+300"], [1.2345678901234567e22, "1.23456789012345e+22"],
			[1.2345678901234567e-30, "1.2345678901234567e-30"], [1.2345678901234567e-300, "1.2345678901234568e-300"],
			[2.2250738585072014e-308, "2.2250738585072014e-308"], [1e-323, "9.881312916824931e-324"], [1.5e-323, "1.4821969375237396e-323"],
			[1.234e-320, "1.2341759833114339e-320"], [2147483647, "2147483647"], [2147483648.0, "2147483648"], [-2147483649.0, "-2147483649"],
			[4294967295.0, "4294967295"], [9007199254740993.0, "9007199254740992"], [1e15, "1000000000000000"], [1e16, "10000000000000000"],
			[123.456, "123.456"], [-0.000001234, "-0.000001234"], [1.0000000000000002, "1.0000000000000002"], [3.4028235e38, "3.4028235e+38"],
			[1.1754943999999998e-38, "1.1754943999999998e-38"], [1.7976931348623155e308, "1.79769313486231e+308"], [1e290, "1e+290"]
		];
		for (item in cases)
		{
			Assert.equals(item[1], JSON.stringify(item[0]), item[1]);
		}
	}

	// AIR 32 (air-oracle), probe open_powers: powers of two, whose lower
	// neighbour is nearer, and numbers halfway between two texts

	public function test_stringifyPowersOfTwo()
	{
		var cases:Array<Array<Dynamic>> = [
			[-1074, "4.9406564584124654e-324"], [-1022, "2.2250738585072014e-308"], [-1016, "1.424047269444609e-306"], [-500, "3.054936363499605e-151"], [-100, "7.888609052210118e-31"], [-60, "8.673617379884035e-19"], [-20, "9.5367431640625e-7"], [-1, "0.5"], [0, "1"], [29, "536870912"], [30, "1073741824"], [31, "2147483648"], [52, "4503599627370496"], [53, "9007199254740992"], [54, "18014398509481984"], [69, "590295810358705700000"], [70, "1.18059162071741e+21"], [99, "6.33825300114114e+29"], [500, "3.27339060789614e+150"], [1000, "1.07150860718626e+301"]
		];
		for (item in cases)
		{
			var exponent:Int = item[0];
			var value = 1.0;
			for (i in 0...(exponent < 0 ? -exponent : exponent))
			{
				value = exponent < 0 ? value / 2 : value * 2;
			}
			Assert.equals(item[1], numberText(value), "2^" + exponent);
		}
	}

	public function test_stringifyTies()
	{
		var cases:Array<Array<Dynamic>> = [
			[18014398509481984.0, "18014398509481984"], [18014398509481988.0, "18014398509481988"], [18014398509481992.0, "18014398509481990"],
			[18014398509482008.0, "18014398509482010"], [18014398509482012.0, "18014398509482012"], [1125899906842624.25, "1125899906842624.3"],
			[1125899906842624.75, "1125899906842624.8"], [562949953421312.125, "562949953421312.1"], [562949953421312.625, "562949953421312.6"],
			[36028797018963976.0, "36028797018963976"], [36028797018963992.0, "36028797018963990"]
		];
		for (item in cases)
		{
			Assert.equals(item[1], numberText(item[0]), item[1]);
		}
	}

	// the hooks a runtime with an array class of its own sets

	#if !flash
	public function test_runtimeArrays()
	{
		JSON.__undefined = new Undefined();
		JSON.__makeArray = function(elements:Array<Dynamic>):Dynamic return new RuntimeArray(elements);
		JSON.__arrayElements = function(value:Dynamic):Array<Dynamic> return (value is RuntimeArray) ? (value : RuntimeArray).elements : null;

		var parsed:Dynamic = JSON.parse('{"a":[1,[2],[]]}');
		Assert.isTrue((parsed.a is RuntimeArray));
		var outer:RuntimeArray = parsed.a;
		Assert.equals(3, outer.elements.length);
		Assert.isTrue((outer.elements[1] is RuntimeArray));
		Assert.isTrue((outer.elements[2] is RuntimeArray));
		Assert.isTrue((JSON.parse("[]") is RuntimeArray));
		Assert.equals('{"a":[1,[2],[]]}', JSON.stringify(parsed));

		var seen:Array<Bool> = [];
		var keys:Array<String> = [];
		var revived:Dynamic = JSON.parse("[1,2,3]", function(key:String, value:Dynamic):Dynamic
		{
			keys.push(key);
			if (key == "") seen.push((value is RuntimeArray));
			if (key == "1") return JSON.__undefined;
			return value;
		});
		Assert.same([true], seen);
		Assert.same(["0", "1", "2", ""], keys);
		var revivedArray:RuntimeArray = revived;
		Assert.equals(JSON.__undefined, revivedArray.elements[1]);
		Assert.equals("[1,null,3]", JSON.stringify(revived));
		Assert.equals('{"b":2}', JSON.stringify({a: 1, b: 2}, new RuntimeArray(["b"])));
		Assert.equals("[\n 1\n]", JSON.stringify(new RuntimeArray([1]), null, 1));
		var cyclic = new RuntimeArray([]);
		cyclic.elements.push(cyclic);
		Assert.equals(1129, catchError(function() JSON.stringify(cyclic)).errorID);

		// AIR 32 (air-oracle), probe open_misc: an element the replacer took
		// away is undefined for it, and null in the text
		var shrinking = new RuntimeArray([1, 2, 3]);
		var gone:Dynamic = null;
		Assert.equals("[1,2,null]", JSON.stringify(shrinking, function(key:String, value:Dynamic):Dynamic
		{
			if (key == "0") shrinking.elements.pop();
			if (key == "2") gone = value;
			return value;
		}));
		Assert.equals(JSON.__undefined, gone);
	}

	public function test_haxeArraysBesideRuntimeArrays()
	{
		// a value the hook does not know is taken as it is without one
		JSON.__arrayElements = function(value:Dynamic):Array<Dynamic> return null;
		var keys:Array<String> = [];
		Assert.same([1, 2], JSON.parse("[1,2]", function(key:String, value:Dynamic):Dynamic
		{
			keys.push(key);
			return value;
		}));
		Assert.same(["0", "1", ""], keys);
		Assert.equals("[1,2]", JSON.stringify([1, 2]));
		Assert.equals('{"b":2}', JSON.stringify({a: 1, b: 2}, ["b"]));
	}
	#end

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

	private static function checkRuffleProperties(text:String, a:String, h:String):Void
	{
		// Flash Player: b 2 1,2,3 [object Object] undefined null i [object Object] test 5.3
		var parsed:Dynamic = JSON.parse(text);
		Assert.equals(a, parsed.a);
		Assert.equals(2, parsed.c);
		Assert.same([1, 2, 3], parsed.d);
		Assert.isFalse(Reflect.hasField(parsed.e, "f"));
		Assert.isTrue(Reflect.hasField(parsed.e, "g"));
		Assert.isNull(parsed.e.g);
		Assert.equals(h, parsed.e.h);
		Assert.equals("test", parsed.j.e);
		Assert.equals(5.3, parsed.k);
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
		return JSON.stringify(value);
	}

	private static function sortedFields(value:Dynamic):Array<String>
	{
		var fields = Reflect.fields(value);
		fields.sort(function(a, b) return a < b ? -1 : a > b ? 1 : 0);
		return fields;
	}

	private static function sortedText(text:String):String
	{
		return sorted(JSON.parse(text));
	}

	/**
		The JSON text of a value with the keys of its objects in sorted order,
		through a replacer array that lists every key, since anonymous objects
		keep no order on some targets, as in Flash.
	**/
	private static function sorted(value:Dynamic):String
	{
		var keys:Array<String> = [];
		collectKeys(value, keys);
		keys.sort(function(a, b) return a < b ? -1 : a > b ? 1 : 0);
		return JSON.stringify(value, keys);
	}

	private static function collectKeys(value:Dynamic, keys:Array<String>):Void
	{
		if ((value is Array))
		{
			for (item in (value : Array<Dynamic>))
			{
				collectKeys(item, keys);
			}
		}
		else if (value != null && Type.typeof(value) == TObject)
		{
			for (field in Reflect.fields(value))
			{
				if (keys.indexOf(field) < 0) keys.push(field);
				collectKeys(Reflect.field(value, field), keys);
			}
		}
	}

	/**
		The JSON text of arrays nested `depth` deep below the outermost.
	**/
	private static function nested(depth:Int):String
	{
		return StringTools.lpad("", "[", depth + 1) + StringTools.lpad("", "]", depth + 1);
	}

	private static function ones(count:Int):String
	{
		return StringTools.lpad("", "1", count);
	}

	private static function zeros(count:Int):String
	{
		return StringTools.lpad("", "0", count);
	}
}

private class Undefined
{
	public var inside:Int = 1;

	public function new() {}
}

private class RuntimeArray
{
	public var elements:Array<Dynamic>;

	public function new(elements:Array<Dynamic>)
	{
		this.elements = elements;
	}
}

private class SealedClass
{
	public var prop1:String;
	#if !flash
	@:noCompletion private var __privateProp:String = "Hidden";
	#end
	public var prop2:Bool;
	public final MY_CONST:String = "Const val";
	#if !flash
	public var myGetter(get, never):String;
	#end

	public function new(prop1:String, prop2:Bool)
	{
		this.prop1 = prop1;
		this.prop2 = prop2;
	}

	#if flash @:getter(myGetter) #end
	private function get_myGetter():String
	{
		return "Getter value";
	}
}

private class DynamicClass
{
	public var prop1:String;
	#if !flash
	@:noCompletion private var __privateProp:String = "Hidden";
	#end
	public var prop2:Bool;

	public function new(prop1:String, prop2:Bool)
	{
		this.prop1 = prop1;
		this.prop2 = prop2;
	}
}

private class Struct
{
	public var s1:Int = 0;
	public var s2:Int = 0;
	public var s3:Int = 0;
	public final s4:Int = 0;
	public final s5:Int = 0;
	public final s6:Int = 0;
	#if !flash
	public var m1(get, never):Int;
	public var m2(get, never):Int;
	public var m3(get, never):Int;
	#end

	public function new() {}

	#if flash @:getter(m1) #end
	private function get_m1():Int
	{
		return 0;
	}

	#if flash @:getter(m2) #end
	private function get_m2():Int
	{
		return 0;
	}

	#if flash @:getter(m3) #end
	private function get_m3():Int
	{
		return 0;
	}
}

private class Base
{
	public static var staticVar:Int = 5;

	public var baseVar:Int = 1;
	#if !flash
	@:noCompletion private var __privVar:Int = 3;
	#end
	public final baseConst:String = "bc";
	#if !flash
	public var baseGetter(get, never):String;
	#end
	public var onlySetter(never, set):Int;
	@:noCompletion private var __hiddenGetter(get, never):Int;
	@:noCompletion private var __hiddenSetter(never, set):Int;

	public function new() {}

	public function method():Void {}

	#if flash @:getter(baseGetter) #end
	private function get_baseGetter():String
	{
		return "bg";
	}

	private function set_onlySetter(value:Int):Int
	{
		return value;
	}

	@:noCompletion private function get___hiddenGetter():Int
	{
		return 7;
	}

	@:noCompletion private function set___hiddenSetter(value:Int):Int
	{
		return value;
	}
}

private class Derived extends Base
{
	public var zeta:Int = 10;
	public var alpha:Int = 11;
	public var fn:Void->Void = function() {};
	public var nul:Dynamic = null;
	#if !flash
	public var derivedGetter(get, never):String;
	public var aGetter(get, never):Int;
	public var zGetter(get, never):Int;
	#end

	public function new()
	{
		super();
	}

	override public function method():Void {}

	#if flash @:getter(derivedGetter) #end
	private function get_derivedGetter():String
	{
		return "dg";
	}

	#if flash @:getter(aGetter) #end
	private function get_aGetter():Int
	{
		return 13;
	}

	#if flash @:getter(zGetter) #end
	private function get_zGetter():Int
	{
		return 14;
	}
}

private class Thrower
{
	public var before:Int = 1;
	#if !flash
	public var bad(get, never):Int;
	#end

	public function new() {}

	#if flash @:getter(bad) #end
	private function get_bad():Int
	{
		throw new Error("getter", 99);
	}
}

private class WithToJSON
{
	public var a:Int = 1;

	public function new() {}

	public function toJSON(key:String):Dynamic
	{
		return "custom " + key;
	}
}

private class Fields
{
	public var details:String = "d";
	public var stack:Int = 1;
	public var native_:Int = 2;
	public var toJSON:Int = 5;
	#if !flash
	public var getter(get, never):Int;
	public var previous(get, never):Int;
	#end

	public function new() {}

	public function method():Void {}

	#if flash @:getter(getter) #end
	private function get_getter():Int
	{
		return 6;
	}

	#if flash @:getter(previous) #end
	private function get_previous():Int
	{
		return 7;
	}
}

private class Stored
{
	#if !flash
	public var first(get, null):Int = 1;
	public var second(get, null):Int = 2;
	#end

	public function new() {}

	#if flash @:getter(first) #end
	private function get_first():Int
	{
		return 7;
	}

	#if flash @:getter(second) #end
	private function get_second():Int
	{
		return 8;
	}
}

private class ListVector
{
	public var length:Int = 3;
	public var size:Int = 4;

	public function new() {}
}

private class Nested
{
	public var list:Array<Int> = [1, 2];
	public var child:Base = new Base();

	public function new() {}
}

private enum Kind
{
	First;
	Second;
}

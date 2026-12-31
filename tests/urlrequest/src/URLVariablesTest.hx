package;

import openfl.errors.TypeError;
import openfl.net.URLVariables;
import utest.Assert;
import utest.Test;

/**
	The expected values are those of AIR 32.
**/
class URLVariablesTest extends Test
{
	private function decode(source:String):Dynamic
	{
		return Reflect.field(new URLVariables("a=" + source), "a");
	}

	private function encode(value:Dynamic):String
	{
		var variables = new URLVariables();
		Reflect.setField(variables, "a", value);
		return variables.toString();
	}

	public function test_new()
	{
		Assert.equals(0, Reflect.fields(new URLVariables()).length);
		Assert.equals("", new URLVariables().toString());

		var variables = new URLVariables("a=1&b=&c d=x=y;z&=0");
		Assert.equals("1", Reflect.field(variables, "a"));
		Assert.equals("", Reflect.field(variables, "b"));
		Assert.equals("x=y;z", Reflect.field(variables, "c d"));
		Assert.equals("0", Reflect.field(variables, ""));
		Assert.equals(4, Reflect.fields(variables).length);
	}

	public function test_decode_sameName()
	{
		var variables = new URLVariables("a=1&a=2&b=0&a=3&c[]=4&c[]=5&c%5B%5D=6");
		Assert.same(["1", "2", "3"], Reflect.field(variables, "a"));
		Assert.equals("0", Reflect.field(variables, "b"));
		Assert.same(["4", "5", "6"], Reflect.field(variables, "c[]"));
		Assert.same(["", ""], Reflect.field(new URLVariables("a=&a="), "a"));
	}

	public function test_decode_again()
	{
		var variables = new URLVariables("a=1&b=2");
		variables.decode("a=3&c=4");

		#if !flash
		// OpenFL has always started without what is there. A program counts on it that decodes each answer of a server.
		Assert.equals("3", Reflect.field(variables, "a"));
		Assert.isFalse(Reflect.hasField(variables, "b"));
		Assert.equals("4", Reflect.field(variables, "c"));
		variables.decode("a=5&a=6");
		Assert.equals("a=5&a=6", variables.toString());
		variables.decode("a=7&a=8");
		Assert.equals("a=7&a=8", variables.toString());
		variables.decode("");
		Assert.isFalse(Reflect.hasField(variables, "a"));
		#else
		// What is there already stays
		Assert.same(["1", "3"], Reflect.field(variables, "a"));
		Assert.equals("2", Reflect.field(variables, "b"));
		Assert.equals("4", Reflect.field(variables, "c"));

		var list = ["x"];
		Reflect.setField(variables, "a", list);
		Reflect.setField(variables, "b", 5);
		Reflect.setField(variables, "c", null);
		variables.decode("a=y&b=6&c=7");
		Assert.same(["x", "y"], list);
		Assert.isTrue(Reflect.field(variables, "a") == list);
		var pair:Array<Dynamic> = Reflect.field(variables, "b");
		Assert.isTrue(pair.length == 2 && pair[0] == 5 && pair[1] == "6");
		Assert.equals("7", Reflect.field(variables, "c"));
		#end
	}

	#if !flash
	/**
		Flash joins `constructor` with the class of the object, and has an error
		for the names of its methods.
	**/
	public function test_decode_namesOfEveryObject()
	{
		for (name in ["constructor", "toString", "valueOf", "hasOwnProperty"])
		{
			var variables = new URLVariables(name + "=a");
			Assert.equals("a", Reflect.field(variables, name));
			Assert.equals(name + "=a", variables.toString());
			variables.decode(name + "=a&" + name + "=b");
			Assert.same(["a", "b"], Reflect.field(variables, name));
			Assert.equals(name + "=a&" + name + "=b", variables.toString());
		}
	}
	#end

	public function test_decode_null()
	{
		var variables = new URLVariables("a=1");
		#if cpp
		// Flash throws an error
		variables.decode(null);
		Assert.isFalse(Reflect.hasField(variables, "a"));
		#else
		Assert.raises(function() variables.decode(null), TypeError);
		Assert.equals("1", Reflect.field(variables, "a"));
		#end
	}

	public function test_decode_escapes()
	{
		Assert.equals("x y+&=%", decode("x+y%2B%26%3d%25"));
		Assert.equals("\u00E9\u20AC\u{1F600}", decode("%C3%A9%E2%82%AC%F0%9F%98%80"));
		Assert.equals("\u00E9\u0416", decode("\u00E9\u0416"));
		Assert.equals("2", Reflect.field(new URLVariables("%C3%A9+%3D=2"), "\u00E9 ="));

		// Digits that are none are left out
		var damaged = [
			"%" => "", "%4" => "", "%z" => "", "%4z" => "", "%z4" => "4", "%zz4" => "z4", "%%41" => "41", "%4%41" => "41", "x%" => "x", "%u0041" => "0041",
			"%-1" => "1", "%1+" => ""
		];
		for (text in damaged.keys())
		{
			Assert.equals(damaged[text], decode(text), text);
		}

		// A byte that is no character of UTF-8 is one itself
		Assert.equals("\u00E9", decode("%E9"));
		Assert.equals("\u00E9b\u00E9A", decode("%E9b%C3%A9%41"));
		Assert.equals("\u00C3(", decode("%C3%28"));
		Assert.equals("\u00E2\u0082", decode("%E2%82"));

		// A zero ends the escapes that are together
		Assert.equals("a", decode("a%00%41"));
		Assert.equals("abA", decode("a%00b%41"));
		Assert.equals("AcC", decode("%41%00%42c%43"));
	}

	public function test_toString()
	{
		Assert.equals("a=x%20y%0D%0A", encode("x y\r\n"));
		// OpenFL has always left these three as they are
		var marks = #if flash "%2D%5F%2E" #else "-_." #end;
		Assert.equals("a=azAZ09" + marks + "%7E%21%2A%27%28%29%24%40%23%5B%5D%22%3C%3E%5C%5E%60%7B%7C%7D%2F%3A%3B%2C%3F%25%26%3D%2B",
			encode("azAZ09-_.~!*'()$@#[]\"<>\\^`{|}/:;,?%&=+"));
		Assert.equals("a=%C3%A9%E2%82%AC", encode("\u00E9\u20AC"));
		Assert.equals("a=null", encode(null));
		Assert.equals("a=true", encode(true));
		Assert.equals("a=5", encode(5));
		Assert.equals(#if flash "a=%2D1%2E5" #else "a=-1.5" #end, encode(-1.5));
		Assert.equals("a=NaN", encode(Math.NaN));

		var variables = new URLVariables();
		Reflect.setField(variables, "\u00E9 &=[]", "1");
		Assert.equals("%C3%A9%20%26%3D%5B%5D=1", variables.toString());

		variables = new URLVariables();
		Reflect.setField(variables, "user_name", "anne-marie.b");
		Assert.equals(#if flash "user%5Fname=anne%2Dmarie%2Eb" #else "user_name=anne-marie.b" #end, variables.toString());
	}

	public function test_toString_array()
	{
		Assert.equals("a=1&a=2", encode([1, 2]));
		Assert.equals("", encode([]));
		Assert.equals("a=x%20y&a=null&a=%2C1" + #if flash "%2E" #else "." #end + "5%2C2", encode(([("x y" : Dynamic), null, ([null, 1.5, [2]] : Array<Dynamic>)] : Array<Dynamic>)));

		var variables = new URLVariables("a[]=1&a[]=%C3%A9+b");
		Assert.equals("a%5B%5D=1&a%5B%5D=%C3%A9%20b", variables.toString());
	}
}

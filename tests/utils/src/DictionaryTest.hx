package;

import openfl.utils.Dictionary;
import openfl.utils.Object;
import utest.Assert;
import utest.Test;

class DictionaryTest extends Test
{
	var floatDict:Dictionary<Float, String>;

	public function setup():Void
	{
		floatDict = new Dictionary<Float, String>(true);
		var keys:Array<Float> = [
			324214321.423421,
			3425.42354,
			0,
			9875.345,
			92421432132,
			39.569540,
			67432.6874,
			92421432132,
			800000,
			0.000068435,
			0,
			1 / 2,
			92421432132,
			3425.42354,
			1 / 3,
			9238768.043589345890,
			1 / 3,
			2 / 3,
			Math.PI

		];

		for (k in keys)
		{
			floatDict.set(k, "value_" + Std.string(k));
		}
	}

	public function testExists():Void
	{
		Assert.equals(floatDict[1 / 3], "value_" + Std.string(1 / 3));
		Assert.equals(floatDict[Math.PI], "value_" + Std.string(Math.PI));
		Assert.equals(floatDict[9238768.043589345890], "value_" + Std.string(9238768.043589345890));
		Assert.equals(floatDict[0], "value_" + Std.string(0));
		Assert.equals(floatDict[0.000068435], "value_" + Std.string(0.000068435));
		Assert.equals(floatDict[92421432132], "value_" + Std.string(92421432132));
		Assert.isTrue(floatDict.exists(2 / 3));
		Assert.isTrue(floatDict.exists(1 / 2));
		Assert.isTrue(floatDict.exists(800000));
		Assert.isTrue(floatDict.exists(39.569540));
	}

	public function testCountKeysAndValues():Void
	{
		var keyNum:Int = 0;
		for (k in floatDict)
		{
			keyNum++;
		}

		var valNum:Int = 0;
		for (v in floatDict.each())
		{
			valNum++;
		}

		Assert.equals(keyNum, valNum);
	}

	public function testRemove():Void
	{
		floatDict.remove(1 / 3);
		Assert.isNull(floatDict[1 / 3]);
	}

	public function testRemoveAll():Void
	{
		for (k in floatDict)
		{
			floatDict.remove(k);
		}

		Assert.isFalse(floatDict.each().hasNext());
	}

	public function testOverwrite():Void
	{
		floatDict[2 / 3] = "overwritten";

		Assert.equals(floatDict[2 / 3], "overwritten");
	}

	public function testIteration():Void
	{
		// TODO: Test more key types

		var dic:Dictionary<String, String> = new Dictionary<String, String>();

		for (i in 0...3)
		{
			dic["key" + i] = "value" + i;
		}

		for (i in 0...3)
		{
			Assert.equals("value" + i, dic["key" + i]);
		}

		for (str in dic)
		{
			Assert.notNull(str);
			Assert.isTrue(StringTools.startsWith(str, "key"));
		}

		for (str in dic.each())
		{
			Assert.notNull(str);
			Assert.isTrue(StringTools.startsWith(str, "value"));
		}
	}

	// Haxe 3 has no Dictionary for keys of any type, with or without weak keys
	#if (haxe_ver >= 4.0)
	public function testWeakKeysOfAnyType():Void
	{
		var dict = new Dictionary<DictionaryTestAnyKey, String>(true);
		var object = new DictionaryTestKey();
		var other = new DictionaryTestKey();
		dict[object] = "object";
		dict[other] = "other";

		Assert.equals("object", dict[object]);
		Assert.equals("other", dict[other]);
		Assert.isTrue(dict.exists(object));
		Assert.isFalse(dict.exists(new DictionaryTestKey()));
		Assert.equals(2, count(dict.iterator()));
		Assert.equals(2, count(dict.each()));

		dict[object] = "overwritten";
		Assert.equals("overwritten", dict[object]);
		Assert.equals(2, count(dict.iterator()));

		Assert.isTrue(dict.remove(other));
		Assert.isFalse(dict.remove(other));
		Assert.isFalse(dict.exists(other));
		Assert.equals(1, count(dict.iterator()));
		Assert.equals("overwritten", dict.each().next());
	}
	#end

	#if cpp
	public function testWeakKeysOfFunctionsAndValues():Void
	{
		var dict = new Dictionary<DictionaryTestAnyKey, String>(true);
		var object = new DictionaryTestKey();
		var listener = function():Void {};
		var number:DictionaryTestAnyKey = 1.5;
		dict[object] = "object";
		dict[listener] = "function";
		dict[number] = "number";
		dict[true] = "boolean";
		dict[5] = "integer";

		Assert.equals("object", dict[object]);
		Assert.equals("function", dict[listener]);
		Assert.equals("number", dict[number]);
		Assert.equals("boolean", dict[true]);
		Assert.equals("integer", dict[5]);
		Assert.equals(5, count(dict.iterator()));
		Assert.equals(5, count(dict.each()));

		dict[listener] = "overwritten";
		Assert.equals("overwritten", dict[listener]);
		Assert.equals(5, count(dict.iterator()));

		Assert.isTrue(dict.remove(listener));
		Assert.isFalse(dict.remove(listener));
		Assert.isFalse(dict.exists(listener));
		Assert.isTrue(dict.remove(object));
		Assert.equals(3, count(dict.iterator()));
	}

	public function testWeakKeysAreCollected():Void
	{
		var weak = new Dictionary<DictionaryTestAnyKey, Int>(true);
		var typed = new Dictionary<DictionaryTestKey, Int>(true);
		var strong = new Dictionary<DictionaryTestAnyKey, Int>();
		var kept = new DictionaryTestKey();
		weak[kept] = -1;
		typed[kept] = -1;
		fill(weak, typed, strong);
		// A second frame, over the stack slots where fill() left its last keys
		fill(new Dictionary<DictionaryTestAnyKey, Int>(), new Dictionary<DictionaryTestKey, Int>(), new Dictionary<DictionaryTestAnyKey, Int>());

		cpp.vm.Gc.run(true);

		Assert.isTrue(count(weak.iterator()) < 100);
		Assert.isTrue(count(typed.iterator()) < 100);
		Assert.equals(200, count(strong.iterator()));
		Assert.equals(-1, weak[kept]);
		Assert.equals(-1, typed[kept]);
	}

	// A function or a value is another object each time it is passed as a key, one nothing else holds
	public function testWeakKeysKeepFunctionsAndValues():Void
	{
		var weak = new Dictionary<DictionaryTestAnyKey, Int>(true);
		fillWithFunctionsAndValues(weak);
		fillWithFunctionsAndValues(new Dictionary<DictionaryTestAnyKey, Int>());

		cpp.vm.Gc.run(true);

		// 100 of each: method closures, anonymous functions, integers, floats and strings
		Assert.equals(500, count(weak.iterator()));
	}

	// The garbage collector never marks a class, which is no garbage either
	public function testWeakKeysKeepClasses():Void
	{
		var byClass = new Dictionary<Class<Dynamic>, Int>(true);
		var byObject = new Dictionary<{}, Int>(true);
		var byAny = new Dictionary<Dynamic, Int>(true);
		byClass[DictionaryTest] = 1;
		byClass[DictionaryTestKey] = 2;
		byObject[cast DictionaryTestKey] = 3;
		byAny[DictionaryTestKey] = 4;

		cpp.vm.Gc.run(true);
		cpp.vm.Gc.run(true);

		Assert.equals(2, count(byClass.iterator()));
		Assert.equals(1, byClass[DictionaryTest]);
		Assert.equals(2, byClass[DictionaryTestKey]);
		Assert.equals(3, byObject[cast DictionaryTestKey]);
		Assert.equals(4, byAny[DictionaryTestKey]);
	}

	@:noinline private function fillWithFunctionsAndValues(weak:Dictionary<DictionaryTestAnyKey, Int>):Void
	{
		for (i in 0...100)
		{
			weak[new DictionaryTestKey().method] = i;
			weak[function():Int return i] = i;
			weak[1000000 + i] = i;
			weak[i + 0.5] = i;
			weak["key" + i] = i;
		}
	}

	@:noinline private function fill(weak:Dictionary<DictionaryTestAnyKey, Int>, typed:Dictionary<DictionaryTestKey, Int>,
			strong:Dictionary<DictionaryTestAnyKey, Int>):Void
	{
		for (i in 0...200)
		{
			weak[new DictionaryTestKey()] = i;
			typed[new DictionaryTestKey()] = i;
			strong[new DictionaryTestKey()] = i;
		}
	}
	#end

	private function count<T>(iterator:Iterator<T>):Int
	{
		var count = 0;
		for (item in iterator)
			count++;
		return count;
	}

	// what AIR 32 does; each of these types had one key for all objects
	public function test_anyKey_objects()
	{
		var first = new DictionaryTestText();
		var second = new DictionaryTestText();
		var structure = {x: 1};

		var dynamics = new Dictionary<Dynamic, Int>();
		dynamics[first] = 1;
		dynamics[second] = 2;
		dynamics["text"] = 3;
		dynamics[structure] = 4;
		dynamics[DictionaryTest] = 5;
		dynamics[String] = 6;
		Assert.equals(1, dynamics[first]);
		Assert.equals(2, dynamics[second]);
		Assert.equals(3, dynamics["text"]);
		Assert.equals(4, dynamics[structure]);
		Assert.equals(5, dynamics[DictionaryTest]);
		Assert.equals(6, dynamics[String]);
		Assert.equals(6, count(dynamics.iterator()));
		Assert.isFalse(dynamics.exists({x: 1}));
		Assert.isFalse(dynamics.exists(new DictionaryTestText()));

		var objects = new Dictionary<Object, Int>();
		objects[first] = 1;
		objects[second] = 2;
		objects["text"] = 3;
		Assert.equals(1, objects[first]);
		Assert.equals(2, objects[second]);
		Assert.equals(3, objects["text"]);
		Assert.isTrue(objects.remove(first));
		Assert.isFalse(objects.remove(first));
		Assert.isFalse(objects.exists(first));
		Assert.isTrue(objects.exists(second));
		Assert.isTrue(objects.exists("text"));
		Assert.equals(2, count(objects.iterator()));

		var anys = new Dictionary<Any, Int>();
		anys[first] = 1;
		anys[second] = 2;
		Assert.equals(1, anys[first]);
		Assert.equals(2, anys[second]);
	}

	// what AIR 32 does: a method is one key each time it is read, for each object
	public function test_anyKey_methods()
	{
		// Flash makes a function of a method anew, so that a weak key of one may be gone at any time
		for (weakKeys in #if flash [false] #else [false, true] #end)
		{
			var first = new DictionaryTestKey();
			var second = new DictionaryTestKey();
			var dictionary = new Dictionary<Dynamic, Int>(weakKeys);
			dictionary[first.method] = 1;
			Assert.equals(1, dictionary[first.method]);
			Assert.isTrue(dictionary.exists(first.method));
			dictionary[first.method] = 2;
			Assert.equals(2, dictionary[first.method]);
			Assert.equals(1, count(dictionary.iterator()));

			Assert.isFalse(dictionary.exists(second.method));
			Assert.isFalse(dictionary.exists(first.other));
			Assert.isFalse(dictionary.exists(first));
			Assert.isFalse(dictionary.remove(second.method));
			dictionary[second.method] = 3;
			dictionary[first.other] = 4;
			dictionary[first] = 5;
			Assert.equals(2, dictionary[first.method]);
			Assert.equals(3, dictionary[second.method]);
			Assert.equals(4, dictionary[first.other]);
			Assert.equals(5, dictionary[first]);
			Assert.equals(4, count(dictionary.iterator()));

			Assert.isTrue(dictionary.remove(first.method));
			Assert.isFalse(dictionary.remove(first.method));
			Assert.isFalse(dictionary.exists(first.method));
			Assert.equals(3, dictionary[second.method]);
			Assert.equals(4, dictionary[first.other]);
			Assert.equals(5, dictionary[first]);
			Assert.equals(3, count(dictionary.iterator()));
			Assert.equals(3, count(dictionary.each()));
		}
	}

	public function test_anyKey_methods_of_Object_and_Any()
	{
		var key = new DictionaryTestKey();
		var objects = new Dictionary<Object, Int>();
		objects[key.method] = 1;
		objects[key.method] = 2;
		Assert.equals(2, objects[key.method]);
		Assert.equals(1, count(objects.iterator()));

		var anys = new Dictionary<Any, Int>();
		anys[key.method] = 1;
		anys[key.method] = 2;
		Assert.equals(2, anys[key.method]);
		Assert.equals(1, count(anys.iterator()));
	}

	// what AIR 32 does: a function in the code is another key each time the code makes it
	public function test_anyKey_functions()
	{
		for (weakKeys in [false, true])
		{
			var first = createFunction(1);
			var second = createFunction(2);
			var third = createFunction(1);
			var dictionary = new Dictionary<Dynamic, Int>(weakKeys);
			dictionary[first] = 1;
			dictionary[second] = 2;
			dictionary[third] = 3;
			dictionary[DictionaryTestKey.fixed] = 4;
			Assert.equals(1, dictionary[first]);
			Assert.equals(2, dictionary[second]);
			Assert.equals(3, dictionary[third]);
			Assert.equals(4, dictionary[DictionaryTestKey.fixed]);
			Assert.isFalse(dictionary.exists(createFunction(1)));
			Assert.isFalse(dictionary.exists(DictionaryTestKey.fixedToo));
			Assert.equals(4, count(dictionary.iterator()));

			Assert.isTrue(dictionary.remove(second));
			Assert.isFalse(dictionary.exists(second));
			Assert.equals(1, dictionary[first]);
			Assert.equals(3, dictionary[third]);
			Assert.equals(4, dictionary[DictionaryTestKey.fixed]);
		}
	}

	private function createFunction(value:Int):Void->Int
	{
		return function():Int return value;
	}

	public function test_functions_as_keys()
	{
		var dictionary = new Dictionary<Void->Int, String>();
		var one = createFunction(1);
		dictionary[one] = "one";
		dictionary[createFunction(2)] = "two";
		dictionary[getTen] = "ten";
		Assert.equals("one", dictionary[one]);
		Assert.isFalse(dictionary.exists(createFunction(1)));
		// The method is another closure each time it is read
		Assert.equals("ten", dictionary[getTen]);
		dictionary[getTen] = "10";
		Assert.equals("10", dictionary[getTen]);
		var sum = 0;
		for (key in dictionary) sum += key();
		Assert.equals(13, sum);
		Assert.isTrue(dictionary.remove(getTen));
		Assert.isFalse(dictionary.remove(getTen));
		Assert.isFalse(dictionary.exists(getTen));
	}

	private function getTen():Int
	{
		return 10;
	}

	public function test_bools_as_keys()
	{
		var dictionary = new Dictionary<Bool, String>();
		dictionary[true] = "yes";
		Assert.equals("yes", dictionary[true]);
		Assert.isFalse(dictionary.exists(false));
		dictionary[false] = "no";
		Assert.equals("yes", dictionary[true]);
		Assert.equals("no", dictionary[false]);
		Assert.isTrue(dictionary.remove(true));
		Assert.isFalse(dictionary.exists(true));
	}

	#if !flash
	/**
		Flash gives the texts "true" and "false", which are both true here.
	**/
	public function test_bools_as_keys_iteration()
	{
		var dictionary = new Dictionary<Bool, String>();
		dictionary[true] = "yes";
		dictionary[false] = "no";
		var log = [];
		for (key in dictionary)
		{
			Assert.isTrue((key is Bool));
			log.push((key ? "on " : "off ") + dictionary[key]);
		}
		log.sort(Reflect.compare);
		Assert.equals("off no, on yes", log.join(", "));

		#if (haxe_ver >= "4.0.0")
		log = [];
		for (key => value in dictionary)
			log.push((key ? "on " : "off ") + value);
		log.sort(Reflect.compare);
		Assert.equals("off no, on yes", log.join(", "));
		#end

		for (key in dictionary)
			if (key) dictionary.remove(key);
		Assert.isFalse(dictionary.exists(true));
		Assert.equals("no", dictionary[false]);
	}
	#end

	public function test_NaN_as_key()
	{
		var dictionary = new Dictionary<Float, String>();
		Assert.isFalse(dictionary.exists(Math.NaN));
		dictionary[Math.NaN] = "NaN";
		dictionary[2.5] = "b";
		dictionary[1.5] = "a";
		dictionary[3] = "c";
		Assert.equals("NaN a b c", [dictionary[Math.NaN], dictionary[1.5], dictionary[2.5], dictionary[3]].join(" "));
		dictionary[Math.NaN] = "again";
		Assert.equals("again a b c", [dictionary[Math.NaN], dictionary[1.5], dictionary[2.5], dictionary[3]].join(" "));
		var count = 0;
		for (key in dictionary) count++;
		Assert.equals(4, count);
		Assert.isFalse(dictionary.exists(1.75));
		Assert.isTrue(dictionary.remove(Math.NaN));
		Assert.isFalse(dictionary.exists(Math.NaN));
		Assert.isTrue(dictionary.exists(3));
	}

	public function test_anyKey_functions_iteration()
	{
		var key = new DictionaryTestKey();
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary[key.method] = 1;
		dictionary[key.number] = 2;
		dictionary[key] = 4;
		dictionary["a"] = 8;

		// what comes back is the method, which can be called and is a key again
		var found = 0;
		for (listed in dictionary)
		{
			if (Reflect.isFunction(listed) && dictionary[listed] == 2)
			{
				found++;
				Assert.equals(7, Reflect.callMethod(null, listed, []));
			}
		}
		Assert.equals(1, found);

		var sum = 0;
		for (value in dictionary.each())
		{
			sum += value;
		}
		Assert.equals(15, sum);

		// a loop may remove what it comes to
		for (listed in dictionary)
		{
			dictionary.remove(listed);
		}
		Assert.equals(0, count(dictionary.iterator()));
		Assert.equals(0, count(dictionary.each()));
	}

	#if !openfljs
	// openfljs has its own Dictionary on a Map of JavaScript, for which 1 and "1" are two keys
	public function test_anyKey_texts()
	{
		var dictionary = new Dictionary<Dynamic, String>();
		var pairs:Array<Array<Dynamic>> = [[1, "1"], [0, "0"], [-1, "-1"], [1.5, "1.5"], [1e21, "1e+21"], [true, "true"], [false, "false"], [null, "null"], [Math.NaN, "NaN"],
			[Math.POSITIVE_INFINITY, "Infinity"], [-0.0, "0"], [268435456, "268435456"], [4294967295.0, "4294967295"]];
		for (pair in pairs)
		{
			dictionary[pair[0]] = "value";
			Assert.equals("value", dictionary[pair[1]], pair[1]);
			Assert.isTrue(dictionary.exists(pair[0]), pair[1]);
			Assert.isTrue(dictionary.remove(pair[1]), pair[1]);
			Assert.isFalse(dictionary.exists(pair[0]), pair[1]);
			Assert.equals(0, count(dictionary.iterator()));
			dictionary[pair[1]] = "text";
			Assert.equals("text", dictionary[pair[0]], pair[1]);
			dictionary[pair[0]] = "again";
			Assert.equals("again", dictionary[pair[1]], pair[1]);
			Assert.equals(1, count(dictionary.iterator()));
			Assert.isTrue(dictionary.remove(pair[0]), pair[1]);
			Assert.isFalse(dictionary.remove(pair[0]), pair[1]);
		}
		dictionary["01"] = "text";
		Assert.isFalse(dictionary.exists(1));
		dictionary[""] = "empty";
		Assert.equals("empty", dictionary[""]);
		Assert.isFalse(dictionary.exists(null));
	}

	#end

	public function test_anyKey_iteration()
	{
		var object = new DictionaryTestText();
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary[object] = 1;
		dictionary[7] = 2;
		dictionary["a"] = 3;
		dictionary[2.5] = 4;
		var found:Array<String> = [];
		var keys:Array<Dynamic> = [for (key in dictionary) key];
		for (key in keys)
		{
			if ((key is Int)) found.push("Int " + key);
			else if ((key is String)) found.push("String " + key);
			else if (key == object) found.push("object");
		}
		found.sort(Reflect.compare);
		#if openfljs
		Assert.equals("Int 7,String a,object", found.join(","));
		#else
		Assert.equals("Int 7,String 2.5,String a,object", found.join(","));
		#end
		var sum = 0;
		for (value in dictionary.each())
		{
			sum += value;
		}
		Assert.equals(10, sum);

		// a loop may remove what it comes to
		for (key in dictionary)
		{
			dictionary.remove(key);
		}
		Assert.equals(0, count(dictionary.iterator()));
		Assert.equals(0, count(dictionary.each()));
	}

	#if (!flash && !openfljs)
	public function test_anyKey_keeps_its_type()
	{
		// AIR has an int for "5" too. Haxe does not turn it into the String that a program expects of its own key
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary["5"] = 1;
		dictionary[5] = 2;
		dictionary[6] = 3;
		dictionary["6"] = 4;
		var keys:Array<Dynamic> = [for (key in dictionary) key];
		keys.sort(function(a, b) return Reflect.compare(Std.string(a), Std.string(b)));
		Assert.equals(2, keys.length);
		Assert.isTrue((keys[0] is String));
		Assert.isTrue((keys[1] is Int));
		dictionary.remove("6");
		dictionary["6"] = 5;
		dictionary.remove("5");
		var key:Dynamic = dictionary.iterator().next();
		Assert.isTrue((key is String));
	}

	public function test_anyKey_enums()
	{
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary[DictionaryTestEnum.Plain] = 1;
		dictionary[DictionaryTestEnum.With(1)] = 2;
		dictionary[DictionaryTestEnum.With(2)] = 3;
		Assert.equals(1, dictionary[DictionaryTestEnum.Plain]);
		Assert.equals(2, dictionary[DictionaryTestEnum.With(1)]);
		Assert.equals(3, dictionary[DictionaryTestEnum.With(2)]);
		Assert.isFalse(dictionary.exists(DictionaryTestEnum.With(3)));
		Assert.equals(3, count(dictionary.iterator()));
		Assert.equals(3, count(dictionary.each()));
		Assert.isTrue(dictionary.remove(DictionaryTestEnum.With(1)));
		Assert.isFalse(dictionary.exists(DictionaryTestEnum.With(1)));
	}
	#end

	#if ((haxe_ver >= 4.0) && !flash)
	public function test_anyKey_keyValueIterator()
	{
		var object = new DictionaryTestText();
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary[object] = 1;
		dictionary["a"] = 2;
		var found:Array<String> = [];
		for (key => value in dictionary)
		{
			var isObject = !(key is String) && key == object;
			found.push((isObject ? "object" : Std.string(key)) + " " + value);
		}
		found.sort(Reflect.compare);
		Assert.equals("a 2,object 1", found.join(","));
	}
	#end

	#if ((haxe_ver >= 4.0) && !flash && !openfljs)
	public function test_anyKey_copy_and_clear()
	{
		var object = new DictionaryTestText();
		var dictionary = new Dictionary<Dynamic, Int>();
		dictionary[object] = 1;
		dictionary["a"] = 2;
		dictionary[3] = 3;
		dictionary[DictionaryTestEnum.Plain] = 4;
		var key = new DictionaryTestKey();
		dictionary[key.method] = 7;
		var map:haxe.Constraints.IMap<Dynamic, Int> = cast dictionary;

		var copied = map.copy();
		Assert.equals(1, copied.get(object));
		Assert.equals(2, copied.get("a"));
		Assert.equals(3, copied.get(3));
		Assert.equals(4, copied.get(DictionaryTestEnum.Plain));
		Assert.equals(7, copied.get(key.method));
		copied.set("b", 5);
		Assert.isFalse(map.exists("b"));
		copied.set(key.method, 8);
		Assert.equals(7, map.get(key.method));

		copied.clear();
		Assert.isFalse(copied.keys().hasNext());
		Assert.isFalse(copied.exists(object));
		Assert.isFalse(copied.exists(DictionaryTestEnum.Plain));
		Assert.isFalse(copied.exists(key.method));
		Assert.isFalse(copied.iterator().hasNext());
		// a key that was an Int before is what it is set as now
		copied.set("3", 6);
		var listed:Dynamic = copied.keys().next();
		Assert.isTrue((listed is String));
		Assert.equals(5, count(dictionary.iterator()));
	}
	#end

	#if (cpp && haxe_ver >= 4.0)
	public function test_anyKey_weakKeys()
	{
		var weak = new Dictionary<Dynamic, Int>(true);
		var kept = new DictionaryTestText();
		weak[kept] = -1;
		weak["a"] = -2;
		weak[3] = -3;
		// AIR 32 drops a function that nothing else holds. A method is a new closure each time it is read here, so it stays
		var key = new DictionaryTestKey();
		weak[key.method] = -4;
		weak[createFunction(1)] = -5;
		fillAny(weak);
		// a second frame, over the stack slots where fillAny() left its last keys
		fillAny(new Dictionary<Dynamic, Int>());

		cpp.vm.Gc.run(true);

		Assert.isTrue(count(weak.iterator()) < 100);
		Assert.equals(-1, weak[kept]);
		Assert.equals(-2, weak["a"]);
		Assert.equals(-3, weak[3]);
		Assert.equals(-4, weak[key.method]);
		Assert.isTrue([for (value in weak.each()) value].indexOf(-5) > -1);
	}

	@:noinline private function fillAny(dictionary:Dictionary<Dynamic, Int>):Void
	{
		for (i in 0...200)
		{
			dictionary[new DictionaryTestText()] = i;
		}
	}
	#end

	public function test_remove_class()
	{
		var dictionary = new Dictionary<Class<Dynamic>, String>();
		dictionary.set(DictionaryTest, "a");
		dictionary.set(String, "b");
		Assert.isTrue(dictionary.remove(DictionaryTest));
		Assert.isFalse(dictionary.exists(DictionaryTest));
		Assert.isFalse(dictionary.remove(DictionaryTest));
		Assert.isNull(dictionary.get(DictionaryTest));
		Assert.equals("b", dictionary.get(String));
	}

	#if (!flash && !openfljs)
	public function test_asObjectMap()
	{
		// As with a Map: both are the same, and changes to one show in the other
		var key = new DictionaryTestKey();
		var dictionary = new Dictionary<DictionaryTestKey, Int>();
		dictionary[key] = 1;

		var map:haxe.ds.ObjectMap<DictionaryTestKey, Int> = dictionary;
		Assert.equals(1, map.get(key));
		var other = new DictionaryTestKey();
		map.set(other, 2);
		Assert.equals(2, dictionary[other]);

		dictionary = map;
		Assert.equals(1, dictionary[key]);
	}
	#end
}

private class DictionaryTestKey
{
	public function new() {}

	public function method():Void {}

	public function other():Void {}

	public function number():Int
	{
		return 7;
	}

	public static function fixed():Void {}

	public static function fixedToo():Void {}
}

// A key of any type, as an ActionScript Dictionary takes
private abstract DictionaryTestAnyKey(Dynamic) from Dynamic {}

// All of these have the same text, but each is a key of its own
private class DictionaryTestText
{
	public function new() {}

	public function toString():String
	{
		return "text";
	}
}

private enum DictionaryTestEnum
{
	Plain;
	With(value:Int);
}

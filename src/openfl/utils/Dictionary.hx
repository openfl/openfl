package openfl.utils;

#if (!flash || display)
#if (!openfljs || !js)
import haxe.ds.StringMap;
import haxe.ds.IntMap;
import haxe.ds.ObjectMap;
import haxe.ds.EnumValueMap;
import haxe.Constraints.Function;
import haxe.Constraints.IMap;
import openfl.utils._internal.AS3Number;
#if cpp
import haxe.ds.WeakMap;
#end

/**
	The Dictionary class lets you create a dynamic collection of properties,
	which uses strict equality for key comparison. When an object is used as a
	key, the object's identity is used to look up the object, and not the value
	returned from calling `toString()` on it.

	The following statements show the relationship between a Dictionary object
	and a key object:

	```haxe
	var dict = new Dictionary<Any, Any>();
	var obj:Any = {};
	var key:Any = {
		toString: function() {
			return "key";
		}
	};

	dict[key] = "Letters";
	Reflect.setField(obj, "key", "Letters");

	trace(dict[key] == "Letters"); // true
	trace(Reflect.field(obj, "key") == "Letters"); // true
	trace(Reflect.field(obj, Std.string(key)) == "Letters"); // true because key == "key" is true b/c key.toString == "key"
	trace(dict["key"] == "Letters"); // false because "key" === key is false
	dict.remove(key); // removes the key
	trace(dict[key] == null); // true
	```
**/
@:multiType(K)
abstract Dictionary<K, V>(IMap<K, V>)
{
	/**
		Creates a new Dictionary object. To remove a key from a Dictionary
		object, use the `delete` operator.

		@param weakKeys Instructs the Dictionary object to use "weak"
						references on object keys. If the only reference to an
						object is in the specified Dictionary object, the key
						is eligible for garbage collection and is removed from
						the table when the object is collected. The references
						are weak on Flash and on C++, and strong elsewhere.
	**/
	public function new(weakKeys:Bool = false);

	/**
		Returns `true` if `key` has a mapping, `false` otherwise.

		If key is `null`, the result is unspecified.
	**/
	public inline function exists(key:K):Bool
	{
		return this.exists(key);
	}

	/**
		Returns the current mapping of `key`.

		If no such mapping exists, `null` is returned.

		Note that a check like `dict.get(key) == null` can hold for two reasons:

		1. The Dictionary has no mapping for `key`
		2. The Dictionary has a mapping with a value of `null`

		If it is important to distinguish these cases, `exists()` should be used.

		If `key` is null, the result is unspecified.
	**/
	@:arrayAccess public inline function get(key:K):V
	{
		return this.get(key);
	}

	#if (haxe_ver >= "4.0.0")
	/**
		Returns an Iterator over the keys and values of this Dictionary.

		The order of values is undefined.
	**/
	public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return this.keyValueIterator();
	}
	#end

	/**
		Removes the mapping of `key` and returns `true` if such a mapping existed, `false` otherwise.

		If `key` is `null`, the result is unspecified.
	**/
	public inline function remove(key:K):Bool
	{
		return this.remove(key);
	}

	/**
		Maps `key` to `value`.

		If `key` already has a mapping, the previous value disappears.

		If `key` is `null`, the result is unspecified.
	**/
	@:arrayAccess public inline function set(key:K, value:V):V
	{
		this.set(key, value);
		return value;
	}

	/**
		Returns an Iterator over the keys of this Dictionary.

		The order of values is undefined.
	**/
	public inline function iterator():Iterator<K>
	{
		return this.keys();
	}

	/**
		Returns an Iterator over each of the values of this Dictionary.

		The order of values is undefined.
	**/
	public inline function each():Iterator<V>
	{
		return this.iterator();
	}

	// These come first, and name their types instead of asking for one that fits: a key of
	// one of them fits String too, and objects would all be the same text
	@:to private static function toDynamicMap<V>(t:IMap<Any, V>, weakKeys:Bool):IMap<Any, V>
	{
		return new AnyKeyMap<Any, V>(weakKeys);
	}

	@:to private static function toUtilsObjectKeyMap<V>(t:IMap<Object, V>, weakKeys:Bool):IMap<Object, V>
	{
		return new AnyKeyMap<Object, V>(weakKeys);
	}

	// Neko takes no function and no Bool for a key of an ObjectMap, and elsewhere it does not find a method again
	@:to private static function toFunctionMap<K:Function, V>(t:IMap<K, V>, weakKeys:Bool):IMap<K, V>
	{
		return new AnyKeyMap<K, V>(weakKeys);
	}

	@:to private static function toBoolMap<K:Bool, V>(t:IMap<K, V>, weakKeys:Bool):IMap<K, V>
	{
		return new AnyKeyMap<K, V>(weakKeys, true);
	}

	@:to private static function toStringMap<K:String, V>(t:IMap<K, V>, weakKeys:Bool):StringMap<V>
	{
		return new StringMap<V>();
	}

	@:to private static function toIntMap<K:Int, V>(t:IMap<K, V>, weakKeys:Bool):IntMap<V>
	{
		return new IntMap<V>();
	}

	@:to private static function toFloatMap<K:Float, V>(t:IMap<K, V>, weakKeys:Bool):FloatMap<K, V>
	{
		return new FloatMap<K, V>();
	}

	@:to private static function toEnumValueMapMap<K:EnumValue, V>(t:IMap<K, V>, weakKeys:Bool):EnumValueMap<K, V>
	{
		return new EnumValueMap<K, V>();
	}

	// not in the documentation, which joins the targets and needs the same conversions on all of them
	#if (cpp && !doc_gen)
	@:to private static function toObjectOrWeakMap<K:{}, V>(t:IMap<K, V>, weakKeys:Bool):IMap<K, V>
	{
		if (weakKeys) return cast new UtilsObjectMap<Object, V>(true);
		return new ObjectMap<K, V>();
	}
	#end

	// On C++, the one above makes the map, and this lets a Dictionary without weak keys go where an ObjectMap is asked for
	@:to private static function toObjectMap<K:{}, V>(t:IMap<K, V>, weakKeys:Bool):ObjectMap<K, V>
	{
		return new ObjectMap<K, V>();
	}

	@:to private static function toUtilsObjectMap<K:Object, V>(t:IMap<K, V>, weakKeys:Bool):UtilsObjectMap<K, V>
	{
		return new UtilsObjectMap<K, V>(weakKeys);
	}

	@:to private static function toClassMap<K:Class<Dynamic>, V>(t:IMap<K, V>, weakKeys:Bool):ClassMap<K, V>
	{
		return new ClassMap<K, V>();
	}

	@:from private static inline function fromStringMap<V>(map:StringMap<V>):Dictionary<String, V>
	{
		return cast map;
	}

	@:from private static inline function fromIntMap<V>(map:IntMap<V>):Dictionary<Int, V>
	{
		return cast map;
	}

	@:from private static inline function fromFloatMap<K:Float, V>(map:FloatMap<K, V>):Dictionary<K, V>
	{
		return cast map;
	}

	@:from private static inline function fromObjectMap<K:{}, V>(map:ObjectMap<K, V>):Dictionary<K, V>
	{
		return cast map;
	}

	@:from private static inline function fromUtilsObjectMap<K:Object, V>(map:UtilsObjectMap<K, V>):Dictionary<K, V>
	{
		return cast map;
	}

	@:from private static inline function fromClassMap<K:Class<Dynamic>, V>(map:ClassMap<K, V>):Dictionary<K, V>
	{
		return cast map;
	}
}

/**
	The keys of an ActionScript Dictionary, which can be of every kind at once.
	An object is a key by its identity, and anything else by its text, so that 1
	and "1" are the same key. A method is one key for each object, however many
	times it is read.

	A key that is not an object comes back as the Int or the String it was set
	with first. In Flash Player it is the Int for "1" too, on which a program that
	uses its own key as a String would fail here. A Bool comes back as its text, as
	in Flash Player, unless `hasBools` says that all the keys are Bools.

	A function is not held weakly, unlike in Flash Player: a method that is read
	for a key is an object that nothing else holds, and would go at once.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings(["checkstyle:Dynamic", "checkstyle:FieldDocComment"])
@:dox(hide) private class AnyKeyMap<K, V> implements IMap<K, V>
{
	// Haxe's enum values with arguments are the same key when they are equal
	@:noCompletion private var enums:EnumValueMap<Dynamic, V>;
	// the functions, and the value of each at the same index
	@:noCompletion private var functions:Array<Dynamic>;
	@:noCompletion private var functionValues:Array<V>;
	@:noCompletion private var hasBools:Bool;
	// the keys of `texts` that were set as an Int
	@:noCompletion private var ints:StringMap<Int>;
	@:noCompletion private var objects:UtilsObjectMap<Dynamic, V>;
	@:noCompletion private var texts:StringMap<V>;

	public function new(weakKeys:Bool, hasBools:Bool = false)
	{
		enums = new EnumValueMap<Dynamic, V>();
		functions = [];
		functionValues = [];
		this.hasBools = hasBools;
		ints = new StringMap<Int>();
		objects = new UtilsObjectMap<Dynamic, V>(weakKeys);
		texts = new StringMap<V>();
	}

	// null for an object
	@:noCompletion private static function getText(key:Dynamic):String
	{
		if (key == null) return "null";
		if ((key is String)) return key;
		if ((key is Float)) return AS3Number.toString(key);
		if ((key is Bool)) return key ? "true" : "false";
		return null;
	}

	@:noCompletion private function getObjects(key:Dynamic):IMap<Dynamic, V>
	{
		if (Reflect.isEnumValue(key)) return enums;
		return objects;
	}

	// Reading a method makes a new closure each time, which a map of objects does not find
	// again, and on Neko no function can be a key of one. JavaScript keeps the closure
	@:noCompletion private static inline function isFunction(key:Dynamic):Bool
	{
		return #if js false #else Reflect.isFunction(key) #end;
	}

	@:noCompletion private function indexOfFunction(key:Dynamic):Int
	{
		for (i in 0...functions.length)
		{
			if (Reflect.compareMethods(functions[i], key)) return i;
		}
		return -1;
	}

	#if haxe4
	public function clear():Void
	{
		enums.clear();
		functions = [];
		functionValues = [];
		ints.clear();
		objects.clear();
		texts.clear();
	}

	public function copy():AnyKeyMap<K, V>
	{
		var copied = new AnyKeyMap<K, V>(#if cpp @:privateAccess objects.weakMap != null #else false #end, hasBools);
		for (key in keys())
			copied.set(key, get(key));
		return copied;
	}
	#end

	public function exists(key:K):Bool
	{
		var text = getText(key);
		if (text != null) return texts.exists(text);
		if (isFunction(key)) return indexOfFunction(key) > -1;
		return getObjects(key).exists(key);
	}

	#if (haxe5 && haxe != "5.0.0-preview.1")
	public function size():Int
	{
		return texts.size() + enums.size() + functions.length + objects.size();
	}
	#end

	public function get(key:K):Null<V>
	{
		var text = getText(key);
		if (text != null) return texts.get(text);
		if (isFunction(key))
		{
			var index = indexOfFunction(key);
			return index > -1 ? functionValues[index] : null;
		}
		return getObjects(key).get(key);
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	public function keys():Iterator<K>
	{
		// a list, so that a loop may remove the keys it comes to
		var keys:Array<Dynamic> = [];
		for (text in texts.keys())
		{
			if (hasBools && text != "null") keys.push(text == "true");
			else keys.push(ints.exists(text) ? ints.get(text) : text);
		}
		for (key in enums.keys())
			keys.push(key);
		for (key in functions)
			keys.push(key);
		for (key in objects.keys())
			keys.push(key);
		return cast keys.iterator();
	}

	public function iterator():Iterator<V>
	{
		var values:Array<V> = [];
		for (value in texts)
			values.push(value);
		for (value in enums)
			values.push(value);
		for (value in functionValues)
			values.push(value);
		for (value in objects)
			values.push(value);
		return values.iterator();
	}

	public function remove(key:K):Bool
	{
		var text = getText(key);
		if (text != null)
		{
			ints.remove(text);
			return texts.remove(text);
		}
		if (isFunction(key))
		{
			var index = indexOfFunction(key);
			if (index == -1) return false;
			functions.splice(index, 1);
			functionValues.splice(index, 1);
			return true;
		}
		return getObjects(key).remove(key);
	}

	public function set(key:K, value:V):Void
	{
		var text = getText(key);
		if (text != null)
		{
			if ((key is Int) && !texts.exists(text)) ints.set(text, Std.int(cast key));
			texts.set(text, value);
		}
		else if (isFunction(key))
		{
			var index = indexOfFunction(key);
			if (index > -1)
			{
				functionValues[index] = value;
			}
			else
			{
				functions.push(key);
				functionValues.push(value);
			}
		}
		else
		{
			getObjects(key).set(key, value);
		}
	}

	public function toString():String
	{
		return "[" + [for (key in keys()) Std.string(key) + " => " + Std.string(get(key))].join(", ") + "]";
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:dox(hide) private class ClassMap<K:Class<Dynamic>, V> implements IMap<K, V>
{
	@:noCompletion private var types:Map<String, K>;
	@:noCompletion private var values:Map<String, V>;

	public function new():Void
	{
		types = new Map();
		values = new Map();
	}

	#if haxe4
	public function clear():Void
	{
		types.clear();
		values.clear();
	}
	#end

	#if haxe4
	public function copy():ClassMap<K, V>
	{
		var copied = new ClassMap<K, V>();
		for (key in keys())
			copied.set(key, get(key));
		return copied;
	}
	#end

	public function exists(key:K):Bool
	{
		return types.exists(Type.getClassName(key));
	}

	#if (haxe5 && haxe != "5.0.0-preview.1")
	public function size():Int
	{
		return types.size();
	}
	#end

	public function get(key:K):Null<V>
	{
		return values.get(Type.getClassName(key));
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	public function keys():Iterator<K>
	{
		return types.iterator();
	}

	public function iterator():Iterator<V>
	{
		return values.iterator();
	}

	public function remove(key:K):Bool
	{
		var name = Type.getClassName(key);
		values.remove(name);
		return types.remove(name);
	}

	public function set(key:K, value:V):Void
	{
		var name = Type.getClassName(key);

		types.set(name, key);
		values.set(name, value);
	}

	public function toString():String
	{
		return values.toString();
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:dox(hide) private class FloatMap<K:Float, V> implements IMap<K, V>
{
	@:noCompletion private var floatKeys:Array<K>;
	@:noCompletion private var values:Array<V>;

	public function new():Void
	{
		floatKeys = new Array<K>();
		values = new Array<V>();
	}

	#if haxe4
	public function clear():Void
	{
		floatKeys = new Array<K>();
		values = new Array<V>();
	}
	#end

	#if haxe4
	public function copy():FloatMap<K, V>
	{
		var copied = new FloatMap<K, V>();
		for (key in keys())
			copied.set(key, get(key));
		return copied;
	}
	#end

	public function exists(key:K):Bool
	{
		return indexOf(key) > -1;
	}

	#if (haxe5 && haxe != "5.0.0-preview.1")
	public function size():Int
	{
		return floatKeys.length;
	}
	#end

	public function get(key:K):Null<V>
	{
		var ind = indexOf(key);
		return ind > -1 ? values[ind] : null;
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	public function keys():Iterator<K>
	{
		return floatKeys.copy().iterator();
	}

	public function iterator():Iterator<V>
	{
		return values.copy().iterator();
	}

	public function remove(key:K):Bool
	{
		var ind = indexOf(key);

		if (ind > -1)
		{
			floatKeys.splice(ind, 1);
			values.splice(ind, 1);
			return true;
		}

		return false;
	}

	public function set(key:K, value:V):Void
	{
		insertSorted(key, value);
	}

	// NaN is no less and no more than another key, so it comes last, behind those that are sorted
	@:noCompletion private function getSortedLength():Int
	{
		var len = floatKeys.length;
		return len > 0 && Math.isNaN(floatKeys[len - 1]) ? len - 1 : len;
	}

	/**
		Binary search through floatKeys array, which is sorted, to find an index of a given key. If the array
		doesn't contain such key -1 is returned.
	**/
	@:noCompletion private function indexOf(key:K):Int
	{
		var len:Int = getSortedLength();
		if (Math.isNaN(key)) return len < floatKeys.length ? len : -1;

		var startIndex:Int = 0;
		var endIndex:Int = len - 1;

		if (len == 0)
		{
			return -1;
		}

		var midIndex:Int = 0;

		while (startIndex < endIndex)
		{
			midIndex = Math.floor((startIndex + endIndex) / 2);

			if (floatKeys[midIndex] == key)
			{
				return midIndex;
			}
			else if (floatKeys[midIndex] > key)
			{
				endIndex = midIndex - 1;
			}
			else
			{
				startIndex = midIndex + 1;
			}
		}

		if (floatKeys[startIndex] == key)
		{
			return startIndex;
		}
		else
		{
			return -1;
		}
	}

	/**
		Insert the key at a proper index in the array and return the index. The array must will remain sorted.
				  The keys are unique so if the key already existis in the array it isn't added but it's index is returned.
	**/
	@:noCompletion private function insertSorted(key:K, value:V):Void
	{
		var len:Int = getSortedLength();
		if (Math.isNaN(key))
		{
			floatKeys[len] = key;
			values[len] = value;
			return;
		}

		var startIndex:Int = 0;
		var endIndex:Int = len - 1;

		if (len == 0)
		{
			floatKeys.insert(0, key);
			values.insert(0, value);
			return;
		}

		var midIndex:Int = 0;
		while (startIndex < endIndex)
		{
			midIndex = Math.floor((startIndex + endIndex) / 2);

			if (floatKeys[midIndex] == key)
			{
				values[midIndex] = value;
				return;
			}
			else if (floatKeys[midIndex] > key)
			{
				endIndex = midIndex - 1;
			}
			else
			{
				startIndex = midIndex + 1;
			}
		}

		if (floatKeys[startIndex] > key)
		{
			floatKeys.insert(startIndex, key);
			values.insert(startIndex, value);
		}
		else if (floatKeys[startIndex] < key)
		{
			floatKeys.insert(startIndex + 1, key);
			values.insert(startIndex + 1, value);
		}
		else
		{
			values[startIndex] = value;
		}
	}

	public function toString():String
	{
		return values.toString();
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
@:dox(hide) private class UtilsObjectMap<K:Object, V> implements IMap<K, V>
{
	@:noCompletion private var map:ObjectMap<{}, V>;
	#if cpp
	// What a dictionary with weak keys holds its object keys in. Its other keys stay in map
	@:noCompletion private var weakMap:WeakMap<{}, V>;
	#end

	public function new(weakKeys:Bool = false):Void
	{
		map = new ObjectMap<{}, V>();

		#if cpp
		if (weakKeys) weakMap = new WeakMap<{}, V>();
		#end
	}

	#if cpp
	// A function or a value becomes another object each time it is passed as a key, one that
	// nothing else holds: held weakly, it would go at the next collection. So would a class,
	// which the garbage collector doesn't mark, as it is never collected
	@:noCompletion private static inline function __isHeldWeakly(key:Dynamic):Bool
	{
		return Reflect.isObject(key)
			&& !#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (key, String)
			&& !#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (key, Class);
	}
	#end

	#if haxe4
	public function clear():Void
	{
		#if cpp
		if (weakMap != null) weakMap.clear();
		#end

		map.clear();
	}
	#end

	#if haxe4
	public function copy():UtilsObjectMap<K, V>
	{
		var copied = new UtilsObjectMap<K, V>(#if cpp weakMap != null #end);
		for (key in keys())
			copied.set(key, get(key));
		return copied;
	}
	#end

	public function exists(key:K):Bool
	{
		#if cpp
		if (weakMap != null && __isHeldWeakly(key)) return weakMap.exists(cast key);
		#end

		return map.exists(cast key);
	}

	#if (haxe5 && haxe != "5.0.0-preview.1")
	public function size():Int
	{
		#if cpp
		if (weakMap != null) return map.size() + weakMap.size();
		#end

		return map.size();
	}
	#end

	public function get(key:K):Null<V>
	{
		#if cpp
		if (weakMap != null && __isHeldWeakly(key)) return weakMap.get(cast key);
		#end

		return map.get(cast key);
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	public function keys():Iterator<K>
	{
		#if cpp
		if (weakMap != null) return cast new UtilsObjectMapIterator<{}>(map.keys(), weakMap.keys());
		#end

		return cast map.keys();
	}

	public function iterator():Iterator<V>
	{
		#if cpp
		if (weakMap != null) return new UtilsObjectMapIterator<V>(map.iterator(), weakMap.iterator());
		#end

		return cast map.iterator();
	}

	public function remove(key:K):Bool
	{
		#if cpp
		if (weakMap != null && __isHeldWeakly(key)) return weakMap.remove(cast key);
		#end

		return map.remove(cast key);
	}

	public function set(key:K, value:V):Void
	{
		#if cpp
		if (weakMap != null && __isHeldWeakly(key))
		{
			weakMap.set(cast key, value);
			return;
		}
		#end

		map.set(cast key, value);
	}

	public function toString():String
	{
		#if cpp
		if (weakMap != null)
		{
			var entries = [];
			for (key in keys())
				entries.push(Std.string(key) + " => " + Std.string(get(key)));
			return "[" + entries.join(", ") + "]";
		}
		#end

		return map.toString();
	}
}

#if cpp
// The keys or the values of the two maps of a dictionary with weak keys, one after the other
@SuppressWarnings("checkstyle:FieldDocComment")
@:dox(hide) private class UtilsObjectMapIterator<T>
{
	@:noCompletion private var first:Iterator<T>;
	@:noCompletion private var second:Iterator<T>;

	public function new(first:Iterator<T>, second:Iterator<T>)
	{
		this.first = first;
		this.second = second;
	}

	public function hasNext():Bool
	{
		return first.hasNext() || second.hasNext();
	}

	public function next():T
	{
		return first.hasNext() ? first.next() : second.next();
	}
}
#end
#else
@SuppressWarnings("checkstyle:FieldDocComment")
abstract Dictionary<K, V>(DictionaryData<K, V>)
{
	public function new(weakKeys:Bool = false)
	{
		this = new DictionaryData();
	}

	public inline function exists(key:K):Bool
	{
		return this.exists(key);
	}

	@:arrayAccess public inline function get(key:K):V
	{
		return this.get(key);
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return this.keyValueIterator();
	}
	#end

	public inline function remove(key:K):Bool
	{
		return this.remove(key);
	}

	@:arrayAccess public inline function set(key:K, value:V):V
	{
		this.set(key, value);
		return value;
	}

	public inline function iterator():Iterator<K>
	{
		return this.keys();
	}

	public inline function each():Iterator<V>
	{
		return this.iterator();
	}
}

@:meta(JSDynamicOverride(getMethod = "get", setMethod = "set", deleteMethod = "remove", inMethod = "exists"))
@:meta(JSForInOverride(iteratorMethod = "keys", iteratorHasNextMethod = "hasNext", iteratorNextMethod = "next"))
@:meta(JSForEachOverride(iteratorMethod = "iterator", iteratorHasNextMethod = "hasNext", iteratorNextMethod = "next"))
@SuppressWarnings("checkstyle:FieldDocComment")
@:noCompletion @:dox(hide) class DictionaryData<K, V> implements haxe.Constraints.IMap<K, V>
{
	#if haxe4
	@:noCompletion private var jsMap:js.lib.Map<K, V>;
	#else
	@:noCompletion private var objectMap:ObjectMap<K, V>;
	#end

	public inline function new(weakKeys:Bool = false)
	{
		#if haxe4
		jsMap = new js.lib.Map();
		#else
		objectMap = new ObjectMap();
		#end
	}

	public inline function get(key:K):V
	{
		#if haxe4
		return jsMap.get(key);
		#else
		return objectMap.get(key);
		#end
	}

	public inline function set(key:K, value:V):Void
	{
		#if haxe4
		jsMap.set(key, value);
		#else
		objectMap.set(key, value);
		#end
	}

	public inline function exists(key:K):Bool
	{
		#if haxe4
		return jsMap.has(key);
		#else
		return objectMap.exists(key);
		#end
	}

	public inline function remove(key:K):Bool
	{
		#if haxe4
		return jsMap.delete(key);
		#else
		return objectMap.remove(key);
		#end
	}

	public inline function keys():Iterator<K>
	{
		#if haxe4
		#if (haxe_ver >= 4.1)
		return new js.lib.HaxeIterator(jsMap.keys());
		#else
		var a = [];
		var jsIterator = jsMap.keys();
		while (true)
		{
			var next = jsIterator.next();
			if (next.done)
			{
				break;
			}
			a.push(next.value);
		}
		return a.iterator();
		#end
		#else
		return objectMap.keys();
		#end
	}

	public inline function iterator():Iterator<V>
	{
		#if haxe4
		#if (haxe_ver >= 4.1)
		return new js.lib.HaxeIterator(jsMap.values());
		#else
		var a = [];
		var jsIterator = jsMap.values();
		while (true)
		{
			var next = jsIterator.next();
			if (next.done)
			{
				break;
			}
			a.push(next.value);
		}
		return a.iterator();
		#end
		#else
		return objectMap.iterator(key);
		#end
	}

	#if haxe4
	public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	#if haxe4
	public inline function clear():Void
	{
		#if haxe4
		jsMap.clear();
		#else
		objectMap.clear();
		#end
	}
	#end

	#if haxe4
	public inline function copy():DictionaryData<K, V>
	{
		var copied = new DictionaryData<K, V>();
		for (key in keys())
			copied.set(key, get(key));
		return copied;
	}
	#end

	public inline function toString():String
	{
		var s = new StringBuf();
		s.add("[");
		var it = keyValueIterator();
		for (i in it)
		{
			s.add(Std.string(i.key));
			s.add(" => ");
			s.add(Std.string(i.value));
			if (it.hasNext()) s.add(", ");
		}
		s.add("]");
		return s.toString();
	}
}
#end
#else
@SuppressWarnings("checkstyle:FieldDocComment")
abstract Dictionary<K, V>(flash.utils.Dictionary) from flash.utils.Dictionary to flash.utils.Dictionary
{
	public function new(weakKeys:Bool = false)
	{
		this = new flash.utils.Dictionary(weakKeys);
	}

	public inline function exists(key:K):Bool
	{
		return (untyped this[key] != untyped __global__["undefined"]);
	}

	@:arrayAccess public inline function get(key:K):V
	{
		return untyped this[key];
	}

	#if haxe4
	@:runtime public inline function keyValueIterator():KeyValueIterator<K, V>
	{
		return new haxe.iterators.MapKeyValueIterator(untyped this);
	}
	#end

	public inline function remove(key:K):Bool
	{
		var exists = (this : Dictionary<K, V>).exists(key);
		untyped __delete__(this, key);
		return exists;
	}

	@:arrayAccess public inline function set(key:K, value:V):V
	{
		return untyped this[key] = value;
	}

	public inline function iterator():Iterator<K>
	{
		return untyped __keys__(this).iterator();
	}

	@:analyzer(ignore) public function each():Iterator<V>
	{
		return untyped {
			ref: this,
			it: iterator(),
			hasNext: function()
			{
				return __this__.it.hasNext();
			},
			next: function()
			{
				return get(__this__.it.next());
			}
		}
	}
}
#end

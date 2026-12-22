package openfl.utils._internal;

#if !flash
import haxe.ds.IntMap;
import haxe.ds.StringMap;
import haxe.Constraints.IMap;
import openfl.utils.Dictionary;

/**
	A Dictionary while it is read from AMF, which can have keys of every kind.
	A map of Haxe has one kind of keys, so `toMap()` gives the map for the keys
	that there are, or this one when no other could hold them all. The map is
	the same one after more keys of its kind.

	A key is the same as its string in ActionScript 3.0, unless it is an
	object, and one that is a whole number comes back as an Int.
**/
@:noCompletion
@SuppressWarnings(["checkstyle:Dynamic", "checkstyle:FieldDocComment"])
class AMFDictionary implements IMap<Dynamic, Dynamic>
{
	#if (openfljs && js)
	@:noCompletion private var __dictionary:Dictionary<Dynamic, Dynamic>;
	#end
	@:noCompletion private var __ints:IntMap<Dynamic>;
	@:noCompletion private var __objects:IMap<Dynamic, Dynamic>;
	@:noCompletion private var __strings:StringMap<Dynamic>;
	@:noCompletion private var __weakKeys:Bool;

	public function new(weakKeys:Bool)
	{
		__weakKeys = weakKeys;
		__reset();
	}

	public function toMap():Dynamic
	{
		#if (openfljs && js)
		if (__dictionary == null) __dictionary = new Dictionary(__weakKeys);
		for (key in keys())
		{
			__dictionary.set(key, get(key));
		}
		return __dictionary;
		#else
		var hasInts = __ints.keys().hasNext();
		var hasStrings = __strings.keys().hasNext();
		if (__objects.keys().hasNext()) return hasInts || hasStrings ? this : __objects;
		if (hasInts && !hasStrings) return __ints;
		for (key in __ints.keys())
		{
			__strings.set(Std.string(key), __ints.get(key));
		}
		return __strings;
		#end
	}

	/**
		The number that a string is the name of, as it is written, or null.
	**/
	public static function parseIndex(name:String):Null<Int>
	{
		var value = Std.parseInt(name);
		return value != null && Std.string(value) == name ? value : null;
	}

	@:noCompletion private static function __getKey(key:Dynamic):Dynamic
	{
		if ((key is Int)) return Std.int(key);
		if (!(key is String) && !(key is Float) && !(key is Bool)) return key;
		var name = Std.string(key);
		var index = parseIndex(name);
		return index != null ? index : name;
	}

	@:noCompletion private function __getMap(key:Dynamic):IMap<Dynamic, Dynamic>
	{
		if ((key is Int)) return cast __ints;
		if ((key is String)) return cast __strings;
		return __objects;
	}

	@:noCompletion private function __reset():Void
	{
		__ints = new IntMap();
		__objects = cast new Dictionary<{}, Dynamic>(__weakKeys);
		__strings = new StringMap();
	}

	#if haxe4
	public function clear():Void
	{
		__reset();
	}

	public function copy():IMap<Dynamic, Dynamic>
	{
		var copied = new AMFDictionary(__weakKeys);
		for (key in keys())
		{
			copied.set(key, get(key));
		}
		return copied;
	}

	public function keyValueIterator():KeyValueIterator<Dynamic, Dynamic>
	{
		return new haxe.iterators.MapKeyValueIterator(this);
	}
	#end

	#if (haxe5 && haxe != "5.0.0-preview.1")
	public function size():Int
	{
		return __ints.size() + __strings.size() + __objects.size();
	}
	#end

	public function exists(key:Dynamic):Bool
	{
		key = __getKey(key);
		return __getMap(key).exists(key);
	}

	public function get(key:Dynamic):Dynamic
	{
		key = __getKey(key);
		return __getMap(key).get(key);
	}

	public function iterator():Iterator<Dynamic>
	{
		return [for (key in keys()) get(key)].iterator();
	}

	public function keys():Iterator<Dynamic>
	{
		var all:Array<Dynamic> = [for (key in __ints.keys()) key];
		for (key in __strings.keys())
		{
			all.push(key);
		}
		for (key in __objects.keys())
		{
			all.push(key);
		}
		return all.iterator();
	}

	public function remove(key:Dynamic):Bool
	{
		key = __getKey(key);
		return __getMap(key).remove(key);
	}

	public function set(key:Dynamic, value:Dynamic):Void
	{
		key = __getKey(key);
		__getMap(key).set(key, value);
	}

	public function toString():String
	{
		return "[" + [for (key in keys()) Std.string(key) + " => " + Std.string(get(key))].join(", ") + "]";
	}
}
#end

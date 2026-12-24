package openfl.utils._internal;

import haxe.Constraints.IMap;
import openfl.errors.ReferenceError;
import openfl.errors.StackOverflowError;
import openfl.errors.TypeError;
import openfl.utils.ByteArray.ByteArrayData;
import openfl.utils.JSON;
import openfl.utils.Namespace;

/**
	JSON.stringify() as Flash Player and AIR have it (ECMA-262 section
	15.12.3, with ActionScript 3.0's additions): the readable properties of
	class instances, Vectors written as arrays, the default encodings of
	Date, ByteArray, Dictionary, XML and XMLList, and Flash's errors.
**/
@:noCompletion class JSONWriter
{
	// the deepest nesting written, kept well within the stack of every target
	@:noCompletion private static inline var MAX_DEPTH:Int = 1000;

	@:noCompletion private static var __classes:Map<String, ClassProperties> = new Map();
	@:noCompletion private static var __days:Array<String> = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
	// a value that gives no output, for a property a replacer array names that an object lacks
	@:noCompletion private static var __missing:Dynamic = {};
	@:noCompletion private static var __months:Array<String> = [
		"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
	];

	@:noCompletion private var __active:Array<Dynamic>;
	@:noCompletion private var __buffer:StringBuf;
	@:noCompletion private var __gap:String;
	@:noCompletion private var __indent:String;
	@:noCompletion private var __names:Array<String>;
	@:noCompletion private var __replacer:Dynamic;
	@:noCompletion private var __undefined:Dynamic;

	@:noCompletion private function new(names:Array<String>, replacer:Dynamic, gap:String)
	{
		__names = names;
		__replacer = replacer;
		__gap = gap;
		__indent = "";
		__active = [];
		__buffer = new StringBuf();
		__undefined = JSON.__undefined;
	}

	public static function stringify(value:Dynamic, replacer:Dynamic, space:Dynamic):String
	{
		var names:Array<String> = null;
		var replacerFunction:Dynamic = null;
		if (replacer != null)
		{
			// as in Flash, a Vector is not a replacer array
			var list = __isVector(replacer) ? null : __elements(replacer);
			if (list != null)
			{
				names = __propertyList(list);
			}
			else if (Reflect.isFunction(replacer))
			{
				replacerFunction = replacer;
			}
			else
			{
				throw new TypeError("Error #1131: Replacer argument to JSON stringifier must be an array or a two parameter function.", 1131);
			}
		}

		var gap = "";
		if ((space is String))
		{
			var text:String = space;
			gap = text.substr(0, 10);
		}
		else if ((space is Float))
		{
			var count = Math.ffloor(space);
			if (count > 10) count = 10;
			var buffer = new StringBuf();
			// false for NaN as well
			while (count > 0)
			{
				buffer.addChar(" ".code);
				count--;
			}
			gap = buffer.toString();
		}

		var writer = new JSONWriter(names, replacerFunction, gap);
		var holder:Dynamic = {};
		Reflect.setField(holder, "", value);
		if (!writer.__writeProperty(holder, "", value, "", false)) return null;
		return writer.__buffer.toString();
	}

	/**
		The live elements of an array of the runtime's, a Haxe array or an
		OpenFL Vector (a copy), or `null` for any other value.
	**/
	@:noCompletion private static function __elements(value:Dynamic):Array<Dynamic>
	{
		var arrayElements = JSON.__arrayElements;
		if (arrayElements != null)
		{
			var elements = arrayElements(value);
			if (elements != null) return elements;
		}
		if ((value is Array)) return value;
		if (__isVector(value))
		{
			var length:Int = Reflect.getProperty(value, "length");
			var get = Reflect.field(value, "get");
			return [for (i in 0...length) Reflect.callMethod(value, get, [i])];
		}
		return null;
	}

	@:noCompletion private static function __isVector(value:Dynamic):Bool
	{
		var type = Type.getClass(value);
		if (type == null) return false;
		var name = Type.getClassName(type);
		#if js
		if (name == null) return false;
		#end
		return StringTools.startsWith(name, "openfl._Vector.") && StringTools.endsWith(name, "Vector");
	}

	/**
		The names a replacer array lists: its strings, and its numbers as
		ActionScript 3.0 writes them, each once.
	**/
	@:noCompletion private static function __propertyList(list:Array<Dynamic>):Array<String>
	{
		var names:Array<String> = [];
		for (item in list)
		{
			var name:String = null;
			if ((item is String))
			{
				name = item;
			}
			else if ((item is Float))
			{
				name = AS3Number.toString(item);
			}
			if (name != null && names.indexOf(name) < 0) names.push(name);
		}
		return names;
	}

	@:noCompletion private static function __dateString(date:Date):String
	{
		if (Math.isNaN(date.getTime())) return "Invalid Date";
		#if haxe4
		var offset = -date.getTimezoneOffset();
		#else
		// from the time of day here and in UTC, which leaves out the day: no more than 13 hours ahead or 10 behind
		var offset = date.getHours() * 60 + date.getMinutes() - Math.floor(date.getTime() / 60000) % 1440;
		while (offset > 780) offset -= 1440;
		while (offset < -600) offset += 1440;
		#end
		var sign = offset < 0 ? "-" : "+";
		if (offset < 0) offset = -offset;
		return __days[date.getDay()] + " " + __months[date.getMonth()] + " " + date.getDate() + " " + __pad(date.getHours()) + ":"
			+ __pad(date.getMinutes()) + ":" + __pad(date.getSeconds()) + " GMT" + sign + __pad(Std.int(offset / 60)) + __pad(offset % 60) + " "
			+ date.getFullYear();
	}

	@:noCompletion private static function __pad(value:Int):String
	{
		return value < 10 ? "0" + value : Std.string(value);
	}

	/**
		Whether a value, after toJSON() and the replacer, gives no output: as
		ActionScript 3.0's `undefined`, a function or a Namespace do.
	**/
	@:noCompletion private function __isNothing(value:Dynamic):Bool
	{
		return value == __missing || (__undefined != null && value == __undefined) || Reflect.isFunction(value) || (value is Namespace);
	}

	/**
		What `stringify()` writes in place of a value before the replacer sees
		it: what its toJSON() method returns, or the default encoding of a
		class that Flash gives a toJSON() method.
	**/
	@:noCompletion private function __toJSON(key:String, value:Dynamic):Dynamic
	{
		switch (Type.typeof(value))
		{
			case TObject:
				var method = Reflect.field(value, "toJSON");
				if (Reflect.isFunction(method)) return Reflect.callMethod(value, method, [key]);

			case TClass(type):
				// OpenFL's Vectors have a toJSON() of their own, for JavaScript
				if (type == String || type == Array || __isVector(value)) return value;
				// first, as JavaScript's Date has a toJSON() that gives another text
				if ((value is Date)) return __dateString(value);
				var method = Reflect.field(value, "toJSON");
				if (Reflect.isFunction(method)) return Reflect.callMethod(value, method, [key]);
				if ((value is ByteArrayData)) return "ByteArray";
				if ((value is IMap)) return "Dictionary";

			default:
		}
		return value;
	}

	@:noCompletion private function __writeProperty(holder:Dynamic, key:String, value:Dynamic, prefix:String, withKey:Bool):Bool
	{
		value = __toJSON(key, value);
		if (__replacer != null) value = Reflect.callMethod(holder, __replacer, [key, value]);
		if (__isNothing(value)) return false;

		__buffer.add(prefix);
		if (withKey)
		{
			__quote(key);
			__buffer.addChar(":".code);
			if (__gap != "") __buffer.addChar(" ".code);
		}
		__writeValue(value);
		return true;
	}

	@:noCompletion private function __writeValue(value:Dynamic):Void
	{
		switch (Type.typeof(value))
		{
			case TNull:
				__buffer.add("null");

			case TBool:
				__buffer.add(value ? "true" : "false");

			case TInt, TFloat:
				var number:Float = value;
				__buffer.add(Math.isFinite(number) ? AS3Number.toString(number) : "null");

			case TObject:
				if ((value is Class) || (value is Enum))
				{
					// as Flash writes a class: its prototype, an empty object
					__buffer.add("{\"prototype\":{}}");
				}
				else
				{
					__writeObject(value, null);
				}

			case TClass(type):
				if (type == String)
				{
					__quote(value);
					return;
				}
				var elements = __elements(value);
				if (elements != null)
				{
					__writeArray(value, elements);
				}
				else
				{
					__writeObject(value, __properties(type));
				}

			case TEnum(_):
				__buffer.add(Std.string(Type.enumIndex(value)));

			default:
				__buffer.add("null");
		}
	}

	@:noCompletion private function __enter(value:Dynamic, open:Int):String
	{
		if (__active.indexOf(value) >= 0)
		{
			throw new TypeError("Error #1129: Cyclic structure cannot be converted to JSON string.", 1129);
		}
		if (__active.length >= MAX_DEPTH) throw new StackOverflowError("Error #1023: Stack overflow occurred.", 1023);
		__active.push(value);
		__buffer.addChar(open);
		var outer = __indent;
		__indent += __gap;
		return outer;
	}

	@:noCompletion private function __leave(outer:String, wrote:Bool, close:Int):Void
	{
		if (wrote && __gap != "")
		{
			__buffer.addChar("\n".code);
			__buffer.add(outer);
		}
		__buffer.addChar(close);
		__indent = outer;
		__active.pop();
	}

	@:noCompletion private function __writeArray(value:Dynamic, elements:Array<Dynamic>):Void
	{
		var outer = __enter(value, "[".code);
		var prefix = __gap == "" ? "" : "\n" + __indent;
		var separator = __gap == "" ? "," : ",\n" + __indent;
		var length = elements.length;
		for (i in 0...length)
		{
			// read as the elements are now, since a replacer may change them
			var element = i < elements.length ? elements[i] : __undefined;
			if (!__writeProperty(value, Std.string(i), element, prefix, false))
			{
				__buffer.add(prefix);
				__buffer.add("null");
			}
			prefix = separator;
		}
		__leave(outer, length > 0, "]".code);
	}

	@:noCompletion private function __writeObject(value:Dynamic, properties:ClassProperties):Void
	{
		var outer = __enter(value, "{".code);
		var prefix = __gap == "" ? "" : "\n" + __indent;
		var separator = __gap == "" ? "," : ",\n" + __indent;
		var wrote = false;

		var names:Array<String>;
		if (__names != null)
		{
			names = __names;
		}
		else if (properties != null)
		{
			// variables first, then getters, then fields added to this object
			names = properties.variables.concat(properties.getters);
			for (field in Reflect.fields(value))
			{
				if (!properties.declares(field)) names.push(field);
			}
		}
		else
		{
			names = Reflect.fields(value);
		}

		for (name in names)
		{
			if (__writeProperty(value, name, __read(value, name, properties), prefix, true))
			{
				prefix = separator;
				wrote = true;
			}
		}
		__leave(outer, wrote, "}".code);
	}

	@:noCompletion private function __read(value:Dynamic, name:String, properties:ClassProperties):Dynamic
	{
		if (properties == null)
		{
			return Reflect.hasField(value, name) ? Reflect.field(value, name) : __missing;
		}
		if (properties.getters.indexOf(name) >= 0) return Reflect.getProperty(value, name);
		if (properties.variables.indexOf(name) >= 0 || Reflect.hasField(value, name))
		{
			return Reflect.field(value, name);
		}

		// only a replacer array names a property that may not be there; a class
		// instance does not take new properties, so as in Flash this is an error,
		// and a property with a setter but no getter or storage is write-only
		var className = Type.getClassName(Type.getClass(value));
		if (properties.setters.indexOf(name) >= 0)
		{
			throw new ReferenceError("Error #1077: Illegal read of write-only property " + name + " on " + className + ".", 1077);
		}
		throw new ReferenceError("Error #1069: Property " + name + " not found on " + className + " and there is no default value.", 1069);
	}

	@:noCompletion private function __quote(text:String):Void
	{
		var buffer = __buffer;
		buffer.addChar("\"".code);
		var start = 0;
		var length = text.length;
		var i = 0;
		while (i < length)
		{
			var c = StringTools.fastCodeAt(text, i);
			if (c >= 0x20 && c != "\"".code && c != "\\".code #if target.utf16 && (c < 0xD800 || c > 0xDFFF) #end)
			{
				i++;
				continue;
			}
			#if target.utf16
			if (c >= 0xD800 && c <= 0xDBFF && i + 1 < length)
			{
				var next = StringTools.fastCodeAt(text, i + 1);
				if (next >= 0xDC00 && next <= 0xDFFF)
				{
					i += 2;
					continue;
				}
			}
			#end

			if (i > start) buffer.addSub(text, start, i - start);
			i++;
			start = i;
			switch (c)
			{
				case "\"".code:
					buffer.add("\\\"");
				case "\\".code:
					buffer.add("\\\\");
				case 8:
					buffer.add("\\b");
				case 9:
					buffer.add("\\t");
				case 10:
					buffer.add("\\n");
				case 12:
					buffer.add("\\f");
				case 13:
					buffer.add("\\r");
				default:
					if (c < 0x20)
					{
						buffer.add("\\u00");
						buffer.add(StringTools.hex(c, 2).toLowerCase());
					}
					else
					{
						// a surrogate that is not one of a pair, as Flash writes it
						buffer.addChar(0xFFFD);
					}
			}
		}
		if (length > start) buffer.addSub(text, start, length - start);
		buffer.addChar("\"".code);
	}

	@:noCompletion private static function __properties(type:Class<Dynamic>):ClassProperties
	{
		var name = Type.getClassName(type);
		#if js
		// a class of JavaScript's own, whose objects are written as plain ones
		if (name == null) return null;
		#end
		var properties = __classes.get(name);
		if (properties == null)
		{
			var fields = Type.getInstanceFields(type);
			var hidden:Array<String> = [];
			#if (haxe_ver >= 4.1)
			// an Error has a message, a name and an errorID, as in Flash, and
			// not the other fields of the haxe.Exception that OpenFL's extends
			var superClass = type;
			while (superClass != null && superClass != haxe.Exception)
			{
				superClass = Type.getSuperClass(superClass);
			}
			if (superClass != null)
			{
				for (field in Type.getInstanceFields(haxe.Exception))
				{
					if (field == "get_message") continue;
					fields.remove(field);
					// JavaScript keeps some of them on the object itself, as `stack`
					if (StringTools.startsWith(field, "get_")) hidden.push(field.substr(4));
				}
			}
			#end
			properties = new ClassProperties(fields, hidden);
			__classes.set(name, properties);
		}
		return properties;
	}
}

/**
	What `stringify()` reads of a class: its fields as reflection gives them,
	without those whose names start with `_`, which Haxe code keeps private.
	A field with a `get_` method is a getter, and a field with only a `set_`
	method is write-only. The others are variables, or methods, which give no
	output as any function does.
**/
@:noCompletion private class ClassProperties
{
	public var getters:Array<String>;
	public var hidden:Array<String>;
	public var setters:Array<String>;
	public var variables:Array<String>;

	public function new(fields:Array<String>, hidden:Array<String>)
	{
		this.hidden = hidden;
		getters = [];
		setters = [];
		variables = [];
		for (field in fields)
		{
			if (StringTools.startsWith(field, "get_"))
			{
				__add(getters, field.substr(4));
			}
			else if (StringTools.startsWith(field, "set_"))
			{
				__add(setters, field.substr(4));
			}
		}
		// the get_ and set_ methods stay among the variables, as functions give no output
		for (field in fields)
		{
			if (!StringTools.startsWith(field, "_") && getters.indexOf(field) < 0) variables.push(field);
		}
	}

	public function declares(field:String):Bool
	{
		return StringTools.startsWith(field, "_")
			|| variables.indexOf(field) >= 0
			|| getters.indexOf(field) >= 0
			// hxcpp lists a property that has no variable behind it too
			|| setters.indexOf(field) >= 0
			|| hidden.indexOf(field) >= 0;
	}

	private static function __add(list:Array<String>, name:String):Void
	{
		if (!StringTools.startsWith(name, "_")) list.push(name);
	}
}

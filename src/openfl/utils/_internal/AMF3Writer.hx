package openfl.utils._internal;

#if !flash
import haxe.ds.IntMap;
import haxe.ds.ObjectMap;
import haxe.ds.StringMap;
import haxe.io.Bytes;
import haxe.Constraints.IMap;
import openfl.utils.ByteArray;

/**
	Writes values as AMF3, the format of ActionScript 3.0. Strings, objects and
	the traits of objects (their class and the names of their members) are
	written once, and by a number after that.
**/
@:access(openfl.utils.ObjectOutput)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMF3Writer extends AMFWriter
{
	/**
		If a value that cannot be written is null rather than an error. It is
		one within an object that OpenFL always wrote without an error, whatever
		it held: a Vector, an object of a class or a map that is not Haxe's
		usual one, which were null as a whole, and an object that writes itself.
		So is an object that writes itself and has no alias, because reading it
		would be an error where reading null was none.
	**/
	@:noCompletion private var __isTolerant:Bool = false;

	@:noCompletion private var __stringCount:Int;
	@:noCompletion private var __strings:Map<String, Int>;
	@:noCompletion private var __traits:Map<String, Int>;
	@:noCompletion private var __traitsCount:Int;

	public function new(output:ByteArrayData)
	{
		super(output);
		__stringCount = 0;
		__strings = new Map();
		__traits = new Map();
		__traitsCount = 0;
	}

	override public function writeDynamicProperty(name:String, value:Dynamic):Void
	{
		__writeText(name);
		write(value);
	}

	@:noCompletion private function __getMember(object:Dynamic, name:String):Dynamic
	{
		try
		{
			return Reflect.getProperty(object, name);
		}
		catch (e:Dynamic)
		{
			// the getter of a property can throw an error of its own
			return null;
		}
	}

	@:noCompletion override private function __takesName(name:String):Bool
	{
		// an empty one ends the properties, so Flash Player leaves it out,
		// though not when a program's `dynamicPropertyWriter` gives it
		return name != "";
	}

	/**
		Writes the marker of a kind of object, and true if a reference to the
		object could be written after it, since it was written before.
	**/
	@:noCompletion private function __startObject(marker:Int, value:Dynamic):Bool
	{
		output.writeByte(marker);
		var reference = __getReference(value);
		if (reference == -1) return false;
		__writeUInt29(reference << 1);
		return true;
	}

	/**
		Writes a string without a marker, as the names of members are, or a
		reference to it. The empty string has no reference.
	**/
	@:noCompletion private function __writeText(value:String):Void
	{
		if (value == "")
		{
			output.writeByte(0x01);
			return;
		}

		if (__strings.exists(value))
		{
			__writeUInt29(__strings.get(value) << 1);
			return;
		}

		__strings.set(value, __stringCount++);
		__writeUTF(value);
	}

	/**
		Writes the length in bytes of a string, and the string.
	**/
	@:noCompletion private function __writeUTF(value:String):Void
	{
		var bytes = Bytes.ofString(value);
		__writeUInt29(bytes.length << 1 | 1);
		output.writeBytes(bytes);
	}

	/**
		Writes the lowest 29 bits of a number in one to four bytes: seven bits
		in each, except eight in a fourth.
	**/
	@:noCompletion private function __writeUInt29(value:Int):Void
	{
		value &= 0x1FFFFFFF;
		if (value < 0x80)
		{
			output.writeByte(value);
		}
		else if (value < 0x4000)
		{
			output.writeByte(value >> 7 | 0x80);
			output.writeByte(value & 0x7F);
		}
		else if (value < 0x200000)
		{
			output.writeByte(value >> 14 | 0x80);
			output.writeByte(value >> 7 | 0x80);
			output.writeByte(value & 0x7F);
		}
		else
		{
			output.writeByte(value >> 22 | 0x80);
			output.writeByte(value >> 15 | 0x80);
			output.writeByte(value >> 8 | 0x80);
			output.writeByte(value);
		}
	}

	@:noCompletion override private function __writeArray(value:Dynamic):Void
	{
		if (__startObject(0x09, value)) return;

		// Flash Player leaves a function out, which ends the elements that go
		// without an index
		var elements:Array<Dynamic> = value;
		var length = 0;
		while (length < elements.length && !Reflect.isFunction(elements[length]))
		{
			length++;
		}

		__writeUInt29(length << 1 | 1);
		for (i in length...elements.length)
		{
			if (Reflect.isFunction(elements[i])) continue;
			__writeText(Std.string(i));
			write(elements[i]);
		}
		output.writeByte(0x01);
		for (i in 0...length)
		{
			write(elements[i]);
		}
	}

	@:noCompletion override private function __writeBoolean(value:Bool):Void
	{
		output.writeByte(value ? 0x03 : 0x02);
	}

	@:noCompletion override private function __writeByteArray(value:ByteArrayData):Void
	{
		if (__startObject(0x0C, value)) return;
		__writeUInt29((value : ByteArray).length << 1 | 1);
		output.writeBytes(value);
	}

	@:noCompletion override private function __writeDate(value:Date):Void
	{
		if (__startObject(0x08, value)) return;
		output.writeByte(0x01);
		__writeDouble(value.getTime());
	}

	@:noCompletion override private function __writeDictionary(value:IMap<Dynamic, Dynamic>):Void
	{
		if (__startObject(0x11, value)) return;

		var isTolerant = __isTolerant;
		// What an ObjectMap held was always null on Neko, so nothing in one was an error there
		if (!(value is IntMap) && !(value is StringMap) #if !neko && !(value is ObjectMap) #end) __isTolerant = true;

		var keys:Array<Dynamic> = [for (key in value.keys()) key];
		__writeUInt29(keys.length << 1 | 1);
		output.writeBoolean(__hasWeakKeys(value));
		for (key in keys)
		{
			// a number or a Bool is the name of a property in ActionScript
			// 3.0, and Flash Player reads no other keys than strings and objects
			if ((key is Float) || (key is Bool))
			{
				__writeString((key is Float) ? AS3Number.toString(key) : Std.string(key));
			}
			else
			{
				write(key);
			}
			write(value.get(key));
		}

		__isTolerant = isTolerant;
	}

	@:noCompletion private static function __hasWeakKeys(value:IMap<Dynamic, Dynamic>):Bool
	{
		#if cpp
		return (value is haxe.ds.WeakMap) || Reflect.field(value, "weakMap") != null;
		#else
		return false;
		#end
	}

	@:noCompletion override private function __writeExternalizable(value:IExternalizable, alias:String):Void
	{
		// An object that writes itself can only be read by a class that is known, and Flash throws an error for one
		// without an alias. Here its class can be registered under its own name.
		if (alias == "")
		{
			if (__isTolerant)
			{
				__writeNull();
				return;
			}
			alias = Type.getClassName(Type.getClass(value));
		}
		if (__startObject(0x0A, value)) return;
		if (!__writeTraitsReference(alias))
		{
			output.writeByte(0x07);
			__writeText(alias);
		}

		var objectOutput = new ObjectOutput(this);
		var isTolerant = __isTolerant;
		__isTolerant = true;
		value.writeExternal(objectOutput);
		__isTolerant = isTolerant;
		// a program may keep it, and what it writes later would go anywhere
		objectOutput.__writer = null;
	}

	/**
		Writes a reference to traits that were written before, or remembers
		them and gives false.
	**/
	@:noCompletion private function __writeTraitsReference(traits:String):Bool
	{
		if (__traits.exists(traits))
		{
			__writeUInt29(__traits.get(traits) << 2 | 1);
			return true;
		}
		__traits.set(traits, __traitsCount++);
		return false;
	}

	@:noCompletion override private function __writeNamespace():Void
	{
		// Flash throws an error
		__writeNull();
	}

	@:noCompletion override private function __writeNull():Void
	{
		output.writeByte(0x01);
	}

	@:noCompletion override private function __writeNumber(value:Float):Void
	{
		// a whole number of up to 29 bits is an integer, but -0 is not
		if (value >= -268435456 && value <= 268435455 && Std.int(value) == value && (value != 0 || 1 / value > 0))
		{
			output.writeByte(0x04);
			__writeUInt29(Std.int(value));
		}
		else
		{
			output.writeByte(0x05);
			__writeDouble(value);
		}
	}

	@:noCompletion override private function __writeObject(value:Dynamic, alias:String, type:String, sealedNames:Array<String>, dynamicNames:Array<String>,
			isDynamic:Bool):Void
	{
		if (__startObject(0x0A, value)) return;

		if (!__writeTraitsReference(alias + "\n" + type + "\n" + isDynamic + "\n" + sealedNames.join("\n")))
		{
			__writeUInt29(sealedNames.length << 4 | (isDynamic ? 0x0B : 0x03));
			__writeText(alias);
			for (name in sealedNames)
			{
				__writeText(name);
			}
		}

		var isTolerant = __isTolerant;
		if (Type.getClass(value) != null) __isTolerant = true;

		for (name in sealedNames)
		{
			write(__getMember(value, name));
		}
		if (isDynamic)
		{
			__writeDynamicProperties(value, dynamicNames);
			output.writeByte(0x01);
		}

		__isTolerant = isTolerant;
	}

	@:noCompletion override private function __writeString(value:String):Void
	{
		output.writeByte(0x06);
		__writeText(value);
	}

	@:noCompletion override private function __writeUnknown():Void
	{
		if (__isTolerant)
		{
			__writeNull();
			return;
		}

		super.__writeUnknown();
	}

	@:noCompletion override private function __writeUndefined():Void
	{
		output.writeByte(0x00);
	}

	@:noCompletion override private function __writeVector(value:Dynamic, type:Class<Dynamic>):Void
	{
		var isInt = AMFWriter.__isNamed(type, "openfl._Vector.IntVector");
		var isFloat = AMFWriter.__isNamed(type, "openfl._Vector.FloatVector");
		if (__startObject(isInt ? 0x0D : isFloat ? 0x0F : 0x10, value)) return;

		var elements = AMFWriter.__getElements(value);
		__writeUInt29(elements.length << 1 | 1);
		output.writeBoolean(Reflect.getProperty(value, "fixed"));
		// the alias of the element class, which a Vector of OpenFL does not know
		if (!isInt && !isFloat) __writeText("");

		var isTolerant = __isTolerant;
		__isTolerant = true;

		for (element in elements)
		{
			if (isInt)
			{
				output.writeInt(element);
			}
			else if (isFloat)
			{
				__writeDouble(element);
			}
			else
			{
				write(element);
			}
		}

		__isTolerant = isTolerant;
	}

	@:noCompletion override private function __writeXML(value:Dynamic, markup:String):Void
	{
		if (__startObject(0x0B, value)) return;
		__writeUTF(markup);
	}

	@:noCompletion override private function __writeXMLDocument(value:Dynamic, markup:String):Void
	{
		if (__startObject(0x07, value)) return;
		__writeUTF(markup);
	}
}
#end

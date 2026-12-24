package openfl.utils._internal;

#if !flash
import haxe.io.Bytes;
import haxe.Constraints.IMap;
import openfl.utils.ByteArray;

/**
	Writes values as AMF0, the format of ActionScript 1.0 and 2.0. It has no
	kinds for what those lacked: a Vector, a Dictionary and a ByteArray are
	written as objects, as Flash Player does, and XML as an empty one.
**/
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMF0Writer extends AMFWriter
{
	public function new(output:ByteArrayData)
	{
		super(output);
	}

	override public function writeDynamicProperty(name:String, value:Dynamic):Void
	{
		__writeName(name);
		write(value);
	}

	/**
		Writes a reference to an object that was written before. A reference has
		16 bits, so an object after the first 65536 is written again.
	**/
	@:noCompletion private function __writeReference(value:Dynamic):Bool
	{
		var reference = __getReference(value);
		if (reference == -1 || reference > 0xFFFF) return false;
		output.writeByte(0x07);
		output.writeShort(reference);
		return true;
	}

	@:noCompletion private function __writeEnd():Void
	{
		output.writeShort(0);
		output.writeByte(0x09);
	}

	@:noCompletion private function __writeName(name:String):Void
	{
		var bytes = Bytes.ofString(name);
		output.writeShort(bytes.length);
		output.writeBytes(bytes);
	}

	@:noCompletion private function __writeLongText(value:Bytes):Void
	{
		output.writeInt(value.length);
		output.writeBytes(value);
	}

	/**
		Writes a value by its name, unless it is a function, which is no data.
	**/
	@:noCompletion private function __writeProperty(name:String, value:Dynamic):Void
	{
		if (!Reflect.isFunction(value)) writeDynamicProperty(name, value);
	}

	@:noCompletion override private function __writeArray(value:Dynamic):Void
	{
		if (__writeReference(value)) return;
		var elements:Array<Dynamic> = value;
		output.writeByte(0x08);
		output.writeInt(elements.length);
		if (openfl.net.ObjectEncoding.dynamicPropertyWriter != null)
		{
			// an array is an object with dynamic properties here
			__writeDynamicProperties(value, []);
		}
		else
		{
			for (i in 0...elements.length)
			{
				__writeProperty(Std.string(i), elements[i]);
			}
		}
		__writeEnd();
	}

	@:noCompletion override private function __writeBoolean(value:Bool):Void
	{
		output.writeByte(0x01);
		output.writeBoolean(value);
	}

	@:noCompletion override private function __writeByteArray(value:ByteArrayData):Void
	{
		if (__writeReference(value)) return;
		// the properties of a ByteArray, without its bytes
		var length = (value : ByteArray).length;
		output.writeByte(0x03);
		__writeProperty("position", value.position);
		__writeProperty("shareable", false);
		__writeProperty("length", length);
		__writeProperty("objectEncoding", (value.objectEncoding : Int));
		__writeProperty("endian", (value.endian : String));
		__writeEnd();
	}

	@:noCompletion override private function __writeDate(value:Date):Void
	{
		if (__writeReference(value)) return;
		output.writeByte(0x0B);
		__writeDouble(value.getTime());
		// the time zone, which changes nothing when it is read, and which Haxe 3 cannot tell
		output.writeShort(#if haxe4 Math.isNaN(value.getTime()) ? 0 : value.getTimezoneOffset() #else 0 #end);
	}

	@:noCompletion override private function __writeDictionary(value:IMap<Dynamic, Dynamic>):Void
	{
		if (__writeReference(value)) return;
		output.writeByte(0x03);
		if (openfl.net.ObjectEncoding.dynamicPropertyWriter != null)
		{
			__writeDynamicProperties(value, []);
		}
		else
		{
			for (key in value.keys())
			{
				__writeProperty(__getName(key), value.get(key));
			}
		}
		__writeEnd();
	}

	/**
		What `String(key)` gives in ActionScript 3.0 for a key of a Dictionary.
	**/
	@:noCompletion private static function __getName(key:Dynamic):String
	{
		if ((key is Float))
		{
			return AS3Number.toString(key);
		}
		if ((key is Class))
		{
			return "[class " + __getClassName(key) + "]";
		}
		var type = Type.getClass(key);
		if (type == null)
		{
			return Reflect.isObject(key) ? "[object Object]" : Std.string(key);
		}
		if ((key is Array))
		{
			var elements:Array<Dynamic> = key;
			return elements.join(",");
		}
		// in JavaScript every object has one, which says nothing of it
		if (Reflect.field(key, "toString") != Reflect.field({}, "toString"))
		{
			return Std.string(key);
		}
		return "[object " + __getClassName(type) + "]";
	}

	@:noCompletion private static function __getClassName(type:Class<Dynamic>):String
	{
		return Type.getClassName(type).split(".").pop();
	}

	@:noCompletion override private function __writeExternalizable(value:IExternalizable, alias:String):Void
	{
		if (alias == "")
		{
			output.writeByte(0x03);
			throw AMFWriter.__invalid();
		}
		// Flash Player calls writeExternal() for AMF3 only, and writes no members either
		__writeObject(value, alias, "", [], [], false);
	}

	@:noCompletion override private function __writeNamespace():Void
	{
		output.writeByte(0x0D);
	}

	@:noCompletion override private function __writeNull():Void
	{
		output.writeByte(0x05);
	}

	@:noCompletion override private function __writeNumber(value:Float):Void
	{
		output.writeByte(0x00);
		__writeDouble(value);
	}

	@:noCompletion override private function __writeObject(value:Dynamic, alias:String, type:String, sealedNames:Array<String>, dynamicNames:Array<String>,
			isDynamic:Bool):Void
	{
		if (__writeReference(value)) return;
		if (alias == "")
		{
			output.writeByte(0x03);
		}
		else
		{
			output.writeByte(0x10);
			__writeName(alias);
		}

		for (name in sealedNames)
		{
			writeDynamicProperty(name, Reflect.getProperty(value, name));
		}
		if (isDynamic) __writeDynamicProperties(value, dynamicNames);
		__writeEnd();
	}

	@:noCompletion override private function __writeString(value:String):Void
	{
		var bytes = Bytes.ofString(value);
		if (bytes.length > 0xFFFF)
		{
			output.writeByte(0x0C);
			__writeLongText(bytes);
		}
		else
		{
			output.writeByte(0x02);
			output.writeShort(bytes.length);
			output.writeBytes(bytes);
		}
	}

	@:noCompletion override private function __writeUndefined():Void
	{
		output.writeByte(0x06);
	}

	@:noCompletion override private function __writeVector(value:Dynamic, type:Class<Dynamic>):Void
	{
		if (__writeReference(value)) return;
		var elements = AMFWriter.__getElements(value);
		output.writeByte(0x03);
		__writeProperty("fixed", Reflect.getProperty(value, "fixed"));
		__writeProperty("length", elements.length);
		for (i in 0...elements.length)
		{
			__writeProperty(Std.string(i), elements[i]);
		}
		__writeEnd();
	}

	@:noCompletion override private function __writeXML(value:Dynamic, markup:String):Void
	{
		__writeObject(value, "", "", [], [], false);
	}

	@:noCompletion override private function __writeXMLDocument(value:Dynamic, markup:String):Void
	{
		if (__writeReference(value)) return;
		output.writeByte(0x0F);
		__writeLongText(Bytes.ofString(markup));
	}
}
#end

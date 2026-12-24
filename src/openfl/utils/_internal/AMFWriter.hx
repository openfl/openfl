package openfl.utils._internal;

#if !flash
import haxe.ds.ObjectMap;
import haxe.io.Bytes;
import haxe.Constraints.IMap;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.net.DynamicPropertyOutput;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Namespace;
import openfl.utils.Proxy;
import openfl.xml._internal.IE4XObject;

/**
	Writes values as Action Message Format (AMF). This class finds out what a
	value is, and `AMF0Writer` and `AMF3Writer` write it.

	What Flash Player writes for each kind of value was asked of AIR 32.
**/
@:access(openfl.Lib)
@:access(openfl.net.DynamicPropertyOutput)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMFWriter
{
	/**
		The bytes that are written to. A caller sets their `endian`, since a
		double is written in it.
	**/
	public var output(default, null):ByteArrayData;

	@:noCompletion private var __objectCount:Int;
	@:noCompletion private var __objects:ObjectMap<{}, Int>;

	@:noCompletion private function new(output:ByteArrayData)
	{
		this.output = output;
		__objectCount = 0;
		__objects = new ObjectMap();
	}

	/**
		Writes a value to a byte array, at its position. If the value cannot be
		written, what was written before stays, as in Flash Player.
	**/
	public static function writeTo(output:ByteArrayData, encoding:ObjectEncoding, value:Dynamic):Void
	{
		var writer:AMFWriter = encoding == AMF0 ? new AMF0Writer(output) : new AMF3Writer(output);
		var endian = output.endian;
		// AMF is big endian, whatever the byte array is
		output.endian = BIG_ENDIAN;
		try
		{
			writer.write(value);
		}
		catch (e:Dynamic)
		{
			output.endian = endian;
			throw e;
		}
		output.endian = endian;
	}

	/**
		The bytes of a value.
	**/
	public static function encode(encoding:ObjectEncoding, value:Dynamic):ByteArray
	{
		var output = new ByteArrayData();
		writeTo(output, encoding, value);
		return output;
	}

	public function write(value:Dynamic):Void
	{
		switch (Type.typeof(value))
		{
			case TNull:
				__writeNull();

			case TBool:
				__writeBoolean(value);

			case TInt, TFloat:
				__writeNumber(value);

			case TFunction:
				__writeUndefined();

			case TObject:
				if ((value is Class))
				{
					__writeClass(value);
				}
				else
				{
					// AMF has no kind for an Enum itself, and none of its fields is data
					__writeObject(value, "", "", [], (value is Enum) ? [] : Reflect.fields(value), true);
				}

			case TClass(type):
				if (type == String)
				{
					__writeString(value);
				}
				else
				{
					__writeInstance(value, type);
				}

			default:
				__writeUnknown();
		}
	}

	/**
		Writes one property that a program's `dynamicPropertyWriter` gives.
	**/
	public function writeDynamicProperty(name:String, value:Dynamic):Void {}

	/**
		Writes the dynamic properties of an object: those named, or those that
		the program's `dynamicPropertyWriter` gives.
	**/
	@:noCompletion private function __writeDynamicProperties(object:Dynamic, names:Array<String>):Void
	{
		var writer = ObjectEncoding.dynamicPropertyWriter;
		if (writer != null)
		{
			var propertyOutput = new DynamicPropertyOutput(this);
			writer.writeDynamicProperties(object, propertyOutput);
			propertyOutput.__writer = null;
			return;
		}

		if ((object is Proxy))
		{
			var proxy:Proxy = object;
			var index = proxy.nextNameIndex(0);
			while (index != 0)
			{
				__writeOwnProperty(proxy.nextName(index), proxy.nextValue(index));
				index = proxy.nextNameIndex(index);
			}
			return;
		}

		for (name in names)
		{
			__writeOwnProperty(name, Reflect.field(object, name));
		}
	}

	@:noCompletion private function __writeOwnProperty(name:String, value:Dynamic):Void
	{
		// a method is no data, so Flash Player leaves the property out
		if (!Reflect.isFunction(value) && __takesName(name)) writeDynamicProperty(name, value);
	}

	/**
		If a property of an object can have a name.
	**/
	@:noCompletion private function __takesName(name:String):Bool
	{
		return true;
	}

	/**
		Writes a value that AMF has no kind for, such as one of an Enum.
	**/
	@:noCompletion private function __writeUnknown():Void
	{
		throw __invalid();
	}

	@:noCompletion private function __writeInstance(value:Dynamic, type:Class<Dynamic>):Void
	{
		if (__isVector(value, type))
		{
			__writeVector(value, type);
		}
		else if ((value is Array))
		{
			__writeArray(value);
		}
		else if (type == Date)
		{
			__writeDate(value);
		}
		else if ((value is Bytes))
		{
			// a ByteArray stays the object that it is
			__writeByteArray(ByteArray.fromBytes(value));
		}
		else if ((value is IExternalizable))
		{
			__writeExternalizable(value, __getAlias(type));
		}
		else if ((value is IMap))
		{
			__writeDictionary(value);
		}
		else if (type == Xml)
		{
			var xml:Xml = value;
			__writeXML(value, xml.toString());
		}
		else if ((value is IE4XObject))
		{
			// neither class of E4X is named, which would compile it into every project
			if (__isNamed(type, "openfl.xml._internal.E4XNode"))
			{
				__writeXML(value, Reflect.callMethod(value, Reflect.field(value, "toXMLString"), []));
			}
			else
			{
				__writeObject(value, "", "XMLList", [], [], false);
			}
		}
		else if (__isNamed(type, "openfl.xml.XMLDocument"))
		{
			__writeXMLDocument(value, Std.string(value));
		}
		else if ((value is Namespace))
		{
			__writeNamespace();
		}
		else
		{
			var description = AMFClass.of(type);
			if (description == null)
			{
				__writeObject(value, "", "", [], Reflect.fields(value), true);
				return;
			}
			var dynamicNames = description.getDynamicNames(value);
			var isDynamic = dynamicNames.length > 0 || ((value is Proxy) && __listsProperties(value));
			__writeObject(value, __getAlias(type), description.name, description.getSealedNames(value), dynamicNames, isDynamic);
		}
	}

	/**
		If a Proxy lists its properties. One that does not has none to write, as
		one whose class is not dynamic in ActionScript 3.0.
	**/
	@:noCompletion private static function __listsProperties(proxy:Proxy):Bool
	{
		try
		{
			proxy.nextNameIndex(0);
		}
		catch (e:IllegalOperationError)
		{
			if (e.errorID == 2105) return false;
			throw e;
		}
		return true;
	}

	/**
		Writes a class as Flash Player does: an object with its static variables.
	**/
	@:noCompletion private function __writeClass(value:Class<Dynamic>):Void
	{
		var names = [
			for (name in Type.getClassFields(value))
				if (!StringTools.startsWith(name, "_") && !Reflect.isFunction(Reflect.field(value, name))) name
		];
		names.sort(Reflect.compare);
		__writeObject(value, "", "class " + Type.getClassName(value), names, [], true);
	}

	/**
		What the next object to be written is called in a reference to it: its
		number, or -1 if it is written for the first time.
	**/
	@:noCompletion private function __getReference(object:Dynamic):Int
	{
		if (__objects.exists(object)) return __objects.get(object);
		__objects.set(object, __objectCount++);
		return -1;
	}

	@:noCompletion private static function __getAlias(type:Class<Dynamic>):String
	{
		return openfl.Lib.__registeredClasses.exists(type) ? openfl.Lib.__registeredClasses.get(type) : "";
	}

	@:noCompletion private static function __invalid():ArgumentError
	{
		return new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
	}

	@:noCompletion private static function __isNamed(type:Class<Dynamic>, name:String):Bool
	{
		return Type.getClassName(type) == name;
	}

	@:noCompletion private static function __isVector(value:Dynamic, type:Class<Dynamic>):Bool
	{
		#if (openfljs && js)
		// a Vector is an Array there, with this property
		return type == Array && Reflect.hasField(value, "fixed");
		#else
		var name = Type.getClassName(type);
		#if js
		if (name == null) return false;
		#end
		return StringTools.startsWith(name, "openfl._Vector.");
		#end
	}

	/**
		The elements of a Vector, in an array.
	**/
	@:noCompletion private static function __getElements(vector:Dynamic):Array<Dynamic>
	{
		var length:Int = Reflect.getProperty(vector, "length");
		var get = Reflect.field(vector, "get");
		return [for (i in 0...length) Reflect.callMethod(vector, get, [i])];
	}

	/**
		Writes the first bytes of a double, which are the same for each NaN,
		where the targets of Haxe each have their own.
	**/
	@:noCompletion private function __writeDouble(value:Float):Void
	{
		if (Math.isNaN(value))
		{
			output.writeInt(output.endian == BIG_ENDIAN ? 0x7FFFFFFF : 0xE0000000);
			output.writeInt(output.endian == BIG_ENDIAN ? 0xE0000000 : 0x7FFFFFFF);
		}
		else
		{
			output.writeDouble(value);
		}
	}

	/**
		`value` is an Array, but not typed as one: hxcpp makes a new object of an
		array of another type, which no reference would know.
	**/
	@:noCompletion private function __writeArray(value:Dynamic):Void {}

	@:noCompletion private function __writeBoolean(value:Bool):Void {}

	@:noCompletion private function __writeByteArray(value:ByteArrayData):Void {}

	@:noCompletion private function __writeDate(value:Date):Void {}

	@:noCompletion private function __writeDictionary(value:IMap<Dynamic, Dynamic>):Void {}

	@:noCompletion private function __writeExternalizable(value:IExternalizable, alias:String):Void {}

	@:noCompletion private function __writeNamespace():Void {}

	@:noCompletion private function __writeNull():Void {}

	@:noCompletion private function __writeNumber(value:Float):Void {}

	/**
		Writes an object by its members. `type` tells objects of different
		classes apart that have no alias, and `isDynamic` is true when the object
		can have more members than the sealed ones.
	**/
	@:noCompletion private function __writeObject(value:Dynamic, alias:String, type:String, sealedNames:Array<String>, dynamicNames:Array<String>,
		isDynamic:Bool):Void {}

	@:noCompletion private function __writeString(value:String):Void {}

	@:noCompletion private function __writeUndefined():Void {}

	@:noCompletion private function __writeVector(value:Dynamic, type:Class<Dynamic>):Void {}

	@:noCompletion private function __writeXML(value:Dynamic, markup:String):Void {}

	@:noCompletion private function __writeXMLDocument(value:Dynamic, markup:String):Void {}
}
#end

package openfl.utils._internal;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.utils.ByteArray;
import openfl.Vector;

/**
	Reads values that were written as AMF3, the format of ActionScript 3.0.
**/
@:access(openfl.utils.ByteArrayData)
@:access(openfl.utils.ObjectInput)
@:access(openfl.Lib)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMF3Reader extends AMFReader
{
	@:noCompletion private var __strings:Array<String>;
	@:noCompletion private var __traits:Array<AMF3Traits>;

	public function new(input:ByteArrayData)
	{
		super(input);
		__strings = [];
		__traits = [];
	}

	override public function read():Dynamic
	{
		var marker = input.readUnsignedByte();
		switch (marker)
		{
			case 0x00, 0x01:
				return null;

			case 0x02:
				return false;

			case 0x03:
				return true;

			case 0x04:
				// the highest of its 29 bits is the sign
				return __readUInt29() << 3 >> 3;

			case 0x05:
				return AMFReader.__toNumber(input.readDouble());

			case 0x06:
				return __readText();

			default:
				if (marker > 0x11) throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}

		// every other value is an object, or a reference to one that was read
		var header = __readUInt29();
		if (header & 1 == 0) return __getObject(header >> 1);

		return switch (marker)
		{
			case 0x07: __addObject(AMFReader.__toXMLDocument(input.readUTFBytes(header >> 1)));
			case 0x08: __addObject(Date.fromTime(input.readDouble()));
			case 0x09: __readArray(header >> 1);
			case 0x0A: __readObject(header >> 1);
			case 0x0B: __addObject(AMFReader.__toXML(input.readUTFBytes(header >> 1)));
			case 0x0C: __readByteArray(header >> 1);
			case 0x0D, 0x0E: __readIntVector(header >> 1);
			case 0x0F: __readFloatVector(header >> 1);
			case 0x10: __readObjectVector(header >> 1);
			default: __readDictionary(header >> 1);
		}
	}

	@:noCompletion override private function __readName():String
	{
		var name = __readText();
		return name != null ? name : "null";
	}

	@:noCompletion private function __addObject(object:Dynamic):Dynamic
	{
		__objects.push(object);
		return object;
	}

	@:noCompletion private function __readUInt29():Int
	{
		var value = 0;
		for (i in 0...3)
		{
			var byte = input.readUnsignedByte();
			if (byte < 0x80) return value << 7 | byte;
			value = value << 7 | (byte & 0x7F);
		}
		return value << 8 | input.readUnsignedByte();
	}

	@:noCompletion private function __readText():String
	{
		var header = __readUInt29();
		// Flash throws an error for a reference to a string that there is not, and here it is null
		if (header & 1 == 0) return header >> 1 < __strings.length ? __strings[header >> 1] : null;
		if (header == 1) return "";
		// A string has its zero bytes too, which the text of readUTFBytes() ends at in Flash
		var text = input.__readText(header >> 1);
		__strings.push(text);
		return text;
	}

	// After a reference to a string that there is not, no name of another element follows
	@:noCompletion private function __readArrayName():String
	{
		var name = __readText();
		return name != null ? name : "";
	}

	@:noCompletion private function __readArray(length:Int):Dynamic
	{
		var name = __readArrayName();

		// an array of names only can be an object in Haxe, but no Array
		if (length == 0 && name != "" && AMFDictionary.parseIndex(name) == null)
		{
			var object = __addObject({});
			while (name != "")
			{
				Reflect.setField(object, name, read());
				name = __readArrayName();
			}
			return object;
		}

		var array:Array<Dynamic> = [];
		__addObject(array);
		__checkAvailable(length);
		// what comes first here are the elements after those that go without an
		// index, so they get their place now
		AMFReader.__fill(array, length);
		while (name != "")
		{
			AMFReader.__setElement(array, name, read());
			name = __readArrayName();
		}
		for (i in 0...length)
		{
			array[i] = read();
		}
		return array;
	}

	@:noCompletion private function __readByteArray(length:Int):Dynamic
	{
		__checkAvailable(length);
		var bytes = new ByteArray();
		bytes.endian = BIG_ENDIAN;
		// a length of 0 would read all there is
		if (length > 0) input.readBytes(bytes, 0, length);
		return __addObject(bytes);
	}

	@:noCompletion private function __readDictionary(length:Int):Dynamic
	{
		var weakKeys = input.readBoolean();
		__checkAvailable(length);

		var entries = new AMFDictionary(weakKeys);
		var reference = __objects.length;
		__addObject(entries);
		for (i in 0...length)
		{
			// Flash writes strings and objects as keys only, and throws an error for others
			var key:Dynamic = read();
			if (key == null) key = "null";
			// the value may refer to the dictionary, whose kind its keys tell
			entries.set(key, null);
			entries.set(key, read());
		}

		return __objects[reference] = entries.toMap();
	}

	@:noCompletion override private function __getObject(reference:Int):Dynamic
	{
		// Flash throws an error for a reference to an object that there is not, and here it is null
		var object:Dynamic = reference < __objects.length ? __objects[reference] : null;
		return (object is AMFDictionary) ? (object : AMFDictionary).toMap() : object;
	}

	@:noCompletion private function __readIntVector(length:Int):Dynamic
	{
		var fixed = input.readBoolean();
		__checkAvailable(length * 4.0);
		var vector = new Vector<Int>(length, fixed);
		__addObject(vector);
		for (i in 0...length)
		{
			vector[i] = input.readInt();
		}
		return vector;
	}

	@:noCompletion private function __readFloatVector(length:Int):Dynamic
	{
		var fixed = input.readBoolean();
		__checkAvailable(length * 8.0);
		var vector = new Vector<Float>(length, fixed);
		__addObject(vector);
		for (i in 0...length)
		{
			vector[i] = input.readDouble();
		}
		return vector;
	}

	@:noCompletion private function __readObjectVector(length:Int):Dynamic
	{
		var fixed = input.readBoolean();
		// the alias of the element class. A Vector of OpenFL does not know its own, and takes any value, where Flash
		// throws an error for one of another class.
		__readText();
		__checkAvailable(length);

		var vector = new Vector<{}>(length, fixed);
		var reference = __objects.length;
		__addObject(vector);
		var bools = 0;
		for (i in 0...length)
		{
			var value:Dynamic = read();
			if ((value is Bool)) bools++;
			vector[i] = value;
		}

		if (length == 0 || bools < length) return vector;

		// a Vector of Bools has a class of its own in OpenFL, but no kind in AMF
		var boolVector = new Vector<Bool>(length, fixed);
		for (i in 0...length)
		{
			boolVector[i] = cast vector[i];
		}
		__objects[reference] = boolVector;
		return boolVector;
	}

	/**
		Reads an object, whose header is a reference to traits that were read
		before, or the traits themselves.
	**/
	@:noCompletion private function __readObject(header:Int):Dynamic
	{
		var traits:AMF3Traits;
		if (header & 1 == 0)
		{
			traits = AMFReader.__getReferenced(__traits, header >> 1);
		}
		else
		{
			var alias = __readText();
			traits = {
				alias: alias != null ? alias : "",
				isDynamic: header & 4 != 0,
				isExternalizable: header & 2 != 0,
				names: []
			};
			// an object that reads itself has no names, whatever the number says
			for (i in 0...(traits.isExternalizable ? 0 : header >> 3))
			{
				traits.names.push(__readName());
			}
			__traits.push(traits);
		}

		var object:Dynamic = AMFReader.__createInstance(traits.alias);
		if (traits.isExternalizable)
		{
			if (!(object is IExternalizable))
			{
				// Flash throws the error for a class that is known too
				if (object != null || traits.alias == "") return __addObject(null);

				throw new ArgumentError("Error #2173: Unable to read object in stream.  The class " + traits.alias
					+ " does not implement flash.utils.IExternalizable but is aliased to an externalizable class.", 2173);
			}
			__addObject(object);
			var objectInput = new ObjectInput(this);
			(object : IExternalizable).readExternal(objectInput);
			// a program may keep it, and would read from anywhere later
			objectInput.__isClosed = true;
			return object;
		}

		if (object == null) object = {};
		__addObject(object);
		for (name in traits.names)
		{
			AMFReader.__setMember(object, name, read());
		}
		if (traits.isDynamic)
		{
			var name = __readName();
			while (name != "")
			{
				AMFReader.__setMember(object, name, read());
				name = __readName();
			}
		}
		return object;
	}
}

@:noCompletion private typedef AMF3Traits =
{
	alias:String,
	isDynamic:Bool,
	isExternalizable:Bool,
	names:Array<String>
}
#end

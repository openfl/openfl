package openfl.utils._internal;

#if !flash
import openfl.errors.StackOverflowError;
import openfl.utils.ByteArray;

/**
	Reads values that were written as AMF0, the format of ActionScript 1.0 and
	2.0.
**/
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMF0Reader extends AMFReader
{
	/**
		How many values may lie in each other. More would end the program on
		targets whose stack has a fixed size, where nothing can catch it.
	**/
	@:noCompletion private static inline var MAX_DEPTH:Int = 1500;

	@:noCompletion private var __depth:Int = 0;

	/**
		How many elements that are not in the data its arrays may still get.
	**/
	@:noCompletion private var __holesLeft:Int;

	/**
		Arrays have a length and names for their elements, so a few bytes can
		ask for a million elements. `maxHoles` is how many all arrays together
		get that are not in the data.
	**/
	public function new(input:ByteArrayData, maxHoles:Int = AMFReader.MAX_INDEX)
	{
		super(input);
		__holesLeft = maxHoles;
	}

	override public function read():Dynamic
	{
		return __readValue(input.readUnsignedByte());
	}

	@:noCompletion override private function __readName():String
	{
		return input.readUTF();
	}

	@:noCompletion private function __readValue(marker:Int):Dynamic
	{
		switch (marker)
		{
			case 0x00:
				return AMFReader.__toNumber(input.readDouble());

			case 0x01:
				return input.readBoolean();

			case 0x02:
				return input.readUTF();

			case 0x03:
				return __readMembers({});

			case 0x07:
				return __getObject(input.readUnsignedShort());

			case 0x08:
				return __readArray();

			case 0x0A:
				return __readStrictArray();

			case 0x0B:
				var date = Date.fromTime(input.readDouble());
				// the time zone it was written in, which changes nothing
				input.readShort();
				__objects.push(date);
				return date;

			case 0x0C:
				return __readLongText();

			case 0x0F:
				var document = AMFReader.__toXMLDocument(__readLongText());
				__objects.push(document);
				return document;

			case 0x10:
				var instance:Dynamic = AMFReader.__createInstance(input.readUTF());
				return __readMembers(instance != null ? instance : {});

			default:
				// null, undefined, and what Flash Player reads as undefined
				return null;
		}
	}

	/**
		Called before the values in another value are read. `__depth` goes down
		after them, but not after an error, which ends the reading.
	**/
	@:noCompletion private function __enter():Void
	{
		if (++__depth > MAX_DEPTH) throw new StackOverflowError("Error #1023: Stack overflow occurred.", 1023);
	}

	@:noCompletion private function __readLongText():String
	{
		return input.readUTFBytes(input.readInt());
	}

	/**
		Reads the names and values of an object that is in the table of objects.
		The marker 9 ends them, after an empty name.
	**/
	@:noCompletion private function __readMembers(object:Dynamic):Dynamic
	{
		__objects.push(object);
		__readProperties(AMFReader.__setMember.bind(object));
		return object;
	}

	@:noCompletion private function __readProperties(set:String->Dynamic->Void):Void
	{
		__enter();
		while (true)
		{
			var name = input.readUTF();
			var marker = input.readUnsignedByte();
			if (marker == 0x09) break;
			set(name, __readValue(marker));
		}
		__depth--;
	}

	@:noCompletion private function __readArray():Dynamic
	{
		var length = input.readInt();

		// an array of names, such as the metadata of a video, can be an object
		// in Haxe, but no Array
		var position = input.position;
		var name = input.readUTF();
		input.position = position;
		if (name != "" && AMFDictionary.parseIndex(name) == null) return __readMembers({});

		var array:Array<Dynamic> = [];
		__objects.push(array);
		__readProperties(function(name, value)
		{
			var index = AMFDictionary.parseIndex(name);
			if (index != null && __takeHoles(index - array.length)) AMFReader.__setElement(array, name, value);
		});
		if (__takeHoles(length - array.length)) AMFReader.__fill(array, length);
		return array;
	}

	/**
		Whether an array may get as many elements that are not in the data.
	**/
	@:noCompletion private function __takeHoles(count:Int):Bool
	{
		if (count <= 0) return true;
		if (count > __holesLeft) return false;
		__holesLeft -= count;
		return true;
	}

	@:noCompletion private function __readStrictArray():Dynamic
	{
		var length = input.readInt();
		var array:Array<Dynamic> = [];
		__objects.push(array);
		// a length above 2147483647
		if (length < 0) return array;
		__checkAvailable(length);
		__enter();
		for (i in 0...length)
		{
			array.push(read());
		}
		__depth--;
		return array;
	}
}
#end

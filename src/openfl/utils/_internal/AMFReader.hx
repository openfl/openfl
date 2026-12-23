package openfl.utils._internal;

#if !flash
import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;

/**
	Reads values that were written as Action Message Format (AMF). It holds
	what `AMF0Reader` and `AMF3Reader` share.
**/
@:access(openfl.Lib)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMFReader
{
	/**
		How far on an element of an array may be when nothing was read of the
		elements before it. Each of those takes memory on most targets, and a
		few bytes could ask for all there is.
	**/
	@:noCompletion private static inline var MAX_INDEX:Int = 0xFFFFF;

	/**
		The bytes that are read. Doubles are read in their `endian`.
	**/
	public var input(default, null):ByteArrayData;

	@:noCompletion private var __objects:Array<Dynamic>;

	@:noCompletion private function new(input:ByteArrayData)
	{
		this.input = input;
		__objects = [];
	}

	/**
		Reads a value from a byte array, at its position.
	**/
	public static function readFrom(input:ByteArrayData, encoding:ObjectEncoding):Dynamic
	{
		var reader:AMFReader = encoding == AMF0 ? new AMF0Reader(input) : new AMF3Reader(input);
		var endian = input.endian;
		// AMF is big endian, whatever the byte array is
		input.endian = BIG_ENDIAN;
		var value:Dynamic = null;
		try
		{
			value = reader.read();
		}
		catch (e:Dynamic)
		{
			input.endian = endian;
			throw e;
		}
		input.endian = endian;
		return value;
	}

	public function read():Dynamic
	{
		return null;
	}

	/**
		Reads the name of a member, which has no marker.
	**/
	@:noCompletion private function __readName():String
	{
		return null;
	}

	/**
		Throws an error if there are not as many bytes, before memory is taken
		for what they would hold. A count above 2147483647 is negative here.
	**/
	@:noCompletion private function __checkAvailable(count:Float):Void
	{
		if (count < 0 || count > (input.bytesAvailable : Int)) throw new EOFError("Error #2030: End of file was encountered.", 2030);
	}

	/**
		An object of the class that an alias was registered for, or null.
	**/
	@:noCompletion private static function __createInstance(alias:String):Dynamic
	{
		var type = openfl.Lib.__registeredClassAliases.get(alias);
		return type != null ? Type.createInstance(type, []) : null;
	}

	@:noCompletion private function __getObject(reference:Int):Dynamic
	{
		return __getReferenced(__objects, reference);
	}

	@:noCompletion private static function __getReferenced<T>(table:Array<T>, reference:Int):T
	{
		if (reference >= table.length) throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		return table[reference];
	}

	/**
		Sets what an array holds under a name. An array of Haxe has elements
		only, so other names are left out.
	**/
	@:noCompletion private static function __setElement(array:Array<Dynamic>, name:String, value:Dynamic):Void
	{
		var index = AMFDictionary.parseIndex(name);
		if (index == null || index < 0 || index > MAX_INDEX) return;
		__fill(array, index);
		array[index] = value;
	}

	/**
		Gives an array elements up to a length.
	**/
	@:noCompletion private static function __fill(array:Array<Dynamic>, length:Int):Void
	{
		while (array.length < length)
		{
			array.push(null);
		}
	}

	@:noCompletion private static function __setMember(object:Dynamic, name:String, value:Dynamic):Void
	{
		var type = Type.getClass(object);
		if (type == null)
		{
			Reflect.setField(object, name, value);
		}
		else
		{
			AMFClass.of(type).setMember(object, name, value);
		}
	}

	/**
		A number as ActionScript 3.0 has it: a whole one is an Int.
	**/
	@:noCompletion private static function __toNumber(value:Float):Dynamic
	{
		if (value >= -2147483648.0 && value <= 2147483647.0)
		{
			var int = Std.int(value);
			if (int == value && (int != 0 || 1 / value > 0)) return int;
		}
		return value;
	}

	/**
		An `openfl.xml.XML`, or an Xml of Haxe's in a project that does not use
		that class: naming it here would compile it into every project.
	**/
	@:noCompletion private static function __toXML(markup:String):Dynamic
	{
		var type = Type.resolveClass("openfl.xml._internal.E4XNode");
		if (type == null) return __toHaxeXml(markup, TypeError);
		return Reflect.callMethod(type, Reflect.field(type, "create"), [markup]);
	}

	/**
		An `openfl.xml.XMLDocument`, or an Xml of Haxe's in a project that does
		not use that class.
	**/
	@:noCompletion private static function __toXMLDocument(markup:String):Dynamic
	{
		var type = Type.resolveClass("openfl.xml.XMLDocument");
		if (type == null) return __toHaxeXml(markup, Error);
		return Type.createInstance(type, [markup]);
	}

	// Haxe's parser has errors of its own, which a program that expects Flash Player's does not catch
	@:noCompletion private static function __toHaxeXml(markup:String, errorType:Class<Error>):Xml
	{
		try
		{
			return Xml.parse(markup);
		}
		catch (e:Dynamic)
		{
			throw Type.createInstance(errorType, ["Error #1090: XML parser failure: element is malformed.", 1090]);
		}
	}
}
#end

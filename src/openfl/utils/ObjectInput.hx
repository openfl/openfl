package openfl.utils;

#if !flash
import openfl.errors.TypeError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils._internal.AMF3Reader;

/**
	The ObjectInput class is what `IExternalizable.readExternal()` is given to
	read an object with. Its methods are those of `IDataInput`.

	What `readObject()` reads here shares the references of the whole value
	that the object is a part of. Therefore it is always read as AMF3, whatever
	`objectEncoding` is set to.

	A program does not create one. Once `readExternal()` has returned, it reads
	from a copy of the bytes that follow the object, where Flash throws an
	error.
**/
@:access(openfl.utils._internal.AMF3Reader)
@:noCompletion
class ObjectInput implements IDataInput
{
	/**
		The number of bytes from here to the end of the data, which holds more
		than this object when the object is a part of something else.
	**/
	public var bytesAvailable(get, never):UInt;

	/**
		The byte order for the data. It is `Endian.BIG_ENDIAN` at first. As in
		Flash Player, a change stays for the rest of the value that the object
		is a part of, and changes the numbers that AMF reads as well.
	**/
	public var endian(get, set):Endian;

	/**
		The object encoding, which is `ObjectEncoding.AMF3`. Setting it changes
		nothing.
	**/
	public var objectEncoding:ObjectEncoding;

	@:noCompletion private var __isClosed:Bool = false;
	@:noCompletion private var __reader:AMF3Reader;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(ObjectInput.prototype, {
			"bytesAvailable": {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_bytesAvailable (); }")},
			"endian": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_endian (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_endian (v); }")
			}
		});
	}
	#end

	@:allow(openfl.utils._internal.AMF3Reader)
	@:noCompletion private function new(reader:AMF3Reader)
	{
		__reader = reader;
		objectEncoding = AMF3;
	}

	/**
		Reads a byte: true unless it is 0.

		@throws EOFError There is not enough data.
	**/
	public function readBoolean():Bool
	{
		return __getInput().readBoolean();
	}

	/**
		Reads a byte.

		@return An integer from -128 to 127.
		@throws EOFError There is not enough data.
	**/
	public function readByte():Int
	{
		return __getInput().readByte();
	}

	/**
		Reads bytes into a byte array.

		@param bytes  The byte array.
		@param offset Where in the byte array the first of them goes.
		@param length How many bytes to read. With 0, all that there are.
		@throws EOFError There is not enough data.
	**/
	public function readBytes(bytes:ByteArray, offset:UInt = 0, length:Int = 0):Void
	{
		var input = __getInput();
		if (bytes == null) throw new TypeError("Error #2007: Parameter bytes must be non-null.", 2007);
		input.readBytes(bytes, offset, length);
	}

	/**
		Reads a floating-point number of 64 bits.

		@throws EOFError There is not enough data.
	**/
	public function readDouble():Float
	{
		return __getInput().readDouble();
	}

	/**
		Reads a floating-point number of 32 bits.

		@throws EOFError There is not enough data.
	**/
	public function readFloat():Float
	{
		return __getInput().readFloat();
	}

	/**
		Reads a signed integer of 32 bits.

		@throws EOFError There is not enough data.
	**/
	public function readInt():Int
	{
		return __getInput().readInt();
	}

	/**
		Reads a string in a character set.

		@param length  How many bytes it takes.
		@param charSet The name of the character set, such as `"utf-8"`.
		@throws EOFError There is not enough data.
	**/
	public function readMultiByte(length:UInt, charSet:String):String
	{
		return __getInput().readMultiByte(length, charSet);
	}

	/**
		Reads a value that was written as AMF3.

		@throws EOFError There is not enough data.
	**/
	public function readObject():Dynamic
	{
		__getInput();
		return __reader.read();
	}

	/**
		Reads a signed integer of 16 bits.

		@throws EOFError There is not enough data.
	**/
	public function readShort():Int
	{
		return __getInput().readShort();
	}

	/**
		Reads a byte.

		@return An integer from 0 to 255.
		@throws EOFError There is not enough data.
	**/
	public function readUnsignedByte():Int
	{
		return __getInput().readUnsignedByte();
	}

	/**
		Reads an unsigned integer of 32 bits.

		@throws EOFError There is not enough data.
	**/
	public function readUnsignedInt():Int
	{
		return __getInput().readUnsignedInt();
	}

	/**
		Reads an unsigned integer of 16 bits.

		@throws EOFError There is not enough data.
	**/
	public function readUnsignedShort():Int
	{
		return __getInput().readUnsignedShort();
	}

	/**
		Reads a string in UTF-8 after its length in bytes, in 16 bits.

		@throws EOFError There is not enough data.
	**/
	public function readUTF():String
	{
		return __getInput().readUTF();
	}

	/**
		Reads a string in UTF-8.

		@param length How many bytes it takes.
		@throws EOFError There is not enough data.
	**/
	public function readUTFBytes(length:Int):String
	{
		return __getInput().readUTFBytes(length);
	}

	@:noCompletion private function __getInput():ByteArrayData
	{
		if (__isClosed)
		{
			// Flash throws an error. What is read from the copy is still there for the reader.
			__isClosed = false;

			var rest = new ByteArray();
			rest.writeBytes(__reader.input, __reader.input.position);
			rest.position = 0;
			rest.endian = BIG_ENDIAN;
			__reader = new AMF3Reader(rest);
		}

		return __reader.input;
	}

	// Get & Set Methods

	@:noCompletion private function get_bytesAvailable():UInt
	{
		return __getInput().bytesAvailable;
	}

	@:noCompletion private function get_endian():Endian
	{
		return __getInput().endian;
	}

	@:noCompletion private function set_endian(value:Endian):Endian
	{
		// Flash throws an error for null
		if (value != null) __getInput().endian = value;
		return value;
	}
}
#else
@:noCompletion typedef ObjectInput = flash.utils.ObjectInput;
#end

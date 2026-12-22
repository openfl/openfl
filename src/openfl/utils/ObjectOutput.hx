package openfl.utils;

#if !flash
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils._internal.AMF3Writer;

/**
	The ObjectOutput class is what `IExternalizable.writeExternal()` is given
	to write an object with. Its methods are those of `IDataOutput`.

	What `writeObject()` writes here shares the references of the whole value
	that the object is a part of: a string or an object that was written before
	is written as a reference. Therefore it is always AMF3, whatever
	`objectEncoding` is set to.

	An ObjectOutput object can be used only until `writeExternal()` returns.
	A program does not create one.
**/
@:access(openfl.utils._internal.AMF3Writer)
@:noCompletion
class ObjectOutput implements IDataOutput
{
	/**
		The byte order for the data. It is `Endian.BIG_ENDIAN` at first. As in
		Flash Player, a change stays for the rest of the value that the object
		is a part of, and changes the numbers that AMF writes as well.
	**/
	public var endian(get, set):Endian;

	/**
		The object encoding, which is `ObjectEncoding.AMF3`. Setting it changes
		nothing.
	**/
	public var objectEncoding:ObjectEncoding;

	@:noCompletion private var __writer:AMF3Writer;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperty(ObjectOutput.prototype, "endian", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_endian (); }"),
			set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_endian (v); }")
		});
	}
	#end

	@:allow(openfl.utils._internal.AMF3Writer)
	@:noCompletion private function new(writer:AMF3Writer)
	{
		__writer = writer;
		objectEncoding = AMF3;
	}

	/**
		Writes a Boolean value: a byte that is 1 for true and 0 for false.

		@param value A Boolean value.
	**/
	public function writeBoolean(value:Bool):Void
	{
		__getOutput().writeBoolean(value);
	}

	/**
		Writes a byte: the low 8 bits of a number.

		@param value An integer.
	**/
	public function writeByte(value:Int):Void
	{
		__getOutput().writeByte(value);
	}

	/**
		Writes a sequence of bytes from a byte array.

		@param bytes  The byte array.
		@param offset Where in the byte array the sequence starts.
		@param length How many bytes it has. With 0, it goes on to the end of
					  the byte array.
		@throws RangeError The byte array does not have that sequence.
	**/
	public function writeBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		var output = __getOutput();
		if (bytes == null) throw new TypeError("Error #2007: Parameter bytes must be non-null.", 2007);

		var available = (bytes.length : Int) - offset;
		if (offset < 0 || length < 0 || length > available || available < 0)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		if (length == 0) length = available;
		if (length > 0) output.writeBytes(bytes, offset, length);
	}

	/**
		Writes a floating-point number of 64 bits.

		@param value A number.
	**/
	public function writeDouble(value:Float):Void
	{
		__getOutput().writeDouble(value);
	}

	/**
		Writes a floating-point number of 32 bits.

		@param value A number.
	**/
	public function writeFloat(value:Float):Void
	{
		__getOutput().writeFloat(value);
	}

	/**
		Writes a signed integer of 32 bits.

		@param value An integer.
	**/
	public function writeInt(value:Int):Void
	{
		__getOutput().writeInt(value);
	}

	/**
		Writes a string in a character set, without its length.

		@param value   The string.
		@param charSet The name of the character set, such as `"utf-8"`.
	**/
	public function writeMultiByte(value:String, charSet:String):Void
	{
		var output = __getOutput();
		__checkText(value);
		output.writeMultiByte(value, charSet);
	}

	/**
		Writes a value as AMF3.

		@param object The value.
	**/
	public function writeObject(object:Dynamic):Void
	{
		__getOutput();
		__writer.write(object);
	}

	/**
		Writes the low 16 bits of a number.

		@param value An integer.
	**/
	public function writeShort(value:Int):Void
	{
		__getOutput().writeShort(value);
	}

	/**
		Writes an unsigned integer of 32 bits.

		@param value An integer.
	**/
	public function writeUnsignedInt(value:Int):Void
	{
		__getOutput().writeUnsignedInt(value);
	}

	/**
		Writes the length in bytes of a string, in 16 bits, and the string in
		UTF-8.

		@param value The string.
		@throws RangeError The string takes more than 65535 bytes.
	**/
	public function writeUTF(value:String):Void
	{
		var output = __getOutput();
		__checkText(value);
		if (haxe.io.Bytes.ofString(value).length > 0xFFFF)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		output.writeUTF(value);
	}

	/**
		Writes a string in UTF-8, without its length.

		@param value The string.
	**/
	public function writeUTFBytes(value:String):Void
	{
		var output = __getOutput();
		__checkText(value);
		output.writeUTFBytes(value);
	}

	@:noCompletion private static function __checkText(value:String):Void
	{
		if (value == null) throw new TypeError("Error #2007: Parameter value must be non-null.", 2007);
	}

	@:noCompletion private function __getOutput():ByteArrayData
	{
		// as in Flash Player, after writeExternal() has returned
		if (__writer == null) throw new TypeError("Error #2007: Parameter output must be non-null.", 2007);
		return __writer.output;
	}

	// Get & Set Methods

	@:noCompletion private function get_endian():Endian
	{
		return __getOutput().endian;
	}

	@:noCompletion private function set_endian(value:Endian):Endian
	{
		var output = __getOutput();
		if (value == null) throw new TypeError("Error #2007: Parameter endian must be non-null.", 2007);
		return output.endian = value;
	}
}
#else
@:noCompletion typedef ObjectOutput = flash.utils.ObjectOutput;
#end

package openfl.utils;

#if !flash
import openfl.errors.RangeError;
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

	A program does not create one. Once `writeExternal()` has returned, what is
	written to it goes nowhere, where Flash throws an error.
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

		@param bytes  The byte array. Nothing is written of `null`, for which
					  Flash throws an error.
		@param offset Where in the byte array the sequence starts.
		@param length How many bytes it has. With 0, it goes on to the end of
					  the byte array.
		@throws RangeError The byte array does not have that sequence.
	**/
	public function writeBytes(bytes:ByteArray, offset:Int = 0, length:Int = 0):Void
	{
		var output = __getOutput();
		if (bytes == null || bytes.length == 0) return;

		var available = (bytes.length : Int) - offset;
		// On Neko a byte array also gives the bytes that it has room for after its end
		var isOutside = #if neko length == 0 && available < 0 #else length > available || available < 0 #end;
		if (offset < 0 || length < 0 || isOutside)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		output.writeBytes(bytes, offset, length);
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
		__getOutput().writeMultiByte(value, charSet);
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

		@param value The string. `null`, for which Flash throws an error, is an
					 empty one.
		@throws RangeError The string takes more than 65535 bytes.
	**/
	public function writeUTF(value:String):Void
	{
		var output = __getOutput();
		if (value == null) value = "";
		if (haxe.io.Bytes.ofString(value).length > 0xFFFF)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
		output.writeUTF(value);
	}

	/**
		Writes a string in UTF-8, without its length.

		@param value The string. `null`, for which Flash throws an error, is an
					 empty one.
	**/
	public function writeUTFBytes(value:String):Void
	{
		__getOutput().writeUTFBytes(value != null ? value : "");
	}

	@:noCompletion private function __getOutput():ByteArrayData
	{
		if (__writer == null)
		{
			// writeExternal() has returned, and Flash throws an error
			__writer = new AMF3Writer(new ByteArray());
			__writer.output.endian = BIG_ENDIAN;
		}

		return __writer.output;
	}

	// Get & Set Methods

	@:noCompletion private function get_endian():Endian
	{
		return __getOutput().endian;
	}

	@:noCompletion private function set_endian(value:Endian):Endian
	{
		// Flash throws an error for null, and here it is big endian
		return __getOutput().endian = value;
	}
}
#else
@:noCompletion typedef ObjectOutput = flash.utils.ObjectOutput;
#end

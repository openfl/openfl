package openfl.utils._internal;

#if !flash
import openfl.errors.EOFError;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;

/**
	Writes and reads the file of a shared object as Flash Player does: a header
	with the name of the object, and the members of its `data` as AMF, which
	share their references. Each is followed by a byte that is 0.
**/
@:access(openfl.utils._internal.AMFReader)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class AMFSharedObject
{
	/**
		The bytes of a shared object, or null if it has no data to be written.
	**/
	public static function encode(name:String, encoding:ObjectEncoding, data:Dynamic):ByteArray
	{
		var fields = [
			for (field in Reflect.fields(data))
				if (!Reflect.isFunction(Reflect.field(data, field))) field
		];
		if (fields.length == 0) return null;

		var output = new ByteArray();
		output.endian = BIG_ENDIAN;
		output.writeShort(0x00BF);
		// the length of what follows, once that is known
		output.writeInt(0);
		output.writeUTFBytes("TCSO");
		output.writeShort(4);
		output.writeInt(0);
		output.writeUTF(name);
		output.writeInt(encoding);

		var writer:AMFWriter = encoding == AMF0 ? new AMF0Writer(output) : new AMF3Writer(output);
		for (field in fields)
		{
			writer.writeDynamicProperty(field, Reflect.field(data, field));
			output.writeByte(0);
		}

		output.position = 2;
		output.writeInt((output.length : Int) - 6);
		output.position = 0;
		return output;
	}

	/**
		The data in the bytes of a shared object, or null if they are not one
		of that name.
	**/
	public static function decode(name:String, input:ByteArray):Dynamic
	{
		input.endian = BIG_ENDIAN;
		input.position = 0;
		var encoding:Int;
		try
		{
			if (input.readShort() != 0x00BF
				|| input.readInt() != (input.bytesAvailable : Int)
				|| input.readUTFBytes(4) != "TCSO"
				|| input.readShort() != 4
				|| input.readInt() != 0
				|| input.readUTF() != name) return null;
			encoding = input.readInt() & 0xFF;
		}
		catch (e:EOFError)
		{
			return null;
		}

		var reader:AMFReader = encoding == 3 ? new AMF3Reader(input) : new AMF0Reader(input);
		var data:Dynamic = {};
		while (input.bytesAvailable > 0)
		{
			var field = reader.__readName();
			Reflect.setField(data, field, reader.read());
			input.readByte();
		}
		return data;
	}
}
#end

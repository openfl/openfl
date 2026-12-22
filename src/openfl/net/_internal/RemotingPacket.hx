package openfl.net._internal;

#if !flash
import openfl.net.ObjectEncoding;
import openfl.utils._internal.AMF0Reader;
import openfl.utils._internal.AMF0Writer;
import openfl.utils._internal.AMF3Reader;
import openfl.utils._internal.AMF3Writer;
import openfl.utils._internal.AMFWriter;
import openfl.utils.ByteArray;

/**
	Writes and reads what Flash Remoting sends over HTTP: a packet of context
	headers and messages, whose values are Action Message Format (AMF).

	The bytes, and what becomes of a packet that is damaged, are what AIR 32
	does.
**/
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
class RemotingPacket
{
	/**
		The bytes of one context header.
	**/
	public static function encodeHeader(encoding:ObjectEncoding, name:String, mustUnderstand:Bool, value:Dynamic):ByteArray
	{
		var output = __createBytes();
		output.writeUTF(name);
		output.writeBoolean(mustUnderstand);
		var body = __createBytes();
		new ArgumentWriter(body, encoding).write(value);
		__writeBody(output, body);
		return output;
	}

	/**
		The bytes of one message, a call with its arguments.

		@param id What the answer is to be sent to, or an empty string if none
				  is waited for.
	**/
	public static function encodeCall(encoding:ObjectEncoding, command:String, id:String, args:Array<Dynamic>):ByteArray
	{
		var output = __createBytes();
		output.writeUTF(command);
		output.writeUTF("/" + id);

		// an array, though no reference counts it as an object
		var body = __createBytes();
		body.writeByte(0x0A);
		body.writeInt(args.length);
		var writer = new ArgumentWriter(body, encoding);
		for (arg in args)
		{
			writer.write(arg);
		}
		__writeBody(output, body);
		return output;
	}

	public static function join(encoding:ObjectEncoding, headers:Array<ByteArray>, messages:Array<ByteArray>):ByteArray
	{
		var output = __createBytes();
		output.writeShort(encoding);
		for (parts in [headers, messages])
		{
			output.writeShort(parts.length);
			for (part in parts)
			{
				output.writeBytes(part);
			}
		}
		return output;
	}

	/**
		The headers and messages that a server answered. If the packet ends too
		early, those before the end are there, and `error` is the code of the
		`netStatus` event that says so.
	**/
	public static function decode(input:ByteArray, encoding:ObjectEncoding):RemotingReply
	{
		var reply:RemotingReply = {headers: [], messages: [], error: null};

		// what holds no header and no message is no error
		if (input.length <= 6) return reply;

		input.endian = BIG_ENDIAN;
		input.position = 0;
		var first = input.readUnsignedByte();
		if (input.readUnsignedByte() > (encoding : Int))
		{
			reply.error = "NetConnection.Call.BadVersion";
			return reply;
		}
		if (first != 0) return reply;

		try
		{
			var count = input.readUnsignedShort();
			while (count-- > 0 && input.bytesAvailable > 0)
			{
				var name = input.readUTF();
				var mustUnderstand = input.readBoolean();
				reply.headers.push({name: name, mustUnderstand: mustUnderstand, value: __readBody(input, encoding)});
			}

			count = input.readUnsignedShort();
			while (count-- > 0 && input.bytesAvailable > 0)
			{
				var target = input.readUTF();
				input.readUTF();
				reply.messages.push({name: target, value: __readBody(input, encoding)});
			}
		}
		catch (e:Dynamic)
		{
			reply.error = "Client.Data.UnderFlow";
		}
		return reply;
	}

	@:noCompletion private static function __createBytes():ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = BIG_ENDIAN;
		return bytes;
	}

	@:noCompletion private static function __writeBody(output:ByteArray, body:ByteArray):Void
	{
		output.writeInt(body.length);
		output.writeBytes(body);
	}

	@:noCompletion private static function __readBody(input:ByteArray, encoding:ObjectEncoding):Dynamic
	{
		// Servers write -1 for a length they do not know, and Flash Player
		// goes by the value alone
		input.readInt();
		return new ReplyReader(input, encoding).read();
	}
}

@:noCompletion
typedef RemotingReply =
{
	headers:Array<{name:String, mustUnderstand:Bool, value:Dynamic}>,
	messages:Array<{name:String, value:Dynamic}>,
	error:String
}

/**
	Writes values as AMF0. If the connection has AMF3, each object is written
	as AMF3 after a marker.
**/
@:access(openfl.utils._internal.AMFWriter)
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
private class ArgumentWriter extends AMF0Writer
{
	@:noCompletion private var __writer:AMF3Writer;

	public function new(output:ByteArrayData, encoding:ObjectEncoding)
	{
		super(output);
		if (encoding == AMF3) __writer = new AMF3Writer(output);
	}

	override public function write(value:Dynamic):Void
	{
		if (__writer == null || __isPrimitive(value))
		{
			super.write(value);
		}
		else
		{
			output.writeByte(0x11);
			__writer.write(value);
		}
	}

	@:noCompletion private static function __isPrimitive(value:Dynamic):Bool
	{
		return switch (Type.typeof(value))
		{
			case TNull, TBool, TInt, TFloat: true;
			case TClass(type): type == String || AMFWriter.__isNamed(type, "openfl.utils.Namespace");
			default: false;
		}
	}

	@:noCompletion override private function __writeArray(value:Dynamic):Void
	{
		// not the array of names and values that a ByteArray gets
		if (__writeReference(value)) return;
		var elements:Array<Dynamic> = value;
		output.writeByte(0x0A);
		output.writeInt(elements.length);
		for (element in elements)
		{
			write(element);
		}
	}

	@:noCompletion override private function __writeNamespace():Void
	{
		__writeUndefined();
	}
}

/**
	Reads values that are AMF0, except for those after the marker of AMF3.
**/
@:noCompletion
@SuppressWarnings("checkstyle:Dynamic")
private class ReplyReader extends AMF0Reader
{
	@:noCompletion private var __reader:AMF3Reader;

	public function new(input:ByteArrayData, encoding:ObjectEncoding)
	{
		super(input);
		if (encoding == AMF3) __reader = new AMF3Reader(input);
	}

	@:noCompletion override private function __readValue(marker:Int):Dynamic
	{
		return marker == 0x11 && __reader != null ? __reader.read() : super.__readValue(marker);
	}
}
#end

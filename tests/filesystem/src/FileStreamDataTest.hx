package;

#if (haxe4 && (sys || air))
import openfl.errors.ArgumentError;
import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
#end
import utest.Assert;
import utest.Test;

/**
	What Adobe's player gives for files that are opened by `open()`.
**/
class FileStreamDataTest extends Test
{
	#if (haxe4 && (sys || air))
	private var directory:File;
	private var file:File;
	private var stream:FileStream;

	public function setup():Void
	{
		directory = File.createTempDirectory();
		file = directory.resolvePath("test.bin");
		stream = new FileStream();
	}

	public function teardown():Void
	{
		stream.close();
		directory.deleteDirectory(true);
	}

	private function bytes(values:Array<Int>):ByteArray
	{
		var result = new ByteArray();
		for (value in values) result.writeByte(value);
		result.position = 0;
		return result;
	}

	private function create(values:Array<Int>):Void
	{
		var output = new FileStream();
		output.open(file, FileMode.WRITE);
		if (values.length > 0) output.writeBytes(bytes(values));
		output.close();
	}

	private function content(?of:File):String
	{
		var input = new FileStream();
		input.open(of == null ? file : of, FileMode.READ);
		var result = new ByteArray();
		input.readBytes(result);
		input.close();
		return hex(result);
	}

	private function hex(bytes:ByteArray):String
	{
		return [for (i in 0...bytes.length) StringTools.hex(bytes[i], 2)].join(" ");
	}

	private function throws(type:Class<Dynamic>, id:Int, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var error:Dynamic = null;

		try
		{
			f();
		}
		catch (e:Dynamic)
		{
			error = e;
		}

		Assert.equals(Type.getClassName(type), error == null ? null : Type.getClassName(Type.getClass(error)), null, pos);
		if (error != null) Assert.equals(id, (error : Error).errorID, null, pos);
	}

	public function test_readBytes_offset():Void
	{
		create([1, 2, 3, 4, 5]);
		stream.open(file, FileMode.READ);

		// written at the offset, wherever the position of the ByteArray is, which stays
		var target = bytes([9, 9, 9, 9, 9, 9]);
		target.position = 5;
		stream.readBytes(target, 1, 2);
		Assert.equals("09 01 02 09 09 09", hex(target));
		Assert.equals(5, (target.position : Int));
		Assert.equals(2, Std.int(stream.position));

		// all that is left, not all of the file
		target = new ByteArray();
		stream.readBytes(target, 2);
		Assert.equals("00 00 03 04 05", hex(target));
		Assert.equals(0, (target.position : Int));
		Assert.equals(5, Std.int(stream.position));

		// nothing is left, but the ByteArray reaches the offset
		stream.readBytes(target, 3);
		Assert.equals("00 00 03 04 05", hex(target));
		stream.readBytes(target, 7);
		Assert.equals("00 00 03 04 05 00 00", hex(target));
	}

	public function test_readBytes_tooMany():Void
	{
		create([1, 2, 3]);
		stream.open(file, FileMode.READ);
		stream.position = 1;

		var target = bytes([9]);
		#if flash
		throws(EOFError, 2030, function() stream.readBytes(target, 0, 3));
		Assert.equals("09", hex(target));
		Assert.equals(1, Std.int(stream.position));
		#end
		stream.readBytes(target, 0, 2);
		Assert.equals("02 03", hex(target));
		throws(EOFError, 2030, function() stream.readBytes(target, 0, 1));
		throws(EOFError, 2030, function() stream.readBytes(target, 5, 1));
		Assert.equals("02 03", hex(target));
		Assert.equals(3, Std.int(stream.position));
		throws(TypeError, 2007, function() stream.readBytes(null));
	}

	#if !flash
	public function test_readBytes_lastPart():Void
	{
		// Adobe's player throws an error for the last part. Here programs could always read a file in parts of one length
		create([1, 2, 3, 4, 5]);
		stream.open(file, FileMode.READ);
		var parts = [];
		var part = new ByteArray();

		while (stream.bytesAvailable > 0)
		{
			part.clear();
			stream.readBytes(part, 0, 3);
			parts.push(hex(part));
		}

		Assert.equals("01 02 03,04 05 00", parts.join(","));
		Assert.equals(5, Std.int(stream.position));

		// only what the file doesn't have is filled with zeros
		stream.position = 4;
		part = bytes([9, 9, 9, 9, 9]);
		stream.readBytes(part, 1, 2);
		Assert.equals("09 05 00 09 09", hex(part));

		// the file can be written after its end was met
		stream.open(file, FileMode.UPDATE);
		stream.position = 3;
		stream.readBytes(part, 0, 5);
		Assert.equals("04 05 00 00 00", hex(part));
		stream.writeByte(6);
		stream.position = 4;
		Assert.equals(5, stream.readByte());
		Assert.equals(6, stream.readByte());
		throws(EOFError, 2030, function() stream.readBytes(part, 0, 5));
		stream.writeByte(7);
		stream.close();
		Assert.equals("01 02 03 04 05 06 07", content());
	}
	#end

	public function test_readPastTheEnd():Void
	{
		create([0, 5, 65]);
		stream.open(file, FileMode.READ);

		var reads:Array<Void->Void> = [
			function() stream.readInt(),
			function() stream.readUnsignedInt(),
			function() stream.readFloat(),
			function() stream.readDouble(),
			function() stream.readUTFBytes(4),
			function() stream.readMultiByte(4, "utf-8")
		];

		for (read in reads)
		{
			throws(EOFError, 2030, read);
			Assert.equals(0, Std.int(stream.position));
		}

		// the length of the text was there
		throws(EOFError, 2030, function() stream.readUTF());
		Assert.equals(2, Std.int(stream.position));
		throws(EOFError, 2030, function() stream.readShort());
		throws(EOFError, 2030, function() stream.readUnsignedShort());
		Assert.equals(65, stream.readByte());

		throws(EOFError, 2030, function() stream.readByte());
		throws(EOFError, 2030, function() stream.readUnsignedByte());
		throws(EOFError, 2030, function() stream.readBoolean());
		Assert.equals(3, Std.int(stream.position));

		stream.position = 7;
		Assert.equals(0, (stream.bytesAvailable : Int));
		throws(EOFError, 2030, function() stream.readByte());
		Assert.equals(7, Std.int(stream.position));
	}

	public function test_readObject_cut():Void
	{
		create([6, 9, 0x61, 0x62]);
		stream.objectEncoding = ObjectEncoding.AMF3;
		stream.open(file, FileMode.READ);
		throws(EOFError, 2030, function() stream.readObject());
	}

	public function test_readBytesAndBooleans():Void
	{
		create([0xFF, 0x80, 0x7F, 2, 0, 0xFF]);
		stream.open(file, FileMode.READ);
		Assert.equals(-1, stream.readByte());
		Assert.equals(-128, stream.readByte());
		Assert.equals(127, stream.readByte());
		Assert.isTrue(stream.readBoolean());
		Assert.isFalse(stream.readBoolean());
		Assert.equals(255, (stream.readUnsignedByte() : Int));
	}

	public function test_noStream():Void
	{
		create([1, 2, 3, 4]);

		var reads:Array<Void->Void> = [
			function() stream.readByte(),
			function() stream.readInt(),
			function() stream.readUTFBytes(1),
			function() stream.readObject(),
			function() stream.readBytes(new ByteArray())
		];
		var writes:Array<Void->Void> = [
			function() stream.writeByte(1),
			function() stream.writeInt(1),
			function() stream.writeUTF("a"),
			function() stream.writeUTFBytes("a"),
			function() stream.writeObject("a"),
			function() stream.writeBytes(bytes([1]))
		];

		for (call in reads.concat(writes)) throws(IOError, 2029, call);
		throws(IOError, 2029, function() stream.truncate());

		stream.open(file, FileMode.READ);
		for (write in writes) throws(IOError, 2029, write);
		stream.close();
		for (read in reads) throws(IOError, 2029, read);

		for (mode in [FileMode.APPEND, FileMode.WRITE])
		{
			stream.open(file, mode);
			for (read in reads) throws(IOError, 2029, read);
			stream.close();
			for (write in writes) throws(IOError, 2029, write);
		}
	}

	public function test_endian():Void
	{
		// it can be set before a file is open, and stays with the stream
		Assert.equals(Endian.BIG_ENDIAN, stream.endian);
		stream.endian = Endian.LITTLE_ENDIAN;
		Assert.equals(Endian.LITTLE_ENDIAN, stream.endian);

		stream.open(file, FileMode.WRITE);
		stream.writeShort(1);
		stream.truncate();
		stream.writeShort(1);
		stream.close();
		Assert.equals("01 00 01 00", content());

		stream.open(file, FileMode.READ);
		Assert.equals(1, stream.readShort());
		stream.endian = Endian.BIG_ENDIAN;
		Assert.equals(256, stream.readShort());
	}

	public function test_append_position():Void
	{
		create([1, 2, 3]);
		stream.open(file, FileMode.APPEND);
		Assert.equals(3, Std.int(stream.position));
		stream.writeShort(4);
		Assert.equals(5, Std.int(stream.position));
		#if !flash
		// Adobe's player has an error for the position
		stream.position = 1;
		#end
		stream.writeByte(5);
		Assert.equals(6, Std.int(stream.position));
		stream.writeByte(6);
		Assert.equals(7, Std.int(stream.position));
		stream.close();
		Assert.equals("01 02 03 00 04 05 06", content());

		stream.open(file, FileMode.APPEND);
		Assert.equals(7, Std.int(stream.position));
		stream.close();
	}

	public function test_update():Void
	{
		create([1, 2, 3, 4, 5]);
		stream.open(file, FileMode.UPDATE);
		Assert.equals(5, (stream.bytesAvailable : Int));
		stream.position = 1;
		stream.writeByte(9);
		Assert.equals(3, (stream.bytesAvailable : Int));
		Assert.equals(3, stream.readByte());
		Assert.equals(3, Std.int(stream.position));
		stream.position = 0;
		var all = new ByteArray();
		stream.readBytes(all);
		Assert.equals("01 09 03 04 05", hex(all));
		stream.writeByte(6);
		Assert.equals(6, Std.int(stream.position));
		stream.position = 5;
		Assert.equals(6, stream.readByte());
	}

	#if !flash
	public function test_update_writeAfterRead():Void
	{
		// Adobe's player puts what is written after a read at the end of the file, wherever the position is
		create([1, 2, 3, 4, 5]);
		stream.open(file, FileMode.UPDATE);
		stream.readShort();
		stream.writeByte(8);
		stream.position = 0;
		stream.readByte();
		stream.position = 4;
		stream.writeByte(9);
		stream.close();
		Assert.equals("01 02 08 04 09", content());
	}
	#end

	public function test_update_newFile():Void
	{
		stream.open(file, FileMode.UPDATE);
		stream.writeUTF("abc");
		stream.position = 0;
		Assert.equals("abc", stream.readUTF());
		stream.close();
		Assert.equals("00 03 61 62 63", content());
	}

	public function test_writeBytes_range():Void
	{
		stream.open(file, FileMode.WRITE);
		var source = bytes([1, 2, 3, 4]);
		throws(RangeError, 2006, function() stream.writeBytes(source, 0, 5));
		throws(RangeError, 2006, function() stream.writeBytes(source, 3, 2));
		throws(RangeError, 2006, function() stream.writeBytes(source, 5, 1));
		throws(RangeError, 2006, function() stream.writeBytes(source, -1, 1));
		Assert.equals(0, Std.int(stream.position));

		stream.writeBytes(source, 3, 1);
		stream.writeBytes(source, 4);
		stream.writeBytes(source, 5);
		stream.writeBytes(source, -1);
		stream.writeBytes(source, 2);
		stream.close();
		Assert.equals("04 03 04", content());
	}

	public function test_writeText_null():Void
	{
		stream.open(file, FileMode.WRITE);
		#if cpp
		// it has always been an empty text there
		stream.writeUTFBytes(null);
		stream.writeUTF(null);
		#else
		throws(TypeError, 2007, function() stream.writeUTF(null));
		throws(TypeError, 2007, function() stream.writeUTFBytes(null));
		stream.writeUTFBytes("");
		stream.writeUTF("");
		#end
		stream.close();
		Assert.equals("00 00", content());
	}

	public function test_truncate():Void
	{
		create([1, 2, 3, 4]);
		stream.open(file, FileMode.UPDATE);
		stream.position = 2;
		stream.truncate();
		Assert.equals(2, Std.int(stream.position));
		stream.writeByte(9);
		stream.close();
		Assert.equals("01 02 09", content());

		// past the end it is filled with zeros
		stream.open(file, FileMode.UPDATE);
		stream.position = 5;
		stream.truncate();
		stream.close();
		Assert.equals("01 02 09 00 00", content());

		stream.open(file, FileMode.UPDATE);
		stream.truncate();
		Assert.equals(0, (stream.bytesAvailable : Int));
		stream.close();
		Assert.equals("", content());
	}

	public function test_truncate_modes():Void
	{
		// a file that is only read was cut, and one that is appended to where the position was set
		create([1, 2, 3, 4]);
		stream.open(file, FileMode.READ);
		throws(IOError, 2029, function() stream.truncate());
		stream.position = 2;
		throws(IOError, 2029, function() stream.truncate());
		Assert.equals(3, stream.readByte());
		stream.close();
		Assert.equals("01 02 03 04", content());

		stream.open(file, FileMode.APPEND);
		stream.truncate();
		stream.writeByte(5);
		stream.truncate();
		Assert.equals("01 02 03 04 05", content());
		#if !flash
		// Adobe's player has an error for the position
		stream.position = 1;
		stream.truncate();
		#end
		stream.writeByte(6);
		stream.close();
		Assert.equals("01 02 03 04 05 06", content());
	}

	public function test_truncate_write():Void
	{
		stream.open(file, FileMode.WRITE);
		stream.writeInt(0x01020304);
		stream.position = 3;
		stream.truncate();
		stream.writeByte(9);
		stream.close();
		Assert.equals("01 02 03 09", content());
	}

	public function test_open_errors():Void
	{
		throws(TypeError, 2007, function() stream.open(null, FileMode.READ));
		throws(ArgumentError, 2004, function() stream.open(file, cast "x"));
		throws(IllegalOperationError, 2037, function() stream.open(new File(), FileMode.READ));
		throws(IOError, 3003, function() stream.open(file, FileMode.READ));
		throws(IOError, 3003, function() stream.open(directory.resolvePath("a/b"), FileMode.READ));

		create([1]);
		for (mode in [FileMode.READ, FileMode.WRITE, FileMode.APPEND, FileMode.UPDATE])
		{
			throws(IOError, 3006, function() stream.open(directory, mode));
			throws(IOError, 3003, function() stream.open(file.resolvePath("a"), mode));
		}
		Assert.equals("01", content());

		// the stream is closed then, also the file that was open before
		stream.open(file, FileMode.READ);
		throws(IOError, 3003, function() stream.open(directory.resolvePath("missing"), FileMode.READ));
		throws(IOError, 2029, function() stream.readByte());
		stream.close();
		file.deleteFile();
		Assert.isFalse(file.exists);
	}

	public function test_open_makesFolders():Void
	{
		var names = ["write", "append", "update"];
		for (mode in [FileMode.WRITE, FileMode.APPEND, FileMode.UPDATE])
		{
			var target = directory.resolvePath(names.shift() + "/in/a.bin");
			stream.open(target, mode);
			stream.writeByte(1);
			stream.close();
			Assert.equals("01", content(target));
		}
	}

	public function test_open_again():Void
	{
		create([1, 2]);
		var other = directory.resolvePath("other.bin");
		stream.open(other, FileMode.WRITE);
		stream.writeByte(7);
		stream.open(file, FileMode.READ);
		Assert.equals(0, Std.int(stream.position));
		Assert.equals(1, stream.readByte());
		Assert.equals("07", content(other));
	}

	public function test_open_pathOfFileChanges():Void
	{
		stream.open(file, FileMode.WRITE);
		stream.writeShort(1);
		var target = file.clone();
		file.nativePath = directory.resolvePath("other.bin").nativePath;
		stream.position = 1;
		stream.truncate();
		stream.close();
		Assert.isFalse(file.exists);
		Assert.equals("00", content(target));
	}

	public function test_readMultiByte_oddLength():Void
	{
		create([0x61, 0, 0x62, 0, 0x63]);
		stream.open(file, FileMode.READ);
		Assert.equals("ab", stream.readMultiByte(5, "unicode"));
		Assert.equals(4, Std.int(stream.position));
		Assert.equals(0x63, stream.readByte());
	}
	#else
	public function test_test():Void
	{
		Assert.pass();
	}
	#end
}

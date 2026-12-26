package;

import openfl.utils.IDataOutput;
import openfl.utils.IDataInput;
import openfl.utils.IExternalizable;
import openfl.utils.Object;
import openfl.utils.IDataOutput;
import openfl.utils.IDataInput;
import openfl.utils.IExternalizable;
import openfl.utils.Object;
import haxe.Int64;
import openfl.net.ObjectEncoding;
import openfl.errors.EOFError;
import openfl.errors.RangeError;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils.CompressionAlgorithm;
import utest.Assert;
import utest.Test;
#if lime
import lime.system.System;
#end

class ByteArrayTest extends Test
{
	public function test_lengthGrowthGivesBackBytes():Void
	{
		var byteArray = new ByteArray();
		byteArray.writeUnsignedInt(0xFFFFFFFF);
		byteArray.writeUnsignedInt(0xFFFFFFFF);

		byteArray.length = 2;
		byteArray.length = 8;

		// The documentation says the bytes past the old length are zeros, but the AIR and Flash
		// runtimes give back the bytes that were there before the length was reduced
		Assert.equals(8, byteArray.length);
		for (i in 0...8)
		{
			Assert.equals(0xFF, byteArray[i]);
		}
	}

	public function test_lengthGrowthAfterClearGivesZeros():Void
	{
		var byteArray = new ByteArray();
		byteArray.writeUnsignedInt(0xFFFFFFFF);
		byteArray.writeUnsignedInt(0xFFFFFFFF);

		byteArray.clear();
		Assert.equals(0, byteArray.length);
		Assert.equals(0, byteArray.position);

		byteArray.length = 8;
		for (i in 0...8)
		{
			Assert.equals(0, byteArray[i]);
		}

		// it still works
		byteArray.writeInt(5);
		byteArray.position = 0;
		Assert.equals(5, byteArray.readInt());
		Assert.equals(8, byteArray.length);
	}

	public function test_bytesNeverWrittenAreZeros():Void
	{
		var notZero = 0;
		for (i in 0...500)
		{
			// leaves something in the memory that the next one may get
			var used = new ByteArray();
			for (j in 0...100)
				used.writeByte(0xFF);

			var byteArray = new ByteArray();
			for (j in 0...100)
				byteArray.writeByte(0xFF);
			// a little at a time, to stay in what is allocated already, then past it
			byteArray.length = 120;
			byteArray.position = 139;
			byteArray.writeByte(0);
			byteArray.length = 400;
			for (j in 100...400)
			{
				if (byteArray[j] != 0) notZero++;
			}
		}
		Assert.equals(0, notZero);
	}

	// Flash's length is a uint, so it reads -1 as 4294967295 and throws Error #1000 when it can't allocate that
	#if !flash
	public function test_lengthNegativeIsIgnored():Void
	{
		var byteArray = new ByteArray();
		byteArray.writeUnsignedInt(0x04030201);
		byteArray.position = 2;

		byteArray.length = -1;

		Assert.equals(4, byteArray.length);
		Assert.equals(2, byteArray.position);

		for (i in 0...4)
		{
			Assert.equals(i + 1, byteArray[i]);
		}

		// the array still works
		byteArray.position = 4;
		byteArray.writeByte(5);

		Assert.equals(5, byteArray.length);
		Assert.equals(5, byteArray[4]);
	}
	#end

	// Is this right?
	private static var uncompressedValues = [100, 100, 100, 100];
	private static var compressedValues = [120, 156, 75, 73, 73, 73, 1, 0, 3, 236, 1, 145];

	#if !integration
	@Ignored
	#end
	public function test_compress():Void
	{
		var byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;

		for (value in uncompressedValues)
		{
			byteArray.writeByte(value);
		}

		byteArray.compress();

		// TODO: at least one assert is required
		// remove this if other asserts are enabled in the future
		Assert.pass();

		#if (!flash && integration)
		// byteArray.position = 0;
		// for (i in 0...byteArray.length) {
		// 	trace (byteArray.readUnsignedByte ());
		// }

		// Assert.equals(compressedValues.length, byteArray.length);
		// Assert.equals(byteArray.length, byteArray.position);

		// byteArray.position = 0;

		// for (value in compressedValues)
		// {
		// 	Assert.equals(value, byteArray.readUnsignedByte());
		// }
		#end
	}

	public function test_defaultEndian():Void
	{
		#if lime
		if (System.endianness == BIG_ENDIAN)
		{
			Assert.equals(Endian.BIG_ENDIAN, ByteArray.defaultEndian);
		}
		else
		{
			Assert.equals(Endian.LITTLE_ENDIAN, ByteArray.defaultEndian);
		}
		#end

		ByteArray.defaultEndian = BIG_ENDIAN;
		Assert.equals(Endian.BIG_ENDIAN, ByteArray.defaultEndian);
		#if !flash
		ByteArray.defaultEndian = LITTLE_ENDIAN;
		Assert.equals(Endian.LITTLE_ENDIAN, ByteArray.defaultEndian);
		#end
	}

	public function test_defaultObjectEncoding():Void
	{
		Assert.equals(ObjectEncoding.DEFAULT, ByteArray.defaultObjectEncoding);
		var byteArray = new ByteArray();
		Assert.equals(ObjectEncoding.DEFAULT, byteArray.objectEncoding);

		ByteArray.defaultObjectEncoding = AMF0;
		Assert.equals(ObjectEncoding.AMF0, ByteArray.defaultObjectEncoding);
		var byteArray = new ByteArray();
		Assert.equals(ObjectEncoding.AMF0, byteArray.objectEncoding);
	}

	#if !integration
	@Ignored
	#end
	public function test_uncompress():Void
	{
		var byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;

		for (value in compressedValues)
		{
			byteArray.writeByte(value);
		}

		byteArray.uncompress();

		#if integration
		Assert.equals(uncompressedValues.length, byteArray.length);
		Assert.equals(0, byteArray.position);

		for (value in uncompressedValues)
		{
			Assert.equals(value, byteArray.readUnsignedByte());
		}
		#end
	}

	public function test_testWritePos()
	{
		var ba:ByteArray = new ByteArray();

		ba.endian = Endian.LITTLE_ENDIAN;

		Assert.equals(0, ba.length);

		ba.writeByte(0xFF);
		Assert.equals(1, ba.length);
		Assert.equals(1, ba.position);

		#if (js || flash) // array access might not be possible :(
		ba.position = 0;
		Assert.equals(0xFF, ba.readUnsignedByte());
		#else
		Assert.equals(0xFF, ba[0]);
		#end

		ba.position = 0;
		Assert.equals(0, ba.position);
		ba.writeByte(0x7F);
		Assert.equals(1, ba.length);
		Assert.equals(1, ba.position);

		#if js
		ba.position = 0;
		Assert.equals(0x7F, ba.readUnsignedByte());
		#else
		Assert.equals(0x7F, ba[0]);
		#end

		ba.writeShort(0x1234);
		Assert.equals(3, ba.length);
		Assert.equals(3, ba.position);

		#if js
		ba.position = 1;
		Assert.equals(0x34, ba.readUnsignedByte());
		Assert.equals(0x12, ba.readUnsignedByte());
		#else
		Assert.equals(0x34, ba[1]);
		Assert.equals(0x12, ba[2]);
		#end

		ba.clear();
		Assert.equals(0, ba.length);

		ba.writeUTFBytes("TEST");
		Assert.equals(4, ba.length);
		Assert.equals(4, ba.position);

		ba.writeInt(0x12345678);
		Assert.equals(8, ba.length);
		Assert.equals(8, ba.position);

		ba.writeShort(0x1234);
		Assert.equals(10, ba.length);
		Assert.equals(10, ba.position);

		ba.position = 3;
		Assert.equals(10, ba.length);
		ba.writeShort(0x1234);
		Assert.equals(10, ba.length);
		Assert.equals(5, ba.position);
	}

	public function test_testReadWriteBoolean()
	{
		var data = new ByteArray();
		data.writeBoolean(true);
		data.position = 0;
		Assert.equals(true, data.readBoolean());
		data.writeBoolean(false);
		data.position = 1;
		Assert.equals(false, data.readBoolean());
	}

	public function test_testReadWriteByte()
	{
		var data = new ByteArray();
		data.writeByte(127);
		data.position = 0;
		Assert.equals(127, data.readByte());

		data.writeByte(34);
		data.position = 1;
		Assert.equals(34, data.readByte());

		Assert.equals(2, data.length);
	}

	public function test_testReadWriteBytes()
	{
		var input = new ByteArray();
		input.writeByte(118);
		input.writeByte(38);
		input.writeByte(67);
		input.writeByte(89);
		input.writeByte(19);
		input.writeByte(17);
		var data = new ByteArray();

		data.writeBytes(input, 0, 4);
		Assert.equals(4, data.length);

		data.position = 0;
		var output = new ByteArray();
		data.readBytes(output, 0, 2);

		Assert.equals(2, output.length);
		Assert.equals(118, output.readByte());
		Assert.equals(38, output.readByte());

		data.position = 2;
		data.writeBytes(input, 2, 4);
		Assert.equals(6, data.length);

		data.position = 4;
		data.readBytes(output, 2, 2);
		Assert.equals(4, output.length);
		output.position = 2;

		Assert.equals(19, output.readByte());
		Assert.equals(17, output.readByte());

		var data = new ByteArray();
		// data.writeBytes (input, 0, input.length * 2);
		data.writeBytes(input, 0, input.length); // docs say it should clamp to size?

		Assert.equals(input.length, data.length);
	}

	public function test_testReadWriteDouble()
	{
		var data = new ByteArray();
		data.writeDouble(Math.PI);
		data.position = 0;

		Assert.equals(Math.PI, data.readDouble());
		Assert.equals(8, data.position);

		data.position = 0;
		Assert.equals(Math.PI, data.readDouble());

		data.writeDouble(6);
		data.position = 8;

		Assert.equals(6., data.readDouble());

		data.writeDouble(3.121244489);
		data.position = 16;

		Assert.equals(3.121244489, data.readDouble());

		data.writeDouble(-0.000244489);
		data.position = 24;

		Assert.equals(-0.000244489, data.readDouble());

		data.writeDouble(-99.026771);
		data.position = 32;

		Assert.equals(-99.026771, data.readDouble());
	}

	public function test_testReadWriteFloat()
	{
		var data = new ByteArray();
		data.writeFloat(2);
		data.position = 0;

		Assert.equals(2., data.readFloat());
		Assert.equals(4, data.position);

		data.writeFloat(.18);
		data.position = 4;
		var actual = data.readFloat();
		Assert.isTrue(.179999 < actual);
		Assert.isTrue(.180001 > actual);

		data.writeFloat(3.452221);
		data.position = 8;
		var actual = data.readFloat();
		Assert.isTrue(3.452220 < actual);
		Assert.isTrue(3.452222 > actual);

		data.writeFloat(39.19442);
		data.position = 12;
		var actual = data.readFloat();
		Assert.isTrue(39.19441 < actual);
		Assert.isTrue(39.19443 > actual);

		data.writeFloat(.994423);
		data.position = 16;
		var actual = data.readFloat();
		Assert.isTrue(.994422 < actual);
		Assert.isTrue(.994424 > actual);

		data.writeFloat(-.434423);
		data.position = 20;
		var actual = data.readFloat();
		Assert.isTrue(-.434421 > actual);
		Assert.isTrue(-.434424 < actual);
	}

	public function test_testReadWriteInt()
	{
		var data = new ByteArray();
		data.writeInt(0xFFCC);
		Assert.equals(4, data.length);
		data.position = 0;

		Assert.equals(0xFFCC, data.readInt());
		Assert.equals(4, data.position);

		data.writeInt(0xFFCC99);
		Assert.equals(8, data.length);
		data.position = 4;

		Assert.equals(0xFFCC99, data.readInt());

		data.writeInt(0xFFCC99AA);
		Assert.equals(12, data.length);
		data.position = 8;

		Assert.equals(0xFFCC99AA, data.readInt());
	}

	public function test_readWriteMultiByte():Void
	{
		for (charSet in ["utf-8", "UTF-8", "us-ascii", "iso-8859-1", "shift-jis", "gb2312", "unicode"])
		{
			var data = new ByteArray();
			data.writeMultiByte("Hello", charSet);
			data.writeMultiByte("World", charSet);

			// one after the other, so the position has to move
			var length = Std.int(data.length / 2);
			data.position = 0;
			Assert.equals("Hello", data.readMultiByte(length, charSet));
			Assert.equals(length, data.position);
			Assert.equals("World", data.readMultiByte(length, charSet));
			Assert.equals(length * 2, data.position);
		}
	}

	#if !flash
	public function test_writeMultiByteWritesUTF8():Void
	{
		for (charSet in ["utf-8", "UTF-8", "us-ascii", "iso-8859-1", "shift-jis", "gb2312", "unicode", "unknown"])
		{
			var data = new ByteArray();
			data.writeMultiByte("h\u00E9\u3042", charSet);
			Assert.equals(6, data.length);
			Assert.equals(0x68, data[0]);
			Assert.equals(0xC3, data[1]);
			Assert.equals(0xA9, data[2]);
			Assert.equals(0xE3, data[3]);

			data.position = 0;
			Assert.equals("h\u00E9\u3042", data.readMultiByte(6, charSet));
			Assert.equals(6, data.position);
		}
	}
	#end

	#if (html5 || flash)
	public function test_readMultiByteOfCharacterSet():Void
	{
		var read = function(bytes:Array<Int>, charSet:String):String
		{
			var data = new ByteArray();
			data.writeByte(0x41);
			for (byte in bytes)
				data.writeByte(byte);
			data.writeByte(0x42);
			data.position = 1;
			var text = data.readMultiByte(bytes.length, charSet);
			Assert.equals(bytes.length + 1, data.position);
			return text;
		};

		Assert.equals("h\u00E9", read([0x68, 0xE9], "iso-8859-1"));
		Assert.equals("\u3042", read([0x82, 0xA0], "shift-jis"));
		Assert.equals("\u4F60\u597D", read([0xC4, 0xE3, 0xBA, 0xC3], "gb2312"));
		Assert.equals("Hi", read([0x48, 0, 0x69, 0], "unicode"));
	}
	#end

	/* TODO: use haxe's serializer
		public function test_testReadWriteObject()
		{
			var data = new ByteArray();
			var dummy = { txt: "string of dummy text" };
			data.writeObject( dummy );

			data.position = 0;
			Assert.equals( dummy.txt, data.readObject().txt );
	}*/
	public function test_testReadWriteShort()
	{
		var data = new ByteArray();
		data.writeShort(5);
		data.position = 0;

		Assert.equals(5, data.readShort());
		Assert.equals(2, data.length);

		data.writeShort(0xFC);
		data.position = 2;

		Assert.equals(0xFC, data.readShort());
	}

	public function test_testReadSignedShort()
	{
		var data:ByteArray = new ByteArray();
		data.endian = Endian.LITTLE_ENDIAN;
		data.writeByte(0x10);
		data.writeByte(0xAA);
		data.writeByte(0x6B);
		data.writeByte(0xCF);
		data.position = 0;

		Assert.equals(-22000, data.readShort());
		Assert.equals(-12437, data.readShort());
	}

	public function test_testReadSignedByte()
	{
		var data:ByteArray = new ByteArray();
		data.endian = Endian.LITTLE_ENDIAN;
		data.writeByte(0xFF);
		data.writeByte(0x80);
		data.writeByte(0x81);
		data.writeByte(0xE0);
		data.writeByte(0x01);
		data.writeByte(0x00);
		data.position = 0;

		Assert.equals(-1, data.readByte());
		Assert.equals(-128, data.readByte());
		Assert.equals(-127, data.readByte());
		Assert.equals(-32, data.readByte());
		Assert.equals(1, data.readByte());
		Assert.equals(0, data.readByte());
	}

	public function test_testReadWriteUTF()
	{
		var data = new ByteArray();
		data.writeUTF("é");

		data.position = 0;

		#if (haxe_ver >= "4.0.0")
		#if js
		Assert.equals(4, data.readUnsignedShort());
		#else
		Assert.equals(2, data.readUnsignedShort());
		#end
		#else
		Assert.equals(2, data.readUnsignedShort());
		#end

		data.position = 0;

		Assert.equals("é", data.readUTF());
	}

	public function test_testReadWriteUTFBytes()
	{
		var data = new ByteArray();
		var str = "Héllo World !";
		data.writeUTFBytes(str);

		// Flash is adding a byte for a null terminator

		#if (haxe_ver >= "4.0.0")
		#if js
		Assert.equals(16, data.length);
		#else
		Assert.equals(14, data.length);
		#end
		#else
		Assert.equals(14, data.length);
		#end

		data.position = 0;

		Assert.equals(str, data.readUTFBytes(data.length));
	}

	public function test_testEmptyArray()
	{
		var data = new ByteArray();

		Assert.equals(0, data.length);

		var testString:String;

		// Verify that readUTFBytes correctly handles
		// an empty ByteArray and doesn't crash
		testString = data.readUTFBytes(data.length);
		Assert.equals(0, testString.length);

		// Test toString as well just in case it gets changed
		// to not just call readUTFBytes
		testString = data.toString();
		Assert.equals(0, testString.length);
	}

	public function test_testReadWriteUnsigned()
	{
		var data = new ByteArray();
		data.writeByte(4);
		Assert.equals(1, data.length);
		data.position = 0;
		Assert.equals(4, data.readUnsignedByte());
		data.position = 4;

		data.writeShort(200);
		Assert.equals(6, data.length);
		data.position = 4;

		Assert.equals(200, data.readUnsignedShort());

		data.writeUnsignedInt(65000);
		Assert.equals(10, data.length);
		data.position = 6;

		Assert.equals(65000, data.readUnsignedInt());
	}

	private function flipBytes(read:ByteArray, write:ByteArray, readOffset:Int, writeLength:Int):Void
	{
		for (i in 0...writeLength)
		{
			read.position = readOffset + (writeLength - 1 - i);
			write.writeByte(read.readByte());
		}
	}

	private function nearEquals(a:Float, b:Float):Bool
	{
		if (a == b) return true;

		var diff = (b / a);
		if (diff < 1.001 && diff > 0.999) return true;

		trace("Value [" + b + "] was not near expected value [" + a + "]");
		return false;
	}

	public function test_testEndianness()
	{
		var byteArray = new ByteArray();
		var defaultEndian:Endian = #if lime System.endianness #else LITTLE_ENDIAN #end;
		Assert.equals(defaultEndian, byteArray.endian);

		var short:Int = 3000;
		var int:Int = 200000000;
		var float:Float = 3.0E+38;
		var double = 1.7E+308;
		var utf = "Hello World";

		var byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;

		byteArray.writeShort(short);
		byteArray.writeInt(int);
		byteArray.writeFloat(float);
		byteArray.writeDouble(double);
		byteArray.writeUTFBytes(utf);

		var stringLength = byteArray.length - 18;

		var flip = new ByteArray();
		flipBytes(byteArray, flip, 0, 2);
		flipBytes(byteArray, flip, 2, 4);
		flipBytes(byteArray, flip, 6, 4);
		flipBytes(byteArray, flip, 10, 8);

		byteArray.position = byteArray.length - stringLength;
		flip.writeBytes(byteArray, flip.position, stringLength);
		// flipBytes (byteArray, flip, 18, stringLength);

		flip.endian = BIG_ENDIAN;
		flip.position = 0;

		Assert.equals(short, flip.readShort());
		Assert.equals(int, flip.readInt());
		Assert.isTrue(nearEquals(float, flip.readFloat()));
		Assert.equals(double, flip.readDouble());
		Assert.equals(utf, flip.readUTFBytes(stringLength));

		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;

		byteArray.writeShort(short);
		byteArray.writeInt(int);
		byteArray.writeFloat(float);
		byteArray.writeDouble(double);
		byteArray.writeUTFBytes(utf);

		var flip = new ByteArray();
		flipBytes(byteArray, flip, 0, 2);
		flipBytes(byteArray, flip, 2, 4);
		flipBytes(byteArray, flip, 6, 4);
		flipBytes(byteArray, flip, 10, 8);

		byteArray.position = byteArray.length - stringLength;
		flip.writeBytes(byteArray, flip.position, stringLength);
		// flipBytes (byteArray, flip, 18, stringLength);

		flip.endian = LITTLE_ENDIAN;
		flip.position = 0;

		Assert.equals(short, flip.readShort());
		Assert.equals(int, flip.readInt());
		Assert.isTrue(nearEquals(float, flip.readFloat()));
		Assert.equals(double, flip.readDouble());
		Assert.equals(utf, flip.readUTFBytes(stringLength));

		var littleEndian = new ByteArray();
		littleEndian.endian = LITTLE_ENDIAN;

		var bigEndian = new ByteArray();
		bigEndian.endian = BIG_ENDIAN;

		littleEndian.writeByte(0x12);
		littleEndian.writeByte(0xCD);

		bigEndian.writeByte(0xCD);
		bigEndian.writeByte(0x12);

		littleEndian.position = 0;
		bigEndian.position = 0;

		Assert.equals(littleEndian.readShort(), bigEndian.readShort());

		littleEndian.position = 0;
		Assert.equals(-13038, littleEndian.readShort());

		littleEndian.position = 0;
		bigEndian.position = 0;

		littleEndian.writeByte(0x90);
		littleEndian.writeByte(0xAB);
		littleEndian.writeByte(0x12);
		littleEndian.writeByte(0xCD);

		bigEndian.writeByte(0xCD);
		bigEndian.writeByte(0x12);
		bigEndian.writeByte(0xAB);
		bigEndian.writeByte(0x90);

		littleEndian.position = 0;
		bigEndian.position = 0;

		Assert.equals(littleEndian.readInt(), bigEndian.readInt());

		littleEndian.position = 0;
		Assert.equals(0xCD12AB90, littleEndian.readInt());

		littleEndian.position = 0;
		bigEndian.position = 0;

		Assert.equals(littleEndian.readFloat(), bigEndian.readFloat());

		littleEndian.position = 0;
		Assert.equals(-153794816, littleEndian.readFloat());

		littleEndian.position = 0;
		bigEndian.position = 0;

		littleEndian.writeByte(0x0D);
		littleEndian.writeByte(0x0C);
		littleEndian.writeByte(0x0B);
		littleEndian.writeByte(0x0A);
		littleEndian.writeByte(0x90);
		littleEndian.writeByte(0xAB);
		littleEndian.writeByte(0x12);
		littleEndian.writeByte(0xCD);

		bigEndian.writeByte(0xCD);
		bigEndian.writeByte(0x12);
		bigEndian.writeByte(0xAB);
		bigEndian.writeByte(0x90);
		bigEndian.writeByte(0x0A);
		bigEndian.writeByte(0x0B);
		bigEndian.writeByte(0x0C);
		bigEndian.writeByte(0x0D);

		littleEndian.position = 0;
		bigEndian.position = 0;

		Assert.equals(littleEndian.readDouble(), bigEndian.readDouble());

		littleEndian.position = 0;
		Assert.isTrue(nearEquals(-1.92011526560524e+63, littleEndian.readDouble()));
	}

	public function test_testZeroMemory()
	{
		var byteArray:ByteArray;
		var length = 20;

		for (i in 0...100)
		{
			byteArray = new ByteArray(length);

			for (i in 0...length)
			{
				Assert.equals(0, byteArray.readByte());
			}
		}
	}

	/*static private function serializeByteArray(ba:ByteArray):String {
		var str:String = "";
		for (n in 0 ... ba.length) str += ba[n] + ",";
		return str.substr(0, str.length - 1);
	}*/
	// #if (cpp || neko)
	/*#if (cpp)
		public function test_testCompressUncompressLzma() {

			var data:ByteArray = new ByteArray();
			var str:String = "Hello WorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorldWorld!";
			data.writeUTFBytes(str);

			Assert.equals(str.length, data.length);

			data.compress(CompressionAlgorithm.LZMA);

			Assert.equals(
				"93,0,0,16,0,112,0,0,0,0,0,0,0,0,36,25,73,152,111,16,17,200,95,230,213,143,173,134,203,110,136,96,0",
				serializeByteArray(data)
			);

			//for (n in 0 ... data.length) TestRunner.print(data[n] + ",");
			//TestRunner.print(" :: " + data.length + "," + str.length + "\n\n");

			Assert.isTrue(cast data.length != cast str.length);

			data.uncompress(CompressionAlgorithm.LZMA);
			data.position = 0;
			Assert.equals(str.length, data.length);
			Assert.equals(str, data.readUTFBytes(str.length));
		}
		#end */
	/*public function test_testUncompress () {

		var data = new ByteArray();

		data.writeByte(120);
		data.writeByte(156);
		data.writeByte(203);
		data.writeByte(72);
		data.writeByte(205);
		data.writeByte(201);
		data.writeByte(201);
		data.writeByte(87);
		data.writeByte(200);
		data.writeByte(0);
		data.writeByte(145);
		data.writeByte(0);
		data.writeByte(25);
		data.writeByte(145);
		data.writeByte(4);
		data.writeByte(73);

		data.position = 0;

		data.uncompress();

		Assert.equals(104, data.readUnsignedByte());
		Assert.equals(101, data.readUnsignedByte());
		Assert.equals(108, data.readUnsignedByte());
		Assert.equals(108, data.readUnsignedByte());
		Assert.equals(111, data.readUnsignedByte());
		Assert.equals(32, data.readUnsignedByte());
		Assert.equals(104, data.readUnsignedByte());
		Assert.equals(101, data.readUnsignedByte());
		Assert.equals(108, data.readUnsignedByte());
		Assert.equals(108, data.readUnsignedByte());
		Assert.equals(111, data.readUnsignedByte());

	}*/
	#if !flash
	public function test_testReadWriteObject_HXSF()
	{
		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// null
		byteArray.writeObject(null);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.isNull(value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// boolean
		byteArray.writeObject(true);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.isTrue(value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// int
		byteArray.writeObject(100);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals(100, value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// float
		byteArray.writeObject(100.1);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals(100.1, value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// string
		byteArray.writeObject("Hello World");
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals("Hello World", value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// int array
		byteArray.writeObject([1, 2, 3]);
		byteArray.position = 0;
		var value:Array<Int> = byteArray.readObject();
		Assert.equals(3, value.length);
		Assert.equals(1, value[0]);
		Assert.equals(2, value[1]);
		Assert.equals(3, value[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// float array
		byteArray.writeObject([1.1, 2.1, 3.1]);
		byteArray.position = 0;
		var value:Array<Float> = byteArray.readObject();
		Assert.equals(3, value.length);
		Assert.equals(1.1, value[0]);
		Assert.equals(2.1, value[1]);
		Assert.equals(3.1, value[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with null
		byteArray.writeObject({field: null});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isNull(value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with boolean
		byteArray.writeObject({field: true});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isTrue(value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with int
		byteArray.writeObject({field: 100});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(100, value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with float
		byteArray.writeObject({field: 100.1});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(100.1, value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with string
		byteArray.writeObject({field: "Hello World"});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals("Hello World", value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with int array
		byteArray.writeObject({field: [1, 2, 3]});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(3, value.field.length);
		Assert.equals(1, value.field[0]);
		Assert.equals(2, value.field[1]);
		Assert.equals(3, value.field[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with float array
		byteArray.writeObject({field: [1.1, 2.1, 3.1]});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		var field:Array<Float> = value.field;
		Assert.equals(3, field.length);
		Assert.equals(1.1, field[0]);
		Assert.equals(2.1, field[1]);
		Assert.equals(3.1, field[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = HXSF;
		// object with fields
		byteArray.writeObject({
			field1: null,
			field2: true,
			field3: 100,
			field4: 100.1,
			field5: "Hello World",
			field6: [1, 2, 3],
			field7: [1.1, 2.1, 3.1]
		});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isNull(value.field1);
		Assert.isTrue(value.field2);
		Assert.equals(100, value.field3);
		Assert.equals(100.1, value.field4);
		Assert.equals("Hello World", value.field5);
		Assert.equals(3, value.field6.length);
		Assert.equals(1, value.field6[0]);
		Assert.equals(2, value.field6[1]);
		Assert.equals(3, value.field6[2]);
		Assert.equals(3, value.field7.length);
		Assert.equals(1.1, value.field7[0]);
		Assert.equals(2.1, value.field7[1]);
		Assert.equals(3.1, value.field7[2]);
	}
	#end

	public function test_writeObject_AMF0_strings():Void
	{
		// lengths count bytes: these are the bytes that Flash writes
		var object:Dynamic = {};
		Reflect.setField(object, "\u00e9", "\u20ac");
		for (expected in [
			{value: ("" : Dynamic), hex: "020000"},
			{value: ("abc" : Dynamic), hex: "020003616263"},
			{value: ("a\u00e9b" : Dynamic), hex: "02000461c3a962"},
			{value: object, hex: "030002c3a9020003e282ac000009"}
		])
		{
			var byteArray = new ByteArray();
			byteArray.objectEncoding = ObjectEncoding.AMF0;
			byteArray.writeObject(expected.value);
			var hex = "";
			for (i in 0...byteArray.length)
			{
				hex += StringTools.hex(byteArray[i], 2).toLowerCase();
			}
			Assert.equals(expected.hex, hex);
		}
	}

	public function test_readWriteObject_AMF0_strings():Void
	{
		var characters = [];
		for (i in 0...40000)
		{
			characters.push("\u00e9");
		}
		// 80000 bytes, which need the long string type
		var long = characters.join("");
		var object:Dynamic = {};
		Reflect.setField(object, "\u00e9", "\u20ac");
		Reflect.setField(object, "list", ["\u00e9", "b"]);
		Reflect.setField(object, "caf\u00e9", 1);
		Reflect.setField(object, "\u65e5\u672c", 2);
		Reflect.setField(object, "👍", 3);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = ObjectEncoding.AMF0;
		byteArray.writeObject("a\u00e9b");
		byteArray.writeObject(object);
		byteArray.writeObject(long);
		byteArray.writeObject("end");
		byteArray.position = 0;

		Assert.equals("a\u00e9b", byteArray.readObject());
		var result:Dynamic = byteArray.readObject();
		Assert.equals("\u20ac", Reflect.field(result, "\u00e9"));
		Assert.equals(1, Reflect.field(result, "caf\u00e9"));
		Assert.equals(2, Reflect.field(result, "\u65e5\u672c"));
		Assert.isTrue(Reflect.fields(result).indexOf("👍") != -1);
		var list:Array<Dynamic> = Reflect.field(result, "list");
		Assert.equals("\u00e9,b", list.join(","));
		var longResult:String = byteArray.readObject();
		Assert.isTrue(long == longResult);
		Assert.equals("end", byteArray.readObject());
		Assert.equals(0, Std.int(byteArray.bytesAvailable));
	}

	// TODO: Enable on Flash
	#if !flash
	public function test_testReadWriteObject_AMF3()
	{
		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// null
		byteArray.writeObject(null);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.isNull(value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// boolean
		byteArray.writeObject(true);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.isTrue(value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// int
		byteArray.writeObject(100);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals(100, value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// float
		byteArray.writeObject(100.1);
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals(100.1, value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// string
		byteArray.writeObject("Hello World");
		byteArray.position = 0;
		var value = byteArray.readObject();
		Assert.equals("Hello World", value);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// int array
		byteArray.writeObject([1, 2, 3]);
		byteArray.position = 0;
		var value:Array<Int> = byteArray.readObject();
		Assert.equals(3, value.length);
		Assert.equals(1, value[0]);
		Assert.equals(2, value[1]);
		Assert.equals(3, value[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// float array
		byteArray.writeObject([1.1, 2.1, 3.1]);
		byteArray.position = 0;
		var value:Array<Float> = byteArray.readObject();
		Assert.equals(3, value.length);
		Assert.equals(1.1, value[0]);
		Assert.equals(2.1, value[1]);
		Assert.equals(3.1, value[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// bytearray
		var byteArray2 = new ByteArray();
		byteArray2.endian = LITTLE_ENDIAN;
		byteArray2.writeBoolean(true);
		byteArray2.writeUnsignedInt(100);
		byteArray2.writeDouble(100.1);
		byteArray2.writeUTF("Hello World");
		byteArray.writeObject(byteArray2);
		byteArray.position = 0;
		var value:ByteArray = byteArray.readObject();
		value.endian = LITTLE_ENDIAN; // can match endianness before/after
		Assert.equals(true, value.readBoolean());
		Assert.equals(100, value.readUnsignedInt());
		Assert.equals(100.1, value.readDouble());
		Assert.equals("Hello World", value.readUTF());

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with null
		byteArray.writeObject({field: null});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isNull(value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with boolean
		byteArray.writeObject({field: true});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isTrue(value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with int
		byteArray.writeObject({field: 100});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(100, value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with float
		byteArray.writeObject({field: 100.1});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(100.1, value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with string
		byteArray.writeObject({field: "Hello World"});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals("Hello World", value.field);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with int array
		byteArray.writeObject({field: [1, 2, 3]});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(3, value.field.length);
		Assert.equals(1, value.field[0]);
		Assert.equals(2, value.field[1]);
		Assert.equals(3, value.field[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with float array
		byteArray.writeObject({field: [1.1, 2.1, 3.1]});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.equals(3, value.field.length);
		Assert.equals(1.1, value.field[0]);
		Assert.equals(2.1, value.field[1]);
		Assert.equals(3.1, value.field[2]);

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with bytearray
		var byteArray2 = new ByteArray();
		byteArray2.endian = BIG_ENDIAN;
		byteArray2.writeBoolean(true);
		byteArray2.writeDouble(100.1);
		byteArray2.writeUTF("Hello World");
		byteArray.writeObject({field: byteArray2});
		byteArray.position = 0;
		var value:Object = byteArray.readObject(); // will return BIG_ENDIAN
		var field:ByteArray = value.field;
		Assert.equals(true, field.readBoolean());
		Assert.equals(100.1, field.readDouble());
		Assert.equals("Hello World", field.readUTF());

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// object with fields
		var byteArray2 = new ByteArray();
		byteArray2.endian = BIG_ENDIAN;
		byteArray2.writeBoolean(true);
		byteArray2.writeDouble(100.1);
		byteArray2.writeUTF("Hello World");
		byteArray.writeObject({
			field1: null,
			field2: true,
			field3: 100,
			field4: 100.1,
			field5: "Hello World",
			field6: [1, 2, 3],
			field7: [1.1, 2.1, 3.1],
			field8: byteArray2
		});
		byteArray.position = 0;
		var value:Object = byteArray.readObject();
		Assert.isNull(value.field1);
		Assert.isTrue(value.field2);
		Assert.equals(100, value.field3);
		Assert.equals(100.1, value.field4);
		Assert.equals("Hello World", value.field5);
		Assert.equals(3, value.field6.length);
		Assert.equals(1, value.field6[0]);
		Assert.equals(2, value.field6[1]);
		Assert.equals(3, value.field6[2]);
		Assert.equals(3, value.field7.length);
		Assert.equals(1.1, value.field7[0]);
		Assert.equals(2.1, value.field7[1]);
		Assert.equals(3.1, value.field7[2]);
		var field8:ByteArray = value.field8;
		Assert.equals(true, field8.readBoolean());
		Assert.equals(100.1, field8.readDouble());
		Assert.equals("Hello World", field8.readUTF());

		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		// external object
		openfl.Lib.registerClassAlias("TestExternal", TestExternal);
		var testExternal = new TestExternal();
		testExternal.bool = true;
		testExternal.double = 100.1;
		testExternal.string = "Hello World";
		byteArray.writeObject(testExternal);
		byteArray.position = 0;
		var testExternal2:TestExternal = byteArray.readObject();
		Assert.equals(true, testExternal.bool);
		Assert.equals(100.1, testExternal.double);
		Assert.equals("Hello World", testExternal.string);
	}
	#end

	private function bytesOf(values:Array<Int>):ByteArray
	{
		var byteArray = new ByteArray();
		for (value in values)
		{
			byteArray.writeByte(value);
		}
		byteArray.position = 0;
		return byteArray;
	}

	private function assertBytes(expected:Array<Int>, byteArray:ByteArray, ?pos:haxe.PosInfos)
	{
		Assert.equals(expected.length, byteArray.length, null, pos);
		for (i in 0...expected.length)
		{
			Assert.equals(expected[i], byteArray[i], 'byte $i', pos);
		}
	}

	public function test_new_length()
	{
		var byteArray = new ByteArray(1024);

		Assert.equals(1024, byteArray.length);
		Assert.equals(0, byteArray.position);

		for (i in 0...1024)
		{
			if (byteArray[i] != 0)
			{
				Assert.fail('byte $i is ${byteArray[i]}');
				break;
			}
		}

		Assert.equals(0, new ByteArray().length);
		Assert.equals(1, new ByteArray(1).length);
	}

	public function test_length_shrink_moves_position()
	{
		var byteArray = bytesOf([1, 2, 3, 4, 5, 6, 7, 8]);

		// a position inside the new length stays
		byteArray.position = 3;
		byteArray.length = 6;

		Assert.equals(6, byteArray.length);
		Assert.equals(3, byteArray.position);

		// a position past the new length is moved to the end
		byteArray.position = 6;
		byteArray.length = 4;

		Assert.equals(4, byteArray.length);
		Assert.equals(4, byteArray.position);

		byteArray.position = 4;
		byteArray.length = 2;

		Assert.equals(2, byteArray.position);

		// growing leaves the position alone
		byteArray.length = 10;

		Assert.equals(10, byteArray.length);
		Assert.equals(2, byteArray.position);

		// the same length leaves it alone as well
		byteArray.position = 10;
		byteArray.length = 10;

		Assert.equals(10, byteArray.position);

		// an empty array
		byteArray.length = 0;

		Assert.equals(0, byteArray.length);
		Assert.equals(0, byteArray.position);

		byteArray.length = 3;
		// AIR and Flash give back the bytes that were there before, as in test_lengthGrowthFillsWithZeros
		#if !flash
		assertBytes([0, 0, 0], byteArray);
		#end
		Assert.equals(0, byteArray.position);
	}

	#if lime
	public function test_fromArrayBuffer()
	{
		Assert.isNull(ByteArray.fromArrayBuffer(null));

		var buffer:lime.utils.ArrayBuffer = haxe.io.Bytes.ofString("abc");
		var byteArray = ByteArray.fromArrayBuffer(buffer);

		assertBytes([97, 98, 99], byteArray);
	}
	#end

	public function test_readUnsignedByte_end()
	{
		var byteArray = bytesOf([1, 200]);

		Assert.equals(1, byteArray.readUnsignedByte());
		Assert.equals(200, byteArray.readUnsignedByte());
		Assert.equals(2, byteArray.position);
		Assert.raises(function() byteArray.readUnsignedByte(), EOFError);
		Assert.raises(function() byteArray.readByte(), EOFError);
		Assert.equals(2, byteArray.position);

		byteArray.position = 5;
		Assert.raises(function() byteArray.readUnsignedByte(), EOFError);

		Assert.raises(function() new ByteArray().readUnsignedByte(), EOFError);
	}

	public function test_readBoolean_end()
	{
		var byteArray = bytesOf([0, 1, 7]);

		Assert.isFalse(byteArray.readBoolean());
		Assert.isTrue(byteArray.readBoolean());
		Assert.isTrue(byteArray.readBoolean());
		Assert.raises(function() byteArray.readBoolean(), EOFError);

		Assert.raises(function() new ByteArray().readBoolean(), EOFError);
	}

	public function test_readBytes_defaults_and_end()
	{
		var source = bytesOf([1, 2, 3, 4, 5]);
		source.position = 1;

		// with no length, everything that is left is read
		var destination = new ByteArray();
		source.readBytes(destination);

		assertBytes([2, 3, 4, 5], destination);
		Assert.equals(5, source.position);
		Assert.equals(0, destination.position);

		// with a length and an offset
		source.position = 0;
		destination = bytesOf([9, 9, 9, 9]);
		source.readBytes(destination, 2, 3);

		assertBytes([9, 9, 1, 2, 3], destination);
		Assert.equals(3, source.position);

		// to the last byte
		source.position = 3;
		destination = new ByteArray();
		source.readBytes(destination, 0, 2);

		assertBytes([4, 5], destination);
		Assert.equals(5, source.position);

		// past the end
		source.position = 3;
		destination = new ByteArray();

		Assert.raises(function() source.readBytes(destination, 0, 3), EOFError);
		Assert.equals(3, source.position);
		Assert.equals(0, destination.length);

		// nothing left, nothing to read
		source.position = 5;
		source.readBytes(destination);

		Assert.equals(0, destination.length);
		Assert.equals(5, source.position);
	}

	public function test_readUTFBytes_end()
	{
		var byteArray = new ByteArray();
		byteArray.writeUTFBytes("abc");
		byteArray.position = 0;

		Assert.raises(function() byteArray.readUTFBytes(4), EOFError);
		Assert.equals(0, byteArray.position);
		Assert.equals("abc", byteArray.readUTFBytes(3));
		Assert.equals(3, byteArray.position);
		Assert.equals("", byteArray.readUTFBytes(0));
		Assert.raises(function() byteArray.readUTFBytes(1), EOFError);
	}

	public function test_readWriteMultiByte_values()
	{
		var byteArray = new ByteArray();
		byteArray.writeMultiByte("hello", "utf-8");

		Assert.equals(5, byteArray.length);
		Assert.equals(5, byteArray.position);

		byteArray.position = 0;

		Assert.equals("hello", byteArray.readMultiByte(5, "utf-8"));
		Assert.raises(function() byteArray.readMultiByte(1, "utf-8"), EOFError);
	}

	public function test_writeUTF_limit()
	{
		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;
		byteArray.writeUTF("hi");

		assertBytes([0, 2, 104, 105], byteArray);

		byteArray = new ByteArray();
		byteArray.writeUTF(StringTools.rpad("", "a", 65535));

		Assert.equals(65537, byteArray.length);

		byteArray.position = 0;

		Assert.equals(65535, byteArray.readUTF().length);

		byteArray = new ByteArray();

		Assert.raises(function() byteArray.writeUTF(StringTools.rpad("", "a", 65536)), RangeError);
		Assert.equals(0, byteArray.length);
	}

	public function test_writeBytes_empty()
	{
		var byteArray = bytesOf([1, 2]);
		byteArray.position = 10;
		byteArray.writeBytes(new ByteArray());

		Assert.equals(2, byteArray.length);
		Assert.equals(10, byteArray.position);

		// with a length and an offset
		byteArray = new ByteArray();
		byteArray.writeBytes(bytesOf([1, 2, 3, 4, 5]), 1, 3);

		assertBytes([2, 3, 4], byteArray);
		Assert.equals(3, byteArray.position);

		byteArray.writeBytes(bytesOf([7, 8, 9]), 1);

		assertBytes([2, 3, 4, 8, 9], byteArray);
		Assert.equals(5, byteArray.position);
	}

	public function test_readWriteFloat_bytes()
	{
		// 3.14159274 is 0x40490FDB, 1.5 is 0x3FC00000 and -2.5 is 0xC0200000
		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;
		byteArray.writeFloat(1.5);
		byteArray.writeFloat(-2.5);
		byteArray.writeFloat(3.14159274);

		assertBytes([0x3F, 0xC0, 0, 0, 0xC0, 0x20, 0, 0, 0x40, 0x49, 0x0F, 0xDB], byteArray);

		byteArray.position = 0;

		Assert.equals(1.5, byteArray.readFloat());
		Assert.equals(-2.5, byteArray.readFloat());
		Assert.floatEquals(3.14159274, byteArray.readFloat(), 0.00000001);
		Assert.equals(12, byteArray.position);
		Assert.raises(function() byteArray.readFloat(), EOFError);

		byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;
		byteArray.writeFloat(1.5);
		byteArray.writeFloat(-2.5);
		byteArray.writeFloat(3.14159274);

		assertBytes([0, 0, 0xC0, 0x3F, 0, 0, 0x20, 0xC0, 0xDB, 0x0F, 0x49, 0x40], byteArray);

		byteArray.position = 0;

		Assert.equals(1.5, byteArray.readFloat());
		Assert.equals(-2.5, byteArray.readFloat());
		Assert.floatEquals(3.14159274, byteArray.readFloat(), 0.00000001);
		Assert.equals(12, byteArray.position);
		Assert.raises(function() byteArray.readFloat(), EOFError);

		// reading from the bytes, with the byte order set after writing
		byteArray = bytesOf([0x40, 0x49, 0x0F, 0xDB]);
		byteArray.endian = BIG_ENDIAN;

		Assert.floatEquals(3.14159274, byteArray.readFloat(), 0.00000001);

		byteArray.position = 0;
		byteArray.endian = LITTLE_ENDIAN;

		Assert.floatEquals(-4.03314608963584e+16, byteArray.readFloat(), 1e+6);

		// not enough bytes
		byteArray = bytesOf([0, 0, 0]);
		byteArray.endian = LITTLE_ENDIAN;
		Assert.raises(function() byteArray.readFloat(), EOFError);
		Assert.equals(0, byteArray.position);
		byteArray.endian = BIG_ENDIAN;
		Assert.raises(function() byteArray.readFloat(), EOFError);
	}

	public function test_readWriteDouble_bytes()
	{
		// Math.PI is 0x400921FB54442D18 and 1.5 is 0x3FF8000000000000
		var pi = [0x40, 0x09, 0x21, 0xFB, 0x54, 0x44, 0x2D, 0x18];
		var one_and_a_half = [0x3F, 0xF8, 0, 0, 0, 0, 0, 0];

		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;
		byteArray.writeDouble(Math.PI);
		byteArray.writeDouble(1.5);

		assertBytes(pi.concat(one_and_a_half), byteArray);

		byteArray.position = 0;

		Assert.equals(Math.PI, byteArray.readDouble());
		Assert.equals(1.5, byteArray.readDouble());
		Assert.equals(16, byteArray.position);
		Assert.raises(function() byteArray.readDouble(), EOFError);

		var reversed = pi.copy();
		reversed.reverse();
		var reversed2 = one_and_a_half.copy();
		reversed2.reverse();

		byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;
		byteArray.writeDouble(Math.PI);
		byteArray.writeDouble(1.5);

		assertBytes(reversed.concat(reversed2), byteArray);

		byteArray.position = 0;

		Assert.equals(Math.PI, byteArray.readDouble());
		Assert.equals(1.5, byteArray.readDouble());
		Assert.equals(16, byteArray.position);
		Assert.raises(function() byteArray.readDouble(), EOFError);

		// not enough bytes
		byteArray = bytesOf([0, 0, 0, 0, 0, 0, 0]);
		byteArray.endian = LITTLE_ENDIAN;
		Assert.raises(function() byteArray.readDouble(), EOFError);
		Assert.equals(0, byteArray.position);
		byteArray.endian = BIG_ENDIAN;
		Assert.raises(function() byteArray.readDouble(), EOFError);
	}

	public function test_readWriteUnsignedInt_bytes()
	{
		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;
		byteArray.writeUnsignedInt(0x12345678);

		assertBytes([0x12, 0x34, 0x56, 0x78], byteArray);

		byteArray.position = 0;

		Assert.equals(0x12345678, byteArray.readUnsignedInt());
		Assert.equals(4, byteArray.position);

		byteArray.position = 0;
		byteArray.endian = LITTLE_ENDIAN;

		Assert.equals(0x78563412, byteArray.readUnsignedInt());

		byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;
		byteArray.writeUnsignedInt(0x12345678);

		assertBytes([0x78, 0x56, 0x34, 0x12], byteArray);

		byteArray.position = 0;

		Assert.equals(0x12345678, byteArray.readUnsignedInt());
		Assert.raises(function() byteArray.readUnsignedInt(), EOFError);
	}

	public function test_readWriteInt64()
	{
		var value = Int64.make(0x01020304, 0x05060708);

		var byteArray = new ByteArray();
		byteArray.endian = BIG_ENDIAN;
		byteArray.writeInt64(value);

		assertBytes([1, 2, 3, 4, 5, 6, 7, 8], byteArray);

		byteArray.position = 0;
		var result = byteArray.readInt64();

		Assert.equals(0x01020304, result.high);
		Assert.equals(0x05060708, result.low);
		Assert.equals(8, byteArray.position);

		byteArray = new ByteArray();
		byteArray.endian = LITTLE_ENDIAN;
		byteArray.writeInt64(value);

		assertBytes([8, 7, 6, 5, 4, 3, 2, 1], byteArray);

		byteArray.position = 0;
		result = byteArray.readInt64();

		Assert.equals(0x01020304, result.high);
		Assert.equals(0x05060708, result.low);
		Assert.equals(8, byteArray.position);

		// reading the eight bytes, and not one more
		Assert.raises(function() byteArray.readInt64(), EOFError);

		byteArray = bytesOf([1, 2, 3, 4, 5, 6, 7]);

		Assert.raises(function() byteArray.readInt64(), EOFError);
		Assert.equals(0, byteArray.position);

		byteArray.position = 1;
		Assert.raises(function() byteArray.readInt64(), EOFError);
		Assert.equals(1, byteArray.position);
	}

	public function test_compress_uncompress_roundtrip()
	{
		var values = [for (i in 0...100) i % 7];

		for (algorithm in [CompressionAlgorithm.ZLIB, CompressionAlgorithm.DEFLATE])
		{
			var byteArray = bytesOf(values);
			byteArray.compress(algorithm);

			Assert.isTrue(byteArray.length > 0);
			Assert.isTrue((byteArray.length : Int) < values.length);
			Assert.equals(byteArray.length, byteArray.position);

			byteArray.uncompress(algorithm);

			assertBytes(values, byteArray);
			Assert.equals(0, byteArray.position);
		}

		var byteArray = bytesOf(values);
		byteArray.deflate();
		Assert.isTrue((byteArray.length : Int) < values.length);
		byteArray.inflate();

		assertBytes(values, byteArray);
		Assert.equals(0, byteArray.position);

		// ZLIB is the default
		byteArray = bytesOf(values);
		byteArray.compress();
		byteArray.uncompress(ZLIB);

		assertBytes(values, byteArray);
	}

	// The exact bytes are Lime's zlib output, which Flash's needn't match
	#if !flash
	public function test_compress_zlib_bytes()
	{
		var byteArray = bytesOf([100, 100, 100, 100]);
		byteArray.compress();

		// the zlib header, then the deflated data and the Adler-32 checksum
		// (the second header byte depends on the compression level)
		Assert.equals(12, byteArray.length);
		Assert.equals(120, byteArray[0]);

		var expected = [75, 73, 73, 73, 1, 0, 3, 236, 1, 145];
		for (i in 0...expected.length)
		{
			Assert.equals(expected[i], byteArray[i + 2]);
		}

		byteArray.uncompress();

		assertBytes([100, 100, 100, 100], byteArray);
	}
	#end

	public function test_writeObject_ByteArray()
	{
		var byteArray = new ByteArray();
		byteArray.objectEncoding = AMF3;
		byteArray.writeObject(bytesOf([1, 2, 3]));
		byteArray.position = 0;

		var result:ByteArray = byteArray.readObject();

		assertBytes([1, 2, 3], result);
	}
}

private class TestExternal implements IExternalizable
{
	public var bool:Bool;
	public var double:Float;
	public var string:String;

	public function new() {}

	public function readExternal(input:IDataInput)
	{
		bool = input.readBoolean();
		double = input.readDouble();
		string = input.readUTF();
	}

	public function writeExternal(output:IDataOutput)
	{
		output.writeBoolean(bool);
		output.writeDouble(double);
		output.writeUTF(string);
	}
}

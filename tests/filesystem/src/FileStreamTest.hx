package;

import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
#if (haxe4 && (sys || air))
import openfl.filesystem.File;
import openfl.filesystem.FileStream;
import openfl.net.ObjectEncoding;
import openfl.utils.ByteArray;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

class FileStreamTest extends Test
{
	#if (haxe4 && (sys || air))
	private var assetsDirectory:File;
	private var writableDirectory:File;

	public function setup():Void
	{
		#if (tools || air)
		assetsDirectory = File.applicationDirectory.resolvePath("assets");
		writableDirectory = File.applicationStorageDirectory.resolvePath("writable");
		#else
		assetsDirectory = File.workingDirectory.resolvePath("assets");
		writableDirectory = File.workingDirectory.resolvePath("writable");
		#end
		if (!writableDirectory.exists)
		{
			writableDirectory.createDirectory();
		}
		Assert.isTrue(assetsDirectory.exists);
		Assert.isTrue(assetsDirectory.isDirectory);
		Assert.isTrue(writableDirectory.exists);
		Assert.isTrue(writableDirectory.isDirectory);

		for (file in writableDirectory.getDirectoryListing())
		{
			if (file.exists)
			{
				try
				{
					if (file.isDirectory)
					{
						file.deleteDirectory(true);
					}
					else
					{
						file.deleteFile();
					}
				}
				catch (e:Dynamic) {}
			}
		}
	}

	public function teardown()
	{
		assetsDirectory = null;
		writableDirectory.deleteDirectory(true);
		writableDirectory = null;
	}

	public function test_readText()
	{
		var file = assetsDirectory.resolvePath("asset.txt");
		Assert.isTrue(file.exists);

		var readStream = new FileStream();
		readStream.open(file, READ);
		var contentsRead = readStream.readUTFBytes(readStream.bytesAvailable);
		readStream.close();

		Assert.equals("this is a text file", contentsRead);
	}

	@:timeout(20000)
	public function test_readText_async(async:Async)
	{
		var file = assetsDirectory.resolvePath("asset.txt");
		Assert.isTrue(file.exists);

		var readStream = new FileStream();
		readStream.addEventListener(Event.COMPLETE, function(event:Event):Void
		{
			if (async.timedOut)
			{
				readStream.close();
				return;
			}
			var contentsRead = readStream.readUTFBytes(readStream.bytesAvailable);
			Assert.equals("this is a text file", contentsRead);
			readStream.close();
			async.done();
		});
		readStream.openAsync(file, READ);
	}

	public function test_writeText()
	{
		var file = writableDirectory.resolvePath("write-test.txt");

		var contentsToWrite = "hello world";

		var writeStream = new FileStream();
		writeStream.open(file, WRITE);
		writeStream.writeUTFBytes(contentsToWrite);
		writeStream.close();

		Assert.isTrue(file.exists);

		var readStream = new FileStream();
		readStream.open(file, READ);
		var contentsRead = readStream.readUTFBytes(contentsToWrite.length);
		readStream.close();

		Assert.equals(contentsToWrite, contentsRead);
	}

	public function test_writeNothing()
	{
		var file = writableDirectory.resolvePath("write-nothing-test.txt");

		var writeStream = new FileStream();
		writeStream.open(file, WRITE);
		writeStream.writeBytes(new ByteArray());
		writeStream.writeUTFBytes("a");
		writeStream.writeBytes(new ByteArray());
		writeStream.writeUTFBytes("");
		writeStream.writeMultiByte("", "utf-8");
		writeStream.writeUTFBytes("b");
		writeStream.close();

		var readStream = new FileStream();
		readStream.open(file, READ);
		var contentsRead = readStream.readUTFBytes(readStream.bytesAvailable);
		readStream.close();

		Assert.equals("ab", contentsRead);
	}

	@:timeout(20000)
	public function test_writeNothing_async(async:Async)
	{
		var file = writableDirectory.resolvePath("write-nothing-async-test.txt");

		var errors = 0;
		var writeStream = new FileStream();
		writeStream.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent):Void
		{
			errors++;
		});
		writeStream.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.equals(0, errors);
			Assert.isTrue(file.exists);
			Assert.equals(0, Std.int(file.size));
			async.done();
		});
		writeStream.openAsync(file, WRITE);
		writeStream.writeBytes(new ByteArray());
		writeStream.close();
	}

	// StringTools.rpad() takes a second and more for strings as long as these in C++
	private function repeat(text:String, times:Int):String
	{
		return [for (i in 0...times) text].join("");
	}

	// the bytes that the tests of the write methods expect are those that AIR 32 writes

	private function readHex(file:File):String
	{
		var stream = new FileStream();
		stream.open(file, READ);
		var hex = new StringBuf();
		while (stream.bytesAvailable > 0)
		{
			hex.add(StringTools.hex(stream.readUnsignedByte(), 2).toLowerCase());
		}
		stream.close();
		return hex.toString();
	}

	public function test_writeUTF()
	{
		var file = writableDirectory.resolvePath("write-utf-test.bin");

		var stream = new FileStream();
		stream.open(file, WRITE);
		stream.writeUTF("a\u00e9b");
		stream.writeUTF("");
		stream.writeUTF("\u20ac");
		stream.endian = LITTLE_ENDIAN;
		stream.writeUTF("a\u00e9b");
		Assert.equals(19, Std.int(stream.position));
		stream.close();

		Assert.equals("000461c3a962" + "0000" + "0003e282ac" + "040061c3a962", readHex(file));

		stream = new FileStream();
		stream.open(file, READ);
		Assert.equals("a\u00e9b", stream.readUTF());
		Assert.equals("", stream.readUTF());
		Assert.equals("\u20ac", stream.readUTF());
		stream.endian = LITTLE_ENDIAN;
		Assert.equals("a\u00e9b", stream.readUTF());
		stream.close();
	}

	public function test_writeUTF_longStrings()
	{
		var file = writableDirectory.resolvePath("write-utf-long-test.bin");

		// the longest have 65535 bytes, the last one in half as many characters
		for (text in [
			repeat("a", 32768),
			repeat("a", 65535),
			repeat("\u00e9", 32767) + "a"
		])
		{
			var stream = new FileStream();
			stream.open(file, WRITE);
			stream.writeUTF(text);
			stream.close();

			stream = new FileStream();
			stream.open(file, READ);
			var length:Int = stream.readUnsignedShort();
			Assert.equals(length, (stream.bytesAvailable : Int));
			stream.position = 0;
			Assert.isTrue(stream.readUTF() == text);
			stream.close();
		}
	}

	public function test_writeUTF_tooLong()
	{
		var file = writableDirectory.resolvePath("write-utf-too-long-test.bin");

		var stream = new FileStream();
		stream.open(file, WRITE);
		Assert.raises(function() stream.writeUTF(repeat("a", 65536)), RangeError);
		Assert.raises(function() stream.writeUTF(repeat("\u00e9", 32768)), RangeError);
		// nothing of them is written
		Assert.equals(0, Std.int(stream.position));
		stream.writeUTF("a");
		stream.close();

		Assert.equals("000161", readHex(file));
	}

	@:timeout(20000)
	public function test_writeUTF_tooLong_async(async:Async)
	{
		var file = writableDirectory.resolvePath("write-utf-too-long-async-test.bin");

		var stream = new FileStream();
		stream.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.equals("6162", readHex(file));
			async.done();
		});
		stream.openAsync(file, WRITE);
		Assert.raises(function() stream.writeUTF(repeat("a", 65536)), RangeError);
		stream.writeUTFBytes("ab");
		stream.close();
	}

	public function test_writeIntegers()
	{
		var file = writableDirectory.resolvePath("write-integers-test.bin");

		var stream = new FileStream();
		stream.open(file, WRITE);
		stream.writeBoolean(false);
		stream.writeBoolean(true);
		// only the low 8 bits count
		for (value in [127, 128, 255, 256, 300, -1, -128, -129])
		{
			stream.writeByte(value);
		}
		// only the low 16 bits count
		for (value in [32767, 32768, 40000, 65535, 65536, 70000, -1, -32768, -32769, -40000])
		{
			stream.writeShort(value);
		}
		stream.close();

		Assert.equals("0001" + "7f80ff002cff807f" + "7fff80009c40ffff00001170ffff80007fff63c0", readHex(file));
	}

	#if !flash
	public function test_objects_json()
	{
		var file = writableDirectory.resolvePath("objects-json.bin");
		var long = repeat("a", 40000);

		var stream = new FileStream();
		stream.objectEncoding = JSON;
		stream.open(file, WRITE);
		stream.writeObject("a\u00e9b");
		stream.writeObject(long);
		Assert.raises(function() stream.writeObject(repeat("a", 65536)), RangeError);
		stream.writeObject(2);
		stream.close();

		stream = new FileStream();
		stream.objectEncoding = JSON;
		stream.open(file, READ);
		Assert.equals("a\u00e9b", stream.readObject());
		Assert.isTrue(stream.readObject() == long);
		Assert.equals(2, stream.readObject());
		stream.close();
	}

	@:timeout(20000)
	public function test_objects_json_tooLong_async(async:Async)
	{
		var file = writableDirectory.resolvePath("objects-json-async.bin");

		var stream = new FileStream();
		stream.objectEncoding = JSON;
		stream.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.equals("6162", readHex(file));
			async.done();
		});
		stream.openAsync(file, WRITE);
		Assert.raises(function() stream.writeObject(repeat("a", 65536)), RangeError);
		stream.writeUTFBytes("ab");
		stream.close();
	}
	#end

	public function test_multiByte()
	{
		var file = writableDirectory.resolvePath("multi-byte.txt");

		// a, e with an acute accent and the euro sign
		var text = new ByteArray();
		for (value in [0x61, 0xC3, 0xA9, 0xE2, 0x82, 0xAC])
		{
			text.writeByte(value);
		}
		text.position = 0;
		var contents = text.readUTFBytes(text.length);

		var stream = new FileStream();
		stream.open(file, WRITE);
		stream.writeMultiByte(contents, "windows-1252");
		stream.writeMultiByte("", "windows-1252");
		stream.writeMultiByte(contents, "utf-8");
		stream.writeMultiByte(contents, "us-ascii");
		#if !flash
		// Flash throws an error for null, which has always been UTF-8 in OpenFL
		stream.writeMultiByte(contents, null);
		#end
		stream.close();

		stream = new FileStream();
		stream.open(file, READ);
		Assert.equals(#if flash 12 #else 18 #end, stream.bytesAvailable);
		Assert.equals(contents, stream.readMultiByte(3, "windows-1252"));
		Assert.equals(contents, stream.readMultiByte(6, "utf-8"));
		Assert.equals("ae?", stream.readMultiByte(3, "us-ascii"));
		#if !flash
		Assert.equals(contents, stream.readMultiByte(6, null));
		#end
		stream.position = 1;
		Assert.equals(0xE9, stream.readUnsignedByte());
		Assert.equals(0x80, stream.readUnsignedByte());
		stream.close();
	}

	public function test_objects()
	{
		var file = writableDirectory.resolvePath("objects.bin");
		for (encoding in [ObjectEncoding.AMF3, ObjectEncoding.AMF0])
		{
			var writeStream = new FileStream();
			writeStream.objectEncoding = encoding;
			writeStream.open(file, WRITE);
			writeStream.endian = LITTLE_ENDIAN;
			writeStream.writeInt(1);
			writeStream.writeObject({a: 1.5});
			writeStream.writeObject("abc");
			writeStream.writeInt(2);
			writeStream.close();
			// the bytes that AIR 32 writes for these
			Assert.equals(encoding == AMF3 ? 4 + 15 + 5 + 4 : 4 + 16 + 6 + 4, Std.int(file.size));

			// an object ends where the next one starts
			var readStream = new FileStream();
			readStream.objectEncoding = encoding;
			readStream.open(file, READ);
			readStream.endian = LITTLE_ENDIAN;
			Assert.equals(1, readStream.readInt());
			Assert.equals(1.5, readStream.readObject().a);
			Assert.equals("abc", readStream.readObject());
			Assert.equals(4, (readStream.bytesAvailable : Int));
			Assert.equals(2, readStream.readInt());
			readStream.close();
		}
	}

	public function test_readMultiBytePastTheEnd()
	{
		var file = writableDirectory.resolvePath("read-multi-byte-test.txt");
		var stream = new FileStream();
		stream.open(file, WRITE);
		stream.writeUTFBytes("hello");
		stream.close();

		stream = new FileStream();
		stream.open(file, READ);
		Assert.equals("hello", stream.readMultiByte(5, "utf-8"));
		stream.position = 0;
		var thrown = false;
		try
		{
			stream.readMultiByte(9, "utf-8");
		}
		catch (e:Dynamic)
		{
			thrown = true;
		}
		Assert.isTrue(thrown);
		stream.close();
	}
	#else
	public function test_test()
	{
		Assert.pass();
	}
	#end
}

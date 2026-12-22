package;

import openfl.events.Event;
#if (haxe4 && (sys || air))
import openfl.filesystem.File;
import openfl.filesystem.FileStream;
import openfl.net.ObjectEncoding;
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

	@:timeout(2000)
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
	#else
	public function test_test()
	{
		Assert.pass();
	}
	#end
}

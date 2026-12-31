package;

import openfl.errors.EOFError;
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.TimerEvent;
import openfl.net.ObjectEncoding;
import openfl.net.URLLoader;
import openfl.net.URLLoaderDataFormat;
import openfl.net.URLRequest;
import openfl.net.URLStream;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils.Timer;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class URLStreamTest extends Test
{
	private static inline var DIGEST:String = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

	// AIR keeps a file open for a while after it was loaded
	private static var nextFile:Int = 0;

	// AIR collects what nothing refers to while it loads
	private var stream:URLStream;
	private var loader:URLLoader;
	private var timer:Timer;

	public function setup()
	{
		stream = new URLStream();
	}

	public function teardown()
	{
		if (stream.connected) stream.close();
	}

	// time enough for an event that must not come
	private function later(call:Void->Void):Void
	{
		timer = new Timer(200, 1);
		timer.addEventListener(TimerEvent.TIMER, function(_) call());
		timer.start();
	}

	// Older versions of Haxe leave out the reading of a property whose value nobody takes
	private static function read(value:Dynamic):Void {}

	private function errorID(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Error)
		{
			return e.errorID;
		}
		return 0;
	}

	// what the file that is loaded holds
	private function createData():ByteArray
	{
		var data = new ByteArray();
		data.endian = Endian.BIG_ENDIAN;
		data.writeByte(-2);
		data.writeBoolean(true);
		data.writeShort(-3);
		data.writeInt(0x01020304);
		data.writeFloat(1.5);
		data.writeDouble(2.5);
		data.writeUTF("é");
		data.writeUTFBytes("abc");
		data.objectEncoding = ObjectEncoding.AMF0;
		data.writeObject({a: 1});
		data.writeInt(-1);
		return data;
	}

	// null where nothing can be loaded, as in a program that is no application
	private function createURL():String
	{
		#if (js && html5)
		var data = createData();
		var bytes = haxe.io.Bytes.alloc(data.length);
		for (i in 0...data.length)
		{
			bytes.set(i, data[i]);
		}
		return "data:application/octet-stream;base64," + haxe.crypto.Base64.encode(bytes);
		#else
		if (openfl.Lib.application == null && #if flash false #else true #end) return null;
		var file = openfl.filesystem.File.applicationStorageDirectory.resolvePath("urlstream" + (nextFile++) + ".bin");
		#if flash
		var fileStream = new openfl.filesystem.FileStream();
		fileStream.open(file, openfl.filesystem.FileMode.WRITE);
		fileStream.writeBytes(createData());
		fileStream.close();
		return file.url;
		#else
		var data = createData();
		sys.FileSystem.createDirectory(file.parent.nativePath);
		var output = sys.io.File.write(file.nativePath, true);
		output.writeFullBytes(data, 0, data.length);
		output.close();
		return file.nativePath;
		#end
		#end
	}

	public function test_new_()
	{
		Assert.isFalse(stream.connected);
		Assert.isFalse(stream.diskCacheEnabled);
		Assert.equals(0.0, stream.length);
		Assert.equals(0.0, stream.position);
		Assert.equals(Endian.BIG_ENDIAN, stream.endian);
		stream.endian = Endian.LITTLE_ENDIAN;
		Assert.equals(Endian.LITTLE_ENDIAN, stream.endian);
	}

	public function test_position()
	{
		stream.position = 5;
		Assert.equals(0.0, stream.position);
	}

	public function test_stop()
	{
		stream.stop();
		Assert.isFalse(stream.connected);
	}

	public function test_not_connected()
	{
		#if flash
		Assert.equals(2029, errorID(function() stream.close()));
		Assert.equals(2029, errorID(function() read(stream.bytesAvailable)));
		Assert.equals(2029, errorID(function() stream.readObject()));
		#else
		// These three have never thrown an error in OpenFL
		stream.close();
		Assert.isFalse(stream.connected);
		Assert.equals(0, (stream.bytesAvailable : Int));
		Assert.isNull(stream.readObject());
		#end
		Assert.equals(2029, errorID(function() stream.readBoolean()));
		Assert.equals(2029, errorID(function() stream.readByte()));
		Assert.equals(2029, errorID(function() stream.readBytes(new ByteArray())));
		Assert.equals(2029, errorID(function() stream.readDouble()));
		Assert.equals(2029, errorID(function() stream.readFloat()));
		Assert.equals(2029, errorID(function() stream.readInt()));
		Assert.equals(2029, errorID(function() stream.readMultiByte(1, "utf-8")));
		Assert.equals(2029, errorID(function() stream.readShort()));
		Assert.equals(2029, errorID(function() stream.readUnsignedByte()));
		Assert.equals(2029, errorID(function() stream.readUnsignedInt()));
		Assert.equals(2029, errorID(function() stream.readUnsignedShort()));
		Assert.equals(2029, errorID(function() stream.readUTF()));
		Assert.equals(2029, errorID(function() stream.readUTFBytes(1)));
		Assert.raises(function() stream.readByte(), IOError);
	}

	public function test_load_null()
	{
		Assert.raises(function() stream.load(null), TypeError);
		#if flash
		Assert.raises(function() stream.load(new URLRequest()), TypeError);
		#end
		Assert.isFalse(stream.connected);
	}

	#if !flash
	@:timeout(5000)
	public function test_load_noURL(async:Async)
	{
		// Flash throws an error, and OpenFL says that it cannot be loaded, as it always has
		if (createURL() == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		stream.addEventListener(Event.COMPLETE, function(event) Assert.fail("complete"));
		stream.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent)
		{
			Assert.equals(stream, event.target);
			Assert.equals(0, (stream.bytesAvailable : Int));
			async.done();
		});
		stream.load(new URLRequest());
	}

	@:timeout(5000)
	public function test_close_before_data(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		stream.addEventListener(Event.COMPLETE, function(event) Assert.fail("complete"));
		stream.addEventListener(IOErrorEvent.IO_ERROR, function(event) Assert.fail("ioError"));
		stream.load(new URLRequest(url));
		stream.close();
		Assert.isFalse(stream.connected);
		Assert.equals(0, (stream.bytesAvailable : Int));
		Assert.isNull(stream.readObject());
		Assert.equals(2029, errorID(function() stream.readByte()));
		later(function() async.done());
	}

	@:timeout(5000)
	public function test_close_with_data(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		stream.addEventListener(Event.COMPLETE, function(event)
		{
			Assert.equals(-2, stream.readByte());
			Assert.isTrue(stream.bytesAvailable > 0);
			stream.close();
			Assert.isFalse(stream.connected);
			Assert.equals(0, (stream.bytesAvailable : Int));
			Assert.isNull(stream.readObject());
			Assert.equals(2029, errorID(function() stream.readByte()));
			stream.close();
			async.done();
		});
		stream.load(new URLRequest(url));
	}
	#end

	@:timeout(5000)
	public function test_load(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var length:Int = createData().length;
		var events:Array<String> = [];
		var received = -1;
		stream.addEventListener(Event.OPEN, function(event) events.push(event.type));
		stream.addEventListener(ProgressEvent.PROGRESS, function(event:ProgressEvent)
		{
			if (events[events.length - 1] != event.type) events.push(event.type);
			Assert.isTrue(stream.connected);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			received = Std.int(event.bytesLoaded);
		});
		stream.addEventListener(IOErrorEvent.IO_ERROR, function(event)
		{
			Assert.fail(event.text);
			async.done();
		});
		stream.addEventListener(Event.COMPLETE, function(event)
		{
			Assert.equals("open,progress", events.join(","));
			Assert.equals(length, received);
			Assert.equals(stream, event.target);
			Assert.isTrue(stream.connected);
			Assert.isFalse(stream.diskCacheEnabled);
			Assert.equals(0.0, stream.length);
			Assert.equals(length, (stream.bytesAvailable : Int));

			Assert.equals(-2, stream.readByte());
			Assert.isTrue(stream.readBoolean());
			Assert.equals(0.0, stream.position);
			Assert.equals(length - 2, (stream.bytesAvailable : Int));
			stream.position = 0;
			stream.stop();
			Assert.equals(-3, stream.readShort());
			Assert.equals(0x01020304, stream.readInt());
			Assert.equals(1.5, stream.readFloat());
			Assert.equals(2.5, stream.readDouble());
			Assert.equals("é", stream.readUTF());
			Assert.equals("abc", stream.readUTFBytes(3));
			stream.objectEncoding = ObjectEncoding.AMF0;
			Assert.equals(1, stream.readObject().a);
			Assert.equals(-1, stream.readInt());
			Assert.equals(0, (stream.bytesAvailable : Int));
			Assert.raises(function() stream.readByte(), EOFError);

			#if flash
			stream.close();
			Assert.isFalse(stream.connected);
			Assert.equals(2029, errorID(function() stream.readByte()));
			Assert.equals(2029, errorID(function() stream.close()));
			#else
			stream.close();
			Assert.isFalse(stream.connected);
			Assert.equals(2029, errorID(function() stream.readByte()));
			stream.close();
			Assert.isNull(stream.readObject());
			#end
			async.done();
		});

		stream.load(new URLRequest(url));
		Assert.isTrue(stream.connected);
		Assert.equals(0, (stream.bytesAvailable : Int));
		Assert.raises(function() stream.readByte(), EOFError);
	}

	@:timeout(5000)
	public function test_load_endian(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		stream.endian = Endian.LITTLE_ENDIAN;
		stream.addEventListener(Event.COMPLETE, function(event)
		{
			Assert.equals(Endian.LITTLE_ENDIAN, stream.endian);
			var bytes = new ByteArray();
			stream.readBytes(bytes, 0, 4);
			Assert.equals(4, (bytes.length : Int));
			Assert.equals(0x04030201, stream.readInt());
			stream.endian = Endian.BIG_ENDIAN;
			Assert.equals(1.5, stream.readFloat());
			async.done();
		});
		stream.load(new URLRequest(url));
	}

	@:timeout(5000)
	public function test_load_again(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var count = 0;
		stream.addEventListener(Event.COMPLETE, function(event)
		{
			count++;
			Assert.equals(-2, stream.readByte());
			if (count == 1)
			{
				stream.load(new URLRequest(url));
				Assert.isTrue(stream.connected);
				Assert.equals(0, (stream.bytesAvailable : Int));
			}
			else if (count == 2)
			{
				later(function()
				{
					Assert.equals(2, count);
					async.done();
				});
			}
		});
		// only the second of these two is heard of
		stream.load(new URLRequest(url));
		stream.load(new URLRequest(url));
	}

	@:timeout(5000)
	public function test_useRedirectedURL_after_load(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var source = new URLRequest(url);
		var request = new URLRequest("http://www.example.com/a");
		stream.addEventListener(Event.COMPLETE, function(event)
		{
			request.useRedirectedURL(source);
			Assert.equals("http://www.example.com/a", request.url);
			request.useRedirectedURL(source, true, "a", "b");
			Assert.equals("http://www.example.com/a", request.url);
			async.done();
		});
		stream.load(source);
		Assert.equals(2037, errorID(function() request.useRedirectedURL(source)));
	}

	@:timeout(5000)
	public function test_load_digest(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var request = new URLRequest(url);
		request.digest = DIGEST;
		stream.addEventListener(Event.COMPLETE, function(event) Assert.fail("complete"));
		stream.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent)
		{
			Assert.equals("Error #2046: The loaded file did not have a valid signature.", event.text);
			Assert.equals(2046, event.errorID);
			Assert.isTrue(stream.connected);
			Assert.equals(0, (stream.bytesAvailable : Int));
			// it was loaded all the same
			Assert.equals(0, errorID(function() new URLRequest("a").useRedirectedURL(request)));
			later(function() async.done());
		});
		stream.load(request);
	}

	@:timeout(5000)
	public function test_loader_digest(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var request = new URLRequest(url);
		request.digest = DIGEST;
		loader = new URLLoader();
		loader.dataFormat = URLLoaderDataFormat.TEXT;
		loader.addEventListener(Event.COMPLETE, function(event) Assert.fail("complete"));
		loader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent)
		{
			Assert.equals(2046, event.errorID);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.isNull(loader.data);
			later(function() async.done());
		});
		loader.load(request);
	}

	@:timeout(5000)
	public function test_loader_text(async:Async)
	{
		var url = createURL();
		if (url == null)
		{
			async.done();
			Assert.pass();
			return;
		}

		var request = new URLRequest(url);
		loader = new URLLoader();
		loader.addEventListener(Event.COMPLETE, function(event)
		{
			Assert.notNull(loader.data);
			var other = new URLRequest("a");
			other.useRedirectedURL(request);
			Assert.equals("a", other.url);
			async.done();
		});
		loader.load(request);
	}

	#if !flash
	public function test_load_inStatusListener()
	{
		// A URLLoader that has come to its end tells of the status and then goes on
		for (last in ([Event.COMPLETE, IOErrorEvent.IO_ERROR] : Array<String>))
		{
			var stream = new URLStream();
			var log = [];
			var tried = false;
			stream.addEventListener(HTTPStatusEvent.HTTP_STATUS, function(event:HTTPStatusEvent)
			{
				log.push("status " + event.status);
				if (tried) return;
				tried = true;
				stream.load(new URLRequest("second.bin"));
				// The real one finds nothing
				loaderOf(stream).close();
			});
			stream.addEventListener(Event.COMPLETE, function(_) log.push("complete " + stream.bytesAvailable));
			stream.addEventListener(IOErrorEvent.IO_ERROR, function(_) log.push("ioError"));

			stream.load(new URLRequest("first.bin"));
			if (log.length > 0)
			{
				// Without an Application, older Limes have ended both loads by now
				Assert.equals("status 0, status 0, ioError", log.join(", "));
				continue;
			}
			var first = loaderOf(stream);
			first.close();
			first.data = new ByteArray();
			first.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 404));
			first.dispatchEvent(new Event(last));
			Assert.equals("status 404", log.join(", "));

			var second = loaderOf(stream);
			var data = createData();
			data.position = 0;
			second.data = data;
			second.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 200));
			second.dispatchEvent(new Event(Event.COMPLETE));
			Assert.equals("status 404, status 200, complete " + createData().length, log.join(", "));
			stream.close();
		}
	}

	private static function loaderOf(stream:URLStream):URLLoader
	{
		return @:privateAccess stream.__loader;
	}
	#end
}

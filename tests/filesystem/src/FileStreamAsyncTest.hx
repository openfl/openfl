package;

#if (haxe4 && (sys || air))
import openfl.errors.EOFError;
import openfl.errors.IOError;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.OutputProgressEvent;
import openfl.events.ProgressEvent;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What Adobe's player gives for files that are opened by `openAsync()`.
**/
class FileStreamAsyncTest extends Test
{
	#if (haxe4 && (sys || air))
	private var directory:File;
	private var events:Array<String>;
	private var file:File;
	private var stream:FileStream;

	public function setup():Void
	{
		directory = File.createTempDirectory();
		events = [];
		file = directory.resolvePath("test.bin");
		stream = new FileStream();
		// It is so in Adobe's player without being told
		stream.endian = Endian.BIG_ENDIAN;
		stream.addEventListener(Event.CLOSE, function(_) events.push("close"));
		stream.addEventListener(Event.COMPLETE, function(_) events.push("complete"));
		stream.addEventListener(IOErrorEvent.IO_ERROR, function(e:IOErrorEvent) events.push("ioError " + e.errorID));
		stream.addEventListener(OutputProgressEvent.OUTPUT_PROGRESS,
			function(e:OutputProgressEvent) events.push("outputProgress " + e.bytesPending + "/" + e.bytesTotal));
	}

	public function teardown():Void
	{
		directory.deleteDirectory(true);
	}

	private function create(length:Int, ?of:File):Void
	{
		var bytes = new ByteArray();
		for (i in 0...length) bytes.writeByte(i + 1);
		var output = new FileStream();
		output.open(of == null ? file : of, FileMode.WRITE);
		if (length > 0) output.writeBytes(bytes);
		output.close();
	}

	private function content(?of:File):String
	{
		if (of == null) of = file;
		if (!of.exists) return null;
		var input = new FileStream();
		input.open(of, FileMode.READ);
		var bytes = new ByteArray();
		input.readBytes(bytes);
		input.close();
		return [for (i in 0...bytes.length) StringTools.hex(bytes[i], 2)].join(" ");
	}

	/**
		Closes the stream and goes on when its last bytes are written.
	**/
	private function finish(async:Async, check:Void->Void):Void
	{
		stream.addEventListener(Event.CLOSE, function(_)
		{
			// the player still has the file open while it dispatches the event
			haxe.Timer.delay(function()
			{
				check();
				async.done();
			}, 200);
		});
		stream.close();
	}

	/**
		Goes on once it is so, or after ten seconds in which it was not.
	**/
	private function when(isSo:Void->Bool, then:Void->Void, tries:Int = 200):Void
	{
		if (isSo() || tries == 0) then();
		else haxe.Timer.delay(function() when(isSo, then, tries - 1), 50);
	}

	private function isOver(f:Void->Void):Bool
	{
		try
		{
			f();
		}
		catch (e:EOFError)
		{
			return e.errorID == 2030;
		}
		return false;
	}

	private function isClosed(f:Void->Void):Bool
	{
		try
		{
			f();
		}
		catch (e:IOError)
		{
			return e.errorID == 2029;
		}
		return false;
	}

	@:timeout(60000)
	public function test_endian(async:Async):Void
	{
		// Adobe's player has another order of bytes, but the files of programs were always written with this one
		var expected = #if flash "00 00 00 05 00 03 61 62 63 00 05" #else "05 00 00 00 03 00 61 62 63 05 00" #end;
		stream = new FileStream();
		stream.openAsync(file, FileMode.WRITE);
		stream.writeInt(5);
		stream.writeUTF("abc");
		stream.writeShort(5);

		stream.addEventListener(Event.CLOSE, function(_)
		{
			Assert.equals(expected, content());
			var input = new FileStream();
			input.addEventListener(Event.COMPLETE, function(_)
			{
				Assert.equals(5, input.readInt());
				Assert.equals("abc", input.readUTF());
				// what is told holds
				input.endian = #if flash Endian.LITTLE_ENDIAN #else Endian.BIG_ENDIAN #end;
				Assert.equals(5 << 8, input.readShort());
				input.close();
				haxe.Timer.delay(function() async.done(), 200);
			});
			input.openAsync(file, FileMode.READ);
		});
		stream.close();
	}

	#if !flash
	@:timeout(60000)
	public function test_read_locked(async:Async):Void
	{
		// The file can be opened but not read. It looked like an empty one
		if (File.separator != "\\")
		{
			Assert.pass();
			async.done();
			return;
		}

		create(5);
		var script = "$f = [IO.File]::Open('" + file.nativePath + "', 'Open', 'ReadWrite', 'ReadWrite'); $f.Lock(0, 5); 'locked'; [Console]::ReadLine()";
		var other = new sys.io.Process("powershell", ["-NoProfile", "-Command", script]);
		Assert.equals("locked", other.stdout.readLine());
		stream.openAsync(file, FileMode.READ);

		when(function() return events.length > 0, function()
		{
			Assert.equals("ioError 2038", events.join(","));
			var copy = directory.resolvePath("copy.bin");
			var ids = [];
			for (work in [function() file.copyTo(copy), function() file.moveTo(copy, true)])
			{
				try
				{
					work();
				}
				catch (e:IOError)
				{
					ids.push(e.errorID);
				}
			}
			Assert.equals("2038,2038", ids.join(","));
			Assert.isTrue(file.exists);
			Assert.isFalse(copy.exists);
			other.stdin.writeString("\n");
			other.stdin.close();
			other.exitCode();
			other.close();
			async.done();
		});
	}
	#end

	@:timeout(60000)
	public function test_read(async:Async):Void
	{
		create(10);
		stream.readAhead = 0;
		stream.openAsync(file, FileMode.READ);

		// nothing is there yet
		Assert.equals(0, (stream.bytesAvailable : Int));
		Assert.isTrue(isOver(function() stream.readByte()));
		var bytes = new ByteArray();
		stream.readBytes(bytes);
		Assert.equals(0, (bytes.length : Int));
		stream.readAhead = Math.POSITIVE_INFINITY;
		stream.position = 1;

		stream.addEventListener(Event.COMPLETE, function(_)
		{
			Assert.equals(9, (stream.bytesAvailable : Int));
			Assert.equals(0x02030405, stream.readInt());
			Assert.equals(5, Std.int(stream.position));
			Assert.isTrue(isOver(function() stream.readDouble()));
			Assert.equals(5, Std.int(stream.position));
			stream.readBytes(bytes, 1);
			Assert.equals(6, (bytes.length : Int));
			Assert.equals(6, bytes[1]);
			finish(async, function() Assert.equals("complete close", events.join(" ")));
		});
	}

	@:timeout(60000)
	public function test_read_empty(async:Async):Void
	{
		create(0);
		stream.addEventListener(ProgressEvent.PROGRESS, function(_) events.push("progress"));
		stream.addEventListener(Event.COMPLETE, function(_)
		{
			finish(async, function() Assert.equals("complete close", events.join(" ")));
		});
		stream.openAsync(file, FileMode.READ);
	}

	@:timeout(60000)
	public function test_read_missing(async:Async):Void
	{
		// nothing is thrown where somebody listens
		stream.openAsync(file, FileMode.READ);

		when(function() return events.length == 1, function()
		{
			Assert.equals("ioError 3003", events.join(","));
			Assert.isTrue(isClosed(function() stream.readByte()));
			stream.openAsync(directory, FileMode.UPDATE);

			when(function() return events.length == 2, function()
			{
				Assert.equals("ioError 3003,ioError 3006", events.join(","));
				async.done();
			});
		});
	}

	@:timeout(60000)
	public function test_write_folder(async:Async):Void
	{
		// what is written before the error is there is taken, and lost
		stream.openAsync(directory, FileMode.WRITE);
		stream.writeByte(1);

		when(function() return events.length == 1, function()
		{
			Assert.equals("ioError 3006", events.join(","));
			Assert.isTrue(isClosed(function() stream.writeByte(1)));
			async.done();
		});
	}

	#if !flash
	public function test_read_missing_noListener():Void
	{
		// As before it throws at once where nobody listens. In Flash that is an uncaught error
		var error:IOError = null;

		try
		{
			new FileStream().openAsync(file, FileMode.READ);
		}
		catch (e:IOError)
		{
			error = e;
		}

		Assert.notNull(error);
		if (error != null) Assert.equals(3003, error.errorID);
	}
	#end

	@:timeout(60000)
	public function test_read_readAhead(async:Async):Void
	{
		create(30000);
		stream.readAhead = 0;
		stream.openAsync(file, FileMode.READ);

		haxe.Timer.delay(function()
		{
			Assert.equals(0, (stream.bytesAvailable : Int));
			stream.readAhead = 9;
			stream.addEventListener(ProgressEvent.PROGRESS, function(_)
			{
				Assert.isTrue((stream.bytesAvailable : Int) > 0);
				events.push(null);
			});
			#if flash
			// it doesn't go on by itself when only readAhead is changed
			stream.position = 0;
			#end
			when(function() return events.length > 0, function()
			{
				haxe.Timer.delay(function()
				{
					// a block, and no more until something is read
					Assert.equals(8192, (stream.bytesAvailable : Int));
					Assert.equals(-1, events.indexOf("complete"));
					stream.readAhead = Math.POSITIVE_INFINITY;
					stream.readBytes(new ByteArray(), 0, 8190);

					when(function() return events.indexOf("complete") != -1, function()
					{
						Assert.equals(30000 - 8190, (stream.bytesAvailable : Int));
						Assert.equals("complete", events[events.length - 1]);
						finish(async, function() Assert.equals("close", events[events.length - 1]));
					});
				}, 200);
			});
		}, 200);
	}

	@:timeout(60000)
	public function test_close_atOnce(async:Async):Void
	{
		create(10);
		stream.openAsync(file, FileMode.READ);
		stream.addEventListener(Event.CLOSE, function(_)
		{
			haxe.Timer.delay(function()
			{
				Assert.equals("close", events.join(" "));
				async.done();
			}, 200);
		});
		stream.close();
		stream.close();
		Assert.isTrue(isClosed(function() stream.readByte()));
	}

	@:timeout(60000)
	public function test_openAgain(async:Async):Void
	{
		var other = directory.resolvePath("other.bin");
		create(10);
		create(1, other);
		stream.openAsync(file, FileMode.READ);
		stream.openAsync(other, FileMode.READ);

		var count = 0;
		stream.addEventListener(Event.COMPLETE, function(_)
		{
			if (++count == 1)
			{
				Assert.equals(1, (stream.bytesAvailable : Int));
				// in a listener, while the first is still at work
				stream.openAsync(file, FileMode.READ);
			}
			else
			{
				Assert.equals(10, (stream.bytesAvailable : Int));
				finish(async, function() Assert.equals("complete complete close", events.join(" ")));
			}
		});
	}

	@:timeout(60000)
	public function test_write_openAgain(async:Async):Void
	{
		// what was written goes into the first file, though the stream has another one now
		var other = directory.resolvePath("other.bin");
		stream.openAsync(file, FileMode.WRITE);
		stream.writeInt(5);
		stream.openAsync(other, FileMode.WRITE);
		stream.writeShort(6);

		finish(async, function()
		{
			Assert.equals("00 00 00 05", content());
			Assert.equals("00 06", content(other));
			Assert.equals("outputProgress 0/2,close", events.join(","));
		});
	}

	@:timeout(60000)
	public function test_write_position(async:Async):Void
	{
		stream.openAsync(file, FileMode.WRITE);
		stream.writeInt(0x01020304);
		Assert.equals(4, Std.int(stream.position));
		stream.position = 1;
		stream.writeByte(9);
		Assert.equals(2, Std.int(stream.position));
		stream.position = 6;
		stream.writeByte(7);

		finish(async, function()
		{
			Assert.equals("01 09 03 04 00 00 07", content());
			Assert.equals("outputProgress 0/6", events[events.length - 2]);
			Assert.equals("close", events[events.length - 1]);
		});
	}

	@:timeout(60000)
	public function test_write_joined(async:Async):Void
	{
		stream.openAsync(file, FileMode.WRITE);
		stream.endian = Endian.LITTLE_ENDIAN;
		stream.writeByte(1);
		stream.writeInt(2);

		finish(async, function()
		{
			Assert.equals("01 02 00 00 00", content());
			Assert.equals("outputProgress 0/5", events[events.length - 2]);
			Assert.equals("close", events[events.length - 1]);
		});
	}

	@:timeout(60000)
	public function test_write_truncate(async:Async):Void
	{
		stream.openAsync(file, FileMode.WRITE);
		stream.writeInt(0x01020304);
		stream.position = 2;
		stream.truncate();
		stream.writeByte(9);
		finish(async, function() Assert.equals("01 02 09", content()));
	}

	@:timeout(60000)
	public function test_append(async:Async):Void
	{
		create(2);
		stream.openAsync(file, FileMode.APPEND);
		Assert.equals(0, Std.int(stream.position));
		stream.writeByte(9);
		Assert.equals(0, Std.int(stream.position));
		stream.writeByte(8);
		finish(async, function() Assert.equals("01 02 09 08", content()));
	}

	@:timeout(60000)
	public function test_append_truncate(async:Async):Void
	{
		create(2);
		stream.openAsync(file, FileMode.APPEND);
		stream.writeByte(9);
		stream.truncate();
		finish(async, function() Assert.equals("01 02 09", content()));
	}

	@:timeout(60000)
	public function test_update(async:Async):Void
	{
		create(10);
		stream.openAsync(file, FileMode.UPDATE);
		stream.position = 1;
		stream.writeByte(9);

		var count = 0;
		stream.addEventListener(Event.COMPLETE, function(_)
		{
			if (++count > 1) return;

			Assert.equals(8, (stream.bytesAvailable : Int));
			stream.position = 0;
			// the player loads the file anew for another position
			haxe.Timer.delay(function()
			{
				Assert.equals(0x0109, stream.readShort());
				Assert.equals(3, stream.readByte());
				finish(async, function() Assert.equals("01 09 03 04 05 06 07 08 09 0A", content()));
			}, 200);
		});
	}
	#else
	public function test_test():Void
	{
		Assert.pass();
	}
	#end
}

package;

#if (sys || air)
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.events.Event;
import openfl.events.FileListEvent;
import openfl.events.IOErrorEvent;
import openfl.filesystem.File;
#if (haxe4 || flash)
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end
#end
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What Adobe's player does with files and directories, and the errors it has for them.
**/
class FileOperationsTest extends Test
{
	#if ((sys && haxe4) || air)
	private var directory:File;

	public function setup():Void
	{
		directory = File.createTempDirectory();
	}

	public function teardown():Void
	{
		directory.deleteDirectory(true);
	}

	private function create(name:String, text:String):File
	{
		var file = directory.resolvePath(name);
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(text);
		stream.close();
		return file;
	}

	private function content(file:File):String
	{
		if (!file.exists) return null;
		var stream = new FileStream();
		stream.open(file, FileMode.READ);
		var text = stream.readUTFBytes(stream.bytesAvailable);
		stream.close();
		return text;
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

	public function test_delete_errors():Void
	{
		var file = create("a/b.txt", "abc");
		var folder = directory.resolvePath("a");
		var missing = directory.resolvePath("missing");

		throws(IOError, 3003, function() missing.deleteFile());
		throws(IOError, 3003, function() missing.deleteDirectory());
		throws(IOError, 3003, function() missing.deleteDirectory(true));
		throws(IOError, 3001, function() folder.deleteFile());
		throws(IOError, 3007, function() file.deleteDirectory());
		throws(IOError, 3010, function() folder.deleteDirectory());
		Assert.equals("abc", content(file));

		throws(IOError, 3003, function() missing.getDirectoryListing());
		throws(IOError, 3007, function() file.getDirectoryListing());
		throws(IOError, 3002, function() file.resolvePath("in").createDirectory());
	}

	public function test_delete_inUse():Void
	{
		if (File.separator != "\\")
		{
			// only Windows keeps a file that is open
			Assert.pass();
			return;
		}

		var file = create("a.txt", "abc");
		var stream = new FileStream();
		stream.open(file, FileMode.READ);
		throws(IOError, 3013, function() file.deleteFile());
		stream.close();
		file.deleteFile();
		Assert.isFalse(file.exists);
	}

	#if !flash
	public function test_deleteDirectory_link():Void
	{
		// Adobe's player can't make the link here, but it was asked with one that was there: the target stays
		var kept = create("target/kept.txt", "abc");
		var folder = directory.resolvePath("folder");
		folder.createDirectory();
		var link = folder.resolvePath("link");
		var isWindows = File.separator == "\\";
		var target = kept.parent.nativePath;
		var process = isWindows ? new sys.io.Process("cmd", ["/c", "mklink", "/J", link.nativePath, target]) : new sys.io.Process("ln", ["-s", target, link.nativePath]);
		process.exitCode();
		process.close();

		// without Lime's help a link can't be told on Windows
		if (link.exists && (!isWindows || link.isSymbolicLink))
		{
			folder.deleteDirectory(true);
			Assert.isFalse(folder.exists);
		}

		Assert.equals("abc", content(kept));
	}
	#end

	public function test_listing():Void
	{
		// a name that looks like something else is only a name
		#if flash
		create("%OS%/a%20b.txt", "abc");
		#else
		// resolvePath() has always put the variables of the environment into a path
		sys.FileSystem.createDirectory(directory.nativePath + "/%OS%");
		#end
		create("c+d/e", "x");
		var names = [for (file in directory.getDirectoryListing()) file.name];
		names.sort(Reflect.compare);
		Assert.equals("%OS% c+d", names.join(" "));
	}

	public function test_size():Void
	{
		Assert.equals(3, Std.int(create("a.txt", "abc").size));
		Assert.equals(0, Std.int(directory.size));
	}

	public function test_clone():Void
	{
		var file = create("a.txt", "abc");
		var count = 0;
		file.addEventListener("test", function(_) count++);

		var clone = file.clone();
		clone.dispatchEvent(new Event("test"));
		Assert.equals(0, count);
		clone.addEventListener("test", function(_) count += 10);
		file.dispatchEvent(new Event("test"));
		Assert.equals(1, count);

		Assert.equals(file.nativePath, clone.nativePath);
		Assert.equals("a.txt", clone.name);
		clone.nativePath = directory.nativePath;
		Assert.equals("a.txt", file.name);
	}

	@:timeout(60000)
	public function test_async_errors(async:Async):Void
	{
		var file = create("a.txt", "abc");
		var missing = directory.resolvePath("missing");
		var calls:Array<{file:File, call:File->Void, result:String}> = [
			{file: missing, call: function(file) file.deleteFileAsync(), result: "3003 Error #3003: File or directory does not exist."},
			{file: missing, call: function(file) file.deleteDirectoryAsync(true), result: "3003 Error #3003: File or directory does not exist."},
			{file: missing, call: function(file) file.getDirectoryListingAsync(), result: "3003 Error #3003: File or directory does not exist."},
			{file: file, call: function(file) file.deleteDirectoryAsync(), result: "3007 Error #3007: Not a directory."},
			{file: directory, call: function(file) file.deleteFileAsync(), result: "3001 Error #3001: File or directory access denied."},
			{file: directory, call: function(file) file.deleteDirectoryAsync(), result: "3010 Error #3010: Directory is not empty."},
			{file: file, call: function(file) file.getDirectoryListingAsync(), result: "0 files"},
			{file: missing, call: function(file) file.load(), result: "2038 Error #2038: File I/O Error."},
			{file: directory, call: function(file) file.load(), result: "2038 Error #2038: File I/O Error."}
		];

		function next():Void
		{
			if (calls.length == 0)
			{
				async.done();
				return;
			}

			var call = calls.shift();
			var file = call.file.clone();
			function end(result:String):Void
			{
				Assert.equals(call.result, result);
				haxe.Timer.delay(next, 1);
			}
			file.addEventListener(IOErrorEvent.IO_ERROR, function(e:IOErrorEvent) end(e.errorID + " " + e.text));
			file.addEventListener(FileListEvent.DIRECTORY_LISTING, function(e:FileListEvent) end(e.files.length + " files"));
			file.addEventListener(Event.COMPLETE, function(_) end("complete"));
			call.call(file);
		}

		next();
	}

	#if !flash
	@:timeout(60000)
	public function test_async_two(async:Async):Void
	{
		// Adobe's player refuses the second one. Here both have always been started, and the first could end the second
		var file = create("a.txt", "abc");
		var count = 0;
		file.addEventListener(Event.COMPLETE, function(_)
		{
			if (++count < 2) return;
			Assert.equals("abc", content(directory.resolvePath("b.txt")));
			Assert.equals("abc", content(directory.resolvePath("c.txt")));
			async.done();
		});
		file.copyToAsync(directory.resolvePath("b.txt"));
		file.copyToAsync(directory.resolvePath("c.txt"));
	}
	#end
	#else
	public function test_test():Void
	{
		Assert.pass();
	}
	#end
}

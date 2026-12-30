package;

#if (sys || air)
import openfl.errors.Error;
import openfl.errors.IOError;
import openfl.errors.TypeError;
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

	public function test_toItself():Void
	{
		// it was emptied, or gone
		var file = create("a.txt", "abc");
		for (overwrite in [false, true])
		{
			throws(IOError, 3014, function() file.copyTo(file, overwrite));
			throws(IOError, 3014, function() file.moveTo(file.clone(), overwrite));
			throws(IOError, 3014, function() file.moveTo(directory.resolvePath("x/../a.txt"), overwrite));
		}
		Assert.equals("abc", content(file));

		if (File.separator == "\\")
		{
			throws(IOError, 3014, function() file.copyTo(directory.resolvePath("A.TXT"), true));
			throws(IOError, 3014, function() file.moveTo(directory.resolvePath("A.TXT"), true));
			Assert.equals("abc", content(file));
		}

		var missing = directory.resolvePath("missing");
		throws(IOError, 3014, function() missing.copyTo(missing));
	}

	public function test_intoItself():Void
	{
		create("a/b.txt", "abc");
		var folder = directory.resolvePath("a");
		// AIR 51.2 throws nothing here
		if (!AirVersion.isAnother())
		{
			throws(IOError, 2038, function() folder.copyTo(folder.resolvePath("c")));
			throws(IOError, 2038, function() folder.moveTo(folder.resolvePath("c")));
		}
		Assert.equals("abc", content(folder.resolvePath("b.txt")));

		// a name that begins like it is another one
		folder.copyTo(directory.resolvePath("ab"));
		Assert.equals("abc", content(directory.resolvePath("ab/b.txt")));
	}

	public function test_copy_errors():Void
	{
		var file = create("a.txt", "abc");
		var other = create("b.txt", "d");
		var missing = directory.resolvePath("missing");
		var target = directory.resolvePath("target");

		throws(TypeError, 2007, function() file.copyTo(null));
		throws(TypeError, 2007, function() file.moveTo(null));
		throws(TypeError, 2007, function() file.copyToAsync(null));
		throws(TypeError, 2007, function() file.moveToAsync(null));
		throws(IOError, 3003, function() missing.copyTo(target));
		throws(IOError, 3003, function() missing.moveTo(target));
		throws(IOError, 3003, function() missing.copyTo(other));
		throws(IOError, 3012, function() file.copyTo(other));
		throws(IOError, 3012, function() file.moveTo(other));
		directory.resolvePath("folder").createDirectory();
		throws(IOError, 3012, function() file.copyTo(directory.resolvePath("folder")));
		// what the file is in
		throws(IOError, 3014, function() file.copyTo(directory));
		throws(IOError, 3014, function() file.moveTo(directory, true));
		throws(IOError, 2038, function() file.copyTo(other.resolvePath("in")));
		throws(IOError, 2038, function() file.moveTo(other.resolvePath("in")));
		Assert.equals("abc", content(file));
		Assert.equals("d", content(other));

		file.copyTo(other, true);
		Assert.equals("abc", content(other));
		create("a.txt", "x");
		file.moveTo(other, true);
		Assert.equals("x", content(other));
		Assert.isFalse(file.exists);
	}

	public function test_directoryOverFile():Void
	{
		create("a/b.txt", "abc");
		var target = create("c", "x");
		directory.resolvePath("a").copyTo(target, true);
		Assert.equals("abc", content(target.resolvePath("b.txt")));
	}

	#if !flash
	public function test_directoryOverDirectory():Void
	{
		// Adobe's player deletes what is in the target. Here a directory has always been merged with it
		create("a/b.txt", "abc");
		create("c/b.txt", "x");
		create("c/d.txt", "y");
		directory.resolvePath("a").copyTo(directory.resolvePath("c"), true);
		Assert.equals("abc", content(directory.resolvePath("c/b.txt")));
		Assert.equals("y", content(directory.resolvePath("c/d.txt")));

		// and a file doesn't take the place of one
		throws(IOError, 3012, function() create("e", "").copyTo(directory.resolvePath("c"), true));
		Assert.equals("y", content(directory.resolvePath("c/d.txt")));
	}
	#end

	public function test_moveDirectory():Void
	{
		create("a/b/c.txt", "abc");
		var folder = directory.resolvePath("a");
		var target = directory.resolvePath("x/y");
		folder.moveTo(target);
		Assert.isFalse(folder.exists);
		Assert.equals("a", folder.name);
		Assert.equals("abc", content(target.resolvePath("b/c.txt")));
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
		// AIR 51.2 throws nothing here, but leaves the file where it is too
		if (!AirVersion.isAnother()) throws(IOError, 2038, function() file.moveTo(directory.resolvePath("b.txt")));
		Assert.isFalse(directory.resolvePath("b.txt").exists);
		stream.close();
		file.deleteFile();
		Assert.isFalse(file.exists);
	}

	public function test_overTheDirectoryItIsIn():Void
	{
		// what lies there with its own name would be deleted with it
		create("a/a/x.txt", "x");
		create("a/y.txt", "y");
		create("a/a/a/z.txt", "z");
		var inner = directory.resolvePath("a/a");
		for (overwrite in [false, true])
		{
			throws(IOError, 3014, function() inner.moveTo(directory.resolvePath("a"), overwrite));
			throws(IOError, 3014, function() inner.copyTo(directory.resolvePath("a"), overwrite));
		}
		Assert.equals("x", content(inner.resolvePath("x.txt")));
		Assert.equals("z", content(inner.resolvePath("a/z.txt")));
		Assert.equals("y", content(directory.resolvePath("a/y.txt")));
	}

	@:timeout(60000)
	public function test_async_otherPath(async:Async):Void
	{
		// what was started goes on with the paths there were then
		var file = create("a.txt", "abc");
		var other = create("b.txt", "d");
		var target = directory.resolvePath("c.txt");
		var isDone = false;
		file.addEventListener(Event.COMPLETE, function(_)
		{
			if (isDone) return;
			isDone = true;
			Assert.isFalse(directory.resolvePath("a.txt").exists);
			Assert.equals("d", content(directory.resolvePath("b.txt")));
			Assert.equals("abc", content(directory.resolvePath("c.txt")));
			Assert.isFalse(directory.resolvePath("d.txt").exists);
			Assert.equals("b.txt", file.name);
			async.done();
		});
		file.moveToAsync(target);
		file.nativePath = other.nativePath;
		target.nativePath = directory.resolvePath("d.txt").nativePath;
	}

	#if !flash
	private function isWindows():Bool
	{
		return File.separator == "\\";
	}

	public function test_overTheDirectoryItIsIn_merged():Void
	{
		// Adobe's player has the error of the test above. Here a program can lay an update that is in it over itself
		create("game/a.txt", "old");
		create("game/kept.txt", "kept");
		create("game/data/update/a.txt", "new");
		create("game/data/update/b/c.txt", "c");
		var game = directory.resolvePath("game");
		var update = directory.resolvePath("game/data/update");
		throws(IOError, 3014, function() update.copyTo(game));
		update.copyTo(game, true);
		Assert.equals("new", content(directory.resolvePath("game/a.txt")));
		Assert.equals("kept", content(directory.resolvePath("game/kept.txt")));
		Assert.equals("c", content(directory.resolvePath("game/b/c.txt")));
		Assert.equals("new", content(directory.resolvePath("game/data/update/a.txt")));

		create("game/data/update/a.txt", "newer");
		update.moveTo(game, true);
		Assert.isFalse(update.exists);
		Assert.equals("newer", content(directory.resolvePath("game/a.txt")));
		Assert.equals("c", content(directory.resolvePath("game/b/c.txt")));
		Assert.equals(0, directory.resolvePath("game/data").getDirectoryListing().length);

		// not where it has something with the first name on the way to it
		create("game/data/update/a.txt", "a");
		create("game/data/update/data/d.txt", "d");
		throws(IOError, 3014, function() update.copyTo(game, true));
		throws(IOError, 3014, function() update.moveTo(game, true));
		Assert.equals("a", content(directory.resolvePath("game/data/update/a.txt")));
		Assert.equals("d", content(directory.resolvePath("game/data/update/data/d.txt")));
	}

	public function test_intoItself_byAnotherName():Void
	{
		// It was copied into itself and then deleted, with the copy in it
		create("a/b.txt", "abc");
		create("a/c/d.txt", "def");
		var folder = directory.resolvePath("a");
		var link = directory.resolvePath("link");
		makeLink(link, folder);
		var paths = [link.nativePath + "/new", link.nativePath + "/new/x/y", link.nativePath + "/c", link.nativePath + "/b.txt"];
		// Windows leaves out a dot at the end of a name
		if (isWindows()) paths.push(folder.nativePath + "./new");

		for (path in paths)
		{
			var target = new File(path);
			throws(IOError, 2038, function() folder.moveTo(target, true));
			Assert.equals("b.txt c", names(folder));
			Assert.equals("abc", content(folder.resolvePath("b.txt")));
			Assert.equals("def", content(folder.resolvePath("c/d.txt")));
		}

		Assert.equals("a link", names(directory));
	}

	public function test_moveDirectory_whereTheCopyIsInIt():Void
	{
		// By its other name the directory is not seen to lie in the one it goes over, and one of its own would go over it
		create("game/update/a.txt", "a");
		create("game/update/update/b.txt", "b");
		var game = directory.resolvePath("game");
		var link = directory.resolvePath("link");
		makeLink(link, game);
		throws(IOError, 2038, function() link.resolvePath("update").moveTo(game, true));
		Assert.equals("a", content(directory.resolvePath("game/update/a.txt")));
		Assert.equals("b", content(directory.resolvePath("game/update/update/b.txt")));
	}

	public function test_copy_overFile_isStillTheSameFile():Void
	{
		// Windows can't write to a file and tell first that it is not the one that is read
		if (isWindows())
		{
			Assert.pass();
			return;
		}

		var file = create("a.txt", "abcdef");
		var program = create("program", "old");
		var link = directory.resolvePath("link");
		makeLink(link, program);
		Sys.command("chmod", ["750", program.nativePath]);
		file.copyTo(program, true);
		Assert.equals("abcdef", content(program));
		Assert.equals(488, sys.FileSystem.stat(program.nativePath).mode & 511);
		create("a.txt", "xyz").moveTo(link, true);
		Assert.isTrue(link.isSymbolicLink || !program.isSymbolicLink);
		Assert.equals("xyz", content(program));
		Assert.equals(488, sys.FileSystem.stat(program.nativePath).mode & 511);
		Assert.equals("link program", names(directory));
	}

	private function names(folder:File):String
	{
		var names = [for (file in folder.getDirectoryListing()) file.name];
		names.sort(Reflect.compare);
		return names.join(" ");
	}

	// Lime does it on Windows since 8.4. Without it a link that leads back is followed until the path is too long
	private function canTellLinks():Bool
	{
		#if (lime >= "8.4.0")
		return true;
		#else
		if (isWindows()) Assert.pass();
		return !isWindows();
		#end
	}

	private function makeLink(link:File, target:File):Void
	{
		var paths = '"' + link.nativePath + '" "' + target.nativePath + '"';
		// mklink is a part of the shell, which gets the text as it is only without an array
		var process = isWindows() ? new sys.io.Process((target.isDirectory ? "mklink /J " : "mklink ") + paths) : new sys.io.Process("ln",
			["-s", target.nativePath, link.nativePath]);
		var code = process.exitCode();
		process.close();
		// not every user may make the link of a file on Windows
		if (target.isDirectory) Assert.equals(0, code);
	}

	// Adobe's player can't make links, but it was asked with some that were there

	public function test_toItself_link():Void
	{
		var file = create("a/a.txt", "abc");
		var folder = directory.resolvePath("a");
		var other = directory.resolvePath("other");
		makeLink(other, folder);
		var same = other.resolvePath("a.txt");
		throws(IOError, 3014, function() file.copyTo(same, true));
		Assert.equals("abc", content(file));
		throws(IOError, 3014, function() file.moveTo(same, true));
		Assert.equals("abc", content(file));
		throws(IOError, 3014, function() folder.copyTo(other, true));
		throws(IOError, 3014, function() folder.moveTo(other, true));
		throws(IOError, 3014, function() other.copyTo(folder, true));
		Assert.equals("abc", content(file));
		Assert.equals("a.txt", [for (file in folder.getDirectoryListing()) file.name].join(" "));

		var link = directory.resolvePath("link.txt");
		makeLink(link, file);
		if (!link.exists) return;
		throws(IOError, 3014, function() link.copyTo(file, true));
		Assert.equals("abc", content(file));
		throws(IOError, 3014, function() link.moveTo(file, true));
		Assert.equals("abc", content(file));
	}

	public function test_copy_linkThatLeadsBack():Void
	{
		if (!canTellLinks()) return;
		// it was copied into itself until the path was too long. AIR leaves an empty directory for each link
		create("a/b.txt", "abc");
		var link = directory.resolvePath("a/link");
		makeLink(link, directory.resolvePath("a"));

		if (link.exists)
		{
			var target = directory.resolvePath("c");
			directory.resolvePath("a").copyTo(target);
			Assert.equals("abc", content(target.resolvePath("b.txt")));
			Assert.equals("abc", content(target.resolvePath("link/b.txt")));
			Assert.isTrue(target.resolvePath("link/link").isDirectory);
			Assert.equals(0, target.resolvePath("link/link").getDirectoryListing().length);
			Assert.isFalse(target.resolvePath("link").isSymbolicLink);
			link.deleteDirectory();
			// and into itself by the link
			link = directory.resolvePath("e");
			makeLink(link, directory.resolvePath("a"));
			target = link.resolvePath("d");
			directory.resolvePath("a").copyTo(target);
			Assert.equals("abc", content(target.resolvePath("b.txt")));
			Assert.isFalse(target.resolvePath("d").exists);
		}

		Assert.equals("abc", content(directory.resolvePath("a/b.txt")));
	}

	public function test_deleteDirectory_linkToNothing():Void
	{
		create("a/b.txt", "abc");
		var target = directory.resolvePath("target");
		target.createDirectory();
		var link = directory.resolvePath("a/link");
		var other = directory.resolvePath("link");
		makeLink(link, target);
		makeLink(other, target);
		var isLink = link.isSymbolicLink;
		target.deleteDirectory();

		if (isLink)
		{
			Assert.isTrue(link.isSymbolicLink);

			if (isWindows())
			{
				Assert.isTrue(other.isDirectory);
				Assert.equals("a link", [for (file in directory.getDirectoryListing()) file.name].join(" "));
				other.deleteDirectory();
				Assert.isFalse(other.exists);
			}
		}

		directory.resolvePath("a").deleteDirectory(true);
		Assert.isFalse(directory.resolvePath("a").exists);
	}

	public function test_deleteDirectory_isLink():Void
	{
		var kept = create("target/kept.txt", "abc");
		var link = directory.resolvePath("link");
		makeLink(link, kept.parent);

		if (link.exists)
		{
			link.deleteDirectory(true);
			Assert.isFalse(link.exists);
		}

		Assert.equals("abc", content(kept));
	}

	public function test_moveDirectory_inUse():Void
	{
		// only Windows holds the file, and nothing of the directory may be missing then
		if (!isWindows())
		{
			Assert.pass();
			return;
		}

		create("a/a.txt", "abc");
		var file = create("a/b.txt", "def");
		create("a/c/d.txt", "ghi");
		create("over/a.txt", "x");
		var stream = new FileStream();
		stream.open(file, FileMode.READ);
		throws(IOError, 2038, function() file.parent.moveTo(directory.resolvePath("new")));
		throws(IOError, 2038, function() file.parent.moveTo(directory.resolvePath("over"), true));
		stream.close();
		Assert.isFalse(directory.resolvePath("new").exists);
		Assert.equals("x", content(directory.resolvePath("over/a.txt")));
		Assert.equals("abc", content(directory.resolvePath("a/a.txt")));
		Assert.equals("def", content(file));
		Assert.equals("ghi", content(directory.resolvePath("a/c/d.txt")));
	}

	public function test_copy_overFileInUse():Void
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}

		var file = create("a.txt", "abc");
		var other = create("b.txt", "def");
		var stream = new FileStream();
		stream.open(other, FileMode.READ);
		throws(IOError, 3012, function() file.copyTo(other, true));
		throws(IOError, 3012, function() file.moveTo(other, true));
		stream.close();
		Assert.equals("def", content(other));
		Assert.equals("abc", content(file));
		Assert.equals(2, directory.getDirectoryListing().length);
	}

	@:timeout(60000)
	public function test_cancel(async:Async):Void
	{
		var count = 0;
		for (i in 0...300) create("a/" + i, "");
		var folder = directory.resolvePath("a");
		folder.addEventListener(Event.CANCEL, function(_) count++);
		folder.addEventListener(Event.COMPLETE, function(_) Assert.fail());
		folder.addEventListener(IOErrorEvent.IO_ERROR, function(_) Assert.fail());
		folder.copyToAsync(directory.resolvePath("b"));
		folder.cancel();
		folder.cancel();
		Assert.equals(1, count);
		haxe.Timer.delay(function()
		{
			var target = directory.resolvePath("b");
			Assert.isTrue(!target.exists || target.getDirectoryListing().length < 300);
			Assert.equals(300, folder.getDirectoryListing().length);
			async.done();
		}, 1500);
	}

	public function test_deleteDirectory_link():Void
	{
		// Adobe's player can't make the link here, but it was asked with one that was there: the target stays
		var kept = create("target/kept.txt", "abc");
		var folder = directory.resolvePath("folder");
		folder.createDirectory();
		var link = folder.resolvePath("link");
		makeLink(link, kept.parent);

		if (link.exists)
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
			{file: missing, call: function(file) file.copyToAsync(directory.resolvePath("b")), result: "3003 Error #3003: File or directory does not exist."},
			{file: file, call: function(file) file.deleteDirectoryAsync(), result: "3007 Error #3007: Not a directory."},
			{file: file, call: function(file) file.copyToAsync(directory), result: "3014 Error #3014: Cannot copy or move a file or directory to overwrite a containing directory."},
			{file: file, call: function(file) file.moveToAsync(file.resolvePath("in")), result: "2038 Error #2038: File I/O Error."},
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

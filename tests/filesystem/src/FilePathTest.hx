package;

import openfl.errors.ArgumentError;
#if (sys || air)
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.filesystem.File;
#end
import utest.Assert;
import utest.Test;

/**
	What Adobe's player gives for paths and URLs. The paths of Windows are only asked where the separator is its own.
**/
class FilePathTest extends Test
{
	#if (sys || air)
	private var isWindows:Bool;

	public function setup():Void
	{
		isWindows = File.separator == "\\";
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

	/**
		The path `/a/b` of the system the test runs on.
	**/
	private function native(path:String):String
	{
		return isWindows ? "C:" + path.split("/").join("\\") : path;
	}

	public function test_path_dots():Void
	{
		var paths = [
			"/a/./b" => "/a/b",
			"/a/../b" => "/b",
			"/a/b/.." => "/a",
			"/a/." => "/a",
			"/../../a" => "/a",
			"/a//b/" => "/a/b",
			"/a/.../b" => "/a/.../b",
			"/a/.." => "/",
			"/" => "/"
		];

		for (path in paths.keys())
		{
			Assert.equals(native(paths[path]), new File(native(path)).nativePath, path);
			var file = new File();
			file.nativePath = native(path);
			Assert.equals(native(paths[path]), file.nativePath, path);
		}
	}

	public function test_path_windows():Void
	{
		if (!isWindows)
		{
			Assert.pass();
			return;
		}

		var paths = [
			"C:" => "C:\\",
			"C:/a\\b/" => "C:\\a\\b",
			"C:\\a/../b" => "C:\\b",
			"\\\\server\\share\\a" => "\\\\server\\share\\a",
			"//server/share/a" => "\\\\server\\share\\a",
			"\\\\server\\share\\..\\a" => "\\\\server\\a",
			"\\\\server\\share\\.." => "\\\\server\\",
			"\\a" => "\\a",
			"/a/b" => "\\a\\b",
			"/" => "\\"
		];

		for (path in paths.keys()) Assert.equals(paths[path], new File(path).nativePath, path);
	}

	public function test_path_wrong():Void
	{
		throws(ArgumentError, 2004, function() new File(""));
		throws(ArgumentError, 2004, function() new File("a"));
		throws(ArgumentError, 2004, function() new File().nativePath = "a");
		throws(ArgumentError, 2004, function() new File().url = "a/b");
		throws(ArgumentError, 2004, function() new File().url = "http://a/b");
		throws(ArgumentError, 2004, function() new File().url = null);

		var file = new File(native("/a"));
		throws(ArgumentError, 2004, function() file.nativePath = "a");
		Assert.equals(native("/a"), file.nativePath);
	}

	public function test_name():Void
	{
		var file = new File(native("/a/b.c/"));
		Assert.equals("b.c", file.name);
		file.nativePath = native("/x");
		Assert.equals("x", file.name);
		file.nativePath = native("/");
		Assert.equals(isWindows ? "C:" : "", file.name);
		Assert.equals("b", new File(native("/a/../b")).name);
	}

	public function test_parent():Void
	{
		Assert.equals(native("/a"), new File(native("/a/b")).parent.nativePath);
		Assert.equals(native("/"), new File(native("/a")).parent.nativePath);
		Assert.isNull(new File(native("/")).parent);

		if (isWindows)
		{
			Assert.equals("\\\\server\\share", new File("\\\\server\\share\\a").parent.nativePath);
			Assert.equals("\\\\server\\", new File("\\\\server\\share").parent.nativePath);
			Assert.isNull(new File("\\\\server\\share").parent.parent);
			Assert.equals("\\", new File("\\a").parent.nativePath);
			Assert.isNull(new File("\\").parent);
		}
	}

	public function test_canonicalize():Void
	{
		if (!isWindows)
		{
			Assert.pass();
			return;
		}

		var paths = [
			"C:\\" => "C:\\",
			"c:\\" => "C:\\",
			"\\\\?\\Server\\a" => "\\\\?\\Server\\a",
			"/a/b" => "\\a\\b"
		];

		for (path in paths.keys())
		{
			var file = new File(path);
			file.canonicalize();
			Assert.equals(paths[path], file.nativePath, path);
		}

		var file = new File("c:\\WINDOWS");
		var name = [for (item in new File("C:\\").getDirectoryListing()) if (item.name.toLowerCase() == "windows") item.name][0];
		file.canonicalize();
		Assert.equals("C:\\" + name, file.nativePath);
		Assert.equals(name, file.name);

		file = new File("c:\\WINDOWS\\No Such Name\\A");
		file.canonicalize();
		Assert.equals("C:\\" + name + "\\No Such Name\\A", file.nativePath);
	}

	public function test_url():Void
	{
		var prefix = isWindows ? "file:///C:" : "file://";
		Assert.equals(prefix + "/a%20b/%c3%a9.txt", new File(native("/a b/\u00E9.txt")).url);
		Assert.equals(prefix + "/!%23%24%25%26'()*%2b%2c-.0%3b%3d%40A%5b%5d%5e_%60a%7b%7d~", new File(native("/!#$%&'()*+,-.0;=@A[]^_`a{}~")).url);
		Assert.equals(prefix + "/", new File(native("/")).url);

		if (isWindows)
		{
			Assert.equals("file:////server/share/a", new File("\\\\server\\share\\a").url);
			Assert.equals("file:///a", new File("\\a").url);
		}
	}

	public function test_url_read():Void
	{
		var prefix = isWindows ? "file:///C:" : "file://";
		var urls = [
			"/a%20b" => "/a b",
			"/a b" => "/a b",
			"/a+b" => "/a+b",
			"/a%2Bb" => "/a+b",
			"/%C3%A9" => "/\u00E9",
			"/a%2fb" => "/a/b",
			"/a/../b/" => "/b",
			"/a?b=c" => "/a",
			"/a#b" => "/a",
			"/a%23b" => "/a#b",
			"/a%zzb" => "/a",
			"/a%" => "/a",
			"/a%00b" => "/a",
			"/" => "/"
		];

		for (url in urls.keys())
		{
			Assert.equals(native(urls[url]), new File(prefix + url).nativePath, url);
			var file = new File();
			file.url = prefix + url;
			Assert.equals(native(urls[url]), file.nativePath, url);
		}

		Assert.equals(native("/a"), new File(StringTools.replace(prefix, "file", "FILE") + "/a").nativePath);
	}

	public function test_url_read_windows():Void
	{
		if (!isWindows)
		{
			Assert.pass();
			return;
		}

		var urls = [
			"file:/C:/a" => "C:\\a",
			"file:///C|/a" => "C:\\a",
			"file:///C%3A/a" => "C:\\a",
			"file:///C:" => "C:\\",
			"file:///a" => "\\a",
			"file:////server/share/a" => "\\\\server\\share\\a"
		];

		for (url in urls.keys()) Assert.equals(urls[url], new File(url).nativePath, url);
	}

	public function test_url_ofDirectories():Void
	{
		var storage = File.applicationStorageDirectory;
		Assert.equals(storage.resolvePath("a b").nativePath, new File("app-storage:/a%20b").nativePath);
		Assert.equals(storage.resolvePath("a+b").nativePath, new File("app-storage:/a+b").nativePath);
		Assert.equals(File.applicationDirectory.resolvePath("a b").nativePath, new File("app:/a%20b").nativePath);
		// not out of the directory
		Assert.equals(storage.resolvePath("a").nativePath, new File("app-storage:/../a").nativePath);
	}

	public function test_resolvePath():Void
	{
		var file = new File(native("/a/b"));
		Assert.equals(native("/a/b/c/d"), file.resolvePath("c/d").nativePath);
		Assert.equals(native("/a/c"), file.resolvePath("../c").nativePath);
		Assert.equals(native("/a/b"), file.resolvePath("").nativePath);
		Assert.equals(native("/a/b"), file.resolvePath(".").nativePath);
		Assert.equals(native("/c"), file.resolvePath("../../../c").nativePath);
		Assert.equals(native("/c"), new File(native("/")).resolvePath("c").nativePath);
		Assert.equals(native("/a/b/c%20d"), file.resolvePath("c%20d").nativePath);
		throws(ArgumentError, 2007, function() file.resolvePath(null));
	}

	public function test_getRelativePath():Void
	{
		var paths:Array<Array<String>> = [
			// from, to, without "..", with it
			["/a", "/a", "", ""],
			["/a", "/a/b/c", "b/c", "b/c"],
			["/a/b", "/a", null, ".."],
			["/a/b", "/a/c", null, "../c"],
			["/a/b/c/d", "/a/x/y", null, "../../../x/y"],
			["/a/b", "/a/c/d/e", null, "../c/d/e"],
			["/a/b", "/c/d", null, "../../c/d"],
			["/a", "/ab/c", null, "../ab/c"],
			["/A/b", "/a/b/c", null, "../../a/b/c"],
			["/a", "/", null, "../"],
			["/a/b", "/", null, "../../"],
			["/", "/", "", ""]
		];

		for (path in paths)
		{
			var file = new File(native(path[0]));
			var other = new File(native(path[1]));
			// AIR 51.2 gives something else for the root and itself
			if (path[0] != "/" || path[1] != "/" || !AirVersion.isAnother())
			{
				Assert.equals(path[2], file.getRelativePath(other), path.join(" "));
			}
			Assert.equals(path[3], file.getRelativePath(other, true), path.join(" "));
		}

		if (isWindows)
		{
			var file = new File("\\\\server\\share\\a");
			Assert.equals("../b/c", file.getRelativePath(new File("\\\\server\\share\\b\\c"), true));
			Assert.isNull(file.getRelativePath(new File("\\\\other\\share\\a"), true));
			Assert.isNull(new File("C:\\a").getRelativePath(new File("D:\\a"), true));
			Assert.isNull(new File("c:\\a").getRelativePath(new File("C:\\a"), true));
		}

		throws(ArgumentError, 2007, function() new File(native("/a")).getRelativePath(null));
	}

	public function test_withoutPath():Void
	{
		var file = new File();
		var other = new File(native("/a"));
		var calls:Array<Void->Void> = [
			function() Assert.isNull(file.url),
			function() Assert.isNull(file.parent),
			function() file.canonicalize(),
			function() file.resolvePath("a"),
			function() file.getRelativePath(other),
			function() other.getRelativePath(file),
			function() file.createDirectory(),
			function() file.deleteFile(),
			function() file.deleteFileAsync(),
			function() file.deleteDirectory(),
			function() file.deleteDirectoryAsync(),
			function() file.getDirectoryListing(),
			function() file.getDirectoryListingAsync(),
			function() file.copyTo(other),
			function() file.copyToAsync(other),
			function() file.moveTo(other),
			function() file.moveToAsync(other),
			function() other.copyTo(file),
			function() other.copyToAsync(file),
			function() other.moveTo(file),
			function() other.moveToAsync(file)
		];

		for (call in calls) throws(IllegalOperationError, 2037, call);

		// an absolute path needs none
		Assert.equals(native("/a"), file.resolvePath(isWindows ? "C:\\a" : "file:///a").nativePath);

		#if !flash
		// OpenFL throws no error for these, as on most targets it never has
		Assert.isFalse(file.exists);
		Assert.isFalse(file.isDirectory);
		#end
	}
	#else
	public function test_test():Void
	{
		Assert.pass();
	}
	#end
}

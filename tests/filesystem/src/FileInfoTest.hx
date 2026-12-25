package;

#if ((haxe4 && sys) || air)
import openfl.errors.IllegalOperationError;
import openfl.events.PermissionEvent;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#if sys
import openfl.utils._internal.CharacterSet;
#end
import utest.Assert;
import utest.Test;

/**
	What File tells of a file besides its name, size and dates. The values are what AIR 32 gives on Windows.
**/
class FileInfoTest extends Test
{
	private var directory:File;
	private var systemName:String = #if sys Sys.systemName() #else "Windows" #end;
	private var isWindows:Bool = #if sys Sys.systemName() == "Windows" #else true #end;

	public function setup():Void
	{
		directory = File.createTempDirectory();
		directory.createDirectory();
	}

	public function teardown():Void
	{
		directory.deleteDirectory(true);
	}

	private function write(name:String, text:String):File
	{
		var file = new File(directory.nativePath + File.separator + name);
		var stream = new FileStream();
		stream.open(file, FileMode.WRITE);
		stream.writeUTFBytes(text);
		stream.close();
		return file;
	}

	public function test_statics():Void
	{
		Assert.equals("granted", Std.string(File.permissionStatus));
		var cache = File.cacheDirectory;
		Assert.isTrue(cache.exists);
		Assert.isTrue(cache.isDirectory);
		Assert.notEquals(cache, File.cacheDirectory);
		#if (!flash && lime >= "8.4.0")
		// The application's own, not the one all programs share
		Assert.equals(new File(lime.system.System.cacheDirectory).nativePath, cache.nativePath);
		#end
	}

	#if (!flash && sys)
	public function test_runTool():Void
	{
		// What a program writes counts only when it could do what it was asked for. Both of these write something
		var works = isWindows ? {command: "reg", arguments: ["query", "HKCU", "/f", "Software", "/k"]} : {command: "sh", arguments: ["-c", "echo one"]};
		var fails = isWindows ? {command: "reg", arguments: ["query", "HKCU", "/f", "openfl-none", "/k"]} : {command: "sh", arguments: ["-c", "echo one; exit 1"]};
		Assert.isTrue(@:privateAccess File.__runTool(works.command, works.arguments).length > 0);
		Assert.isNull(@:privateAccess File.__runTool(fails.command, fails.arguments));
		Assert.isNull(@:privateAccess File.__runTool("openfl-none", []));
	}
	#end

	public function test_systemCharset():Void
	{
		// On this kind of system AIR 32 gives "windows-1252"
		if (isWindows) Assert.isTrue(~/^(windows-\d+|shift_jis|gb2312|big5|ks_c_5601-1987|utf-8)$/.match(File.systemCharset), File.systemCharset);
		else Assert.isTrue(File.systemCharset.length > 0);

		#if sys
		if (isWindows)
		{
			// The system's own answer, by another way
			var process = new sys.io.Process("powershell", ["-NoProfile", "-Command", "[Text.Encoding]::Default.WebName"]);
			var name = StringTools.trim(process.stdout.readAll().toString());
			process.close();
			Assert.equals(name.toLowerCase(), File.systemCharset);
		}

		// The system is asked once, as that takes a program of its own
		var systemCharset = File.systemCharset;
		@:privateAccess CharacterSet.__systemName = "asked before";
		Assert.equals("asked before", File.systemCharset);
		@:privateAccess CharacterSet.__systemName = systemCharset;
		#end
	}

	public function test_directory():Void
	{
		Assert.isFalse(directory.isPackage);
		Assert.isFalse(directory.isSymbolicLink);
		Assert.isFalse(directory.isHidden);
		Assert.isFalse(directory.downloaded);
		Assert.isFalse(directory.preventBackup);
		Assert.equals("[object File]", directory.toString());
	}

	public function test_missingFile():Void
	{
		var file = directory.resolvePath("missing");
		Assert.equals(0.0, file.spaceAvailable);
		Assert.isFalse(file.isPackage);
		Assert.isFalse(file.isSymbolicLink);
		Assert.isFalse(file.isHidden);
		Assert.isFalse(file.downloaded);
		Assert.isFalse(file.preventBackup);
		file.downloaded = true;
		Assert.isFalse(file.downloaded);
		Assert.isFalse(file.exists);
	}

	public function test_withoutPath():Void
	{
		// The name of each member that AIR 32 refuses
		var members:Array<{name:String, read:File->Dynamic}> = [
			{name: "spaceAvailable", read: function(file) return file.spaceAvailable},
			{name: "isPackage", read: function(file) return file.isPackage},
			{name: "isSymbolicLink", read: function(file) return file.isSymbolicLink},
			#if flash
			{name: "isHidden", read: function(file) return file.isHidden},
			#end
			{name: "downloaded", read: function(file) return file.downloaded},
			{name: "downloaded set", read: function(file) return file.downloaded = true},
			{name: "moveToTrash", read: function(file)
				{
					file.moveToTrash();
					return null;
				}},
			{name: "moveToTrashAsync", read: function(file)
				{
					file.moveToTrashAsync();
					return null;
				}}
		];

		for (member in members)
		{
			try
			{
				member.read(new File());
				Assert.fail("no error for " + member.name);
			}
			catch (e:IllegalOperationError)
			{
				Assert.equals(2037, e.errorID, member.name);
				Assert.equals("Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.", e.message);
			}
		}

		#if !flash
		// OpenFL throws no error for this one, as it never has
		Assert.isFalse(new File().isHidden);
		#end
		Assert.isFalse(new File().preventBackup);
	}

	public function test_preventBackup():Void
	{
		var file = write("a.txt", "a");
		file.preventBackup = true;
		Assert.isFalse(file.preventBackup);
	}

	public function test_spaceAvailable():Void
	{
		var file = write("a.txt", "a");
		#if (flash || lime >= "8.4.0")
		Assert.isTrue(file.spaceAvailable > 0);
		// A file and its directory are on the same volume. Other programs write to it meanwhile
		Assert.isTrue(Math.abs(file.spaceAvailable - directory.spaceAvailable) < 1073741824);
		#else
		Assert.equals(0.0, file.spaceAvailable);
		#end

		if (isWindows) Assert.equals(0.0, new File("Q:\\none").spaceAvailable);
	}

	public function test_requestPermission():Void
	{
		var events = [];
		var file = write("a.txt", "a");
		file.addEventListener(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent):Void
		{
			events.push(Std.string(event.status));
			Assert.equals("permissionStatus", event.type);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		});
		#if flash
		// Lime's extern lacks the method
		(file : Dynamic).requestPermission();
		#else
		file.requestPermission();
		#end
		// The event comes before the method returns
		Assert.same(["granted"], events);
	}

	public function test_downloaded():Void
	{
		var file = write("a.txt", "a");
		Assert.isFalse(file.downloaded);
		file.downloaded = false;
		Assert.isFalse(file.downloaded);
		file.downloaded = true;
		var isKnown = isWindows || systemName == "Mac";
		Assert.equals(isKnown, file.downloaded);
		Assert.equals(isKnown, new File(file.nativePath).downloaded);
		file.downloaded = false;
		Assert.isFalse(file.downloaded);
	}

	public function test_downloadedOfADirectory():Void
	{
		directory.downloaded = true;
		Assert.isFalse(directory.downloaded);
	}

	#if sys
	public function test_downloadedByZone():Void
	{
		if (!isWindows)
		{
			Assert.pass();
			return;
		}

		var file = write("a.txt", "a");
		var zones:Array<{text:String, downloaded:Bool}> = [
			{text: "[ZoneTransfer]\r\nZoneId=0\r\n", downloaded: false},
			{text: "[ZoneTransfer]\r\nZoneId=2\r\n", downloaded: false},
			{text: "[ZoneTransfer]\r\nZoneId=3\r\n", downloaded: true},
			{text: "[ZoneTransfer]\r\nZoneId=4\r\n", downloaded: true},
			{text: "[ZoneTransfer]\r\nReferrerUrl=x\r\nZoneId=3\r\n", downloaded: true},
			{text: "[ZoneTransfer]\nZoneId=3", downloaded: true},
			{text: "", downloaded: false},
			{text: "junk", downloaded: false},
			{text: "ZoneId=3", downloaded: false}
		];

		for (zone in zones)
		{
			sys.io.File.saveContent(file.nativePath + ":Zone.Identifier", zone.text);
			Assert.equals(zone.downloaded, file.downloaded, zone.text);
		}

		sys.io.File.saveContent(file.nativePath + ":Zone.Identifier", "[ZoneTransfer]\r\nZoneId=1\r\n");
		file.downloaded = true;
		Assert.equals("[ZoneTransfer]\r\nZoneId=3\r\n", sys.io.File.getContent(file.nativePath + ":Zone.Identifier"));
		Assert.equals("a", sys.io.File.getContent(file.nativePath));
		sys.io.File.saveContent(file.nativePath + ":Zone.Identifier", "[ZoneTransfer]\r\nZoneId=1\r\n");
		file.downloaded = false;
		Assert.raises(function() sys.io.File.getContent(file.nativePath + ":Zone.Identifier"));

		// A directory is never one that was downloaded, even with the mark
		var mark = native(directory) + ":Zone.Identifier";
		sys.io.File.saveContent(mark, "[ZoneTransfer]\r\nZoneId=3\r\n");
		Assert.isFalse(directory.downloaded);
		directory.downloaded = false;
		Assert.equals("[ZoneTransfer]\r\nZoneId=3\r\n", sys.io.File.getContent(mark));
	}

	private function native(file:File):String
	{
		return StringTools.replace(file.nativePath, "/", "\\");
	}

	#if (lime >= "8.4.0")
	public function test_isHidden():Void
	{
		var file = write(".dot", "a");
		// A dot means nothing on Windows, in AIR 32 too
		Assert.equals(!isWindows, file.isHidden);

		if (isWindows)
		{
			Sys.command("attrib", ["+h", native(file)]);
			Assert.isTrue(file.isHidden);
			Sys.command("attrib", ["-h", native(file)]);
			Assert.isFalse(file.isHidden);
		}
	}

	public function test_isSymbolicLink():Void
	{
		var target = directory.resolvePath("target");
		target.createDirectory();
		var link = directory.resolvePath("link");
		// A junction needs no privilege, as a symbolic link on Windows does. AIR counts it too
		if (isWindows) Sys.command('mklink /J "${native(link)}" "${native(target)}" > nul');
		else Sys.command("ln", ["-s", target.nativePath, link.nativePath]);
		Assert.isTrue(link.isSymbolicLink);
		Assert.isFalse(target.isSymbolicLink);
		// The link goes first, so that nothing follows it
		if (isWindows) sys.FileSystem.deleteDirectory(link.nativePath);
		else sys.FileSystem.deleteFile(link.nativePath);
		Assert.isTrue(target.exists);
	}
	#end
	#end
}
#end

package;

import haxe.io.Path;
import openfl.desktop.NativeApplication;
import openfl.utils._internal.LoginItem;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import utest.Assert;
import utest.Test;
#if lime
import lime.app.Application as LimeApplication;
#end

/**
	In a place of the test's own: the applications that really start at login are left alone.
**/
#if lime
@:access(lime.app.Application)
#end
@:access(openfl.utils._internal.LoginItem)
class LoginItemTest extends Test
{
	private static inline var MARK:String = "OpenFLLoginItemTest";

	private var systemName:String;
	private var isWindows:Bool = Sys.systemName() == "Windows";
	private var location:String;
	private var ownLocation:String;

	public function setup():Void
	{
		location = LoginItem.location;
		systemName = LoginItem.systemName;
		ownLocation = (isWindows ? "HKCU\\Software\\" : "/tmp/") + MARK + Std.random(0x3FFFFFFF);
		LoginItem.location = ownLocation;
	}

	public function teardown():Void
	{
		LoginItem.location = location;
		LoginItem.systemName = systemName;

		// Whatever LoginItem.location says, only what this test made is deleted, never the user's own login programs
		if (ownLocation == null || ownLocation.indexOf(MARK) == -1) return;

		if (isWindows)
		{
			runRegistryTool(["delete", ownLocation, "/f"]);
		}
		else if (FileSystem.exists(ownLocation))
		{
			for (file in FileSystem.readDirectory(ownLocation)) FileSystem.deleteFile(ownLocation + "/" + file);
			FileSystem.deleteDirectory(ownLocation);
		}

		ownLocation = null;
	}

	private function runRegistryTool(arguments:Array<String>):String
	{
		var process = new Process("reg", arguments);
		var output = process.stdout.readAll().toString();
		process.exitCode();
		process.close();
		return output;
	}

	public function test_location():Void
	{
		switch (Sys.systemName())
		{
			case "Windows":
				Assert.equals("HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run", location);
			case "Mac":
				Assert.equals(Sys.getEnv("HOME") + "/Library/LaunchAgents", location);
			default:
				Assert.isTrue(StringTools.endsWith(location, "/autostart"));
		}
	}

	public function test_addAndRemove():Void
	{
		Assert.isFalse(LoginItem.exists());
		LoginItem.remove();
		Assert.isFalse(LoginItem.exists());

		LoginItem.add();
		Assert.isTrue(LoginItem.exists());
		var program = Sys.programPath();
		var name = LoginItem.getName();
		if (isWindows)
		{
			// Quoted, as the system reads it as a command line
			var output = runRegistryTool(["query", LoginItem.location, "/v", name]);
			Assert.isTrue(output.indexOf('REG_SZ    "$program"') != -1, output);
		}
		else
		{
			Assert.equals(1, FileSystem.readDirectory(LoginItem.location).length);
			var file = LoginItem.location + "/" + name + (Sys.systemName() == "Mac" ? ".plist" : ".desktop");
			Assert.isTrue(File.getContent(file).indexOf(program) != -1);
		}

		LoginItem.add();
		Assert.isTrue(LoginItem.exists());
		LoginItem.remove();
		Assert.isFalse(LoginItem.exists());
	}

	public function test_filesOfMacAndLinux():Void
	{
		// The files are the same wherever they are written, so any system can play both. A program that is not the
		// system's own never looks here
		var directory = Path.addTrailingSlash(isWindows ? Sys.getEnv("TEMP") : "/tmp") + MARK + Std.random(0x3FFFFFFF);
		LoginItem.location = directory;

		for (system in ["Mac", "Linux"])
		{
			LoginItem.systemName = system;
			Assert.isFalse(LoginItem.exists());
			LoginItem.remove();

			LoginItem.add();
			Assert.isTrue(LoginItem.exists());
			LoginItem.add();
			var name = LoginItem.getName();
			var program = Sys.programPath();
			var file = directory + "/" + name + (system == "Mac" ? ".plist" : ".desktop");
			Assert.same([Path.withoutDirectory(file)], FileSystem.readDirectory(directory));
			Assert.equals(system == "Mac" ? LoginItem.getPropertyList(name, program) : LoginItem.getDesktopEntry(name, program), File.getContent(file));

			LoginItem.remove();
			Assert.isFalse(LoginItem.exists());
			Assert.isFalse(FileSystem.exists(file));
		}

		FileSystem.deleteDirectory(directory);
	}

	public function test_locations():Void
	{
		var home = Sys.getEnv("HOME");
		var config = Sys.getEnv("XDG_CONFIG_HOME");
		var locate = function(system:String, home:String, config:String):String
		{
			LoginItem.systemName = system;
			// null only works since Haxe 4.2
			Sys.putEnv("HOME", home == null ? "" : home);
			Sys.putEnv("XDG_CONFIG_HOME", config == null ? "" : config);
			return LoginItem.getLocation();
		};
		var locations = [
			locate("Mac", "/Users/a", "/b"),
			locate("Linux", "/home/a", ""),
			locate("Linux", "/home/a", "/b"),
			locate("Mac", null, null),
			locate("Linux", null, "/b"),
			locate("Windows", null, null)
		];
		// The XDG Base Directory Specification: a variable that is empty counts as one that is not set
		Sys.putEnv("HOME", home == null ? "" : home);
		Sys.putEnv("XDG_CONFIG_HOME", config == null ? "" : config);
		Assert.same([
			"/Users/a/Library/LaunchAgents",
			"/home/a/.config/autostart",
			"/b/autostart",
			null,
			null,
			"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run"
		], locations);
	}

	#if lime
	public function test_nameOfTheApplication():Void
	{
		var application = LimeApplication.current;
		var fake = Type.createEmptyInstance(LimeApplication);
		LimeApplication.current = fake;
		fake.meta = ["packageName" => "org.openfl.test"];
		var names = [LoginItem.getName()];
		fake.meta = ["packageName" => ""];
		names.push(LoginItem.getName());
		fake.meta = new Map();
		names.push(LoginItem.getName());
		fake.meta = null;
		names.push(LoginItem.getName());
		LimeApplication.current = application;

		var program = Path.withoutDirectory(Path.withoutExtension(Sys.programPath()));
		Assert.same(["org.openfl.test", program, program, program], names);
	}
	#end

	public function test_startAtLogin():Void
	{
		var application = NativeApplication.nativeApplication;
		Assert.equals(LoginItem.isSupported(), NativeApplication.supportsStartAtLogin);
		// Neko or HashLink would be started, not the script, unless the script is a program of its own
		var extension = Path.extension(Sys.programPath());
		Assert.equals(#if desktop extension != "n" && extension != "hl" #else false #end, NativeApplication.supportsStartAtLogin);

		Assert.isFalse(application.startAtLogin);
		application.startAtLogin = true;
		Assert.equals(NativeApplication.supportsStartAtLogin, application.startAtLogin);
		Assert.equals(NativeApplication.supportsStartAtLogin, LoginItem.exists());
		application.startAtLogin = false;
		Assert.isFalse(application.startAtLogin);
		Assert.isFalse(LoginItem.exists());

		// Where it is not supported, nothing is read either
		LoginItem.add();
		Assert.equals(NativeApplication.supportsStartAtLogin, application.startAtLogin);
		LoginItem.remove();
	}

	public function test_desktopEntry():Void
	{
		// The Desktop Entry Specification: within quotes, a backslash comes before ", `, $ and \, each backslash is
		// written twice as in every string, and %% stands for %
		Assert.equals('[Desktop Entry]\nType=Application\nName=org.test\nExec="/opt/a b/app"\n', LoginItem.getDesktopEntry("org.test", "/opt/a b/app"));
		var entry = LoginItem.getDesktopEntry("t", "/a\"b$c`d\\e%f");
		Assert.equals("Exec=\"/a\\\\\"b\\\\$c\\\\`d\\\\\\\\e%%f\"", entry.split("\n")[3]);
	}

	public function test_propertyList():Void
	{
		var xml = Xml.parse(LoginItem.getPropertyList("org.test", "/Applications/A & B.app/Contents/MacOS/A")).firstElement();
		var dict = [for (node in xml.firstElement().elements()) node];
		Assert.same(["key", "string", "key", "array", "key", "true"], [for (node in dict) node.nodeName]);
		Assert.same(["Label", "ProgramArguments", "RunAtLoad"], [for (i in [0, 2, 4]) dict[i].firstChild().nodeValue]);
		Assert.equals("org.test", dict[1].firstChild().nodeValue);
		Assert.isTrue(LoginItem.getPropertyList("t", "/A & B").indexOf("<string>/A &amp; B</string>") != -1);
	}
}

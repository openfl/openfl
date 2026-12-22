package;

import haxe.io.Path;
import openfl.desktop.NativeApplication;
import openfl.utils._internal.LoginItem;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import utest.Assert;
import utest.Test;

/**
	In a place of the test's own: the applications that really start at login are left alone.
**/
class LoginItemTest extends Test
{
	private static inline var MARK:String = "OpenFLLoginItemTest";

	private var isWindows:Bool = Sys.systemName() == "Windows";
	private var location:String;
	private var ownLocation:String;

	public function setup():Void
	{
		location = LoginItem.location;
		ownLocation = (isWindows ? "HKCU\\Software\\" : "/tmp/") + MARK + Std.random(0x3FFFFFFF);
		LoginItem.location = ownLocation;
	}

	public function teardown():Void
	{
		LoginItem.location = location;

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
		var name = Path.withoutDirectory(Path.withoutExtension(program));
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

	public function test_startAtLogin():Void
	{
		var application = NativeApplication.nativeApplication;
		Assert.equals(LoginItem.isSupported(), NativeApplication.supportsStartAtLogin);
		#if (neko || hl)
		// Neko or HashLink would be started, not the script
		if (Path.extension(Sys.programPath()) != "exe") Assert.isFalse(NativeApplication.supportsStartAtLogin);
		#elseif desktop
		Assert.isTrue(NativeApplication.supportsStartAtLogin);
		#end

		Assert.isFalse(application.startAtLogin);
		application.startAtLogin = true;
		Assert.equals(NativeApplication.supportsStartAtLogin, application.startAtLogin);
		Assert.equals(NativeApplication.supportsStartAtLogin, LoginItem.exists());
		application.startAtLogin = false;
		Assert.isFalse(application.startAtLogin);
		Assert.isFalse(LoginItem.exists());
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

import hxp.*;
import sys.FileSystem;

class Build extends Script
{
	// The tests expect what AIR gives on Windows. On macOS it gives something else in most of these groups, where the
	// system has a part in it: its character sets, clipboard, files, menus, uploads and permissions. There textengine
	// hangs and nativewindow ends early, for reasons that are not known yet
	private static var AIR_ON_WINDOWS:Array<String> = [
		"accessibility", "desktop", "filesystem", "globalization", "menu", "nativewindow", "sensors", "socket", "stage3d", "textengine", "urlrequest",
		"utils", "video"
	];

	public function new()
	{
		super();

		if (defines.exists("use-lime-tools"))
		{
			runLimeToolsTests();
		}
		else
		{
			runHxpTests();
		}
	}

	private function runHxpTests():Void
	{
		var tests = [];
		var cwd = Sys.getCwd();

		for (file in FileSystem.readDirectory(cwd))
		{
			var path = Path.combine(cwd, file);
			if (FileSystem.isDirectory(path) && FileSystem.exists(Path.combine(path, "build.hx")))
			{
				tests.push(file);
			}
		}

		if (StringTools.startsWith(command, "test-"))
		{
			var testName = command.substr("test-".length).toLowerCase();
			var index = tests.indexOf(testName);
			if (index > -1)
			{
				System.runCommand(tests[index], "haxelib", ["run", "hxp"].concat(getHxpArgs()));
			}
			else
			{
				Log.error("Cannot find test group \"" + testName + "\"");
			}
		}
		else
		{
			runGroups(tests, ["run", "hxp"].concat(getHxpArgs()));
		}
	}

	/**
		Runs every group, also after one that failed, and names those that failed at the end.
	**/
	private function runGroups(tests:Array<String>, args:Array<String>):Void
	{
		var cwd = Sys.getCwd();
		var failed = [];
		var i = 0;
		for (test in tests)
		{
			Log.println('\nRUNNING TEST GROUP: $test (${++i}/${tests.length})\n');
			try
			{
				System.runCommand(test, "haxelib", args, false);
			}
			catch (e:Dynamic)
			{
				Log.println(Std.string(e));
				failed.push(test);
			}
			Sys.setCwd(cwd);
		}

		if (failed.length > 0)
		{
			Log.error("Test groups that failed: " + failed.join(", "));
		}
	}

	private function getHxpArgs():Array<String>
	{
		var args = Log.verbose ? ["-verbose"] : [];
		if (defines.exists("target"))
		{
			args.push('-Dtarget=${defines.get("target")}');
		}
		return args;
	}

	private function runLimeToolsTests():Void
	{
		var tests = [];
		var cwd = Sys.getCwd();

		for (file in FileSystem.readDirectory(cwd))
		{
			var path = Path.combine(cwd, file);
			if (FileSystem.isDirectory(path) && file != "functional" && FileSystem.exists(Path.combine(path, "project.xml")))
			{
				tests.push(file);
			}
		}

		if (StringTools.startsWith(command, "test-"))
		{
			var testName = command.substr("test-".length).toLowerCase();
			var index = tests.indexOf(testName);
			if (index > -1)
			{
				System.runCommand(tests[index], "haxelib", ["run", "lime"].concat(getLimeToolsArgs()));
			}
			else
			{
				Log.error("Cannot find test group \"" + testName + "\"");
			}
		}
		else
		{
			if (defines.get("target") == "air" && System.hostPlatform != WINDOWS)
			{
				Log.println("Test groups that run in AIR on Windows only: " + AIR_ON_WINDOWS.join(", "));
				tests = tests.filter(function(test) return AIR_ON_WINDOWS.indexOf(test) == -1);
			}
			runGroups(tests, ["run", "lime"].concat(getLimeToolsArgs()));
		}
	}

	private function getLimeToolsArgs():Array<String>
	{
		var args = ["test"];
		if (defines.exists("target"))
		{
			args.push(defines.get("target"));
		}
		else
		{
			args.push("neko");
		}
		if (Log.verbose)
		{
			args.push("-verbose");
		}
		if (defines.get("target") == "air")
		{
			// without it, adl runs with -nodebug, where AIR leaves the texts out of its errors
			args.push("-debug");
		}
		args.push("-nocolor");
		var lime = Haxelib.getPathVersion(Haxelib.getPath(new Haxelib("lime")));
		if (Sys.getEnv("SDL_VIDEODRIVER") == "dummy" && (lime.major > 8 || (lime.major == 8 && lime.minor >= 4)))
		{
			// SDL's driver without a display has no OpenGL, and since Lime 8.4 the
			// window has no context then: one that is drawn in software opens
			args.push("--window-hardware=false");
		}
		return args;
	}
}

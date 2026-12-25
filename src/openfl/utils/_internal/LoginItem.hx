package openfl.utils._internal;

#if (!flash && sys)
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
#if lime
import lime.app.Application as LimeApplication;
#end

/**
	Whether the system starts this application as the user logs in. Windows has such applications in the registry, macOS
	and Linux in files of the user.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class LoginItem
{
	// Asked at run time, as a program of Neko or HashLink runs on every system
	private static var systemName:String = Sys.systemName();

	// Where the system looks for them. The tests look elsewhere, so that they change nothing on the machine they run on.
	public static var location:String = getLocation();

	public static function exists():Bool
	{
		if (systemName == "Windows") return runRegistryTool(["query", location, "/v", getName()]);
		return FileSystem.exists(getPath());
	}

	public static function isSupported():Bool
	{
		#if desktop
		// A script has no program of its own that the system could start
		var extension = Path.extension(Sys.programPath());
		return location != null && extension != "n" && extension != "hl";
		#else
		return false;
		#end
	}

	public static function add():Void
	{
		if (systemName == "Windows")
		{
			runRegistryTool(["add", location, "/v", getName(), "/t", "REG_SZ", "/d", '"' + Sys.programPath() + '"', "/f"]);
			return;
		}

		if (!FileSystem.exists(location)) FileSystem.createDirectory(location);
		var content = systemName == "Mac" ? getPropertyList(getName(), Sys.programPath()) : getDesktopEntry(getName(), Sys.programPath());
		File.saveContent(getPath(), content);
	}

	public static function remove():Void
	{
		if (systemName == "Windows") runRegistryTool(["delete", location, "/v", getName(), "/f"]);
		else if (exists()) FileSystem.deleteFile(getPath());
	}

	public static function getDesktopEntry(name:String, program:String):String
	{
		// The specification escapes these within quotes, and then the backslashes again as in every string
		program = ~/([\\"`$])/g.replace(program, "\\$1");
		program = StringTools.replace(StringTools.replace(program, "\\", "\\\\"), "%", "%%");
		return '[Desktop Entry]\nType=Application\nName=$name\nExec="$program"\n';
	}

	public static function getPropertyList(name:String, program:String):String
	{
		return '<?xml version="1.0" encoding="UTF-8"?>\n'
			+ '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n'
			+ '<plist version="1.0">\n<dict>\n'
			+ '\t<key>Label</key>\n\t<string>${StringTools.htmlEscape(name)}</string>\n'
			+ '\t<key>ProgramArguments</key>\n\t<array>\n\t\t<string>${StringTools.htmlEscape(program)}</string>\n\t</array>\n'
			+ '\t<key>RunAtLoad</key>\n\t<true/>\n'
			+ '</dict>\n</plist>\n';
	}

	private static function getLocation():String
	{
		if (systemName == "Windows") return "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run";

		var home = Sys.getEnv("HOME");
		if (home == null || home == "") return null;
		if (systemName == "Mac") return home + "/Library/LaunchAgents";

		var config = Sys.getEnv("XDG_CONFIG_HOME");
		return (config != null && config != "" ? config : home + "/.config") + "/autostart";
	}

	private static function getName():String
	{
		#if lime
		var application = LimeApplication.current;
		var name = application != null && application.meta != null ? application.meta.get("packageName") : null;
		if (name != null && name != "") return name;
		#end
		return Path.withoutDirectory(Path.withoutExtension(Sys.programPath()));
	}

	private static function getPath():String
	{
		return location + "/" + getName() + (systemName == "Mac" ? ".plist" : ".desktop");
	}

	private static function runRegistryTool(arguments:Array<String>):Bool
	{
		try
		{
			var process = new Process("reg", arguments);
			process.stdout.readAll();
			var exitCode = process.exitCode();
			process.close();
			return exitCode == 0;
		}
		catch (e:Dynamic)
		{
			return false;
		}
	}
}
#end

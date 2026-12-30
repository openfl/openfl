package openfl.utils._internal;

#if (!flash && sys)
import sys.FileSystem;
import sys.io.Process;

/**
	Runs programs that belong to the operating system. They are called by their
	full path.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class SystemTool
{
	/**
		What a program of the system writes, or null when it is not there or
		could not do it.
	**/
	public static function run(name:String, arguments:Array<String>):String
	{
		var path = getPath(name);
		if (path == null) return null;

		try
		{
			var process = new Process(path, arguments);
			var output = process.stdout.readAll().toString();
			// This waits for its end too, without which it stays in the list of processes on Linux
			var exitCode = process.exitCode();
			process.close();
			return exitCode == 0 ? output : null;
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	/**
		Where a program of the system is, or null.
	**/
	public static function getPath(name:String):String
	{
		if (Sys.systemName() == "Windows")
		{
			var folder = Sys.getEnv("SystemRoot");
			if (folder == null || folder == "") folder = "C:\\Windows";
			var path = folder + "\\System32\\" + name + ".exe";
			return FileSystem.exists(path) ? path : null;
		}

		// The last two are where FreeBSD and NixOS have what is not a part of the system itself
		for (folder in ["/usr/bin/", "/bin/", "/usr/local/bin/", "/run/current-system/sw/bin/"])
		{
			if (FileSystem.exists(folder + name)) return folder + name;
		}
		return null;
	}
}
#end

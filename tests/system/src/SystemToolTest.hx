package;

#if (!flash && sys)
import haxe.io.Path;
import openfl.utils._internal.CharacterSet;
import openfl.utils._internal.SystemTool;
import sys.FileSystem;
import sys.io.Process;
import utest.Assert;
import utest.Test;

class SystemToolTest extends Test
{
	public function test_getPath()
	{
		var names = switch (Sys.systemName())
		{
			case "Windows": ["reg", "attrib"];
			case "Mac": ["xattr", "mdls"];
			default: ["uname"];
		}
		for (name in names)
		{
			var path = SystemTool.getPath(name);
			Assert.notNull(path, name);
			Assert.isTrue(Path.isAbsolute(path) && FileSystem.exists(path), path);
			Assert.equals(name, Path.withoutDirectory(Path.withoutExtension(path)).toLowerCase());
		}
		Assert.isNull(SystemTool.getPath("no-such-tool"));
	}

	public function test_run()
	{
		if (Sys.systemName() == "Windows")
		{
			var key = "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion";
			var output = SystemTool.run("reg", ["query", key, "/v", "SystemRoot"]);
			Assert.notNull(output);
			Assert.isTrue(output.toLowerCase().indexOf(Sys.getEnv("SystemRoot").toLowerCase()) != -1, output);
			// What a program writes counts only when it could do what it was asked for. This writes that it found nothing
			Assert.isNull(SystemTool.run("reg", ["query", key, "/f", "openfl-none", "/k"]));
		}
		else
		{
			Assert.equals(Sys.systemName() == "Mac" ? "Darwin" : "Linux", StringTools.trim(SystemTool.run("uname", ["-s"])));
			Assert.isNull(SystemTool.run("uname", ["--no-such-option"]));
		}
		Assert.isNull(SystemTool.run("no-such-tool", []));
	}

	#if linux
	public function test_kernelVersion()
	{
		var version = StringTools.trim(SystemTool.run("uname", ["-r"]));
		Assert.equals("Linux " + version, openfl.system.Capabilities.os);
	}
	#end

	@:access(openfl.utils._internal.CharacterSet)
	public function test_codePage()
	{
		CharacterSet.__systemName = null;
		var name = CharacterSet.getSystemName();
		if (Sys.systemName() != "Windows")
		{
			Assert.equals("utf-8", name);
			return;
		}
		// PowerShell asks the system itself
		var process = new Process(Sys.getEnv("SystemRoot") + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
			["-NoProfile", "-Command", "[Text.Encoding]::Default.CodePage"]);
		var output = StringTools.trim(process.stdout.readAll().toString());
		process.close();
		var codePage = ~/(\d+)$/;
		Assert.isTrue(codePage.match(output), output);
		Assert.equals(CharacterSet.__getCodePageName(codePage.matched(1)), name);
	}
}
#end

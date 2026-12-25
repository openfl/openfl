package;

import utest.Assert;
import utest.Test;
#if macro
import haxe.macro.Context;
import sys.io.File;
import sys.io.Process;
#end

class AssetsMacroTest extends Test
{
	#if flash
	@Ignored
	#end
	public function test_filesAreNotReadForCodeCompletion()
	{
		#if !flash
		var type:String = getDisplayedType();
		Assert.isTrue(type.indexOf("Int") > -1, type);
		#end
	}

	// What Haxe says in the EmbeddedDirectory class, for the target of this test
	macro private static function getDisplayedType()
	{
		var path = Context.resolvePath("EmbeddedDirectory.hx");
		var position = File.getContent(path).indexOf(".width;") + 3;
		var args = [];
		for (classPath in Context.getClassPath())
		{
			// Haxe adds its own for the target, which is Neko for all but JavaScript
			if (classPath != "" && classPath.indexOf("_std") == -1)
			{
				args.push("-cp");
				args.push(classPath);
			}
		}
		for (name in ["lime", "openfl", "html5", "lime-cffi"])
		{
			if (Context.defined(name))
			{
				args.push("-D");
				args.push(name + "=" + Context.definedValue(name));
			}
		}
		args = args.concat(["-main", "EmbeddedDirectory", Context.defined("js") ? "-js" : "-neko", "none", "--no-output"]);
		args = args.concat(["--display", sys.FileSystem.fullPath(path) + "@" + position + "@type"]);
		var process = new Process("haxe", args);
		var output = process.stderr.readAll().toString() + process.stdout.readAll().toString();
		process.close();
		return macro $v{output};
	}
}

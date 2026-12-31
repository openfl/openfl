package;

#if macro
import haxe.io.Path;
import haxe.macro.Context;
import haxe.macro.Expr;
import sys.FileSystem;
import sys.io.File;
#end

/**
	The pictures that AIR has drawn, which are compiled into the test.
**/
class Pictures
{
	#if macro
	private static function findFolder():String
	{
		var source = Path.directory(FileSystem.fullPath(Context.resolvePath("PicturesTest.hx")));
		return Path.normalize(Path.join([source, "../pictures"]));
	}
	#end

	public static macro function embed():Expr
	{
		var folder = findFolder();
		for (file in FileSystem.readDirectory(folder))
		{
			if (Path.extension(file) == "png") Context.addResource("pictures/" + file, File.getBytes(Path.join([folder, file])));
		}
		return macro {};
	}

	/**
		The folder with the pictures, as it was named when this was compiled.
	**/
	public static macro function getFolder():Expr
	{
		return macro $v{findFolder()};
	}
}

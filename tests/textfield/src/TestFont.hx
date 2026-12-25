package;

#if (sys && lime_cffi && !flash)
import sys.FileSystem;
#end

class TestFont
{
	/**
		The name for a text format of a sans-serif font. Neko has none of the system's, so that there it is the file of
		OpenFL's own font, from wherever under the repository the suite runs.
	**/
	public static function getSans():String
	{
		#if (sys && lime_cffi && !flash)
		return find("NotoSans-Regular.ttf");
		#else
		return "_sans";
		#end
	}

	#if (sys && lime_cffi && !flash)
	public static function find(fileName:String):String
	{
		var path = "assets/fonts/" + fileName;
		var depth = 0;
		while (!FileSystem.exists(path) && depth++ < 8)
		{
			path = "../" + path;
		}
		return path;
	}
	#end
}

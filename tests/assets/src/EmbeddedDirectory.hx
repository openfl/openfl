package;

import openfl.display.BitmapData;

/**
	For AssetsMacroTest only, which asks Haxe for the type of `width` below, as an editor does. A directory has no bytes, so
	embedding it fails when its file is read.
**/
@:bitmap("assets") class EmbeddedDirectory extends BitmapData
{
	public static function getWidth():Int
	{
		return new EmbeddedDirectory(1, 1).width;
	}
}

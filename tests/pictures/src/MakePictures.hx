package;

#if (flash && make_pictures)
import openfl.desktop.NativeApplication;
import openfl.display.PNGEncoderOptions;
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
import openfl.system.Capabilities;

/**
	Draws the scenes that have no picture yet, and writes the pictures beside the tests.
**/
class MakePictures
{
	public static function run():Void
	{
		// Later versions draw some of it in another way
		if (Capabilities.version.indexOf(" 32,") == -1)
		{
			trace("The pictures are those of AIR 32, and this is " + Capabilities.version);
			NativeApplication.nativeApplication.exit(1);
			return;
		}

		var folder = new File(Pictures.getFolder());
		for (scene in Scenes.ALL)
		{
			var file = folder.resolvePath(scene.name + ".png");
			if (file.exists) continue;

			var bitmapData = PicturesTest.drawOnStage(scene.create());
			var stream = new FileStream();
			stream.open(file, FileMode.WRITE);
			stream.writeBytes(bitmapData.encode(bitmapData.rect, new PNGEncoderOptions()));
			stream.close();
			trace("Made " + scene.name + ".png");
		}
		NativeApplication.nativeApplication.exit();
	}
}
#end

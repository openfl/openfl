package flash.display3D.textures;

#if flash
import openfl.display.BitmapData;
import openfl.utils.ByteArray;

@:final extern class RectangleTexture extends TextureBase
{
	public function uploadFromBitmapData(source:BitmapData):Void;
	#if air
	public function uploadFromBitmapDataAsync(source:BitmapData):Void;
	#end
	public function uploadFromByteArray(data:ByteArray, byteArrayOffset:UInt):Void;
	#if air
	public function uploadFromByteArrayAsync(data:ByteArray, byteArrayOffset:UInt):Void;
	#end
}
#else
typedef RectangleTexture = openfl.display3D.textures.RectangleTexture;
#end

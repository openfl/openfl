package scenes;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.PixelSnapping;
import openfl.display.Sprite;
import openfl.geom.Matrix;

/**
	Bitmaps that are enlarged, made smaller, turned and mirrored, smoothed or not, and one with an alpha.
**/
class Bitmaps extends Cells
{
	public function new()
	{
		super(4, 2);

		var photo = Photo.create(12, 16);
		var large = Photo.create(120, 180);

		var soft = new BitmapData(40, 60, true, 0);
		for (y in 0...60)
		{
			for (x in 0...40)
			{
				soft.setPixel32(x, y, (Std.int(255 * x / 39) << 24) | (y % 20 < 10 ? 0xC02040 : 0x2060C0));
			}
		}

		addBitmap(photo, new Matrix(3, 0, 0, 4), false);
		addBitmap(photo, new Matrix(3, 0, 0, 4), true);
		addBitmap(large, new Matrix(1 / 3, 0, 0, 1 / 3), true);
		addBitmap(soft, new Matrix(), false);
		addBitmap(photo, new Matrix(1.6, 1.6, -1.6, 1.6), false);
		addBitmap(photo, new Matrix(1.6, 1.6, -1.6, 1.6), true);
		addBitmap(photo, new Matrix(-3, 0, 0, 4), false);
		addBitmap(soft, new Matrix(0.8, 0.3, -0.3, 0.8), true);
	}

	private function addBitmap(bitmapData:BitmapData, matrix:Matrix, smoothing:Bool):Void
	{
		var bitmap = new Bitmap(bitmapData, PixelSnapping.NEVER, smoothing);
		bitmap.x = -bitmapData.width / 2;
		bitmap.y = -bitmapData.height / 2;
		var sprite = new Sprite();
		sprite.addChild(bitmap);
		sprite.transform.matrix = matrix;
		add(sprite);
	}
}

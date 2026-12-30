package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.ColorMatrixFilter;

/**
	Color matrices: gray, swapped colors, negative, brighter, and an alpha that is made of the colors.
**/
class ColorMatrices extends Cells
{
	public function new()
	{
		super(3, 2);

		addMatrix([0.3, 0.6, 0.1, 0, 0, 0.3, 0.6, 0.1, 0, 0, 0.3, 0.6, 0.1, 0, 0, 0, 0, 0, 1, 0]);
		addMatrix([0, 1, 0, 0, 0, 0, 0, 1, 0, 40, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0]);
		addMatrix([-1, 0, 0, 0, 255, 0, -1, 0, 0, 255, 0, 0, -1, 0, 255, 0, 0, 0, 1, 0]);
		addMatrix([2, 0, 0, 0, -60, 0, 2, 0, 0, -60, 0, 0, 2, 0, -60, 0, 0, 0, 1, 0]);
		addMatrix([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0.8, 0, 0, 20]);
		// The alpha is more than all in places
		addMatrix([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0.5, 0]);
	}

	private function addMatrix(matrix:Array<Float>):Void
	{
		addFiltered(new ColorMatrixFilter(matrix));
	}

	private function addFiltered(filter:BitmapFilter):Void
	{
		var sprite = new Sprite();
		var bitmap = new Bitmap(Photo.create(40, 56));
		bitmap.x = -20;
		bitmap.y = -28;
		bitmap.filters = [filter];
		sprite.addChild(bitmap);
		add(sprite);
	}
}

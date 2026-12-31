package scenes;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.ConvolutionFilter;
import openfl.geom.Matrix;

/**
	Convolutions: sharper, embossed, edges, spread to the sides, and two that take the alpha too.
**/
class Convolutions extends Cells
{
	public function new()
	{
		super(3, 2);

		addFiltered(new ConvolutionFilter(3, 3, [0, -1, 0, -1, 5, -1, 0, -1, 0]));
		addFiltered(new ConvolutionFilter(3, 3, [-2, -1, 0, -1, 1, 1, 0, 1, 2]));
		addFiltered(new ConvolutionFilter(3, 3, [0, 1, 0, 1, -4, 1, 0, 1, 0], 1, 128));
		addFiltered(new ConvolutionFilter(5, 1, [1, 1, 1, 1, 1], 5));
		addFiltered(new ConvolutionFilter(3, 3, [1, 1, 1, 1, 1, 1, 1, 1, 1], 9, 0, false));
		addFiltered(new ConvolutionFilter(3, 3, [1, 0, 0, 0, 1, 0, 0, 0, 1], 3, 20, false));
	}

	private function addFiltered(filter:BitmapFilter):Void
	{
		// Nothing is at its edges, which are in ConvolutionEdges
		var bitmapData = new BitmapData(48, 64, true, 0);
		bitmapData.draw(Photo.create(40, 56), new Matrix(1, 0, 0, 1, 4, 4));
		var sprite = new Sprite();
		var bitmap = new Bitmap(bitmapData);
		bitmap.x = -24;
		bitmap.y = -32;
		bitmap.filters = [filter];
		sprite.addChild(bitmap);
		add(sprite);
	}
}

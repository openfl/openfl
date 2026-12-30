package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.ConvolutionFilter;

/**
	What convolutions add around an object: clamp counts from its own edges on, not from those of what was added.
**/
class ConvolutionEdges extends Cells
{
	public function new()
	{
		super(3, 1);

		addFiltered(new ConvolutionFilter(3, 3, [0, -1, 0, -1, 5, -1, 0, -1, 0]));
		addFiltered(new ConvolutionFilter(5, 1, [1, 1, 1, 1, 1], 5));
		addFiltered(new ConvolutionFilter(3, 3, [0, 0, 0, 0, 1, 0, 0, 0, 0], 1, 0, true, false, 0x00FF00, 1));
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

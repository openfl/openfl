package scenes;

import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;

/**
	Blurs of each quality, in one direction, wide ones, and two after one another.
**/
class Blurs extends Cells
{
	public function new()
	{
		super(4, 2);

		addFiltered([new BlurFilter(4, 4, 1)]);
		addFiltered([new BlurFilter(4, 4, 2)]);
		addFiltered([new BlurFilter(4, 4, 3)]);
		addFiltered([new BlurFilter(12, 0, 1)]);
		addFiltered([new BlurFilter(0, 9, 3)]);
		addFiltered([new BlurFilter(16, 16, 1)]);
		addFiltered([new BlurFilter(3, 5.5, 2)]);
		addFiltered([new BlurFilter(6, 1, 1), new BlurFilter(1, 6, 1)]);
	}

	private function addFiltered(filters:Array<BitmapFilter>):Void
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xE07030);
		sprite.graphics.drawRect(-14, -14, 20, 20);
		sprite.graphics.beginFill(0x3070C0, 0.6);
		sprite.graphics.drawCircle(4, 4, 11);
		sprite.filters = filters;
		add(sprite);
	}
}

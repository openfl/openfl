package scenes;

import openfl.display.Bitmap;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Rectangle;

/**
	Filters on objects with a scrollRect: they see only what it leaves.
**/
class ScrollRectFilters extends Cells
{
	public function new()
	{
		super(3, 1);

		addFiltered(new DropShadowFilter(4, 45, 0x000000, 1, 4, 4, 1, 3));
		addFiltered(new GlowFilter(0xE00000, 1, 6, 6, 3, 3));
		addFiltered(new BlurFilter(6, 6, 3));
	}

	private function addFiltered(filter:BitmapFilter):Void
	{
		var sprite = new Sprite();
		sprite.addChild(new Bitmap(Photo.create(60, 60)));
		sprite.scrollRect = new Rectangle(10, 20, 26, 30);
		sprite.filters = [filter];
		add(sprite);
		sprite.x -= 13;
	}
}

package scenes;

import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;

/**
	Shadows and glows: outside, inside, as a knockout, with the object hidden, strong and faint.
**/
class Shadows extends Cells
{
	public function new()
	{
		super(4, 2);

		addFiltered([new DropShadowFilter(6, 45, 0x000000, 0.7, 4, 4, 1, 1)]);
		addFiltered([new DropShadowFilter(5, 200, 0x600060, 1, 6, 6, 2, 3, true)]);
		addFiltered([new DropShadowFilter(6, 45, 0x204020, 1, 4, 4, 1, 3, false, true)]);
		addFiltered([new DropShadowFilter(8, 90, 0x000080, 1, 5, 5, 1, 2, false, false, true)]);
		addFiltered([new GlowFilter(0x2040FF, 1, 8, 8, 2, 1)]);
		addFiltered([new GlowFilter(0xFFFF00, 1, 8, 8, 3, 3, true)]);
		addFiltered([new GlowFilter(0xD02020, 0.8, 6, 6, 4, 3, false, true)]);
		addFiltered([new GlowFilter(0x008040, 1, 3, 3, 10, 1), new DropShadowFilter(4, 45, 0x000000, 0.5, 4, 4, 1, 3)]);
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

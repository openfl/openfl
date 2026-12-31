package scenes;

import openfl.display.Sprite;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BitmapFilterType;
import openfl.filters.GradientBevelFilter;
import openfl.filters.GradientGlowFilter;

/**
	Bevels and gradient filters: inside, outside, on both sides, and as a knockout.
**/
class Bevels extends Cells
{
	public function new()
	{
		super(4, 2);

		addFiltered([new BevelFilter(4, 45, 0xFFFFFF, 1, 0x000000, 1, 4, 4, 1, 3, BitmapFilterType.INNER)]);
		addFiltered([new BevelFilter(4, 45, 0xFFC000, 1, 0x4000A0, 1, 4, 4, 2, 3, BitmapFilterType.OUTER)]);
		addFiltered([new BevelFilter(4, 135, 0xFFFFFF, 0.8, 0x000000, 0.8, 6, 6, 1, 1, BitmapFilterType.FULL)]);
		addFiltered([new BevelFilter(3, 45, 0xF0F0A0, 1, 0x600000, 1, 4, 4, 1, 3, BitmapFilterType.INNER, true)]);

		var colors:Array<Color> = [0xFFFFFF, 0xC0C0C0, 0x000000];
		addFiltered([new GradientBevelFilter(4, 45, colors, [1, 0, 1], [0, 128, 255], 4, 4, 1, 3, BitmapFilterType.INNER)]);
		addFiltered([new GradientBevelFilter(4, 225, colors, [1, 0, 1], [0, 128, 255], 5, 5, 2, 3, BitmapFilterType.FULL)]);

		colors = [0xFFFFFF, 0xFF0000, 0xFFFF00, 0x00C0FF];
		addFiltered([new GradientGlowFilter(0, 45, colors, [0, 1, 1, 1], [0, 63, 126, 255], 10, 10, 2, 3, BitmapFilterType.OUTER)]);
		addFiltered([new GradientGlowFilter(4, 45, colors, [0, 1, 1, 1], [0, 63, 126, 255], 6, 6, 1, 3, BitmapFilterType.INNER)]);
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

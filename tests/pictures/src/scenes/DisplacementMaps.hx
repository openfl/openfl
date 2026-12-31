package scenes;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BitmapDataChannel;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.DisplacementMapFilter;
import openfl.filters.DisplacementMapFilterMode;
import openfl.geom.Point;

/**
	Displacement maps, with each way to treat what comes from outside.
**/
class DisplacementMaps extends Cells
{
	public function new()
	{
		super(3, 1);

		// Red moves the pixels to the side, and green up and down
		var map = new BitmapData(40, 56, false);
		for (y in 0...56)
		{
			for (x in 0...40)
			{
				var red = Math.round(128 + 127 * Math.sin(y / 5));
				var green = Math.round(255 * x / 39);
				map.setPixel(x, y, (red << 16) | (green << 8));
			}
		}
		addFiltered(new DisplacementMapFilter(map, new Point(), BitmapDataChannel.RED, BitmapDataChannel.GREEN, 10, 0, DisplacementMapFilterMode.CLAMP));
		addFiltered(new DisplacementMapFilter(map, new Point(), BitmapDataChannel.RED, BitmapDataChannel.GREEN, 0, 20, DisplacementMapFilterMode.WRAP));
		addFiltered(new DisplacementMapFilter(map, new Point(), BitmapDataChannel.RED, BitmapDataChannel.GREEN, 12, 12, DisplacementMapFilterMode.COLOR, 0x00FF00, 0.5));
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

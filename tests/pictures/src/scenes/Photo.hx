package scenes;

import openfl.display.BitmapData;

/**
	Something like a photo: soft in most places, with a hard edge and all colors in it.
**/
class Photo
{
	public static function create(width:Int, height:Int):BitmapData
	{
		var bitmapData = new BitmapData(width, height, false);
		for (y in 0...height)
		{
			for (x in 0...width)
			{
				var across = x / (width - 1);
				var down = y / (height - 1);
				var red = 1 - across;
				var green = down;
				var blue = Math.abs(1 - across - down);
				// A hill in front of the sky
				if (down > 0.6 + 1.6 * (across - 0.5) * (across - 0.5))
				{
					red *= 0.4;
					blue *= 0.3;
				}
				bitmapData.setPixel(x, y, (Math.round(red * 0xFF) << 16) | (Math.round(green * 0xFF) << 8) | Math.round(blue * 0xFF));
			}
		}
		return bitmapData;
	}
}

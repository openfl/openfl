package;

import openfl.display.Shape;
import openfl.filters.DropShadowFilter;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 draws.
**/
class ShadowShaderTest extends Test
{
	public function test_noShadowOnTheOtherSide():Void
	{
		if (TestDrawing.skip()) return;

		for (kind in ["shadow", "knockout", "hideObject"])
		{
			for (angle in [0, 90, 180, 270])
			{
				var shape = new Shape();
				shape.graphics.beginFill(0x0000FF);
				shape.graphics.drawRect(16, 16, 8, 8);
				shape.filters = [new DropShadowFilter(8, angle, 0xFF00FF, 1, 2, 2, 1, 1, false, kind == "knockout", kind == "hideObject")];
				var bitmapData = TestDrawing.draw(shape, 40, 40);

				var down = angle % 180 != 0;
				var isBefore = angle > 90;
				var from = isBefore ? 10 : 26;
				TestDrawing.equalPixels("ffff00ff ffff00ff ffff00ff ffff00ff", bitmapData, down ? 20 : from, down ? from : 20, down);
				// The two pixels at the object, which the blur of a shadow without a distance would reach
				from = isBefore ? 24 : 14;
				TestDrawing.equalPixels("0 0", bitmapData, down ? 20 : from, down ? from : 20, down);
				if (kind == "shadow") TestDrawing.equalPixels("ff0000ff", bitmapData, 20, 20);
				else TestDrawing.equalPixels("0 0 0 0", bitmapData, 18, 20);
			}
		}
	}
}

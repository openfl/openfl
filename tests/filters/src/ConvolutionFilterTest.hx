package;

import openfl.display.BitmapData;
import openfl.filters.ConvolutionFilter;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class ConvolutionFilterTest extends Test
{
	public function test_new_()
	{
		var filter = new ConvolutionFilter();
		Assert.equals("0 0 0 1 0 true true 0 0", getValues(filter));

		filter = new ConvolutionFilter(-2, 20, [3, 1], 2, 1.5, false, false, 0x80FF8040, 1.5);
		Assert.equals("0 15 0 2 1.5 false false 16744512 1", getValues(filter));

		// there is one value for each place, no more and no less
		Assert.equals("3", new ConvolutionFilter(1, 1, [3, 1, 2]).matrix.join(","));
		Assert.equals("3,1,0,0", new ConvolutionFilter(2, 2, [3, 1]).matrix.join(","));
		Assert.equals("0,0", new ConvolutionFilter(2, 1).matrix.join(","));
	}

	public function test_limits()
	{
		var filter = new ConvolutionFilter();
		filter.alpha = 1.5;
		Assert.equals(1, filter.alpha);
		filter.alpha = -2.25;
		Assert.equals(0, filter.alpha);
		filter.alpha = Math.NaN;
		Assert.equals(0, filter.alpha);
		filter.color = 0xFFFFFFFF;
		Assert.equals(0xFFFFFF, filter.color);
		filter.matrixX = 16;
		Assert.equals(15, filter.matrixX);
		filter.matrixY = -1;
		Assert.equals(0, filter.matrixY);
	}

	public function test_matrix()
	{
		// without columns and rows there is no place for any values
		var filter = new ConvolutionFilter();
		filter.matrix = [3, 1, 2];
		Assert.equals(0, filter.matrix.length);

		filter.matrixX = 3;
		filter.matrixY = 2;
		Assert.equals("0,0,0,0,0,0", filter.matrix.join(","));

		filter.matrix = [1, 2, 3, 4, 5, 6, 7];
		Assert.equals("1,2,3,4,5,6", filter.matrix.join(","));

		// a copy
		filter.matrix.push(7);
		Assert.equals(6, filter.matrix.length);
	}

	public function test_clone()
	{
		var filter = new ConvolutionFilter(2, 1, [3, 1], 2, 1.5, false, false, 0xFF8040, 0.2);
		var clone:ConvolutionFilter = cast filter.clone();
		Assert.equals("2 1 2 2 1.5 false false 16744512 0.2", getValues(clone));
		Assert.equals("3,1", clone.matrix.join(","));
	}

	public function test_applyFilterWithoutTransparency()
	{
		// AIR 32: there is no alpha that could be filtered, so that nothing shows through
		var bitmapData = new BitmapData(4, 4, false, 0xFF0000);
		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new ConvolutionFilter(1, 1, [0.5], 1, 0, false));
		Assert.isFalse(bitmapData.transparent);
		Assert.equals("FF7F0000", StringTools.hex(bitmapData.getPixel32(1, 1), 8));

		var target = new BitmapData(4, 4, false, 0x00FF00);
		target.applyFilter(new BitmapData(4, 4, false, 0xFF0000), target.rect, new Point(), new ConvolutionFilter(1, 1, [0.5], 1, 0, false));
		Assert.equals("FF7F0000", StringTools.hex(target.getPixel32(1, 1), 8));
	}

	public function test_applyFilter()
	{
		// AIR 32 gives these pixels
		check(new ConvolutionFilter(3, 3, [for (i in 0...9) 1.0], 9), [
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 ff552a1c 808d481c ff552a1c 00000000",
			"00000000 ff552a1c ff8d471c ff583127 00000000",
			"00000000 00000000 00000000 00000000 ff2a2a2a"
		]);
		check(new ConvolutionFilter(3, 3, [for (i in 0...9) 1.0], 9, 20, false), [
			"30302015 3e312131 5a4c3030 3e312131 30302015",
			"4c4d2f14 77693e2f afa05a30 77693e2f 4c4d2f14",
			"4c4d2f14 77693e2f afa05a30 936c453b 85523d28",
			"30302015 4c4d2f14 69683f13 85523d28 a13e3e3e"
		]);
		check(new ConvolutionFilter(3, 3, [0, -1, 0, -1, 5, -1, 0, -1, 0]), [
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 ffffff00 800000ff ffffff00 00000000",
			"00000000 ffffff00 ffffff00 ffffff00 00000000",
			"00000000 00000000 00000000 00000000 ff60c0ff"
		]);
		check(new ConvolutionFilter(2, 1, [1, 0], 1, 0, false), [
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 00000000 ffff8000 800000ff ffff8000",
			"00000000 00000000 ffff8000 ffff8000 ffff8000",
			"00000000 00000000 00000000 00000000 00000000"
		]);
		check(new ConvolutionFilter(4, 1, [1, 2, 3, 4], 0, 0, false, false), [
			"00000000 00000000 00000000 00000000 00000000",
			"ffffff00 ffffffff ffffffff ffffffff ffffffff",
			"ffffff00 ffffff00 ffffff00 ffffff00 ffffff00",
			"00000000 00000000 00000000 ff80ffff ff60c0ff"
		]);
		check(new ConvolutionFilter(5, 5, [for (i in 0...25) 1.0], 25, 0, false, false, 0x00FF00, 0.5), [
			"751eb20b 7a329f0a 6a327f0a 7a329f0a 751eb20b",
			"651e920a 6532740a 5b354e0e 7034760e 6f1e950e",
			"651e920a 6532740a 5b354e0e 7034760e 6f1e950e",
			"751eb20b 7a329f0a 7534830d 8434a00e 7f1eb50e"
		]);
		check(new ConvolutionFilter(5, 4, [1, 0, -1, 0.5, 2, 1, 0, -1, 0.5, 2, 1, 0, -1, 0.5, 2, 1, 0, -1, 0.5, 2], -4, 60, false), [
			"00000000 00000000 3c1e2a7b 3c3b3b3b 1c404000",
			"00000000 00000000 5c3d3d7a 3c3b3b3b 00000000",
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 00000000 00000000 00000000 00000000"
		]);
		check(new ConvolutionFilter(1, 1, [0.5], 1, -10), [
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 ff753600 80000076 ff753600 00000000",
			"00000000 ff753600 ff753600 ff753600 00000000",
			"00000000 00000000 00000000 00000000 ff061626"
		]);
		check(new ConvolutionFilter(0, 3, [1, 1, 1]), [
			"00000000 00000000 00000000 00000000 00000000",
			"00000000 ffff8000 800000ff ffff8000 00000000",
			"00000000 ffff8000 ffff8000 ffff8000 00000000",
			"00000000 00000000 00000000 00000000 ff204060"
		]);
	}

	private static function check(filter:ConvolutionFilter, rows:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var source = new BitmapData(5, 4, true, 0);
		source.fillRect(new Rectangle(1, 1, 3, 2), 0xFFFF8000);
		source.setPixel32(2, 1, 0x800000FF);
		source.setPixel32(4, 3, 0xFF204060);

		var result = new BitmapData(5, 4, true, 0);
		result.applyFilter(source, source.rect, new Point(), filter);

		for (y in 0...4)
		{
			var pixels = [for (x in 0...5) result.getPixel32(x, y)];
			var expected = [for (pixel in rows[y].split(" ")) Std.parseInt("0x" + pixel)];
			var difference = 0.0;

			for (x in 0...5)
			{
				for (shift in [24, 16, 8, 0])
				{
					// a color counts as much as its alpha shows it
					var first = ((expected[x] >> shift) & 0xFF) * (shift == 24 ? 1 : (expected[x] >>> 24) / 0xFF);
					var second = ((pixels[x] >> shift) & 0xFF) * (shift == 24 ? 1 : (pixels[x] >>> 24) / 0xFF);
					difference = Math.max(difference, Math.abs(first - second));
				}
			}

			Assert.isTrue(difference <= 1.5, "row " + y + " is " + [for (pixel in pixels) StringTools.hex(pixel, 8).toLowerCase()].join(" "), pos);
		}
	}

	private static function getValues(filter:ConvolutionFilter):String
	{
		return ([
			filter.matrixX, filter.matrixY, filter.matrix.length, filter.divisor, filter.bias, filter.preserveAlpha, filter.clamp, filter.color, filter.alpha
		] : Array<Dynamic>).join(" ");
	}
}

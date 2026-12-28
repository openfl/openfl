package;

import openfl.display.BitmapData;
import openfl.filters.DisplacementMapFilter;
import openfl.geom.Point;
import utest.Assert;
import utest.Test;

class DisplacementMapFilterTest extends Test
{
	public function test_limits()
	{
		var filter = new DisplacementMapFilter(new BitmapData(2, 2), new Point(1.5, -2.5), 1, 2, -1e9, 70000, "color", 0x80FF8040, 1.5);
		Assert.equals("1 -2 -65535 65535 16744512 1", getValues(filter));

		filter.mapPoint = new Point(-1.5, 2.25);
		filter.scaleX = 1e9;
		filter.scaleY = -1e9;
		filter.color = 0xFFFFFFFF;
		filter.alpha = -2.25;
		Assert.equals("-1 2 65535 -65535 16777215 0", getValues(filter));

		filter.scaleX = 65534.5;
		filter.alpha = Math.NaN;
		Assert.equals("-1 2 65534.5 -65535 16777215 0", getValues(filter));
	}

	public function test_mapPointIsCopied()
	{
		var point = new Point(1, 2);
		var filter = new DisplacementMapFilter(new BitmapData(2, 2), point);
		point.x = 5;
		Assert.equals(1, filter.mapPoint.x);

		filter.mapPoint = point;
		point.x = 6;
		Assert.equals(5, filter.mapPoint.x);
	}

	private static function getValues(filter:DisplacementMapFilter):String
	{
		return [filter.mapPoint.x, filter.mapPoint.y, filter.scaleX, filter.scaleY, filter.color, filter.alpha].join(" ");
	}
}

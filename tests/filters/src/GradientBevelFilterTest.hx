package;

import openfl.errors.TypeError;
import openfl.filters.GradientBevelFilter;
import utest.Assert;
import utest.Test;

class GradientBevelFilterTest extends Test
{
	private static function getGradient(filter:GradientBevelFilter):String
	{
		return filter.colors.join(",") + " " + [for (alpha in filter.alphas) Math.round(alpha * 255)].join(",") + " " + filter.ratios.join(",");
	}

	private static function getMessage(change:Void->Void):String
	{
		try
		{
			change();
		}
		catch (e:TypeError)
		{
			return e.errorID + " " + e.message;
		}

		return null;
	}

	public function test_new_()
	{
		var filter = new GradientBevelFilter();
		Assert.equals("4 45 4 4 1 1 inner false", ([
			filter.distance, filter.angle, filter.blurX, filter.blurY, filter.strength, filter.quality, filter.type, filter.knockout
		] : Array<Dynamic>).join(" "));
		Assert.equals("  ", getGradient(filter));

		filter = new GradientBevelFilter(4, 765, [1, 2], [1, 1], [1, 1], -4, 400, 255.5, 100, "x", true);
		Assert.equals("4 45 0 255 255 15 full true", ([
			filter.distance, filter.angle, filter.blurX, filter.blurY, filter.strength, filter.quality, filter.type, filter.knockout
		] : Array<Dynamic>).join(" "));
	}

	public function test_gradientOfNew()
	{
		// the last colors are opaque without an alpha
		Assert.equals("1,2,3 127,255,255 10,20,30", getGradient(new GradientBevelFilter(4, 45, [1, 2, 3], [0.5], [10, 20, 30])));
		Assert.equals("1,2,3 127,63,255 10,255,0", getGradient(new GradientBevelFilter(4, 45, [1, 2, 3], [0.5, 0.25, 2, 1], [10, 300, -5, 7])));
		Assert.equals("1,2,3 0,0,0 0,0,0", getGradient(new GradientBevelFilter(4, 45, [1, 2, 3])));
		Assert.equals("  ", getGradient(new GradientBevelFilter(4, 45, null, [1], [1])));

		var many = [for (i in 0...20) i];
		Assert.equals(16, new GradientBevelFilter(4, 45, many, [for (i in many) 1.0], many).colors.length);
	}

	public function test_colors()
	{
		var filter = new GradientBevelFilter(4, 45, [1, 2, 3], [0.5, 0.25, 1], [10, 20, 30]);
		filter.colors = [7];
		Assert.equals("7 127 10", getGradient(filter));

		// what the colors after it had is there still, and the ones never used have no alpha
		filter.colors = [7, 8, 0xFFFFFFFF, 9];
		Assert.equals("7,8,16777215,9 127,63,255,0 10,20,30,0", getGradient(filter));

		// a copy
		filter.colors.push(1);
		Assert.equals(4, filter.colors.length);
	}

	public function test_alphas()
	{
		var filter = new GradientBevelFilter(4, 45, [1, 2, 3], [0.5, 0.25, 0], [10, 20, 30]);
		filter.alphas = [0.2];
		Assert.equals("1,2,3 51,255,255 10,20,30", getGradient(filter));

		filter.alphas = [Math.NaN, -1, 0.1, 1];
		Assert.equals("1,2,3 0,0,25 10,20,30", getGradient(filter));
	}

	public function test_ratios()
	{
		var filter = new GradientBevelFilter(4, 45, [1, 2, 3], [0.5, 0.25, 1], [10, 20, 30]);
		filter.ratios = [-3, 1000, 5, 6];
		Assert.equals("1,2,3 127,63,255 0,255,5", getGradient(filter));

		// there are only as many colors as there are ratios
		filter.ratios = [5];
		Assert.equals("1 127 5", getGradient(filter));
	}

	public function test_type()
	{
		var filter = new GradientBevelFilter();

		for (type in ["outer", "full", "inner"])
		{
			filter.type = type;
			Assert.equals(type, filter.type);
		}

		filter.type = "x";
		Assert.equals("full", filter.type);
	}

	public function test_null()
	{
		var filter = new GradientBevelFilter(4, 45, [1], [1], [1]);
		Assert.equals("2007 Error #2007: Parameter colors Array must be non-null.", getMessage(function() filter.colors = null));
		Assert.equals("2007 Error #2007: Parameter alphas Array must be non-null.", getMessage(function() filter.alphas = null));
		Assert.equals("2007 Error #2007: Parameter ratios must be non-null.", getMessage(function() filter.ratios = null));
		Assert.equals("2007 Error #2007: Parameter type must be non-null.", getMessage(function() filter.type = null));
		Assert.equals("1 255 1", getGradient(filter));
	}

	public function test_clone()
	{
		var filter = new GradientBevelFilter(5, 90, [1, 2], [0.5, 1], [10, 20], 6, 7, 2, 3, "outer", true);
		var clone:GradientBevelFilter = cast filter.clone();
		filter.colors = [];

		Assert.equals("1,2 127,255 10,20", getGradient(clone));
		Assert.equals("5 90 6 7 2 3 outer true", ([
			clone.distance, clone.angle, clone.blurX, clone.blurY, clone.strength, clone.quality, clone.type, clone.knockout
		] : Array<Dynamic>).join(" "));
	}
}

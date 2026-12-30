package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class GlowFilterTest extends Test
{
	public function test_alpha()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.alpha;

		Assert.notNull(exists);
	}

	#if flash
	@Ignored
	#end
	public function test_alphaAppliedOnTheLastBlurPass()
	{
		#if !flash
		// applied on every pass, the alpha would be raised to the power of the number of passes
		var glowFilter = new GlowFilter(0xFF0000, 0.5, 8, 8, 2, 2);
		var passes:Int = @:privateAccess (glowFilter.__horizontalPasses + glowFilter.__verticalPasses);
		Assert.isTrue(passes > 1);

		for (pass in 0...passes)
		{
			var shader:Dynamic = @:privateAccess glowFilter.__initShader(null, pass, null);
			Assert.equals(pass == passes - 1 ? 0.5 : 1.0, shader.uColor.value[3], "pass " + pass);
		}
		#end
	}

	public function test_onlyTheAlphaIsBlurred()
	{
		// a glow and a shadow have one color, whatever the colors of the object are
		for (filter in [new GlowFilter(0x3366CC, 1, 6, 4, 2, 2, false, true), new DropShadowFilter(0, 0, 0x3366CC, 1, 6, 4, 2, 2, false, true)])
		{
			var results = [];

			for (color in [0x000000, 0xFF8000])
			{
				var bitmapData = new BitmapData(24, 24, true, 0);
				bitmapData.fillRect(new Rectangle(8, 8, 8, 8), 0xFF000000 | color);
				bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), (filter : BitmapFilter));
				results.push([for (x in 0...24) StringTools.hex(bitmapData.getPixel32(x, 7), 8)].join(" "));
			}

			Assert.equals(results[0], results[1]);
			Assert.isTrue(results[0].indexOf("8C3366CC") >= 0, results[0]);
		}
	}

	public function test_blurX()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.blurX;

		Assert.notNull(exists);
	}

	public function test_blurY()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.blurY;

		Assert.notNull(exists);
	}

	public function test_color()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.color;

		Assert.notNull(exists);
	}

	public function test_inner()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.inner;

		Assert.notNull(exists);
	}

	public function test_knockout()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.knockout;

		Assert.notNull(exists);
	}

	public function test_quality0()
	{
		// Without a pass there is no blur, but the color is there. A square from 20 to 40 in AIR 32
		function draw(filter:BitmapFilter, from:Int):Array<Int>
		{
			var shape = new Shape();
			shape.graphics.beginFill(0x000000);
			shape.graphics.drawRect(20, 20, 20, 20);
			shape.filters = [filter];

			var bitmapData = new BitmapData(60, 60, false, 0xFFFFFF);
			bitmapData.draw(shape);
			return [for (x in from...from + 6) bitmapData.getPixel(x, 30)];
		}

		Assert.same([0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0x000000, 0x000000, 0x000000], draw(new BlurFilter(10, 10, 0), 17));
		Assert.same([0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0x000000, 0x000000, 0x000000], draw(new GlowFilter(0xFF0000, 1, 10, 10, 2, 0), 17));
		Assert.same([0x000000, 0xFF0000, 0xFF0000, 0xFF0000, 0xFF0000, 0xFFFFFF], draw(new DropShadowFilter(4, 0, 0xFF0000, 1, 10, 10, 2, 0), 39));
		// a bevel of four pixels, light on the one side and dark on the other
		Assert.same([0xFFFFFF, 0x00FF00, 0x00FF00, 0x00FF00, 0x00FF00, 0x000000], draw(new BevelFilter(4, 0, 0x00FF00, 1, 0, 1, 10, 10, 1, 0), 19));
		Assert.same([0x000000, 0x0000FF, 0x0000FF, 0x0000FF, 0x0000FF, 0xFFFFFF], draw(new BevelFilter(4, 0, 0, 1, 0x0000FF, 1, 10, 10, 1, 0), 35));
	}

	public function test_quality()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.quality;

		Assert.notNull(exists);
	}
	public function test_limits()
	{
		var filter = new GlowFilter(0x80FF8040, 1.5, -1, 300, -2, 20);
		Assert.equals(0xFF8040, filter.color);
		Assert.equals("1 0 255 0 15", filter.alpha + " " + filter.blurX + " " + filter.blurY + " " + filter.strength + " " + filter.quality);

		filter.color = 0x01000002;
		filter.alpha = -1;
		filter.blurX = 300;
		filter.blurY = -1;
		filter.strength = 2.5;
		filter.quality = -1;
		Assert.equals(2, filter.color);
		Assert.equals("0 255 0 2.5 0", filter.alpha + " " + filter.blurX + " " + filter.blurY + " " + filter.strength + " " + filter.quality);
	}


	public function test_strength()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		var exists = glowFilter.strength;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var glowFilter = new GlowFilter();
		Assert.notNull(glowFilter);
	}
}

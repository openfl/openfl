package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Point;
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

	#if (flash || !lime)
	@Ignored
	#end
	@:access(openfl.geom.ColorTransform)
	public function test_onlyTheAlphaIsBlurred()
	{
		#if (!flash && lime)
		// a glow and a shadow have one color, so blurring only the alpha gives the same pixels
		var source = new BitmapData(24, 24, true, 0);
		for (y in 4...20)
		{
			for (x in 4...20)
			{
				source.setPixel32(x, y, (((x * 37 + y * 91) & 0xFF) << 24) | ((x * 9) << 16) | ((y * 11) << 8) | 0x40);
			}
		}

		for (filter in [new GlowFilter(0x3366CC, 0.7, 6, 4, 2, 2), new DropShadowFilter(0, 0, 0x3366CC, 0.7, 6, 4, 2, 2)])
		{
			var expected = new BitmapData(24, 24, true, 0);
			var expectedSource = source.clone();
			var image = lime._internal.graphics.ImageDataUtil.gaussianBlur(expected.image, expectedSource.image, source.image.rect,
				new lime.math.Vector2(), 6, 4, 2, 2);
			image.colorTransform(image.rect, new ColorTransform(0, 0, 0, 0.7, 0x33, 0x66, 0xCC, 0).__toLimeColorMatrix());
			if (image != expected.image) expected = expectedSource;

			var result = @:privateAccess (filter : BitmapFilter).__applyFilter(new BitmapData(24, 24, true, 0), source.clone(), source.rect, new Point());
			var wrong = 0;
			for (y in 0...24)
			{
				for (x in 0...24)
				{
					if (result.getPixel32(x, y) != expected.getPixel32(x, y)) wrong++;
				}
			}
			Assert.equals(0, wrong);
			Assert.notEquals(0, result.getPixel32(12, 12));
		}
		#end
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

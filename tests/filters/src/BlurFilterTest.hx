package;

import openfl.filters.BlurFilter;
import utest.Assert;
import utest.Test;

class BlurFilterTest extends Test
{
	public function test_new_()
	{
		var blur = new BlurFilter();

		Assert.equals(4.0, blur.blurX);
		Assert.equals(4.0, blur.blurY);

		Assert.equals(1, blur.quality);

		blur = new BlurFilter(1.0, 2.0, 3);

		Assert.equals(1.0, blur.blurX);
		Assert.equals(2.0, blur.blurY);

		Assert.equals(3, blur.quality);
	}

	public function test_blurX()
	{
		var blur = new BlurFilter();
		blur.blurX = 123.234;

		Assert.equals(123.234, blur.blurX);
	}

	public function test_blurY()
	{
		var blur = new BlurFilter();
		blur.blurY = 31.31;

		Assert.equals(31.31, blur.blurY);
	}

	public function test_quality()
	{
		var blur = new BlurFilter();
		blur.quality = 2;

		Assert.equals(2, blur.quality);
	}
	public function test_limits()
	{
		var filter = new BlurFilter(-1, 300, 20);
		Assert.equals("0 255 15", filter.blurX + " " + filter.blurY + " " + filter.quality);

		filter.blurX = 300;
		filter.blurY = -1;
		filter.quality = -1;
		Assert.equals("255 0 0", filter.blurX + " " + filter.blurY + " " + filter.quality);
	}


	#if !flash
	// What the shader does to one white pixel in a row, with the numbers that it gets
	private function blurPixel(blur:Float, quality:Int):Array<Int>
	{
		var center = 20;
		var row = [for (i in 0...41) i == center ? 255.0 : 0.0];
		var shader = @:privateAccess BlurFilter.__blurShader;
		var passes = @:privateAccess new BlurFilter(blur, 0, quality).__horizontalPasses;

		for (pass in 0...passes)
		{
			shader.setBlur(true, blur);
			var box:Array<Float> = shader.uBox.value;
			var next = [];
			for (x in 0...row.length)
			{
				var read = function(at:Float):Float
				{
					// between two pixels a texture gives something of both
					var first = Math.floor(at);
					var part = at - first;
					var pixel = function(i:Int) return i < 0 || i >= row.length ? 0.0 : row[i];
					return pixel(first) * (1 - part) + pixel(first + 1) * part;
				}
				var sum = row[x];
				for (i in 0...Std.int(box[0]))
				{
					sum += (read(x - i * 2 - 1.5) + read(x + i * 2 + 1.5)) * 2;
				}
				sum += (read(x - box[1]) + read(x + box[1])) * box[2];
				next.push(Math.ffloor(sum * box[3] + 0.05));
			}
			row = next;
		}

		return [for (value in row) if (value > 0) Std.int(value)];
	}

	public function test_blurIsTheAverageOfABox()
	{
		// what AIR 32 makes of one pixel
		Assert.same([255], blurPixel(1, 1));
		Assert.same([76, 102, 76], blurPixel(2.5, 1));
		Assert.same([31, 63, 63, 63, 31], blurPixel(4, 1));
		Assert.same([51, 51, 51, 51, 51], blurPixel(5, 1));
		Assert.same([21, 42, 42, 42, 42, 42, 21], blurPixel(6, 1));
		Assert.same([6, 27, 56, 71, 56, 27, 6], blurPixel(2.5, 3));
		Assert.same([2, 8, 18, 30, 41, 45, 41, 30, 18, 8, 2], blurPixel(4, 3));
		Assert.same([2, 6, 12, 20, 30, 36, 38, 36, 30, 20, 12, 6, 2], blurPixel(5, 3));
		Assert.same([2, 5, 9, 14, 20, 26, 29, 30, 29, 26, 20, 14, 9, 5, 2], blurPixel(6, 3));
	}

	public function test_passes()
	{
		// there is one pass in each direction for each step of the quality
		var blur = new BlurFilter(8, 0, 2);
		Assert.equals(2, @:privateAccess blur.__numShaderPasses);
		blur.blurY = 4;
		Assert.equals(4, @:privateAccess blur.__numShaderPasses);
		blur.quality = 3;
		Assert.equals(6, @:privateAccess blur.__numShaderPasses);
		blur.quality = 0;
		Assert.equals(0, @:privateAccess blur.__numShaderPasses);
	}

	@:access(openfl.filters.BitmapFilter)
	public function test_room()
	{
		var reach = [for (quality in [0, 1, 2, 3, 15]) new BlurFilter(255, 10, quality).__leftExtension];
		Assert.same([0, 257, 385, 513, 857], reach);
		Assert.equals(35, new BlurFilter(10, 10, 15).__leftExtension);
	}
	#end
}

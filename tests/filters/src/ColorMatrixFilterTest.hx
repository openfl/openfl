package;

import openfl.display.BitmapData;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.Point;
import utest.Assert;
import utest.Test;

class ColorMatrixFilterTest extends Test
{
	public function test_new_()
	{
		var identity = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
		var matrix = [1.0, 2.0, 3.0];

		var color = new ColorMatrixFilter();
		var color_matrix = color.matrix;

		Assert.equals(identity.length, color_matrix.length);

		for (i in 0...color_matrix.length)
		{
			Assert.equals(identity[i], color_matrix[i]);
		}

		color = new ColorMatrixFilter(matrix);
		color_matrix = color.matrix;

		#if flash
		Assert.equals(20, color_matrix.length);
		#else
		Assert.equals(matrix.length, color_matrix.length);
		#end

		#if flash
		for (i in 0...color_matrix.length)
		{
			if (i < matrix.length)
			{
				Assert.equals(matrix[i], color_matrix[i]);
			}
			else
			{
				Assert.equals(0.0, color_matrix[i]);
			}
		}
		#else
		for (i in 0...matrix.length)
		{
			Assert.equals(matrix[i], color_matrix[i]);
		}
		#end
	}

	public function test_clone()
	{
		var matrix = [1.0, 2.0, 3.0];

		var color = new ColorMatrixFilter(matrix);
		var color_clone = color.clone();

		Assert.isOfType(color_clone, ColorMatrixFilter);

		var result = cast(color_clone, ColorMatrixFilter).matrix;

		for (i in 0...matrix.length)
		{
			Assert.equals(matrix[i], result[i]);
		}
	}

	public function test_matrix()
	{
		var identity = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];
		var matrix = [5.0, 1.0, 3.0];

		var color = new ColorMatrixFilter();
		var color_matrix:Array<Float> = null;

		#if !flash
		color.matrix = null;

		var color_matrix = color.matrix;

		Assert.equals(identity.length, color_matrix.length);

		for (i in 0...color_matrix.length)
		{
			Assert.equals(identity[i], color_matrix[i]);
		}
		#end

		color.matrix = matrix;

		color_matrix = color.matrix;

		#if flash
		Assert.equals(20, color_matrix.length);
		#else
		Assert.equals(matrix.length, color_matrix.length);
		#end

		#if flash
		for (i in 0...color_matrix.length)
		{
			if (i < matrix.length)
			{
				Assert.equals(matrix[i], color_matrix[i]);
			}
			else
			{
				Assert.equals(0.0, color_matrix[i]);
			}
		}
		#else
		for (i in 0...matrix.length)
		{
			Assert.equals(matrix[i], color_matrix[i]);
		}
		#end
	}

	public function test_matrixIsCopied()
	{
		var matrix = [for (i in 0...20) i % 6 == 0 ? 1.0 : 0.0];
		var filter = new ColorMatrixFilter(matrix);
		matrix[18] = 0.5;
		Assert.equals(1, filter.matrix[18]);
	}

	public function test_shortMatrix()
	{
		// the values that are missing are 0
		var bitmapData = new BitmapData(2, 1, true, 0);
		bitmapData.setPixel32(0, 0, 0xFF804020);
		bitmapData.setPixel32(1, 0, 0xFFFF8000);
		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new ColorMatrixFilter([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1]));

		// what was red is the alpha
		Assert.equals(0x80, bitmapData.getPixel32(0, 0) >>> 24);
		Assert.equals(0xFFFF8000, bitmapData.getPixel32(1, 0));

		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new ColorMatrixFilter([1, 0, 0]));
		Assert.equals(0, bitmapData.getPixel32(1, 0));
	}
}

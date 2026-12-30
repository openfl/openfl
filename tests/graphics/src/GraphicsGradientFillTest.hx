package;

import openfl.display.BitmapData;
import openfl.display.GradientType;
import openfl.display.GraphicsGradientFill;
import openfl.display.InterpolationMethod;
import openfl.display.Shape;
import openfl.display.SpreadMethod;
import openfl.geom.Matrix;
import utest.Assert;
import utest.Test;

class GraphicsGradientFillTest extends Test
{
	public function test_alphas()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		gradientFill.alphas = [];
		var exists = gradientFill.alphas;

		Assert.notNull(exists);
	}

	public function test_colors()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		gradientFill.colors = [];
		var exists = gradientFill.colors;

		Assert.notNull(exists);
	}

	public function test_focalPointRatio()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		var exists = gradientFill.focalPointRatio;

		Assert.notNull(exists);
	}

	public function test_interpolationMethod()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		var exists = gradientFill.interpolationMethod;

		Assert.notNull(exists);
	}

	public function test_matrix()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		gradientFill.matrix = new Matrix();
		var exists = gradientFill.matrix;

		Assert.notNull(exists);
	}

	public function test_ratios()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		gradientFill.ratios = [];
		var exists = gradientFill.ratios;

		Assert.notNull(exists);
	}

	public function test_spreadMethod()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		var exists = gradientFill.spreadMethod;

		Assert.notNull(exists);
	}

	public function test_type()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();
		var exists = gradientFill.type;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var gradientFill = new GraphicsGradientFill();

		Assert.notNull(gradientFill);
	}

	public function test_linearRGB()
	{
		// What AIR 32 draws. Its last pixel, at 255, has the last color already, which others come to a pixel later
		checkLinearRGB([0x000000, 0xFFFFFF], [1, 1], [0, 255], [
			0xFF000000, 0xFF464646, 0xFF636363, 0xFF898989, 0xFFA5A5A5, 0xFFBBBBBB, 0xFFCFCFCF, 0xFFE0E0E0, 0xFFF0F0F0
		]);
		checkLinearRGB([0xFF0000, 0x0000FF], [1, 1], [0, 255], [
			0xFFFE0000, 0xFFF70046, 0xFFF00063, 0xFFE00089, 0xFFCE00A5, 0xFFBB00BB, 0xFFA400CF, 0xFF8800E0, 0xFF6100F0
		]);
		checkLinearRGB([0x204060, 0xE0C080, 0x101010], [1, 0.5, 1], [0, 100, 255], [
			0xFF1C3F5E, 0xEA626263, 0xD6877B6A, 0xADB79F73, 0x84DABB7B, 0x96CCAD74, 0xB0B29865, 0xCA957E52, 0xE56B5A3A
		]);
	}

	public function test_linearRGB_spreadMethod()
	{
		for (type in [GradientType.LINEAR, GradientType.RADIAL])
		{
			var once = drawLinearRGB(type, [0x000000, 0xFFFFFF], [1, 1], [0, 255], 128, SpreadMethod.PAD);
			var repeated = drawLinearRGB(type, [0x000000, 0xFFFFFF], [1, 1], [0, 255], 128, SpreadMethod.REPEAT);
			var reflected = drawLinearRGB(type, [0x000000, 0xFFFFFF], [1, 1], [0, 255], 128, SpreadMethod.REFLECT);

			// A circle's gradient goes from its centre, at 64, to its edge
			var start = type == GradientType.LINEAR ? 0 : 64;
			var length = 128 - start;
			for (x in [8, 20, 32, 50])
			{
				var color = once.getPixel32(start + x, 10);
				checkColor(color, repeated.getPixel32(start + length + x, 10), "repeated at " + x);
				checkColor(color, reflected.getPixel32(start + length * 2 - x, 10), "reflected at " + x);
			}
		}
	}

	private function checkLinearRGB(colors:Array<#if flash UInt #else Int #end>, alphas:Array<Float>, ratios:Array<Int>, expected:Array<Int>):Void
	{
		var bitmapData = drawLinearRGB(GradientType.LINEAR, colors, alphas, ratios, 256, SpreadMethod.PAD);
		var positions = [0, 16, 32, 64, 96, 128, 160, 192, 224];
		for (i in 0...positions.length)
		{
			checkColor(expected[i], bitmapData.getPixel32(positions[i], 10), "at " + positions[i]);
		}
	}

	private function checkColor(expected:Int, actual:Int, message:String):Void
	{
		for (shift in [24, 16, 8, 0])
		{
			var difference = Math.abs(((expected >> shift) & 0xFF) - ((actual >> shift) & 0xFF));
			Assert.isTrue(difference <= 4, message + ": expected " + StringTools.hex(expected, 8) + ", but it is " + StringTools.hex(actual, 8));
		}
	}

	private function drawLinearRGB(type:GradientType, colors:Array<#if flash UInt #else Int #end>, alphas:Array<Float>, ratios:Array<Int>, width:Int,
			spreadMethod:SpreadMethod):BitmapData
	{
		var matrix = new Matrix();
		matrix.createGradientBox(width, 20, 0, 0, 0);
		var shape = new Shape();
		shape.graphics.beginGradientFill(type, colors, alphas, ratios, matrix, spreadMethod, InterpolationMethod.LINEAR_RGB);
		shape.graphics.drawRect(0, 0, 256, 20);
		var bitmapData = new BitmapData(256, 20, true, 0);
		bitmapData.draw(shape);
		return bitmapData;
	}
}

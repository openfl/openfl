package;

import openfl.display.BitmapData;
import openfl.display.CapsStyle;
import openfl.display.GradientType;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.Shape;
import openfl.display.SpreadMethod;
import openfl.display.Sprite;
#if !flash
import openfl.display._internal.GraphicsTint;
#end
import openfl.filters.ColorMatrixFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 draws.
**/
class GraphicsDrawTest extends Test
{
	private function assertColor(name:String, expected:Int, actual:Int, tolerance:Int = 2):Void
	{
		for (shift in [16, 8, 0])
		{
			var difference = ((expected >> shift) & 0xFF) - ((actual >> shift) & 0xFF);
			Assert.isTrue(Math.abs(difference) <= tolerance, name + ": " + StringTools.hex(actual, 6) + " for " + StringTools.hex(expected, 6));
		}
	}

	private function drawLine(thickness:Float, x:Float):Array<Int>
	{
		var shape = new Shape();
		shape.graphics.lineStyle(thickness, 0);
		shape.graphics.moveTo(x, 2);
		shape.graphics.lineTo(x, 38);

		var bitmapData = new BitmapData(20, 40, false, 0xFFFFFF);
		bitmapData.draw(shape);
		return [for (i in 6...14) 255 - (bitmapData.getPixel(i, 20) & 0xFF)];
	}

	public function test_lineOnWholePixels()
	{
		// a line is as many whole pixels wide as its thickness, wherever it is
		for (x in [10, 10.25, 10.5])
		{
			Assert.same([0, 0, 0, 0, 255, 0, 0, 0], drawLine(0, x));
			Assert.same([0, 0, 0, 0, 255, 0, 0, 0], drawLine(1, x));
			Assert.same([0, 0, 0, 255, 255, 255, 0, 0], drawLine(3, x));
		}

		Assert.same([0, 0, 0, 255, 255, 0, 0, 0], drawLine(2, 10));
		Assert.same([0, 0, 0, 255, 255, 0, 0, 0], drawLine(2, 10.25));
		Assert.same([0, 0, 0, 0, 255, 255, 0, 0], drawLine(2, 10.5));
	}

	public function test_closedLineIsJoined()
	{
		var shape = new Shape();
		shape.graphics.lineStyle(8, 0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE, JointStyle.MITER);
		shape.graphics.moveTo(10, 10);
		shape.graphics.lineTo(50, 10);
		shape.graphics.lineTo(50, 50);
		shape.graphics.lineTo(10, 50);
		shape.graphics.lineTo(10, 10);

		var bitmapData = new BitmapData(60, 60, false, 0xFFFFFF);
		bitmapData.draw(shape);

		assertColor("where the line starts and ends", 0x000000, bitmapData.getPixel(7, 7));
		assertColor("another corner", 0x000000, bitmapData.getPixel(52, 7));
	}

	public function test_edgesBetweenPixels()
	{
		for (at in [5.25, 5.75])
		{
			var shape = new Shape();
			shape.graphics.beginFill(0);
			shape.graphics.drawRect(at, at, 10, 10);

			var bitmapData = new BitmapData(30, 30, true, 0);
			bitmapData.draw(shape);

			var near = at == 5.25 ? 191 : 63;
			var far = 254 - near;
			Assert.isTrue(Math.abs((bitmapData.getPixel32(5, 10) >>> 24) - near) <= 2, "left edge at " + at);
			Assert.isTrue(Math.abs((bitmapData.getPixel32(10, 5) >>> 24) - near) <= 2, "top edge at " + at);
			Assert.isTrue(Math.abs((bitmapData.getPixel32(15, 10) >>> 24) - far) <= 2, "right edge at " + at);
			Assert.isTrue(Math.abs((bitmapData.getPixel32(10, 15) >>> 24) - far) <= 2, "bottom edge at " + at);
		}
	}

	private function drawGradient(spreadMethod:SpreadMethod):BitmapData
	{
		var matrix = new Matrix();
		matrix.createGradientBox(20, 20, 0, 40, 0);
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0xFF0000, 0x0000FF], [1, 1], [0, 255], matrix, spreadMethod);
		shape.graphics.drawRect(0, 0, 100, 40);

		var bitmapData = new BitmapData(100, 40, false, 0xFFFFFF);
		bitmapData.draw(shape);
		return bitmapData;
	}

	public function test_gradientSpreadMethod()
	{
		var bitmapData = drawGradient(SpreadMethod.REPEAT);
		assertColor("repeat at 1", 0xF0000F, bitmapData.getPixel(1, 20), 8);
		assertColor("repeat at 22", 0xE3001C, bitmapData.getPixel(22, 20), 8);
		assertColor("repeat at 59", 0x0A00F5, bitmapData.getPixel(59, 20), 8);
		assertColor("repeat at 98", 0x1700E8, bitmapData.getPixel(98, 20), 8);

		bitmapData = drawGradient(SpreadMethod.REFLECT);
		assertColor("reflect at 1", 0xF0000F, bitmapData.getPixel(1, 20), 8);
		assertColor("reflect at 20", 0x0200FD, bitmapData.getPixel(20, 20), 8);
		assertColor("reflect at 59", 0x0A00F5, bitmapData.getPixel(59, 20), 8);
		assertColor("reflect at 98", 0x1700E8, bitmapData.getPixel(98, 20), 8);
	}

	private function drawPath(shape:Shape, color:Int, x:Float, y:Float, size:Float):Void
	{
		if (color >= 0) shape.graphics.beginFill(color);
		shape.graphics.moveTo(x, y);
		shape.graphics.lineTo(x + size, y);
		shape.graphics.lineTo(x + size, y + size);
		shape.graphics.lineTo(x, y + size);
		shape.graphics.lineTo(x, y);
		shape.graphics.endFill();
	}

	private function drawOnBlue(shape:Shape):BitmapData
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0x204060);
		sprite.graphics.drawRect(0, 0, 60, 60);
		sprite.addChild(shape);

		var bitmapData = new BitmapData(60, 60, false, 0xFFFFFF);
		bitmapData.draw(sprite);
		return bitmapData;
	}

	public function test_lineWithoutThickness()
	{
		function draw(thickness:Float):Array<Int>
		{
			var shape = new Shape();
			shape.graphics.lineStyle(6, 0x0000FF);
			shape.graphics.lineStyle(thickness, 0);
			shape.graphics.moveTo(2, 10);
			shape.graphics.lineTo(18, 10);

			var bitmapData = new BitmapData(20, 20, false, 0xFFFFFF);
			bitmapData.draw(shape);
			return [for (y in 7...13) bitmapData.getPixel(10, y)];
		}

		// a line that is not a number thick is none, also in place of the one before
		Assert.same([0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF], draw(Math.NaN));
		// one below 0 is as thin as it can be
		Assert.same([0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0x000000, 0xFFFFFF, 0xFFFFFF], draw(-5));
	}

	public function test_alphaOfBitmapFills()
	{
		var white = new BitmapData(20, 20, false, 0xFFFFFF);
		white.fillRect(new Rectangle(10, 0, 10, 20), 0x000000);
		var red = new BitmapData(20, 20, true, 0x80FF0000);

		var shape = new Shape();
		shape.graphics.beginBitmapFill(white, new Matrix(2, 0, 0, 2, 10, 10));
		drawPath(shape, -1, 10, 10, 40);
		shape.graphics.beginBitmapFill(red);
		drawPath(shape, -1, 20, 20, 20);
		shape.graphics.beginBitmapFill(white);
		drawPath(shape, -1, 0, 0, 5);

		for (transform in [new ColorTransform(1, 1, 1, 0.5), new ColorTransform(1, 0.5, 1, 0.5), new ColorTransform(1, 1, 1, 0.5, 0, 0, 64)])
		{
			shape.transform.colorTransform = transform;
			var bitmapData = drawOnBlue(shape);
			var green = transform.greenMultiplier == 1 ? 0x9F : 0x5F;
			var darkBlue = transform.blueOffset == 0 ? 0x30 : 0x50;
			assertColor("white", (0x8F << 16) | (green << 8) | 0xAF, bitmapData.getPixel(14, 14));
			assertColor("white again", (0x8F << 16) | (green << 8) | 0xAF, bitmapData.getPixel(2, 2));
			assertColor("black", 0x102000 | darkBlue, bitmapData.getPixel(45, 45));
			var expected = Math.round(0x8F * 0.75 + 0xFF * 0.25);
			assertColor("red on white", (expected << 16) | (Math.round(green * 0.75) << 8) | Math.round(0xAF * 0.75 + transform.blueOffset * 0.25), bitmapData.getPixel(24, 24), 3);
		}

		// neither of them is changed
		Assert.equals(0xFFFFFF, white.getPixel(5, 5));
		Assert.equals("80FF0000", StringTools.hex(red.getPixel32(5, 5), 8));
	}

	#if !flash
	@:access(openfl.display._internal)
	@:access(openfl.display.Graphics)
	public function test_bitmapIsCopiedOnce()
	{
		var bitmapData = new BitmapData(20, 20, false, 0xFFFFFF);
		var shape = new Shape();
		for (i in 0...3)
		{
			shape.graphics.beginBitmapFill(bitmapData, new Matrix(1, 0, 0, 1, i * 20, 0));
			shape.graphics.drawRect(i * 20, 0, 20, 20);
		}

		shape.graphics.__tint = new ColorTransform(1, 1, 1, 0.5);
		var commands = GraphicsTint.getCommands(shape.graphics);
		var copies = [for (object in commands.o) if (Std.is(object, BitmapData)) (cast object : BitmapData)];
		Assert.equals(3, copies.length);
		Assert.isTrue(copies[0] != bitmapData);
		Assert.isTrue(copies[1] == copies[0]);
		Assert.isTrue(copies[2] == copies[0]);
		Assert.equals(20, copies[0].width);
		GraphicsTint.release();
		Assert.isFalse(copies[0].readable);
		Assert.isTrue(bitmapData.readable);
		shape.graphics.__tint = null;
	}
	#end

	public function test_gradientWithoutNumbers()
	{
		for (type in [GradientType.LINEAR, GradientType.RADIAL])
		{
			for (spreadMethod in [SpreadMethod.PAD, SpreadMethod.REFLECT, SpreadMethod.REPEAT])
			{
				var shape = new Shape();
				shape.graphics.beginGradientFill(type, [0xFF0000, 0x0000FF], [1, 1], [0, 255], new Matrix(Math.NaN, 0, 0, 1, 0, 0), spreadMethod);
				shape.graphics.drawRect(0, 0, 20, 20);
				shape.graphics.endFill();
				shape.graphics.beginFill(0x00FF00);
				shape.graphics.drawRect(20, 0, 20, 20);

				var bitmapData = new BitmapData(40, 20, true, 0);
				bitmapData.draw(shape);
				// what comes after it is drawn all the same
				Assert.equals("FF00FF00", StringTools.hex(bitmapData.getPixel32(30, 10), 8));
			}
		}

		var red = new BitmapData(10, 10, false, 0xFF0000);
		for (value in [Math.NaN, Math.POSITIVE_INFINITY])
		{
			var shape = new Shape();
			shape.graphics.beginBitmapFill(red, new Matrix(1, 0, 0, 1, value, 0));
			shape.graphics.drawRect(0, 0, 20, 20);
			shape.graphics.endFill();
			shape.graphics.beginFill(0x00FF00);
			shape.graphics.drawRect(20, 0, 20, 20);

			var bitmapData = new BitmapData(40, 20, true, 0);
			bitmapData.draw(shape);
			Assert.equals("FFFF0000", StringTools.hex(bitmapData.getPixel32(10, 10), 8));
			Assert.equals("FF00FF00", StringTools.hex(bitmapData.getPixel32(30, 10), 8));
		}
	}

	public function test_matrixIsCopied()
	{
		// a program may use one matrix for all of its fills
		var matrix = new Matrix();
		var shape = new Shape();
		matrix.createGradientBox(20, 20);
		shape.graphics.beginGradientFill(LINEAR, [0xFF0000, 0xFF0000, 0x0000FF, 0x0000FF], [1, 1, 1, 1], [0, 127, 128, 255], matrix);
		shape.graphics.drawRect(0, 0, 20, 20);
		shape.graphics.endFill();
		matrix.createGradientBox(20, 20, 0, 20, 0);
		shape.graphics.beginGradientFill(LINEAR, [0xFF0000, 0xFF0000, 0x0000FF, 0x0000FF], [1, 1, 1, 1], [0, 127, 128, 255], matrix);
		shape.graphics.drawRect(20, 0, 20, 20);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(40, 20, false, 0xFFFFFF);
		bitmapData.draw(shape);
		Assert.same([0xFF0000, 0x0000FF, 0xFF0000, 0x0000FF], [for (x in [4, 16, 24, 36]) bitmapData.getPixel(x, 10)]);
	}

	public function test_alphaOfEachFill()
	{
		var shape = new Shape();
		drawPath(shape, 0xFFFFFF, 10, 10, 40);
		drawPath(shape, 0x000000, 20, 20, 20);

		shape.alpha = 0.5;
		var bitmapData = drawOnBlue(shape);
		assertColor("the lower fill", 0x8F9FAF, bitmapData.getPixel(14, 14));
		assertColor("the lower fill through the upper one", 0x485058, bitmapData.getPixel(30, 30));

		// and again with another alpha, as the shape is kept
		shape.alpha = 1;
		bitmapData = drawOnBlue(shape);
		assertColor("the lower fill, opaque", 0xFFFFFF, bitmapData.getPixel(14, 14));
		assertColor("the upper fill, opaque", 0x000000, bitmapData.getPixel(30, 30));

		shape.transform.colorTransform = new ColorTransform(1, 1, 1, 0.5);
		bitmapData = drawOnBlue(shape);
		assertColor("through the upper fill, with a color transform", 0x485058, bitmapData.getPixel(30, 30));
	}

	public function test_alphaOffsetKeepsSoftEdges()
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFFFFFF);
		shape.graphics.drawRect(5.25, 5.25, 10, 10);
		shape.transform.colorTransform = new ColorTransform(1, 1, 1, 1, 0, 0, 0, 255);

		var sprite = new Sprite();
		sprite.addChild(shape);
		var bitmapData = new BitmapData(30, 30, true, 0);
		bitmapData.draw(sprite);

		Assert.equals(255, bitmapData.getPixel32(10, 10) >>> 24);
		Assert.isTrue(Math.abs((bitmapData.getPixel32(5, 10) >>> 24) - 191) <= 2, "left edge");
		Assert.isTrue(Math.abs((bitmapData.getPixel32(15, 10) >>> 24) - 63) <= 2, "right edge");
		Assert.equals(0, bitmapData.getPixel32(20, 10) >>> 24);
	}

	public function test_alphaOffsetAfterMultiplier()
	{
		// the offset is added to what the multiplier gives: 255 * -1 + 255 is 0
		var shape = new Shape();
		shape.graphics.beginFill(0xC08040);
		shape.graphics.drawRect(0, 0, 60, 60);

		shape.transform.colorTransform = new ColorTransform(1, 1, 1, -1, 0, 0, 0, 255);
		assertColor("turned around", 0x204060, drawOnBlue(shape).getPixel(30, 30));

		shape.transform.colorTransform = new ColorTransform(1, 1, 1, 0, 0, 0, 0, 255);
		assertColor("the offset alone", 0xC08040, drawOnBlue(shape).getPixel(30, 30));
	}

	public function test_colorTransformAfterFilters()
	{
		// the filter makes the shape 100, 100, 100, and the green of that is halved
		var shape = new Shape();
		shape.graphics.beginFill(0x3366CC);
		shape.graphics.drawRect(0, 0, 30, 30);
		shape.filters = [new ColorMatrixFilter([0, 0, 0, 0, 100, 0, 0, 0, 0, 100, 0, 0, 0, 0, 100, 0, 0, 0, 1, 0])];
		shape.transform.colorTransform = new ColorTransform(1, 0.5, 0);

		assertColor("filtered, then tinted", 0x643200, drawOnBlue(shape).getPixel(15, 15));
	}
}

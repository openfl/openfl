package;

import openfl.display.BitmapData;
import openfl.display.CapsStyle;
import openfl.display.GradientType;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.Shape;
import openfl.display.SpreadMethod;
import openfl.display.Sprite;
import openfl.display.TriangleCulling;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Vector;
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

	// The colors at x = 5, 7 and so on: "l" for the line, "f" for the fill and "." for nothing
	private static function getRow(shape:Shape, y:Int, first:Int = 5, step:Int = 2, last:Int = 35):String
	{
		var bitmapData = new BitmapData(60, 70, true, 0);
		bitmapData.draw(shape);

		var row = "";
		var x = first;
		while (x <= last)
		{
			var pixel = bitmapData.getPixel32(x, y);
			row += pixel >>> 24 < 0x80 ? "." : pixel & 0xFF > (pixel >> 16) & 0xFF ? "l" : "f";
			x += step;
		}
		return row;
	}

	public function test_drawTriangles_lines()
	{
		for (isFilled in [true, false])
		{
			var shape = new Shape();
			shape.graphics.lineStyle(4, 0xFF);
			if (isFilled) shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawTriangles(Vector.ofArray([10.0, 10, 30, 10, 30, 30, 10, 10, 30, 30, 10, 30]));
			Assert.equals(isFilled ? "..llffflllffll.." : "..ll...lll..ll..", getRow(shape, 21));
			Assert.equals("8 8 32 32", getEdges(shape.getBounds(shape)));
			Assert.equals("10 10 30 30", getEdges(shape.getRect(shape)));
		}

		// only those of the triangles that are drawn
		for (culling in [TriangleCulling.NONE, TriangleCulling.POSITIVE, TriangleCulling.NEGATIVE])
		{
			var shape = new Shape();
			shape.graphics.lineStyle(2, 0xFF);
			shape.graphics.drawTriangles(Vector.ofArray([10.0, 10, 30, 10, 30, 30, 10, 40, 30, 60, 30, 40]), null, null, culling);
			Assert.equals(culling == POSITIVE ? "." : "l", getRow(shape, 20, 30, 1, 30));
			Assert.equals(culling == NEGATIVE ? "." : "l", getRow(shape, 50, 30, 1, 30));
		}

		// a color with uvtData draws nothing, and what comes after it is still drawn
		var shape = new Shape();
		shape.graphics.lineStyle(2, 0xFF);
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawTriangles(Vector.ofArray([10.0, 10, 30, 10, 30, 30]), Vector.ofArray([0, 1, 2]), Vector.ofArray([0.0, 0, 1, 0, 1, 1]));
		shape.graphics.drawRect(10, 40, 20, 20);
		Assert.equals("................", getRow(shape, 15));
		Assert.equals("ffff", getRow(shape, 50, 14, 4, 26));

		// the pen stays where it was
		shape = new Shape();
		shape.graphics.lineStyle(2, 0xFF);
		shape.graphics.moveTo(4, 50);
		shape.graphics.drawTriangles(Vector.ofArray([10.0, 10, 30, 10, 30, 30]));
		shape.graphics.lineTo(50, 50);
		Assert.equals(".llllllllllllllll...", getRow(shape, 50, 1, 3, 58));
		Assert.equals("....................", getRow(shape, 40, 1, 3, 58));
	}

	private static function getEdges(rectangle:Rectangle):String
	{
		return [rectangle.x, rectangle.y, rectangle.right, rectangle.bottom].join(" ");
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
		shape.graphics.beginFill(color);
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

package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class ShapeTest extends Test
{
	public function test_new_()
	{
		var shape = new Shape();

		var g1 = shape.graphics;
		var g2 = shape.graphics;

		Assert.notNull(g1);
		Assert.notNull(g2);

		Assert.equals(g1, g2);
	}

	public function test_graphics()
	{
		var shape = new Shape();

		var g1 = shape.graphics;
		var g2 = shape.graphics;

		Assert.notNull(g1);
		Assert.notNull(g2);

		Assert.equals(g1, g2);
	}

	/**
		An object that is turned, skewed or mirrored is drawn without its `scale9Grid`, however it came to be so.
	**/
	public function test_scale9Grid_isForUprightObjects()
	{
		// The middle of the shape, which the grid makes 70 pixels wide of 90
		assertMiddle(70, new Matrix(3, 0, 0, 2, 10, 10));
		assertMiddle(30, new Matrix(3, 0, 0.5, 2, 10, 10));
		assertMiddle(30, new Matrix(3, 0, 0.01, 2, 10, 10));
		assertMiddle(30, new Matrix(3, 0, 0, -2, 10, 70));
		assertMiddle(30, new Matrix(-3, 0, 0, 2, 110, 10));
		assertMiddle(30, new Matrix(-3, 0, 0, -2, 110, 70));

		var shape = createShapeWithGrid();
		shape.scaleX = -3;
		shape.scaleY = 2;
		shape.x = 110;
		shape.y = 10;
		assertMiddle(30, shape.transform.matrix, shape);
		shape.scaleX = 3;
		shape.x = 10;
		assertMiddle(70, shape.transform.matrix, shape);
		shape.rotation = 5;
		assertMiddle(30, shape.transform.matrix, shape);
		shape.rotation = 0;
		assertMiddle(70, shape.transform.matrix, shape);
	}

	private function createShapeWithGrid():Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 30, 30);
		shape.graphics.beginFill(0x000000);
		shape.graphics.drawRect(10, 10, 10, 10);
		shape.scale9Grid = new Rectangle(10, 10, 10, 10);
		return shape;
	}

	private function assertMiddle(expected:Int, matrix:Matrix, shape:Shape = null, ?position:haxe.PosInfos):Void
	{
		if (shape == null)
		{
			shape = createShapeWithGrid();
			shape.transform.matrix = matrix;
		}
		var parent = new Sprite();
		parent.addChild(shape);
		var bitmapData = new BitmapData(140, 80, false, 0xFFFFFF);
		bitmapData.draw(parent);

		var width = 0;
		for (x in 0...140)
		{
			if (bitmapData.getPixel(x, 40) & 0xFF0000 < 0x800000) width++;
		}
		Assert.isTrue(Math.abs(expected - width) <= 1, "expected " + expected + " but it is " + width, position);
	}
}

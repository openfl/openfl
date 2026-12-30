package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.GradientType;
import openfl.display.Graphics;
import openfl.display.GraphicsBitmapFill;
import openfl.display.GraphicsGradientFill;
#if (lime && !flash)
import openfl.display.GraphicsShader;
#end
import openfl.display.Shape;
import openfl.display.LineScaleMode;
import openfl.display.JointStyle;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.Vector;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;
#if !flash
import openfl.display._internal.Context3DGraphics;
#end

#if !flash
@:access(openfl.display.Graphics)
#end
class GraphicsTest extends Test
{
	public function test_new_()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;

		Assert.notNull(graphics);
	}

	#if !flash
	public function testRenderStateIsLazy()
	{
		var graphics = new Shape().graphics;

		Assert.isNull(graphics.__renderTransform);
		Assert.isNull(graphics.__worldTransform);

		graphics.clear();

		Assert.isNull(graphics.__renderTransform);
		Assert.isNull(graphics.__worldTransform);
	}

	public function testUpdateInitializesRenderState()
	{
		var graphics = new Shape().graphics;

		graphics.beginFill(0xFF0000);
		graphics.drawRect(0, 0, 100, 100);
		graphics.__update(new Matrix(), 1);

		Assert.notNull(graphics.__renderTransform);
		Assert.notNull(graphics.__worldTransform);
	}

	public function testShaderStateIsLazy()
	{
		var graphics = new Shape().graphics;

		Assert.isNull(graphics.__shaderBufferPool);
		Assert.isNull(graphics.__usedShaderBuffers);

		graphics.clear();

		Assert.isNull(graphics.__shaderBufferPool);
		Assert.isNull(graphics.__usedShaderBuffers);
	}
	#end

	#if (lime && !flash)
	public function testBeginShaderFillInitializesShaderState()
	{
		var graphics = new Shape().graphics;

		graphics.beginShaderFill(new GraphicsShader());

		Assert.notNull(graphics.__shaderBufferPool);
		Assert.notNull(graphics.__usedShaderBuffers);
		Assert.equals(1, graphics.__usedShaderBuffers.length);

		var shaderBufferPool = graphics.__shaderBufferPool;
		graphics.clear();

		Assert.equals(shaderBufferPool, graphics.__shaderBufferPool);
		Assert.equals(0, graphics.__usedShaderBuffers.length);

		graphics.beginShaderFill(new GraphicsShader());

		Assert.equals(shaderBufferPool, graphics.__shaderBufferPool);
		Assert.equals(1, graphics.__usedShaderBuffers.length);
	}
	#end

	#if flash
	@Ignored
	#end
	public function test_beginBitmapFill()
	{
		// TODO: Confirm functionality

		#if !flash
		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.beginBitmapFill;

		Assert.notNull(exists);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_beginFill()
	{
		// TODO: Confirm functionality

		#if !flash
		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.beginFill;

		Assert.notNull(exists);
		#end
	}

	#if (flash || neko)
	@Ignored
	#end
	public function test_beginGradientFill()
	{
		// TODO: Confirm functionality

		#if !flash
		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.beginGradientFill;

		Assert.notNull(exists);
		#end
		#end
	}

	public function test_beginGradientFillSkewedMatrix()
	{
		// as in Flash, a linear gradient follows the first coordinate of the inverse of its matrix: this
		// skewed matrix, from a SWF, gives a vertical gradient whatever the x
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0xFFFFFF, 0x000000], [1, 1], [0, 255],
			new Matrix(0.0016326904296875, -0.00323486328125, 0.431838989257812, 0, -5246.2, 11.9));
		shape.graphics.drawRect(50, 10, 280, 14);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(400, 30, true, 0);
		bitmapData.draw(shape);

		// above y = 11.9, a grey that only depends on y
		var grey = bitmapData.getPixel(60, 10) & 0xFF;
		Assert.isTrue(grey > 0x10 && grey < 0xF0, "not a grey: " + StringTools.hex(bitmapData.getPixel32(60, 10)));
		Assert.equals(StringTools.hex(bitmapData.getPixel32(60, 10)), StringTools.hex(bitmapData.getPixel32(320, 10)));
		// below it, the first colour
		Assert.equals(StringTools.hex(0xFFFFFFFF), StringTools.hex(bitmapData.getPixel32(60, 20)));
		Assert.equals(StringTools.hex(0xFFFFFFFF), StringTools.hex(bitmapData.getPixel32(320, 20)));
	}

	public function test_beginGradientFillRadialEllipse()
	{
		// a radial gradient whose box is wider than tall is an ellipse, as in Flash: 35 pixels under its centre,
		// past its 25 pixel vertical radius, is its last colour although it is within its horizontal radius
		var matrix = new Matrix();
		matrix.createGradientBox(200, 50, 0, 0, 0);
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.RADIAL, [0xFF0000, 0x0000FF], [1, 1], [0, 255], matrix);
		shape.graphics.drawRect(0, 0, 200, 100);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(200, 100, false, 0xFFFFFF);
		bitmapData.draw(shape);

		Assert.equals(StringTools.hex(0x0000FF, 6), StringTools.hex(bitmapData.getPixel(100, 60), 6));
		Assert.isTrue((bitmapData.getPixel(100, 25) >> 16) > 0xF0, "the centre is red: " + StringTools.hex(bitmapData.getPixel(100, 25), 6));
	}

	public function test_beginGradientFillRadialMatrix()
	{
		// away from the origin, with a focal point, a turned and a skewed matrix, and one without a size, as AIR 32 draws them
		var turned = new Matrix();
		turned.createGradientBox(160, 60, Math.PI / 4, 60, 80);
		assertRadial("turned", turned, 0, [
			[140, 110, 0xFF0000],
			[160, 130, 0x4900B6],
			[120, 90, 0x4900B6],
			[160, 90, 0x4900B6],
			[120, 130, 0x4900B6],
			[180, 150, 0x0000FF],
			[190, 160, 0x0000FF],
			[100, 70, 0x0000FF],
			[90, 60, 0x0000FF],
			[230, 40, 0x0000FF],
			[50, 180, 0x0000FF],
			[175, 120, 0x73008C],
			[140, 150, 0x0000FF]
		]);
		assertRadial("turned, with a focal point", turned, 0.6, [
			[140, 110, 0xA0005F],
			[160, 130, 0x93006C],
			[120, 90, 0x2F00D0],
			[160, 90, 0x3900C6],
			[120, 130, 0x5800A7],
			[180, 150, 0x0000FF],
			[190, 160, 0x0000FF],
			[100, 70, 0x0000FF],
			[90, 60, 0x0000FF],
			[230, 40, 0x0000FF],
			[50, 180, 0x0000FF],
			[175, 120, 0xED0012],
			[140, 150, 0x0000FF]
		]);
		var skewed = new Matrix(0.1, 0.02, 0.05, 0.06, 140, 110);
		assertRadial("skewed", skewed, 0, [
			[140, 110, 0xFF0000],
			[160, 130, 0x9B0064],
			[120, 90, 0x9B0064],
			[160, 90, 0x3400CB],
			[120, 130, 0x3400CB],
			[180, 150, 0x3600C9],
			[190, 160, 0x0400FB],
			[100, 70, 0x3600C9],
			[90, 60, 0x0400FB],
			[230, 40, 0x0000FF],
			[50, 180, 0x0000FF],
			[175, 120, 0x9A0065],
			[140, 150, 0x0000FF]
		]);
		assertRadial("skewed, with a focal point", skewed, -0.5, [
			[140, 110, 0xAA0055],
			[160, 130, 0x81007E],
			[120, 90, 0x8C0073],
			[160, 90, 0x2600D9],
			[120, 130, 0x4B00B4],
			[180, 150, 0x3100CE],
			[190, 160, 0x0300FC],
			[100, 70, 0x3700C8],
			[90, 60, 0x0400FB],
			[230, 40, 0x0000FF],
			[50, 180, 0x0000FF],
			[175, 120, 0x670098],
			[140, 150, 0x0000FF]
		]);
		assertRadial("without a size", new Matrix(0, 0, 0, 0, 140, 110), 0, [
			[140, 110, 0x0000FF],
			[160, 130, 0x0000FF],
			[120, 90, 0x0000FF],
			[160, 90, 0x0000FF],
			[120, 130, 0x0000FF],
			[180, 150, 0x0000FF],
			[190, 160, 0x0000FF],
			[100, 70, 0x0000FF],
			[90, 60, 0x0000FF],
			[230, 40, 0x0000FF],
			[50, 180, 0x0000FF],
			[175, 120, 0x0000FF],
			[140, 150, 0x0000FF]
		]);
	}

	private function assertRadial(name:String, matrix:Matrix, focalPointRatio:Float, points:Array<Array<Int>>):Void
	{
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.RADIAL, [0xFF0000, 0x0000FF], [1, 1], [0, 255], matrix, PAD, RGB, focalPointRatio);
		shape.graphics.drawRect(40, 30, 200, 160);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(260, 200, false, 0xFFFFFF);
		bitmapData.draw(shape);

		for (point in points)
		{
			var expected = point[2];
			var actual = bitmapData.getPixel(point[0], point[1]);
			var message = name + " at " + point[0] + ", " + point[1] + ": " + StringTools.hex(actual, 6) + " for " + StringTools.hex(expected, 6);
			// the renderers sample a gradient a little differently
			Assert.isTrue(Math.abs((actual >> 16) - (expected >> 16)) <= 8, message);
			Assert.isTrue(Math.abs((actual & 0xFF) - (expected & 0xFF)) <= 8, message);
		}
	}

	public function test_beginGradientFillDuplicateEndRatios()
	{
		// as in Flash, a gradient ends with the first of its records at ratio 255: the ones after it
		// never show, not even where the gradient pads past its end
		var matrix = new Matrix();
		matrix.createGradientBox(100, 10, 0, 50, 0);
		var shape = new Shape();
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0xFF0000, 0x00FF00, 0x000000], [1, 1, 1], [0, 255, 255], matrix);
		shape.graphics.drawRect(0, 0, 200, 10);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(200, 10, false, 0xFFFFFF);
		bitmapData.draw(shape);

		Assert.equals(StringTools.hex(0xFF0000, 6), StringTools.hex(bitmapData.getPixel(5, 5), 6));
		Assert.equals(StringTools.hex(0x00FF00, 6), StringTools.hex(bitmapData.getPixel(195, 5), 6));
	}

	public function test_getBoundsStroke()
	{
		// as in Flash: half the thickness rounded to a whole pixel, half to even, on each side and
		// whatever the joints
		var cases:Array<Array<Dynamic>> = [
			[2.5, JointStyle.ROUND, 9, 102], [2.5, JointStyle.MITER, 9, 102], [4, JointStyle.ROUND, 8, 104], [1, JointStyle.ROUND, 9.5, 101],
			[0.5, JointStyle.ROUND, 10, 100], [2.75, JointStyle.ROUND, 8.5, 103], [0, JointStyle.ROUND, 10, 100]
		];
		for (c in cases)
		{
			var shape = new Shape();
			shape.graphics.lineStyle(c[0], 0, 1, false, LineScaleMode.NORMAL, null, c[1]);
			shape.graphics.moveTo(10, 20);
			shape.graphics.lineTo(110, 20);
			shape.graphics.lineTo(110, 80);
			shape.graphics.lineTo(10, 80);
			shape.graphics.lineTo(10, 20);
			var bounds = shape.getBounds(shape);
			Assert.equals(c[2], bounds.x, "x for a thickness of " + c[0]);
			Assert.equals(c[3], bounds.width, "width for a thickness of " + c[0]);
		}
	}

	private static function getBounds(draw:Graphics->Void):String
	{
		var shape = new Shape();
		draw(shape.graphics);
		var bounds = shape.getBounds(shape);
		return [bounds.x, bounds.y, bounds.width, bounds.height].join(" ");
	}

	// AIR 32 gives all of these

	public function test_getBounds_withoutSize()
	{
		Assert.equals("5 5 0 0", getBounds(function(g) g.drawRect(5, 5, 0, 0)));

		for (draw in [
			function(g:Graphics) g.drawRect(5, 5, 0, 0),
			function(g:Graphics) g.drawRoundRect(5, 5, 0, 0, 2, 2),
			function(g:Graphics) g.drawEllipse(5, 5, 0, 0),
			function(g:Graphics) g.drawCircle(5, 5, 0)
		])
		{
			Assert.equals("4 4 2 2", getBounds(function(g:Graphics)
			{
				g.lineStyle(2);
				draw(g);
			}));

			// they are in the bounds with the others
			Assert.equals("5 5 25 25", getBounds(function(g:Graphics)
			{
				g.beginFill(0xFF0000);
				draw(g);
				g.drawRect(20, 20, 10, 10);
			}));
		}

		Assert.equals("4 4 2 6", getBounds(function(g:Graphics)
		{
			g.lineStyle(2);
			g.drawEllipse(5, 5, 0, 4);
		}));
	}

	public function test_getBounds_negativeSize()
	{
		Assert.equals("2 2 6 6", getBounds(function(g:Graphics)
		{
			g.beginFill(0xFF0000);
			g.drawCircle(5, 5, -3);
		}));
		Assert.equals("2 1 3 4", getBounds(function(g:Graphics)
		{
			g.beginFill(0xFF0000);
			g.drawEllipse(5, 5, -3, -4);
		}));
	}

	public function test_getBounds_notANumber()
	{
		// a position that is not a number counts as 0
		Assert.equals("4 -1 7 12", getBounds(function(g:Graphics)
		{
			g.lineStyle(2);
			g.moveTo(5, Math.NaN);
			g.lineTo(10, 10);
		}));
		Assert.equals("-1 4 7 7", getBounds(function(g:Graphics)
		{
			g.lineStyle(2);
			g.moveTo(5, 5);
			g.lineTo(Math.NaN, 10);
		}));
		Assert.equals("0 5 5 5", getBounds(function(g:Graphics)
		{
			g.beginFill(0xFF0000);
			g.drawRect(Math.NaN, 5, 5, 5);
		}));
		Assert.equals("0 0 10 10", getBounds(function(g:Graphics)
		{
			g.beginFill(0xFF0000);
			g.drawCircle(Math.NaN, 5, 5);
		}));
	}

	public function test_getBounds_lineStyles()
	{
		// each line has the thickness that it is drawn with
		Assert.equals("-3 -3 24 6", getBounds(function(g:Graphics)
		{
			g.lineStyle(6);
			g.lineTo(10, 0);
			g.lineStyle(2);
			g.lineTo(20, 0);
		}));
		Assert.equals("-1 -1 21 2", getBounds(function(g:Graphics)
		{
			g.lineStyle(2);
			g.lineTo(10, 0);
			g.lineStyle();
			g.lineTo(20, 0);
		}));
		Assert.equals("-1 -1 22 2", getBounds(function(g:Graphics)
		{
			g.lineStyle(6);
			g.lineStyle(2);
			g.lineTo(20, 0);
		}));
		Assert.equals("-127.5 -127.5 265 255", getBounds(function(g:Graphics)
		{
			g.lineStyle(300);
			g.lineTo(10, 0);
		}));

		// without a thickness above 0 a line takes no room
		for (thickness in [Math.NaN, -5, -300, 0])
		{
			Assert.equals("0 0 10 10", getBounds(function(g:Graphics)
			{
				g.lineStyle(thickness);
				g.drawRect(0, 0, 10, 10);
			}));
		}
		Assert.equals("-0.5 -0.5 11 11", getBounds(function(g:Graphics)
		{
			g.lineStyle(1);
			g.drawRect(0, 0, 10, 10);
		}));
	}

	public function test_getBounds_shapesWithoutSize()
	{
		// AIR 32: a drawing without a size counts as a point, and so does a Bitmap without an image, but nothing else does.
		// The order of the children makes no difference.
		var empty = new Shape();
		empty.graphics.beginFill(0);
		empty.graphics.drawRect(0, 0, 0, 0);
		Assert.equals("0 0 60 60", getBoundsOfBoth(empty));

		var bitmap = new Bitmap();
		bitmap.x = bitmap.y = 5;
		Assert.equals("5 5 55 55", getBoundsOfBoth(bitmap));

		var line = new Shape();
		line.graphics.beginFill(0);
		line.graphics.moveTo(5, 0);
		line.graphics.lineTo(20, 0);
		Assert.equals("5 0 55 60", getBoundsOfBoth(line));

		var pen = new Shape();
		pen.graphics.moveTo(5, 5);
		for (object in [pen, new Shape(), new Sprite()]) Assert.equals("50 50 10 10", getBoundsOfBoth(object));
	}

	private function getBoundsOfBoth(object:DisplayObject):String
	{
		var shape = new Shape();
		shape.graphics.beginFill(0);
		shape.graphics.drawRect(50, 50, 10, 10);
		var results = [];

		for (children in [[object, shape], [shape, object]])
		{
			var parent = new Sprite();
			for (child in children) parent.addChild(child);
			var bounds = parent.getBounds(parent);
			results.push([bounds.x, bounds.y, bounds.width, bounds.height].join(" "));
		}

		Assert.equals(results[0], results[1]);
		return results[0];
	}

	public function test_drawNegativeSize()
	{
		// the same as with the size turned around
		for (draw in [function(g:Graphics) g.drawCircle(15, 15, -10), function(g:Graphics) g.drawEllipse(25, 25, -20, -20)])
		{
			var shape = new Shape();
			shape.graphics.beginFill(0xFF0000);
			draw(shape.graphics);
			var bitmapData = new BitmapData(30, 30, true, 0);
			bitmapData.draw(shape);
			Assert.equals(0xFF0000, bitmapData.getPixel(15, 15));
			Assert.equals(0, bitmapData.getPixel32(6, 6));
			Assert.equals(0, bitmapData.getPixel32(24, 24));
		}
	}

	public function test_clear()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.clear;

		Assert.notNull(exists);
	}

	public function test_curveTo()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.curveTo;

		Assert.notNull(exists);
	}

	public function test_drawCircle()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.drawCircle;

		Assert.notNull(exists);
	}

	public function test_drawEllipse()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.drawEllipse;

		Assert.notNull(exists);
	}

	#if flash
	@Ignored
	#end
	public function test_drawGraphicsData()
	{
		// TODO: Confirm functionality

		#if !flash
		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.drawGraphicsData;

		Assert.notNull(exists);
		#end
	}

	public function test_drawPath()
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawPath(Vector.ofArray([1, 2, 2]), Vector.ofArray([5.0, 6, 25, 6, 25, 46]));
		Assert.equals("(x=5, y=6, w=20, h=40)", shape.getBounds(shape).toString());

		// nothing to draw, and nothing to draw it with
		shape.graphics.drawPath(null, Vector.ofArray([0.0, 0]));
		shape.graphics.drawPath(Vector.ofArray([1, 2]), null);
		shape.graphics.drawPath(null, null);
		Assert.equals("(x=5, y=6, w=20, h=40)", shape.getBounds(shape).toString());
	}

	public function test_drawRect()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.drawRect;

		Assert.notNull(exists);
	}

	@Ignored
	public function test_drawRoundRect()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.drawRoundRect;

		Assert.notNull(exists);
		#end
	}

	@Ignored
	public function test_drawRoundRectComplex()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.drawRoundRectComplex;

		Assert.notNull(exists);
		#end
	}

	@Ignored
	public function test_drawTriangles()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.drawTriangles;

		Assert.notNull(exists);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_endFill()
	{
		// TODO: Confirm functionality

		#if !flash
		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.endFill;

		Assert.notNull(exists);
		#end
	}

	public function test_lineBitmapStyle()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.lineBitmapStyle;

		Assert.notNull(exists);
	}

	@Ignored
	public function test_lineGradientStyle()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.lineGradientStyle;

		Assert.notNull(exists);
		#end
	}

	@Ignored
	public function test_lineStyle()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		#if !neko
		var exists = graphics.lineStyle;

		Assert.notNull(exists);
		#end
	}

	public function test_lineTo()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.lineTo;

		Assert.notNull(exists);
	}

	public function test_readGraphicsDataGradientFill()
	{
		var shape = new Shape();
		var graphics = shape.graphics;
		graphics.beginGradientFill(GradientType.LINEAR, [0xFF0000, 0x0000FF], [0.5, 0.5], [0, 255], new Matrix());
		graphics.drawRect(0, 0, 10, 10);
		graphics.endFill();

		var fill = readGradientFill(graphics);
		Assert.notNull(fill);
		fill.colors[0] = 0x00FF00;
		fill.alphas[0] = 1;
		fill.ratios[0] = 100;

		// What was read is a copy: changing it leaves the graphics as they were
		fill = readGradientFill(graphics);
		Assert.equals(0xFF0000, fill.colors[0] & 0xFFFFFF);
		Assert.isTrue(Math.abs(fill.alphas[0] - 0.5) < 0.01);
		Assert.equals(0, fill.ratios[0]);
	}

	private function readGradientFill(graphics:Graphics):GraphicsGradientFill
	{
		var data = graphics.readGraphicsData(false);
		for (i in 0...data.length)
		{
			if ((data[i] is GraphicsGradientFill)) return cast data[i];
		}
		return null;
	}

	public function test_moveTo()
	{
		// TODO: Confirm functionality

		var shape = new Shape();
		var graphics = shape.graphics;
		var exists = graphics.moveTo;

		Assert.notNull(exists);
	}

	public function test_readGraphicsData_matrix()
	{
		var shape = new Shape();
		var matrix = new Matrix(1, 2, 3, 4, 5, 6);
		shape.graphics.beginBitmapFill(new BitmapData(2, 2), matrix);
		shape.graphics.drawRect(0, 0, 2, 2);
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0, 0xFFFFFF], [1, 1], [0, 255], matrix);
		shape.graphics.drawRect(0, 0, 2, 2);
		matrix.identity();

		for (time in 0...2)
		{
			var matrices:Array<Matrix> = [];
			for (data in shape.graphics.readGraphicsData())
			{
				if ((data is GraphicsBitmapFill)) matrices.push((cast data : GraphicsBitmapFill).matrix);
				if ((data is GraphicsGradientFill)) matrices.push((cast data : GraphicsGradientFill).matrix);
			}
			Assert.equals(2, matrices.length);
			for (read in matrices)
			{
				// AIR rounds the one of a gradient
				Assert.same([1.0, 2, 3, 4, 5, 6], [read.a, read.b, read.c, read.d, read.tx, read.ty], true, 0.01);
				// each time they are new ones
				read.identity();
			}
		}
	}

	#if !flash
	public function test_readGraphicsData_withoutMatrix()
	{
		var shape = new Shape();
		shape.graphics.beginBitmapFill(new BitmapData(2, 2));
		shape.graphics.drawRect(0, 0, 2, 2);
		shape.graphics.beginGradientFill(GradientType.LINEAR, [0, 0xFFFFFF], [1, 1], [0, 255]);
		shape.graphics.drawRect(0, 0, 2, 2);
		var bitmapFill:GraphicsBitmapFill = null;
		var gradientFill:GraphicsGradientFill = null;
		for (data in shape.graphics.readGraphicsData())
		{
			if ((data is GraphicsBitmapFill)) bitmapFill = cast data;
			if ((data is GraphicsGradientFill)) gradientFill = cast data;
		}
		Assert.notNull(bitmapFill);
		Assert.isNull(bitmapFill.matrix);
		Assert.notNull(gradientFill);
		Assert.isNull(gradientFill.matrix);
	}
	#end

	public function test_copyFrom()
	{
		// copyFrom of a Graphics with empty bounds shouldn't
		// cause an error

		var emptyGraphics = new Shape().graphics;
		new Shape().graphics.copyFrom(emptyGraphics);
		Assert.isTrue(true);

		// nothing is left without a source
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(1, 2, 10, 20);
		shape.graphics.copyFrom(null);
		Assert.equals(0, shape.width);
		Assert.equals(0, shape.height);
	}
	/*private function hex (value:Int):String {

			return StringTools.hex (value, 8);

		}


		public function test_testGeometry () {

			var sprite = new Sprite ();

			Assert.equals (0.0, sprite.width);
			Assert.equals (0.0, sprite.height);

			sprite.graphics.beginFill (0xFF0000);
			sprite.graphics.drawRect (0, 0, 100, 100);

			Assert.equals (100.0, sprite.width);
			Assert.equals (100.0, sprite.height);

			sprite.graphics.clear ();

			Assert.equals (0.0, sprite.width);
			Assert.equals (0.0, sprite.height);

		}


		public function test_testBitmapFill () {

			var color = 0xFFFF0000;
			var bitmapData = new BitmapData (100, 100, true, color);
			var sprite = new Sprite ();

			sprite.graphics.beginBitmapFill (bitmapData);
			sprite.graphics.drawRect (0, 0, 100, 100);

			var test = new BitmapData (100, 100);
			test.draw (sprite);

			var pixel = test.getPixel (1, 1);

			Assert.equals (hex (0xFF0000), hex (pixel));

		}


		public function test_testFill () {

			var sprite = new Sprite ();

			sprite.graphics.beginFill (0xFF0000);
			sprite.graphics.drawRect (0, 0, 100, 100);

			var test = new BitmapData (100, 100);
			test.draw (sprite);

			var pixel = test.getPixel (1, 1);

			Assert.equals (hex (0xFF0000), hex (pixel));

		}


		public function test_testGradientFill () {

			var sprite = new Sprite ();

			var colors = [ 0x000000, 0xFF0000, 0xFFFFFF ];
			var alphas = [ 0xFF, 0xFF, 0xFF ];
			var ratios = [ 0x00, 0x88, 0xFF ];

			var matrix = new Matrix ();
			matrix.createGradientBox (256, 256);

			sprite.graphics.beginGradientFill (GradientType.LINEAR, colors, alphas, ratios, matrix);
			sprite.graphics.drawRect (0, 0, 256, 256);

			var test = new BitmapData (256, 256);
			test.draw (sprite);

			var pixel = test.getPixel32 (1, 0);
			var pixel2 = test.getPixel32 (128, 1);
			var pixel3 = test.getPixel32 (255, 1);

			// Not perfect, but should work alright to check for the gradient

			Assert.isTrue ((pixel & 0xFFFFFFFF) < 0x22);
			Assert.isTrue (((pixel2 & 0xFF0000) >> 16) > 0xEE);
			Assert.isTrue (((pixel2 & 0x00FF00) >> 8) < 0x22);
			Assert.isTrue ((pixel3 & 0xFFFFFFFF) > 0xFFF0F0F0);

		}


		public function test_testCircle () {

			var sprite = new Sprite ();

			sprite.graphics.beginFill (0xFF0000);
			sprite.graphics.drawCircle (50, 50, 50);

			var test = new BitmapData (100, 100);
			test.draw (sprite);

			var pixel = test.getPixel (1, 1);
			var pixel2 = test.getPixel (50, 50);

			Assert.equals (hex (0xFFFFFF), hex (pixel));
			Assert.equals (hex (0xFF0000), hex (pixel2));

		}


		public function test_testEllipse () {

			var sprite = new Sprite ();

			sprite.graphics.beginFill (0xFF0000);
			sprite.graphics.drawEllipse (0, 25, 100, 50);

			var test = new BitmapData (100, 100);
			test.draw (sprite);

			var pixel = test.getPixel (1, 1);
			var pixel2 = test.getPixel (50, 50);
			var pixel3 = test.getPixel (50, 20);

			Assert.equals (hex (0xFFFFFF), hex (pixel));
			Assert.equals (hex (0xFF0000), hex (pixel2));
			Assert.equals (hex (0xFFFFFF), hex (pixel3));

	}*/

	public function test_bitmapFillWithScale9GridAwayFromOrigin()
	{
		// The texture starts at 0, 0, wherever the shape does
		var tile = new BitmapData(20, 20, false, 0);
		for (x in 0...20)
		{
			for (y in 0...20)
			{
				tile.setPixel(x, y, (x * 12) << 16 | (y * 12) << 8);
			}
		}

		var shape = new Shape();
		shape.graphics.beginBitmapFill(tile);
		shape.graphics.drawRect(10, 20, 40, 40);
		shape.graphics.endFill();
		shape.scale9Grid = new Rectangle(20, 30, 20, 20);
		shape.scaleX = shape.scaleY = 2;
		var sprite = new Sprite();
		sprite.addChild(shape);

		var bitmapData = new BitmapData(120, 140, false, 0xFFFFFF);
		bitmapData.draw(sprite);

		// the values of AIR 32
		var pixel = bitmapData.getPixel(22, 60);
		Assert.isTrue(Math.abs((pixel >> 16) - 11 * 12) <= 6);
		Assert.isTrue(Math.abs(((pixel >> 8) & 0xFF) - 10 * 12) <= 6);
		pixel = bitmapData.getPixel(42, 80);
		Assert.isTrue(Math.abs((pixel >> 16) - 1 * 12) <= 6);
		Assert.isTrue(Math.abs(((pixel >> 8) & 0xFF) - 0 * 12) <= 6);
	}

	public function test_lineBitmapStyleKeepsItsMatrix()
	{
		// 10 red columns, then 10 blue ones
		var tile = new BitmapData(20, 20, false, 0xFF0000);
		tile.fillRect(new Rectangle(10, 0, 10, 20), 0x0000FF);

		var shape = new Shape();
		shape.graphics.lineStyle(10);
		shape.graphics.lineBitmapStyle(tile, new Matrix(1, 0, 0, 1, 0, 0));
		shape.graphics.beginBitmapFill(tile, new Matrix(1, 0, 0, 1, 10, 0));
		shape.graphics.drawRect(10, 10, 80, 80);
		shape.graphics.endFill();

		var bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
		bitmapData.draw(shape);

		// the line has the red columns where the fill has the blue ones
		Assert.equals(0xFF0000, bitmapData.getPixel(45, 10));
		Assert.equals(0x0000FF, bitmapData.getPixel(45, 50));
		Assert.equals(0x0000FF, bitmapData.getPixel(55, 10));
		Assert.equals(0xFF0000, bitmapData.getPixel(55, 50));
	}

	public function test_lineToTheSamePoint()
	{
		var shape = new Shape();
		shape.graphics.lineStyle(10, 0xFF0000);
		shape.graphics.moveTo(60, 20);
		shape.graphics.lineTo(70, 20);
		shape.graphics.moveTo(20, 20);
		shape.graphics.lineTo(20, 20);

		var bitmapData = new BitmapData(100, 40, false, 0xFFFFFF);
		bitmapData.draw(shape);

		Assert.equals(0xFF0000, bitmapData.getPixel(65, 20));
		Assert.equals(0xFFFFFF, bitmapData.getPixel(20, 20));
	}

	#if !flash
	public function test_drawRectWithoutANumber()
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, Math.NaN, 10);
		shape.graphics.drawRect(5, 5, 10, 10);
		Assert.equals(15.0, shape.width);
		Assert.equals(15.0, shape.height);
	}

	@:access(openfl.display._internal.Context3DGraphics)
	public function test_drawnOnTheGPU()
	{
		var triangles = Vector.ofArray([0.0, 0, 10, 0, 0, 10]);
		var bitmapData = new BitmapData(4, 4);

		function isCompatible(draw:Graphics->Void):Bool
		{
			var shape = new Shape();
			draw(shape.graphics);
			return @:privateAccess Context3DGraphics.isCompatible(shape.graphics);
		}

		// any number of quads, triangles and rectangles in one fill
		Assert.isTrue(isCompatible(function(graphics)
		{
			graphics.beginBitmapFill(bitmapData);
			graphics.drawTriangles(triangles);
			graphics.drawTriangles(triangles);
			graphics.drawQuads(Vector.ofArray([0.0, 0, 4, 4]));
			graphics.drawQuads(Vector.ofArray([0.0, 0, 4, 4]));
			graphics.drawRect(0, 0, 10, 10);
			graphics.endFill();
		}));

		// rectangles that intersect cut each other out, which the GPU doesn't do
		function drawRects(graphics:Graphics, overlap:Bool)
		{
			graphics.beginFill(0xFF0000);
			for (i in 0...100)
			{
				graphics.drawRect((i % 10) * 10, Std.int(i / 10) * 10, 10, 10);
			}
			if (overlap) graphics.drawRect(5, 5, 2, 2);
			graphics.endFill();
		}
		Assert.isTrue(isCompatible(function(graphics) drawRects(graphics, false)));
		Assert.isFalse(isCompatible(function(graphics) drawRects(graphics, true)));

		// clearing the line changes nothing, and the commands after it are read rightly
		Assert.isFalse(isCompatible(function(graphics)
		{
			graphics.lineStyle();
			drawRects(graphics, true);
		}));
		Assert.isFalse(isCompatible(function(graphics)
		{
			graphics.lineStyle();
			graphics.beginFill(0xFF0000);
			graphics.lineStyle(4, 0x00FF00);
			graphics.drawRect(0, 0, 10, 10);
		}));
		Assert.isFalse(isCompatible(function(graphics)
		{
			graphics.beginBitmapFill(bitmapData);
			graphics.lineStyle(4, 0x00FF00);
			graphics.drawRect(0, 0, 10, 10);
		}));
	}
	#end
}

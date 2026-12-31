package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.CapsStyle;
import openfl.display.DisplayObject;
import openfl.display.GradientType;
import openfl.display.JointStyle;
import openfl.display.LineScaleMode;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.SpreadMethod;
import openfl.display.Sprite;
import openfl.display.TriangleCulling;
#if !flash
import openfl.display._internal.GraphicsTint;
#end
import openfl.filters.BitmapFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormat;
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

	public function test_drawRoundRectComplex()
	{
		var draw = function(line:Float, width:Float, height:Float, radii:Array<Float>):Shape
		{
			var shape = new Shape();
			if (line > 0) shape.graphics.lineStyle(line, 0xFF);
			shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawRoundRectComplex(5, 5, width, height, radii[0], radii[1], radii[2], radii[3]);
			return shape;
		};
		var getSize = function(line:Float, width:Float, height:Float, radii:Array<Float>):String
		{
			var shape = draw(line, width, height, radii);
			return getEdges(shape.getBounds(shape)) + ", " + getEdges(shape.getRect(shape));
		};

		// where the two corners of a side are longer than the side, each gets half of it: first along the width
		for (item in [
			// the radii, and how far the left and the right end of the top, bottom, left and right side is from the corner
			{radii: [8, 2, 2, 2], insets: [27, 5, 5, 5, 26, 5, 5, 5]},
			{radii: [14, 2, 2, 2], insets: [49, 5, 5, 5, 48, 5, 5, 5]},
			{radii: [15, 2, 2, 2], insets: [27, 5, 25, 5, 26, 26, 5, 5]},
			{radii: [40, 2, 2, 2], insets: [27, 27, 25, 25, 26, 26, 26, 26]},
			{radii: [2, 2, 2, 40], insets: [27, 27, 25, 25, 26, 26, 26, 26]},
			{radii: [20, 0, 0, 0], insets: [27, 0, 25, 0, 26, 26, 0, 0]},
			{radii: [40, 0, 0, 0], insets: [53, 53, 0, 0, 52, 0, 52, 0]},
			{radii: [40, 5, 1, 0], insets: [53, 53, 2, 0, 52, 2, 52, 0]}
		])
		{
			var shape = new Shape();
			shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawRoundRectComplex(0, 0, 120, 64, item.radii[0] * 4, item.radii[1] * 4, item.radii[2] * 4, item.radii[3] * 4);
			var bitmapData = new BitmapData(120, 64, true, 0);
			bitmapData.draw(shape);

			var insets = getInsets([for (x in 0...120) bitmapData.getPixel32(x, 0)]);
			insets = insets.concat(getInsets([for (x in 0...120) bitmapData.getPixel32(x, 63)]));
			insets = insets.concat(getInsets([for (y in 0...64) bitmapData.getPixel32(0, y)]));
			insets = insets.concat(getInsets([for (y in 0...64) bitmapData.getPixel32(119, y)]));

			for (i in 0...8)
			{
				// the edges of curves differ by a pixel
				Assert.isTrue(Math.abs(insets[i] - item.insets[i]) <= 2, item.radii.join(" ") + ": " + insets.join(" ") + " for " + item.insets.join(" "));
			}
			Assert.equals("0 0 120 64", getEdges(shape.getBounds(shape)));
		}

		Assert.equals("4 4 36 22, 5 5 35 21", getSize(2, 30, 16, [40, 40, 40, 40]));

		// a line has bounds and is drawn
		Assert.equals("5 5 5 15, 5 5 5 15", getSize(0, 0, 10, [0, 0, 0, 0]));
		Assert.equals("4 4 6 16, 5 5 5 15", getSize(2, 0, 10, [0, 0, 0, 0]));
		Assert.equals("4 4 16 6, 5 5 15 5", getSize(2, 10, 0, [0, 0, 0, 0]));
		Assert.equals("lll", getRow(draw(2, 10, 0, [0, 0, 0, 0]), 5, 6, 3, 12));

		// turned around, and corners below 0
		Assert.equals("-5 0 5 18, -5 0 5 18", getSize(0, -10, 8, [3, 3, 3, 3]));
		Assert.equals("-5 -3 5 5, -5 -3 5 5", getSize(0, -10, -8, [2, 2, 2, 2]));
		Assert.equals("1 1 19 17, 2 2 18 16", getSize(2, 10, 8, [-3, -3, -3, -3]));
	}

	// How many pixels are empty at the start and at the end
	private static function getInsets(pixels:Array<Int>):Array<Int>
	{
		var first = 0;
		while (first < pixels.length && pixels[first] >>> 24 < 0x80)
		{
			first++;
		}
		var last = 0;
		while (last < pixels.length && pixels[pixels.length - 1 - last] >>> 24 < 0x80)
		{
			last++;
		}
		return [first, last];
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

	public function test_edgesOfBitmapFills()
	{
		// A bitmap that is not repeated goes on with the pixels at its edges, however far the fill reaches
		var colors = [[0xFF0000, 0x00FF00, 0x0000FF], [0xFFFF00, 0x808080, 0x00FFFF], [0xFF00FF, 0x000000, 0x804020]];
		var picture = new BitmapData(12, 12, false);
		for (y in 0...3)
		{
			for (x in 0...3)
			{
				picture.fillRect(new Rectangle(x * 4, y * 4, 4, 4), colors[y][x]);
			}
		}

		for (smooth in [false, true])
		{
			for (scale in [0.5, 1, 2.5])
			{
				for (kind in 0...4)
				{
					var shape = new Shape();
					shape.graphics.beginBitmapFill(picture, new Matrix(scale, 0, 0, scale, 24, 24), false, smooth);

					switch (kind)
					{
						case 0:
							drawPath(shape, -1, 1, 2, 57);
						case 1:
							shape.graphics.drawRect(1, 2, 57, 57);
						case 2:
							shape.graphics.moveTo(1, 2);
							shape.graphics.curveTo(30, 2, 58, 2);
							shape.graphics.cubicCurveTo(58, 20, 58, 40, 58, 59);
							shape.graphics.lineTo(1, 59);
						default:
							shape.graphics.drawRoundRect(1, 2, 57, 57, 2, 2);
					}

					var bitmapData = drawOnBlue(shape);
					var last = 24 + 12 * scale;

					for (y in 0...3)
					{
						for (x in 0...3)
						{
							// Far from the picture, and beside it
							for (far in [20.0, 1.0])
							{
								var pixelX = Std.int(x == 0 ? 24 - far : x == 1 ? 24 + 6 * scale : far == 1 ? last : 56);
								var pixelY = Std.int(y == 0 ? 24 - far : y == 1 ? 24 + 6 * scale : far == 1 ? last : 57);
								assertColor("kind " + kind + ", scale " + scale + (smooth ? ", smooth" : "") + " at " + pixelX + ", " + pixelY, colors[y][x],
									bitmapData.getPixel(pixelX, pixelY));
							}
						}
					}
				}
			}
		}

		// A row that the picture covers by half is as solid as the others
		var shape = new Shape();
		shape.graphics.beginBitmapFill(picture, new Matrix(1, 0, 0, 1, 10, 9.5), false, false);
		drawPath(shape, -1, 10, 9, 12);
		var bitmapData = drawOnBlue(shape);
		assertColor("first row", 0xFF0000, bitmapData.getPixel(11, 9));
		assertColor("last row", 0xFF00FF, bitmapData.getPixel(11, 20));

		// and a turned one
		shape.graphics.clear();
		shape.graphics.beginBitmapFill(picture, new Matrix(0, 1, -1, 0, 36, 24), false, true);
		drawPath(shape, -1, 2, 2, 56);
		bitmapData = drawOnBlue(shape);
		assertColor("turned, top right", 0xFF0000, bitmapData.getPixel(54, 5));
		assertColor("turned, bottom left", 0x804020, bitmapData.getPixel(5, 54));
	}

	public function test_edgesOfSmallBitmapFills()
	{
		// A pixel that is covered by a quarter shows a quarter, also when it is as wide as many pixels of the bitmap
		var picture = new BitmapData(90, 90, false, 0xFF0000);

		for (smooth in [false, true])
		{
			for (size in [0.45, 0.25, 0.05])
			{
				for (turned in [false, true])
				{
					var from = 10.75;
					var to = from + 90 * size;
					var shape = new Shape();
					shape.graphics.beginBitmapFill(picture, turned ? new Matrix(0, size, -size, 0, to, from) : new Matrix(size, 0, 0, size, from, from),
						false, smooth);
					drawPath(shape, -1, from, from, 90 * size);
					var bitmapData = drawOnBlue(shape);
					var last = Std.int(to);
					var middle = 13;
					var text = "size " + size + (turned ? ", turned" : "") + (smooth ? ", smooth" : "");

					assertColor(text + ", left", 0x573048, bitmapData.getPixel(10, middle), 6);
					assertColor(text + ", top", 0x573048, bitmapData.getPixel(middle, 10), 6);
					assertColor(text + ", right", 0x573048, bitmapData.getPixel(last, middle), 6);
					assertColor(text + ", bottom", 0x573048, bitmapData.getPixel(middle, last), 6);
				}
			}
		}
	}

	public function test_edgesOfBitmapFillsThatChange()
	{
		var picture = new BitmapData(10, 10, false, 0xFF0000);
		var other = new BitmapData(10, 10, false, 0x00FF00);

		// Drawn again and again, also with another bitmap between, further out and after the pixels have changed
		for (step in [[20, 0xFF0000], [5, 0xFF0000], [20, 0xFFFF00], [2, 0xFFFF00], [5, 0xFF00FF]])
		{
			picture.fillRect(picture.rect, step[1]);

			for (bitmap in [picture, other, picture])
			{
				var shape = new Shape();
				shape.graphics.beginBitmapFill(bitmap, new Matrix(1, 0, 0, 1, 25, 25), false, false);
				drawPath(shape, -1, step[0], step[0], 58 - step[0]);
				var bitmapData = drawOnBlue(shape);
				var color = bitmap == other ? 0x00FF00 : step[1];

				for (place in [step[0], 30, 57])
				{
					assertColor("from " + step[0] + " at " + place, color, bitmapData.getPixel(place, place));
				}
			}
		}

		// Not when it is gone
		var shape = new Shape();
		shape.graphics.beginBitmapFill(other, new Matrix(1, 0, 0, 1, 25, 25), false, false);
		drawPath(shape, -1, 5, 5, 40);
		assertColor("before", 0x00FF00, drawOnBlue(shape).getPixel(10, 10));
		other.setPixel(0, 0, 0xFF0000);
		shape.graphics.clear();
		shape.graphics.beginBitmapFill(other, new Matrix(1, 0, 0, 1, 25, 25), false, false);
		drawPath(shape, -1, 5, 5, 40);
		assertColor("one pixel changed", 0xFF0000, drawOnBlue(shape).getPixel(10, 10));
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

	// How many pixels of a column or a row through (50, 50) a line covers
	private static function measureLine(scaleMode:LineScaleMode, isUpright:Bool, matrix:Matrix):Float
	{
		var shape = new Shape();
		shape.graphics.lineStyle(10, 0, 1, false, scaleMode, CapsStyle.NONE);
		shape.graphics.moveTo(isUpright ? 0 : -30, isUpright ? -30 : 0);
		shape.graphics.lineTo(isUpright ? 0 : 30, isUpright ? 30 : 0);

		var bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
		bitmapData.draw(shape, matrix);
		var covered = 0.0;
		for (i in 0...100) covered += 255 - (bitmapData.getPixel(isUpright ? i : 50, isUpright ? 50 : i) & 0xFF);
		return covered / 255;
	}

	private static function assertWidth(expected:Float, scaleMode:LineScaleMode, isUpright:Bool, matrix:Matrix, ?pos:haxe.PosInfos):Void
	{
		var width = measureLine(scaleMode, isUpright, matrix);
		Assert.isTrue(Math.abs(width - expected) <= 0.9, scaleMode + " " + matrix + ": " + width + " for " + expected, pos);
	}

	public function test_lineOfSkewedShape()
	{
		// thickness * Math.sqrt(((a + c) * (a + c) + (b + d) * (b + d)) / 2), the same in all directions on the screen
		assertWidth(15.8, NORMAL, false, new Matrix(1, 0, 1, 1, 50, 50));
		assertWidth(7.1, NORMAL, false, new Matrix(1, 0, -1, 1, 50, 50));
		assertWidth(22.4, NORMAL, false, new Matrix(1, 0, 2, 1, 50, 50));
		assertWidth(29.2, NORMAL, false, new Matrix(2, 0, 2, 1, 50, 50));
		assertWidth(14.1, NORMAL, false, new Matrix(1, 0.5, 0, 1, 50, 50));
		// a line at 45 degrees covers more of a row than it is wide
		assertWidth(22.4, NORMAL, true, new Matrix(1, 0, 1, 1, 50, 50));
		assertWidth(10, NORMAL, true, new Matrix(1, 0, -1, 1, 50, 50));
		assertWidth(10, NONE, false, new Matrix(2, 0, 2, 1, 50, 50));

		// and as before without a skew
		assertWidth(10, NORMAL, false, new Matrix(1, 0, 0, 1, 50, 50));
		assertWidth(15.8, NORMAL, false, new Matrix(2, 0, 0, 1, 50, 50));
		assertWidth(20, NORMAL, false, new Matrix(1, 1, -1, 1, 50, 50));
	}

	public function test_lineScaledInOneDirection()
	{
		// b + d of the matrix counts for HORIZONTAL, and a + c for VERTICAL
		assertWidth(10, HORIZONTAL, false, new Matrix(2, 0, 0, 1, 50, 50));
		assertWidth(20, VERTICAL, false, new Matrix(2, 0, 0, 1, 50, 50));
		assertWidth(10, HORIZONTAL, false, new Matrix(1, 0, 1, 1, 50, 50));
		assertWidth(20, HORIZONTAL, false, new Matrix(1, 0, 2, 2, 50, 50));
		assertWidth(20, VERTICAL, false, new Matrix(1, 0, 1, 1, 50, 50));
		assertWidth(30, VERTICAL, false, new Matrix(1, 0, 2, 2, 50, 50));

		// a quarter turn: HORIZONTAL is as thick as before, and VERTICAL has only the least width
		for (scaleMode in [LineScaleMode.HORIZONTAL, LineScaleMode.VERTICAL])
		{
			var shape = new Shape();
			shape.graphics.lineStyle(10, 0, 1, false, scaleMode, CapsStyle.NONE);
			shape.graphics.moveTo(-30, 0);
			shape.graphics.lineTo(30, 0);
			var bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
			bitmapData.draw(shape, new Matrix(0, 1, -1, 0, 50, 50));
			Assert.equals(scaleMode == HORIZONTAL ? 10 : 1, bitmapData.getColorBoundsRect(0xFFFFFF, 0xFFFFFF, false).width);
		}
	}

	public function test_lineOfSkewedShapeIsNotCut()
	{
		// the edges in AIR 32, give or take what is hardly seen of how they are smoothed
		function check(expected:Array<Int>, matrix:Matrix)
		{
			var shape = new Shape();
			shape.graphics.lineStyle(10, 0);
			shape.graphics.drawRect(0, 0, 20, 20);
			var bitmapData = new BitmapData(120, 120, false, 0xFFFFFF);
			bitmapData.draw(shape, matrix);
			var rect = bitmapData.getColorBoundsRect(0xFFFFFF, 0xFFFFFF, false);
			var edges = [rect.x, rect.y, rect.right, rect.bottom];
			for (i in 0...4) Assert.isTrue(Math.abs(edges[i] - expected[i]) <= 2, matrix + ": " + edges + " for " + expected);
		}

		check([42, 42, 98, 78], new Matrix(1, 0, 1, 1, 50, 50));
		check([26, 46, 74, 74], new Matrix(1, 0, -1, 1, 50, 50));
		check([42, 42, 88, 88], new Matrix(1, 0.5, 0.5, 1, 50, 50));
	}

	public function test_lineOnWholePixelsWhenScaled()
	{
		function drawScaled(scale:Float, y:Float):String
		{
			var shape = new Shape();
			shape.graphics.lineStyle(1, 0, 1, false, NORMAL, CapsStyle.NONE);
			shape.graphics.moveTo(2, y);
			shape.graphics.lineTo(20, y);
			var bitmapData = new BitmapData(80, 80, false, 0xFFFFFF);
			bitmapData.draw(shape, new Matrix(scale, 0, 0, scale));
			var rows = [for (i in 0...30) if (bitmapData.getPixel(12, i) == 0) i];
			return rows.join(" ");
		}

		Assert.equals("5", drawScaled(1, 5.3));
		Assert.equals("9 10", drawScaled(2, 5));
		Assert.equals("10 11", drawScaled(2, 5.3));
		Assert.equals("14 15 16", drawScaled(3, 5));
		Assert.equals("15 16 17", drawScaled(3, 5.3));
	}

	public function test_filtersReachFurtherTogether()
	{
		function getShape(filters:Array<BitmapFilter>):Shape
		{
			var shape = new Shape();
			shape.graphics.beginFill(0x808080);
			shape.graphics.drawRect(40, 40, 20, 20);
			shape.filters = filters;
			return shape;
		}

		function check(expected:String, object:DisplayObject)
		{
			var bitmapData = new BitmapData(120, 100, false, 0xFFFFFF);
			bitmapData.draw(object);
			Assert.equals(expected, getEdges(bitmapData.getColorBoundsRect(0xFFFFFF, 0xFFFFFF, false)));
		}

		var right = new DropShadowFilter(10, 0, 0xFF0000, 1, 0, 0, 1, 1);
		var left = new DropShadowFilter(10, 180, 0x00FF00, 1, 0, 0, 1, 1);
		var glow = new GlowFilter(0x0000FF, 1, 10, 10, 8, 1);

		// one filter after the other
		check("40 40 70 60", getShape([right]));
		check("30 40 80 60", getShape([right, right, left]));
		check("35 35 65 65", getShape([glow]));
		check("30 30 70 70", getShape([glow, glow]));

		// and one round what another has filtered
		var sprite = new Sprite();
		sprite.addChild(getShape([right]));
		sprite.filters = [right];
		check("40 40 80 60", sprite);

		var button = new SimpleButton(getShape([right]));
		button.filters = [right];
		check("40 40 80 60", button);
	}

	// The blue of a row, from the left
	private function assertRow(name:String, expected:Array<Int>, bitmapData:BitmapData, y:Int = 6):Void
	{
		for (x in 0...expected.length)
		{
			var actual = bitmapData.getPixel(x, y) & 0xFF;
			Assert.isTrue(Math.abs(expected[x] - actual) <= 2,
				name + ", x " + x + ": 0x" + StringTools.hex(actual, 2) + " for 0x" + StringTools.hex(expected[x], 2));
		}
	}

	private function drawAt(source:DisplayObject, x:Float, scaleX:Float = 1):BitmapData
	{
		var bitmapData = new BitmapData(16, 16, false, 0xFFFFFF);
		bitmapData.draw(source, new Matrix(scaleX, 0, 0, 1, x, 0));
		return bitmapData;
	}

	public function test_drawBetweenPixels()
	{
		function getShape():Shape
		{
			var shape = new Shape();
			shape.graphics.beginFill(0);
			shape.graphics.drawRect(2, 2, 3, 10);
			return shape;
		}

		// the matrix is cut to quarters
		for (x in [0, 0.2, -0.2]) assertRow("at " + x, [255, 255, 0, 0, 0, 255], drawAt(getShape(), x));
		for (x in [0.25, 0.4, 0.49]) assertRow("at " + x, [255, 255, 0x40, 0, 0, 0xC0], drawAt(getShape(), x));
		for (x in [0.5, 0.6, 0.74]) assertRow("at " + x, [255, 255, 0x80, 0, 0, 0x80], drawAt(getShape(), x));
		for (x in [0.75, 0.99]) assertRow("at " + x, [255, 255, 0xC0, 0, 0, 0x40], drawAt(getShape(), x));
		assertRow("at -0.3", [255, 0xC0, 0, 0, 0x40, 255], drawAt(getShape(), -0.3));

		// and the place of a child goes to the nearest
		function getSprite(x:Float):Sprite
		{
			var sprite = new Sprite();
			var child = getShape();
			child.x = x;
			sprite.addChild(child);
			return sprite;
		}

		assertRow("child at 0.2", [255, 255, 0x40, 0, 0, 0xC0], drawAt(getSprite(0.2), 0));
		assertRow("child at 0.2 and 0.3", [255, 255, 0x80, 0, 0, 0x80], drawAt(getSprite(0.2), 0.3));
		assertRow("child at 0.9", [255, 255, 255, 0, 0, 0, 255], drawAt(getSprite(0.9), 0));
	}

	public function test_drawAgainBetweenPixels()
	{
		function check(name:String, first:Float, second:Float, scaleX:Float, expected:Array<Int>)
		{
			var shape = new Shape();
			shape.graphics.beginFill(0);
			shape.graphics.drawRect(2, 2, 3, 10);
			drawAt(shape, first, scaleX);
			assertRow(name, expected, drawAt(shape, second, scaleX));
		}

		check("0.5, then 0", 0.5, 0, 1, [255, 255, 0, 0, 0, 255, 255]);
		check("0.5, then 1", 0.5, 1, 1, [255, 255, 255, 0, 0, 0, 255]);
		check("0, then 0.5", 0, 0.5, 1, [255, 255, 0x80, 0, 0, 0x80, 255]);
		check("0, then 0.25", 0, 0.25, 1, [255, 255, 0x40, 0, 0, 0xC0, 255]);
		check("0.5 twice", 0.5, 0.5, 1, [255, 255, 0x80, 0, 0, 0x80, 255]);
		check("scaled, 0.5, then 0", 0.5, 0, 2, [255, 255, 255, 255, 0, 0, 0, 0, 0, 0, 255]);
	}

	public function test_drawTextOnWholePixels()
	{
		var textField = new TextField();
		textField.defaultTextFormat = new TextFormat("_sans", 12, 0);
		textField.width = 12;
		textField.height = 16;
		textField.background = true;
		textField.backgroundColor = 0;

		function check(x:Float, expected:Int)
		{
			var row = [for (i in 0...16) i >= expected && i < expected + 12 ? 0 : 255];
			assertRow("text at " + x, row, drawAt(textField, x));
		}

		check(1.25, 1);
		check(1.75, 2);
		// from the middle to the even one
		check(1.5, 2);
		check(2.5, 2);
		check(3.5, 4);
		check(1, 1);

		var sprite = new Sprite();
		sprite.addChild(textField);
		textField.x = 2.5;
		assertRow("text in a sprite", [255, 255, 255, 0, 0], drawAt(sprite, 0));
	}

	// Black, white, black and black again
	private function getColumns():BitmapData
	{
		var bitmapData = new BitmapData(4, 10, false, 0);
		bitmapData.fillRect(new Rectangle(1, 0, 1, 10), 0xFFFFFF);
		return bitmapData;
	}

	public function test_drawBitmapOnWholePixels()
	{
		var bitmap = new Bitmap(getColumns());

		for (smoothing in [false, true])
		{
			bitmap.smoothing = smoothing;
			assertRow("at 3.25", [255, 255, 255, 0, 255, 0, 0, 255, 255], drawAt(bitmap, 3.25));
			assertRow("at 3.5", [255, 255, 255, 255, 0, 255, 0, 0, 255], drawAt(bitmap, 3.5));
			assertRow("at 4.5", [255, 255, 255, 255, 255, 0, 255, 0, 0, 255], drawAt(bitmap, 4.5));
			assertRow("at 2.75", [255, 255, 255, 0, 255, 0, 0, 255, 255], drawAt(bitmap, 2.75));
		}

		// for a scaled one only where it is asked for
		bitmap.smoothing = false;
		bitmap.pixelSnapping = ALWAYS;
		var bitmapData = drawAt(bitmap, 3.5, 2);
		assertRow("always", [255, 255, 255, 255, 0, 0, 255, 255, 0, 0, 0, 0, 255], bitmapData);
	}

	public function test_drawWithSmoothing()
	{
		var smooth = [255, 255, 255, 0, 0x3F, 0xBF, 0xBF, 0x3F, 0, 0, 0, 255];
		var sharp = [255, 255, 255, 0, 0, 255, 255, 0, 0, 0, 0, 255];

		for (smoothing in [false, true])
		{
			for (parameter in [false, true])
			{
				var expected = smoothing ? smooth : sharp;
				var name = "smoothing " + smoothing + ", draw() with " + parameter;
				var matrix = new Matrix(2, 0, 0, 1, 3, 0);

				var bitmapData = new BitmapData(16, 16, false, 0xFFFFFF);
				bitmapData.draw(new Bitmap(getColumns(), AUTO, smoothing), matrix, null, null, null, parameter);
				assertRow("Bitmap, " + name, expected, bitmapData);

				var shape = new Shape();
				shape.graphics.beginBitmapFill(getColumns(), null, true, smoothing);
				shape.graphics.drawRect(0, 0, 4, 10);
				bitmapData = new BitmapData(16, 16, false, 0xFFFFFF);
				bitmapData.draw(shape, matrix, null, null, null, parameter);
				assertRow("fill, " + name, expected, bitmapData);
			}
		}
	}

	#if (js && html5)
	// Half a pixel beside a triangle that is nearly on edge is far outside of its bitmap, and in another place for each
	public function test_bitmapFill_trianglesOnEdge()
	{
		var bitmapData = new BitmapData(256, 256, false, 0xFF0000);
		var shape = new Shape();
		var made = countCopies(bitmapData);

		for (i in 0...300)
		{
			var angle = i * 0.7, thin = 0.0005 + (i % 7) * 0.0003;
			var x = Math.cos(angle) * 0.3, y = Math.sin(angle) * 0.3;
			var matrix = new Matrix(x, y, x - y * thin, y + x * thin, 100, 100);
			shape.graphics.beginBitmapFill(bitmapData, matrix, false, true);
			shape.graphics.moveTo(100, 100);
			shape.graphics.lineTo(100 + matrix.a * 256, 100 + matrix.b * 256);
			shape.graphics.lineTo(100 + matrix.c * 256, 100 + matrix.d * 256);
			shape.graphics.endFill();
		}

		new BitmapData(200, 200, true, 0).draw(shape);
		var pixels = made();
		Assert.isTrue(pixels < 2000000, 'copies of $pixels pixels for a bitmap of 65536');
	}

	public function test_bitmapFill_takingTurns()
	{
		var bitmapData = new BitmapData(3000, 1000, false, 0xFF0000);
		var target = new BitmapData(10, 10, true, 0);
		var made = countCopies(bitmapData);

		// One needs what is left of the bitmap and one what is right of it, and both together are too large to keep
		for (i in 0...60)
		{
			var shape = new Shape();
			var x = i % 2 == 0 ? -3000 : 3000;
			shape.graphics.beginBitmapFill(bitmapData, null, false, true);
			shape.graphics.drawRect(x, 0, 3000, 1000);
			shape.graphics.endFill();
			target.draw(shape, new Matrix(0.003, 0, 0, 0.01));
		}

		var pixels = made();
		Assert.isTrue(pixels < 60000000, 'copies of $pixels pixels');
	}

	// How many pixels all patterns have together that aren't the bitmap itself
	private static function countCopies(bitmapData:BitmapData):Void->Float
	{
		return js.Syntax.code("(function(width) { var made = 0, type = CanvasRenderingContext2D.prototype, create = type.createPattern;
			type.createPattern = function(image, repeat) { if (image.width != width) made += image.width * image.height; return create.call(this, image, repeat); };
			return function() { type.createPattern = create; return made; }; })({0})", bitmapData.width);
	}
	#end
}

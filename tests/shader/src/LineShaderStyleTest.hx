package;

import openfl.display.BitmapData;
import openfl.display.CapsStyle;
import openfl.display.Graphics;
import openfl.display.GraphicsPath;
import openfl.display.GraphicsShaderFill;
import openfl.display.GraphicsStroke;
import openfl.display.IBitmapDrawable;
import openfl.display.IGraphicsData;
import openfl.display.LineScaleMode;
import openfl.display.Shader;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 draws, for the same shaders written as Pixel Bender byte code. Each
	shader that shows its coordinates gives x / 64 in red and y / 64 in green.
**/
class LineShaderStyleTest extends Test
{
	public function test_errors()
	{
		var graphics = new Shape().graphics;
		graphics.lineStyle(2);

		throws(2007, "TypeError", function() graphics.lineShaderStyle(null));
		throws(2171, "ArgumentError", function() graphics.lineShaderStyle(new Shader()));
		throws(2164, "ArgumentError", function() graphics.lineShaderStyle(TestShaders.make("src")));

		graphics.lineShaderStyle(TestShaders.make("coord"));
		graphics.lineShaderStyle(TestShaders.make("coord"), new Matrix());
		Assert.pass();
	}

	public function test_coordinates()
	{
		if (TestDrawing.skip()) return;

		var bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			line(graphics);
		});

		TestDrawing.equalPixels("ff0e2a00 ff122a00 ff162a00 ff1a2a00", bitmapData, 3, 10);
		TestDrawing.equalPixels("ff9d2a00 ffa12a00 ffa52a00", bitmapData, 39, 10);
		TestDrawing.equalPixels("0 ff521e00 ff522200 ff522600 ff522a00 ff522e00 ff523200 0", bitmapData, 20, 6, true);
	}

	public function test_input()
	{
		if (TestDrawing.skip()) return;

		var shader = TestShaders.make("src");
		var source = new BitmapData(16, 16, true, 0);

		for (y in 0...16)
		{
			for (x in 0...16)
			{
				source.setPixel32(x, y, 0xFF000000 | (x * 16) << 16 | (y * 16) << 8);
			}
		}

		shader.data.src.input = source;

		var bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(shader);
			line(graphics);
		});

		TestDrawing.equalPixels("ff30a000 ff40a000", bitmapData, 3, 10);
		// past the input's edge its last pixel goes on
		TestDrawing.equalPixels("ffe0a000 fff0a000 fff0a000 fff0a000", bitmapData, 14, 10);
		TestDrawing.equalPixels("0 ffc07000 ffc08000 ffc09000 ffc0a000 ffc0b000 ffc0c000 0", bitmapData, 12, 6, true);

		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(shader, new Matrix(2, 0, 0, 2, 8, 4));
			line(graphics);
		});

		TestDrawing.equalPixels("ff003000 ff003000 ff003000 ff003000 ff003000 ff003000 ff003000 ff103000 ff103000 ff203000", bitmapData, 3, 10);
	}

	public function test_matrix()
	{
		if (TestDrawing.skip()) return;

		var matrix = new Matrix(2, 0, 0, 2, 8, 4);
		var bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(TestShaders.make("coord"), matrix);
			line(graphics);
		});

		TestDrawing.equalPixels("ff000d00 ff000d00 ff000d00 ff000d00 ff000d00 ff010d00 ff030d00 ff050d00", bitmapData, 3, 10);
		TestDrawing.equalPixels("0 ff190700 ff190900 ff190b00 ff190d00 ff190f00 ff191100 0", bitmapData, 20, 6, true);
	}

	public function test_copies()
	{
		if (TestDrawing.skip()) return;

		// Neither the shader nor the matrix is looked at again
		var shader = constant(1, 0, 0, 1);
		var bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(4);
			graphics.lineShaderStyle(shader);
			shader.data.color.value = [0, 0, 1, 1];
			line(graphics);
		});
		TestDrawing.equalPixels("ffff0000 ffff0000", bitmapData, 5, 10);

		var matrix = new Matrix(1, 0, 0, 1, 8, 4);
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(4);
			graphics.lineShaderStyle(TestShaders.make("coord"), matrix);
			matrix.tx = 0;
			line(graphics);
		});
		TestDrawing.equalPixels("ff001a00 ff001a00 ff021a00 ff061a00 ff0a1a00", bitmapData, 6, 10);
	}

	public function test_lineStyle()
	{
		if (TestDrawing.skip()) return;

		// no line without a lineStyle()
		var bitmapData = draw(function(graphics)
		{
			graphics.lineShaderStyle(TestShaders.make("coord"));
			line(graphics);
		});
		TestDrawing.equalPixels("0 0 0", bitmapData, 9, 10);
		TestDrawing.equalPixels("0 0 0", bitmapData, 9, 9);

		// nor after one that ends the lines
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineStyle();
			graphics.lineShaderStyle(TestShaders.make("coord"));
			line(graphics);
		});
		TestDrawing.equalPixels("0 0 0", bitmapData, 9, 10);

		// the next one takes the shader away
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			graphics.moveTo(5, 10);
			graphics.lineTo(20, 10);
			graphics.lineStyle(6, 0xFF);
			graphics.lineTo(40, 10);
		});
		TestDrawing.equalPixels("ff3a2a00 ff3e2a00", bitmapData, 14, 10);
		TestDrawing.equalPixels("ff0000ff ff0000ff", bitmapData, 24, 10);

		// the line's own alpha is not used
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6, 0xFF, 0.5);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			line(graphics);
		});
		TestDrawing.equalPixels("0 0", bitmapData, 0, 10);
		TestDrawing.equalPixels("ff0e2a00 ff122a00", bitmapData, 3, 10);

		// its caps are
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(6, 0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			graphics.moveTo(5.5, 10);
			graphics.lineTo(20, 10);
		});
		TestDrawing.equalPixels("0 0 0", bitmapData, 2, 10);
		TestDrawing.equalPixels("ff1a2a00 ff1e2a00", bitmapData, 6, 10);
		TestDrawing.equalPixels("ff4e2a00 0 0", bitmapData, 19, 10);
	}

	public function test_alpha()
	{
		if (TestDrawing.skip()) return;

		var half = function(graphics:Graphics)
		{
			graphics.lineStyle(6);
			graphics.lineShaderStyle(constant(0.5, 0, 0, 0.5));
			line(graphics);
		};

		TestDrawing.equalPixels("80ff0000 80ff0000", draw(half), 5, 10);
		TestDrawing.equalPixels("ff806400 ff806400", draw(half, 0x00C800), 5, 10);

		var shape = new Shape();
		shape.graphics.lineStyle(6);
		shape.graphics.lineShaderStyle(constant(1, 0, 0, 1));
		line(shape.graphics);
		shape.alpha = 0.5;
		TestDrawing.equalPixels("7fff0000 7fff0000", drawInParent(shape), 5, 10);
	}

	public function test_transform()
	{
		if (TestDrawing.skip()) return;

		// The coordinates are those of the shape, at the center of each pixel that is drawn
		var shape = new Shape();
		shape.graphics.lineStyle(4);
		shape.graphics.lineShaderStyle(TestShaders.make("coord"));
		shape.graphics.moveTo(5, 10);
		shape.graphics.lineTo(20, 10);

		shape.scaleX = 2;
		shape.x = 3;
		TestDrawing.equalPixels("ff0f2a00 ff112a00 ff132a00 ff152a00 ff172a00 ff192a00", drawInParent(shape), 10, 10);
		TestDrawing.equalPixels("ff512a00 ff532a00", drawInParent(shape), 43, 10);

		shape.scaleX = 1;
		shape.x = 5;
		shape.y = 6;
		TestDrawing.equalPixels("ff122a00 ff162a00 ff1a2a00", drawInParent(shape), 9, 16);
	}

	public function test_several()
	{
		if (TestDrawing.skip()) return;

		var bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(4, 0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			graphics.moveTo(5, 10);
			graphics.lineTo(20, 10);
			graphics.moveTo(5, 20);
			graphics.lineShaderStyle(constant(0, 0, 1, 1));
			graphics.lineTo(20, 20);
		});
		TestDrawing.equalPixels("0 ff162a00 ff1a2a00 ff1e2a00", bitmapData, 4, 10);
		TestDrawing.equalPixels("ff4e2a00 0", bitmapData, 19, 10);
		TestDrawing.equalPixels("0 ff0000ff ff0000ff", bitmapData, 4, 20);
		TestDrawing.equalPixels("ff0000ff 0", bitmapData, 19, 20);

		// with a fill
		bitmapData = draw(function(graphics)
		{
			graphics.lineStyle(4, 0, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE);
			graphics.lineShaderStyle(TestShaders.make("coord"));
			graphics.beginFill(0xFF00FF);
			graphics.drawRect(5, 5, 20, 20);
		});
		TestDrawing.equalPixels("0 ff0e2a00 ff122a00 ff162a00 ff1a2a00 ffff00ff", bitmapData, 2, 10);
		TestDrawing.equalPixels("ffff00ff ff5e2a00 ff622a00 ff662a00 ff6a2a00 0", bitmapData, 22, 10);
	}

	public function test_within()
	{
		if (TestDrawing.isSupported()) within(function(source, width, height) return TestDrawing.draw(source, width, height));

		#if ((js && html5) || lime_cairo)
		if (canDrawSoftware()) within(drawSoftware);
		#end

		Assert.pass();
	}

	// Within a path, what was drawn before stays as it was, and the line goes on from there. AIR 32 does this for
	// lineGradientStyle(), which it draws here, and puts lineShaderStyle() and lineBitmapStyle() off until the next
	// moveTo(). OpenFL does it for all three.
	private function within(draw:IBitmapDrawable->Int->Int->BitmapData):Void
	{
		var shape = new Shape();
		drawWithin(shape.graphics);
		var bitmapData = draw(shape, 60, 30);
		TestDrawing.equalPixels("0 ff0000ff ff0000ff", bitmapData, 2, 12);
		TestDrawing.equalPixels("ff0000ff ff0000ff ffff0000 ffff0000", bitmapData, 18, 10);
		TestDrawing.equalPixels("ffff0000 ffff0000 0", bitmapData, 38, 10);
		// what was drawn before is not closed
		TestDrawing.equalPixels("0 0", bitmapData, 12, 14);

		// and in the parts of a scale9Grid
		shape.graphics.clear();
		shape.graphics.beginFill(0xFFFF00);
		shape.graphics.drawRect(-4, -2, 50, 20);
		shape.graphics.endFill();
		drawWithin(shape.graphics);
		shape.scale9Grid = new Rectangle(10, 5, 20, 10);
		shape.width = 100;
		shape.height = 40;
		shape.x = 10;
		shape.y = 5;
		var parent = new Sprite();
		parent.addChild(shape);
		bitmapData = draw(parent, 110, 50);
		TestDrawing.equalPixels("ffffff00 ffffff00", bitmapData, 6, 22);
		TestDrawing.equalPixels("ff0000ff ff0000ff ffff0000 ffff0000", bitmapData, 49, 22);
		TestDrawing.equalPixels("ffff0000 ffff0000 ffffff00 ffffff00", bitmapData, 94, 22);
		TestDrawing.equalPixels("ffffff00 ffffff00", bitmapData, 70, 18, true);
		TestDrawing.equalPixels("ffffff00 ffffff00", bitmapData, 70, 25, true);
	}

	private static function drawWithin(graphics:Graphics):Void
	{
		graphics.lineStyle(4, 0x0000FF, 1, false, LineScaleMode.NORMAL, CapsStyle.NONE);
		graphics.moveTo(5, 17);
		graphics.lineTo(5, 10);
		graphics.lineTo(20, 10);
		#if flash
		graphics.lineGradientStyle(LINEAR, [0xFF0000, 0xFF0000], [1, 1], [0, 0xFF]);
		#else
		var shader = TestShaders.make("src");
		shader.data.src.input = new BitmapData(4, 4, true, 0xFFFF0000);
		shader.data.src.wrap = openfl.display3D.Context3DWrapMode.REPEAT;
		graphics.lineShaderStyle(shader);
		#end
		graphics.lineTo(40, 10);
	}

	private static function drawSoftware(source:IBitmapDrawable, width:Int, height:Int):BitmapData
	{
		var bitmapData = new BitmapData(width, height, true, 0);
		bitmapData.draw(source, null, null, null, null, true);
		return bitmapData;
	}

	// The browser tests that run without a page have no canvas
	private static function canDrawSoftware():Bool
	{
		#if (js && html5)
		return js.Browser.document != null;
		#else
		return true;
		#end
	}

	public function test_bounds()
	{
		// The shader does not change how far the line goes, nor what it hits
		var shape = new Shape();
		shape.graphics.lineStyle(4);
		shape.graphics.lineShaderStyle(TestShaders.make("coord"));
		shape.graphics.moveTo(5, 10);
		shape.graphics.lineTo(20, 10);

		Assert.isTrue(shape.getBounds(shape).equals(new Rectangle(3, 8, 19, 4)));

		if (Lib.current.stage == null) return;

		Lib.current.stage.addChild(shape);
		Assert.isTrue(shape.hitTestPoint(12, 10, true));
		Assert.isTrue(shape.hitTestPoint(12, 11, true));
		Assert.isFalse(shape.hitTestPoint(12, 13, true));
		Lib.current.stage.removeChild(shape);
	}

	#if !flash
	// AIR 32 crashes on both of these
	public function test_graphicsData()
	{
		var shader = constant(1, 0, 0, 1);
		var stroke = new GraphicsStroke(6, false, LineScaleMode.NONE, CapsStyle.SQUARE);
		stroke.fill = new GraphicsShaderFill(shader, new Matrix(1, 0, 0, 1, 8, 4));
		var path = new GraphicsPath();
		path.moveTo(5, 10);
		path.lineTo(20, 10);

		var shape = new Shape();
		var data = new Vector<IGraphicsData>();
		data.push(stroke);
		data.push(path);
		shape.graphics.drawGraphicsData(data);

		if (TestDrawing.isSupported())
		{
			TestDrawing.equalPixels("0 ffff0000 ffff0000", TestDrawing.draw(shape, 60, 30), 1, 10);
		}

		var read = shape.graphics.readGraphicsData();
		var strokes:Array<GraphicsStroke> = [for (item in read) if ((item is GraphicsStroke)) cast item];
		var last = strokes[strokes.length - 1];
		Assert.equals(6, last.thickness);
		Assert.equals(LineScaleMode.NONE, last.scaleMode);
		Assert.equals(CapsStyle.SQUARE, last.caps);
		Assert.isTrue((last.fill is GraphicsShaderFill));
		var fill:GraphicsShaderFill = cast last.fill;
		Assert.equals(8, fill.matrix.tx);
		Assert.equals("1,0,0,1", fill.shader.data.color.value.join(","));

		// The lines after a fill with a shader are read as they were drawn too
		shape.graphics.clear();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.lineStyle(3, 0xFF);
		shape.graphics.lineShaderStyle(shader);
		read = shape.graphics.readGraphicsData();
		strokes = [for (item in read) if ((item is GraphicsStroke)) cast item];
		Assert.equals(2, strokes.length);
		Assert.equals(3, strokes[1].thickness);
		Assert.isTrue((strokes[1].fill is GraphicsShaderFill));
		fill = cast strokes[1].fill;
		Assert.isNull(fill.matrix);

		// Without a lineStyle() there is no line to read
		shape.graphics.clear();
		shape.graphics.lineShaderStyle(shader);
		strokes = [for (item in shape.graphics.readGraphicsData()) if ((item is GraphicsStroke)) cast item];
		Assert.equals(0, strokes.length);
	}

	public function test_copyFrom()
	{
		var shape = new Shape();
		shape.graphics.lineStyle(6);
		shape.graphics.lineShaderStyle(TestShaders.make("coord"), new Matrix(2, 0, 0, 2, 8, 4));
		line(shape.graphics);

		var copy = new Shape();
		copy.graphics.copyFrom(shape.graphics);

		var strokes = [for (item in copy.graphics.readGraphicsData()) if ((item is GraphicsStroke)) item];
		Assert.equals(2, strokes.length);

		if (TestDrawing.isSupported())
		{
			TestDrawing.equalPixels("ff000d00 ff000d00", TestDrawing.draw(copy, 60, 30), 3, 10);
			TestDrawing.equalPixels("ff010d00 ff030d00", TestDrawing.draw(copy, 60, 30), 8, 10);
		}
	}

	#if ((js && html5) || lime_cairo)
	// The software renderers run no shader: its first input is the line's bitmap, as it is for beginShaderFill()
	public function test_software()
	{
		if (!canDrawSoftware())
		{
			Assert.pass();
			return;
		}

		var source = new BitmapData(5, 4, true, 0xFF0000FF);
		source.setPixel32(1, 2, 0xFFFF0000);
		var shader = TestShaders.make("src");
		shader.data.src.input = source;
		shader.data.src.wrap = openfl.display3D.Context3DWrapMode.REPEAT;

		var bitmapData = drawLine(shader);
		TestDrawing.equalPixels("ff0000ff ff0000ff ff0000ff ffff0000 ff0000ff ff0000ff ff0000ff ff0000ff ffff0000", bitmapData, 3, 10);
		TestDrawing.equalPixels("ff0000ff ff0000ff", bitmapData, 5, 9);

		bitmapData = drawLine(shader, new Matrix(1, 0, 0, 1, 1, 1));
		TestDrawing.equalPixels("ff0000ff ff0000ff ff0000ff ffff0000 ff0000ff", bitmapData, 4, 11);

		// with the filter of the input
		shader.data.src.filter = openfl.display3D.Context3DTextureFilter.NEAREST;
		bitmapData = drawLine(shader, new Matrix(4, 0, 0, 4));
		TestDrawing.equalPixels("ff0000ff ffff0000 ffff0000 ffff0000 ffff0000 ff0000ff", bitmapData, 3, 10);
		shader.data.src.filter = openfl.display3D.Context3DTextureFilter.LINEAR;
		bitmapData = drawLine(shader, new Matrix(4, 0, 0, 4));
		Assert.notEquals(0xFFFF0000, bitmapData.getPixel32(4, 10));
		Assert.notEquals(0xFF0000FF, bitmapData.getPixel32(4, 10));

		// and without an input that has pixels, the color of lineStyle() stays
		TestDrawing.equalPixels("ffff00ff ffff00ff", drawLine(TestShaders.make("coord")), 5, 10);
		source.disposeImage();
		TestDrawing.equalPixels("ffff00ff ffff00ff", drawLine(shader), 5, 10);
	}

	public function test_software_fill()
	{
		if (!canDrawSoftware())
		{
			Assert.pass();
			return;
		}

		var source = new BitmapData(2, 1, false, 0xFF0000);
		source.setPixel(1, 0, 0x0000FF);
		var shader = TestShaders.make("src");
		shader.data.src.input = source;
		shader.data.src.filter = openfl.display3D.Context3DTextureFilter.NEAREST;
		shader.data.src.wrap = openfl.display3D.Context3DWrapMode.REPEAT;
		var shape = new Shape();
		shape.graphics.beginShaderFill(shader, new Matrix(2, 0, 0, 2, 1, 0));
		shape.graphics.drawRect(0, 0, 8, 4);
		TestDrawing.equalPixels("ff0000ff ffff0000 ffff0000 ff0000ff ff0000ff ffff0000", drawSoftware(shape, 8, 4), 0, 1);

		shape.graphics.clear();
		shape.graphics.beginShaderFill(shader);
		shape.graphics.drawRect(0, 0, 8, 4);
		TestDrawing.equalPixels("ffff0000 ff0000ff ffff0000 ff0000ff", drawSoftware(shape, 8, 4), 0, 1);
	}

	private static function drawLine(shader:Shader, ?matrix:Matrix):BitmapData
	{
		var shape = new Shape();
		shape.graphics.lineStyle(6, 0xFF00FF);
		shape.graphics.lineShaderStyle(shader, matrix);
		line(shape.graphics);
		return drawSoftware(shape, 60, 30);
	}
	#end
	#end

	private static function constant(r:Float, g:Float, b:Float, a:Float):Shader
	{
		var shader = TestShaders.make("constant");
		shader.data.color.value = [r, g, b, a];
		return shader;
	}

	private static function line(graphics:Graphics):Void
	{
		graphics.moveTo(5, 10);
		graphics.lineTo(40, 10);
	}

	private static function draw(method:Graphics->Void, ?background:Int):BitmapData
	{
		var shape = new Shape();
		method(shape.graphics);
		return TestDrawing.draw(shape, 60, 30, background);
	}

	private static function drawInParent(shape:Shape):BitmapData
	{
		var parent = new Sprite();
		parent.addChild(shape);
		return TestDrawing.draw(parent, 60, 30);
	}

	private static function throws(id:Int, type:String, method:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var error:Error = null;

		try
		{
			method();
		}
		catch (e:Error)
		{
			error = e;
		}

		Assert.notNull(error, "no error thrown", pos);
		if (error == null) return;
		Assert.equals(id, error.errorID, pos);
		Assert.equals(type, error.name, pos);
	}
}

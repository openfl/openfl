package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BlurFilter;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// Draws on the stage with the renderer and reads the window's pixels back. The expected values are what AIR 32
// draws. Without a window that can be read there is nothing to check.
class DisplayObjectRenderTest extends Test
{
	#if (!flash && lime)
	private var root:Sprite;

	public function setup():Void
	{
		root = new Sprite();
		root.graphics.beginFill(0xFFFFFF);
		root.graphics.drawRect(0, 0, 300, 200);
		if (Lib.current.stage != null) Lib.current.stage.addChild(root);
	}

	public function teardown():Void
	{
		if (Lib.current.stage != null) Lib.current.stage.removeChild(root);
	}

	private function check(name:String, expected:Array<Array<Int>>):Void
	{
		var stage = Lib.current.stage;

		if (stage == null || stage.context3D == null || stage.window == null)
		{
			Assert.pass("No window");
			return;
		}

		var image = DisplayObject3DRenderTest.render(stage);

		for (item in expected)
		{
			var pixel = image.getPixel32(item[0], item[1], ARGB32);
			var same = true;
			for (shift in [16, 8, 0])
			{
				if (Math.abs(((pixel >> shift) & 0xFF) - ((item[2] >> shift) & 0xFF)) > 3) same = false;
			}
			Assert.isTrue(same, name + " at " + item[0] + ", " + item[1] + ": " + StringTools.hex(pixel & 0xFFFFFF, 6) + " for " + StringTools.hex(item[2], 6));
		}
	}

	private function circle(color:Int, alpha:Float = 1):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color, alpha);
		shape.graphics.moveTo(0, 30);
		shape.graphics.curveTo(0, 0, 30, 0);
		shape.graphics.curveTo(60, 0, 60, 30);
		shape.graphics.curveTo(60, 60, 30, 60);
		shape.graphics.curveTo(0, 60, 0, 30);
		return shape;
	}

	private function box(color:Int, x:Float, y:Float, width:Float, height:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color);
		shape.graphics.drawRect(x, y, width, height);
		return shape;
	}

	public function test_cacheAsBitmapChangesRenderer()
	{
		// What a cached object shows decides whether it is drawn in hardware or in software. What was drawn last is
		// seen after each change, also when nothing is drawn again.
		var cached = new Sprite();
		cached.cacheAsBitmap = true;
		root.addChild(cached);

		for (i in 0...3)
		{
			cached.removeChildren();
			cached.addChild(box(0xFF0000, 0, 0, 60, 60));
			check("box", [[30, 30, 0xFF0000], [2, 2, 0xFF0000]]);
			check("box again", [[30, 30, 0xFF0000], [2, 2, 0xFF0000]]);

			cached.removeChildren();
			cached.addChild(circle(0x0000FF));
			check("circle", [[30, 30, 0x0000FF], [2, 2, 0xFFFFFF]]);
			check("circle again", [[30, 30, 0x0000FF], [2, 2, 0xFFFFFF]]);

			var inner = new Sprite();
			inner.addChild(circle(0x00FF00));
			cached.removeChildren();
			cached.addChild(inner);
			check("nested", [[30, 30, 0x00FF00], [2, 2, 0xFFFFFF]]);
			check("nested again", [[30, 30, 0x00FF00], [2, 2, 0xFFFFFF]]);
		}
	}

	public function test_cacheAsBitmapWithoutFilterOfChild()
	{
		if (Lib.current.stage == null || Lib.current.stage.context3D == null || Lib.current.stage.window == null)
		{
			Assert.pass("No window");
			return;
		}

		var cached = new Sprite();
		cached.cacheAsBitmap = true;
		root.addChild(cached);
		var child = box(0xFF0000, 0, 0, 60, 60);
		cached.addChild(child);

		child.filters = [new BlurFilter(4, 4)];
		check("blur", [[30, 30, 0xFF0000]]);
		child.filters = null;
		child.graphics.clear();
		child.graphics.beginFill(0x0000FF);
		child.graphics.drawRect(0, 0, 60, 60);
		check("no blur", [[30, 30, 0x0000FF], [2, 2, 0x0000FF]]);

		child.blendMode = MULTIPLY;
		DisplayObject3DRenderTest.render(Lib.current.stage);
		child.blendMode = NORMAL;
		check("normal", [[30, 30, 0x0000FF], [2, 2, 0x0000FF]]);
	}

	public function test_maskGoesByFills()
	{
		// However clear a fill is, it masks like any other
		for (alpha in [1, 0.2, 0])
		{
			var content = box(0xFF0000, 0, 0, 100, 100);
			var mask = circle(0x000000, alpha);
			root.addChild(content);
			root.addChild(mask);
			content.mask = mask;
			check("alpha " + alpha, [[30, 30, 0xFF0000], [2, 2, 0xFFFFFF], [80, 80, 0xFFFFFF]]);
			root.removeChild(content);
			root.removeChild(mask);
		}

		// The lines do not count
		var content = box(0xFF0000, 0, 0, 100, 100);
		var mask = new Shape();
		mask.graphics.lineStyle(20, 0);
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(30, 30, 30, 30);
		mask.graphics.endFill();
		mask.graphics.moveTo(0, 80);
		mask.graphics.lineTo(100, 80);
		root.addChild(content);
		root.addChild(mask);
		content.mask = mask;
		check("lines", [[45, 45, 0xFF0000], [25, 45, 0xFFFFFF], [50, 80, 0xFFFFFF]]);

		// It is drawn in full again once it is no mask any more
		content.mask = null;
		check("lines without a mask", [[45, 45, 0x000000], [25, 45, 0x000000], [50, 80, 0x000000], [5, 5, 0xFF0000]]);
	}

	// Used as a mask and then not, it looks as it did before
	private function checkAfterMask(name:String, shape:Shape, expected:Array<Array<Int>>):Void
	{
		var content = box(0x00FF00, 100, 0, 20, 20);
		root.addChild(content);
		root.addChild(shape);
		check(name + " before", expected);
		content.mask = shape;
		check(name + " as a mask", [[110, 10, 0xFFFFFF]]);
		content.mask = null;
		check(name + " after", expected);
		// a frame later nothing has changed
		check(name + " later", expected);
		root.removeChild(content);
		root.removeChild(shape);
	}

	public function test_shapeAfterMask()
	{
		// Without its line, the first one can be drawn in hardware
		var lined = new Shape();
		lined.graphics.lineStyle(10, 0x0000FF);
		lined.graphics.beginFill(0xFF0000);
		lined.graphics.drawRect(10, 10, 50, 50);
		lined.graphics.endFill();
		checkAfterMask("line", lined, [[10, 30, 0x0000FF], [35, 35, 0xFF0000]]);

		var matrix = new Matrix();
		matrix.createGradientBox(50, 50, 0, 10, 10);
		var gradient = new Shape();
		gradient.graphics.beginGradientFill(LINEAR, [0xFF0000, 0xFF0000, 0x0000FF, 0x0000FF], [1, 1, 1, 1], [0, 127, 128, 255], matrix);
		gradient.graphics.drawRect(10, 10, 50, 50);
		gradient.graphics.endFill();
		checkAfterMask("gradient", gradient, [[20, 30, 0xFF0000], [50, 30, 0x0000FF]]);

		var bitmapData = new BitmapData(20, 20, false, 0xFF0000);
		bitmapData.fillRect(new Rectangle(10, 0, 10, 20), 0x0000FF);
		var bitmap = new Shape();
		bitmap.graphics.beginBitmapFill(bitmapData, new Matrix(2, 0, 0, 2, 10, 10));
		bitmap.graphics.drawRect(10, 10, 40, 40);
		bitmap.graphics.endFill();
		checkAfterMask("bitmap", bitmap, [[15, 30, 0xFF0000], [45, 30, 0x0000FF]]);
	}

	public function test_bitmapDataDrawAfterMask()
	{
		var content = box(0x00FF00, 0, 0, 60, 60);
		var mask = circle(0xFF0000, 0.5);
		mask.graphics.endFill();
		mask.graphics.lineStyle(4, 0x0000FF);
		mask.graphics.moveTo(0, 30);
		mask.graphics.lineTo(60, 30);
		root.addChild(content);
		root.addChild(mask);
		content.mask = mask;
		check("mask", [[30, 15, 0x00FF00], [30, 30, 0x00FF00]]);
		content.mask = null;

		var bitmapData = new BitmapData(60, 60, false, 0xFFFFFF);
		bitmapData.draw(mask);
		Assert.equals("0000FF", StringTools.hex(bitmapData.getPixel(30, 30), 6));
		var pixel = bitmapData.getPixel(30, 15);
		Assert.isTrue((pixel >> 16) >= 0xFD && Math.abs((pixel & 0xFF) - 0x80) <= 3, StringTools.hex(pixel, 6));
	}

	@:access(openfl.display.Graphics)
	public function test_shapeLargerThanATexture()
	{
		var maxWidth = Graphics.maxTextureWidth;
		var maxHeight = Graphics.maxTextureHeight;
		if (maxWidth == null || maxHeight == null)
		{
			Assert.pass("No window");
			return;
		}

		// curves keep it out of the hardware
		var shape = circle(0xFF0000);
		shape.scaleX = shape.scaleY = 4;
		root.addChild(shape);

		Graphics.maxTextureWidth = Graphics.maxTextureHeight = 100;
		check("circle", [[120, 120, 0xFF0000], [20, 120, 0xFF0000], [120, 20, 0xFF0000], [10, 10, 0xFFFFFF]]);
		var width = shape.graphics.__width;
		var height = shape.graphics.__height;
		Graphics.maxTextureWidth = maxWidth;
		Graphics.maxTextureHeight = maxHeight;

		Assert.equals(100, width);
		Assert.equals(100, height);
	}

	@:access(openfl.display.Graphics)
	public function test_maskCommandsAreKept()
	{
		if (Lib.current.stage == null || Lib.current.stage.context3D == null)
		{
			Assert.pass("No window");
			return;
		}

		var content = box(0xFF0000, 0, 0, 100, 100);
		var mask = box(0x000000, 30, 30, 30, 30);
		root.addChild(content);
		root.addChild(mask);
		content.mask = mask;
		check("mask", [[45, 45, 0xFF0000], [15, 15, 0xFFFFFF]]);
		content.x = 2;
		check("second frame", [[45, 45, 0xFF0000], [15, 15, 0xFFFFFF]]);
		var commands = mask.graphics.__maskCommands;
		content.x = 1;
		check("next frame", [[45, 45, 0xFF0000], [15, 15, 0xFFFFFF]]);
		Assert.notNull(commands);
		Assert.isTrue(mask.graphics.__maskCommands == commands);

		mask.graphics.beginFill(0);
		mask.graphics.drawRect(0, 0, 20, 20);
		check("drawn on", [[45, 45, 0xFF0000], [15, 15, 0xFF0000], [25, 15, 0xFFFFFF]]);
	}

	@:access(openfl.display.DisplayObject)
	public function test_clippingLayers()
	{
		// A clipping layer of a timeline in the range of another one is clipped by it as well
		var content = box(0xFF0000, 0, 0, 100, 100);
		var inner = box(0x000000, 0, 0, 60, 60);
		var outer = box(0x000000, 30, 30, 60, 60);
		root.addChild(outer);
		root.addChild(inner);
		root.addChild(content);
		inner.clippingLayer = outer;
		content.clippingLayer = inner;
		check("clipping layers", [[45, 45, 0xFF0000], [15, 15, 0xFFFFFF], [75, 75, 0xFFFFFF]]);
	}

	@:access(openfl.display.Graphics)
	public function test_joinedFills()
	{
		// Nothing of what is behind shows between two fills that do not overlap. The curve keeps it out of the hardware.
		var shape = new Shape();
		shape.graphics.beginFill(0x000000);
		shape.graphics.moveTo(0, 0);
		shape.graphics.lineTo(20.5, 0);
		shape.graphics.lineTo(20.5, 40);
		shape.graphics.curveTo(10, 40, 0, 40);
		shape.graphics.lineTo(0, 0);
		shape.graphics.beginFill(0x000000);
		shape.graphics.moveTo(20.5, 0);
		shape.graphics.lineTo(40, 0);
		shape.graphics.lineTo(40, 40);
		shape.graphics.curveTo(30, 40, 20.5, 40);
		shape.graphics.lineTo(20.5, 0);
		shape.graphics.endFill();
		shape.graphics.__joinFills(2);
		root.addChild(shape);
		check("joined", [[10, 20, 0x000000], [20, 20, 0x000000], [30, 20, 0x000000], [50, 20, 0xFFFFFF]]);

		var copy = new Shape();
		copy.graphics.copyFrom(shape.graphics);
		copy.x = 100;
		root.addChild(copy);
		check("copied", [[110, 20, 0x000000], [120, 20, 0x000000], [130, 20, 0x000000]]);
	}

	public function test_fillRectInMemoryAndTexture()
	{
		var stage = Lib.current.stage;
		if (stage == null || stage.context3D == null)
		{
			Assert.pass("No window");
			return;
		}

		// A bitmap that was drawn into in hardware is filled in its texture and in its image, and in the same pixels
		var context = stage.context3D;
		var bitmapData = new BitmapData(6, 1, false, 0xFFFFFF);
		context.setRenderToTexture(bitmapData.getTexture(context));
		context.clear(1, 1, 1);
		context.setRenderToBackBuffer();
		bitmapData.fillRect(new Rectangle(0.6, 0, 1, 1), 0xFF0000);
		bitmapData.fillRect(new Rectangle(3, 0, 1, 1), 0x0000FF);

		var expected = [0xFFFFFF, 0xFF0000, 0xFFFFFF, 0x0000FF, 0xFFFFFF, 0xFFFFFF];
		Assert.same(expected, [for (x in 0...6) bitmapData.getPixel(x, 0)]);

		var bitmap = new Bitmap(bitmapData);
		bitmap.scaleX = bitmap.scaleY = 10;
		root.addChild(bitmap);
		check("texture", [for (x in 0...6) [x * 10 + 5, 5, expected[x]]]);
	}
	#end
}

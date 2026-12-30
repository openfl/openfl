package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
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

	// With `isNext` the stage draws only what it finds changed
	private function check(name:String, expected:Array<Array<Int>>, isNext:Bool = false):Void
	{
		var stage = Lib.current.stage;

		if (stage == null || stage.context3D == null || stage.window == null)
		{
			Assert.pass("No window");
			return;
		}

		var image = isNext ? DisplayObject3DRenderTest.renderNext(stage) : DisplayObject3DRenderTest.render(stage);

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

	public function test_changesOfMasks()
	{
		// A mask counts wherever it is, so what shows the object is drawn again, also what keeps it in a bitmap
		for (isListed in [true, false])
		{
			var name = isListed ? "mask on the stage" : "mask in no list";
			var parent = new Sprite();
			var content = box(0xFF0000, 0, 0, 100, 100);
			var mask = new Sprite();
			var inner = new Sprite();
			var child = box(0, 0, 0, 40, 100);
			parent.addChild(content);
			inner.addChild(child);
			mask.addChild(inner);
			content.mask = mask;
			parent.cacheAsBitmap = true;
			root.addChild(parent);
			if (isListed) root.addChild(mask);
			check(name, [[30, 30, 0xFF0000], [50, 30, 0xFFFFFF], [90, 30, 0xFFFFFF]], true);

			mask.x = 40;
			check(name + " moved", [[30, 30, 0xFFFFFF], [50, 30, 0xFF0000], [90, 30, 0xFFFFFF]], true);
			child.x = 40;
			check(name + ", child moved", [[30, 30, 0xFFFFFF], [50, 30, 0xFFFFFF], [90, 30, 0xFF0000]], true);
			for (i in 0...2)
			{
				child.graphics.clear();
				child.graphics.beginFill(0);
				child.graphics.drawRect(-80, 0, 40, 100);
				check(name + ", child drawn on the left", [[30, 30, 0xFF0000], [50, 30, 0xFFFFFF], [90, 30, 0xFFFFFF]], true);
				child.graphics.clear();
				child.graphics.beginFill(0);
				child.graphics.drawRect(-40, 0, 40, 100);
				check(name + ", child drawn in the middle", [[30, 30, 0xFFFFFF], [50, 30, 0xFF0000], [90, 30, 0xFFFFFF]], true);
			}
			mask.removeChild(inner);
			mask.graphics.beginFill(0);
			mask.graphics.drawRect(40, 0, 40, 100);
			check(name + ", child removed", [[30, 30, 0xFFFFFF], [50, 30, 0xFFFFFF], [90, 30, 0xFF0000]], true);

			root.removeChild(parent);
			if (isListed) root.removeChild(mask);
		}
	}

	public function test_cachedObjectAsMask()
	{
		// An object that was shown from its bitmap is shown again after it was a mask and changed
		var content = box(0xFF0000, 0, 0, 100, 100);
		var object = new Sprite();
		object.addChild(box(0x0000FF, 0, 0, 40, 40));
		object.cacheAsBitmap = true;
		root.addChild(content);
		root.addChild(object);
		check("object", [[10, 30, 0x0000FF], [30, 30, 0x0000FF], [60, 30, 0xFF0000]], true);
		content.mask = object;
		object.getChildAt(0).width = 20;
		check("mask", [[10, 30, 0xFF0000], [30, 30, 0xFFFFFF], [60, 30, 0xFFFFFF]], true);
		content.mask = null;
		check("object again", [[10, 30, 0x0000FF], [30, 30, 0xFF0000], [60, 30, 0xFF0000]], true);
	}

	public function test_drawOfCachedObjects()
	{
		// draw() gives what the stage shows, also where the bitmap of an object was drawn in hardware
		for (kind in ["shape", "sprite", "bitmap"])
		{
			for (isFiltered in [false, true])
			{
				var filters:Array<BitmapFilter> = isFiltered ? [new BlurFilter(2, 2, 1)] : null;
				var name = kind + (filters == null ? "" : " with a filter");
				var shape = box(0xFF0000, 0, 0, 60, 60);
				var object:DisplayObject = shape;

				if (kind == "sprite")
				{
					var sprite = new Sprite();
					sprite.addChild(shape);
					object = sprite;
				}
				else if (kind == "bitmap")
				{
					object = new Bitmap(new BitmapData(60, 60, false, 0xFF0000));
				}

				if (filters == null)
				{
					object.cacheAsBitmap = true;
				}
				else
				{
					object.filters = filters;
				}

				root.addChild(object);
				Assert.equals(0xFFFF0000, drawPixel(root), name + " before");
				check(name, [[30, 30, 0xFF0000]]);
				Assert.equals(0xFFFF0000, drawPixel(root), name + " on the stage");
				Assert.equals(0xFFFF0000, drawPixel(root), name + " again");

				// and the stage shows the object still, and what is changed in it
				check(name + " afterward", [[30, 30, 0xFF0000], [80, 30, 0xFFFFFF]]);
				object.x = 50;
				check(name + " moved", [[30, 30, 0xFFFFFF], [80, 30, 0xFF0000]]);
				root.removeChild(object);
			}
		}
	}

	public function test_drawWithMaskAndScrollRect()
	{
		// The object that is given to draw() is masked by its own mask and scrollRect, in hardware too
		var stage = Lib.current.stage;

		for (isCached in [false, true])
		{
			for (kind in ["mask", "scrollRect"])
			{
				var name = kind + (isCached ? " of a cached object" : "");
				var parent = new Sprite();
				var object = new Sprite();
				object.addChild(box(0xFF0000, 0, 0, 30, 60));
				object.addChild(box(0x0000FF, 30, 0, 30, 60));
				object.cacheAsBitmap = isCached;
				parent.addChild(object);

				if (kind == "mask")
				{
					var mask = box(0, 20, 10, 20, 40);
					parent.addChild(mask);
					object.mask = mask;
				}
				else
				{
					object.scrollRect = new Rectangle(20, 0, 20, 40);
				}

				var expected = kind == "mask" ? [[10, 20, 0xFFFFFF], [25, 5, 0xFFFFFF], [25, 20, 0xFF0000], [35, 20, 0x0000FF], [45, 20, 0xFFFFFF]] : [
					[5, 20, 0xFF0000],
					[15, 20, 0x0000FF],
					[25, 20, 0xFFFFFF],
					[5, 50, 0xFFFFFF]
				];

				var bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
				bitmapData.draw(object);
				for (item in expected)
				{
					Assert.equals(item[2], bitmapData.getPixel(item[0], item[1]), name + " at " + item[0] + ", " + item[1]);
				}

				if (stage == null || stage.context3D == null || stage.window == null) continue;

				var bitmap = new Bitmap(BitmapData.fromTexture(stage.context3D.createRectangleTexture(100, 100, BGRA, true)));
				// OpenGL doesn't clear a new texture, and on macOS it holds what was there before
				bitmap.bitmapData.fillRect(bitmap.bitmapData.rect, 0);
				root.addChild(bitmap);
				bitmap.bitmapData.draw(object);
				check(name + " in hardware", expected);
				root.removeChild(bitmap);
			}
		}
	}

	private function drawPixel(object:DisplayObject):Int
	{
		var bitmapData = new BitmapData(100, 100, true, 0);
		bitmapData.draw(object);
		return bitmapData.getPixel32(30, 30);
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

	public function test_opaqueBackground()
	{
		for (isCached in [false, true])
		{
			var name = isCached ? "cached" : "background";
			var parent = new Sprite();
			var object = new Sprite();
			object.graphics.beginFill(0xFF0000);
			object.graphics.drawRect(20, 20, 10, 10);
			object.graphics.drawRect(50, 40, 10, 10);
			object.opaqueBackground = 0x00FF00;
			object.cacheAsBitmap = isCached;
			parent.addChild(object);
			root.addChild(parent);
			check(name, [
				[10, 10, 0xFFFFFF], [25, 25, 0xFF0000], [40, 25, 0x00FF00], [25, 45, 0x00FF00], [62, 40, 0xFFFFFF], [40, 52, 0xFFFFFF], [21, 48, 0x00FF00], [58, 21, 0x00FF00]
			]);

			// in its own plane, with the angle of the object
			object.rotation = 45;
			object.x = 60;
			check(name + " turned", [[60, 52, 0x00FF00], [55, 62, 0x00FF00], [35, 45, 0xFFFFFF], [85, 45, 0xFFFFFF], [85, 78, 0xFFFFFF]]);
			object.rotation = object.x = 0;

			// and in all parts of a mask, but not between them
			var mask = new Shape();
			mask.graphics.beginFill(0);
			mask.graphics.drawRect(20, 20, 40, 5);
			mask.graphics.drawRect(20, 40, 40, 5);
			parent.addChild(mask);
			object.mask = mask;
			check(name + " with a mask", [[40, 22, 0x00FF00], [40, 32, 0xFFFFFF], [40, 42, 0x00FF00], [40, 48, 0xFFFFFF]]);
			root.removeChild(parent);
		}
	}

	@:access(openfl.display.Stage)
	public function test_stageRestsWithABitmapInAMask()
	{
		var stage = Lib.current.stage;
		if (stage == null || stage.context3D == null)
		{
			Assert.pass("No window");
			return;
		}

		var content = box(0xFF0000, 0, 0, 100, 100);
		var bitmap = new Bitmap(new BitmapData(30, 30, false, 0));
		var mask = new Sprite();
		mask.addChild(bitmap);
		root.addChild(content);
		root.addChild(mask);
		content.mask = mask;
		check("mask", [[15, 15, 0xFF0000], [45, 45, 0xFFFFFF]]);

		// with nothing changed, the next frame has nothing to draw
		check("next frame", [[15, 15, 0xFF0000], [45, 45, 0xFFFFFF]]);
		stage.__enterFrame(16);
		Assert.isFalse(stage.__renderDirty);

		bitmap.bitmapData.setPixel(0, 0, 0xFFFFFF);
		stage.__enterFrame(16);
		Assert.isTrue(stage.__renderDirty);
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

	@:access(openfl.display.Graphics)
	public function test_shapeFarLargerThanTheStage()
	{
		var stage = Lib.current.stage;

		if (stage == null || stage.context3D == null || stage.window == null)
		{
			Assert.pass("No window");
			return;
		}

		// the left half is red and the right half blue, and a curve above them has all of it drawn in software
		var shape = new Shape();
		var graphics = shape.graphics;
		graphics.beginFill(0xFF0000);
		graphics.moveTo(0, 0);
		graphics.lineTo(5, 0);
		graphics.lineTo(5, 10);
		graphics.lineTo(0, 10);
		graphics.beginFill(0x0000FF);
		graphics.moveTo(5, 0);
		graphics.curveTo(7.5, -5, 10, 0);
		graphics.lineTo(10, 10);
		graphics.lineTo(5, 10);
		root.addChild(shape);

		for (scale in [1, 20, 200, 2000, 1])
		{
			var red = 0xFF0000, blue = 0x0000FF;
			shape.scaleX = shape.scaleY = scale;

			for (offset in [0, 1, 17, 300, 0])
			{
				// moved along the edge between the two, which stays at 30
				shape.x = 30 - 5 * scale;
				shape.y = 30 - 5 * scale + Math.min(offset, 4 * scale);
				check("scale " + scale + ", moved by " + offset, [[29, 30, red], [30, 30, blue]]);
			}

			shape.x = -30 * scale;
			check("beside the stage at scale " + scale, [[29, 30, 0xFFFFFF]]);
			shape.rotation = 90;
			shape.x = 30 + 5 * scale;
			shape.y = 30 - 5 * scale;
			check("turned at scale " + scale, [[30, 29, red], [30, 30, blue]]);
			shape.rotation = 0;
			Assert.isTrue(shape.graphics.__width <= stage.stageWidth + 600 && shape.graphics.__height <= stage.stageHeight + 600,
				shape.graphics.__width + " by " + shape.graphics.__height);
		}

		// a bitmap may be larger than the stage, so all of what is drawn into it counts
		shape.scaleX = shape.scaleY = 200;
		shape.x = 30 - 1000;
		shape.y = 30 - 1000;
		check("before draw()", [[29, 30, 0xFF0000], [30, 30, 0x0000FF]]);
		var bitmapData = new BitmapData(2000, 20, false, 0xFFFFFF);
		bitmapData.draw(shape, new Matrix(200, 0, 0, 200, 0, -1000));
		Assert.equals(0xFF0000, bitmapData.getPixel(5, 10));
		Assert.equals(0x0000FF, bitmapData.getPixel(1990, 10));
		check("after draw()", [[29, 30, 0xFF0000], [30, 30, 0x0000FF]]);
	}
	#end
}

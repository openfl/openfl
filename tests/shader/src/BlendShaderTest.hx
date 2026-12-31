package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shader;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.filters.DropShadowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Lib;
import openfl.Vector;
#if !flash
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 draws, for the same shaders written as Pixel Bender byte code.

	Most tests draw a green square over x 0 to 19 and a gray one over 20 to 39, or nothing there, and in front of
	them a blue rectangle over x 10 to 29 and y 5 to 14 that has the shader.
**/
class BlendShaderTest extends Test
{
	public function test_errors()
	{
		var shape = new Shape();

		throws(2007, "TypeError", function() shape.blendShader = null);
		throws(2007, "TypeError", function() shape.blendShader = new Shader());
		throws(2167, "ArgumentError", function() shape.blendShader = TestShaders.make("coord"));
		throws(2167, "ArgumentError", function() shape.blendShader = TestShaders.make("src"));
		throws(2164, "ArgumentError", function() shape.blendShader = TestShaders.make("three"));
		Assert.equals(BlendMode.NORMAL, shape.blendMode);

		var shader = TestShaders.make("src");
		var graphics = shape.graphics;
		graphics.lineStyle(2);
		throws(2164, "ArgumentError", function() graphics.lineShaderStyle(shader),
			"Error #2164: The Shader input src is missing or an unsupported type.");
		shader.data.src.input = Vector.ofArray([1.0, 2, 3, 4]);
		throws(2166, "ArgumentError", function() graphics.lineShaderStyle(shader), "Error #2166: The Shader input src lacks valid dimensions.");
		shader.data.src.width = 5;
		shader.data.src.height = 1;
		throws(2165, "ArgumentError", function() graphics.lineShaderStyle(shader), "Error #2165: The Shader input src does not have enough data.");

		shape.blendShader = TestShaders.make("mix");
		Assert.equals(BlendMode.SHADER, shape.blendMode);
		Assert.isFalse(shape.cacheAsBitmap);
		throws(2007, "TypeError", function() shape.blendShader = null);
		Assert.equals(BlendMode.SHADER, shape.blendMode);
	}

	public function test_blendMode()
	{
		var shape = new Shape();
		shape.blendMode = BlendMode.SHADER;
		Assert.equals(BlendMode.SHADER, shape.blendMode);

		if (TestDrawing.skip()) return;

		// without a shader it is drawn as with NORMAL
		TestDrawing.equalPixels("ff00c800 ff0000ff", draw(function(front) front.blendMode = BlendMode.SHADER), 9, 7);

		// the shader is kept for when SHADER is set again
		TestDrawing.equalPixels("ff00c800 ff0000ff", draw(function(front)
		{
			front.blendShader = constant(1, 0, 0, 1);
			front.blendMode = BlendMode.NORMAL;
		}), 9, 7);
		TestDrawing.equalPixels("ff00c800 ffff0000", draw(function(front)
		{
			front.blendShader = constant(1, 0, 0, 1);
			front.blendMode = BlendMode.NORMAL;
			front.blendMode = BlendMode.SHADER;
		}), 9, 7);

		// and is not looked at again
		TestDrawing.equalPixels("ff00c800 ffff0000", draw(function(front)
		{
			var shader = constant(1, 0, 0, 1);
			front.blendShader = shader;
			shader.data.color.value = [0, 0, 1, 1];
		}), 9, 7);
	}

	public function test_inputs()
	{
		if (TestDrawing.skip()) return;

		for (transparent in [false, true])
		{
			// the first input is what is behind
			var right = transparent ? "0 0 0 0" : "ff646464 ff646464 ff646464 ff646464";
			var bitmapData = draw(function(front) front.blendShader = TestShaders.make("back"), transparent);
			TestDrawing.equalPixels("ff00c800 ff00c800 ff00c800 " + right, bitmapData, 17, 7);
			TestDrawing.equalPixels("ff00c800 ff00c800 ff00c800", bitmapData, 9, 5);

			// the second one is the object
			bitmapData = draw(function(front) front.blendShader = TestShaders.make("front"), transparent);
			TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff", bitmapData, 9, 7);
			TestDrawing.equalPixels("ff0000ff ff0000ff ff0000ff " + right, bitmapData, 27, 7);
			TestDrawing.equalPixels("ff00c800 ff0000ff", bitmapData, 12, 4, true);
			TestDrawing.equalPixels("ff0000ff ff00c800", bitmapData, 12, 14, true);
		}

		var bitmapData = draw(function(front) front.blendShader = TestShaders.make("mix"));
		TestDrawing.equalPixels("ff00c800 ff006480 ff006480", bitmapData, 9, 7);
		TestDrawing.equalPixels("ff3232b2 ff3232b2 ff646464", bitmapData, 28, 7);

		bitmapData = draw(function(front) front.blendShader = TestShaders.make("mix"), true);
		TestDrawing.equalPixels("ff006480 800000ff", bitmapData, 19, 7);

		// a third one is given with the shader
		var shader = TestShaders.make("three");
		shader.data.extra.input = new BitmapData(40, 20, false, 0xFF8800);
		bitmapData = draw(function(front) front.blendShader = shader);
		TestDrawing.equalPixels("ff00c800 ffff8800 ffff8800", bitmapData, 9, 7);
	}

	public function test_resultReplaces()
	{
		if (TestDrawing.skip()) return;

		// also with an alpha of its own
		var bitmapData = draw(function(front) front.blendShader = constant(0.5, 0, 0, 0.5));
		TestDrawing.equalPixels("ff00c800 80ff0000", bitmapData, 9, 7);
		bitmapData = draw(function(front) front.blendShader = constant(0, 0, 0, 0));
		TestDrawing.equalPixels("ff00c800 0 0", bitmapData, 9, 7);
	}

	public function test_alpha()
	{
		if (TestDrawing.skip()) return;

		// The shader gets the object with its alpha, and its result replaces all the same
		var bitmapData = draw(function(front)
		{
			front.alpha = 0.5;
			front.blendShader = TestShaders.make("front");
		}, true);
		TestDrawing.equalPixels("ff00c800 7f0000ff 7f0000ff", bitmapData, 9, 7);
		TestDrawing.equalPixels("7f0000ff 0", bitmapData, 29, 7);

		bitmapData = draw(function(front)
		{
			front.alpha = 0.5;
			front.blendShader = constant(1, 0, 0, 1);
		});
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 7);

		// It does not run for an object that is not drawn
		TestDrawing.equalPixels("ff00c800 ff00c800", draw(function(front)
		{
			front.alpha = 0;
			front.blendShader = constant(1, 0, 0, 1);
		}), 9, 7);
		TestDrawing.equalPixels("ff00c800 ff00c800", draw(function(front)
		{
			front.visible = false;
			front.blendShader = constant(1, 0, 0, 1);
		}), 9, 7);

		bitmapData = draw(function(front)
		{
			front.transform.colorTransform = new ColorTransform(1, 1, 0.5, 1, 100, 0, 0, 0);
			front.blendShader = TestShaders.make("front");
		});
		TestDrawing.equalPixels("ff00c800 ff64007f", bitmapData, 9, 7);
	}

	public function test_fillAlpha()
	{
		if (TestDrawing.skip()) return;

		// How much of a pixel is covered counts, not the alpha of the fill
		for (item in [{alpha: 0.5, pixels: "ff00c800 ffbf3200 ffff0000 ffff0000"}, {alpha: 0.0, pixels: "ff00c800 ff00c800 ff00c800 ff00c800"}])
		{
			var front = new Shape();
			front.graphics.beginFill(0x0000FF, item.alpha);
			front.graphics.moveTo(10.25, 5);
			front.graphics.lineTo(30, 5);
			front.graphics.lineTo(30, 15);
			front.graphics.lineTo(10.25, 15);
			front.blendShader = constant(1, 0, 0, 1);
			TestDrawing.equalPixels(item.pixels, drawFront(front), 9, 7);
		}
	}

	public function test_line()
	{
		if (TestDrawing.skip()) return;

		// Between its lines a shape without a fill covers nothing
		var front = new Shape();
		front.graphics.lineStyle(2, 0x0000FF);
		front.graphics.drawRect(11, 6, 18, 8);
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000 ff00c800 ff00c800", bitmapData, 9, 10);
		TestDrawing.equalPixels("ff646464 ffff0000 ffff0000 ff646464", bitmapData, 27, 10);
	}

	public function test_bitmap()
	{
		if (TestDrawing.skip()) return;

		// The shader runs for all of a Bitmap, the transparent parts too
		var source = new BitmapData(20, 10, true, 0);
		source.fillRect(new Rectangle(4, 0, 12, 10), 0x800000FF);
		source.fillRect(new Rectangle(10, 0, 6, 10), 0xFF0000FF);

		var front = new Sprite();
		front.addChild(new Bitmap(source));
		front.x = 10;
		front.y = 5;

		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);

		front.blendShader = TestShaders.make("mix");
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 8000c700 8000c700", bitmapData, 9, 7);
		TestDrawing.equalPixels("c0008555 c0008555", bitmapData, 14, 7);
		TestDrawing.equalPixels("ff3232b2 80646464", bitmapData, 25, 7);
	}

	public function test_cached()
	{
		if (TestDrawing.skip()) return;

		// The rectangle of pixels of the cached bitmap, corners too
		var front = new Shape();
		front.graphics.beginFill(0x0000FF);
		front.graphics.drawCircle(20, 10, 5);
		front.blendShader = constant(1, 0, 0, 1);
		TestDrawing.equalPixels("ff00c800 ff00c800", drawFront(front), 15, 5);

		front.cacheAsBitmap = true;
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000", bitmapData, 14, 5);
		TestDrawing.equalPixels("ffff0000 ffff0000 ff646464", bitmapData, 24, 5);
		TestDrawing.equalPixels("ffff0000 ffff0000 ff646464", bitmapData, 24, 15);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 15, 4, true);
		TestDrawing.equalPixels("ffff0000 ffff0000 ff00c800", bitmapData, 15, 14, true);
	}

	public function test_blendModeAfterCachedParent()
	{
		if (TestDrawing.skip()) return;

		// The blend mode in a cached container is not that of what is drawn next
		var root = new Sprite();
		var cached = new Sprite();
		cached.cacheAsBitmap = true;
		cached.addChild(rectangle(0xFF0000, 0, 0, 20, 20));
		var added = rectangle(0x0000FF, 10, 0, 20, 20);
		added.blendMode = ADD;
		cached.addChild(added);
		root.addChild(cached);
		root.addChild(rectangle(0x00FF00, 0, 10, 40, 10));

		var bitmapData = TestDrawing.draw(root, 40, 20);
		Assert.equals("ffff0000", StringTools.hex(bitmapData.getPixel32(5, 5), 8).toLowerCase());
		Assert.equals("ffff00ff", StringTools.hex(bitmapData.getPixel32(15, 5), 8).toLowerCase());
		Assert.equals("ff00ff00", StringTools.hex(bitmapData.getPixel32(5, 15), 8).toLowerCase());
		Assert.equals("ff00ff00", StringTools.hex(bitmapData.getPixel32(15, 15), 8).toLowerCase());
		Assert.equals("ff00ff00", StringTools.hex(bitmapData.getPixel32(25, 15), 8).toLowerCase());
	}

	public function test_children()
	{
		if (TestDrawing.skip()) return;

		// The children are drawn together, with their own blend modes, before the shader runs
		var front = new Sprite();
		front.addChild(rectangle(0xFF0000, 10, 5, 20, 10));
		var child = rectangle(0x0000FF, 12, 5, 4, 10);
		child.blendMode = BlendMode.ADD;
		front.addChild(child);
		front.blendShader = TestShaders.make("front");
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000 ffff00ff ffff00ff ffff00ff ffff00ff ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);
	}

	public function test_child()
	{
		if (TestDrawing.skip()) return;

		// Inside a parent without a blend mode, all that is behind the parent is there too
		var parent = new Sprite();
		parent.addChild(rectangle(0xFF0000, 5, 0, 10, 20));
		var child = rectangle(0x0000FF, 10, 5, 20, 10);
		child.blendShader = TestShaders.make("mix");
		parent.addChild(child);

		for (cached in [false, true])
		{
			parent.cacheAsBitmap = cached;
			var bitmapData = drawFront(parent);
			TestDrawing.equalPixels("ffff0000 ff800080 ff800080", bitmapData, 9, 7);
			TestDrawing.equalPixels("ff800080 ff006480", bitmapData, 14, 7);
			TestDrawing.equalPixels("ff3232b2 ff646464", bitmapData, 29, 7);
		}
	}

	public function test_nested()
	{
		if (TestDrawing.skip()) return;

		// In a group that is blended by itself, the child's shader only sees the group. Where that is empty the child is
		// drawn as it is.
		var parent = new Sprite();
		parent.addChild(rectangle(0xFF0000, 5, 0, 10, 20));
		var child = rectangle(0x0000FF, 10, 5, 20, 10);
		child.blendShader = constant(1, 1, 0, 1);
		parent.addChild(child);
		parent.blendShader = TestShaders.make("front");

		var bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ffff0000 ffffff00", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffffff00 ff0000ff", bitmapData, 14, 7);
		TestDrawing.equalPixels("ff0000ff ff646464", bitmapData, 29, 7);
	}

	public function test_filteredParent()
	{
		if (TestDrawing.skip()) return;

		// In the bitmap of a parent with filters the shader runs everywhere, as in any bitmap
		var parent = new Sprite();
		parent.addChild(rectangle(0xFF0000, 5, 0, 10, 20));
		var child = rectangle(0x0000FF, 10, 5, 20, 10);
		child.blendShader = constant(1, 1, 0, 1);
		parent.addChild(child);
		parent.filters = [new DropShadowFilter(0, 0, 0, 0, 0, 0)];

		var bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ffff0000 ffffff00", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffffff00 ffffff00", bitmapData, 14, 7);
		TestDrawing.equalPixels("ffffff00 ff646464", bitmapData, 29, 7);
	}

	public function test_clipping()
	{
		if (TestDrawing.skip()) return;

		// scrollRect
		var front = rectangle(0x0000FF, 0, 0, 20, 10);
		front.x = 10;
		front.y = 5;
		front.scrollRect = new Rectangle(4, 2, 8, 5);
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 17, 7);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 12, 4, true);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 12, 9, true);

		// a mask, of the object and of its parent
		for (ofParent in [false, true])
		{
			var parent = new Sprite();
			var object = rectangle(0x0000FF, 10, 5, 20, 10);
			object.blendShader = constant(1, 0, 0, 1);
			parent.addChild(object);
			var mask = rectangle(0, 14, 0, 10, 8);
			parent.addChild(mask);
			var masked:DisplayObject = ofParent ? parent : object;
			masked.mask = mask;
			bitmapData = drawFront(parent);
			TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 13, 7);
			TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 23, 7);
			TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 15, 7, true);
		}

		// a parent's scrollRect
		var parent = new Sprite();
		var child = rectangle(0x0000FF, 10, 5, 20, 10);
		child.blendShader = constant(1, 0, 0, 1);
		parent.addChild(child);
		parent.scrollRect = new Rectangle(0, 0, 15, 10);
		bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 14, 7);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 12, 9, true);
	}

	public function test_opaqueBackground()
	{
		if (TestDrawing.skip()) return;

		// is a part of the object
		var front = new Shape();
		front.graphics.beginFill(0x0000FF);
		front.graphics.drawRect(0, 0, 4, 4);
		front.graphics.drawRect(16, 6, 4, 4);
		front.x = 10;
		front.y = 5;
		front.opaqueBackground = 0xFF0000;
		front.blendShader = TestShaders.make("front");
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff ff0000ff ff0000ff ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ffff0000", bitmapData, 28, 7);
		TestDrawing.equalPixels("ff646464", bitmapData, 32, 7);

		front.opaqueBackground = 0x204060;
		TestDrawing.equalPixels("ff0000ff ff204060 ff204060", drawFront(front), 13, 7);
		front.z = 0;
		TestDrawing.equalPixels("ff204060 ff204060", drawFront(front), 18, 8);
		// lies in the plane of an object in 3D
		var root = new Sprite();
		root.transform.perspectiveProjection = new PerspectiveProjection();
		root.transform.perspectiveProjection.focalLength = 500;
		root.transform.perspectiveProjection.projectionCenter = new Point(10, 10);
		root.addChild(front);
		front.rotationY = 60;
		bitmapData = TestDrawing.draw(root, 40, 20);
		// away from the edges, which AIR moves by a pixel or two
		TestDrawing.equalPixels("ff204060 ff204060 ff204060 ff204060 ff204060 ff204060", bitmapData, 13, 6);
		TestDrawing.equalPixels("ff204060 ff204060 ff204060 ff204060 ff204060", bitmapData, 11, 12);
		// smoothed in 3D, and only two pixels wide there: a Mac is 3 off
		TestDrawing.equalPixels("ff0000ff", bitmapData, 19, 12, false, 4);
		TestDrawing.equalPixels("0 0 0 0 0", bitmapData, 24, 12);
	}

	public function test_edges()
	{
		if (TestDrawing.skip()) return;

		// Outside, at the edge and inside: the shader gets the full color at the edge too, and its result replaces a
		// part of the pixel
		var front = new Shape();
		front.graphics.beginFill(0x0000FF, 0.5);
		front.graphics.moveTo(0.25, 0);
		front.graphics.lineTo(20, 0);
		front.graphics.lineTo(20, 10);
		front.graphics.lineTo(0.25, 10);
		front.x = 10;
		front.y = 5;

		front.blendShader = constant(1, 0, 0, 1);
		TestDrawing.equalPixels("ff00c800 ffbf3200 ffff0000 ffff0000", drawFront(front), 9, 7);
		front.blendShader = TestShaders.make("front");
		TestDrawing.equalPixels("ff00c800 9f005098 7f0000ff 7f0000ff", drawFront(front), 9, 7);
		front.blendShader = TestShaders.make("back");
		TestDrawing.equalPixels("ff00c800 ff00c800 ff00c800 ff00c800", drawFront(front), 9, 7);
	}

	public function test_stage()
	{
		if (TestDrawing.skip()) return;

		// The same on the stage, where the rows are kept from the bottom up
		var root = new Sprite();
		root.addChild(rectangle(0x00C800, 0, 0, 20, 10));
		root.addChild(rectangle(0x646464, 0, 10, 20, 10));
		var front = rectangle(0xFF0000, 4, 5, 5, 10);
		front.addChild(rectangle(0x0000FF, 4, 5, 5, 5));
		root.addChild(front);

		front.blendShader = TestShaders.make("mix");
		var bitmapData = TestDrawing.drawOnStage(root, 40, 20);
		TestDrawing.equalPixels("ff00c800 ff006480 ff006480", bitmapData, 3, 6);
		TestDrawing.equalPixels("ff00c800 ff006480 ff006480 ff006480 ff006480 ff006480 ffb23232 ffb23232", bitmapData, 5, 4, true);
		TestDrawing.equalPixels("ffb23232 ff646464", bitmapData, 5, 14, true);

		root.y = 7;
		front.mask = rectangle(0, 5, 0, 10, 20);
		front.mask.y = 7;
		front.blendShader = TestShaders.make("back");
		bitmapData = TestDrawing.drawOnStage(root, 40, 30);
		TestDrawing.equalPixels("ff00c800 ff00c800 ff646464 ff646464", bitmapData, 5, 15, true);
		front.blendShader = TestShaders.make("front");
		bitmapData = TestDrawing.drawOnStage(root, 40, 30);
		TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff", bitmapData, 4, 13);
		TestDrawing.equalPixels("ff00c800 ff0000ff", bitmapData, 5, 11, true);
		TestDrawing.equalPixels("ff0000ff ffff0000", bitmapData, 5, 16, true);
	}

	public function test_outside()
	{
		if (TestDrawing.skip()) return;

		// An object that reaches past the edges, and one that is larger than all
		var front = rectangle(0x0000FF, 0, 0, 20, 10);
		front.x = -8;
		front.y = -4;
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ffff0000 ffff0000", bitmapData, 0, 0);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 11, 3);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 2, 5, true);

		front.x = 30;
		front.y = 14;
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff646464 ffff0000", bitmapData, 29, 14);
		TestDrawing.equalPixels("ff646464 ffff0000", bitmapData, 35, 13, true);
		TestDrawing.equalPixels("ffff0000 ffff0000", bitmapData, 38, 19);

		front.x = 50;
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff646464 ff646464", bitmapData, 38, 19);

		front = rectangle(0x0000FF, 0, 0, 200, 100);
		front.x = -50;
		front.y = -50;
		front.blendShader = TestShaders.make("mix");
		bitmapData = drawFront(front);

		for (y in [0, 19])
		{
			TestDrawing.equalPixels("ff006480 ff006480", bitmapData, 0, y);
			TestDrawing.equalPixels("ff006480 ff3232b2", bitmapData, 19, y);
			TestDrawing.equalPixels("ff3232b2 ff3232b2", bitmapData, 38, y);
		}
	}

	public function test_transform()
	{
		if (TestDrawing.skip()) return;

		var front = rectangle(0x0000FF, 0, 0, 5, 5);
		front.x = 10;
		front.y = 5;
		front.scaleX = 3;
		front.scaleY = 2;
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 24, 7);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 12, 4, true);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 12, 14, true);

		// inside and outside, as how much of the pixels at the edge is covered is not the same everywhere
		front = rectangle(0x0000FF, -5, -5, 10, 10);
		front.x = 20;
		front.y = 10;
		front.rotation = 45;
		front.blendShader = constant(1, 0, 0, 1);
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800", bitmapData, 16, 5);
		TestDrawing.equalPixels("ffff0000 ffff0000 ffff0000 ffff0000", bitmapData, 18, 5);
		TestDrawing.equalPixels("ff646464", bitmapData, 23, 5);
		TestDrawing.equalPixels("ff00c800", bitmapData, 12, 10);
		TestDrawing.equalPixels("ffff0000 ffff0000", bitmapData, 14, 10);
		TestDrawing.equalPixels("ff646464", bitmapData, 27, 10);

		front = rectangle(0x0000FF, 0, 0, 30, 10);
		front.graphics.beginFill(0xFFFF00, 0.5);
		front.graphics.drawRect(4, 2, 2, 2);
		front.x = 2;
		front.y = 2;
		front.scale9Grid = new Rectangle(10, 2, 10, 6);
		front.width = 36;
		front.blendShader = constant(1, 0, 0, 1);
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 1, 4);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 37, 4);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 7, 11, true);
	}

	public function test_scrolled()
	{
		if (TestDrawing.skip()) return;

		var parent = new Sprite();
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.addChild(rectangle(0x00FF00, 12, 7, 4, 4));
		front.blendShader = TestShaders.make("front");
		parent.addChild(front);
		parent.scrollRect = new Rectangle(2, 1, 15, 8);

		var bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff ff00ff00", bitmapData, 7, 6);
		TestDrawing.equalPixels("ff00ff00 ff0000ff ff00c800", bitmapData, 13, 6);
		TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff ff00ff00 ff00ff00 ff00c800", bitmapData, 11, 3, true);
	}

	public function test_childrenCovered()
	{
		if (TestDrawing.skip()) return;

		// What a child covers where its mask or its own state hides it does not count
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		var child = rectangle(0x00FF00, 12, 0, 8, 20);
		var mask = rectangle(0, 14, 6, 3, 4);
		child.mask = mask;
		front.addChild(child);
		front.addChild(mask);
		var invisible = rectangle(0x00FF00, 0, 0, 40, 20);
		invisible.visible = false;
		front.addChild(invisible);
		var transparent = rectangle(0x00FF00, 0, 0, 40, 20);
		transparent.alpha = 0;
		front.addChild(transparent);
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ff00c800 ff00c800", bitmapData, 14, 2);
		TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 14, 14, true);

		// a cached child beside one that is not
		front = new Sprite();
		child = rectangle(0x0000FF, 0, 0, 10, 10);
		child.x = 5;
		child.y = 5;
		child.cacheAsBitmap = true;
		front.addChild(child);
		child = rectangle(0x0000FF, 0, 0, 5, 5);
		child.x = 25;
		child.y = 5;
		front.addChild(child);
		front.blendShader = constant(1, 0, 0, 1);
		bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 4, 7);
		TestDrawing.equalPixels("ffff0000", bitmapData, 14, 7);
		TestDrawing.equalPixels("ff00c800", bitmapData, 16, 7);
		TestDrawing.equalPixels("ff646464 ffff0000", bitmapData, 24, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);

		// a button is its current state
		var button = new SimpleButton(rectangle(0x0000FF, 10, 5, 20, 10), rectangle(0, 0, 0, 5, 5), rectangle(0, 0, 0, 5, 5), rectangle(0, 0, 0, 5, 5));
		button.blendShader = constant(1, 0, 0, 1);
		bitmapData = drawFront(button);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 7);
		TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);
		TestDrawing.equalPixels("ff00c800", bitmapData, 2, 2);

		// and one that has none covers nothing
		front = new Sprite();
		front.addChild(rectangle(0x0000FF, 6, 5, 6, 10));
		button = new SimpleButton(rectangle(0x0000FF, 0, 0, 40, 20));
		button.upState = null;
		front.addChild(button);
		front.blendShader = constant(1, 0, 0, 1);
		TestDrawing.equalPixels("ffff0000 ff00c800", drawFront(front), 11, 7);
	}

	public function test_fills()
	{
		if (TestDrawing.skip()) return;

		// Each kind of fill covers its shape, also where it is transparent itself
		var tile = new BitmapData(4, 4, true, 0);
		tile.setPixel32(0, 0, 0xFF0000FF);
		var fillShader = TestShaders.make("constant");
		fillShader.data.color.value = [0.0, 0, 0, 0];
		var matrix = new Matrix();
		matrix.createGradientBox(20, 10, 0, 10, 5);
		var fills:Array<Shape->Void> = [
			function(shape) shape.graphics.beginGradientFill(LINEAR, [0x0000FF, 0x0000FF], [0, 1], [0, 255], matrix),
			function(shape) shape.graphics.beginBitmapFill(tile),
			function(shape) shape.graphics.beginShaderFill(fillShader)
		];

		for (fill in fills)
		{
			var front = new Shape();
			fill(front);
			front.graphics.drawRect(10, 5, 20, 10);
			front.blendShader = constant(1, 0, 0, 1);
			var bitmapData = drawFront(front);
			TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000 ffff0000 ffff0000", bitmapData, 9, 7);
			TestDrawing.equalPixels("ffff0000 ff646464", bitmapData, 29, 7);
			TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 12, 4, true);
			TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 12, 14, true);
		}

		// The edges are those that the fill itself has
		for (kind in 0...4)
		{
			var fronts = [
				for (color in [0xFF0000, 0x0000FF])
				{
					var front = new Shape();
					if (kind < 2) front.graphics.beginGradientFill(LINEAR, [color, color], [1, 1], [0, 255], matrix);
					else front.graphics.beginFill(color);
					if (kind % 2 == 0) front.graphics.drawCircle(10, 10, 7);
					else front.graphics.drawRect(4, 5, 9.7, 8.7);
					front;
				}
			];
			fronts[1].blendShader = constant(1, 0, 0, 1);
			var expected = drawFront(fronts[0]);
			var actual = drawFront(fronts[1]);

			for (y in 0...20)
			{
				TestDrawing.equalPixels([for (x in 0...20) StringTools.hex(expected.getPixel32(x, y), 8)].join(" "), actual, 0, y, false, 3);
			}
		}

		var front = new Shape();
		front.graphics.beginBitmapFill(tile);
		front.graphics.drawTriangles(new Vector([10.0, 5, 30, 5, 30, 15, 10, 15]), new Vector([0, 1, 2, 0, 2, 3]),
			new Vector([0.0, 0, 1, 0, 1, 1, 0, 1]));
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800", bitmapData, 8, 7);
		TestDrawing.equalPixels("ffff0000 ffff0000 ffff0000 ffff0000", bitmapData, 11, 7);
		TestDrawing.equalPixels("ff646464", bitmapData, 31, 7);
	}

	public function test_lines()
	{
		if (TestDrawing.skip()) return;

		// Lines cover the same whatever draws them
		var shader = TestShaders.make("constant");
		shader.data.color.value = [0.0, 0, 0.5, 0.5];

		for (kind in 0...3)
		{
			var front = new Shape();
			front.graphics.lineStyle(4, 0x0000FF, kind == 0 ? 0.5 : 0, false, NORMAL, NONE);

			switch (kind)
			{
				case 1: front.graphics.lineShaderStyle(shader);
				case 2: front.graphics.lineGradientStyle(LINEAR, [0x0000FF, 0x0000FF], [0.5, 0.5], [0, 255]);
				default:
			}

			front.graphics.moveTo(10, 7);
			front.graphics.lineTo(30, 7);
			front.blendShader = constant(1, 0, 0, 1);
			var bitmapData = drawFront(front);
			TestDrawing.equalPixels("ff00c800 ffff0000 ffff0000", bitmapData, 9, 7);
			TestDrawing.equalPixels("ffff0000 ffff0000 ff646464", bitmapData, 28, 7);
			TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 12, 4, true);
			TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 12, 8, true);
		}
	}

	public function test_transparentFills()
	{
		if (TestDrawing.skip()) return;

		// A fill or line without any alpha covers its part if there is another one that has some
		for (shown in [0.0, 0.0039, 0.004, 1])
		{
			var expected = shown < 0.0039215 ? "ff00c800" : "ffff0000";

			var front = new Shape();
			front.graphics.beginFill(0x0000FF, 0);
			front.graphics.drawRect(2, 5, 4, 5);
			front.graphics.beginFill(0x0000FF, shown);
			front.graphics.drawRect(8, 5, 4, 5);
			front.blendShader = constant(1, 0, 0, 1);
			var bitmapData = drawFront(front);
			TestDrawing.equalPixels(expected, bitmapData, 3, 7);
			TestDrawing.equalPixels("ff00c800", bitmapData, 7, 7);
			TestDrawing.equalPixels(expected, bitmapData, 9, 7);

			front.graphics.clear();
			front.graphics.lineStyle(4, 0x0000FF, 0, false, NORMAL, NONE);
			front.graphics.moveTo(2, 4);
			front.graphics.lineTo(6, 4);
			front.graphics.lineStyle(4, 0x0000FF, shown, false, NORMAL, NONE);
			front.graphics.moveTo(8, 4);
			front.graphics.lineTo(12, 4);
			bitmapData = drawFront(front);
			TestDrawing.equalPixels(expected, bitmapData, 3, 4);
			TestDrawing.equalPixels("ff00c800", bitmapData, 7, 4);
			TestDrawing.equalPixels(expected, bitmapData, 9, 4);
		}

		// A bitmap, a gradient or a shader takes the place of the line's color and alpha
		var lines:Array<Shape->Void> = [
			function(shape) shape.graphics.lineBitmapStyle(new BitmapData(4, 4, true, 0xFF0000FF)),
			function(shape) shape.graphics.lineGradientStyle(LINEAR, [0x0000FF, 0x0000FF], [1, 1], [0, 255]),
			function(shape) shape.graphics.lineShaderStyle(TestShaders.make("coord"))
		];

		for (line in lines)
		{
			var front = new Shape();
			front.graphics.lineStyle(4, 0x0000FF, 0, false, NORMAL, NONE);
			line(front);
			front.graphics.moveTo(2, 4);
			front.graphics.lineTo(6, 4);
			front.blendShader = constant(1, 0, 0, 1);
			TestDrawing.equalPixels("ffff0000 ffff0000 ff00c800", drawFront(front), 4, 4);
		}

		// but not if that is in another object
		var front = rectangle(0x0000FF, 2, 5, 4, 5);
		var child = new Shape();
		child.graphics.beginFill(0x0000FF, 0);
		child.graphics.drawRect(8, 5, 4, 5);
		front.addChild(child);
		front.blendShader = constant(1, 0, 0, 1);
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 5, 7);
		TestDrawing.equalPixels("ff00c800", bitmapData, 9, 7);
	}

	public function test_two()
	{
		if (TestDrawing.skip()) return;

		// The second one sees what the first one left
		var parent = new Sprite();
		var first = rectangle(0x0000FF, 10, 5, 20, 10);
		first.blendShader = constant(1, 0, 0, 1);
		parent.addChild(first);
		var second = rectangle(0x0000FF, 25, 0, 10, 20);
		second.blendShader = TestShaders.make("mix");
		parent.addChild(second);
		parent.addChild(rectangle(0x0000FF, 0, 0, 3, 3));
		var bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff646464 ff3232b2 ff3232b2", bitmapData, 24, 2);
		TestDrawing.equalPixels("ffff0000 ff800080 ff800080 ff800080 ff800080 ff800080 ff3232b2", bitmapData, 24, 7);
		TestDrawing.equalPixels("ff3232b2 ff646464", bitmapData, 34, 7);
		// and what comes after is drawn as ever
		TestDrawing.equalPixels("ff0000ff ff00c800", bitmapData, 2, 1);
	}

	public function test_halfParent()
	{
		if (TestDrawing.skip()) return;

		var parent = new Sprite();
		parent.x = 10;
		parent.y = 5;
		parent.alpha = 0.5;
		parent.addChild(rectangle(0xFFFF00, 0, 0, 10, 10));
		var child = rectangle(0x0000FF, 5, 0, 15, 10);
		child.blendShader = constant(1, 0, 0, 1);
		parent.addChild(child);
		var bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff00c800 ff7fe300 ff7fe300", bitmapData, 9, 7);
		TestDrawing.equalPixels("ff7fe300 ffff0000 ffff0000", bitmapData, 14, 7);

		child.blendShader = TestShaders.make("front");
		bitmapData = drawFront(parent, true);
		TestDrawing.equalPixels("ff7fe300 7f0000ff 7f0000ff", bitmapData, 14, 7);
	}

	public function test_filters()
	{
		if (TestDrawing.skip()) return;

		// The filters are a part of the object, and what they add is covered too
		var front = rectangle(0x0000FF, 10, 5, 10, 8);
		front.filters = [new DropShadowFilter(8, 0, 0xFF00FF, 1, 2, 2)];
		front.blendShader = TestShaders.make("front");
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800", bitmapData, 5, 9);
		TestDrawing.equalPixels("ff0000ff", bitmapData, 10, 9);
		TestDrawing.equalPixels("ff0000ff ffff00ff ffff00ff ffff00ff ffff00ff", bitmapData, 19, 9);
		TestDrawing.equalPixels("ff646464", bitmapData, 32, 9);

		// and a parent's shadow follows from the shader's result
		var parent = new Sprite();
		front = rectangle(0x0000FF, 10, 2, 10, 8);
		front.blendShader = constant(1, 0, 0, 1);
		parent.addChild(front);
		parent.filters = [new DropShadowFilter(8, 90, 0xFF00FF, 1, 2, 2)];
		bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 9, 6);
		TestDrawing.equalPixels("ffff0000", bitmapData, 14, 9);
		// which is not above the object
		TestDrawing.equalPixels("ff00c800 ff00c800", bitmapData, 14, 0, true);
		TestDrawing.equalPixels("ffff00ff ffff00ff ffff00ff ffff00ff", bitmapData, 14, 12, true);
	}

	public function test_draw_source()
	{
		if (TestDrawing.skip()) return;

		// draw() draws the object that it is given without its own shader
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.blendShader = constant(1, 0, 0, 1);
		TestDrawing.equalPixels("0 ff0000ff ff0000ff", TestDrawing.draw(front, 40, 20), 9, 7);
	}

	public function test_3D()
	{
		if (TestDrawing.skip()) return;

		// Away from the edges, which AIR moves by a pixel or two
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.z = 0;
		front.blendShader = TestShaders.make("mix");
		var bitmapData = drawFront(front);
		TestDrawing.equalPixels("ff00c800", bitmapData, 5, 10);
		TestDrawing.equalPixels("ff006480 ff006480 ff3232b2 ff3232b2", bitmapData, 18, 10);
		TestDrawing.equalPixels("ff646464", bitmapData, 34, 10);

		var parent = new Sprite();
		parent.addChild(front);
		front.blendMode = BlendMode.NORMAL;
		parent.blendShader = constant(1, 0, 0, 1);
		bitmapData = drawFront(parent);
		TestDrawing.equalPixels("ff00c800", bitmapData, 5, 10);
		TestDrawing.equalPixels("ffff0000 ffff0000 ffff0000 ffff0000", bitmapData, 18, 10);
		TestDrawing.equalPixels("ff646464", bitmapData, 34, 10);

		// An object in 3D covers all of its bounds, and not only its fills
		for (cached in [false, true])
		{
			front = rectangle(0x0000FF, 6, 5, 6, 10);
			front.graphics.drawRect(24, 5, 6, 10);
			front.cacheAsBitmap = cached;
			front.blendShader = constant(1, 0, 0, 1);
			TestDrawing.equalPixels(cached ? "ffff0000" : "ff00c800", drawFront(front), 18, 10);
			front.z = 0;

			for (filtered in [false, true])
			{
				bitmapData = drawFront(front);
				TestDrawing.equalPixels("ff00c800", bitmapData, 1, 10);
				TestDrawing.equalPixels("ffff0000", bitmapData, 8, 10);
				TestDrawing.equalPixels("ffff0000 ffff0000 ffff0000 ffff0000", bitmapData, 16, 10);
				TestDrawing.equalPixels("ffff0000", bitmapData, 27, 10);
				TestDrawing.equalPixels("ff646464", bitmapData, 35, 10);
				TestDrawing.equalPixels("ff00c800", bitmapData, 18, 1);
				front.filters = [new DropShadowFilter(0, 0, 0, 0, 0, 0)];
			}

			front.filters = [];
			front.blendMode = BlendMode.NORMAL;
			parent = new Sprite();
			parent.addChild(front);
			parent.blendShader = constant(1, 0, 0, 1);
			TestDrawing.equalPixels("ffff0000 ffff0000 ffff0000 ffff0000", drawFront(parent), 16, 10);
		}
	}

	#if !flash
	public function test_transparentStage()
	{
		var gl = TestDrawing.isSupported() ? @:privateAccess Lib.current.stage.context3D.gl : null;

		if (gl == null || gl.getParameter(gl.ALPHA_BITS) == 0 || !copiesClearedWindow())
		{
			Assert.pass();
			return;
		}

		// Where the window lets what is below it through, the shader gets that nothing is there, and may leave it so
		var stage = Lib.current.stage;
		var transparent = @:privateAccess stage.__transparent;
		@:privateAccess stage.__transparent = true;
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.blendShader = TestShaders.make("back");
		var back = TestDrawing.drawOnStage(front, 40, 20);
		front.blendShader = constant(0.25, 0, 0, 0.25);
		var quarter = TestDrawing.drawOnStage(front, 40, 20);
		@:privateAccess stage.__transparent = transparent;
		TestDrawing.equalPixels("0 0 0", back, 9, 7);
		// as the window has it, multiplied by its alpha
		TestDrawing.equalPixels("0 40400000 40400000", quarter, 9, 7);
	}

	/**
		Whether OpenGL itself copies a window as the last clear left it. The software renderer of macOS may give
		the picture from before, as long as nothing is drawn after the clear. This is the first thing that the test
		does, since it may be right again once the window was drawn on and read.
	**/
	@:access(openfl.display3D)
	private static function copiesClearedWindow():Bool
	{
		var stage = Lib.current.stage;
		var context = stage.context3D;
		var gl = context.gl;
		var texture = context.createRectangleTexture(8, 8, BGRA, false);
		context.setRenderToBackBuffer();
		context.clear(0, 0, 0, 0);
		context.__bindGLTexture2D(texture.__textureID);
		gl.copyTexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 0, Std.int(stage.window.height * stage.window.scale) - 8, 8, 8);
		context.__bindGLTexture2D(null);
		var image = openfl.display._internal.Context3DShaderRunner.readImage(context, texture, 8, 8, true);
		texture.dispose();
		return image.getPixel32(4, 4) == 0;
	}

	public function test_stageAlpha()
	{
		if (TestDrawing.skip()) return;

		// The stage is opaque, whatever alpha the shader gives
		var root = new Sprite();
		root.addChild(rectangle(0x00C800, 0, 0, 20, 20));
		var front = rectangle(0x0000FF, 10, 5, 5, 10);
		front.blendShader = constant(0.5, 0, 0, 0.5);
		root.addChild(front);
		// what comes after may write an alpha again
		root.addChild(rectangle(0xFF0000, 16, 5, 2, 10));
		TestDrawing.equalPixels("ff00c800 ff800000 ff800000 ff800000 ff800000 ff800000 ff00c800 ffff0000", TestDrawing.drawOnStage(root, 40, 20), 9, 7);
	}

	public function test_software()
	{
		// The software renderers draw it as with NORMAL
		var root = new Sprite();
		root.addChild(rectangle(0x00C800, 0, 0, 20, 20));
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.blendShader = constant(1, 0, 0, 1);
		root.addChild(front);
		var bitmapData = new BitmapData(40, 20, true, 0);
		bitmapData.draw(root);
		TestDrawing.equalPixels("ff00c800 ff0000ff ff0000ff", bitmapData, 9, 7);
		TestDrawing.equalPixels("ff0000ff 0", bitmapData, 29, 7);
	}

	public function test_tilemap()
	{
		if (TestDrawing.skip()) return;

		// AIR has none: it covers what its tiles do
		var bitmapData = new BitmapData(5, 5, false, 0x0000FF);
		var tilemap = new Tilemap(20, 10, new Tileset(bitmapData, [bitmapData.rect]));
		tilemap.addTile(new Tile(0, 0, 0));
		tilemap.addTile(new Tile(0, 10, 0));
		tilemap.x = 5;
		tilemap.y = 5;
		tilemap.alpha = 0.5;
		tilemap.blendShader = constant(1, 0, 0, 1);

		var parent = new Sprite();

		for (child in [(tilemap : DisplayObject), parent])
		{
			child.blendShader = constant(1, 0, 0, 1);
			var bitmapData = drawFront(child);
			TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 4, 7);
			TestDrawing.equalPixels("ffff0000 ff00c800", bitmapData, 9, 7);
			TestDrawing.equalPixels("ff00c800 ffff0000", bitmapData, 14, 7);
			child.blendShader = TestShaders.make("front");
			bitmapData = drawFront(child);
			TestDrawing.equalPixels("ff00c800 7f0000ff", bitmapData, 4, 7);
			tilemap.blendMode = NORMAL;
			parent.addChild(tilemap);
		}
	}

	public function test_cachedParent()
	{
		if (TestDrawing.skip()) return;

		// Only a child that is drawn with its shader takes the cache away
		var parent = new Sprite();
		parent.cacheAsBitmap = true;
		var child = rectangle(0x0000FF, 10, 5, 20, 10);
		var middle = new Sprite();
		middle.addChild(child);
		parent.addChild(middle);
		Assert.isTrue(isCached(parent));

		child.blendMode = SHADER;
		Assert.isTrue(isCached(parent));
		child.blendShader = constant(1, 0, 0, 1);
		Assert.isFalse(isCached(parent));
		child.blendMode = NORMAL;
		Assert.isTrue(isCached(parent));
	}

	private static function isCached(object:DisplayObject):Bool
	{
		object.cacheAsBitmap = false;
		drawFront(object);
		object.cacheAsBitmap = true;
		drawFront(object);
		return @:privateAccess object.__cacheBitmap != null;
	}

	public function test_area()
	{
		if (TestDrawing.skip()) return;

		// Only what the object may change is copied and drawn, a pixel around it included, in steps of 32
		Assert.equals("9,4 32x32", area(rectangle(0x0000FF, 10, 5, 20, 10)));
		Assert.equals("9,4 32x32", area(rectangle(0x0000FF, 10, 5, 30, 30)));
		Assert.equals("9,4 64x64", area(rectangle(0x0000FF, 10, 5, 30.5, 30.5)));
		Assert.equals("0,0 32x32", area(rectangle(0x0000FF, -10, -5, 40, 35)));
		Assert.equals("168,68 32x32", area(rectangle(0x0000FF, 190, 90, 5, 5)));
		Assert.equals("0,0 200x100", area(rectangle(0x0000FF, -10, -5, 500, 500)));

		var parent = new Sprite();
		parent.addChild(rectangle(0x0000FF, 0, 0, 200, 100));
		parent.scrollRect = new Rectangle(0, 0, 10, 40);
		parent.x = 50.5;
		parent.y = 20;
		Assert.equals("50,20 32x64", area(parent.getChildAt(0)));
		// which leaves nothing of what is outside
		parent.addChild(rectangle(0x0000FF, 20, 0, 10, 10));
		Assert.isNull(area(parent.getChildAt(1)));
		Assert.isNull(area(rectangle(0x0000FF, 300, 0, 10, 10)));
		Assert.equals("168,0 32x32", area(rectangle(0x0000FF, 200, 0, 10, 10)));
		Assert.isNull(area(rectangle(0x0000FF, 201, 0, 10, 10)));
		Assert.isNull(area(rectangle(0x0000FF, 0, 101, 10, 10)));

		// nor does an object that is not drawn take textures
		var hidden = rectangle(0x0000FF, 10, 5, 20, 10);
		hidden.alpha = 0;
		Assert.isNull(area(hidden));
		hidden.alpha = 1;
		hidden.visible = false;
		Assert.isNull(area(hidden));

		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.z = 0;
		Assert.equals("0,0 200x100", area(front));
		parent = new Sprite();
		parent.addChild(front);
		front.blendMode = NORMAL;
		Assert.equals("0,0 200x100", area(parent));
	}

	private static function area(object:DisplayObject):String
	{
		object.blendShader = constant(1, 0, 0, 1);
		var root = object;
		while (root.parent != null) root = root.parent;
		drawIn(root, 200, 100);
		var renderer = @:privateAccess object.__blendRenderer;
		return renderer == null ? null : @:privateAccess '${renderer.x},${renderer.y} ${renderer.width}x${renderer.height}';
	}

	private static function drawIn(object:DisplayObject, width:Int, height:Int):BitmapData
	{
		var parent = new Sprite();
		parent.addChild(object);
		var bitmapData = TestDrawing.draw(parent, width, height);
		parent.removeChild(object);
		return bitmapData;
	}

	public function test_numbers()
	{
		if (TestDrawing.skip()) return;

		// An input after the first two may hold numbers, which are read again each time
		var shader = TestShaders.make("three");
		var numbers = Vector.ofArray([1.0, 0, 0, 1]);
		shader.data.extra.input = numbers;
		shader.data.extra.width = 1;
		shader.data.extra.height = 1;
		var front = rectangle(0x0000FF, 10, 5, 20, 10);
		front.blendShader = shader;
		TestDrawing.equalPixels("ff00c800 ffff0000", drawFront(front), 9, 7);
		TestDrawing.equalPixels("ff00c800 ffff0000", drawFront(front), 9, 7);
		Assert.isTrue(@:privateAccess front.__blendShader.data.extra.input == numbers);
	}

	public function test_textures()
	{
		if (TestDrawing.skip()) return;

		var stage = Lib.current.stage;

		// The textures are made once, and again when the object covers more
		var front = rectangle(0x0000FF, 0, 0, 20, 10);
		front.blendShader = constant(1, 0, 0, 1);
		drawFront(front);
		var renderer = @:privateAccess front.__blendRenderer;
		var textures = @:privateAccess [for (bitmapData in [renderer.back, renderer.coverage, renderer.front, renderer.result]) bitmapData.__texture];
		Assert.notNull(renderer);
		front.x = 7.5;
		drawFront(front);
		Assert.equals(renderer, @:privateAccess front.__blendRenderer);

		// So is the shape that covers what the graphics do, until they change
		var coverage = @:privateAccess front.graphics.__coverage;
		drawFront(front);
		Assert.notNull(coverage);
		Assert.isTrue(coverage == @:privateAccess front.graphics.__coverage);
		front.graphics.drawRect(0, 0, 1, 1);
		drawFront(front);
		Assert.isTrue(coverage != @:privateAccess front.graphics.__coverage);
		front.width = 35;
		TestDrawing.equalPixels("ffff0000 ffff0000", drawFront(front), 38, 7);
		Assert.notEquals(renderer, @:privateAccess front.__blendRenderer);
		for (texture in textures) Assert.isNull(@:privateAccess texture.__textureID);

		// Nothing of a lost context is freed, as its ids may be those of new textures
		renderer = @:privateAccess front.__blendRenderer;
		var context = stage.context3D;
		@:privateAccess stage.context3D = null;
		@:privateAccess renderer.dispose();
		@:privateAccess stage.context3D = context;
		Assert.notNull(@:privateAccess renderer.back.__texture.__textureID);

		// also when it is higher
		front.height = 40;
		drawIn(front, 100, 100);
		Assert.notEquals(renderer, @:privateAccess front.__blendRenderer);

		// and freed once the object has left the stage
		var parent = new Sprite();
		parent.addChild(front);
		TestDrawing.drawOnStage(parent, 40, 20);
		renderer = @:privateAccess front.__blendRenderer;
		Assert.notNull(renderer);
		var window = @:privateAccess renderer.window;
		// The stage draws again, and nothing is made again
		var shaders = getShaders();
		stage.addChild(parent);
		TestDrawing.drawOnStage(new Sprite(), 40, 20);
		stage.removeChild(parent);
		Assert.isTrue(window == @:privateAccess renderer.window);
		Assert.isTrue(renderer == @:privateAccess front.__blendRenderer);
		var again = getShaders();
		for (i in 0...3) Assert.isTrue(shaders[i] != null && shaders[i] == again[i]);

		var plane:Shape = null;
		var front3D = rectangle(0x0000FF, 10, 5, 20, 10);
		front3D.z = 0;
		front3D.blendShader = constant(1, 0, 0, 1);
		for (i in 0...2)
		{
			drawFront(front3D);
			var shape = @:privateAccess openfl.display._internal.Context3DBlendShader.__planeShape;
			Assert.isTrue(i == 0 ? shape != null : shape == plane);
			plane = shape;
		}

		TestDrawing.drawOnStage(new Sprite(), 40, 20);
		Assert.isNull(@:privateAccess window.__textureID);
		Assert.isNull(@:privateAccess front.__blendRenderer);
		TestDrawing.equalPixels("ffff0000 ffff0000", drawFront(parent), 38, 7);
	}
	#end

	private static function draw(setup:Sprite->Void, transparent:Bool = false):BitmapData
	{
		var front = new Sprite();
		front.graphics.beginFill(0x0000FF);
		front.graphics.drawRect(0, 0, 20, 10);
		front.x = 10;
		front.y = 5;
		setup(front);
		return drawFront(front, transparent);
	}

	#if !flash
	@:access(openfl.display._internal.Context3DBlendShader)
	private static function getShaders():Array<Shader>
	{
		return [
			openfl.display._internal.Context3DBlendShader.__copyShader,
			openfl.display._internal.Context3DBlendShader.__frontShader,
			openfl.display._internal.Context3DBlendShader.__resultShader
		];
	}
	#end

	private static function drawFront(front:DisplayObject, transparent:Bool = false):BitmapData
	{
		var root = new Sprite();
		root.graphics.beginFill(0x00C800);
		root.graphics.drawRect(0, 0, 20, 20);

		if (!transparent)
		{
			root.graphics.beginFill(0x646464);
			root.graphics.drawRect(20, 0, 20, 20);
		}

		root.addChild(front);
		return TestDrawing.draw(root, 40, 20);
	}

	private static function rectangle(color:Int, x:Float, y:Float, width:Float, height:Float):Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(color);
		sprite.graphics.drawRect(x, y, width, height);
		return sprite;
	}

	private static function constant(r:Float, g:Float, b:Float, a:Float):Shader
	{
		var shader = TestShaders.make("constant2");
		shader.data.color.value = [r, g, b, a];
		return shader;
	}

	private static function throws(id:Int, type:String, method:Void->Void, message:String = null, ?pos:haxe.PosInfos):Void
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
		if (message != null) Assert.equals(message, error.message, null, pos);
	}
}

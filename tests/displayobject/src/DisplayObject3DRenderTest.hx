package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObjectContainer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.geom.Vector3D;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// Draws 3D display objects on the stage with the renderer, reads the window's pixels back, and compares
// where each object is drawn with where AIR 32 draws the same scene on a stage of the same size: the box
// of each color within 2 pixels and its extreme points along the diagonals within 3, as the edges of the
// two renderers differ in their anti-aliasing and the extreme points move along slanted edges. Then draws
// the stage with BitmapData.draw() (the software renderer, Cairo on native targets), as AIR's pictures are
// taken, and compares that the same way. AIR's pictures are 800 x 600, the size of the test window; on a
// stage of another size the tests pass without checking, and without a window that can be read only the
// drawn pictures are compared. With OPENFL_TEST_PICTURES set to a folder, the pictures are saved there.
class DisplayObject3DRenderTest extends Test
{
	#if (!flash && lime)
	public function test_basics()
	{
		// rotationY, rotationX with z, z alone, nested 3D containers, a 2D object in a 3D container, a 2D
		// container with its own projection, and a plane turned away from the viewer
		check("basics", buildBasics, [
			[0xFF0000, 100, 58, 148, 181, 100, 80, 147, 58, 147, 168, 100, 180],
			[0x00FF00, 312, 88, 401, 166, 312, 88, 400, 88, 400, 165, 317, 152],
			[0x0000FF, 487, 142, 559, 214, 487, 142, 558, 142, 558, 213, 487, 213],
			[0xFFFF00, 188, 329, 292, 412, 188, 329, 260, 331, 291, 411, 220, 404],
			[0xFF00FF, 476, 398, 597, 476, 513, 398, 596, 400, 557, 475, 476, 465],
			[0x00FFFF, 650, 420, 795, 492, 650, 420, 750, 420, 794, 491, 681, 490],
			[0x800080, 236, 147, 339, 273, 250, 147, 338, 156, 322, 272, 236, 255]
		]);
	}

	public function test_geomTransform()
	{
		// The five cases of the image test of Ruffle's geom_transform: identity, scale, rotation,
		// translation with z, and all of them
		check("geom_transform", buildGeomTransform, [
			[0xFF0000, 10, 10, 61, 61, 10, 10, 60, 10, 60, 60, 10, 60],
			[0x00FF00, 160, 10, 236, 161, 160, 10, 235, 10, 235, 160, 160, 160],
			[0x00FFFF, 285, 10, 354, 79, 310, 10, 353, 35, 329, 77, 285, 53],
			[0x0000FF, 99, 221, 144, 265, 99, 221, 143, 221, 143, 264, 99, 264],
			[0xFF00FF, 166, 220, 309, 380, 232, 220, 308, 264, 244, 377, 166, 336]
		]);
	}

	public function test_displayObjectZ()
	{
		// Bitmaps on the stage, drawn with the stage's projection, after the image test of Ruffle's
		// displayobject_z: z of 0, 350 and 150, one far away near the vanishing point, one near the eye,
		// and the near plane: focalLength / 20 in front of the eye, at z = -729.98 on an 800 wide stage,
		// so z = -725 is drawn, 17.7 times its size, and z = -735 is not. AIR blurs the corners of the
		// one drawn so large, so only its box is compared.
		check("displayobject_z", buildDisplayObjectZ, [
			[0xFF0000, 0, 0, 101, 101, 0, 0, 100, 0, 100, 100, 0, 100],
			[0x00FF00, 216, 79, 285, 148, 216, 79, 284, 79, 284, 147, 216, 147],
			[0x0000FF, 208, 376, 293, 460, 208, 376, 292, 376, 292, 459, 208, 459],
			[0xFFFF00, 253, 253, 267, 267, 253, 253, 266, 253, 266, 266, 253, 266],
			[0xFF00FF, 605, 339, 675, 410],
			[0x00FFFF],
			[0x800000, 529, 86, 694, 251, 529, 86, 693, 86, 693, 250, 529, 250]
		], true);
	}

	public function test_clippedBy2DContainer()
	{
		// A 2D container's scrollRect clips a 3D object inside it: the plane, 300 pixels wide, ends where
		// the container's 150 x 150 scrollRect does, at 250, as AIR 32 draws it
		check("clipped", buildClipped, [[0xFF0000, 137, 121, 250, 250, 137, 131, 249, 121, 249, 249, 137, 249]]);
	}

	public function test_cachedAndFiltered()
	{
		// A 3D shape cached as a bitmap draws as it does uncached; a 3D object is drawn whole, as if it had
		// no scrollRect; a drop shadow, blurred by 2, falls in the object's plane, 20 pixels along its x
		// axis, and is then projected with it; a glow with no blur shows nothing. OpenFL's blur spreads
		// about 4 pixels further than AIR's at that scale, in 2D too, so the far edge of the shadow is not
		// compared (-1).
		var expected = [
			[0xFF0000, 100, 58, 148, 181, 100, 80, 147, 58, 147, 168, 100, 180],
			[0x00FF00, 312, 88, 489, 234, 312, 88, 488, 88, 477, 233, 323, 233],
			[0xFF00FF, 520, 80, 595, 188, 520, 80, 593, 93, 594, 187, 520, 180],
			[0x0000FF, 595, 94, -1, 189, 595, 94, -1, -1, -1, -1, 595, 187],
			[0xFFFF00, 166, 328, 268, 404, 166, 328, 259, 328, 267, 403, 179, 403],
			[0x00FFFF]
		];
		// Drawn with BitmapData.draw(): the software drop shadow without blur is not AIR's in 2D either
		// (DisplayObject3DDrawTest), and a filtered bitmap the OpenGL renderer has cached is missing from a
		// later BitmapData.draw(), in 2D too
		check("cached", buildCached, expected, false, [for (item in expected) if (item[0] != 0x0000FF && item[0] != 0xFFFF00) item]);
	}

	public function test_projectionAlone()
	{
		// A projection that is assigned, changed or removed is drawn in the next frame, though nothing else
		// has changed: the stage's, and that of a container that is kept as a bitmap for its filter. Without
		// a window that can be read there is nothing to check.
		var stage = Lib.current.stage;

		if (stage == null || stage.window == null || stage.context3D == null || stage.stageWidth != 800 || stage.stageHeight != 600)
		{
			Assert.pass("No 800 x 600 stage that can be read");
			return;
		}

		var scene = background();
		var stageScene = sprite(stage, 0, 0);
		shape(stageScene, 0xFF0000, 300, 150).z = 200;
		var expected = [[0xFF0000, 290, 171, 370, 251, 290, 171, 369, 171, 369, 250, 290, 250]];
		compare("stage", render(stage), expected);

		stage.transform.perspectiveProjection = projection(100);
		compare("stage, assigned", renderNext(stage), [[0xFF0000, 282, 188, 345, 251, 282, 188, 344, 188, 344, 250, 282, 250]]);
		stage.transform.perspectiveProjection.fieldOfView = 30;
		compare("stage, changed", renderNext(stage), [[0xFF0000, 294, 162, 383, 251, 294, 162, 382, 162, 382, 250, 294, 250]]);
		stage.transform.perspectiveProjection = null;
		compare("stage, removed", renderNext(stage), expected);

		var container = sprite(stageScene, 20, 0);
		// Two white squares, so that the bitmap has room for the blue one wherever it is drawn. The container
		// itself has no graphics, as those draw the bitmap again in every frame.
		shape(container, 0xFFFFFF, 0, 0);
		shape(container, 0xFFFFFF, 500, 400);
		shape(container, 0x0000FF, 400, 350).z = 200;
		container.filters = [new ColorMatrixFilter()];
		expected = [[0x0000FF, 385, 330, 465, 409, 385, 330, 464, 330, 464, 408, 385, 408]];
		compare("container", renderNext(stage), expected);

		container.transform.perspectiveProjection = projection(100);
		compare("container, assigned", renderNext(stage), [[0x0000FF, 364, 313, 427, 376, 364, 313, 426, 313, 426, 375, 364, 375]]);
		container.transform.perspectiveProjection.fieldOfView = 30;
		compare("container, changed", renderNext(stage), [[0x0000FF, 403, 338, 491, 427, 403, 338, 490, 338, 490, 426, 403, 426]]);
		container.transform.perspectiveProjection = null;
		compare("container, removed", renderNext(stage), expected);

		Lib.current.removeChild(scene);
		stage.removeChild(stageScene);
	}

	// The scenes, also drawn by AIR from the same code in AS3

	public static function buildBasics(root:Sprite):Void
	{
		var s = shape(root, 0xFF0000, 100, 80);
		s.rotationY = 45;
		var b = bitmap(root, 0x00FF00, 100, 300, 60);
		b.rotationX = 40;
		b.z = 100;
		s = shape(root, 0x0000FF, 520, 80);
		s.z = 300;
		var outer = sprite(root, 150, 330);
		outer.rotationY = 30;
		var inner = sprite(outer, 0, 0);
		inner.rotationX = 30;
		inner.z = 50;
		s = shape(inner, 0xFFFF00, 0, 0);
		s = shape(outer, 0x800080, 130, -170);
		s.rotation = 10;
		var k = sprite(root, 420, 330);
		k.scaleX = 1.5;
		k.rotation = 10;
		k.transform.perspectiveProjection = new PerspectiveProjection();
		k.transform.perspectiveProjection.focalLength = 400;
		k.transform.perspectiveProjection.projectionCenter = new Point(200, 150);
		s = shape(k, 0xFF00FF, 30, 20);
		s.z = 120;
		s.rotationY = 35;
		s.rotationX = -15;
		s = shape(root, 0x00FFFF, 650, 420);
		s.rotationX = -60;
	}

	public static function buildCached(root:Sprite):Void
	{
		var s = shape(root, 0xFF0000, 100, 80);
		s.rotationY = 45;
		s.cacheAsBitmap = true;
		var big = new Shape();
		big.graphics.beginFill(0x00FF00);
		big.graphics.drawRect(0, 0, 200, 200);
		big.graphics.endFill();
		root.addChild(big);
		big.x = 300;
		big.y = 60;
		big.rotationX = 40;
		big.z = 100;
		big.scrollRect = new Rectangle(50, 50, 100, 100);
		s = shape(root, 0xFF00FF, 520, 80);
		s.rotationY = -30;
		s.filters = [new DropShadowFilter(20, 0, 0x0000FF, 1, 2, 2)];
		var b = bitmap(root, 0xFFFF00, 100, 150, 330);
		b.rotationX = 30;
		b.z = 50;
		b.filters = [new GlowFilter(0x00FFFF, 1, 0, 0, 10)];
	}

	public static function buildClipped(root:Sprite):Void
	{
		var container = sprite(root, 100, 100);
		container.scrollRect = new Rectangle(0, 0, 150, 150);
		var plane = new Shape();
		plane.graphics.beginFill(0xFF0000);
		plane.graphics.drawRect(0, 0, 300, 300);
		plane.graphics.endFill();
		container.addChild(plane);
		plane.x = 20;
		plane.y = 20;
		plane.z = 50;
		plane.rotationY = 20;
	}

	public static function buildGeomTransform(root:Sprite):Void
	{
		var m = new Matrix3D();
		var b1 = bitmap(sprite(root, 10, 10), 0xFF0000, 50, 0, 0);
		m.identity();
		b1.transform.matrix3D = m.clone();
		var b2 = bitmap(sprite(root, 160, 10), 0x00FF00, 50, 0, 0);
		m.identity();
		m.appendScale(1.5, 3, 1);
		b2.transform.matrix3D = m.clone();
		var b3 = bitmap(sprite(root, 310, 10), 0x00FFFF, 50, 0, 0);
		m.identity();
		m.appendRotation(30, Vector3D.Z_AXIS);
		b3.transform.matrix3D = m.clone();
		var b4 = bitmap(sprite(root, 10, 160), 0x0000FF, 50, 0, 0);
		m.identity();
		m.appendTranslation(50, 50, 100);
		b4.transform.matrix3D = m.clone();
		var b5 = bitmap(sprite(root, 160, 160), 0xFF00FF, 50, 0, 0);
		m.identity();
		m.appendScale(2, 3, 1);
		m.appendRotation(30, Vector3D.Z_AXIS);
		m.appendTranslation(50, 50, 100);
		b5.transform.matrix3D = m.clone();
	}

	public static function buildDisplayObjectZ(stage:DisplayObjectContainer):Void
	{
		var s = new Sprite();
		stage.addChild(s);
		bitmap(s, 0xFF0000, 100, 0, 0).z = 0;
		bitmap(s, 0x00FF00, 100, 200, 0).z = 350;
		bitmap(s, 0x0000FF, 100, 200, 400).z = 150;
		bitmap(s, 0xFFFF00, 1000, 400, 400).z = 49500;
		bitmap(s, 0xFF00FF, 4, 270, 255).z = -725;
		bitmap(s, 0x00FFFF, 4, 270, 255).z = -735;
		bitmap(s, 0x800000, 100, 420, 150).z = -300;
	}

	// Builds the scene on a white background over everything else, draws the stage with the renderer and
	// measures it; then draws the stage with BitmapData.draw(), as AIR's pictures are taken, which draws
	// with the software renderer (Cairo on native targets), and measures that too, against `drawn` when
	// the two differ
	private static function check(name:String, build:Dynamic->Void, expected:Array<Array<Int>>, onStage:Bool = false,
			drawn:Array<Array<Int>> = null):Void
	{
		var stage = Lib.current.stage;

		if (stage == null || stage.stageWidth != 800 || stage.stageHeight != 600)
		{
			Assert.pass("No 800 x 600 stage");
			return;
		}

		var scene = background();
		var stageScene = new Sprite();
		stage.addChild(stageScene);

		build(onStage ? stageScene : scene);

		if (stage.context3D != null && stage.window != null)
		{
			compare(name, render(stage), expected);
		}

		var bitmapData = new BitmapData(800, 600, false, 0xFFFFFF);
		bitmapData.draw(stage);
		compare(name + "-drawn", bitmapData.image, drawn != null ? drawn : expected);

		Lib.current.removeChild(scene);
		stage.removeChild(stageScene);
	}

	// A white picture over everything else
	private static function background():Sprite
	{
		var scene = sprite(Lib.current, 0, 0);
		scene.graphics.beginFill(0xFFFFFF);
		scene.graphics.drawRect(0, 0, 800, 600);
		scene.graphics.endFill();
		return scene;
	}

	private static function projection(fieldOfView:Float):PerspectiveProjection
	{
		var projection = new PerspectiveProjection();
		projection.fieldOfView = fieldOfView;
		return projection;
	}

	// Measures the picture and compares it with AIR's values (see measure()), a color whose item has its
	// color alone not drawn, a value of -1 not compared. With OPENFL_TEST_PICTURES set, saves the picture.
	public static function compare(name:String, image:lime.graphics.Image, expected:Array<Array<Int>>):Void
	{
		var colors = [for (item in expected) item[0]];
		var measured = measure(image, colors);

		#if sys
		var folder = Sys.getEnv("OPENFL_TEST_PICTURES");
		if (folder != null)
		{
			sys.io.File.saveBytes(folder + "/" + name + ".png", image.encode(PNG));
		}
		#end

		for (i in 0...expected.length)
		{
			var item = expected[i];
			var found = measured[i];
			var color = name + " " + StringTools.hex(item[0], 6);

			if (item.length == 1)
			{
				Assert.isNull(found, color + " is not drawn");
				continue;
			}

			Assert.notNull(found, color + " is drawn");
			if (found == null) continue;

			for (j in 1...item.length)
			{
				if (item[j] < 0) continue;
				var tolerance = j <= 4 ? 2 : 3;
				Assert.isTrue(Math.abs(found[j - 1] - item[j]) <= tolerance, color + " value " + j + ": " + found[j - 1] + " for AIR's " + item[j]);
			}
		}
	}

	@:access(openfl.display.Stage)
	public static function render(stage:Stage):lime.graphics.Image
	{
		stage.__forceRender = true;
		var image = renderNext(stage);
		stage.__forceRender = false;
		return image;
	}

	// The next frame, in which the stage draws only when it was told that something has changed
	@:access(openfl.display.Stage)
	private static function renderNext(stage:Stage):lime.graphics.Image
	{
		stage.__render(stage.window.context);
		return stage.window.readPixels();
	}

	// For each color, the box of the pixels near it (left, top, right, bottom, the right and bottom edges
	// outside) and its extreme pixels along the diagonals (top left, top right, bottom right, bottom left,
	// x then y), or null when no pixel is near it
	public static function measure(image:lime.graphics.Image, colors:Array<Int>):Array<Array<Int>>
	{
		var result:Array<Array<Int>> = [for (color in colors) null];

		for (y in 0...image.height)
		{
			for (x in 0...image.width)
			{
				var pixel = image.getPixel32(x, y, ARGB32);

				for (i in 0...colors.length)
				{
					var color = colors[i];

					if (Math.abs(((pixel >> 16) & 0xFF) - ((color >> 16) & 0xFF)) < 64
						&& Math.abs(((pixel >> 8) & 0xFF) - ((color >> 8) & 0xFF)) < 64
						&& Math.abs((pixel & 0xFF) - (color & 0xFF)) < 64)
					{
						var r = result[i];

						if (r == null)
						{
							r = result[i] = [x, y, x + 1, y + 1, x, y, x, y, x, y, x, y];
						}

						if (x < r[0]) r[0] = x;
						if (y < r[1]) r[1] = y;
						if (x + 1 > r[2]) r[2] = x + 1;
						if (y + 1 > r[3]) r[3] = y + 1;
						if (x + y < r[4] + r[5]) setPoint(r, 4, x, y);
						if (x - y > r[6] - r[7]) setPoint(r, 6, x, y);
						if (x + y > r[8] + r[9]) setPoint(r, 8, x, y);
						if (x - y < r[10] - r[11]) setPoint(r, 10, x, y);
						break;
					}
				}
			}
		}

		return result;
	}

	private static inline function setPoint(r:Array<Int>, i:Int, x:Int, y:Int):Void
	{
		r[i] = x;
		r[i + 1] = y;
	}
	#end

	private static function shape(parent:DisplayObjectContainer, color:Int, x:Float, y:Float):Shape
	{
		var s = new Shape();
		s.graphics.beginFill(color);
		s.graphics.drawRect(0, 0, 100, 100);
		s.graphics.endFill();
		parent.addChild(s);
		s.x = x;
		s.y = y;
		return s;
	}

	private static function bitmap(parent:DisplayObjectContainer, color:Int, size:Int, x:Float, y:Float):Bitmap
	{
		var b = new Bitmap(new BitmapData(size, size, false, color));
		parent.addChild(b);
		b.x = x;
		b.y = y;
		return b;
	}

	private static function sprite(parent:DisplayObjectContainer, x:Float, y:Float):Sprite
	{
		var s = new Sprite();
		parent.addChild(s);
		s.x = x;
		s.y = y;
		return s;
	}
}

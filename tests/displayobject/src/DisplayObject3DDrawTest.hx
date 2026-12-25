package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObjectContainer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// Draws 3D display objects with BitmapData.draw(), which draws with the software renderer (Cairo on native
// targets), and compares where each object is drawn with where AIR 32 draws the same scene, as
// DisplayObject3DRenderTest does for the stage: the box of each color within 2 pixels, its extreme points
// along the diagonals within 3, and some pixels' colors. Each scene is in a container with its own
// projection (focal length 500, center (250, 250)), which draws the same on a stage of any size, or with no
// stage; AIR's pictures are of a 500 x 500 stage. On an 800 x 600 stage drawn with OpenGL, the scene is also
// drawn on the stage by the renderer and compared the same way. With OPENFL_TEST_PICTURES set to a folder,
// the pictures are saved there.
class DisplayObject3DDrawTest extends Test
{
	#if (!flash && lime)
	public function test_planes()
	{
		// Bitmaps and shapes in 3D, a bitmap of four colors whose halves show that it is drawn in
		// perspective, nested 3D objects and a 2D container with a projection of its own
		check("planes", buildPlanes, [
			[0xFF0000, 20, 0, 55, 131, 46, 0, 54, 0, 54, 108, 20, 130],
			[0x0000FF, 170, 20, 250, 88, 170, 20, 249, 20, 249, 87, 179, 86],
			[0x00FFFF, 251, 20, 331, 88, 251, 20, 330, 20, 321, 86, 251, 87],
			[0xFF00FF, 180, 88, 250, 141, 180, 88, 249, 88, 249, 140, 187, 140],
			[0xFFFF00, 251, 88, 321, 141, 251, 88, 320, 88, 307, 140, 251, 140],
			[0x00FF00, 307, 72, 382, 152, 332, 72, 381, 86, 356, 151, 307, 143],
			[0x800080, 104, 301, 195, 392, 104, 318, 179, 301, 194, 385, 117, 391],
			[0x008080, 291, 307, 443, 446, 307, 307, 434, 353, 442, 445, 291, 390]
		]);
	}

	public function test_nearPlane()
	{
		// A plane that passes the near plane, focalLength / 20 in front of the eye, is drawn up to it:
		// there, 600 pixels long, it is drawn across the whole picture and ends at y = 365. A bitmap turned
		// almost edge on, its near side close to the eye.
		check("near", buildNear, [
			[0x800000, 0, 172, 500, 365, 0, 213, 499, 213, 499, 364, 0, 364],
			[0x0000FF, 0, 0, 4, 49, 0, 0, 3, 0, 3, 48, 0, 47],
			[0x00FFFF, 4, 0, 37, 69, 4, 0, 34, 17, 36, 68, 4, 49],
			[0xFF00FF, 0, 48, 4, 106, 0, 48, 2, 49, 3, 105, 0, 103],
			[0xFFFF00, 4, 51, 37, 120, 4, 51, 35, 69, 36, 119, 4, 105],
			[0x00FF00, 400, 400, 420, 420, 400, 400, 419, 400, 419, 419, 400, 419]
		], [[250, 360, 0x800000], [250, 370, 0xFFFFFF], [20, 250, 0x800000], [480, 250, 0x800000]]);
	}

	public function test_matrixWithoutInverse()
	{
		// Flash refuses these. One with no width or no height left is not drawn, and is again once it has
		// them; one with no depth is a flat square, as it is without the 3D matrix
		var flat = [for (color in [0xFF0000, 0x00FF00, 0x0000FF, 0xFFFF00]) shape(new Sprite(), color, 0, 0)];
		var scales = [[0.0, 1, 1], [1.0, 0, 1], [0.0, 0, 0], [1.0, 1, 0]];
		var none = [
			[0xFF0000],
			[0x00FF00],
			[0x0000FF],
			[0xFFFF00, 200, 200, 300, 300, 200, 200, 299, 200, 299, 299, 200, 299]
		];

		function build(root:Sprite):Void
		{
			for (i in 0...4)
			{
				var matrix = new Matrix3D();
				matrix.appendScale(scales[i][0], scales[i][1], scales[i][2]);
				matrix.appendTranslation(50 * (i + 1), 50 * (i + 1), 0);
				flat[i].transform.matrix3D = matrix;
				root.addChild(flat[i]);
			}
		}

		check("noInverse", build, none);

		scales = [for (i in 0...4) [0.4, 0.4, 0.4]];
		check("noInverse-back", build, [
			[0xFF0000, 50, 50, 90, 90, 50, 50, 89, 50, 89, 89, 50, 89],
			[0x00FF00, 100, 100, 140, 140, 100, 100, 139, 100, 139, 139, 100, 139],
			[0x0000FF, 150, 150, 190, 190, 150, 150, 189, 150, 189, 189, 150, 189],
			[0xFFFF00, 200, 200, 240, 240, 200, 200, 239, 200, 239, 239, 200, 239]
		]);

		scales = [[0.0, 1, 1], [1.0, 0, 1], [0.0, 0, 0], [1.0, 1, 0]];
		check("noInverse-again", build, none);
	}

	public function test_noPerspective()
	{
		// Flash refuses these. An angle or a focal length that has no meaning draws without perspective: the
		// square at its own size, whatever its z
		var values:Array<PerspectiveProjection->Void> = [
			function(projection) projection.fieldOfView = 0,
			function(projection) projection.fieldOfView = 180,
			function(projection) projection.fieldOfView = 200,
			function(projection) projection.fieldOfView = -10,
			function(projection) projection.fieldOfView = Math.NaN,
			function(projection) projection.fieldOfView = Math.POSITIVE_INFINITY,
			function(projection) projection.focalLength = 0,
			function(projection) projection.focalLength = -1,
			function(projection) projection.focalLength = Math.NaN,
			function(projection) projection.focalLength = Math.POSITIVE_INFINITY
		];

		for (i in 0...values.length)
		{
			check("noPerspective" + i, function(root)
			{
				var projection = new PerspectiveProjection();
				projection.projectionCenter = new Point(250, 250);
				values[i](projection);
				root.transform.perspectiveProjection = projection;
				shape(root, 0xFF0000, 50, 60).z = 300;
				var near = shape(root, 0x0000FF, 200, 210);
				near.z = -2000;
				var turned = shape(root, 0x00FF00, 350, 60);
				turned.rotationY = 60;
			}, [
				[0xFF0000, 50, 60, 150, 160, 50, 60, 149, 60, 149, 159, 50, 159],
				[0x0000FF, 200, 210, 300, 310, 200, 210, 299, 210, 299, 309, 200, 309],
				[0x00FF00, 350, 60, 400, 160, 350, 60, 399, 60, 399, 159, 350, 159]
			]);
		}
	}

	public function test_softwarePaths()
	{
		// A shape cached as a bitmap; a shape with a drop shadow (OpenFL's drop shadow without blur is
		// not AIR's in 2D either, so only the shape is compared); a bitmap with a color transform; a half
		// transparent shape; a text field's background; a sprite's opaqueBackground, which shows through
		// the hole of its content, in its plane; and a tilemap, drawn as AIR draws a bitmap of its tile
		check("software", buildSoftware, [
			[0xFF0000, 30, 0, 77, 131, 31, 29, 76, 0, 76, 110, 30, 130],
			[0xFF00FF, 280, 30, 357, 142, 280, 30, 356, 50, 356, 141, 280, 130],
			[0x00FF00, 60, 300, 151, 352, 60, 300, 140, 300, 150, 351, 78, 351],
			[0x00FFFF, 300, 300, 429, 337, 300, 300, 420, 300, 428, 336, 303, 336],
			[0xFF8000, 330, 400, 424, 481, 330, 400, 423, 415, 423, 480, 330, 460],
			[0x800000, 150, 380, 195, 490, 150, 380, 194, 398, 194, 489, 150, 460]
		], [
			[240, 240, 0x808080], [375, 435, 0x008000], [345, 410, 0xFF8000], [410, 470, 0xFF8000], [100, 325, 0x00FF00],
			// The background is in the plane, not over the box it is drawn in
			[419, 404, 0xFFFFFF], [334, 476, 0xFFFFFF]
		]);
	}

	public function test_scrollRectsIn3D()
	{
		// A 2D object inside a 3D one clips to its scrollRect in its plane: half of a shape, a window
		// scrolled into one, and a turned one
		check("scroll3d", buildScrollRects, [
			[0xFF0000, 60, 47, 89, 161, 60, 60, 88, 47, 88, 153, 60, 160],
			[0x00FF00, 302, 80, 362, 126, 306, 80, 361, 80, 353, 125, 302, 125],
			[0x0000FF, 31, 301, 134, 396, 60, 301, 133, 322, 108, 395, 31, 378],
			// A 3D object's own scrollRect does not clip it
			[0x800080, 300, 300, 403, 417, 300, 300, 402, 306, 402, 416, 300, 400]
		]);
	}

	public function test_cachedWith3DInside()
	{
		// A 3D object cached as a bitmap with a 3D object inside draws as it does uncached: the shape inside
		// in 3D, not flattened into the plane. A 2D container cached with one inside, and one whose child
		// comes close to the eye, the same. (AIR draws a filtered one the same way and filters it on the
		// screen, which OpenFL does not do; its blue shape is not compared.)
		check("cachechild", buildCachedChildren, [
			[0xFF0000, 40, 17, 160, 131, 40, 40, 113, 17, 159, 118, 90, 130],
			[0x00FF00, 280, 17, 398, 131, 280, 40, 379, 17, 397, 118, 306, 130],
			[0xFF00FF, 279, 279, 365, 390, 279, 279, 364, 282, 364, 389, 279, 372],
			[0x008080, 431, 477, 500, 500, 435, 477, 499, 477, 499, 499, 431, 499]
		]);
	}

	public function test_softwareEdges()
	{
		// A plane seen edge on (through the eye), and one wholly nearer than the near plane, draw nothing, and
		// what is drawn after them still is
		var scene = projected();
		var edgeOn = shape(scene, 0xFF0000, 250, 50);
		edgeOn.rotationY = 90;
		var behind = bitmap(scene, 0xFF0000, 100, 200, 200);
		behind.z = -480;
		var after = bitmap(scene, 0x0000FF, 20, 300, 300);
		after.rotationY = 10;
		var bitmapData = new BitmapData(400, 400, false, 0xFFFFFF);
		bitmapData.draw(scene);
		Assert.equals(0x0000FF, bitmapData.getPixel(310, 310));
		Assert.equals(0xFFFFFF, bitmapData.getPixel(251, 100));
		Assert.equals(0xFFFFFF, bitmapData.getPixel(220, 220));

		// The background of a 3D object in its color
		scene = projected();
		var framed = sprite(scene, 100, 100);
		framed.rotationY = 20;
		framed.opaqueBackground = 0x4080C0;
		framed.graphics.beginFill(0x000000);
		framed.graphics.drawRect(0, 0, 100, 100);
		framed.graphics.drawRect(20, 20, 60, 60);
		framed.graphics.endFill();
		bitmapData = new BitmapData(300, 300, false, 0xFFFFFF);
		bitmapData.draw(scene);
		Assert.equals(0x4080C0, bitmapData.getPixel(145, 150));

		// A filtered 3D container with a 3D object inside keeps its filter (AIR applies it on the screen)
		scene = projected();
		var glowing = sprite(scene, 50, 50);
		glowing.rotationY = 20;
		glowing.filters = [new GlowFilter(0x0000FF, 1, 6, 6, 4)];
		var inside = shape(glowing, 0xFF0000, 0, 0, 60, 60);
		inside.rotationX = 30;
		bitmapData = new BitmapData(200, 200, false, 0xFFFFFF);
		bitmapData.draw(scene);
		// Lime draws the glow without its strength before 8.4
		var red = #if (lime && lime < "8.4.0") 0xF0 #else 0x80 #end;
		var blue = 0;
		for (y in 0...200)
		{
			for (x in 0...200)
			{
				var pixel = bitmapData.getPixel(x, y);
				if ((pixel & 0xFF) > 0xC0 && (pixel >> 16) < red) blue++;
			}
		}
		Assert.isTrue(blue > 50, blue + " pixels of the glow");

		// A bitmap in 3D is smoothed only when BitmapData.draw() is asked to smooth and the bitmap is: its
		// colors meet with no color between them otherwise
		scene = new Sprite();
		var data = new BitmapData(4, 4, false, 0x000000);
		data.fillRect(new Rectangle(2, 0, 2, 4), 0xFFFFFF);
		var big = new Bitmap(data);
		big.smoothing = true;
		scene.addChild(big);
		big.scaleX = big.scaleY = 50;
		big.z = 0;
		bitmapData = new BitmapData(200, 200, false, 0x808080);
		bitmapData.draw(scene);
		var between = 0;
		for (x in 80...120)
		{
			var pixel = bitmapData.getPixel(x, 100) & 0xFF;
			if (pixel != 0 && pixel != 0xFF) between++;
		}
		Assert.equals(0, between);
		bitmapData.draw(scene, null, null, null, null, true);
		between = 0;
		for (x in 80...120)
		{
			var pixel = bitmapData.getPixel(x, 100) & 0xFF;
			if (pixel != 0 && pixel != 0xFF) between++;
		}
		Assert.isTrue(between > 4, between + " pixels between");
	}

	@:access(openfl.display.DisplayObject)
	public function test_2DUnchanged()
	{
		// A 2D object drawn with the software renderer next to 3D ones draws as before: a cached shape in 2D,
		// a half transparent one blended, and a tilemap without a cache bitmap
		var scene = new Sprite();
		var turned = shape(scene, 0x0000FF, 150, 150, 40, 40);
		turned.rotationY = 30;
		var cached = shape(scene, 0xFF0000, 10, 10, 40, 40);
		cached.rotation = 20;
		cached.cacheAsBitmap = true;
		var half = shape(scene, 0x000000, 10, 100, 40, 40);
		half.alpha = 0.5;
		var tileset = new Tileset(new BitmapData(30, 30, false, 0x00FF00));
		tileset.addRect(new Rectangle(0, 0, 30, 30));
		var tilemap = new Tilemap(30, 30, tileset);
		tilemap.addTile(new Tile(0));
		scene.addChild(tilemap);
		tilemap.x = 100;
		tilemap.y = 100;

		var bitmapData = new BitmapData(200, 200, false, 0xFFFFFF);
		bitmapData.draw(scene);

		Assert.equals(0xFF0000, bitmapData.getPixel(25, 35));
		Assert.equals(0xFFFFFF, bitmapData.getPixel(55, 15));
		Assert.isTrue(Math.abs((bitmapData.getPixel(30, 120) & 0xFF) - 0x80) <= 2);
		Assert.equals(0x00FF00, bitmapData.getPixel(115, 115));
		Assert.isNull(tilemap.__cacheBitmap);
		Assert.notNull(cached.__cacheBitmap);

		// A 2D container cached as a bitmap, with only 2D objects inside, is still cached
		scene = new Sprite();
		var group = sprite(scene, 10, 10);
		group.cacheAsBitmap = true;
		shape(group, 0xFF0000, 0, 0, 30, 30);
		shape(sprite(group, 40, 0), 0x00FF00, 0, 0, 30, 30);
		bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
		bitmapData.draw(scene);
		Assert.notNull(group.__cacheBitmap);
		Assert.equals(0x00FF00, bitmapData.getPixel(65, 25));

		// A 2D background
		scene = new Sprite();
		var backed = sprite(scene, 10, 10);
		backed.opaqueBackground = 0x4080C0;
		backed.graphics.beginFill(0x000000);
		backed.graphics.drawRect(0, 0, 50, 50);
		backed.graphics.drawRect(10, 10, 30, 30);
		backed.graphics.endFill();
		bitmapData = new BitmapData(100, 100, false, 0xFFFFFF);
		bitmapData.draw(scene);
		Assert.equals(0x4080C0, bitmapData.getPixel(35, 35));
	}

	// The scenes, also drawn by AIR from the same code in AS3

	public static function buildPlanes(root:Sprite):Void
	{
		var b = bitmap(root, 0xFF0000, 100, 20, 30);
		b.rotationY = 50;
		var q = quadrants(root, 160, 170, 20);
		q.rotationX = 55;
		var outer = sprite(root, 360, 60);
		outer.rotationY = -35;
		var s = shape(outer, 0x00FF00, 0, 0, 80, 80);
		s.rotationX = 30;
		s.z = 40;
		var k = sprite(root, 60, 300);
		k.scaleX = 1.2;
		k.rotation = -10;
		k.transform.perspectiveProjection = new PerspectiveProjection();
		k.transform.perspectiveProjection.focalLength = 300;
		k.transform.perspectiveProjection.projectionCenter = new Point(100, 50);
		s = shape(k, 0x800080, 20, 20, 90, 90);
		s.z = 60;
		s.rotationY = 30;
		s = shape(root, 0x008080, 300, 300, 120, 90);
		s.rotationX = -50;
		s.rotationZ = 20;
		s.z = -60;
	}

	public static function buildNear(root:Sprite):Void
	{
		var floor = shape(root, 0x800000, 200, 172, 100, 600);
		floor.rotationX = -80;
		var b = quadrants(root, 100, 20, 20);
		b.rotationY = -80;
		b.z = -100;
		shape(root, 0x00FF00, 400, 400, 20, 20);
	}

	public static function buildCachedChildren(root:Sprite):Void
	{
		var a = sprite(root, 40, 40);
		a.rotationY = 30;
		a.cacheAsBitmap = true;
		var s = shape(a, 0xFF0000, 0, 0);
		s.rotationX = 40;
		var b = sprite(root, 280, 40);
		b.rotationY = 30;
		s = shape(b, 0x00FF00, 0, 0);
		s.rotationX = 40;
		var c = sprite(root, 40, 280);
		c.rotationY = 30;
		c.filters = [new GlowFilter(0x000000, 0, 0, 0, 0)];
		s = shape(c, 0x0000FF, 0, 0);
		s.rotationX = 40;
		var d = sprite(root, 280, 280);
		d.cacheAsBitmap = true;
		s = shape(d, 0xFF00FF, 0, 0);
		s.rotationY = 40;
		s.z = 30;
		var e = sprite(root, 400, 400);
		e.rotationX = 20;
		e.cacheAsBitmap = true;
		s = shape(e, 0x008080, 0, 0, 60, 60);
		s.z = -100;
	}

	public static function buildScrollRects(root:Sprite):Void
	{
		var k = sprite(root, 60, 60);
		k.rotationY = 40;
		var s = shape(k, 0xFF0000, 0, 0);
		s.scrollRect = new Rectangle(0, 0, 50, 100);
		var j = sprite(root, 300, 60);
		j.rotationX = 50;
		j.z = 30;
		var t = sprite(j, 10, 10);
		t.scrollRect = new Rectangle(20, 20, 60, 60);
		shape(t, 0x00FF00, 0, 0);
		var m = sprite(root, 60, 300);
		m.rotationY = -30;
		var n = sprite(m, 0, 0);
		n.rotation = 20;
		n.scrollRect = new Rectangle(0, 0, 80, 80);
		shape(n, 0x0000FF, 0, 0);
		var w = shape(root, 0x800080, 300, 300);
		w.rotationY = 30;
		w.scrollRect = new Rectangle(0, 0, 40, 40);
	}

	public static function buildSoftware(root:Sprite):Void
	{
		var s = shape(root, 0xFF0000, 30, 30);
		s.rotationY = 45;
		s.cacheAsBitmap = true;
		s = shape(root, 0xFF00FF, 280, 30);
		s.rotationY = -30;
		s.filters = [new DropShadowFilter(20, 0, 0x0000FF, 1, 2, 2)];
		var b = bitmap(root, 0xFFFFFF, 80, 60, 300);
		b.rotationX = 40;
		b.transform.colorTransform = new ColorTransform(0, 1, 0, 1);
		s = shape(root, 0x000000, 200, 200, 80, 80);
		s.alpha = 0.5;
		s.rotationY = 20;
		s.z = 30;
		var text = new TextField();
		text.width = 120;
		text.height = 40;
		text.background = true;
		text.backgroundColor = 0x00FFFF;
		text.text = "3D";
		root.addChild(text);
		text.x = 300;
		text.y = 300;
		text.rotationX = -35;
		var o = sprite(root, 330, 400);
		o.opaqueBackground = 0x008000;
		o.rotationY = 30;
		o.graphics.beginFill(0xFF8000);
		o.graphics.drawRect(0, 0, 90, 60);
		o.graphics.drawRect(20, 15, 50, 30);
		o.graphics.endFill();
		// AIR has no Tilemap: its scene has a bitmap of the tile there
		var tileset = new Tileset(new BitmapData(80, 80, false, 0x800000));
		tileset.addRect(new Rectangle(0, 0, 80, 80));
		var tilemap = new Tilemap(80, 80, tileset);
		tilemap.addTile(new Tile(0));
		root.addChild(tilemap);
		tilemap.x = 150;
		tilemap.y = 380;
		tilemap.rotationY = 50;
	}

	// A container with the scenes' projection, which draws the same on a stage of any size
	private static function projected():Sprite
	{
		var scene = new Sprite();
		scene.transform.perspectiveProjection = new PerspectiveProjection();
		scene.transform.perspectiveProjection.focalLength = 500;
		scene.transform.perspectiveProjection.projectionCenter = new Point(250, 250);
		return scene;
	}

	// Builds the scene in a container with its own projection, draws it on white and measures it
	private static function check(name:String, build:Sprite->Void, expected:Array<Array<Int>>, points:Array<Array<Int>> = null):Void
	{
		var scene = projected();
		build(scene);

		var bitmapData = new BitmapData(500, 500, false, 0xFFFFFF);
		bitmapData.draw(scene);

		DisplayObject3DRenderTest.compare(name + "-drawn", bitmapData.image, expected);
		comparePoints(name + "-drawn", bitmapData.image, points);

		var stage = Lib.current.stage;

		if (stage != null && stage.context3D != null && stage.window != null && stage.stageWidth == 800 && stage.stageHeight == 600)
		{
			var background = new Sprite();
			background.graphics.beginFill(0xFFFFFF);
			background.graphics.drawRect(0, 0, 800, 600);
			background.graphics.endFill();
			background.addChild(scene);
			Lib.current.addChild(background);

			// The part of the stage AIR's picture shows
			var image = new lime.graphics.Image(null, 0, 0, 500, 500, 0xFFFFFFFF);
			image.copyPixels(DisplayObject3DRenderTest.render(stage), new lime.math.Rectangle(0, 0, 500, 500), new lime.math.Vector2());
			DisplayObject3DRenderTest.compare(name, image, expected);
			comparePoints(name, image, points);

			Lib.current.removeChild(background);
		}
	}

	// Each point's color, within 8 of AIR's in each channel
	private static function comparePoints(name:String, image:lime.graphics.Image, points:Array<Array<Int>>):Void
	{
		if (points == null) return;

		for (point in points)
		{
			var pixel = image.getPixel32(point[0], point[1], ARGB32) & 0xFFFFFF;
			var color = point[2];
			var near = true;

			for (shift in [16, 8, 0])
			{
				if (Math.abs(((pixel >> shift) & 0xFF) - ((color >> shift) & 0xFF)) > 8) near = false;
			}

			Assert.isTrue(near, name + " (" + point[0] + ", " + point[1] + ") is " + StringTools.hex(pixel, 6) + " for AIR's " + StringTools.hex(color, 6));
		}
	}
	#end

	private static function shape(parent:DisplayObjectContainer, color:Int, x:Float, y:Float, width:Float = 100, height:Float = 100):Shape
	{
		var s = new Shape();
		s.graphics.beginFill(color);
		s.graphics.drawRect(0, 0, width, height);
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

	// A bitmap of four colors, one in each quarter
	private static function quadrants(parent:DisplayObjectContainer, size:Int, x:Float, y:Float):Bitmap
	{
		var data = new BitmapData(size, size, false, 0x0000FF);
		var half = Std.int(size / 2);
		data.fillRect(new Rectangle(half, 0, size - half, half), 0x00FFFF);
		data.fillRect(new Rectangle(0, half, half, size - half), 0xFF00FF);
		data.fillRect(new Rectangle(half, half, size - half, size - half), 0xFFFF00);
		var b = new Bitmap(data);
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

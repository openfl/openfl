package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Tilemap;
import openfl.geom.Matrix;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.media.Video;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;

// Which perspective projection draws a 3D object, and in which space. The expected values are what AIR 32
// (air-oracle) gives for the same scene once it has drawn it, on a 550 x 400 stage, unless a comment says
// otherwise. AIR rounds globalToLocal3D() to twips, and its local3DToGlobal() differs from the exact
// projection by up to 0.14 pixels, so values are compared within 0.2 and 0.1.
//
// They do not run on Flash: in the frame where a scene is made, before AIR has drawn it, AIR's
// local3DToGlobal() uses another center and focal length, rounds to 0.25 pixels, and throws for a 2D
// object in globalToLocal3D().
class DisplayObjectProjectionTest extends Test
{
	#if !flash
	public function test_2DContainer()
	{
		// A 2D container's projection works in the container's own space: the projection first, then the
		// container's move, scale and turn
		var root = Lib.current;
		var container = child(root, 50, 40);
		container.scaleX = 1.5;
		container.rotation = 10;
		project(container, 400, 200, 150);
		var object = child(container, 30, 20);
		object.z = 120;
		object.rotationY = 35;
		object.rotationX = -15;

		// AIR 32 (air-oracle) gives these
		assertPoint(143.49029541015625, 107.20220947265625, object.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPoint(168.6980438232422, 134.90304565429688, object.local3DToGlobal(new Vector3D(10, 20, 30)));
		assertPoint(167.8670196533203, 151.2465362548828, object.local3DToGlobal(new Vector3D(60, 60, 0)));
		assertPoint(22.714679718017578, 55.67866897583008, object.local3DToGlobal(new Vector3D(-20, 10, -100)));
		assertLocal(205.35, 99.2, object.globalToLocal3D(new Point(300, 200)));
		assertLocal(3.05, -11.3, object.globalToLocal3D(new Point(150, 100)));

		// The container's own projection also projects its own points
		assertPoint(79.22437286376953, 74.792236328125, container.local3DToGlobal(new Vector3D(10, 20, 30)));
		assertLocal(182.65, 114.15, container.globalToLocal3D(new Point(300, 200)));

		root.removeChild(container);
	}

	public function test_3DContainer()
	{
		// A 3D container's projection works in its parent's space, and projects the container itself
		var root = Lib.current;
		var container = child(root, 200, 100);
		container.z = 50;
		container.rotationX = 20;
		project(container, 300, 100, 100);
		var object = child(container, 10, 0);
		object.z = 200;

		// AIR 32 (air-oracle) gives these
		assertPoint(185.59555053710938, 99.99999237060547, container.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPoint(216.6204833984375, 123.54570007324219, container.local3DToGlobal(new Vector3D(40, 30, 0)));
		assertPoint(161.2188262939453, 61.772850036621094, object.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPoint(210.24929809570313, 113.29639434814453, object.local3DToGlobal(new Vector3D(100, 100, 0)));
		assertLocal(-13.85, 113.7, object.globalToLocal3D(new Point(150, 120)));

		root.removeChild(container);
	}

	public function test_nearestProjection()
	{
		// The nearest projection draws: a 3D container's, under a 2D container that has one too
		var root = Lib.current;
		var outer = child(root, 20, 0);
		project(outer, 500, 400, 300);
		var container = child(outer, 10, 30);
		container.rotationY = 25;
		project(container, 350, 100, 100);
		var object = child(container, 50, 0);
		object.z = 100;

		// AIR 32 (air-oracle) gives these
		assertPoint(118.00553131103516, 41.55124282836914, object.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPoint(201.9390411376953, 127.70082092285156, object.local3DToGlobal(new Vector3D(100, 100, 0)));
		assertLocal(40.7, 70, object.globalToLocal3D(new Point(150, 100)));

		root.removeChild(outer);
	}

	public function test_projectionInside3D()
	{
		// A projection set on an object inside a 3D object is not used, the root's is. AIR 32 draws this
		// scene so (its picture in the notes, clean\q02), but its local3DToGlobal() gives values no model
		// fits; these are the projection it draws with.
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var outer = child(root, 200, 100);
		outer.rotationY = 30;
		var container = child(outer, 10, 0);
		project(container, 300, 100, 100);
		var object = child(container, 0, 0);
		object.z = 200;

		assertPoint(299.50176291, 127.20862154, object.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-6);
		assertPoint(370.24423368, 200, object.local3DToGlobal(new Vector3D(100, 100, 0)), 1e-6);
		assertLocal(45.19091207, 100, object.globalToLocal3D(new Point(330, 200)), 1e-6);

		// A 3D container's own projection is skipped too, when its parent is 3D
		container.z = 10;
		assertPoint(302.7530, 128.2140, object.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-3);

		root.removeChild(outer);
		root.transform.perspectiveProjection = null;
	}

	public function test_rootProjection()
	{
		// The root's projection works in the Stage's space, with the root's own transform before it
		var root = Lib.current;
		rootProjection(450, 275, 200);
		root.x = 30;
		root.y = 20;
		root.scaleX = 1.5;
		var object = child(root, 200, 100);
		object.z = 200;

		// AIR 32 (air-oracle) gives these
		assertPoint(313.0193786621094, 144.59832763671875, object.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPoint(416.8974914550781, 213.85040283203125, object.local3DToGlobal(new Vector3D(100, 100, 0)));
		assertLocal(16.3, 80, object.globalToLocal3D(new Point(330, 200)));

		root.removeChild(object);
		root.x = 0;
		root.y = 0;
		root.scaleX = 1;
		root.transform.perspectiveProjection = null;
	}

	public function test_2DObject()
	{
		// A 2D object with nothing 3D above it: the root's projection, and globalToLocal3D() meets the
		// object's plane where globalToLocal() puts the point
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var object = child(root, 10, 20);
		object.rotation = 30;

		// AIR 32 (air-oracle) gives these
		assertPoint(25.207754135131836, 52.07756042480469, object.local3DToGlobal(new Vector3D(10, 20, 30)));
		assertPoint(8.58725643157959, 42.38227081298828, object.local3DToGlobal(new Vector3D(10, 20, 0)));
		assertLocal(341.15, 10.9, object.globalToLocal3D(new Point(300, 200)));

		root.removeChild(object);
		root.transform.perspectiveProjection = null;
	}

	public function test_offTheDisplayList()
	{
		// With no projection above it, an object off the display list gives (0, 0), 3D or not, as AIR 32
		// (air-oracle) does
		var object = new Sprite();
		object.x = 10;
		object.z = 50;
		assertPoint(0, 0, object.local3DToGlobal(new Vector3D(10, 20, 30)), 0);

		object = new Sprite();
		object.x = 10;
		assertPoint(0, 0, object.local3DToGlobal(new Vector3D(10, 20, 30)), 0);

		// OpenFL gives the zero vector, as local3DToGlobal() gives the zero point. AIR 32 (air-oracle) gives no
		// value to follow there: for a 3D object off the display list one value whatever the point and the
		// stage size, such as (-50, -150, 0) at x 10, y 30, z 50, and for a 2D object ArgumentError #2004
		var local = object.globalToLocal3D(new Point(300, 200));
		Assert.equals(0.0, local.x);
		Assert.equals(0.0, local.y);
		Assert.equals(0.0, local.z);

		// Under a projection, the object is projected with it, in the container's space (AIR's values
		// there fit no rule)
		var container = new Sprite();
		container.x = 7;
		project(container, 300, 100, 100);
		object = child(container, 10, 5);
		object.z = 100;
		var focalLength = container.transform.perspectiveProjection.focalLength;
		var scale = focalLength / (focalLength + 130);
		assertPoint(7 + 100 + (20 - 100) * scale, 100 + (25 - 100) * scale, object.local3DToGlobal(new Vector3D(10, 20, 30)), 1e-9);
	}

	public function test_boundsAndHitTests()
	{
		// An object drawn in 3D is measured and hit where it is drawn: getBounds() gives the box of its
		// projected corners, hitTestPoint() with the shape tests the projected shape, and without it the box
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 100, 100);
		shape.graphics.endFill();
		root.addChild(shape);
		shape.x = 300;
		shape.y = 150;
		shape.z = 200;
		shape.rotationY = 60;

		// AIR 32 (air-oracle) gives these; its boxes are up to 0.93 pixels larger on each side than the
		// projected corners
		assertBounds(291.4, 159.55, 44.35, 80.9, shape.getBounds(root));
		assertBounds(291.4, 159.55, 44.35, 80.9, shape.getRect(root));
		assertBounds(0, 0, 100, 100, shape.getBounds(shape), 0);
		assertHit(true, true, shape, 313, 200);
		assertHit(false, true, shape, 293, 162);
		assertHit(false, false, shape, 290, 200);

		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		bitmap.z = 200;
		bitmap.rotationY = 60;
		assertBounds(291.4, 159.55, 44.35, 80.9, bitmap.getBounds(root));
		assertHit(true, true, bitmap, 313, 200);
		assertHit(false, true, bitmap, 293, 162);
		assertHit(false, false, bitmap, 290, 200);

		// In a 2D container with a projection, measured on the stage and in the container
		var container = child(root, 50, 40);
		container.scaleX = 1.5;
		container.rotation = 10;
		project(container, 400, 200, 150);
		var inner = new Shape();
		inner.graphics.beginFill(0xFF0000);
		inner.graphics.drawRect(0, 0, 100, 100);
		inner.graphics.endFill();
		container.addChild(inner);
		inner.x = 30;
		inner.y = 20;
		inner.z = 120;
		inner.rotationY = 35;
		inner.rotationX = -15;
		assertBounds(104.15, 106.35, 123, 79.8, inner.getBounds(root));
		// AIR measures the box on the stage, then the box of that box in the container; its padding grows
		// with the turn
		assertBounds(43.25, 34.6, 90, 99.95, inner.getBounds(container), 1.5);
		assertHit(true, true, inner, 165, 144);
		assertHit(false, true, inner, 110, 110);
		assertHit(false, false, inner, 100, 100);

		// A container is measured with its 3D children where they are drawn
		assertBounds(104.15, 106.35, 123, 79.8, container.getBounds(root));

		// Text fields, tilemaps and video are measured and hit the same way: AIR 32 (air-oracle) gives the
		// values above for a 100 by 100 object there
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;
		var tilemap = new Tilemap(100, 100);
		var video = new Video(100, 100);

		for (object in ([textField, tilemap, video] : Array<DisplayObject>))
		{
			root.addChild(object);
			object.x = 300;
			object.y = 150;
			object.z = 200;
			object.rotationY = 60;
			assertBounds(291.4, 159.55, 44.35, 80.9, object.getBounds(root));
			Assert.isTrue(@:privateAccess object.__hitTest(313, 200, true, null, false, object));
			Assert.isFalse(@:privateAccess object.__hitTest(293, 162, true, null, false, object));
			Assert.isFalse(@:privateAccess object.__hitTest(313, 200 - 1000, true, null, false, object));
			root.removeChild(object);
		}

		// A mask drawn in 3D clips where it is drawn
		var masked = new Sprite();
		masked.graphics.beginFill(0x00FF00);
		masked.graphics.drawRect(0, 0, 500, 400);
		masked.graphics.endFill();
		root.addChild(masked);

		for (mask in ([shape, bitmap, textField] : Array<DisplayObject>))
		{
			root.addChild(mask);
			mask.x = 300;
			mask.y = 150;
			mask.z = 200;
			mask.rotationY = 60;
			masked.mask = mask;
			Assert.isTrue(@:privateAccess masked.__hitTest(313, 200, true, null, false, masked));
			Assert.isFalse(@:privateAccess masked.__hitTest(293, 162, true, null, false, masked));
			masked.mask = null;
		}

		root.removeChild(masked);
		root.removeChild(textField);

		// Nothing nearer than the near plane is hit
		shape.rotationY = 0;
		shape.z = -440;
		Assert.isFalse(@:privateAccess shape.__hitTest(313, 200, true, null, false, shape));

		root.removeChild(shape);
		root.removeChild(bitmap);
		root.removeChild(container);
		root.transform.perspectiveProjection = null;
	}

	public function test_widthAndHeight()
	{
		// width and height of an object drawn in 3D, or of a container with one inside, are the size of
		// getBounds(parent), where it is drawn; AIR 32 (air-oracle) gives these in frame 3 of the same
		// scene (cairo\widths), its boxes up to about a pixel larger on each side
		var scene = new Sprite();
		project(scene, 500, 250, 250);
		var a = square(scene, 40, 40);
		a.rotationY = 45;
		var p = child(scene, 200, 50);
		p.scaleX = 2;
		p.rotation = 30;
		var b = square(p, 10, 10);
		b.scaleX = b.scaleY = 0.5;
		b.rotationX = 40;
		b.z = 20;
		var c = child(scene, 50, 250);
		var d = square(c, 0, 0);
		d.rotationY = -50;
		d.z = 50;
		var e = square(c, 150, 0);
		e.scaleX = e.scaleY = 0.6;

		Assert.floatEquals(47.75, a.width, 2);
		Assert.floatEquals(134.5, a.height, 2);
		Assert.floatEquals(64.45, b.width, 2);
		Assert.floatEquals(124.5, b.height, 2);
		Assert.floatEquals(192.6, c.width, 2);
		Assert.floatEquals(92.2, c.height, 2);
		Assert.floatEquals(74.8, d.width, 2);
		Assert.floatEquals(92.2, d.height, 2);
		Assert.floatEquals(60, e.width, 1e-6);
		Assert.floatEquals(60, e.height, 1e-6);
		Assert.floatEquals(173.9, p.width, 2);
		Assert.floatEquals(172.3, p.height, 2);

		// The same as getBounds(parent)
		Assert.floatEquals(a.getBounds(scene).width, a.width, 1e-9);
		Assert.floatEquals(b.getBounds(p).height, b.height, 1e-9);
		Assert.floatEquals(c.getBounds(scene).width, c.width, 1e-9);

		// With no parent, and in a space that is itself in 3D, an object is measured flat
		scene.removeChild(a);
		Assert.floatEquals(Math.cos(Math.PI / 4) * 100, a.width, 1e-6);
		Assert.floatEquals(100, a.height, 1e-6);
		var turned = child(scene, 0, 0);
		turned.rotationY = 30;
		var inside = square(turned, 0, 0);
		inside.rotationX = 60;
		Assert.floatEquals(100, inside.width, 1e-6);
		Assert.floatEquals(50, inside.height, 1e-6);
	}

	public function test_scrollRectIn3D()
	{
		// AIR 32 (air-oracle) draws a 3D object whole, as if it had no scrollRect (pictures\cached in the
		// notes): it moves nothing and clips nothing. This comes from AIR 32's CPU renderer, not from a
		// Flash Player capture; if one ever shows otherwise, DisplayObject.__hasClippingScrollRect() is the
		// one place to change. A 2D container's scrollRect still clips a 3D object inside it
		// (DisplayObject3DRenderTest.test_clippedBy2DContainer).
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		bitmap.z = 200;
		var expected = bitmap.local3DToGlobal(new Vector3D(10, 20, 0));
		bitmap.scrollRect = new Rectangle(50, 50, 20, 20);
		var point = bitmap.local3DToGlobal(new Vector3D(10, 20, 0));
		Assert.equals(expected.x, point.x);
		Assert.equals(expected.y, point.y);
		var drawn = bitmap.local3DToGlobal(new Vector3D(90, 90, 0));
		Assert.isTrue(@:privateAccess bitmap.__hitTest(drawn.x, drawn.y, true, null, false, bitmap));

		// A 2D object inside one moves its content by its scrollRect
		var container = child(root, 300, 150);
		container.z = 200;
		var inner = child(container, 0, 0);
		expected = inner.local3DToGlobal(new Vector3D(10, 20, 0));
		inner.scrollRect = new Rectangle(10, 20, 50, 50);
		point = inner.local3DToGlobal(new Vector3D(20, 40, 0));
		Assert.floatEquals(expected.x, point.x, 1e-9);
		Assert.floatEquals(expected.y, point.y, 1e-9);
		var local = inner.globalToLocal3D(point);
		Assert.floatEquals(20, local.x, 1e-6);
		Assert.floatEquals(40, local.y, 1e-6);

		root.removeChild(bitmap);
		root.removeChild(container);
		root.transform.perspectiveProjection = null;
	}

	public function test_boundsEdges()
	{
		// OpenFL's rules where AIR's output does not reach: what each case gives follows from the
		// projection pinned above, through local3DToGlobal()
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// A container is measured in its own space with its 3D children where they are drawn
		var container = child(root, 0, 0);
		var shape = square(container, 300, 150);
		shape.z = 200;
		shape.rotationY = 60;
		assertSameBounds(container.getBounds(container), container.getBounds(null));
		assertSameBounds(drawnBox(shape), container.getBounds(container));

		// Turned half a turn, its last corner is its smallest
		shape.rotationY = 0;
		shape.rotationZ = 180;
		shape.x = 400;
		shape.y = 250;
		assertSameBounds(drawnBox(shape), shape.getBounds(root));

		// Flat along x, it still has a height
		shape.rotationZ = 0;
		shape.x = 300;
		shape.y = 150;
		shape.z = 0;
		shape.scaleX = 0;
		assertBounds(300, 150, 0, 100, shape.getBounds(root), 1e-9);

		// Nearer than the near plane, nothing is measured
		shape.scaleX = 1;
		shape.z = -440;
		assertBounds(0, 0, 0, 0, shape.getBounds(root), 0);

		// Measured in a space that is itself in 3D, it is measured flat
		shape.z = 100;
		container.z = 50;
		assertBounds(300, 150, 100, 100, shape.getBounds(container), 1e-9);

		// Back to 2D, it is measured flat again
		container.transform.matrix = new Matrix();
		shape.getBounds(root);
		shape.transform.matrix = new Matrix(1, 0, 0, 1, 300, 150);
		assertBounds(300, 150, 100, 100, shape.getBounds(root), 1e-9);

		// Inside a 3D object, 2D children, with a scrollRect or not, and a 3D child, whose own scrollRect
		// does nothing, are measured where drawn
		container.z = 100;
		container.rotationY = 30;
		var flat = square(container, 10, 20);
		flat.scrollRect = new Rectangle(5, 5, 100, 100);
		assertSameBounds(drawnBox(flat), flat.getBounds(root));
		var plain = square(container, 50, 60);
		assertSameBounds(drawnBox(plain), plain.getBounds(root));
		var deep = square(container, 30, 40);
		deep.z = 50;
		deep.rotationX = 20;
		var unscrolled = drawnBox(deep);
		deep.scrollRect = new Rectangle(5, 5, 50, 50);
		assertSameBounds(unscrolled, deep.getBounds(root));
		root.removeChild(container);

		// A stroke is measured by its logical bounds, as in 2D, not by the padding drawn around it, which
		// mitered joints make larger
		var stroked = new Shape();
		stroked.graphics.lineStyle(10, 0x000000, 1, false, NORMAL, null, MITER);
		stroked.graphics.drawRect(0, 0, 100, 100);
		root.addChild(stroked);
		stroked.x = 300;
		stroked.y = 150;
		stroked.z = 100;
		var logical:Rectangle = @:privateAccess stroked.__graphics.__logicalBounds;
		Assert.notNull(logical);
		Assert.isTrue(@:privateAccess stroked.__graphics.__bounds.width > logical.width);
		var corners = [for (corner in [[logical.x, logical.y], [logical.right, logical.bottom]]) stroked.local3DToGlobal(new Vector3D(corner[0], corner[1], 0))];
		assertBounds(corners[0].x, corners[0].y, corners[1].x - corners[0].x, corners[1].y - corners[0].y, stroked.getBounds(root), 1e-6);

		// Its width is that of getBounds(parent), where its logical bounds are drawn
		stroked.rotationY = 60;
		Assert.floatEquals(stroked.getBounds(root).width, stroked.width, 1e-9);
		root.removeChild(stroked);

		// Without a parent, a 3D object is measured with the root's projection
		var lone = square(new Sprite(), 10, 20);
		lone.parent.removeChild(lone);
		lone.z = 100;
		var scaleLone = 450 / 550;
		assertBounds(275 + (10 - 275) * scaleLone, 200 + (20 - 200) * scaleLone, 100 * scaleLone, 100 * scaleLone, lone.getBounds(new Sprite()), 1e-6);

		// 2D text fields, tilemaps and video are measured as before
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;
		for (object in ([textField, new Tilemap(100, 100), new Video(100, 100)] : Array<DisplayObject>))
		{
			root.addChild(object);
			object.x = 30;
			object.y = 40;
			var bounds = object.getBounds(root);
			Assert.equals(30.0, bounds.x);
			Assert.equals(40.0, bounds.y);
			Assert.isTrue(bounds.width >= 100);
			root.removeChild(object);
		}

		// A 2D object with a scrollRect between a 3D object and the projection's space moves it
		var scrolled = child(root, 20, 10);
		scrolled.scrollRect = new Rectangle(10, 30, 400, 400);
		var inner = square(scrolled, 100, 80);
		inner.z = 150;
		assertSameBounds(drawnBox(inner), inner.getBounds(root));
		root.removeChild(scrolled);

		// Off the display list, the root's projection draws it, in the Stage's space
		var parent = new Sprite();
		var off = square(parent, 10, 20);
		off.z = 100;
		var scale = 450 / 550;
		assertBounds(275 + (10 - 275) * scale, 200 + (20 - 200) * scale, 100 * scale, 100 * scale, off.getBounds(parent), 1e-6);

		root.transform.perspectiveProjection = null;
	}

	public function test_hitTestEdges()
	{
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// 2D objects hit as before
		var shape = square(root, 300, 150);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		assertHit(true, true, shape, 350, 200);
		assertHit(false, false, shape, 450, 200);
		assertHit(true, true, bitmap, 350, 200);
		assertHit(false, false, bitmap, 450, 200);
		bitmap.scrollRect = new Rectangle(0, 0, 50, 50);
		assertHit(true, true, bitmap, 320, 170);
		assertHit(false, false, bitmap, 375, 225);
		bitmap.scrollRect = null;

		// Without the shape, the box of a 3D object holds its edges
		shape.z = 0;
		bitmap.z = 0;
		for (object in ([shape, bitmap] : Array<DisplayObject>))
		{
			Assert.isTrue(@:privateAccess object.__hitTest(300, 150, false, null, false, object));
			Assert.isTrue(@:privateAccess object.__hitTest(400, 250, false, null, false, object));
			Assert.isFalse(@:privateAccess object.__hitTest(299.9, 200, false, null, false, object));
			Assert.isFalse(@:privateAccess object.__hitTest(350, 250.1, false, null, false, object));
		}

		// A bitmap hit without the shape is listed, unless only interactive objects are
		var stack:Array<DisplayObject> = [];
		Assert.isTrue(@:privateAccess bitmap.__hitTest(350, 200, false, stack, false, bitmap));
		Assert.equals(1, stack.length);
		Assert.isTrue(@:privateAccess bitmap.__hitTest(350, 200, false, stack, true, bitmap));
		Assert.equals(1, stack.length);

		// The shape of a 3D object is its drawn shape, not its box
		var triangle = new Shape();
		triangle.graphics.beginFill(0xFF0000);
		triangle.graphics.moveTo(0, 0);
		triangle.graphics.lineTo(100, 0);
		triangle.graphics.lineTo(0, 100);
		triangle.graphics.endFill();
		root.addChild(triangle);
		triangle.x = 300;
		triangle.y = 150;
		triangle.z = 0;
		assertHit(false, true, triangle, 380, 230);
		assertHit(true, true, triangle, 320, 170);

		// With nothing drawn, there is no box to hit
		var empty = new Shape();
		empty.graphics.clear();
		root.addChild(empty);
		empty.z = 10;
		assertHit(false, false, empty, 0, 0);

		// Flattened to a line, there is no plane to meet
		shape.x = 50;
		shape.y = -150;
		shape.scaleX = 0;
		shape.z = 10;
		Assert.isFalse(@:privateAccess shape.__hitTest(300, 200, true, null, false, shape));
		shape.scaleX = 1;

		// Nearer than the near plane, its box holds nothing either
		shape.x = 225;
		shape.y = 150;
		shape.z = -440;
		Assert.isFalse(@:privateAccess shape.__hitTest(0, 0, false, null, false, shape));

		// Nearer than the near plane, at the center of the projection, nothing is hit, whatever it is
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;
		var objects:Array<DisplayObject> = [shape, bitmap, textField, new Tilemap(100, 100), new Video(100, 100)];
		var masked = new Sprite();
		masked.graphics.beginFill(0x00FF00);
		masked.graphics.drawRect(0, 0, 500, 400);
		masked.graphics.endFill();
		root.addChild(masked);

		for (object in objects)
		{
			root.addChild(object);
			object.x = 225;
			object.y = 150;
			object.z = 0;
			Assert.isTrue(@:privateAccess object.__hitTest(275, 200, true, null, false, object));
			object.z = -440;
			Assert.isFalse(@:privateAccess object.__hitTest(275, 200, true, null, false, object));

			if (object != objects[3] && object != objects[4])
			{
				masked.mask = object;
				Assert.isFalse(@:privateAccess masked.__hitTest(275, 200, true, null, false, masked));
				masked.mask = null;
				root.addChild(object);
			}
		}

		for (object in objects.concat([triangle, empty, masked]))
		{
			if (object.parent != null) object.parent.removeChild(object);
		}

		root.transform.perspectiveProjection = null;
	}

	public function test_rootDefaultProjection()
	{
		// The root's default projection, centered on the stage, or at (250, 250) with no stage, with a
		// focal length measured against the stage width, or 500
		var root = Lib.current;
		var stage = root.stage;
		var object = child(root, 100, 50);
		object.z = 100;
		var width:Float = stage != null ? stage.stageWidth : 500;
		var centerX = stage != null ? stage.stageWidth / 2 : 250;
		var centerY = stage != null ? stage.stageHeight / 2 : 250;
		var focalLength = (width / 2) / Math.tan(55 / 2 * Math.PI / 180);
		var scale = focalLength / (focalLength + 100);
		assertPoint(centerX + (100 - centerX) * scale, centerY + (50 - centerY) * scale, object.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-3);
		root.removeChild(object);
	}

	public function test_renderScale()
	{
		// Content drawn in 3D is rasterized at the scale the projection shows it: the longest projected
		// edge of each pair over its length, at most 8 pixels a unit
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var shape = square(root, 300, 150);
		shape.z = 200;
		shape.rotationY = 60;
		@:privateAccess shape.__getRenderTransform();

		var corners = [for (corner in [[0, 0], [100, 0], [100, 100], [0, 100]]) shape.local3DToGlobal(new Vector3D(corner[0], corner[1], 0))];
		var scaleX = Math.max(Point.distance(corners[0], corners[1]), Point.distance(corners[3], corners[2])) / 100;
		var scaleY = Math.max(Point.distance(corners[0], corners[3]), Point.distance(corners[1], corners[2])) / 100;
		var bounds = new Rectangle(0, 0, 100, 100);
		var scale = new Matrix();
		@:privateAccess shape.__getRenderScale3D(bounds, null, scale);
		assertMatrix(scaleX, scaleY, scale);
		@:privateAccess shape.__getRenderScale3D(bounds, new Matrix(2, 0, 0, 2, 10, 10), scale);
		assertMatrix(2 * scaleX, 2 * scaleY, scale);

		// Close to the eye, at most 8
		shape.rotationY = 0;
		shape.z = -400;
		@:privateAccess shape.__getRenderTransform();
		@:privateAccess shape.__getRenderScale3D(bounds, null, scale);
		assertMatrix(8, 8, scale);

		// With one pair of corners nearer than the near plane, the other pair's edge gives both
		shape.x = 225;
		shape.z = -440;
		shape.rotationX = 60;
		@:privateAccess shape.__getRenderTransform();
		corners = [for (corner in [[0, 100], [100, 100]]) shape.local3DToGlobal(new Vector3D(corner[0], corner[1], 0))];
		var edge = Point.distance(corners[0], corners[1]) / 100;
		@:privateAccess shape.__getRenderScale3D(bounds, null, scale);
		assertMatrix(edge, edge, scale);

		shape.rotationX = 0;
		shape.rotationY = -60;
		@:privateAccess shape.__getRenderTransform();
		corners = [for (corner in [[100, 0], [100, 100]]) shape.local3DToGlobal(new Vector3D(corner[0], corner[1], 0))];
		edge = Point.distance(corners[0], corners[1]) / 100;
		@:privateAccess shape.__getRenderScale3D(bounds, null, scale);
		assertMatrix(edge, edge, scale);

		// A side of no length takes the other's scale
		shape.rotationY = 0;
		shape.x = 300;
		shape.z = 200;
		@:privateAccess shape.__getRenderTransform();
		@:privateAccess shape.__getRenderScale3D(new Rectangle(0, 0, 0, 100), null, scale);
		assertMatrix(450 / 650, 450 / 650, scale);

		// The renderer's graphics then rasterize at that scale, and again flat once it stops
		shape.rotationY = 0;
		shape.x = 300;
		shape.z = 200;
		var graphics = @:privateAccess shape.__graphics;
		@:privateAccess
		{
			shape.__getRenderTransform();
			graphics.__dirty = false;
			graphics.__renderIn3D = true;
			graphics.__update(null, 1);
			Assert.isTrue(graphics.__bitmapIn3D);
			Assert.isTrue(graphics.__dirty);
			Assert.floatEquals(450 / 650, graphics.__renderScale3D.a, 1e-6);
			Assert.floatEquals(450 / 650, graphics.__renderTransform.a, 0.02);
			graphics.__dirty = false;
			graphics.__update(null, 1);
			Assert.isFalse(graphics.__dirty);
			graphics.__renderIn3D = false;
			graphics.__update(null, 1);
			Assert.isFalse(graphics.__bitmapIn3D);
			Assert.isTrue(graphics.__dirty);
			Assert.equals(1.0, graphics.__renderTransform.a);

			// At z = 0, where the scale is the same, only the change of mode draws again
			shape.z = 0;
			shape.__getRenderTransform();
			graphics.__update(null, 1);
			graphics.__dirty = false;
			graphics.__renderIn3D = true;
			graphics.__update(null, 1);
			Assert.isTrue(graphics.__bitmapIn3D);
			Assert.isTrue(graphics.__dirty);
		}

		root.removeChild(shape);
		root.transform.perspectiveProjection = null;
	}

	public function test_projectionChangesDraw()
	{
		// A change to a projection draws again, and a projection assigned updates the transforms below
		var container = new Sprite();
		container.transform.perspectiveProjection = new PerspectiveProjection();
		@:privateAccess
		{
			container.__renderDirty = false;
			container.transform.perspectiveProjection.fieldOfView = 70;
			Assert.isTrue(container.__renderDirty);
			container.__renderDirty = false;
			container.transform.perspectiveProjection.focalLength = 300;
			Assert.isTrue(container.__renderDirty);
			container.__renderDirty = false;
			container.transform.perspectiveProjection.projectionCenter = new Point(1, 2);
			Assert.isTrue(container.__renderDirty);
			container.__transformDirty = false;
			container.transform.perspectiveProjection = null;
			Assert.isTrue(container.__transformDirty);
		}
	}

	public function test_stageProjection()
	{
		var stage = Lib.current.stage;

		if (stage == null)
		{
			Assert.pass("No stage");
			return;
		}

		// A child of the stage is drawn with the stage's projection, centered at (250, 250), with a focal
		// length measured against the stage width, though the stage's focalLength property measures against
		// 500. AIR 32 (air-oracle) gives (300.83099365234375, 177.56231689453125) and (219.944580078125,
		// 129.91688537597656) on its 550 wide stage.
		var container = new Sprite();
		stage.addChild(container);
		container.x = 20;
		var object = child(container, 300, 150);
		object.z = 200;
		var focalLength = (stage.stageWidth / 2) / Math.tan(55 / 2 * Math.PI / 180);
		var scale = focalLength / (focalLength + 200);
		assertPoint(250 + 70 * scale, 250 - 100 * scale, object.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-3);
		if (stage.stageWidth == 550)
		{
			assertPoint(300.83099365234375, 177.56231689453125, object.local3DToGlobal(new Vector3D(0, 0, 0)));
		}

		// One that sets its own projection uses it
		var projected = new Sprite();
		stage.addChild(projected);
		project(projected, 300, 100, 100);
		object = child(projected, 300, 150);
		object.z = 200;
		assertPoint(219.944580078125, 129.91688537597656, object.local3DToGlobal(new Vector3D(0, 0, 0)));

		stage.removeChild(container);
		stage.removeChild(projected);
	}
	#end

	// Sets a projection as AIR's probes did: assigned, then changed through the display object, so that the
	// focal length is the same on a stage of any width
	private static function project(object:DisplayObject, focalLength:Float, centerX:Float, centerY:Float):Void
	{
		object.transform.perspectiveProjection = new PerspectiveProjection();
		object.transform.perspectiveProjection.focalLength = focalLength;
		object.transform.perspectiveProjection.projectionCenter = new Point(centerX, centerY);
	}

	private static function rootProjection(focalLength:Float, centerX:Float, centerY:Float):Void
	{
		Lib.current.transform.perspectiveProjection.focalLength = focalLength;
		Lib.current.transform.perspectiveProjection.projectionCenter = new Point(centerX, centerY);
	}

	private static function child(parent:DisplayObjectContainer, x:Float, y:Float):Sprite
	{
		var sprite = new Sprite();
		parent.addChild(sprite);
		sprite.x = x;
		sprite.y = y;
		return sprite;
	}

	private static function assertPoint(x:Float, y:Float, point:Point, tolerance:Float = 0.2, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(x, point.x, tolerance, null, pos);
		Assert.floatEquals(y, point.y, tolerance, null, pos);
	}

	private static function square(parent:DisplayObjectContainer, x:Float, y:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 100, 100);
		shape.graphics.endFill();
		parent.addChild(shape);
		shape.x = x;
		shape.y = y;
		return shape;
	}

	// The box of where local3DToGlobal() puts the corners of a 100 by 100 object
	private static function drawnBox(object:DisplayObject):Rectangle
	{
		var minX = Math.POSITIVE_INFINITY, minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY, maxY = Math.NEGATIVE_INFINITY;

		for (corner in [[0, 0], [100, 0], [100, 100], [0, 100]])
		{
			var point = object.local3DToGlobal(new Vector3D(corner[0], corner[1], 0));
			minX = Math.min(minX, point.x);
			minY = Math.min(minY, point.y);
			maxX = Math.max(maxX, point.x);
			maxY = Math.max(maxY, point.y);
		}

		return new Rectangle(minX, minY, maxX - minX, maxY - minY);
	}

	private static function assertSameBounds(expected:Rectangle, bounds:Rectangle, ?pos:haxe.PosInfos):Void
	{
		assertBounds(expected.x, expected.y, expected.width, expected.height, bounds, 1e-6, pos);
	}

	private static function assertMatrix(a:Float, d:Float, matrix:Matrix, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(a, matrix.a, 1e-6, null, pos);
		Assert.floatEquals(0, matrix.b, 0, null, pos);
		Assert.floatEquals(0, matrix.c, 0, null, pos);
		Assert.floatEquals(d, matrix.d, 1e-6, null, pos);
	}

	private static function assertBounds(x:Float, y:Float, width:Float, height:Float, bounds:Rectangle, tolerance:Float = 1,
			?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(x, bounds.x, tolerance, null, pos);
		Assert.floatEquals(y, bounds.y, tolerance, null, pos);
		Assert.floatEquals(x + width, bounds.right, tolerance, null, pos);
		Assert.floatEquals(y + height, bounds.bottom, tolerance, null, pos);
	}

	#if !flash
	// hitTestPoint() needs a stage, so the test calls what it calls
	private static function assertHit(shape:Bool, box:Bool, object:DisplayObject, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(shape, @:privateAccess object.__hitTest(x, y, true, null, false, object), "shape at " + x + ", " + y, pos);
		Assert.equals(box, @:privateAccess object.__hitTest(x, y, false, null, false, object), "box at " + x + ", " + y, pos);
	}
	#end

	private static function assertLocal(x:Float, y:Float, local:Vector3D, tolerance:Float = 0.1, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(x, local.x, tolerance, null, pos);
		Assert.floatEquals(y, local.y, tolerance, null, pos);
		Assert.floatEquals(0, local.z, 1e-9, null, pos);
	}
}

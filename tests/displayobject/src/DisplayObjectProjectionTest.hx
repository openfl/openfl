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
import utest.Async;
import utest.Test;

// Which perspective projection draws a 3D object, and in which space. The expected values are what AIR 32
// gives for the same scene once it has drawn it, on a 550 x 400 stage, unless a comment says otherwise.
// AIR rounds globalToLocal3D() to twips, and its local3DToGlobal() differs from the exact projection by
// up to 0.14 pixels, so values are compared within 0.2 and 0.1.
//
// On AIR they wait for the scene to be drawn: in the frame where it is made, AIR's local3DToGlobal() uses
// another center and focal length, rounds to 0.25 pixels, and globalToLocal3D() throws for a 2D object.
class DisplayObjectProjectionTest extends Test
{
	@:timeout(5000)
	public function test_2DContainer(async:Async)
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

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these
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
		});
	}

	@:timeout(5000)
	public function test_3DContainer(async:Async)
	{
		// A 3D container's projection works in its parent's space, and projects the container itself
		var root = Lib.current;
		var container = child(root, 200, 100);
		container.z = 50;
		container.rotationX = 20;
		project(container, 300, 100, 100);
		var object = child(container, 10, 0);
		object.z = 200;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these
			assertPoint(185.59555053710938, 99.99999237060547, container.local3DToGlobal(new Vector3D(0, 0, 0)));
			assertPoint(216.6204833984375, 123.54570007324219, container.local3DToGlobal(new Vector3D(40, 30, 0)));
			assertPoint(161.2188262939453, 61.772850036621094, object.local3DToGlobal(new Vector3D(0, 0, 0)));
			assertPoint(210.24929809570313, 113.29639434814453, object.local3DToGlobal(new Vector3D(100, 100, 0)));
			assertLocal(-13.85, 113.7, object.globalToLocal3D(new Point(150, 120)));

			root.removeChild(container);
		});
	}

	@:timeout(5000)
	public function test_nearestProjection(async:Async)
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

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these
			assertPoint(118.00553131103516, 41.55124282836914, object.local3DToGlobal(new Vector3D(0, 0, 0)));
			assertPoint(201.9390411376953, 127.70082092285156, object.local3DToGlobal(new Vector3D(100, 100, 0)));
			assertLocal(40.7, 70, object.globalToLocal3D(new Point(150, 100)));

			root.removeChild(outer);
		});
	}

	#if !flash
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
	#end

	@:timeout(5000)
	public function test_rootProjection(async:Async)
	{
		// The root's projection works in the Stage's space, with the root's own transform before it
		var root = Lib.current;
		rootProjection(450, 275, 200);
		root.x = 30;
		root.y = 20;
		root.scaleX = 1.5;
		var object = child(root, 200, 100);
		object.z = 200;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these
			assertPoint(313.0193786621094, 144.59832763671875, object.local3DToGlobal(new Vector3D(0, 0, 0)));
			assertPoint(416.8974914550781, 213.85040283203125, object.local3DToGlobal(new Vector3D(100, 100, 0)));
			assertLocal(16.3, 80, object.globalToLocal3D(new Point(330, 200)));

			root.removeChild(object);
			root.x = 0;
			root.y = 0;
			root.scaleX = 1;
			root.transform.perspectiveProjection = null;
		});
	}

	@:timeout(5000)
	public function test_2DObject(async:Async)
	{
		// A 2D object with nothing 3D above it: the root's projection, and globalToLocal3D() meets the
		// object's plane where globalToLocal() puts the point
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var object = child(root, 10, 20);
		object.rotation = 30;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these, once the stage's place in the window is taken away, which AIR adds for such an
			// object in some runs: its origin shows it
			var place = object.local3DToGlobal(new Vector3D());
			#if !flash
			assertPoint(10, 20, place);
			#end
			place.offset(-10, -20);
			assertPoint(25.207754135131836, 52.07756042480469, object.local3DToGlobal(new Vector3D(10, 20, 30)).subtract(place));
			assertPoint(8.58725643157959, 42.38227081298828, object.local3DToGlobal(new Vector3D(10, 20, 0)).subtract(place));
			assertLocal(341.15, 10.9, object.globalToLocal3D(new Point(300, 200)));

			root.removeChild(object);
			root.transform.perspectiveProjection = null;
		});
	}

	public function test_offTheDisplayList()
	{
		// With no projection above it, an object off the display list gives (0, 0), 3D or not, as AIR 32 does
		var object = new Sprite();
		object.x = 10;
		object.z = 50;
		assertPoint(0, 0, object.local3DToGlobal(new Vector3D(10, 20, 30)), 0);

		object = new Sprite();
		object.x = 10;
		assertPoint(0, 0, object.local3DToGlobal(new Vector3D(10, 20, 30)), 0);

		#if !flash
		// OpenFL gives the zero vector, as local3DToGlobal() gives the zero point. AIR 32 gives no value to
		// follow there: for a 3D object off the display list one value whatever the point and the stage size,
		// such as (-50, -150, 0) at x 10, y 30, z 50, and for a 2D object ArgumentError #2004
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
		#end
	}

	@:timeout(5000)
	public function test_boundsAndHitTests(async:Async)
	{
		// An object drawn in 3D is measured and hit where it is drawn: getBounds() gives the box of its
		// projected corners, hitTestPoint() with the shape tests the projected shape, and without it the box
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var shape = square(root, 300, 150);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;
		var video = new Video(100, 100);
		var objects:Array<DisplayObject> = [shape, bitmap, textField, video];
		#if !flash
		objects.push(new Tilemap(100, 100));
		#end

		for (object in objects)
		{
			root.addChild(object);
			object.x = 300;
			object.y = 150;
			object.z = 200;
			object.rotationY = 60;
		}

		// In a 2D container with a projection, measured on the stage and in the container
		var container = child(root, 50, 40);
		container.scaleX = 1.5;
		container.rotation = 10;
		project(container, 400, 200, 150);
		var inner = square(container, 30, 20);
		inner.z = 120;
		inner.rotationY = 35;
		inner.rotationX = -15;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			// AIR 32 gives these; its boxes are up to 0.93 pixels larger on each side than the projected corners
			for (object in objects)
			{
				assertBounds(291.4, 159.55, 44.35, 80.9, object.getBounds(root));
				#if flash
				// AIR hits a Video that shows nothing only without the shape
				if (object != video) assertHit(true, true, object, 313, 200);
				#else
				assertHit(true, true, object, 313, 200);
				// A TextField is hit in its shape alone in OpenFL, in 2D too
				if (object == textField) continue;
				#end
				assertHit(false, true, object, 293, 162);
				assertHit(false, false, object, 290, 200);
				assertHit(false, false, object, 313, -800);
			}

			assertBounds(291.4, 159.55, 44.35, 80.9, shape.getRect(root));
			assertBounds(0, 0, 100, 100, shape.getBounds(shape), 0);

			assertBounds(104.15, 106.35, 123, 79.8, inner.getBounds(root));
			// AIR measures the box on the stage, then the box of that box in the container; its padding grows
			// with the turn
			assertBounds(43.25, 34.6, 90, 99.95, inner.getBounds(container), 1.5);
			assertHit(true, true, inner, 165, 144);
			assertHit(false, true, inner, 110, 110);
			assertHit(false, false, inner, 100, 100);

			// A turned container is measured by the box of its content in its own space
			assertBounds(91.45, 86.15, 149.05, 120.75, container.getBounds(root), 1.5);

			for (object in objects)
			{
				root.removeChild(object);
			}

			root.removeChild(container);
			root.transform.perspectiveProjection = null;
		});
	}

	@:timeout(5000)
	public function test_boundsOfContainers(async:Async)
	{
		// AIR 32 gives these
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// With nothing else in 3D inside, a 3D container is one plane: the corners of the box around both its
		// children, not each child's
		var plane = child(root, 200, 100);
		plane.rotation = 30;
		plane.rotationY = 40;
		plane.z = 20;
		var corner = square(plane, 0, 0, 20, 20);
		square(plane, 100, 80, 20, 20);

		// The same in a turned 2D container
		var turned = child(root, 300, 50);
		turned.rotation = 25;
		var inTurned = child(turned, 40, 30);
		inTurned.rotation = 30;
		inTurned.rotationY = 40;
		inTurned.z = 20;
		square(inTurned, 0, 0, 20, 20);
		square(inTurned, 100, 80, 20, 20);

		// A 2D container turned inside a 3D one
		var outer = child(root, 50, 50);
		outer.rotationY = 40;
		var inner = child(outer, 20, 10);
		inner.rotation = 30;
		square(inner, 10, 10, 50, 20);
		square(inner, 70, 60, 20, 20);

		// With a 3D object inside, each part is measured where it is drawn
		var deep = child(root, 250, 250);
		deep.rotationY = 40;
		deep.rotation = 20;
		deep.graphics.beginFill(0x0000FF);
		deep.graphics.drawRect(-20, 0, 10, 10);
		deep.graphics.endFill();
		square(deep, 60, 50, 20, 20);
		var deeper = child(deep, 20, 10);
		deeper.rotationX = 30;
		deeper.rotation = 10;
		square(deeper, 10, 10, 50, 20);
		square(deeper, 70, 60, 20, 20);

		// Two turned 2D containers below the root, whose projection it is
		var upper = child(root, 100, 200);
		upper.rotation = 20;
		var lower = child(upper, 20, 10);
		lower.rotation = 25;
		var leaning = square(lower, 10, 10);
		leaning.z = 50;
		leaning.rotationX = 30;

		var empty = child(root, 10, 10);
		empty.z = 10;
		child(empty, 5, 5);

		// All it holds is a line's length and no width
		var thin = child(root, 100, 100);
		thin.rotationY = 40;
		square(thin, 10, 0, 0, 50);

		DisplayObject3DTest.whenDrawn(async, function()
		{
			assertBounds(155, 104, 126, 134, plane.getBounds(root));
			Assert.floatEquals(126, plane.width, 2);
			Assert.floatEquals(134, plane.height, 2);
			assertBounds(194, 104, 20, 22, corner.getBounds(root));
			assertBounds(0, 0, 120, 100, plane.getBounds(plane), 1e-6);

			assertBounds(243, 98, 148, 133, inTurned.getBounds(root));
			assertBounds(-31.35, 5, 190.35, 183.1, inTurned.getBounds(turned), 1.5);
			assertBounds(192.1, 41.3, 249.9, 246.35, turned.getBounds(root), 1.5);

			assertBounds(56, 60, 28, 114, outer.getBounds(root));
			assertBounds(45, 69, 53, 103, inner.getBounds(root));

			assertBounds(233, 243, 93, 143, deep.getBounds(root));
			assertBounds(260, 280, 66, 106, deeper.getBounds(root));

			// Measured itself, an object gives the box where it is drawn, and as a part of a container, the
			// box in its parent's space, turned
			assertBounds(94, 227, 101, 106, leaning.getBounds(root));
			assertBounds(-7.45, -48.7, 146.35, 146.35, leaning.getBounds(lower), 1.5);
			Assert.floatEquals(146.35, lower.getBounds(lower).width, 2);

			#if !flash
			// AIR gives an empty rectangle at 6710886.4, as for anything with no size
			assertBounds(0, 0, 0, 0, empty.getBounds(root), 0);
			#end

			Assert.equals(0.0, thin.width);
			Assert.equals(0.0, thin.height);

			for (object in [plane, turned, outer, deep, upper, empty, thin])
			{
				root.removeChild(object);
			}

			root.transform.perspectiveProjection = null;
		});
	}

	#if !flash
	public function test_maskIn3D()
	{
		// A mask drawn in 3D clips where it is drawn
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var masked = new Sprite();
		masked.graphics.beginFill(0x00FF00);
		masked.graphics.drawRect(0, 0, 500, 400);
		masked.graphics.endFill();
		root.addChild(masked);
		var shape = square(root, 300, 150);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;

		var sprite = new Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.graphics.endFill();

		for (mask in ([shape, bitmap, textField, sprite] : Array<DisplayObject>))
		{
			root.addChild(mask);
			mask.x = 300;
			mask.y = 150;
			mask.z = 200;
			mask.rotationY = 60;
			masked.mask = mask;
			assertHit(true, true, masked, 313, 200);
			Assert.isFalse(@:privateAccess masked.__hitTest(293, 162, true, null, false, masked));
			masked.mask = null;
			root.removeChild(mask);
		}

		// One that draws nothing shows nothing
		masked.mask = new Sprite();
		Assert.isFalse(@:privateAccess masked.__hitTest(313, 200, true, null, false, masked));
		masked.mask = null;

		root.removeChild(masked);
		root.transform.perspectiveProjection = null;
	}
	#end


	@:timeout(5000)
	public function test_widthAndHeight(async:Async)
	{
		// width and height of an object drawn in 3D, or of a container with one inside, are the size of
		// getBounds(parent), where it is drawn; AIR 32 gives these in frame 3 of the same scene, its
		// boxes up to about a pixel larger on each side
		var scene = child(Lib.current, 0, 0);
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
		var turned = child(scene, 0, 0);
		turned.rotationY = 30;
		var inside = square(turned, 0, 0);
		inside.rotationX = 60;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			Assert.floatEquals(47.75, a.width, 2);
			Assert.floatEquals(134.5, a.height, 2);
			Assert.floatEquals(64.45, b.width, 2);
			Assert.floatEquals(124.5, b.height, 2);
			Assert.floatEquals(192.6, c.width, 2);
			Assert.floatEquals(92.2, c.height, 2);
			Assert.floatEquals(74.8, d.width, 2);
			Assert.floatEquals(92.2, d.height, 2);
			Assert.floatEquals(60, e.width, 0.05);
			Assert.floatEquals(60, e.height, 0.05);
			Assert.floatEquals(173.9, p.width, 2);
			Assert.floatEquals(172.3, p.height, 2);

			// The same as getBounds(parent)
			Assert.floatEquals(a.getBounds(scene).width, a.width, 1e-9);
			Assert.floatEquals(b.getBounds(p).height, b.height, 1e-9);
			Assert.floatEquals(c.getBounds(scene).width, c.width, 1e-9);

			// In a space that is itself in 3D, an object is measured flat
			Assert.floatEquals(100, inside.width, 0.05);
			Assert.floatEquals(50, inside.height, 0.05);

			#if !flash
			// So it is with no parent, where AIR gives a width and height of 0
			scene.removeChild(a);
			Assert.floatEquals(Math.cos(Math.PI / 4) * 100, a.width, 1e-5);
			Assert.floatEquals(100, a.height, 1e-6);
			#end

			Lib.current.removeChild(scene);
		});
	}


	@:timeout(5000)
	public function test_scrollRectIn3D(async:Async)
	{
		// AIR 32 draws a 3D object whole, as if it had no scrollRect (pictures\cached in the notes): it moves
		// nothing and clips nothing. This comes from AIR 32's CPU renderer, not from a Flash Player capture; if one
		// ever shows otherwise, DisplayObject.__hasClippingScrollRect() is the one place to change. A 2D container's
		// scrollRect still clips a 3D object inside it (DisplayObject3DRenderTest.test_clippedBy2DContainer).
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var whole = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));

		for (object in [whole, bitmap])
		{
			root.addChild(object);
			object.x = 300;
			object.y = 150;
			object.z = 200;
		}

		bitmap.scrollRect = new Rectangle(50, 50, 20, 20);

		var container = child(root, 300, 150);
		container.z = 200;
		var inner = child(container, 0, 0);
		var scrolled = child(container, 0, 0);
		scrolled.scrollRect = new Rectangle(10, 20, 50, 50);

		DisplayObject3DTest.whenDrawn(async, function()
		{
			var expected = whole.local3DToGlobal(new Vector3D(10, 20, 0));
			var point = bitmap.local3DToGlobal(new Vector3D(10, 20, 0));
			Assert.equals(expected.x, point.x);
			Assert.equals(expected.y, point.y);
			assertPoint(299.23, 179.23, point);
			var drawn = bitmap.local3DToGlobal(new Vector3D(90, 90, 0));
			assertHit(true, true, bitmap, drawn.x, drawn.y);

			#if !flash
			// A 2D object inside one moves its content by its scrollRect. AIR draws it there too, but its
			// local3DToGlobal() leaves the scrollRect out
			expected = inner.local3DToGlobal(new Vector3D(10, 20, 0));
			point = scrolled.local3DToGlobal(new Vector3D(20, 40, 0));
			Assert.floatEquals(expected.x, point.x, 1e-9);
			Assert.floatEquals(expected.y, point.y, 1e-9);
			var local = scrolled.globalToLocal3D(point);
			Assert.floatEquals(20, local.x, 1e-6);
			Assert.floatEquals(40, local.y, 1e-6);
			#end

			root.removeChild(whole);
			root.removeChild(bitmap);
			root.removeChild(container);
			root.transform.perspectiveProjection = null;
		});
	}


	@:timeout(5000)
	public function test_boundsEdges(async:Async)
	{
		// What each case gives follows from the projection pinned above, through local3DToGlobal(). AIR 32
		// gives the same, in whole pixels around it, but where a comment says otherwise.
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// A container is measured in its own space with its 3D children where they are drawn
		var container = child(root, 0, 0);
		var leaning = square(container, 300, 150);
		leaning.z = 200;
		leaning.rotationY = 60;

		// Turned half a turn, its last corner is its smallest
		var turned = square(root, 400, 250);
		turned.z = 200;
		turned.rotationZ = 180;

		var near = square(root, 300, 150);
		near.z = -440;

		// Back to 2D
		var flat = square(root, 300, 150);
		flat.z = 5;
		flat.transform.matrix = new Matrix(1, 0, 0, 1, 300, 150);

		// Inside a 3D object, 2D children, and a 3D child, whose own scrollRect does nothing
		var space = child(root, 0, 0);
		space.z = 100;
		space.rotationY = 30;
		var plain = square(space, 50, 60);
		var deep = square(space, 30, 40);
		var scrolledDeep = square(space, 30, 40);

		for (object in [deep, scrolledDeep])
		{
			object.z = 50;
			object.rotationX = 20;
		}

		scrolledDeep.scrollRect = new Rectangle(5, 5, 50, 50);

		var stroked = new Shape();
		stroked.graphics.lineStyle(10, 0x000000, 1, false, NORMAL, null, MITER);
		stroked.graphics.drawRect(0, 0, 100, 100);
		root.addChild(stroked);
		stroked.x = 300;
		stroked.y = 150;
		stroked.z = 100;

		// A 2D object with a scrollRect between a 3D object and the projection's space moves it
		var scrolled = child(root, 20, 10);
		scrolled.scrollRect = new Rectangle(10, 30, 400, 400);
		var inner = square(scrolled, 100, 80);
		inner.z = 150;

		// 2D text fields and video are measured as before
		var textField = new TextField();
		textField.width = 100;
		textField.height = 100;
		var video = new Video(100, 100);

		for (object in ([textField, video] : Array<DisplayObject>))
		{
			root.addChild(object);
			object.x = 30;
			object.y = 40;
		}

		DisplayObject3DTest.whenDrawn(async, function()
		{
			assertSameBounds(container.getBounds(container), container.getBounds(null));
			assertSameBounds(drawnBox(leaning), container.getBounds(container));
			assertSameBounds(drawnBox(turned), turned.getBounds(root));

			// Nearer than the near plane, nothing is measured
			assertBounds(0, 0, 0, 0, near.getBounds(root), 0);
			assertBounds(300, 150, 100, 100, flat.getBounds(root), 1e-9);

			assertSameBounds(drawnBox(plain), plain.getBounds(root));
			assertSameBounds(drawnBox(deep), deep.getBounds(root));
			assertSameBounds(drawnBox(deep), scrolledDeep.getBounds(root));

			// A stroke is measured by its logical bounds, as in 2D, not by the padding drawn around it, which
			// mitered joints make larger
			var first = stroked.local3DToGlobal(new Vector3D(-5, -5, 0));
			var last = stroked.local3DToGlobal(new Vector3D(105, 105, 0));
			assertSameBounds(new Rectangle(first.x, first.y, last.x - first.x, last.y - first.y), stroked.getBounds(root));
			Assert.floatEquals(stroked.getBounds(root).width, stroked.width, 1e-9);

			assertSameBounds(drawnBox(inner), inner.getBounds(root));

			for (object in ([textField, video] : Array<DisplayObject>))
			{
				var bounds = object.getBounds(root);
				Assert.equals(30.0, bounds.x);
				Assert.equals(40.0, bounds.y);
				Assert.isTrue(bounds.width >= 100);
			}

			for (object in ([container, turned, near, flat, space, stroked, scrolled, textField, video] : Array<DisplayObject>))
			{
				root.removeChild(object);
			}

			root.transform.perspectiveProjection = null;
		});
	}

	// OpenFL's own rules: AIR gives values from memory it has not set for an object flattened to a line and
	// for one off the display list, measures the box on the stage for one in 3D measured in a space in 3D,
	// and leaves a 2D object's scrollRect out of getBounds() inside 3D, though it draws with it
	#if !flash
	public function test_boundsWhereAIRHasNone()
	{
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// Flat along x, it still has a height
		var container = child(root, 0, 0);
		var shape = square(container, 300, 150);
		shape.z = 0;
		shape.scaleX = 0;
		assertBounds(300, 150, 0, 100, shape.getBounds(root), 1e-9);
		shape.scaleX = 1;

		// Measured in a space that is itself in 3D, it is measured flat
		shape.z = 100;
		container.z = 50;
		assertBounds(300, 150, 100, 100, shape.getBounds(container), 1e-9);

		// Back to 2D, it is measured flat again
		container.transform.matrix = new Matrix();
		shape.getBounds(root);
		shape.transform.matrix = new Matrix(1, 0, 0, 1, 300, 150);
		assertBounds(300, 150, 100, 100, shape.getBounds(root), 1e-9);

		// Inside a 3D object, a 2D child with a scrollRect is measured where drawn
		container.z = 100;
		container.rotationY = 30;
		var flat = square(container, 10, 20);
		flat.scrollRect = new Rectangle(5, 5, 100, 100);
		assertSameBounds(drawnBox(flat), flat.getBounds(root));
		root.removeChild(container);

		// The logical bounds of a stroke are not what is drawn
		var stroked = new Shape();
		stroked.graphics.lineStyle(10, 0x000000, 1, false, NORMAL, null, MITER);
		stroked.graphics.drawRect(0, 0, 100, 100);
		var logical:Rectangle = @:privateAccess stroked.__graphics.__logicalBounds;
		Assert.notNull(logical);
		Assert.isTrue(@:privateAccess stroked.__graphics.__bounds.width > logical.width);

		// 2D tilemaps are measured as before
		var tilemap = new Tilemap(100, 100);
		root.addChild(tilemap);
		tilemap.x = 30;
		tilemap.y = 40;
		assertBounds(30, 40, 100, 100, tilemap.getBounds(root), 0);
		root.removeChild(tilemap);

		// Without a parent, a 3D object is measured with the root's projection
		var lone = square(new Sprite(), 10, 20);
		lone.parent.removeChild(lone);
		lone.z = 100;
		var scale = 450 / 550;
		assertBounds(275 + (10 - 275) * scale, 200 + (20 - 200) * scale, 100 * scale, 100 * scale, lone.getBounds(new Sprite()), 1e-6);

		// Off the display list, the root's projection draws it, in the Stage's space
		var parent = new Sprite();
		var off = square(parent, 10, 20);
		off.z = 100;
		assertBounds(275 + (10 - 275) * scale, 200 + (20 - 200) * scale, 100 * scale, 100 * scale, off.getBounds(parent), 1e-6);

		root.transform.perspectiveProjection = null;
	}
	#end


	@:timeout(5000)
	public function test_hitTestEdges(async:Async)
	{
		// AIR 32 gives these
		var root = Lib.current;
		rootProjection(450, 275, 200);

		// 2D objects hit as before
		var shape = square(root, 300, 150);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		var clipped = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(clipped);
		clipped.x = 300;
		clipped.y = 150;
		clipped.scrollRect = new Rectangle(0, 0, 50, 50);

		var shapeIn3D = square(root, 300, 150);
		shapeIn3D.z = 0;
		var bitmapIn3D = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmapIn3D);
		bitmapIn3D.x = 300;
		bitmapIn3D.y = 150;
		bitmapIn3D.z = 0;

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

		var empty = new Shape();
		empty.graphics.clear();
		root.addChild(empty);
		empty.z = 10;

		var line = square(root, 50, -150);
		line.scaleX = 0;
		line.z = 10;

		var near = square(root, 300, 150);
		near.z = -440;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			assertHit(true, true, shape, 350, 200);
			assertHit(false, false, shape, 450, 200);
			assertHit(true, true, bitmap, 350, 200);
			assertHit(false, false, bitmap, 450, 200);
			assertHit(true, true, clipped, 320, 170);
			assertHit(false, false, clipped, 375, 225);

			// Without the shape, the box of a 3D object holds its edges
			for (object in ([shapeIn3D, bitmapIn3D] : Array<DisplayObject>))
			{
				assertHitBox(true, object, 300, 150);
				assertHitBox(true, object, 400, 250);
				assertHitBox(false, object, 299.9, 200);
				assertHitBox(false, object, 350, 250.1);
			}

			// The shape of a 3D object is its drawn shape, not its box
			assertHit(false, true, triangle, 380, 230);
			assertHit(true, true, triangle, 320, 170);

			// With nothing drawn, there is no box to hit
			assertHit(false, false, empty, 0, 0);

			// Flattened to a line, there is no plane to meet
			assertHit(false, false, line, 300, 200);

			// Nothing nearer than the near plane is hit
			assertHit(false, false, near, 313, 200);

			for (object in ([shape, bitmap, clipped, shapeIn3D, bitmapIn3D, triangle, empty, line, near] : Array<DisplayObject>))
			{
				root.removeChild(object);
			}

			root.transform.perspectiveProjection = null;
		});
	}

	@:timeout(5000)
	public function test_hitTestOfSprites(async:Async)
	{
		// AIR 32 hits a Sprite's own graphics on the plane where they are drawn. A 3D object's own scrollRect
		// clips nothing, that of a 2D object inside one moves and clips what is hit too
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var plain = child(root, 250, 200);
		plain.rotationY = 60;
		plain.rotationZ = 30;
		var clipped = child(root, 250, 50);
		clipped.rotationY = 40;
		clipped.scrollRect = new Rectangle(20, 20, 40, 40);
		var clippedContainer = child(root, 400, 220);
		clippedContainer.rotationY = 40;
		clippedContainer.scrollRect = new Rectangle(20, 20, 40, 40);
		var content = child(clippedContainer, 0, 0);
		var outer = child(root, 400, 50);
		outer.rotationY = 40;
		var inner = child(outer, 0, 0);
		inner.scrollRect = new Rectangle(20, 30, 40, 40);
		var outerContainer = child(root, 100, 220);
		outerContainer.rotationY = 40;
		var innerContainer = child(outerContainer, 0, 0);
		innerContainer.scrollRect = new Rectangle(20, 30, 40, 40);
		var innerContent = child(innerContainer, 0, 0);

		for (sprite in [plain, clipped, content, inner, innerContent])
		{
			sprite.graphics.beginFill(0xFF0000);
			sprite.graphics.drawRect(0, 0, 100, 100);
			sprite.graphics.endFill();
		}

		DisplayObject3DTest.whenDrawn(async, function()
		{
			for (sprite in [plain, clipped, clippedContainer])
			{
				for (point in [[5.0, 5.0], [95.0, 5.0], [95.0, 95.0], [5.0, 95.0], [50.0, 50.0]])
				{
					assertHitLocal(true, sprite, sprite, point[0], point[1]);
				}

				for (point in [[-9.0, 50.0], [109.0, 50.0], [50.0, -9.0], [50.0, 109.0]])
				{
					assertHitLocal(false, sprite, sprite, point[0], point[1]);
				}
			}

			for (sprite in [inner, innerContainer])
			{
				for (point in [[5.0, 5.0], [35.0, 5.0], [35.0, 35.0], [5.0, 35.0]])
				{
					assertHitLocal(true, sprite, sprite.parent, point[0], point[1]);
				}

				for (point in [[-7.0, 20.0], [47.0, 20.0], [20.0, -7.0], [20.0, 47.0]])
				{
					assertHitLocal(false, sprite, sprite.parent, point[0], point[1]);
				}
			}

			for (object in [plain, clipped, clippedContainer, outer, outerContainer])
			{
				root.removeChild(object);
			}

			root.transform.perspectiveProjection = null;
		});
	}

	@:timeout(5000)
	public function test_getObjectsUnderPointIn3D(async:Async)
	{
		// AIR 32 lists what is drawn at the point, not what has a box there
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var sprite = child(root, 0, 0);
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.graphics.endFill();
		var objects:Array<DisplayObject> = [square(root, 0, 0), sprite, new Bitmap(new BitmapData(100, 100, false, 0xFF0000))];
		#if !flash
		// AIR has no Tilemap, and never lists a Video that shows nothing
		objects.push(new Tilemap(100, 100));
		objects.push(new Video(100, 100));
		#end

		for (i in 0...objects.length)
		{
			objects[i].x = 100 + i * 150;
			objects[i].y = 150;
			objects[i].rotationY = 40;
			objects[i].rotationZ = 45;
			root.addChild(objects[i]);
		}

		DisplayObject3DTest.whenDrawn(async, function()
		{
			for (object in objects)
			{
				var bounds = object.getBounds(root);
				var center = object.local3DToGlobal(new Vector3D(50, 50, 0));
				var under = root.getObjectsUnderPoint(center);
				Assert.equals(1, under.length);
				Assert.equals(object, under[0]);
				assertHitBox(true, object, bounds.x + 5, bounds.y + 5);
				Assert.equals(0, root.getObjectsUnderPoint(new Point(bounds.x + 5, bounds.y + 5)).length);
				assertHitBox(true, object, bounds.right - 5, bounds.bottom - 5);
				Assert.equals(0, root.getObjectsUnderPoint(new Point(bounds.right - 5, bounds.bottom - 5)).length);
			}

			for (object in objects)
			{
				root.removeChild(object);
			}

			root.transform.perspectiveProjection = null;
		});
	}

	#if !flash
	public function test_hitTestOfPlainContainer()
	{
		// Flash has no container that is not a Sprite, a Loader or a Stage; a scrollRect clips any
		var container = new PlainContainer();
		container.x = 10;
		square(container, 0, 0);
		container.scrollRect = new Rectangle(0, 0, 50, 50);
		Assert.isTrue(@:privateAccess container.__hitTest(35, 25, true, null, false, container));
		Assert.isFalse(@:privateAccess container.__hitTest(75, 25, true, null, false, container));
	}

	public function test_hitTestInternals()
	{
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var shape = square(root, 225, 150);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		bitmap.z = 0;

		// A bitmap hit without the shape is listed, unless only interactive objects are
		var stack:Array<DisplayObject> = [];
		Assert.isTrue(@:privateAccess bitmap.__hitTest(350, 200, false, stack, false, bitmap));
		Assert.equals(1, stack.length);
		Assert.isTrue(@:privateAccess bitmap.__hitTest(350, 200, false, stack, true, bitmap));
		Assert.equals(1, stack.length);

		// Nearer than the near plane, its box holds nothing either; AIR's empty box holds (0, 0)
		shape.z = -440;
		Assert.isFalse(@:privateAccess shape.__hitTest(0, 0, false, null, false, shape));

		// Nor does what a scrollRect clips inside it
		var near = child(root, 225, 150);
		near.z = -440;
		var scrolled = child(near, 0, 0);
		scrolled.graphics.beginFill(0xFF0000);
		scrolled.graphics.drawRect(0, 0, 100, 100);
		scrolled.graphics.endFill();
		scrolled.scrollRect = new Rectangle(0, 0, 100, 100);
		Assert.isFalse(@:privateAccess scrolled.__hitTest(275, 200, true, null, false, scrolled));
		near.z = 0;
		Assert.isTrue(@:privateAccess scrolled.__hitTest(275, 200, true, null, false, scrolled));
		root.removeChild(near);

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

		for (object in objects.concat([masked]))
		{
			if (object.parent != null) object.parent.removeChild(object);
		}

		root.transform.perspectiveProjection = null;
	}
	#end


	@:timeout(5000)
	public function test_rootDefaultProjection(async:Async)
	{
		// The root's default projection, centered in the content, or at (250, 250) with no window, with a
		// focal length measured against the content's width, or 500. AIR 32 takes the size in the SWF file,
		// whatever size the window has.
		var root = Lib.current;
		var object = child(root, 100, 50);
		object.z = 100;
		DisplayObject3DTest.whenDrawn(async, function()
		{
			var size = DisplayObject3DTest.contentSize();
			var width = size.x;
			var centerX = width / 2;
			var centerY = size.y / 2;
			var focalLength = (width / 2) / Math.tan(55 / 2 * Math.PI / 180);
			var scale = focalLength / (focalLength + 100);
			assertPoint(centerX + (100 - centerX) * scale, centerY + (50 - centerY) * scale, object.local3DToGlobal(new Vector3D(0, 0, 0)),
				#if flash 0.2 #else 1e-3 #end);
			root.removeChild(object);
		});
	}

	#if !flash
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

	public function test_noPerspective()
	{
		// An angle that Flash refuses, and OpenFL draws without perspective: a point is where its x and y are,
		// whatever its z, and is found again there. Angles are taken in 32-bit numbers, as in Flash.
		var container = new Sprite();
		Lib.current.addChild(container);
		var projection = new PerspectiveProjection();
		projection.fieldOfView = 0;
		container.transform.perspectiveProjection = projection;
		var object = square(container, 50, 60);

		for (z in [300.0, -2000.0])
		{
			object.rotationY = 0;
			object.z = z;
			assertPoint(60, 80, object.local3DToGlobal(new Vector3D(10, 20, 5)), 1e-4);
			var local = object.globalToLocal3D(new Point(60, 80));
			Assert.floatEquals(10, local.x, 1e-4);
			Assert.floatEquals(20, local.y, 1e-4);
			Assert.floatEquals(0, local.z, 1e-4);
			Assert.isTrue(hits(object, 149, 80));
			Assert.isFalse(hits(object, 151, 80));

			// Turned by 60 degrees, half of its width is seen
			object.rotationY = 60;
			assertPoint(70, 80, object.local3DToGlobal(new Vector3D(40, 20, 0)), 1e-4);
			local = object.globalToLocal3D(new Point(70, 80));
			Assert.floatEquals(40, local.x, 1e-4);
			Assert.floatEquals(20, local.y, 1e-4);
			Assert.isTrue(hits(object, 99, 80));
			Assert.isFalse(hits(object, 101, 80));
		}

		Lib.current.removeChild(container);
	}

	public function test_defaultProjection()
	{
		// What an object that is on no display list is drawn with
		var center = new Point();
		var focalLength = @:privateAccess DisplayObject.__getProjectionValues(null, center);
		var size = new Point();
		@:privateAccess PerspectiveProjection.__getContentSize(size);
		// It is a single number, and a stage without a window may be of any size
		var expected = (size.x / 2) / Math.tan(55 / 2 * Math.PI / 180);
		Assert.floatEquals(expected, focalLength, Math.max(1e-4, Math.abs(expected) * 1e-6));
		Assert.equals(250.0, center.x);
		Assert.equals(250.0, center.y);
	}

	// hitTestPoint() needs a stage, so this calls what it calls
	private static function hits(object:DisplayObject, x:Float, y:Float):Bool
	{
		return @:privateAccess object.__hitTest(x, y, true, null, false, object);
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

			// What was told already is told again, as the parents, or the stage, may have drawn since
			for (projection in [null, new PerspectiveProjection()])
			{
				container.__transformDirty = false;
				container.__renderDirty = false;
				container.transform.perspectiveProjection = projection;
				Assert.isTrue(container.__transformDirty);
				Assert.isTrue(container.__renderDirty);
				container.__renderDirty = false;
				container.transform.perspectiveProjection = projection;
				Assert.isTrue(container.__renderDirty);
			}
		}
	}
	#end

	@:timeout(5000)
	public function test_stageProjection(async:Async)
	{
		var stage = Lib.current.stage;

		if (stage == null)
		{
			Assert.pass("No stage");
			async.done();
			return;
		}

		// A child of the stage is drawn with the stage's projection, centered at (250, 250), with a focal
		// length measured against the content's width, though the stage's focalLength property measures
		// against 500. AIR 32 gives (300.83099365234375, 177.56231689453125) and (219.944580078125,
		// 129.91688537597656) for content 550 wide.
		var container = new Sprite();
		stage.addChild(container);
		container.x = 20;
		var object = child(container, 300, 150);
		object.z = 200;

		// One that sets its own projection uses it
		var projected = new Sprite();
		stage.addChild(projected);
		project(projected, 300, 100, 100);
		var own = child(projected, 300, 150);
		own.z = 200;

		DisplayObject3DTest.whenDrawn(async, function()
		{
			var width = DisplayObject3DTest.contentSize().x;
			var focalLength = (width / 2) / Math.tan(55 / 2 * Math.PI / 180);
			var scale = focalLength / (focalLength + 200);
			assertPoint(250 + 70 * scale, 250 - 100 * scale, object.local3DToGlobal(new Vector3D(0, 0, 0)), #if flash 0.2 #else 1e-3 #end);
			if (width == 550)
			{
				assertPoint(300.83099365234375, 177.56231689453125, object.local3DToGlobal(new Vector3D(0, 0, 0)));
			}
			assertPoint(219.944580078125, 129.91688537597656, own.local3DToGlobal(new Vector3D(0, 0, 0)));

			stage.removeChild(container);
			stage.removeChild(projected);
		});
	}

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

	private static function assertPoint(x:Float, y:Float, point:Point, ?tolerance:Float, ?pos:haxe.PosInfos):Void
	{
		// Not a default value, which Haxe leaves out on Flash when only `pos` is given
		// AIR rounds to a quarter of a pixel.
		if (tolerance == null) tolerance = #if flash 0.3 #else 0.2 #end;
		Assert.floatEquals(x, point.x, tolerance, null, pos);
		Assert.floatEquals(y, point.y, tolerance, null, pos);
	}

	private static function square(parent:DisplayObjectContainer, x:Float, y:Float, width:Float = 100, height:Float = 100):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, width, height);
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
		// AIR's boxes are in whole pixels
		assertBounds(expected.x, expected.y, expected.width, expected.height, bounds, #if flash 1 #else 1e-6 #end, pos);
	}

	private static function assertMatrix(a:Float, d:Float, matrix:Matrix, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(a, matrix.a, 1e-6, null, pos);
		Assert.floatEquals(0, matrix.b, 0, null, pos);
		Assert.floatEquals(0, matrix.c, 0, null, pos);
		Assert.floatEquals(d, matrix.d, 1e-6, null, pos);
	}

	private static function assertBounds(x:Float, y:Float, width:Float, height:Float, bounds:Rectangle, ?tolerance:Float,
			?pos:haxe.PosInfos):Void
	{
		if (tolerance == null) tolerance = 1;
		Assert.floatEquals(x, bounds.x, tolerance, null, pos);
		Assert.floatEquals(y, bounds.y, tolerance, null, pos);
		Assert.floatEquals(x + width, bounds.right, tolerance, null, pos);
		Assert.floatEquals(y + height, bounds.bottom, tolerance, null, pos);
	}

	private static function assertHit(shape:Bool, box:Bool, object:DisplayObject, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		#if flash
		Assert.equals(shape, object.hitTestPoint(x, y, true), "shape at " + x + ", " + y, pos);
		#else
		// hitTestPoint() needs a stage, so the test calls what it calls
		Assert.equals(shape, @:privateAccess object.__hitTest(x, y, true, null, false, object), "shape at " + x + ", " + y, pos);
		#end
		assertHitBox(box, object, x, y, pos);
	}

	// Whether `object` is hit, by its shape, where the point (x, y) of the plane of `space` is drawn
	private static function assertHitLocal(hit:Bool, object:DisplayObject, space:DisplayObject, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		var point = space.local3DToGlobal(new Vector3D(x, y, 0));
		#if flash
		Assert.equals(hit, object.hitTestPoint(point.x, point.y, true), object.name + " at " + x + ", " + y, pos);
		#else
		Assert.equals(hit, @:privateAccess object.__hitTest(point.x, point.y, true, null, false, object), object.name + " at " + x + ", " + y, pos);
		#end
	}

	private static function assertHitBox(box:Bool, object:DisplayObject, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		#if flash
		Assert.equals(box, object.hitTestPoint(x, y, false), "box at " + x + ", " + y, pos);
		#else
		Assert.equals(box, @:privateAccess object.__hitTest(x, y, false, null, false, object), "box at " + x + ", " + y, pos);
		#end
	}

	private static function assertLocal(x:Float, y:Float, local:Vector3D, ?tolerance:Float, ?pos:haxe.PosInfos):Void
	{
		if (tolerance == null) tolerance = 0.1;
		Assert.floatEquals(x, local.x, tolerance, null, pos);
		Assert.floatEquals(y, local.y, tolerance, null, pos);
		Assert.floatEquals(0, local.z, 1e-9, null, pos);
	}
}

#if !flash
private class PlainContainer extends DisplayObjectContainer
{
	public function new()
	{
		super();
	}
}
#end

package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Tilemap;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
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

		// AIR's globalToLocal3D() gives (-50, 0, 0) there, which no rule explains; OpenFL gives the zero
		// vector, as local3DToGlobal() gives the zero point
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

	public function test_scrollRectIn3D()
	{
		// AIR 32 (air-oracle) draws a 3D object whole, as if it had no scrollRect (pictures\cached in the
		// notes): it moves nothing and clips nothing
		var root = Lib.current;
		rootProjection(450, 275, 200);
		var bitmap = new Bitmap(new BitmapData(100, 100, false, 0xFF0000));
		root.addChild(bitmap);
		bitmap.x = 300;
		bitmap.y = 150;
		bitmap.z = 200;
		var expected = bitmap.local3DToGlobal(new Vector3D(10, 20, 0));
		bitmap.scrollRect = new openfl.geom.Rectangle(50, 50, 20, 20);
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
		inner.scrollRect = new openfl.geom.Rectangle(10, 20, 50, 50);
		point = inner.local3DToGlobal(new Vector3D(20, 40, 0));
		Assert.floatEquals(expected.x, point.x, 1e-9);
		Assert.floatEquals(expected.y, point.y, 1e-9);

		root.removeChild(bitmap);
		root.removeChild(container);
		root.transform.perspectiveProjection = null;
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

	private static function assertBounds(x:Float, y:Float, width:Float, height:Float, bounds:openfl.geom.Rectangle, tolerance:Float = 1,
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

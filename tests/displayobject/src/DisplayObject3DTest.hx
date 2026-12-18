package;

import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's displayobject_z, matrix3d_compose and
// perspective_projection tests, unless a comment says otherwise.
class DisplayObject3DTest extends Test
{
	public function test_z()
	{
		var sprite = new Sprite();

		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		// Setting z, even to 0, makes the object 3D
		sprite.z = 0;
		Assert.equals(0.0, sprite.z);
		Assert.isNull(sprite.transform.matrix);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], sprite.transform.matrix3D);

		sprite.z = 50;
		Assert.equals(50.0, sprite.z);
		Assert.isNull(sprite.transform.matrix);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 50, 1], sprite.transform.matrix3D);

		sprite.z = -50;
		Assert.equals(-50.0, sprite.z);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, -50, 1], sprite.transform.matrix3D);

		sprite.z = 1000000000;
		Assert.equals(1000000000.0, sprite.z);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 1000000000, 1], sprite.transform.matrix3D);

		sprite.z = -1000000000;
		Assert.equals(-1000000000.0, sprite.z);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, -1000000000, 1], sprite.transform.matrix3D);

		sprite.transform.matrix3D = null;
		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.matrix = null;
		Assert.equals(0.0, sprite.z);
		Assert.isNull(sprite.transform.matrix);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], sprite.transform.matrix3D);
	}

	public function test_z_keepsThe2DTransform()
	{
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 3, 4, 5, 6, 7);
		sprite.z = 8;

		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);
		Assert.equals(6.0, sprite.x);
		Assert.equals(7.0, sprite.y);
	}

	public function test_3DProperties()
	{
		// No Flash output sets these on a display object. They are Euler angles, as the
		// documentation of Matrix3D.decompose() says, so the matrix is the one Flash's
		// Matrix3D.recompose() built for translation (1, 2, 3), rotation (4, 5, 6) in radians and
		// scale (7, 8, 9) in matrix3d_compose.
		var sprite = new Sprite();
		sprite.x = 1;
		sprite.y = 2;
		sprite.z = 3;
		sprite.rotationX = 4 * 180 / Math.PI;
		sprite.rotationY = 5 * 180 / Math.PI;
		sprite.rotationZ = 6 * 180 / Math.PI;
		sprite.scaleX = 7;
		sprite.scaleY = 8;
		sprite.scaleZ = 9;

		Assert.isNull(sprite.transform.matrix);
		assertRawDataNear([
			1.9065481424331665, -0.554817259311676, 6.712470054626465, 0,
			4.113384246826172, -6.6430840492248535, -1.7174100875854492, 0,
			7.31962776184082, 4.96370792388916, -1.668725848197937, 0,
			1, 2, 3, 1
		], sprite.transform.matrix3D, 1e-5);

		// Angles read back between -180 and 180
		Assert.floatEquals(-130.8168819476707, sprite.rotationX, 1e-9);
		Assert.floatEquals(-73.52110243458839, sprite.rotationY, 1e-9);
		Assert.floatEquals(-16.225322921506063, sprite.rotationZ, 1e-9);
		Assert.floatEquals(sprite.rotationZ, sprite.rotation, 1e-9);
		Assert.equals(7.0, sprite.scaleX);
		Assert.equals(8.0, sprite.scaleY);
		Assert.equals(9.0, sprite.scaleZ);
	}

	public function test_3DPropertiesMake3D()
	{
		// Each of them makes the object 3D, even set to the value it has
		var sprite = new Sprite();
		sprite.rotationX = 0;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);

		sprite = new Sprite();
		sprite.rotationY = 0;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);

		sprite = new Sprite();
		sprite.rotationZ = 0;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);

		sprite = new Sprite();
		sprite.scaleZ = 1;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);

		// The 2D properties do not
		sprite = new Sprite();
		sprite.rotation = 30;
		sprite.scaleX = 2;
		sprite.scaleY = 3;
		sprite.x = 4;
		sprite.y = 5;
		Assert.notNull(sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.equals(0.0, sprite.rotationX);
		Assert.equals(0.0, sprite.rotationY);
		Assert.equals(30.0, sprite.rotationZ);
		Assert.equals(1.0, sprite.scaleZ);
		Assert.equals(0.0, sprite.z);
	}

	public function test_rotationX()
	{
		// A rotation about x leaves the x axis and turns y toward z, as Matrix3D.recompose() does
		var sprite = new Sprite();
		sprite.rotationX = 30;

		var c = Math.cos(30 * Math.PI / 180);
		var s = Math.sin(30 * Math.PI / 180);
		assertRawDataNear([1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, 0, 0, 0, 1], sprite.transform.matrix3D, 1e-12);
		Assert.equals(30.0, sprite.rotationX);

		// Values outside -180 to 180 are brought into it, the ends themselves are kept
		sprite.rotationX = 390;
		Assert.floatEquals(30, sprite.rotationX, 1e-9);
		sprite.rotationX = -190;
		Assert.floatEquals(170, sprite.rotationX, 1e-9);
		sprite.rotationX = 180;
		Assert.equals(180.0, sprite.rotationX);
		sprite.rotationX = 180.5;
		Assert.floatEquals(-179.5, sprite.rotationX, 1e-9);
		sprite.rotationY = -180;
		Assert.equals(-180.0, sprite.rotationY);
		sprite.rotationY = -180.5;
		Assert.floatEquals(179.5, sprite.rotationY, 1e-9);
	}

	public function test_rotationOf3DObject()
	{
		// rotation is rotationZ once the object is 3D, and keeps it 3D
		var sprite = new Sprite();
		sprite.z = 10;
		sprite.rotation = 90;

		Assert.isNull(sprite.transform.matrix);
		Assert.equals(90.0, sprite.rotationZ);
		assertRawDataNear([0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 10, 1], sprite.transform.matrix3D, 1e-12);
	}

	public function test_matrixDrops3D()
	{
		var sprite = new Sprite();
		sprite.z = 10;
		sprite.rotationX = 20;
		sprite.rotationY = 30;
		sprite.scaleZ = 2;

		sprite.transform.matrix = new Matrix(1, 0, 0, 1, 5, 6);
		assertMatrix(1, 0, 0, 1, 5, 6, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.equals(0.0, sprite.z);
		Assert.equals(0.0, sprite.rotationX);
		Assert.equals(0.0, sprite.rotationY);
		Assert.equals(1.0, sprite.scaleZ);
		Assert.equals(1.0, sprite.scaleY);
	}

	public function test_decompose()
	{
		// Flash's Matrix3D.decompose() of these matrices, in matrix3d_compose: the display object
		// reads its properties the same way. The axes are made perpendicular first, so the skew of
		// the first matrix goes into scaleZ.
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([
			0.49992385506629944, 0, -0.03490481153130531, 0,
			0, 3, 0, 0,
			0.008726202882826328, 0, 1.9996954202651978, 0,
			50, 600, 600, 1
		]));

		Assert.equals(50.0, sprite.x);
		Assert.equals(600.0, sprite.y);
		Assert.equals(600.0, sprite.z);
		Assert.floatEquals(0, sprite.rotationX, 1e-9);
		Assert.floatEquals(0.06970713287591934 * 180 / Math.PI, sprite.rotationY, 1e-5);
		Assert.floatEquals(0, sprite.rotationZ, 1e-9);
		Assert.floatEquals(0.5011408925056458, sprite.scaleX, 1e-6);
		Assert.floatEquals(3, sprite.scaleY, 1e-6);
		Assert.floatEquals(1.9954469203948975, sprite.scaleZ, 1e-6);

		// The matrix of appendRotation(1, (1, 2, 3)), appendTranslation(100, 200, 300),
		// appendScale(0.5, 3, 2)
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([
			0.49992928703689593, 0.04204443987350278, -0.018592133770751383, 0,
			-0.006985648810782548, 2.999673632477981, 0.009459250646385045, 0,
			0.004680670194889717, -0.01379723494315512, 1.9998912108259939, 0,
			50, 600, 600, 1
		]));

		Assert.floatEquals(0.006189380772411823 * 180 / Math.PI, sprite.rotationX, 1e-5);
		Assert.floatEquals(0.03704175353050232 * 180 / Math.PI, sprite.rotationY, 1e-5);
		Assert.floatEquals(0.08390332758426666 * 180 / Math.PI, sprite.rotationZ, 1e-5);
		Assert.floatEquals(0.5020385384559631, sprite.scaleX, 1e-6);
		Assert.floatEquals(2.9897639751434326, sprite.scaleY, 1e-6);
		Assert.floatEquals(1.9986984729766846, sprite.scaleZ, 1e-6);
	}

	public function test_matrix3DChangedInPlace()
	{
		// From the FIXME notes of Ruffle's geom_transform test: the display object's Matrix3D is
		// live, so changing it changes the object, as the usual
		// transform.matrix3D.appendRotation() code expects
		var sprite = new Sprite();
		sprite.z = 0;

		sprite.transform.matrix3D.appendTranslation(10, 20, 30);
		Assert.equals(10.0, sprite.x);
		Assert.equals(20.0, sprite.y);
		Assert.equals(30.0, sprite.z);

		sprite.transform.matrix3D.prependRotation(90, Vector3D.Z_AXIS);
		Assert.floatEquals(90, sprite.rotationZ, 1e-9);
		Assert.floatEquals(90, sprite.rotation, 1e-9);
		Assert.equals(10.0, sprite.x);

		var matrix3D = sprite.transform.matrix3D;
		sprite.x = 40;
		Assert.equals(40.0, matrix3D.rawData[12]);
		sprite.scaleX = 2;
		Assert.floatEquals(0, matrix3D.rawData[0], 1e-12);
		Assert.floatEquals(2, matrix3D.rawData[1], 1e-12);
	}

	public function test_perspectiveProjection_stageAndRoot()
	{
		var stage = Lib.current.stage;

		if (stage == null)
		{
			Assert.pass("No stage");
			return;
		}

		// The stage's projection measures against 500 and is centered at (250, 250)
		var projection = stage.transform.perspectiveProjection;
		Assert.notNull(projection);
		Assert.equals(55.0, projection.fieldOfView);
		assertFloat32(480.24554443359375, projection.focalLength);
		assertPoint(250, 250, projection.projectionCenter);

		// The root's measures against the stage width and is centered on the stage
		var root = Lib.current;
		projection = root.transform.perspectiveProjection;
		Assert.notNull(projection);
		Assert.equals(55.0, projection.fieldOfView);
		assertFloat32(focalLength(55, stage.stageWidth), projection.focalLength);
		assertPoint(stage.stageWidth / 2, stage.stageHeight / 2, projection.projectionCenter);

		// Setting null gives back the default instead of removing it
		var custom = new PerspectiveProjection();
		custom.fieldOfView = 123;

		stage.transform.perspectiveProjection = null;
		Assert.equals(55.0, stage.transform.perspectiveProjection.fieldOfView);
		stage.transform.perspectiveProjection = custom;
		assertDouble(123, stage.transform.perspectiveProjection.fieldOfView);
		assertFloat32(135.73892211914063, stage.transform.perspectiveProjection.focalLength);
		stage.transform.perspectiveProjection = null;
		Assert.equals(55.0, stage.transform.perspectiveProjection.fieldOfView);
		assertFloat32(480.24554443359375, stage.transform.perspectiveProjection.focalLength);

		root.transform.perspectiveProjection = null;
		Assert.equals(55.0, root.transform.perspectiveProjection.fieldOfView);
		root.transform.perspectiveProjection = custom;
		assertDouble(123, root.transform.perspectiveProjection.fieldOfView);
		assertFloat32(focalLength(123, stage.stageWidth), root.transform.perspectiveProjection.focalLength);
		assertPoint(250, 250, root.transform.perspectiveProjection.projectionCenter);
		root.transform.perspectiveProjection = null;
		Assert.equals(55.0, root.transform.perspectiveProjection.fieldOfView);
		assertPoint(stage.stageWidth / 2, stage.stageHeight / 2, root.transform.perspectiveProjection.projectionCenter);
	}

	public function test_local3DToGlobal()
	{
		// No Flash output covers this. The model: the eye is focalLength in front of the projection
		// center, so a point at z = 0 stays where it is and one at z = focalLength is drawn halfway
		// to the center.
		var container = new Sprite();
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.transform.perspectiveProjection.projectionCenter = new Point(100, 100);
		var focalLength = container.transform.perspectiveProjection.focalLength;

		var sprite = new Sprite();
		container.addChild(sprite);
		sprite.x = 300;
		sprite.y = 50;

		assertPoint(300, 50, sprite.local3DToGlobal(new Vector3D(0, 0, 0)));
		assertPointNear(200, 75, sprite.local3DToGlobal(new Vector3D(0, 0, focalLength)), 1e-9);

		sprite.z = focalLength;
		assertPointNear(200, 75, sprite.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-9);
		assertPointNear(205, 80, sprite.local3DToGlobal(new Vector3D(10, 10, 0)), 1e-9);

		// The container's own 2D transform applies after the projection
		container.x = 1000;
		assertPointNear(1205, 80, sprite.local3DToGlobal(new Vector3D(10, 10, 0)), 1e-9);
	}

	public function test_globalToLocal3D()
	{
		// No Flash output covers this; it must undo local3DToGlobal() on the object's own plane
		var container = new Sprite();
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.x = 20;

		var sprite = new Sprite();
		container.addChild(sprite);
		sprite.x = 100;
		sprite.y = 50;
		sprite.z = 200;
		sprite.rotationY = 30;
		sprite.rotationX = -20;

		var global = sprite.local3DToGlobal(new Vector3D(10, 20, 0));
		var local = sprite.globalToLocal3D(global);
		Assert.floatEquals(10, local.x, 1e-6);
		Assert.floatEquals(20, local.y, 1e-6);
		Assert.floatEquals(0, local.z, 1e-9);

		// A 2D object gives what globalToLocal() gives
		var flat = new Sprite();
		container.addChild(flat);
		flat.x = 7;
		flat.rotation = 90;
		var point = new Point(30, 40);
		var expected = flat.globalToLocal(point);
		local = flat.globalToLocal3D(point);
		Assert.floatEquals(expected.x, local.x, 1e-9);
		Assert.floatEquals(expected.y, local.y, 1e-9);
	}

	private static function focalLength(fieldOfView:Float, width:Float):Float
	{
		return (width / 2) / Math.tan(fieldOfView * Math.PI / 360);
	}

	private static function assertFloat32(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1.2e-7, null, pos);
	}

	private static function assertDouble(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1e-13, null, pos);
	}

	private static function assertMatrix(a:Float, b:Float, c:Float, d:Float, tx:Float, ty:Float, matrix:Matrix, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix, null, pos);
		if (matrix == null) return;
		Assert.equals(a, matrix.a, "a", pos);
		Assert.equals(b, matrix.b, "b", pos);
		Assert.equals(c, matrix.c, "c", pos);
		Assert.equals(d, matrix.d, "d", pos);
		Assert.equals(tx, matrix.tx, "tx", pos);
		Assert.equals(ty, matrix.ty, "ty", pos);
	}

	private static function assertPoint(x:Float, y:Float, point:Point, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(x, point.x, null, pos);
		Assert.equals(y, point.y, null, pos);
	}

	private static function assertPointNear(x:Float, y:Float, point:Point, tolerance:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(x, point.x, tolerance, null, pos);
		Assert.floatEquals(y, point.y, tolerance, null, pos);
	}

	// Flash keeps Matrix3D values as 32-bit floats, so they are compared within a 32-bit step
	private static function assertRawData(expected:Array<Float>, matrix3D:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix3D, null, pos);
		if (matrix3D == null) return;
		var rawData = matrix3D.rawData;
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], rawData[i], Math.abs(expected[i]) * 1.2e-7 + 1e-12, "rawData[" + i + "]", pos);
		}
	}

	private static function assertRawDataNear(expected:Array<Float>, matrix3D:Matrix3D, tolerance:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix3D, null, pos);
		if (matrix3D == null) return;
		var rawData = matrix3D.rawData;
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], rawData[i], tolerance, "rawData[" + i + "]", pos);
		}
	}
}

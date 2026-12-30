package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.text.TextField;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's displayobject_z, matrix3d_compose and
// perspective_projection tests, unless a comment says otherwise. All of them run on AIR too, which keeps
// matrices and what it reads from them in 32-bit floats.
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

		// Angles read back as they were set (AIR 32)
		Assert.equals(4 * 180 / Math.PI, sprite.rotationX);
		Assert.equals(5 * 180 / Math.PI, sprite.rotationY);
		Assert.equals(6 * 180 / Math.PI, sprite.rotationZ);
		Assert.equals(sprite.rotationZ, sprite.rotation);
		Assert.equals(7.0, sprite.scaleX);
		Assert.equals(8.0, sprite.scaleY);
		Assert.equals(9.0, sprite.scaleZ);
	}

	public function test_3DPropertiesMake3D()
	{
		// Each of them makes the object 3D, even set to the value it has; AIR 32 gives this for rotationZ too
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

		// The 2D properties do not, and rotation is not rotationZ on a 2D object (AIR 32)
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
		Assert.equals(0.0, sprite.rotationZ);
		Assert.equals(30.0, sprite.rotation);
		Assert.equals(1.0, sprite.scaleZ);
		Assert.equals(0.0, sprite.z);
	}


	public function test_rotationX()
	{
		// A rotation about x leaves the x axis and turns y toward z, as Matrix3D.recompose() does. AIR 32
		// gives 0.8660253882408142 for the cosine: it takes sines and cosines as 32-bit floats.
		var sprite = new Sprite();
		sprite.rotationX = 30;

		var c = 0.8660253882408142;
		var s = 0.5;
		assertRawDataNear([1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, 0, 0, 0, 1], sprite.transform.matrix3D, 1e-8);
		Assert.equals(30.0, sprite.rotationX);
	}

	public function test_anglesAreKeptAsSet()
	{
		// AIR 32 gives these: a 3D object keeps the angle set, past a full turn too, and drawn it is the same turn
		var sprite = new Sprite();
		sprite.rotationX = 390;
		sprite.rotationY = -190;
		sprite.rotationZ = -500;
		Assert.equals(390.0, sprite.rotationX);
		Assert.equals(-190.0, sprite.rotationY);
		Assert.equals(-500.0, sprite.rotationZ);
		Assert.equals(-500.0, sprite.rotation);

		var same = new Sprite();
		same.rotationX = 30;
		same.rotationY = 170;
		same.rotationZ = -140;
		assertRawDataNear([for (value in same.transform.matrix3D.rawData) value], sprite.transform.matrix3D, 1e-6);

		// rotation sets rotationZ, and is kept too
		sprite.rotation = 1000;
		Assert.equals(1000.0, sprite.rotation);
		Assert.equals(1000.0, sprite.rotationZ);

		// Moving and scaling the object keep them
		sprite.x = 1;
		sprite.y = 2;
		sprite.z = 3;
		sprite.scaleX = 2;
		sprite.scaleY = 3;
		sprite.scaleZ = 4;
		Assert.equals(390.0, sprite.rotationX);
		Assert.equals(-190.0, sprite.rotationY);
		Assert.equals(1000.0, sprite.rotationZ);

		// The matrix it has, set again, changes nothing
		sprite.transform.matrix3D = sprite.transform.matrix3D;
		Assert.equals(390.0, sprite.rotationX);

		// A change made through the matrix reads them back from it, between -180 and 180
		sprite = new Sprite();
		sprite.rotationX = 390;
		sprite.transform.matrix3D.appendTranslation(5, 0, 0);
		Assert.floatEquals(30, sprite.rotationX, 1e-5);
		Assert.equals(5.0, sprite.x);

		// So does another matrix
		sprite.rotationZ = 730;
		sprite.transform.matrix3D = sprite.transform.matrix3D.clone();
		Assert.floatEquals(30, sprite.rotationX, 1e-4);
		Assert.floatEquals(10, sprite.rotationZ, 1e-4);
		Assert.floatEquals(10, sprite.rotation, 1e-4);

		// And the transform of another object
		var other = new Sprite();
		sprite.rotationX = 390;
		other.transform = sprite.transform;
		Assert.floatEquals(30, other.rotationX, 1e-5);
		Assert.equals(390.0, sprite.rotationX);

		// Back in 2D, there are none
		sprite.transform.matrix = new Matrix();
		Assert.equals(0.0, sprite.rotationX);
		Assert.equals(0.0, sprite.rotationZ);
		Assert.equals(0.0, sprite.rotation);
	}

	public function test_oddAnglesAndScales()
	{
		// AIR 32 gives these. NaN as an angle is 0
		var sprite = new Sprite();
		sprite.rotationX = 10;
		sprite.rotationX = Math.NaN;
		Assert.equals(0.0, sprite.rotationX);
		sprite.rotationY = 10;
		sprite.rotationY = Math.NaN;
		Assert.equals(0.0, sprite.rotationY);
		sprite.rotationZ = 10;
		sprite.rotationZ = Math.NaN;
		Assert.equals(0.0, sprite.rotationZ);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], sprite.transform.matrix3D);

		// Infinity is kept, though the matrix holds no number then
		sprite.rotationY = Math.POSITIVE_INFINITY;
		Assert.equals(Math.POSITIVE_INFINITY, sprite.rotationY);
		Assert.isTrue(Math.isNaN(sprite.transform.matrix3D.rawData[0]));
		Assert.equals(Math.POSITIVE_INFINITY, sprite.rotationY);
		Assert.equals(1.0, sprite.scaleX);
		sprite.rotationY = 90;
		Assert.equals(90.0, sprite.rotationY);
		#if !flash
		// The next angle mends it in OpenFL, not in AIR
		Assert.floatEquals(-1, sprite.transform.matrix3D.rawData[2], 1e-7);
		#end

		// A change of the matrix does in AIR too
		sprite.rotationY = Math.POSITIVE_INFINITY;
		sprite.transform.matrix3D.identity();
		Assert.equals(0.0, sprite.rotationY);

		// A scale of 0 or NaN, or one nearer to 0 than this, becomes a tiny one, so that the matrix has an
		// inverse
		var tiny = 1.175494351e-36;

		for (value in [0.0, Math.NaN, 1e-37, -1e-37])
		{
			sprite = new Sprite();
			sprite.z = 0;
			sprite.scaleX = value;
			sprite.scaleY = value;
			sprite.scaleZ = value;
			Assert.floatEquals(1, sprite.scaleX / tiny, 1e-7);
			Assert.floatEquals(1, sprite.scaleY / tiny, 1e-7);
			Assert.floatEquals(1, sprite.scaleZ / tiny, 1e-7);
			var rawData = sprite.transform.matrix3D.rawData;
			Assert.floatEquals(1, rawData[0] / tiny, 1e-6);
			Assert.floatEquals(1, rawData[5] / tiny, 1e-6);
			Assert.floatEquals(1, rawData[10] / tiny, 1e-6);
		}

		for (value in [1.2e-36, -1.2e-36, -tiny, -2.0])
		{
			sprite.scaleX = value;
			sprite.scaleY = value;
			sprite.scaleZ = value;
			Assert.equals(value, sprite.scaleX);
			Assert.equals(value, sprite.scaleY);
			Assert.equals(value, sprite.scaleZ);
		}

		// A 2D object keeps a scale of 0
		sprite = new Sprite();
		sprite.scaleX = 0;
		Assert.equals(0.0, sprite.scaleX);
	}

	public function test_2DPropertiesReadBackIn3D()
	{
		// AIR 32 gives these: made 3D, a 2D object keeps its matrix, and its properties are read from it. A
		// negative scaleY is a half turn about x with a negative scaleZ, and then scaleZ is set.
		var sprite = new Sprite();
		sprite.rotation = 30;
		sprite.scaleX = 2;
		sprite.scaleY = -3;
		sprite.scaleZ = 1;
		Assert.floatEquals(180, Math.abs(sprite.rotationX), 1e-4);
		Assert.floatEquals(0, sprite.rotationY, 1e-4);
		Assert.floatEquals(30, sprite.rotation, 1e-4);
		Assert.floatEquals(30, sprite.rotationZ, 1e-4);
		Assert.floatEquals(2, sprite.scaleX, 1e-5);
		Assert.floatEquals(3, sprite.scaleY, 1e-5);
		Assert.equals(1.0, sprite.scaleZ);

		// Without scaleZ, by transform.matrix = null
		sprite = new Sprite();
		sprite.rotation = 30;
		sprite.scaleX = 2;
		sprite.scaleY = -3;
		sprite.transform.matrix = null;
		Assert.floatEquals(180, Math.abs(sprite.rotationX), 1e-4);
		Assert.floatEquals(3, sprite.scaleY, 1e-5);
		Assert.equals(-1.0, sprite.scaleZ);

		// A skew goes into the scales
		sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 3, 4, 5, 6, 7);
		sprite.z = 0;
		Assert.floatEquals(3.605551242828369, sprite.scaleX, 1e-6);
		Assert.floatEquals(0.5547003746032715, sprite.scaleY, 1e-6);
		Assert.equals(-1.0, sprite.scaleZ);

		// The rotation set in 3D takes the place of the 2D one
		sprite = new Sprite();
		sprite.rotation = 30;
		sprite.scaleX = 2;
		sprite.scaleY = 3;
		sprite.rotationZ = 40;
		Assert.equals(40.0, sprite.rotation);
		assertRawDataNear([
			1.5320919752120972, 1.2855777740478516, 0, 0,
			-1.9283668994903564, 2.29813814163208, 0, 0,
			0, 0, 1, 0,
			0, 0, 0, 1
		], sprite.transform.matrix3D, 1e-5);
	}


	public function test_rotationOf3DObject()
	{
		// rotation is rotationZ once the object is 3D, and keeps it 3D
		var sprite = new Sprite();
		sprite.z = 10;
		sprite.rotation = 90;

		Assert.isNull(sprite.transform.matrix);
		Assert.equals(90.0, sprite.rotationZ);
		assertRawDataNear([0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 10, 1], sprite.transform.matrix3D, 1e-7);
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
		Assert.floatEquals(90, sprite.rotationZ, 1e-5);
		Assert.floatEquals(90, sprite.rotation, 1e-5);
		Assert.equals(10.0, sprite.x);

		var matrix3D = sprite.transform.matrix3D;
		sprite.x = 40;
		Assert.equals(40.0, matrix3D.rawData[12]);
		sprite.scaleX = 2;
		Assert.floatEquals(0, matrix3D.rawData[0], 1e-6);
		Assert.floatEquals(2, matrix3D.rawData[1], 1e-6);
	}

	@:timeout(5000)
	public function test_perspectiveProjection_stageAndRoot(async:Async)
	{
		var stage = Lib.current.stage;

		if (stage == null)
		{
			Assert.pass("No stage");
			async.done();
			return;
		}

		whenDrawn(async, function()
		{
			// The stage's projection measures against 500 and is centered at (250, 250)
			var projection = stage.transform.perspectiveProjection;
			Assert.notNull(projection);
			Assert.equals(55.0, projection.fieldOfView);
			assertFloat32(480.24554443359375, projection.focalLength);
			assertPoint(250, 250, projection.projectionCenter);

			// The root's measures against the content's width, which AIR 32 takes from the SWF file, not from the
			// window, and is centered in the content
			var root = Lib.current;
			var size = contentSize();
			var width = size.x;
			var height = size.y;
			projection = root.transform.perspectiveProjection;
			Assert.notNull(projection);
			Assert.equals(55.0, projection.fieldOfView);
			assertFloat32(focalLength(55, width), projection.focalLength);
			assertPoint(width / 2, height / 2, projection.projectionCenter);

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
			assertFloat32(focalLength(123, width), root.transform.perspectiveProjection.focalLength);
			assertPoint(250, 250, root.transform.perspectiveProjection.projectionCenter);
			root.transform.perspectiveProjection = null;
			Assert.equals(55.0, root.transform.perspectiveProjection.fieldOfView);
			assertPoint(width / 2, height / 2, root.transform.perspectiveProjection.projectionCenter);
		});
	}

	@:timeout(5000)
	public function test_local3DToGlobal(async:Async)
	{
		// AIR 32 gives these once it has drawn the scene, within the 0.14 pixels its values are rounded by.
		// The eye is focalLength in front of the projection center, so a point at z = 0 stays where it is
		// and one at z = focalLength is drawn halfway to the center.
		var container = new Sprite();
		Lib.current.addChild(container);
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.transform.perspectiveProjection.projectionCenter = new Point(100, 100);
		var focalLength = container.transform.perspectiveProjection.focalLength;

		var sprite = new Sprite();
		container.addChild(sprite);
		sprite.x = 300;
		sprite.y = 50;

		var deep = new Sprite();
		container.addChild(deep);
		deep.x = 300;
		deep.y = 50;
		deep.z = focalLength;

		// The container's own 2D transform applies after the projection
		var moved = new Sprite();
		Lib.current.addChild(moved);
		moved.transform.perspectiveProjection = container.transform.perspectiveProjection;
		moved.x = 100;
		var inside = new Sprite();
		moved.addChild(inside);
		inside.x = 300;
		inside.y = 50;
		inside.z = focalLength;

		whenDrawn(async, function()
		{
			assertPointNear(300, 50, sprite.local3DToGlobal(new Vector3D(0, 0, 0)), DRAWN);
			assertPointNear(200, 75, sprite.local3DToGlobal(new Vector3D(0, 0, focalLength)), DRAWN);
			assertPointNear(200, 75, deep.local3DToGlobal(new Vector3D(0, 0, 0)), DRAWN);
			assertPointNear(205, 80, deep.local3DToGlobal(new Vector3D(10, 10, 0)), DRAWN);
			assertPointNear(305, 80, inside.local3DToGlobal(new Vector3D(10, 10, 0)), DRAWN);
			Lib.current.removeChild(container);
			Lib.current.removeChild(moved);
		});
	}

	@:timeout(5000)
	public function test_globalToLocal3D(async:Async)
	{
		// It undoes local3DToGlobal() on the object's own plane, in AIR 32 too once the scene is drawn, but
		// for the rounding of both there
		var container = new Sprite();
		Lib.current.addChild(container);
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.x = 20;

		var sprite = new Sprite();
		container.addChild(sprite);
		sprite.x = 100;
		sprite.y = 50;
		sprite.z = 200;
		sprite.rotationY = 30;
		sprite.rotationX = -20;

		// A 2D object gives what globalToLocal() gives
		var flat = new Sprite();
		container.addChild(flat);
		flat.x = 7;
		flat.rotation = 90;

		whenDrawn(async, function()
		{
			var global = sprite.local3DToGlobal(new Vector3D(10, 20, 0));
			var local = sprite.globalToLocal3D(global);
			Assert.floatEquals(10, local.x, #if flash 0.3 #else 1e-6 #end);
			Assert.floatEquals(20, local.y, #if flash 0.3 #else 1e-6 #end);
			Assert.floatEquals(0, local.z, #if flash 0.05 #else 1e-9 #end);

			#if !flash
			// AIR throws ArgumentError #2004 for a 2D object with nothing drawn in it
			var point = new Point(30, 40);
			var expected = flat.globalToLocal(point);
			local = flat.globalToLocal3D(point);
			assertPointNear(expected.x, expected.y, new Point(local.x, local.y), DRAWN);
			#end
			Lib.current.removeChild(container);
		});
	}

	// OpenFL's own values: AIR's come from memory it has not set, or it throws
	#if !flash
	public function test_globalToLocal3D_degenerate()
	{
		// A scale of 0 leaves no plane to meet: the zero vector
		var parent = new Sprite();
		parent.transform.perspectiveProjection = new PerspectiveProjection();
		var sprite = new Sprite();
		parent.addChild(sprite);
		sprite.scaleX = 0;
		var local = sprite.globalToLocal3D(new Point(15, 27));
		Assert.equals(0.0, local.x);
		Assert.equals(0.0, local.y);
		Assert.equals(0.0, local.z);

		// A plane seen edge on, here turned 90 degrees about y, with the line of sight through the
		// projection center along it: it never meets the plane, and the point straight under the
		// screen point is returned
		var container = new Sprite();
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.transform.perspectiveProjection.projectionCenter = new Point(100, 100);
		var edgeOn = new Sprite();
		container.addChild(edgeOn);
		edgeOn.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, -1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 100, 50, 30, 1]));

		local = edgeOn.globalToLocal3D(new Point(100, 70));
		Assert.floatEquals(30, local.x, 1e-9);
		Assert.floatEquals(20, local.y, 1e-9);
		Assert.equals(0.0, local.z);

		// One pixel aside, the line of sight meets the plane
		local = edgeOn.globalToLocal3D(new Point(101, 70));
		Assert.isFalse(local.x == 30 && local.y == 20);
		Assert.isFalse(Math.isNaN(local.x));
	}

	#end

	@:timeout(5000)
	public function test_projectionContainer(async:Async)
	{
		// The projection is the nearest ancestor's that sets one, past ancestors that do not, in AIR 32 too
		var top = new Sprite();
		Lib.current.addChild(top);
		top.transform.perspectiveProjection = new PerspectiveProjection();
		top.transform.perspectiveProjection.projectionCenter = new Point(100, 100);
		var focalLength = top.transform.perspectiveProjection.focalLength;

		var middle = new Sprite();
		top.addChild(middle);
		var sprite = new Sprite();
		middle.addChild(sprite);
		sprite.x = 300;
		sprite.y = 50;
		sprite.z = focalLength;

		whenDrawn(async, function()
		{
			assertPointNear(200, 75, sprite.local3DToGlobal(new Vector3D(0, 0, 0)), DRAWN);
			Lib.current.removeChild(top);
		});
	}

	@:timeout(5000)
	public function test_projectionOfTheRoot(async:Async)
	{
		var root = Lib.current;

		// Below the root, the root's own 2D transform applies after the projection
		var child = new Sprite();
		root.addChild(child);
		child.x = 10;
		child.y = 20;
		root.x = 100;

		whenDrawn(async, function()
		{
			assertPointNear(110, 20, child.local3DToGlobal(new Vector3D(0, 0, 0)), DRAWN);
			root.x = 0;
			root.removeChild(child);

			var size = contentSize();
			var width = size.x;
			var height = size.y;

			// The root has a projection of its own, centered in the content, or at (250, 250) with no window
			var projection = root.transform.perspectiveProjection;
			Assert.notNull(projection);
			Assert.equals(55.0, projection.fieldOfView);
			assertFloat32(focalLength(55, width), projection.focalLength);
			assertPoint(width / 2, height / 2, projection.projectionCenter);

			// Changes made through what it returns are kept
			root.transform.perspectiveProjection.fieldOfView = 100;
			assertDouble(100, root.transform.perspectiveProjection.fieldOfView);
			root.transform.perspectiveProjection = null;
			root.transform.perspectiveProjection.focalLength = 300;
			assertFloat32(300, root.transform.perspectiveProjection.focalLength);
			root.transform.perspectiveProjection = null;
			root.transform.perspectiveProjection.projectionCenter = new Point(0, 0);
			assertPoint(0, 0, root.transform.perspectiveProjection.projectionCenter);
			root.transform.perspectiveProjection = null;
		});
	}

	public function test_decompose_frames()
	{
		// AIR 32 gives these. A matrix built from the properties, with the z column skewed toward x and y, reads
		// back as those properties: the skew leaves with the perpendicular axes, and rotationY comes back
		// between -90 and 90. The second one is mirrored, which goes into scaleZ.
		var sprite = new Sprite();

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([
			-2.2632195202064667, -1.8990666646784669, 0.5209445330007908, 0,
			-1.3507271181623166, 2.074586522387712, 1.69458756439087, 0,
			-3.6336559059201656, -2.6746238999818126, 0.3780631574453869, 0,
			10, 20, 30, 1
		]));
		assert3DProperties(145, -10, -140, 3, 3, 0.5, sprite);

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([
			1.3420201433256687, -0.9396926207859083, 1.147152872702092, 0,
			0.27474730998635655, 1.6779550424878513, 1.0530815690367263, 0,
			-0.028785630170321652, 3.2180080752401055, 0.5775771941352676, 0,
			10, 20, 30, 1
		]));
		assert3DProperties(40, -35, -35, 2, 2, -0.5, sprite);

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([
			1.4488887394336016, -0.38822856765378133, 2.598076211353316, 0,
			1.3836363806882719, 1.3253529483494932, -0.5735764363510458, 0,
			0.9377305600031407, 2.589786663588399, -2.2144223702663104, 0,
			10, 20, 30, 1
		]));
		assert3DProperties(-35, -60, -15, 3, 2, 0.5, sprite);
	}

	public function test_decompose_lookingAlongX()
	{
		// With the x axis along z, rotationX and rotationZ cannot be told apart. AIR 32 reads both as 0
		// from these matrices, so the turn about z is lost once a property is set.
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, 1, 0, -0.6, 0.8, 0, 0, -0.8, -0.6, 0, 0, 0, 0, 0, 1]));
		assert3DProperties(0, -90, 0, 1, 1, 1, sprite);
		assertRawData([0.0, 0, 1, 0, -0.6, 0.8, 0, 0, -0.8, -0.6, 0, 0, 0, 0, 0, 1], sprite.transform.matrix3D);

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, -1, 0, 0.6, 0.8, 0, 0, 0.8, -0.6, 0, 0, 0, 0, 0, 1]));
		assert3DProperties(0, 90, 0, 1, 1, 1, sprite);

		// Built from the properties, the cosine of 90 degrees is a little under 0, a 32-bit float, so AIR
		// reads the other angles half a turn away after a change of the matrix
		sprite = new Sprite();
		sprite.rotationY = 90;
		sprite.rotationX = 20;
		sprite.rotationZ = 10;
		sprite.transform.matrix3D.appendTranslation(1, 0, 0);
		Assert.floatEquals(-160, sprite.rotationX, 1);
		Assert.floatEquals(90, sprite.rotationY, 1e-4);
		Assert.floatEquals(-170, sprite.rotationZ, 1);
	}



	public function test_matrix3DWithoutInverse()
	{
		// AIR 32 gives these
		var sprite = new Sprite();
		#if flash
		// A matrix with no inverse is refused, and the object stays as it is
		sprite.rotationX = 380;
		assertInvalidMatrix(sprite, [0, 0, 0, 0, 0, 2, 0, 0, 1, 2, 2, 0, 0, 0, 0, 1]);
		assertInvalidMatrix(sprite, [1, 0, 0, 0, 0, 2, 0, 0, 0, 4, 0, 0, 0, 0, 0, 1]);
		// In 32-bit floats its determinant is 0
		assertInvalidMatrix(sprite, [1e-24, 0, 0, 0, 0, 1e-24, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		Assert.equals(380.0, sprite.rotationX);
		#end

		// A tiny scale is still a scale
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1e-12, 0, 0, 0, 0, 2, 0, 0, 0, 0, 3, 0, 0, 0, 0, 1]));
		Assert.floatEquals(1e-12, sprite.scaleX, 1e-18);
		Assert.equals(2.0, sprite.scaleY);
		Assert.equals(3.0, sprite.scaleZ);
		Assert.equals(0.0, sprite.rotationX);
		Assert.equals(0.0, sprite.rotationZ);

		// Its own matrix can still become one. The matrix stays, and the properties read their defaults, but
		// for x, y and z
		sprite = new Sprite();
		sprite.rotationX = 30;
		sprite.rotationZ = 20;
		sprite.scaleY = 2;
		var singular:Array<Float> = [0, 0, 0, 0, 0, 2, 0, 0, 1, 2, 2, 0, 7, 8, 9, 1];
		sprite.transform.matrix3D.copyFrom(new Matrix3D(Vector.ofArray(singular)));
		assert3DProperties(0, 0, 0, 1, 1, 1, sprite);
		Assert.equals(7.0, sprite.x);
		Assert.equals(8.0, sprite.y);
		Assert.equals(9.0, sprite.z);
		assertRawData(singular, sprite.transform.matrix3D);
		sprite.x = 4;
		singular[12] = 4;
		assertRawData(singular, sprite.transform.matrix3D);

		// A 2D object with a scale of 0 made 3D has one too
		sprite = new Sprite();
		sprite.rotation = 30;
		sprite.scaleX = 0;
		sprite.z = 5;
		assert3DProperties(0, 0, 0, 1, 1, 1, sprite);
		Assert.equals(0.0, sprite.transform.matrix3D.rawData[0]);
	}

	#if !flash
	public function test_setMatrix3DWithoutInverse()
	{
		// Flash refuses these. OpenFL takes them, as it always has: a scale of 0 is one that a program may
		// grow from, and the properties read what the matrix still says of them
		var sprite = drawnSquare(0, 0, 0);
		var point = new Point(30, 40);
		var hits = function(x:Float, y:Float, shape:Bool) return HitTest.test(sprite, x, y, shape);

		// Nothing of its width is left
		sprite.transform.matrix3D = scaled(0, 2, 3, 7, 8, 9);
		assert3DProperties(0, 0, 0, 0, 2, 3, sprite);
		Assert.equals(7.0, sprite.x);
		Assert.equals(8.0, sprite.y);
		Assert.equals(9.0, sprite.z);
		Assert.equals(0.0, sprite.width);
		Assert.isFalse(hits(7, 20, false));
		Assert.isFalse(hits(7, 20, true));
		assertPoint(-7, -8, sprite.globalToLocal(point));
		Assert.isFalse(Math.isNaN(sprite.localToGlobal(point).x));
		Assert.isFalse(Math.isNaN(sprite.local3DToGlobal(new Vector3D(1, 2, 3)).x));
		Assert.isNull(sprite.transform.matrix);

		// Nor of its height
		sprite.transform.matrix3D = scaled(2, 0, 3);
		assert3DProperties(0, 0, 0, 2, 0, 3, sprite);
		Assert.equals(0.0, sprite.height);
		Assert.isFalse(hits(20, 1, false));
		Assert.isFalse(hits(20, 1, true));

		// Nor of either
		sprite.transform.matrix3D = scaled(0, 0, 1);
		assert3DProperties(0, 0, 0, 0, 0, 1, sprite);
		sprite.transform.matrix3D = scaled(0, 0, 0);
		assert3DProperties(0, 0, 0, 0, 0, 0, sprite);
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([for (i in 0...16) 0.0]));
		assert3DProperties(0, 0, 0, 0, 0, 0, sprite);

		// It grows back
		sprite.transform.matrix3D = scaled(0.5, 0.5, 1);
		assert3DProperties(0, 0, 0, 0.5, 0.5, 1, sprite);
		Assert.isTrue(hits(20, 20, true));
		Assert.isFalse(hits(60, 20, true));
		sprite.transform.matrix3D = scaled(0, 0, 0);
		sprite.scaleX = 1;
		sprite.scaleY = 1;
		sprite.scaleZ = 1;
		Assert.isTrue(hits(60, 20, true));

		// With no depth it is still drawn, and hit
		sprite.transform.matrix3D = scaled(1, 1, 0);
		assert3DProperties(0, 0, 0, 1, 1, 0, sprite);
		Assert.floatEquals(100, sprite.width, 0.1);
		Assert.isTrue(hits(60, 20, false));
		Assert.isTrue(hits(60, 20, true));
		Assert.isFalse(hits(160, 20, true));
		var local = sprite.globalToLocal3D(point);
		Assert.floatEquals(30, local.x, 1e-6);
		Assert.floatEquals(40, local.y, 1e-6);
		Assert.floatEquals(0, local.z, 1e-6);

		// Skewed, (x, y) is drawn at (x + y, y)
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1]));
		local = sprite.globalToLocal3D(point);
		Assert.floatEquals(-10, local.x, 1e-6);
		Assert.floatEquals(40, local.y, 1e-6);
		Assert.isFalse(hits(30, 40, true));
		Assert.isTrue(hits(130, 40, true));

		Lib.current.removeChild(sprite);
	}

	public function test_setMatrix3DWithoutInverse_angles()
	{
		// The angles of the axes that still have a length can be read
		for (scale in [[0.0, 1, 1], [1.0, 0, 1], [1.0, 1, 0]])
		{
			var matrix = new Matrix3D();
			matrix.appendScale(scale[0], scale[1], scale[2]);
			matrix.appendRotation(20, Vector3D.X_AXIS);
			matrix.appendRotation(30, Vector3D.Y_AXIS);
			matrix.appendRotation(40, Vector3D.Z_AXIS);

			var sprite = new Sprite();
			sprite.transform.matrix3D = matrix;
			assert3DProperties(20, 30, 40, scale[0], scale[1], scale[2], sprite);

			// Setting one builds the matrix again from them
			sprite.scaleX = 2;
			sprite.scaleY = 2;
			sprite.scaleZ = 2;
			assert3DProperties(20, 30, 40, 2, 2, 2, sprite);
		}

		// One axis alone says only where it points
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1]));
		Assert.floatEquals(3, sprite.scaleX, 1e-6);
		Assert.equals(0.0, sprite.scaleY);
		Assert.equals(0.0, sprite.scaleZ);
		Assert.floatEquals(90, sprite.rotationZ, 1e-4);

		// Another object's transform with one gives the same
		var other = new Sprite();
		other.transform = sprite.transform;
		Assert.floatEquals(3, other.scaleX, 1e-6);
		Assert.equals(0.0, other.scaleY);

		// The y axis alone
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, 0, 0, -3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1]));
		Assert.equals(0.0, sprite.scaleX);
		Assert.floatEquals(3, sprite.scaleY, 1e-6);
		Assert.equals(0.0, sprite.scaleZ);
		Assert.floatEquals(90, sprite.rotationZ, 1e-4);

		// With no depth, a plane that shows its back
		var turned = scaled(1, 1, 0);
		turned.appendRotation(120, Vector3D.X_AXIS);
		turned.appendRotation(30, Vector3D.Y_AXIS);
		turned.appendRotation(40, Vector3D.Z_AXIS);
		sprite.transform.matrix3D = turned;
		assert3DProperties(120, 30, 40, 1, 1, 0, sprite);

		// and ones of which only the edge is seen
		for (angles in [[90, 37], [0, 90], [180, -90]])
		{
			turned = scaled(1, 2, 0);
			turned.appendRotation(angles[0], Vector3D.X_AXIS);
			turned.appendRotation(angles[1], Vector3D.Y_AXIS);
			turned.appendRotation(25, Vector3D.Z_AXIS);
			sprite.transform.matrix3D = turned;
			assert3DProperties(angles[0], angles[1], 25, 1, 2, 0, sprite);
		}

		// Of axes that are skewed, the first one that is left keeps its direction, as in a matrix that has an
		// inverse
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1]));
		Assert.floatEquals(0, sprite.rotationX, 1e-4);
		Assert.floatEquals(0, sprite.rotationZ, 1e-4);
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1]));
		Assert.floatEquals(0, sprite.rotationX, 1e-4);
		Assert.floatEquals(0, sprite.rotationZ, 1e-4);

		// The matrix the object has, set again after a change in place
		var matrix = new Matrix3D();
		sprite.transform.matrix3D = matrix;
		matrix.appendScale(0, 1, 1);
		sprite.transform.matrix3D = matrix;
		assert3DProperties(0, 0, 0, 0, 1, 1, sprite);
	}
	#end

	public function test_nearlyOneScales()
	{
		// AIR 32 reads a scale less than 0.001 away from 1 as 1, and leaves the matrix alone
		for (value in [0.999, 0.9995, 1.0001, 1.0006])
		{
			var sprite = new Sprite();
			sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([value, 0, 0, 0, 0, value, 0, 0, 0, 0, -value, 0, 0, 0, 0, 1]));
			Assert.equals(1.0, sprite.scaleX);
			Assert.equals(1.0, sprite.scaleY);
			Assert.equals(-1.0, sprite.scaleZ);
			Assert.floatEquals(value, sprite.transform.matrix3D.rawData[0], 1e-7);
		}

		for (value in [0.9975, 1.001, 1.0025])
		{
			var sprite = new Sprite();
			sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([value, 0, 0, 0, 0, value, 0, 0, 0, 0, value, 0, 0, 0, 0, 1]));
			Assert.floatEquals(value, sprite.scaleX, 1e-7);
			Assert.floatEquals(value, sprite.scaleY, 1e-7);
			Assert.floatEquals(value, sprite.scaleZ, 1e-7);
		}
	}


	public function test_gettersReadAChangedMatrix()
	{
		// The first property read after the Matrix3D changed in place shows the change
		var source = new Sprite();
		source.rotationX = 10;
		source.rotationY = 20;
		source.rotation = 30;
		source.scaleX = 2;
		source.scaleY = 3;
		source.scaleZ = 4;
		source.y = 5;
		var changed = source.transform.matrix3D;

		var sprite = changedInPlace(changed);
		Assert.floatEquals(30, sprite.rotation, 1e-5);
		sprite = changedInPlace(changed);
		Assert.floatEquals(30, sprite.rotationZ, 1e-5);
		sprite = changedInPlace(changed);
		Assert.floatEquals(10, sprite.rotationX, 1e-5);
		sprite = changedInPlace(changed);
		Assert.floatEquals(20, sprite.rotationY, 1e-5);
		sprite = changedInPlace(changed);
		Assert.floatEquals(2, sprite.scaleX, 1e-6);
		sprite = changedInPlace(changed);
		Assert.floatEquals(3, sprite.scaleY, 1e-6);
		sprite = changedInPlace(changed);
		Assert.floatEquals(4, sprite.scaleZ, 1e-6);
		sprite = changedInPlace(changed);
		Assert.equals(5.0, sprite.y);
	}

	public function test_settersRebuildTheMatrix()
	{
		// AIR 32 gives these: setting an angle or a scale, to the value it has too, builds the matrix again
		// from the properties, which loses a skew
		var rebuilt:Array<Float> = [2, 3, 0, 0, 0.4615386, -0.3076924, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1];

		assertRebuilt(rebuilt, function(sprite) sprite.rotationX = sprite.rotationX);
		assertRebuilt(rebuilt, function(sprite) sprite.rotationY = sprite.rotationY);
		assertRebuilt(rebuilt, function(sprite) sprite.rotationZ = sprite.rotationZ);
		assertRebuilt(rebuilt, function(sprite) sprite.rotation = sprite.rotation);
		assertRebuilt(rebuilt, function(sprite) sprite.scaleX = sprite.scaleX);
		assertRebuilt(rebuilt, function(sprite) sprite.scaleY = sprite.scaleY);
		assertRebuilt(rebuilt, function(sprite) sprite.scaleZ = sprite.scaleZ);

		// Its place is only written into the matrix
		var skewed:Array<Float> = [2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1];
		assertRebuilt(skewed, function(sprite) sprite.x = sprite.x);
		assertRebuilt(skewed, function(sprite) sprite.y = sprite.y);
		assertRebuilt(skewed, function(sprite) sprite.z = sprite.z);

		// So a w row stays there, and goes when the matrix is built again
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 0, 0.5, 0, 1, 0, 0.25, 0, 0, 1, 0.125, 0, 0, 0, 2]));
		sprite.z = 3;
		assertRawData([1, 0, 0, 0.5, 0, 1, 0, 0.25, 0, 0, 1, 0.125, 0, 0, 3, 2], sprite.transform.matrix3D);
		sprite.scaleZ = 1;
		var rawData = sprite.transform.matrix3D.rawData;
		Assert.equals(0.0, rawData[3]);
		Assert.equals(0.0, rawData[7]);
		Assert.equals(0.0, rawData[11]);
		Assert.equals(1.0, rawData[15]);
	}

	#if !flash
	public function test_matrix3DOfSeveralObjects()
	{
		// Flash refuses these. OpenFL takes them, as it always has: one matrix can be filled for one object
		// after another, over and over
		var list = [new Sprite(), new Sprite(), new Sprite()];
		var matrix3D = new Matrix3D();

		for (frame in 0...3)
		{
			for (i in 0...3)
			{
				matrix3D.identity();
				matrix3D.appendRotation(i * 10, Vector3D.Z_AXIS);
				matrix3D.appendTranslation(i * 100 + frame, i, frame);
				list[i].transform.matrix3D = matrix3D;
				Assert.isTrue(list[i].transform.matrix3D == matrix3D);
			}

			for (i in 0...3)
			{
				Assert.equals(i * 100.0 + frame, list[i].x);
				Assert.equals(i * 1.0, list[i].y);
				Assert.equals(frame * 1.0, list[i].z);
				Assert.floatEquals(i * 10, list[i].rotation, 1e-4);
			}
		}

		// Its values set together, and one by one
		for (i in 0...3)
		{
			matrix3D.rawData = Vector.ofArray([1.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, i + 5, 0, 0, 1]);
			list[i].transform.matrix3D = matrix3D;
		}

		for (i in 0...3) Assert.equals(i + 5.0, list[i].x);

		for (i in 0...3)
		{
			matrix3D.rawData[12] = i + 50;
			list[i].transform.matrix3D = matrix3D;
		}

		for (i in 0...3) Assert.equals(i + 50.0, list[i].x);
	}

	public function test_matrix3DChangedForAnotherObject()
	{
		// A program that fills one matrix for the next object changes it in place before it hands it over. The
		// object that has it follows, as in Flash, until then, and goes back to its own values, also when it
		// was looked at or changed in between.
		for (read in 0...5)
		{
			var first = new Sprite();
			var second = new Sprite();
			var matrix3D = scaled(1, 1, 1, 3, 4, 5);
			first.transform.matrix3D = matrix3D;
			matrix3D.rawData[12] = 50;
			matrix3D.rawData[0] = 2;

			var y = 4.0, scaleY = 1.0;

			switch (read)
			{
				case 1:
					Assert.equals(50.0, first.x);
					Assert.equals(2.0, first.scaleX);
				case 2:
					Assert.isTrue(first.transform.matrix3D == matrix3D);
				case 3:
					first.y = y = 7;
				case 4:
					// Setting a scale writes the whole matrix but x, y and z
					first.scaleY = scaleY = 9;
				default:
			}

			second.transform.matrix3D = matrix3D;
			Assert.equals(3.0, first.x, "x " + read);
			Assert.equals(y, first.y, "y " + read);
			Assert.equals(5.0, first.z, "z " + read);
			Assert.equals(read == 4 ? 2.0 : 1.0, first.scaleX, "scaleX " + read);
			Assert.equals(scaleY, first.scaleY, "scaleY " + read);
			Assert.equals(3.0, first.localToGlobal(new Point()).x, "drawn " + read);
			Assert.equals(50.0, second.x, "second x " + read);
			Assert.equals(4.0, second.y, "second y " + read);
			Assert.equals(2.0, second.scaleX, "second scaleX " + read);
			Assert.equals(1.0, second.scaleY, "second scaleY " + read);
		}

		// Its values set all at once to what they were, and then a value of the object
		for (vertical in [false, true])
		{
			var first = new Sprite();
			var second = new Sprite();
			var matrix3D = scaled(1, 1, 1, 3, 4, 5);
			first.transform.matrix3D = matrix3D;
			matrix3D.rawData = matrix3D.rawData.concat();
			if (vertical) first.y = 100 else first.x = 100;
			second.transform.matrix3D = matrix3D;
			Assert.equals(vertical ? 3.0 : 100.0, first.x);
			Assert.equals(vertical ? 100.0 : 4.0, first.y);
			Assert.equals(3.0, second.x);
			Assert.equals(4.0, second.y);
		}

		// Its own values may have no inverse, and the angles that are left are read again
		var first = new Sprite();
		var matrix3D = scaled(0, 1, 1);
		matrix3D.appendRotation(20, Vector3D.X_AXIS);
		matrix3D.appendRotation(30, Vector3D.Y_AXIS);
		matrix3D.appendRotation(40, Vector3D.Z_AXIS);
		first.transform.matrix3D = matrix3D;
		matrix3D.identity();
		Assert.equals(1.0, first.scaleX);
		new Sprite().transform.matrix3D = matrix3D;
		assert3DProperties(20, 30, 40, 0, 1, 1, first);
	}

	public function test_matrix3DOfAnotherObject()
	{
		var first = new Sprite();
		var second = new Sprite();
		first.transform.matrix3D = scaled(1, 1, 1, 3, 4, 5);
		second.transform.matrix3D = first.transform.matrix3D;

		for (sprite in [first, second])
		{
			Assert.equals(3.0, sprite.x);
			Assert.equals(4.0, sprite.y);
			Assert.equals(5.0, sprite.z);
			assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 3, 4, 5, 1], sprite.transform.matrix3D);
		}

		// Then they go their own ways
		Assert.isFalse(first.transform.matrix3D == second.transform.matrix3D);
		first.x = 50;
		Assert.equals(3.0, second.x);
		second.rotationX = 20;
		Assert.equals(0.0, first.rotationX);
		second.transform.matrix3D.appendTranslation(10, 0, 0);
		Assert.equals(13.0, second.x);
		Assert.equals(50.0, first.x);

		// The first keeps what it was given and set itself, and the second gets what the program left in the
		// matrix
		first = new Sprite();
		var matrix3D = scaled(1, 1, 1, 3, 4, 5);
		first.transform.matrix3D = matrix3D;
		first.x = 100;
		first.scaleY = 2;
		second.transform.matrix3D = matrix3D;
		Assert.equals(100.0, first.x);
		Assert.equals(2.0, first.scaleY);
		Assert.equals(3.0, second.x);
		Assert.equals(1.0, second.scaleY);

		// Given to it again, it has what was in the matrix by then
		first = new Sprite();
		matrix3D = scaled(1, 1, 1, 3, 4, 5);
		first.transform.matrix3D = matrix3D;
		matrix3D.rawData[12] = 50;
		first.transform.matrix3D = matrix3D;
		matrix3D.rawData[12] = 70;
		second.transform.matrix3D = matrix3D;
		Assert.equals(50.0, first.x);
		Assert.equals(70.0, second.x);

		// The same with a width set, which changes the matrix too
		first = drawnSquare(0, 0, 0);
		Lib.current.removeChild(first);
		matrix3D = scaled(1, 1, 1);
		first.transform.matrix3D = matrix3D;
		first.width = 50;
		second.transform.matrix3D = matrix3D;
		Assert.floatEquals(0.5, first.scaleX, 1e-6);
		Assert.equals(1.0, second.scaleX);

		// The last value of the matrix, which is 1 in one made from the properties
		matrix3D = scaled(1, 1, 1);
		matrix3D.rawData[15] = 2;
		first = new Sprite();
		first.transform.matrix3D = matrix3D;
		first.scaleX = 3;
		second.transform.matrix3D = matrix3D;
		assertRawData([3, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], first.transform.matrix3D);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 2], second.transform.matrix3D);

		// One that is on the stage stays 3D there
		first = drawnSquare(10, 20, 5);
		second.transform.matrix3D = first.transform.matrix3D;
		Assert.isNull(first.transform.matrix);
		Assert.equals(5.0, first.z);
		Lib.current.removeChild(first);
	}
	#end

	public function test_matrix3DOfOneObject()
	{
		// AIR 32 gives these: a Matrix3D belongs to one display object at a time
		var first = new Sprite();
		var second = new Sprite();
		var matrix3D = new Matrix3D();
		first.transform.matrix3D = matrix3D;
		first.transform.matrix3D = matrix3D;
		second.rotationX = 380;
		#if flash
		assertTaken(second, matrix3D);
		Assert.equals(380.0, second.rotationX);
		#end
		Assert.isTrue(first.transform.matrix3D == matrix3D);

		#if flash
		// Also one that Flash made itself
		assertTaken(first, second.transform.matrix3D);
		#end

		// A clone is another matrix
		second.transform.matrix3D = matrix3D.clone();
		Assert.equals(0.0, second.rotationX);

		// It is free again once the object has none, another one, or a 2D matrix
		first.transform.matrix3D = null;
		second.transform.matrix3D = matrix3D;
		Assert.isTrue(second.transform.matrix3D == matrix3D);
		second.transform.matrix3D = new Matrix3D();
		first.transform.matrix3D = matrix3D;
		Assert.isTrue(first.transform.matrix3D == matrix3D);
		first.transform.matrix = new Matrix();
		second.transform.matrix3D = matrix3D;
		Assert.isTrue(second.transform.matrix3D == matrix3D);

		// Then it is no longer linked to the object that had it
		first.z = 1;
		matrix3D.appendTranslation(10, 0, 0);
		Assert.equals(0.0, first.x);
		Assert.equals(10.0, second.x);
	}

	public function test_widthAndHeightOf3DObject()
	{
		// AIR 32 scales the row of the matrix that the size lies along by the new size over the drawn one,
		// and reads the properties back, so a leaning object also turns
		var sprite = drawnSquare(0, 0, 0);
		sprite.rotationX = 30;
		sprite.height = sprite.height / 2;
		var row = 0.5 * 0.8660253882408142;
		assertRawDataNear([1, 0, 0, 0, 0, row, 0.5, 0, 0, -0.25, 0.8660253882408142, 0, 0, 0, 0, 1], sprite.transform.matrix3D, 1e-6);
		Assert.floatEquals(49.10660535, sprite.rotationX, 1e-4);
		Assert.floatEquals(0.6614378, sprite.scaleY, 1e-6);
		Assert.floatEquals(0.7559289, sprite.scaleZ, 1e-6);
		Assert.floatEquals(1, sprite.scaleX, 1e-6);
		Lib.current.removeChild(sprite);

		// Facing the viewer, only the scale changes
		sprite = drawnSquare(5, 6, 0);
		sprite.width = 50;
		Assert.floatEquals(0.5, sprite.scaleX, 1e-6);
		Assert.floatEquals(50, sprite.width, 1e-4);
		Assert.equals(1.0, sprite.scaleY);
		Assert.equals(5.0, sprite.x);
		sprite.height = 25;
		Assert.floatEquals(0.25, sprite.scaleY, 1e-6);
		Assert.floatEquals(0.5, sprite.scaleX, 1e-6);
		Lib.current.removeChild(sprite);

		// A Bitmap is no different. Its right side leans toward the eye, so the eye stays where it is for content of
		// any size: some versions of Lime give a window that could not be opened a size by chance
		var container = new Sprite();
		container.transform.perspectiveProjection = new PerspectiveProjection();
		container.transform.perspectiveProjection.focalLength = 480;
		Lib.current.addChild(container);
		var leaning = new Bitmap(new BitmapData(100, 100, false, 0));
		container.addChild(leaning);
		leaning.rotationY = 30;
		Assert.equals(30.0, leaning.rotationY);
		// AIR 32 gives 68 and then 20
		var width = leaning.width;
		Assert.floatEquals(68, width, 1);
		leaning.width = width / 2;
		Assert.floatEquals(20, leaning.width, 1);
		Assert.floatEquals(49.10660535, leaning.rotationY, 1e-4);
		Assert.floatEquals(0.6614378, leaning.scaleX, 1e-6);
		Lib.current.removeChild(container);

		for (rotationX in [0.0, 30.0])
		{
			var bitmap = new Bitmap(new BitmapData(100, 100, false, 0));
			Lib.current.addChild(bitmap);
			bitmap.rotationX = rotationX;

			if (rotationX == 0)
			{
				bitmap.width = 25;
				Assert.floatEquals(0.25, bitmap.scaleX, 1e-6);
			}
			else
			{
				bitmap.height = bitmap.height / 2;
				Assert.floatEquals(49.10660535, bitmap.rotationX, 1e-4);
			}

			Lib.current.removeChild(bitmap);
		}

		// Without a size to scale, or to scale to, the row is 0 and the matrix has no inverse
		for (value in [0.0, Math.NaN])
		{
			sprite = drawnSquare(0, 0, 0);
			sprite.rotationY = 30;
			sprite.width = value;
			Assert.equals(0.0, sprite.transform.matrix3D.rawData[0]);
			Assert.equals(0.0, sprite.transform.matrix3D.rawData[8]);
			assert3DProperties(0, 0, 0, 1, 1, 1, sprite);
			Lib.current.removeChild(sprite);
		}

		var empty = new Sprite();
		Lib.current.addChild(empty);
		empty.rotationY = 30;
		empty.width = 50;
		Assert.equals(0.0, empty.transform.matrix3D.rawData[0]);
		Lib.current.removeChild(empty);
	}


	public function test_scaleOf3DObject()
	{
		var sprite = new Sprite();
		sprite.z = 10;
		sprite.scaleX = 2;
		sprite.scaleY = 3;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 0, 0, 0, 0, 3, 0, 0, 0, 0, 1, 0, 0, 0, 10, 1], sprite.transform.matrix3D);
	}

	public function test_z_NaN()
	{
		// AIR 32 takes NaN as 0, as for x and y, and keeps Infinity
		var sprite = new Sprite();
		sprite.z = 5;
		sprite.z = Math.NaN;
		Assert.equals(0.0, sprite.z);
		sprite.z = Math.POSITIVE_INFINITY;
		Assert.equals(Math.POSITIVE_INFINITY, sprite.z);
	}

	public function test_textFieldOf3DObject()
	{
		// TextField sets x and y through the 2D transform; the 3D matrix follows, as in AIR 32
		var textField = new TextField();
		textField.z = 0;
		textField.x = 30;
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 30, 0, 0, 1], textField.transform.matrix3D);

		textField = new TextField();
		textField.z = 0;
		textField.y = 40;
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 40, 0, 1], textField.transform.matrix3D);
	}

	public function test_transformOfAnotherObject()
	{
		// AIR 32 gives these. A 3D object given the transform of a 2D one takes its colors alone
		var flat = new Sprite();
		flat.transform.matrix = new Matrix(1, 0, 0, 0.5, 7, 8);
		flat.transform.colorTransform = new ColorTransform(0.5);
		var sprite = new Sprite();
		sprite.rotationX = 390;
		sprite.x = 5;
		sprite.z = 9;
		sprite.scaleX = 2;
		var matrix3D = sprite.transform.matrix3D;
		sprite.transform = flat.transform;
		Assert.isTrue(sprite.transform.matrix3D == matrix3D);
		Assert.equals(390.0, sprite.rotationX);
		Assert.equals(5.0, sprite.x);
		Assert.equals(2.0, sprite.scaleX);
		Assert.floatEquals(0.5, sprite.transform.colorTransform.redMultiplier, 0.01);

		// Its own transform changes nothing
		sprite.transform = sprite.transform;
		Assert.isTrue(sprite.transform.matrix3D == matrix3D);
		Assert.equals(390.0, sprite.rotationX);

		// A 2D object given a 3D one's gets a matrix of its own, one with no inverse too
		flat.transform = sprite.transform;
		Assert.isNull(flat.transform.matrix);
		Assert.isFalse(flat.transform.matrix3D == matrix3D);
		Assert.equals(5.0, flat.x);
		Assert.equals(9.0, flat.z);
		matrix3D.appendTranslation(1, 1, 1);
		Assert.equals(5.0, flat.x);

		matrix3D.copyFrom(new Matrix3D(Vector.ofArray([0.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 7, 8, 9, 1])));
		flat.transform = sprite.transform;
		Assert.equals(7.0, flat.x);
		assert3DProperties(0, 0, 0, 1, 1, 1, flat);
	}

	public function test_drawAfterAChangeInPlace()
	{
		// Drawing takes in a change made through the Matrix3D's own methods
		var container = new Sprite();
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 10, 10);
		shape.graphics.endFill();
		container.addChild(shape);
		shape.z = 0;
		shape.transform.matrix3D.appendTranslation(20, 0, 0);

		var bitmapData = new BitmapData(40, 10, false, 0xFFFFFF);
		bitmapData.draw(container);
		Assert.equals(0xFFFFFF, bitmapData.getPixel(5, 5));
		Assert.equals(0xFF0000, bitmapData.getPixel(25, 5));
		bitmapData.dispose();
	}

	public function test_leaving3D()
	{
		// The 2D setters work from the 2D matrix set on leaving 3D, even when its rotation is the one the
		// object had in 3D
		var sprite = new Sprite();
		sprite.rotation = 30;
		sprite.z = 0;
		sprite.rotationZ = 90;
		sprite.transform.matrix = new Matrix(0, 1, -1, 0, 0, 0);
		sprite.scaleX = 2;
		var matrix = sprite.transform.matrix;
		Assert.floatEquals(0, matrix.a, 1e-4);
		Assert.floatEquals(2, matrix.b, 1e-4);

		// A 2D matrix equal to the x-y part of the 3D one still gives the object the 2D properties
		sprite = new Sprite();
		sprite.rotationX = 60;
		var rawData = sprite.transform.matrix3D.rawData;
		sprite.transform.matrix = new Matrix(rawData[0], rawData[1], rawData[4], rawData[5], rawData[12], rawData[13]);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.floatEquals(rawData[5], sprite.scaleY, 1e-4);
		Assert.equals(0.0, sprite.rotationX);

		// Setting matrix3D to null gives the identity's properties, even when the x-y part was already it
		sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 5, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
		Assert.floatEquals(Math.sqrt(26), sprite.scaleX, 1e-6);
		sprite.transform.matrix3D = null;
		Assert.equals(1.0, sprite.scaleX);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);

		// On a 2D object it changes nothing
		sprite = new Sprite();
		sprite.x = 30;
		sprite.rotation = 10;
		sprite.transform.matrix3D = null;
		Assert.equals(30.0, sprite.x);
		Assert.equals(10.0, sprite.rotation);
		Assert.notNull(sprite.transform.matrix);
	}

	// How near AIR's local3DToGlobal() comes to the exact projection once it has drawn the scene
	public static inline var DRAWN:Float = #if flash 0.2 #else 1e-9 #end;

	// How many ms a test waits for AIR's frames, which come seldom on a busy machine. A test that ends after its limit
	// must not call done(): that throws, and AIR shows the error in a box that waits for a click.
	public static inline var FRAMES_LIMIT:Int = 20000;

	// Runs the assertions once the scene is drawn: before, AIR answers local3DToGlobal() and globalToLocal3D()
	// from other values. OpenFL answers at once. The test ends there, unless `last` is false.
	public static function whenDrawn(async:Async, check:Void->Void, last:Bool = true):Void
	{
		#if flash
		async.setTimeout(FRAMES_LIMIT);
		var frames = 0;
		var onEnterFrame:openfl.events.Event->Void = null;
		onEnterFrame = function(_)
		{
			if (++frames < 4) return;
			Lib.current.removeEventListener(openfl.events.Event.ENTER_FRAME, onEnterFrame);
			if (async.timedOut) return;

			try
			{
				check();
			}
			catch (e:Error)
			{
				Assert.fail(Std.string(e));
				last = true;
			}

			if (last) async.done();
		}
		Lib.current.addEventListener(openfl.events.Event.ENTER_FRAME, onEnterFrame);
		#else
		check();
		if (last) async.done();
		#end
	}

	// A 3D sprite whose live Matrix3D was then changed in place to `matrix`, with nothing read since
	private static function changedInPlace(matrix:Matrix3D):Sprite
	{
		var sprite = new Sprite();
		sprite.z = 0;
		sprite.transform.matrix3D.copyFrom(matrix);
		return sprite;
	}

	private static function drawnSquare(x:Float, y:Float, z:Float):Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.graphics.endFill();
		Lib.current.addChild(sprite);
		sprite.x = x;
		sprite.y = y;
		sprite.z = z;
		return sprite;
	}

	private static function scaled(scaleX:Float, scaleY:Float, scaleZ:Float, x:Float = 0, y:Float = 0, z:Float = 0):Matrix3D
	{
		return new Matrix3D(Vector.ofArray([scaleX, 0, 0, 0, 0, scaleY, 0, 0, 0, 0, scaleZ, 0, x, y, z, 1]));
	}

	private static function assertRebuilt(expected:Array<Float>, change:Sprite->Void, ?pos:haxe.PosInfos):Void
	{
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1]));
		change(sprite);
		assertRawDataNear(expected, sprite.transform.matrix3D, 2e-6, pos);
	}

	#if flash
	private static function assertInvalidMatrix(sprite:Sprite, values:Array<Float>, ?pos:haxe.PosInfos):Void
	{
		var before = sprite.transform.matrix3D;
		var error:Error = null;

		try
		{
			sprite.transform.matrix3D = new Matrix3D(Vector.ofArray(values));
		}
		catch (e:ArgumentError)
		{
			error = e;
		}

		Assert.notNull(error, null, pos);
		if (error == null) return;
		Assert.equals(2188, error.errorID, null, pos);
		Assert.equals("Error #2188: Invalid raw matrix. Matrix must be invertible.", error.message, null, pos);
		Assert.isTrue(sprite.transform.matrix3D == before, null, pos);
	}

	private static function assertTaken(sprite:Sprite, matrix3D:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		var error:Error = null;

		try
		{
			sprite.transform.matrix3D = matrix3D;
		}
		catch (e:ArgumentError)
		{
			error = e;
		}

		Assert.notNull(error, null, pos);
		if (error == null) return;
		Assert.equals(2189, error.errorID, null, pos);
		Assert.equals("Error #2189: A Matrix3D can not be assigned to more than one DisplayObject.", error.message, null, pos);
	}
	#end

	private static function assert3DProperties(rotationX:Float, rotationY:Float, rotationZ:Float, scaleX:Float, scaleY:Float, scaleZ:Float,
			sprite:Sprite, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(rotationX, sprite.rotationX, 1e-4, "rotationX", pos);
		Assert.floatEquals(rotationY, sprite.rotationY, 1e-4, "rotationY", pos);
		Assert.floatEquals(rotationZ, sprite.rotationZ, 1e-4, "rotationZ", pos);
		Assert.floatEquals(scaleX, sprite.scaleX, 1e-6, "scaleX", pos);
		Assert.floatEquals(scaleY, sprite.scaleY, 1e-6, "scaleY", pos);
		Assert.floatEquals(scaleZ, sprite.scaleZ, 1e-6, "scaleZ", pos);
	}

	// Without a window, or with one that could not be opened and has no size, 500 by 500
	public static function contentSize():Point
	{
		var loaderInfo = Lib.current.stage != null ? Lib.current.loaderInfo : null;
		var hasSize = loaderInfo != null && loaderInfo.width > 0 && loaderInfo.height > 0;
		return hasSize ? new Point(loaderInfo.width, loaderInfo.height) : new Point(500, 500);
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

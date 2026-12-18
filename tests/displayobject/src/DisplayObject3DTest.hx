package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.text.TextField;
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

		#if !flash
		// OpenFL's rule, from Flash Player's known behaviour; no output here shows it
		sprite = new Sprite();
		sprite.rotationZ = 0;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		#end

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

	// The tests from here to the end of the #if check OpenFL's own rules where no Flash output says what
	// Flash Player does; run on AIR without the #if, they would check them against Flash Player
	#if !flash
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

	public function test_local3DToGlobal_noContainer()
	{
		// Outside the root and with no projection above it, an object uses the root's projection in
		// stage coordinates: a point at z = 0 stays where it is
		var sprite = new Sprite();
		sprite.x = 10;
		sprite.y = 20;
		assertPoint(10, 20, sprite.local3DToGlobal(new Vector3D(0, 0, 0)));

		var local = sprite.globalToLocal3D(new Point(15, 27));
		Assert.equals(5.0, local.x);
		Assert.equals(7.0, local.y);
		Assert.equals(0.0, local.z);
	}

	public function test_globalToLocal3D_degenerate()
	{
		// A scale of 0 leaves no plane to meet: the zero vector
		var sprite = new Sprite();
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

	public function test_projectionContainer()
	{
		// The projection is the nearest ancestor's that sets one, past ancestors that do not
		var top = new Sprite();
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

		assertPointNear(200, 75, sprite.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-9);
	}

	public function test_projectionOfTheRoot()
	{
		var root = Lib.current;
		var stage = root.stage;
		var width:Float = stage != null ? stage.stageWidth : 500;

		// The root has a projection of its own, centered on the stage, or at (250, 250) with no stage
		var projection = root.transform.perspectiveProjection;
		Assert.notNull(projection);
		Assert.equals(55.0, projection.fieldOfView);
		assertFloat32(focalLength(55, width), projection.focalLength);
		if (stage != null)
		{
			assertPoint(stage.stageWidth / 2, stage.stageHeight / 2, projection.projectionCenter);
		}
		else
		{
			assertPoint(250, 250, projection.projectionCenter);
		}

		// Changes made through what it returns are kept
		root.transform.perspectiveProjection.fieldOfView = 100;
		assertDouble(100, root.transform.perspectiveProjection.fieldOfView);
		root.transform.perspectiveProjection = null;
		root.transform.perspectiveProjection.focalLength = 300;
		Assert.equals(300.0, root.transform.perspectiveProjection.focalLength);
		root.transform.perspectiveProjection = null;
		root.transform.perspectiveProjection.projectionCenter = new Point(0, 0);
		assertPoint(0, 0, root.transform.perspectiveProjection.projectionCenter);

		// An object outside the root and below no projection uses the root's
		var sprite = new Sprite();
		sprite.x = 10;
		sprite.y = 20;
		sprite.z = root.transform.perspectiveProjection.focalLength;
		assertPointNear(5, 10, sprite.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-9);

		// Below the root, the root's own 2D transform applies after the projection
		root.transform.perspectiveProjection = null;
		var child = new Sprite();
		root.addChild(child);
		child.x = 10;
		child.y = 20;
		root.x = 1000;
		assertPointNear(1010, 20, child.local3DToGlobal(new Vector3D(0, 0, 0)), 1e-9);

		root.x = 0;
		root.removeChild(child);
		root.transform.perspectiveProjection = null;
	}

	public function test_decompose_frames()
	{
		// A matrix built from the properties, with the z column skewed toward x and y, reads back as those
		// properties: the skew leaves with the perpendicular axes, and rotationY comes back between -90
		// and 90. The second one is mirrored, which goes into scaleZ.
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
		// With the x axis along z, rotationX and rotationZ cannot be told apart: rotationZ reads 0 and
		// rotationX takes the rest, so that the matrix builds again from the properties
		var sprite = new Sprite();
		var matrix:Array<Float> = [0, 0, 1, 0, -0.6, 0.8, 0, 0, -0.8, -0.6, 0, 0, 0, 0, 0, 1];
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray(matrix));
		assert3DProperties(36.86989764584402, -90, 0, 1, 1, 1, sprite);

		var rebuilt = new Sprite();
		rebuilt.rotationX = sprite.rotationX;
		rebuilt.rotationY = sprite.rotationY;
		assertRawDataNear(matrix, rebuilt.transform.matrix3D, 1e-12);

		matrix = [0, 0, -1, 0, 0.6, 0.8, 0, 0, 0.8, -0.6, 0, 0, 0, 0, 0, 1];
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray(matrix));
		assert3DProperties(36.86989764584402, 90, 0, 1, 1, 1, sprite);

		rebuilt = new Sprite();
		rebuilt.rotationX = sprite.rotationX;
		rebuilt.rotationY = sprite.rotationY;
		assertRawDataNear(matrix, rebuilt.transform.matrix3D, 1e-12);
	}

	public function test_decompose_roundingPastOne()
	{
		// An x axis of 1e-160 is normalized past 1 by rounding; rotationY still reads -90 or 90
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, 1e-160, 0, -0.6, 0.8, 0, 0, -0.8, -0.6, 0, 0, 0, 0, 0, 1]));
		Assert.equals(-90.0, sprite.rotationY);
		Assert.floatEquals(36.86989764584402, sprite.rotationX, 1e-9);

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, -1e-160, 0, 0.6, 0.8, 0, 0, 0.8, -0.6, 0, 0, 0, 0, 0, 1]));
		Assert.equals(90.0, sprite.rotationY);
		Assert.floatEquals(36.86989764584402, sprite.rotationX, 1e-9);
	}

	public function test_decompose_zeroScales()
	{
		// Without an x or a y axis the angles cannot be read, so they keep their values, and scaleZ is the
		// length of the z column
		var sprite = new Sprite();
		sprite.rotationX = 30;
		sprite.rotationZ = 20;
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([0.0, 0, 0, 0, 0, 2, 0, 0, 1, 2, 2, 0, 0, 0, 0, 1]));
		Assert.equals(0.0, sprite.scaleX);
		Assert.equals(2.0, sprite.scaleY);
		Assert.equals(3.0, sprite.scaleZ);
		Assert.equals(30.0, sprite.rotationX);
		Assert.equals(20.0, sprite.rotationZ);

		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([2.0, 0, 0, 0, 0, 0, 0, 0, 2, 1, 2, 0, 0, 0, 0, 1]));
		Assert.equals(2.0, sprite.scaleX);
		Assert.equals(0.0, sprite.scaleY);
		Assert.equals(3.0, sprite.scaleZ);
		Assert.equals(30.0, sprite.rotationX);
		Assert.equals(20.0, sprite.rotationZ);

		// A tiny scale is still a scale
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1e-12, 0, 0, 0, 0, 2, 0, 0, 0, 0, 3, 0, 0, 0, 0, 1]));
		Assert.floatEquals(1e-12, sprite.scaleX, 1e-24);
		Assert.equals(3.0, sprite.scaleZ);
		Assert.equals(0.0, sprite.rotationX);
		Assert.equals(0.0, sprite.rotationZ);

		// A z column in the x-y plane has no part along the z axis, and the angles come from x and y
		var c = Math.cos(40 * Math.PI / 180);
		var s = Math.sin(40 * Math.PI / 180);
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 0, 0, 0, c, s, 0, 0.5, 0.5 * c, 0.5 * s, 0, 0, 0, 0, 1]));
		Assert.floatEquals(0, sprite.scaleZ, 1e-12);
		Assert.floatEquals(40, sprite.rotationX, 1e-9);
		Assert.floatEquals(0, sprite.rotationY, 1e-9);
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
		Assert.floatEquals(30, sprite.rotation, 1e-9);
		sprite = changedInPlace(changed);
		Assert.floatEquals(10, sprite.rotationX, 1e-9);
		sprite = changedInPlace(changed);
		Assert.floatEquals(20, sprite.rotationY, 1e-9);
		sprite = changedInPlace(changed);
		Assert.floatEquals(2, sprite.scaleX, 1e-9);
		sprite = changedInPlace(changed);
		Assert.floatEquals(3, sprite.scaleY, 1e-9);
		sprite = changedInPlace(changed);
		Assert.floatEquals(4, sprite.scaleZ, 1e-9);
		sprite = changedInPlace(changed);
		Assert.equals(5.0, sprite.y);
	}

	public function test_sameValueKeepsTheMatrix()
	{
		// Setting a property to the value it has leaves a skewed matrix as it is
		var skewed:Array<Float> = [2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1];
		var sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray(skewed));

		sprite.rotationX = sprite.rotationX;
		assertRawData(skewed, sprite.transform.matrix3D);
		sprite.rotationY = sprite.rotationY;
		assertRawData(skewed, sprite.transform.matrix3D);
		sprite.rotationZ = sprite.rotationZ;
		assertRawData(skewed, sprite.transform.matrix3D);
		sprite.scaleX = sprite.scaleX;
		assertRawData(skewed, sprite.transform.matrix3D);
		sprite.scaleY = sprite.scaleY;
		assertRawData(skewed, sprite.transform.matrix3D);
		sprite.scaleZ = sprite.scaleZ;
		assertRawData(skewed, sprite.transform.matrix3D);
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
		// As Flash does for x and y
		var sprite = new Sprite();
		sprite.z = 5;
		sprite.z = Math.NaN;
		Assert.equals(0.0, sprite.z);
	}

	public function test_textFieldOf3DObject()
	{
		// TextField sets x and y through the 2D transform; the 3D matrix follows
		var textField = new TextField();
		textField.z = 0;
		textField.x = 30;
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 30, 0, 0, 1], textField.transform.matrix3D);

		textField = new TextField();
		textField.z = 0;
		textField.y = 40;
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 40, 0, 1], textField.transform.matrix3D);
	}

	public function test_drawAfterAChangeInPlace()
	{
		// Drawing takes in a change made through the Matrix3D's own methods
		var container = new Sprite();
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 1, 1);
		shape.graphics.endFill();
		container.addChild(shape);
		shape.z = 0;
		shape.transform.matrix3D.appendTranslation(2, 0, 0);

		var bitmapData = new BitmapData(4, 1, false, 0xFFFFFF);
		bitmapData.draw(container);
		Assert.equals(0xFFFFFF, bitmapData.getPixel(0, 0));
		Assert.equals(0xFF0000, bitmapData.getPixel(2, 0));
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
		Assert.floatEquals(0, matrix.a, 1e-12);
		Assert.floatEquals(2, matrix.b, 1e-12);

		// A 2D matrix equal to the x-y part of the 3D one still gives the object the 2D properties
		sprite = new Sprite();
		sprite.rotationX = 60;
		var rawData = sprite.transform.matrix3D.rawData;
		sprite.transform.matrix = new Matrix(rawData[0], rawData[1], rawData[4], rawData[5], rawData[12], rawData[13]);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.equals(rawData[5], sprite.scaleY);
		Assert.equals(0.0, sprite.rotationX);

		// The same through a Transform copied from a 2D object
		var source = new Sprite();
		source.transform.matrix = new Matrix(rawData[0], rawData[1], rawData[4], rawData[5], rawData[12], rawData[13]);
		sprite = new Sprite();
		sprite.rotationX = 60;
		sprite.transform = source.transform;
		Assert.isNull(sprite.transform.matrix3D);
		Assert.equals(rawData[5], sprite.scaleY);

		// Setting matrix3D to null gives the identity's properties, even when the x-y part was already it
		sprite = new Sprite();
		sprite.transform.matrix3D = new Matrix3D(Vector.ofArray([1.0, 0, 5, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
		Assert.floatEquals(Math.sqrt(26), sprite.scaleX, 1e-12);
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
	#end

	// A 3D sprite whose live Matrix3D was then changed in place to `matrix`, with nothing read since
	private static function changedInPlace(matrix:Matrix3D):Sprite
	{
		var sprite = new Sprite();
		sprite.z = 0;
		sprite.transform.matrix3D.copyFrom(matrix);
		return sprite;
	}

	private static function assert3DProperties(rotationX:Float, rotationY:Float, rotationZ:Float, scaleX:Float, scaleY:Float, scaleZ:Float,
			sprite:Sprite, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(rotationX, sprite.rotationX, 1e-9, "rotationX", pos);
		Assert.floatEquals(rotationY, sprite.rotationY, 1e-9, "rotationY", pos);
		Assert.floatEquals(rotationZ, sprite.rotationZ, 1e-9, "rotationZ", pos);
		Assert.floatEquals(scaleX, sprite.scaleX, 1e-9, "scaleX", pos);
		Assert.floatEquals(scaleY, sprite.scaleY, 1e-9, "scaleY", pos);
		Assert.floatEquals(scaleZ, sprite.scaleZ, 1e-9, "scaleZ", pos);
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

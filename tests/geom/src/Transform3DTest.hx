package;

import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.geom.Transform;
import openfl.geom.Vector3D;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's geom_transform, perspective_projection,
// perspective_projection_basic and perspective_projection_center tests, unless a comment says otherwise.
class Transform3DTest extends Test
{
	public function test_newObject()
	{
		var sprite = new Sprite();

		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
		Assert.isNull(sprite.transform.perspectiveProjection);
	}

	public function test_readsReturnCopies()
	{
		var transform = new Sprite().transform;

		transform.matrix = new Matrix();
		Assert.isFalse(transform.matrix == transform.matrix);

		transform.perspectiveProjection = new PerspectiveProjection();
		Assert.isFalse(transform.perspectiveProjection == transform.perspectiveProjection);

		Assert.isFalse(transform.colorTransform == transform.colorTransform);
	}

	public function test_matrix()
	{
		var sprite = new Sprite();

		var matrix = new Matrix();
		matrix.identity();
		sprite.transform.matrix = matrix;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		// The matrix is copied when set
		matrix.setTo(2, 3, 4, 5, 6, 7);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.matrix = matrix;
		assertMatrix(2, 3, 4, 5, 6, 7, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix_null()
	{
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 3, 4, 5, 6, 7);

		// Setting null keeps the matrix and makes the object 3D
		sprite.transform.matrix = null;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 0, 1], sprite.transform.matrix3D);

		// Setting matrix3D to null resets the transform
		sprite.transform.matrix3D = null;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.x = 30;
		sprite.y = 50;
		assertMatrix(1, 0, 0, 1, 30, 50, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix3D()
	{
		var sprite = new Sprite();

		var matrix3D = new Matrix3D();
		matrix3D.identity();
		sprite.transform.matrix3D = matrix3D;
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], sprite.transform.matrix3D);

		matrix3D.copyFrom(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])));
		Assert.isNull(sprite.transform.matrix);
		Assert.notNull(sprite.transform.matrix3D);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], matrix3D);

		// A skewed matrix is kept as it is
		sprite.transform.matrix3D = matrix3D;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		// Setting matrix to null changes nothing on a 3D object
		sprite.transform.matrix = null;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		// x and y write the translation and keep the rest
		sprite.x = 30;
		sprite.y = 50;
		Assert.isNull(sprite.transform.matrix);
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 30, 50, 8, 1], sprite.transform.matrix3D);

		// Setting matrix3D to null resets the whole transform, x and y included
		sprite.transform.matrix3D = null;
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_matrix3D_linked()
	{
		// From the FIXME notes of Ruffle's geom_transform test, which say what Flash does: the getter
		// returns the same object, and a Matrix3D that was set stays linked to the display object
		var sprite = new Sprite();
		var matrix3D = new Matrix3D();
		sprite.transform.matrix3D = matrix3D;

		Assert.isTrue(sprite.transform.matrix3D == sprite.transform.matrix3D);

		matrix3D.copyFrom(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])));
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1], sprite.transform.matrix3D);

		sprite.x = 30;
		sprite.y = 50;
		assertRawData([2, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 30, 50, 8, 1], matrix3D);
	}

	public function test_copyTransform2D()
	{
		var sprite1 = new Sprite();
		var sprite2 = new Sprite();

		sprite1.transform.matrix = new Matrix(1, 2, 3, 4, 5, 6);
		sprite2.transform = sprite1.transform;

		assertMatrix(1, 2, 3, 4, 5, 6, sprite1.transform.matrix);
		Assert.isNull(sprite1.transform.matrix3D);
		assertMatrix(1, 2, 3, 4, 5, 6, sprite2.transform.matrix);
		Assert.isNull(sprite2.transform.matrix3D);
	}

	public function test_copyTransform3D()
	{
		var sprite1 = new Sprite();
		var sprite2 = new Sprite();

		var matrix3D = new Matrix3D();
		matrix3D.appendRotation(1, Vector3D.Z_AXIS);
		matrix3D.appendScale(2, 3, 1);
		matrix3D.appendTranslation(5, 6, 0);
		sprite1.transform.matrix3D = matrix3D;
		sprite2.transform = sprite1.transform;

		var expected:Array<Float> = [
			1.9996954202651978, 0.05235721915960312, 0, 0,
			-0.03490481153130531, 2.9995431900024414, 0, 0,
			0, 0, 1, 0,
			5, 6, 0, 1
		];

		Assert.isNull(sprite1.transform.matrix);
		assertRawData(expected, sprite1.transform.matrix3D);
		Assert.isNull(sprite2.transform.matrix);
		assertRawData(expected, sprite2.transform.matrix3D);
	}

	public function test_perspectiveProjection()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.transform.perspectiveProjection);

		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		Assert.notNull(sprite.transform.perspectiveProjection);
		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.perspectiveProjection = null;
		Assert.isNull(sprite.transform.perspectiveProjection);
		Assert.equals(0.0, sprite.z);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);
	}

	public function test_perspectiveProjection_copiedWhenSet()
	{
		var sprite = new Sprite();
		var projection = new PerspectiveProjection();

		sprite.transform.perspectiveProjection = projection;

		// The display object's projection measures its focal length against the stage width
		var attached = sprite.transform.perspectiveProjection;
		Assert.equals(55.0, attached.fieldOfView);
		assertFloat32(focalLength(55, stageWidth()), attached.focalLength);
		assertPoint(250, 250, attached.projectionCenter);

		projection.fieldOfView = 100;
		assertFloat32(209.77491760253906, projection.focalLength);
		Assert.equals(55.0, sprite.transform.perspectiveProjection.fieldOfView);

		sprite.transform.perspectiveProjection.fieldOfView = 150;
		assertDouble(150, sprite.transform.perspectiveProjection.fieldOfView);
		assertFloat32(focalLength(150, stageWidth()), sprite.transform.perspectiveProjection.focalLength);
		Assert.equals(100.0, projection.fieldOfView);

		// Removing the display object's projection leaves the one it was copied from alone
		sprite.transform.perspectiveProjection = null;
		Assert.isNull(sprite.transform.perspectiveProjection);
		Assert.equals(100.0, projection.fieldOfView);
	}

	public function test_perspectiveProjection_linkedWhenRead()
	{
		var sprite = new Sprite();
		sprite.transform.perspectiveProjection = new PerspectiveProjection();

		sprite.transform.perspectiveProjection.fieldOfView = 100;
		assertDouble(100, sprite.transform.perspectiveProjection.fieldOfView);
		assertFloat32(focalLength(100, stageWidth()), sprite.transform.perspectiveProjection.focalLength);

		sprite.transform.perspectiveProjection.focalLength = 10000;
		assertDouble(fieldOfView(10000, stageWidth()), sprite.transform.perspectiveProjection.fieldOfView);
		Assert.equals(10000.0, sprite.transform.perspectiveProjection.focalLength);

		sprite.transform.perspectiveProjection.projectionCenter = new Point(10, 10);
		assertPoint(10, 10, sprite.transform.perspectiveProjection.projectionCenter);

		var projection1 = sprite.transform.perspectiveProjection;
		var projection2 = sprite.transform.perspectiveProjection;
		projection1.fieldOfView = 100;
		assertDouble(100, projection2.fieldOfView);
		assertDouble(100, sprite.transform.perspectiveProjection.fieldOfView);

		projection2.projectionCenter = new Point(20, 30);
		assertPoint(20, 30, projection1.projectionCenter);
		assertPoint(20, 30, sprite.transform.perspectiveProjection.projectionCenter);
	}

	public function test_perspectiveProjection_center()
	{
		var sprite = new Sprite();
		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		var projection = sprite.transform.perspectiveProjection;

		var input = new Point(10, 20);
		projection.projectionCenter = input;
		input.x = 100;
		input.y = 200;
		assertPoint(10, 20, projection.projectionCenter);

		var first = projection.projectionCenter;
		Assert.isFalse(first == projection.projectionCenter);
		first.x = 300;
		assertPoint(10, 20, projection.projectionCenter);

		// Setting the center of the projection that was assigned does not reach the display object
		var original = new PerspectiveProjection();
		input = new Point(11, 22);
		original.projectionCenter = input;
		sprite.transform.perspectiveProjection = original;
		input.x = 111;
		assertPoint(11, 22, original.projectionCenter);
		assertPoint(11, 22, sprite.transform.perspectiveProjection.projectionCenter);

		original.projectionCenter = new Point(33, 44);
		assertPoint(33, 44, original.projectionCenter);
		assertPoint(11, 22, sprite.transform.perspectiveProjection.projectionCenter);
	}

	public function test_getRelativeMatrix3D()
	{
		// No Flash output covers this; the expected values combine the transforms without projection
		var parent = new Sprite();
		var child = new Sprite();
		parent.addChild(child);

		parent.x = 10;
		parent.z = 100;
		child.y = 20;
		child.z = 5;

		// against a display object at the identity
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 10, 20, 105, 1], child.transform.getRelativeMatrix3D(new Sprite()));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 20, 5, 1], child.transform.getRelativeMatrix3D(parent));
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, -20, -5, 1], parent.transform.getRelativeMatrix3D(child));
	}

	public function test_matrix_oneValueAtATime()
	{
		// A matrix that differs from the current one in a single value is taken
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(2, 0, 0, 1, 0, 0);
		assertMatrix(2, 0, 0, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0, 1, 0, 0);
		assertMatrix(2, 0.5, 0, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 1, 0, 0);
		assertMatrix(2, 0.5, 0.25, 1, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 0, 0);
		assertMatrix(2, 0.5, 0.25, 3, 0, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 7, 0);
		assertMatrix(2, 0.5, 0.25, 3, 7, 0, sprite.transform.matrix);
		sprite.transform.matrix = new Matrix(2, 0.5, 0.25, 3, 7, 9);
		assertMatrix(2, 0.5, 0.25, 3, 7, 9, sprite.transform.matrix);
	}

	public function test_matrix_thenScale()
	{
		// The scale setters keep the rotation that a matrix gave
		var sprite = new Sprite();
		sprite.transform.matrix = new Matrix(0, 1, -1, 0, 0, 0);
		sprite.scaleX = 2;
		var matrix = sprite.transform.matrix;
		Assert.floatEquals(0, matrix.a, 1e-12);
		Assert.floatEquals(2, matrix.b, 1e-12);
		Assert.floatEquals(-1, matrix.c, 1e-12);
		Assert.floatEquals(0, matrix.d, 1e-12);
	}

	public function test_getRelativeMatrix3D_2D()
	{
		// Without 3D, the 2D transforms combined
		var parent = new Sprite();
		var child = new Sprite();
		parent.addChild(child);
		parent.rotation = 90;
		parent.x = 10;
		child.x = 5;

		var rawData = child.transform.getRelativeMatrix3D(new Sprite()).rawData;
		var expected:Array<Float> = [0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, 10, 5, 0, 1];
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], rawData[i], 1e-12, "rawData[" + i + "]");
		}
	}

	// The tests from here to the end of the #if check OpenFL's own rules where no Flash output says what
	// Flash Player does
	#if !flash
	public function test_matrix_sameMatrix()
	{
		// Setting the matrix the object has changes nothing, not even the rotation it reads back
		var sprite = new Sprite();
		sprite.rotation = 180;
		sprite.transform.matrix = sprite.transform.matrix;
		Assert.equals(180.0, sprite.rotation);
	}

	public function test_concatenatedMatrix()
	{
		var sprite = new Sprite();
		sprite.x = 5;
		assertMatrix(1, 0, 0, 1, 5, 0, sprite.transform.concatenatedMatrix);

		sprite.z = 0;
		Assert.isNull(sprite.transform.concatenatedMatrix);
	}

	public function test_withoutDisplayObject()
	{
		// A Transform made for no display object takes a matrix without failing
		var transform = new Transform(null);
		transform.matrix = new Matrix(2, 0, 0, 2, 0, 0);
		transform.matrix3D = new Matrix3D();
		Assert.pass();
	}

	public function test_perspectiveProjection_removed()
	{
		// A projection read before the display object's was removed reads the defaults, and changes
		// made through it are dropped
		var sprite = new Sprite();
		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		var projection = sprite.transform.perspectiveProjection;
		sprite.transform.perspectiveProjection = null;

		Assert.equals(55.0, projection.fieldOfView);
		assertFloat32(focalLength(55, stageWidth()), projection.focalLength);
		assertPoint(250, 250, projection.projectionCenter);

		projection.fieldOfView = 100;
		projection.focalLength = 10;
		projection.projectionCenter = new Point(1, 2);
		Assert.equals(55.0, projection.fieldOfView);
		assertPoint(250, 250, projection.projectionCenter);
		Assert.isNull(sprite.transform.perspectiveProjection);
	}
	#end

	private static function stageWidth():Float
	{
		return Lib.current.stage != null ? Lib.current.stage.stageWidth : 500;
	}

	private static function focalLength(fieldOfView:Float, width:Float):Float
	{
		return (width / 2) / Math.tan(fieldOfView * Math.PI / 360);
	}

	private static function fieldOfView(focalLength:Float, width:Float):Float
	{
		return 2 * Math.atan((width / 2) / focalLength) * 180 / Math.PI;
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

	// Flash keeps Matrix3D values as 32-bit floats, so they are compared within a 32-bit step
	private static function assertRawData(expected:Array<Float>, matrix3D:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		Assert.notNull(matrix3D, null, pos);
		if (matrix3D == null) return;
		var rawData = matrix3D.rawData;
		Assert.equals(16, rawData.length, null, pos);
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], rawData[i], Math.abs(expected[i]) * 1.2e-7 + 1e-12, "rawData[" + i + "]", pos);
		}
	}
}

package;

import openfl.display.Sprite;
import openfl.geom.Matrix;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's perspective_projection,
// perspective_projection_basic and perspective_projection_center tests.
class Transform3DTest extends Test
{
	public function test_perspectiveProjection()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.transform.perspectiveProjection);

		sprite.transform.perspectiveProjection = new PerspectiveProjection();
		Assert.notNull(sprite.transform.perspectiveProjection);
		assertMatrix(1, 0, 0, 1, 0, 0, sprite.transform.matrix);
		Assert.isNull(sprite.transform.matrix3D);

		sprite.transform.perspectiveProjection = null;
		Assert.isNull(sprite.transform.perspectiveProjection);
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
}

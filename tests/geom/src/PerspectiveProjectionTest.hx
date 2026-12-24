package;

import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.geom.Matrix3D;
import openfl.geom.PerspectiveProjection;
import openfl.geom.Point;
import utest.Assert;
import utest.Test;

// The expected values are Flash Player's output in Ruffle's perspective_projection and
// perspective_projection_center tests. A PerspectiveProjection that belongs to no display object
// measures its focal length against a width of 500, whatever the stage size.
class PerspectiveProjectionTest extends Test
{
	public function test_new_()
	{
		var projection = new PerspectiveProjection();

		Assert.equals(55.0, projection.fieldOfView);
		assertFloat32(480.24554443359375, projection.focalLength);
		Assert.equals(250.0, projection.projectionCenter.x);
		Assert.equals(250.0, projection.projectionCenter.y);
	}

	public function test_fieldOfView()
	{
		var projection = new PerspectiveProjection();

		projection.fieldOfView = 1;
		Assert.equals(1.0, projection.fieldOfView);
		assertFloat32(28647.1640625, projection.focalLength);

		projection.fieldOfView = 2;
		assertFloat32(14322.490234375, projection.focalLength);

		projection.fieldOfView = 60;
		assertFloat32(433.0126953125, projection.focalLength);

		projection.fieldOfView = 100;
		Assert.equals(100.0, projection.fieldOfView);
		assertFloat32(209.77491760253906, projection.focalLength);

		projection.fieldOfView = 179;
		Assert.equals(179.0, projection.fieldOfView);
		assertFloat32(2.1817169189453125, projection.focalLength);
	}

	public function test_fieldOfView_range()
	{
		var projection = new PerspectiveProjection();

		projection.fieldOfView = 0.001;
		Assert.equals(0.001, projection.fieldOfView);
		projection.fieldOfView = 179.999;
		Assert.equals(179.999, projection.fieldOfView);

		#if flash
		// More than 0 and less than 180, as AIR 32 gives
		assertArgumentError(2182, function() projection.fieldOfView = 0);
		assertArgumentError(2182, function() projection.fieldOfView = 180);
		assertArgumentError(2182, function() projection.fieldOfView = -10);
		assertArgumentError(2182, function() projection.fieldOfView = 200);
		assertArgumentError(2182, function() projection.fieldOfView = Math.NaN);
		Assert.equals(179.999, projection.fieldOfView);
		#else
		// OpenFL keeps any other angle, as it always has
		projection.fieldOfView = 0;
		Assert.equals(0.0, projection.fieldOfView);
		Assert.equals(Math.POSITIVE_INFINITY, projection.focalLength);
		projection.fieldOfView = 180;
		Assert.equals(180.0, projection.fieldOfView);
		Assert.equals(0.0, projection.focalLength);
		assertRawData([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);
		projection.fieldOfView = -10;
		Assert.equals(-10.0, projection.fieldOfView);
		Assert.floatEquals(-2857.51, projection.focalLength, 0.01);
		projection.fieldOfView = 200;
		Assert.equals(200.0, projection.fieldOfView);
		Assert.floatEquals(-44.08, projection.focalLength, 0.01);
		projection.fieldOfView = Math.NaN;
		Assert.isTrue(Math.isNaN(projection.fieldOfView));
		Assert.isTrue(Math.isNaN(projection.focalLength));
		projection.fieldOfView = 60;
		Assert.equals(60.0, projection.fieldOfView);
		#end
	}

	public function test_focalLength()
	{
		var projection = new PerspectiveProjection();

		projection.focalLength = 1;
		assertDouble(179.54163620849178, projection.fieldOfView);
		Assert.equals(1.0, projection.focalLength);

		projection.focalLength = 10;
		assertDouble(175.41877991472293, projection.fieldOfView);
		Assert.equals(10.0, projection.focalLength);

		projection.focalLength = 480;
		assertDouble(55.02400524770291, projection.fieldOfView);

		projection.focalLength = 999;
		assertDouble(28.099475055708687, projection.fieldOfView);

		projection.focalLength = 10000;
		assertDouble(2.864192368329286, projection.fieldOfView);
		Assert.equals(10000.0, projection.focalLength);
	}

	public function test_focalLength_range()
	{
		var projection = new PerspectiveProjection();

		projection.focalLength = 0.001;
		assertFloat32(0.001, projection.focalLength);

		#if flash
		// More than 0, and a number, as AIR 32 gives
		assertArgumentError(2186, function() projection.focalLength = 0);
		assertArgumentError(2186, function() projection.focalLength = -1);
		assertArgumentError(2186, function() projection.focalLength = Math.NaN);
		assertArgumentError(2186, function() projection.focalLength = Math.POSITIVE_INFINITY);
		assertFloat32(0.001, projection.focalLength);
		#else
		// OpenFL keeps any other length, as it always has
		projection.focalLength = 0;
		Assert.equals(0.0, projection.focalLength);
		projection.focalLength = -1;
		Assert.equals(-1.0, projection.focalLength);
		projection.focalLength = Math.POSITIVE_INFINITY;
		Assert.equals(Math.POSITIVE_INFINITY, projection.focalLength);
		projection.focalLength = Math.NaN;
		Assert.isTrue(Math.isNaN(projection.focalLength));
		projection.focalLength = 480;
		Assert.equals(480.0, projection.focalLength);
		#end
	}

	public function test_projectionCenter()
	{
		var projection = new PerspectiveProjection();

		projection.projectionCenter = new Point(0, 0);
		Assert.equals(0.0, projection.projectionCenter.x);
		Assert.equals(0.0, projection.projectionCenter.y);

		projection.projectionCenter = new Point(100, -100);
		Assert.equals(100.0, projection.projectionCenter.x);
		Assert.equals(-100.0, projection.projectionCenter.y);

		projection.projectionCenter = new Point(1000, 10);
		Assert.equals(1000.0, projection.projectionCenter.x);
		Assert.equals(10.0, projection.projectionCenter.y);

		// The center changes neither the field of view nor the focal length
		projection.focalLength = 10000;
		projection.projectionCenter = new Point(0, 0);
		assertDouble(2.864192368329286, projection.fieldOfView);
		Assert.equals(10000.0, projection.focalLength);
	}

	public function test_projectionCenter_copies()
	{
		var projection = new PerspectiveProjection();

		var input = new Point(10, 20);
		projection.projectionCenter = input;
		assertPoint(10, 20, projection.projectionCenter);

		input.x = 100;
		input.y = 200;
		assertPoint(10, 20, projection.projectionCenter);

		var first = projection.projectionCenter;
		var second = projection.projectionCenter;
		Assert.isFalse(first == second);
		Assert.isFalse(first == input);

		first.x = 300;
		first.y = 400;
		assertPoint(10, 20, projection.projectionCenter);
	}

	public function test_projectionCenter_null()
	{
		var projection = new PerspectiveProjection();
		projection.projectionCenter = new Point(10, 20);

		#if flash
		var errorID = 0;
		try
		{
			projection.projectionCenter = null;
		}
		catch (e:TypeError)
		{
			errorID = e.errorID;
		}

		Assert.equals(2007, errorID);
		assertPoint(10, 20, projection.projectionCenter);

		projection.fieldOfView = 60;
		assertPoint(10, 20, projection.projectionCenter);
		#else
		// OpenFL has no center then, and gives no matrix, as it always has
		projection.projectionCenter = null;
		Assert.isNull(projection.projectionCenter);
		Assert.isNull(projection.toMatrix3D());
		var output = new Matrix3D();
		Assert.isNull(projection.toMatrix3DToOutput(output));
		Assert.equals(1.0, output.rawData[0]);

		projection.fieldOfView = 60;
		Assert.isNull(projection.projectionCenter);
		projection.projectionCenter = new Point(30, 40);
		assertPoint(30, 40, projection.projectionCenter);
		Assert.notNull(projection.toMatrix3D());
		#end
	}

	public function test_toMatrix3D()
	{
		var projection = new PerspectiveProjection();

		assertRawData([480.24554443359375, 0, 0, 0, 0, 480.24554443359375, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.fieldOfView = 1;
		assertRawData([28647.1640625, 0, 0, 0, 0, 28647.1640625, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.fieldOfView = 100;
		assertRawData([209.77491760253906, 0, 0, 0, 0, 209.77491760253906, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.fieldOfView = 179;
		assertRawData([2.1817169189453125, 0, 0, 0, 0, 2.1817169189453125, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.focalLength = 1;
		assertRawData([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.focalLength = 10;
		assertRawData([10, 0, 0, 0, 0, 10, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);

		projection.focalLength = 10000;
		assertRawData([10000, 0, 0, 0, 0, 10000, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);
	}

	public function test_toMatrix3D_center()
	{
		// Flash's output is for the default center, (250, 250), in a 300x200 movie: rawData[12] and
		// rawData[13] stay 0, so the matrix does not hold the center against the stage size
		var projection = new PerspectiveProjection();
		var rawData = projection.toMatrix3D().rawData;
		Assert.equals(0.0, rawData[12]);
		Assert.equals(0.0, rawData[13]);

		// AIR 32 gives these for any other one too
		projection.projectionCenter = new Point(10, 20);
		assertRawData([480.24554443359375, 0, 0, 0, 0, 480.24554443359375, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0], projection.toMatrix3D().rawData);
	}

	// A 32-bit float step of `expected`: Flash rounds the focal length to a 32-bit float, and its result
	// can be one step away from the rounded double formula
	private static function assertFloat32(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1.2e-7, null, pos);
	}

	private static function assertDouble(expected:Float, actual:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, actual, Math.abs(expected) * 1e-13, null, pos);
	}

	private static function assertPoint(x:Float, y:Float, point:Point, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(x, point.x, null, pos);
		Assert.equals(y, point.y, null, pos);
	}

	private static function assertRawData(expected:Array<Float>, actual:openfl.Vector<Float>, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(16, actual.length, null, pos);
		for (i in 0...16)
		{
			Assert.floatEquals(expected[i], actual[i], Math.abs(expected[i]) * 1.2e-7, "rawData[" + i + "]", pos);
		}
	}

	private static function assertArgumentError(errorID:Int, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var thrownID = 0;
		try
		{
			f();
		}
		catch (e:ArgumentError)
		{
			thrownID = e.errorID;
		}

		Assert.equals(errorID, thrownID, "the ArgumentError's errorID", pos);
	}
}

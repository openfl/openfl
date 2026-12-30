package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.geom.Matrix3D;
import openfl.geom.Orientation3D;
import openfl.geom.Vector3D;
import openfl.Vector;
import utest.Assert;
import utest.Test;

class Matrix3DTest extends Test
{
	public function test_new_()
	{
		var identity = Vector.ofArray([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]);
		var matrix = Vector.ofArray([3.0, 2.0, 7.0, 1.0, 5.0, 1.0, 1.1, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 3.2, 1.0]);

		var matrix3D = new Matrix3D();

		assertMatrix3DnearEquals(new Matrix3D(identity), matrix3D);

		matrix3D = new Matrix3D(matrix);

		assertMatrix3DnearEquals(new Matrix3D(matrix), matrix3D);
	}

	public function test_determinant()
	{
		var matrix3D = setupTestMatrix3D();

		Assert.isTrue(nearEquals(3.2639, matrix3D.determinant));
	}

	public function test_position()
	{
		var matrix3D = new Matrix3D();
		matrix3D.position = new Vector3D(10, 20, 30, 40);

		Assert.equals(10, matrix3D.position.x);
		Assert.equals(20, matrix3D.position.y);
		Assert.equals(30, matrix3D.position.z);

		matrix3D.position = null;
		Assert.equals(10, matrix3D.position.x);
		Assert.equals(20, matrix3D.position.y);
		Assert.equals(30, matrix3D.position.z);
		Assert.equals(0, matrix3D.position.w);
		Assert.equals(1, matrix3D.rawData[15]);

		matrix3D.rawData[15] = 40;

		Assert.equals(0, matrix3D.position.w);
	}

	public function test_rawData()
	{
		var matrix3D = new Matrix3D();
		matrix3D.rawData = Vector.ofArray([1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0, 2.1, 2.2, 2.3, 2.4, 2.5]);

		Assert.isTrue(nearEquals(1.0, matrix3D.rawData[0]));
		Assert.isTrue(nearEquals(1.1, matrix3D.rawData[1]));
		Assert.isTrue(nearEquals(1.2, matrix3D.rawData[2]));
		Assert.isTrue(nearEquals(1.3, matrix3D.rawData[3]));
		Assert.isTrue(nearEquals(1.4, matrix3D.rawData[4]));
		Assert.isTrue(nearEquals(1.5, matrix3D.rawData[5]));
		Assert.isTrue(nearEquals(1.6, matrix3D.rawData[6]));
		Assert.isTrue(nearEquals(1.7, matrix3D.rawData[7]));
		Assert.isTrue(nearEquals(1.8, matrix3D.rawData[8]));
		Assert.isTrue(nearEquals(1.9, matrix3D.rawData[9]));
		Assert.isTrue(nearEquals(2.0, matrix3D.rawData[10]));
		Assert.isTrue(nearEquals(2.1, matrix3D.rawData[11]));
		Assert.isTrue(nearEquals(2.2, matrix3D.rawData[12]));
		Assert.isTrue(nearEquals(2.3, matrix3D.rawData[13]));
		Assert.isTrue(nearEquals(2.4, matrix3D.rawData[14]));
		Assert.isTrue(nearEquals(2.5, matrix3D.rawData[15]));
	}

	public function test_rawDataIsCopied()
	{
		var matrix3D = new Matrix3D();
		var numbers = Vector.ofArray([1.0, 2.0, 3.0, 4.0, 1.0, 2.0, 3.0, 4.0, 1.0, 2.0, 3.0, 4.0, 1.0, 2.0, 3.0, 4.0]);
		matrix3D.rawData = numbers;
		numbers[0] = 99;
		Assert.equals("1 2 3 4 1 2 3 4 1 2 3 4 1 2 3 4", numbersOf(matrix3D));

		// Only 16 numbers make a matrix
		matrix3D.rawData = Vector.ofArray([0.0, 0.0, 10.0, 0.0, 10.0, 10.0]);
		matrix3D.rawData = Vector.ofArray([for (i in 0...17) 0.0]);
		matrix3D.rawData = null;
		Assert.equals("1 2 3 4 1 2 3 4 1 2 3 4 1 2 3 4", numbersOf(matrix3D));
	}

	public function test_determinantWithoutTranslation()
	{
		var matrix3D = new Matrix3D();
		matrix3D.appendScale(2, 3, 4);
		matrix3D.appendTranslation(Math.POSITIVE_INFINITY, Math.NaN, 1);
		Assert.equals(24, matrix3D.determinant);

		matrix3D = new Matrix3D(Vector.ofArray([2.0, 1.0, 3.0, 1.0, 4.0, 1.0, 5.0, 9.0, 2.0, 6.0, 5.0, 3.0, 5.0, 8.0, 9.0, 7.0]));
		Assert.floatEquals(-38, matrix3D.determinant, 1e-5);

		matrix3D = new Matrix3D(Vector.ofArray([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 5.0, 6.0, 7.0, 2.0]));
		Assert.equals(2, matrix3D.determinant);
	}

	public function test_rotationWithoutAxis()
	{
		// Flash leaves the cosine: nothing changes at 0 degrees, and everything is scaled around the pivot at others
		var matrix3D = new Matrix3D();
		matrix3D.appendTranslation(5, 6, 7);
		matrix3D.appendRotation(0, new Vector3D(), new Vector3D(1, 2, 3));
		matrix3D.prependRotation(0, new Vector3D(), new Vector3D(1, 2, 3));
		Assert.equals("1 0 0 0 0 1 0 0 0 0 1 0 5 6 7 1", numbersOf(matrix3D));

		matrix3D = new Matrix3D();
		matrix3D.appendRotation(30, new Vector3D(), new Vector3D(1, 2, 3));
		Assert.floatEquals(0.8660253882408142, matrix3D.rawData[0], 1e-6);
		Assert.floatEquals(0.8660253882408142, matrix3D.rawData[5], 1e-6);
		Assert.floatEquals(0.8660253882408142, matrix3D.rawData[10], 1e-6);
		Assert.floatEquals(0.1339746117591858, matrix3D.rawData[12], 1e-6);
		Assert.floatEquals(0.2679492235183716, matrix3D.rawData[13], 1e-6);
		Assert.floatEquals(0.40192389488220215, matrix3D.rawData[14], 1e-6);

		matrix3D = new Matrix3D();
		matrix3D.prependRotation(180, new Vector3D(), new Vector3D(1, 2, 3));
		Assert.floatEquals(-1, matrix3D.rawData[0], 1e-6);
		Assert.floatEquals(6, matrix3D.rawData[14], 1e-6);

	}

	public function test_recomposeWithout()
	{
		var matrix3D = new Matrix3D();
		matrix3D.appendTranslation(5, 6, 7);

		var components = new Vector<Vector3D>();
		components.push(new Vector3D(1, 2, 3));
		components.push(new Vector3D());
		Assert.isFalse(matrix3D.recompose(components));
		components.push(null);
		Assert.isFalse(matrix3D.recompose(components));
		Assert.equals("1 0 0 0 0 1 0 0 0 0 1 0 5 6 7 1", numbersOf(matrix3D));

		// A scale of 0 is one like any other
		components[2] = new Vector3D(1, 0, 2);
		Assert.isTrue(matrix3D.recompose(components));
		Assert.equals("1 0 0 0 0 0 0 0 0 0 2 0 1 2 3 1", numbersOf(matrix3D));
	}

	public function test_missingArguments()
	{
		var matrix3D = new Matrix3D();
		var numbers = new Vector<Float>(16);

		assertMissing("lhs", function() matrix3D.append(null));
		assertMissing("rhs", function() matrix3D.prepend(null));
		assertMissing("axis", function() matrix3D.appendRotation(30, null));
		assertMissing("axis", function() matrix3D.prependRotation(30, null));
		assertMissing("vector3D", function() matrix3D.copyColumnFrom(1, null));
		assertMissing("vector3D", function() matrix3D.copyColumnTo(1, null));
		assertMissing("vector3D", function() matrix3D.copyRowFrom(1, null));
		assertMissing("vector3D", function() matrix3D.copyRowTo(1, null));
		assertMissing("source", function() matrix3D.copyFrom(null));
		assertMissing("dest", function() matrix3D.copyToMatrix3D(null));
		assertMissing("source", function() matrix3D.copyRawDataFrom(null, 0, true));
		assertMissing("dest", function() matrix3D.copyRawDataTo(null, 0, true));
		assertMissing("vector", function() matrix3D.deltaTransformVector(null));
		assertMissing("vector", function() matrix3D.transformVector(null));
		assertMissing("vin", function() matrix3D.transformVectors(null, numbers));
		assertMissing("vout", function() matrix3D.transformVectors(numbers, null));
		assertMissing("components", function() matrix3D.recompose(null));
		assertMissing("toMat", function() matrix3D.interpolateTo(null, 0.5));

		Assert.equals("1 0 0 0 0 1 0 0 0 0 1 0 0 0 0 1", numbersOf(matrix3D));
	}

	private function assertMissing(parameter:String, call:Void->Void):Void
	{
		var message = "nothing thrown";

		try
		{
			call();
		}
		catch (error:TypeError)
		{
			message = error.message;
		}

		Assert.equals("Error #2007: Parameter " + parameter + " must be non-null.", message);
	}

	private function numbersOf(matrix3D:Matrix3D):String
	{
		// Without the sign of a 0
		return [for (number in matrix3D.rawData) number == 0 ? 0.0 : number].join(" ");
	}

	public function test_append()
	{
		var matrix3D = setupTestMatrix3D();
		matrix3D.append(new Matrix3D(Vector.ofArray([
			1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0
		])));

		var expected = new Matrix3D(Vector.ofArray([
			64.28496551513672,
			72.80441284179688,
			81.32386779785156,
			89.84331512451172,
			2.8154678344726563,
			3.088881254196167,
			3.362294912338257,
			3.635709047317505,
			-5.6544413566589355,
			-4.923484802246094,
			-4.19252872467041,
			-3.461571216583252,
			9090.5439453125,
			10123.5390625,
			11156.533203125,
			12189.5283203125
		]));

		assertMatrix3DnearEquals(expected, matrix3D);
	}

	public function test_appendRotation()
	{
		var matrix3D = setupTestMatrix3D();

		// Append rotations
		matrix3D.appendRotation(25, Vector3D.X_AXIS);
		matrix3D.appendRotation(-35, Vector3D.Y_AXIS);
		matrix3D.appendRotation(45, Vector3D.Z_AXIS);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var rotation = v1[1];
		var expectedRotation = v2[1];
		var expectedRotatedMatrix3D = new Matrix3D(Vector.ofArray([
			-0.3636549711227417, -3.372683525085449,  5.835120677947998, 0, 0.21577900648117065, -0.3639894127845764, 0.28737783432006836, 0,
			 0.9405853152275085, 1.4176323413848877, 0.2845056653022766, 0, -126.25172424316406,  -620.2042846679688,   740.5840454101563, 1
		]));

		assertVector3DnearEquals(expectedRotation, rotation);

		// Test the rotation matches to the rotation values in Flash
		assertMatrix3DnearEquals(expectedRotatedMatrix3D, matrix3D);
	}

	public function test_appendScale()
	{
		var matrix3D = setupTestMatrix3D();
		matrix3D.appendScale(3, 5, 7);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var scale = v1[2];
		var expectedScale = v2[2];
		var expectedScaledMatrix3D = new Matrix3D(Vector.ofArray([
			3.5480880737304688,
			3.6606297492980957,
			46.23238754272461,
			0,
			0.23695658147335052,
			-1.2332863807678223,
			3.0875978469848633,
			0,
			4.587393760681152,
			0,
			-5.587223052978516,
			0,
			-22.75981330871582,
			338.8786315917969,
			6802.64013671875,
			1
		]));

		assertVector3DnearEquals(expectedScale, scale);

		// Test the scaling matches to the scaling values in Flash
		assertMatrix3DnearEquals(expectedScaledMatrix3D, matrix3D);
	}

	public function test_appendTranslation()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.appendTranslation;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		matrix3D.appendTranslation(123, -456, 789);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var translation = v1[0];
		var expectedTranslation = v2[0];
		var expectedTranslatedMatrix3D = new Matrix3D(Vector.ofArray([
			1.182695984840393,
			0.7321259379386902,
			6.604626655578613,
			0,
			0.07898552715778351,
			-0.24665726721286774,
			0.4410853981971741,
			0,
			1.529131293296814,
			0,
			-0.7981747388839722,
			0,
			115.41339874267578,
			-388.2242736816406,
			1760.8056640625,
			1
		]));

		assertVector3DnearEquals(expectedTranslation, translation);

		// Test the translation matches to the translation values in Flash
		assertMatrix3DnearEquals(expectedTranslatedMatrix3D, matrix3D);
	}

	public function test_clone()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.clone;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();

		var clone = matrix3D.clone();

		assertMatrix3DnearEquals(clone, matrix3D);
	}

	public function test_copyColumnFrom()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyColumnFrom;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		matrix3D.copyColumnFrom(0, new Vector3D(1, 2, 3, 4));
		matrix3D.copyColumnFrom(1, new Vector3D(5, 6, 7, 8));
		matrix3D.copyColumnFrom(2, new Vector3D(9, 10, 11, 12));
		matrix3D.copyColumnFrom(3, new Vector3D(13, 14, 15, 16));

		var m2 = new Matrix3D(Vector.ofArray([
			1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0
		]));

		assertMatrix3DnearEquals(m2, matrix3D);
	}

	public function test_copyColumnTo()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyColumnTo;

		Assert.notNull(exists);

		matrix3D = new Matrix3D(Vector.ofArray([
			1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0
		]));

		var v0 = new Vector3D();
		var v1 = new Vector3D();
		var v2 = new Vector3D();
		var v3 = new Vector3D();
		matrix3D.copyColumnTo(0, v0);
		matrix3D.copyColumnTo(1, v1);
		matrix3D.copyColumnTo(2, v2);
		matrix3D.copyColumnTo(3, v3);

		// Test the values as expected in Flash
		assertVector3DnearEquals(new Vector3D(1, 2, 3, 4), v0);
		assertVector3DnearEquals(new Vector3D(5, 6, 7, 8), v1);
		assertVector3DnearEquals(new Vector3D(9, 10, 11, 12), v2);
		assertVector3DnearEquals(new Vector3D(13, 14, 15, 16), v3);
	}

	public function test_copyFrom()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyFrom;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		var m2 = new Matrix3D(Vector.ofArray([
			1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0
		]));
		matrix3D.copyFrom(m2);

		assertMatrix3DnearEquals(m2, matrix3D);
	}

	public function test_copyRawDataFrom()
	{
		var numbers = new Vector<Float>();

		for (i in 0...20)
		{
			numbers.push(i);
		}

		var matrix3D = new Matrix3D();
		matrix3D.copyRawDataFrom(numbers);

		// the four numbers after the matrix are left out
		Assert.equals("0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15", numbersOf(matrix3D));

		matrix3D.copyRawDataFrom(numbers, 4);

		Assert.equals("4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19", numbersOf(matrix3D));

		matrix3D.copyRawDataFrom(numbers, 1, true);

		Assert.equals("1 5 9 13 2 6 10 14 3 7 11 15 4 8 12 16", numbersOf(matrix3D));

		var errorID = 0;

		try
		{
			matrix3D.copyRawDataFrom(numbers, 21);
		}
		catch (error:ArgumentError)
		{
			errorID = error.errorID;
		}

		Assert.equals(2004, errorID);
		Assert.equals("1 5 9 13 2 6 10 14 3 7 11 15 4 8 12 16", numbersOf(matrix3D));
	}

	public function test_copyRawDataTo()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyRawDataTo;

		Assert.notNull(exists);
	}

	public function test_copyRowFrom()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyRowFrom;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		matrix3D.copyRowFrom(0, new Vector3D(1, 2, 3, 4));
		matrix3D.copyRowFrom(1, new Vector3D(5, 6, 7, 8));
		matrix3D.copyRowFrom(2, new Vector3D(9, 10, 11, 12));
		matrix3D.copyRowFrom(3, new Vector3D(13, 14, 15, 16));

		var m2 = new Matrix3D(Vector.ofArray([
			1.0, 5.0, 9.0, 13.0, 2.0, 6.0, 10.0, 14.0, 3.0, 7.0, 11.0, 15.0, 4.0, 8.0, 12.0, 16.0
		]));

		// Test the values as expected in Flash
		assertMatrix3DnearEquals(m2, matrix3D);
	}

	public function test_copyRowTo()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyRowTo;

		Assert.notNull(exists);

		matrix3D = new Matrix3D(Vector.ofArray([
			1.0, 5.0, 9.0, 13.0, 2.0, 6.0, 10.0, 14.0, 3.0, 7.0, 11.0, 15.0, 4.0, 8.0, 12.0, 16.0
		]));

		var v0 = new Vector3D();
		var v1 = new Vector3D();
		var v2 = new Vector3D();
		var v3 = new Vector3D();
		matrix3D.copyRowTo(0, v0);
		matrix3D.copyRowTo(1, v1);
		matrix3D.copyRowTo(2, v2);
		matrix3D.copyRowTo(3, v3);

		// Test the values as expected in Flash
		assertVector3DnearEquals(new Vector3D(1, 2, 3, 4), v0);
		assertVector3DnearEquals(new Vector3D(5, 6, 7, 8), v1);
		assertVector3DnearEquals(new Vector3D(9, 10, 11, 12), v2);
		assertVector3DnearEquals(new Vector3D(13, 14, 15, 16), v3);
	}

	public function test_copyToMatrix3D()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.copyToMatrix3D;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();

		var copy = new Matrix3D();
		matrix3D.copyToMatrix3D(copy);

		// Test the values as expected in Flash
		assertMatrix3DnearEquals(copy, matrix3D);
	}

	public function test_decompose()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.decompose;

		Assert.notNull(exists);

		var recomposed = new Matrix3D();

		matrix3D = setupTestMatrix3D();
		var v1 = matrix3D.decompose(Orientation3D.QUATERNION);
		recomposed.recompose(matrix3D.decompose(Orientation3D.QUATERNION), Orientation3D.QUATERNION);
		var v2 = recomposed.decompose(Orientation3D.QUATERNION);
		var translation = v1[0];
		var rotation = v1[1];
		var scale = v1[2];

		assertVector3DnearEquals(v1[0], v2[0], 0.1);
		assertVector3DnearEquals(v1[1], v2[1], 0.1);
		assertVector3DnearEquals(v1[2], v2[2], 0.25);

		// AIR 32 gives these
		assertVector3DnearEquals(new Vector3D(-7.586604595184326, 67.77572631835938, 971.8057250976563, 0), translation, 1e-4);
		assertVector3DnearEquals(new Vector3D(6.749508857727051, 0.2938079237937927, 1.6458806991577148, 0), scale, 1e-5);
		assertVector3DnearEquals(new Vector3D(0.7657665610313416, 0.041654616594314575, 0.6408208608627319, 0.034858036786317825), rotation, 1e-5);
		Assert.floatEquals(0.034858036786317825, rotation.w, 1e-5);

		matrix3D = setupTestMatrix3D();
		v1 = matrix3D.decompose(Orientation3D.AXIS_ANGLE);
		recomposed.recompose(matrix3D.decompose(Orientation3D.AXIS_ANGLE), Orientation3D.AXIS_ANGLE);
		v2 = recomposed.decompose(Orientation3D.AXIS_ANGLE);
		translation = v1[0];
		rotation = v1[1];
		scale = v1[2];

		assertVector3DnearEquals(v1[0], v2[0]);
		assertVector3DnearEquals(v1[1], v2[1]);
		assertVector3DnearEquals(v1[2], v2[2]);

		// AIR 32 gives these
		assertVector3DnearEquals(new Vector3D(-7.586604595184326, 67.77572631835938, 971.8057250976563, 0), translation, 1e-4);
		assertVector3DnearEquals(new Vector3D(6.749508857727051, 0.2938079237937927, 1.6458806991577148, 0), scale, 1e-5);
		assertVector3DnearEquals(new Vector3D(0.7662321925163269, 0.04167994484305382, 0.6412105560302734, 3.0718624591827393), rotation, 1e-5);
		Assert.floatEquals(3.0718624591827393, rotation.w, 1e-5);

		matrix3D = setupTestMatrix3D();
		v1 = matrix3D.decompose();
		recomposed.recompose(matrix3D.decompose());
		v2 = recomposed.decompose();
		translation = v1[0];
		rotation = v1[1];
		scale = v1[2];

		assertVector3DnearEquals(v1[0], v2[0]);
		assertVector3DnearEquals(v1[1], v2[1]);
		assertVector3DnearEquals(v1[2], v2[2]);

		// AIR 32 gives these
		assertVector3DnearEquals(new Vector3D(-7.586604595184326, 67.77572631835938, 971.8057250976563, 0), translation, 1e-4);
		assertVector3DnearEquals(new Vector3D(6.749508857727051, 0.2938079237937927, 1.6458806991577148, 0), scale, 1e-5);
		assertVector3DnearEquals(new Vector3D(2.59696102142334, -1.3632254600524902, 0.5542957782745361, 0), rotation, 1e-5);
	}

	public function test_decomposeAsFlash()
	{
		// AIR 32 gives these: the axes are made perpendicular first, so a skew is dropped, a mirrored
		// matrix gets a negative z scale, Euler angles have no special case at 90 degrees, and the axis and
		// angle are those of the quaternion; recompose() then gives the matrix without the skew
		checkDecompose(new Matrix3D(Vector.ofArray([2.0, 3, 0, 0, 4, 5, 0, 0, 0, 0, 1, 0, 6, 7, 8, 1])), [
			[[6, 7, 8, 0], [3.1415927410125732, 0, 0.9827937483787537, 1.3151302903214383e-30], [3.605551242828369, 0.5547003746032715, -1, 0], [2, 3, 0, 0,
				0.4615386128425598, -0.30769240856170654, -4.849344747981377e-8, 0, 7.274014990343858e-8, -4.849342971624537e-8, 1, 0, 6, 7, 8, 1]],
			[[6, 7, 8, 0], [0.8816746473312378, 0.47185787558555603, 0, 3.1415927410125732], [3.605551242828369, 0.5547003746032715, -1, 0],
				[2.0000007152557373, 2.999999761581421, 1.4873305076434917e-7, 0, 0.4615385830402374, -0.3076924681663513, -4.2755441853614684e-8, 0,
				4.1251126958741224e-8, -7.70784467363228e-8, 1, 0, 6, 7, 8, 1]],
			[[6, 7, 8, 0], [0.8816746473312378, 0.47185787558555603, 0, 0], [3.605551242828369, 0.5547003746032715, -1, 0], [2.000000238418579,
				2.999999761581421, 0, 0, 0.4615385830402374, -0.3076924979686737, 0, 0, 0, 0, 1.0000001192092896, 0, 6, 7, 8, 1]]
		]);
		checkDecompose(new Matrix3D(Vector.ofArray([1, 0.5, 0.2, 0, 0.3, 2, -0.4, 0, 0.1, 0.2, 3, 0, 10, 20, 30, 1])), [
			[[10, 20, 30, 0], [-0.34705862402915955, -0.17701314389705658, 0.46364760398864746, 7.303662660148766e-37], [1.1357816457748413, 1.759602665901184,
				2.793060541152954, 0], [1, 0.5, 0.19999998807907104, 0, -0.6457363963127136, 1.5271317958831787, -0.5891472697257996, 0, -0.8385368585586548,
				0.6428782939910889, 2.5854885578155518, 0, 10, 20, 30, 1]],
			[[10, 20, 30, 0], [-0.5162645578384399, -0.4352353513240814, 0.7375920414924622, 0.579001784324646], [1.1357816457748413, 1.759602665901184,
				2.793060541152954, 0], [1.000000238418579, 0.4999995231628418, 0.19999989867210388, 0, -0.6457359194755554, 1.527132272720337,
				-0.5891467332839966, 0, -0.8385359048843384, 0.6428778767585754, 2.585488796234131, 0, 10, 20, 30, 1]],
			[[10, 20, 30, 0], [-0.147380068898201, -0.12424834072589874, 0.2105632871389389, 0.9583864808082581], [1.1357816457748413, 1.759602665901184,
				2.793060541152954, 0], [1, 0.5, 0.20000001788139343, 0, -0.6457364559173584, 1.5271317958831787, -0.5891473293304443, 0, -0.8385369181632996,
				0.6428782939910889, 2.5854883193969727, 0, 10, 20, 30, 1]]
		]);
		{
			var m = new Matrix3D();
			m.appendScale(-1, 2, 3);
			m.appendRotation(30, Vector3D.X_AXIS);
			m.appendRotation(-50, Vector3D.Y_AXIS);
			m.appendRotation(70, Vector3D.Z_AXIS);
			checkDecompose(m, [
			[[0, 0, 0, 0], [2.6179938316345215, 0.8726646304130554, -1.919862151145935, 5.515499850117311e-35], [1, 1.9999998807907104, -3, 0],
				[-0.21984630823135376, -0.6040228009223938, -0.7660444378852844, 0, -1.889597773551941, -0.1274501532316208, 0.6427876353263855, 0,
				0.7288363575935364, -2.3832457065582275, 1.670011281967163, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [-0.6039068102836609, 0.6678408980369568, 0.43506920337677, 2.739185333251953], [1, 1.9999998807907104, -3, 0],
				[-0.21984627842903137, -0.6040226221084595, -0.7660444974899292, 0, -1.8895978927612305, -0.12745007872581482, 0.6427871584892273, 0,
				0.7288355827331543, -2.3832459449768066, 1.670011043548584, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [-0.5917240381240845, 0.6543683409690857, 0.42629244923591614, 0.19984884560108185], [1, 1.9999998807907104, -3, 0],
				[-0.21984633803367615, -0.6040228605270386, -0.7660444974899292, 0, -1.88959801197052, -0.12745027244091034, 0.642787516117096, 0,
				0.7288364171981812, -2.3832459449768066, 1.6700115203857422, 0, 0, 0, 0, 1]]
			]);
		}
		{
			var m = new Matrix3D();
			m.appendScale(1.5, 0.5, 2);
			m.appendRotation(20, Vector3D.X_AXIS);
			m.appendRotation(110, Vector3D.Y_AXIS);
			m.appendRotation(-30, Vector3D.Z_AXIS);
			m.appendTranslation(1, 2, 3);
			checkDecompose(m, [
			[[1, 2, 3, 0], [-2.7925267219543457, 1.2217304706573486, 2.6179938316345215, 5.515499850117311e-35], [1.5000001192092896, 0.4999999701976776,
				1.9999998807907104, 0], [-0.4442972242832184, 0.25651514530181885, -1.409538984298706, 0, 0.3740907609462738, 0.32655033469200134,
				-0.05848889797925949, 0, 1.1874189376831055, -1.4754185676574707, -0.6427875757217407, 0, 1, 2, 3, 1]],
			[[1, 2, 3, 0], [0.35428422689437866, 0.8751935362815857, -0.3294222354888916, 2.074012517929077], [1.5000001192092896, 0.4999999701976776,
				1.9999998807907104, 0], [-0.44429710507392883, 0.2565150856971741, -1.4095391035079956, 0, 0.3740907609462738, 0.32655036449432373,
				-0.058488886803388596, 0, 1.187419056892395, -1.4754185676574707, -0.6427873373031616, 0, 1, 2, 3, 1]],
			[[1, 2, 3, 0], [0.30499792098999023, 0.7534408569335938, -0.28359460830688477, 0.5087997913360596], [1.5000001192092896, 0.4999999701976776,
				1.9999998807907104, 0], [-0.444297194480896, 0.2565150856971741, -1.409538984298706, 0, 0.3740907609462738, 0.32655033469200134,
				-0.0584888719022274, 0, 1.187419056892395, -1.4754184484481812, -0.6427874565124512, 0, 1, 2, 3, 1]]
			]);
		}
		checkDecompose(new Matrix3D(Vector.ofArray([0.0, 0, -1, 0, 0.3, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1])), [
			[[0, 0, 0, 0], [0, 1.5707963705062866, 0, 5.515499850117311e-35], [1, 1.0440306663513184, 0.9578262567520142, 0], [-4.371138828673793e-8, 0, -1, 0,
				0, 1.0440306663513184, 0, 0, 0.9578262567520142, 0, -4.186791713323146e-8, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [0.14370587468147278, 0.9791308641433716, -0.14370590448379517, 1.591884732246399], [1, 1.0440306663513184, 0.9578262567520142, 0],
				[8.369552162434957e-9, -3.0577933074482644e-8, -1, 0, 0.30000001192092896, 1, -3.029093775808178e-8, 0, 0.9174311757087708,
				-0.2752293348312378, 1.6393876478559832e-8, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [0.10268118977546692, 0.6996117234230042, -0.10268120467662811, 0.6996117234230042], [1, 1.0440306663513184, 0.9578262567520142, 0],
				[1.1175870895385742e-8, -2.9802322387695313e-8, -1, 0, 0.30000001192092896, 1, -3.111453850124235e-8, 0, 0.917431116104126,
				-0.2752293348312378, 1.7840903865362634e-8, 0, 0, 0, 0, 1]]
		]);
		checkDecompose(new Matrix3D(Vector.ofArray([0.5, 0, 0, 0, 0.2, 0.5, 0, 0, 0.1, 0.1, 0.5, 0, 0, 0, 0, 1])), [
			[[0, 0, 0, 0], [0, 0, 0, 5.515499850117311e-35], [0.5, 0.5, 0.5, 0], [0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [0, 0, 0, 0], [0.5, 0.5, 0.5, 0], [0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 1]],
			[[0, 0, 0, 0], [0, 0, 0, 1], [0.5, 0.5, 0.5, 0], [0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0, 1]]
		]);
	}

	public function test_decomposeEdgesAsFlash()
	{
		// AIR 32 gives these: a mirrored matrix whose sign only the whole determinant shows; half turns and
		// more about axes leaning every way, each quaternion from its largest component; ties between the
		// largest go to the first (x, then y), and a trace of exactly 0 is not counted as above 0
		checkComponents(m3([-1.0, 2.0, -2.0, 0.0, -2.0, -2.0, -1.0, 0.0, 1.0, 0.5, 0.5, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[-0.4636474549770355, 0.7297276854515076, 2.0344438552856445, 2.0653636634095437e-35], [3, 3, -0.1666666865348816, 0]);
		checkComponents(m3([-1.0, 2.0, -2.0, 0.0, -2.0, -2.0, -1.0, 0.0, 1.0, 0.5, 0.5, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[-0.44721341133117676, 1.5993603597053152e-7, 0.8944272398948669, 2.3005239963531494], [3, 3, -0.1666666865348816, 0]);
		checkComponents(m3([-1.0, 2.0, -2.0, 0.0, -2.0, -2.0, -1.0, 0.0, 1.0, 0.5, 0.5, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[-0.4082481265068054, 1.4600095710193273e-7, 0.8164966106414795, 0.40824827551841736], [3, 3, -0.1666666865348816, 0]);
		checkComponents(m3([0.3282308546376024, -0.8956921938165306, 0.29999999999999993, 0.0, -0.8956921938165306, -0.19425625842204075, 0.39999999999999997,
			0.0, -0.29999999999999993, -0.39999999999999997, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[2.7089030742645264, -0.30469268560409546, -1.2195382118225098, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([0.3282308546376024, -0.8956921938165306, 0.29999999999999993, 0.0, -0.8956921938165306, -0.19425625842204075, 0.39999999999999997,
			0.0, -0.29999999999999993, -0.39999999999999997, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.800000011920929, -0.6000000834465027, 9.981885540355506e-9, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([0.3282308546376024, -0.8956921938165306, 0.29999999999999993, 0.0, -0.8956921938165306, -0.19425625842204075, 0.39999999999999997,
			0.0, -0.29999999999999993, -0.39999999999999997, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[0.7727406620979309, -0.5795555710792542, 9.641761167245022e-9, 0.2588190734386444], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.29999999999999993, -0.39999999999999997, 0.0, 0.29999999999999993, 0.3282308546376024, -0.8956921938165306,
			0.0, 0.39999999999999997, -0.8956921938165306, -0.19425625842204075, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[-1.7843672037124634, 0.41151684522628784, -2.808119535446167, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.29999999999999993, -0.39999999999999997, 0.0, 0.29999999999999993, 0.3282308546376024, -0.8956921938165306,
			0.0, 0.39999999999999997, -0.8956921938165306, -0.19425625842204075, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[9.981885540355506e-9, 0.800000011920929, -0.6000000834465027, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.29999999999999993, -0.39999999999999997, 0.0, 0.29999999999999993, 0.3282308546376024, -0.8956921938165306,
			0.0, 0.39999999999999997, -0.8956921938165306, -0.19425625842204075, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[9.641761167245022e-9, 0.7727406620979309, -0.5795555710792542, 0.2588190734386444], [1, 1, 1, 0]);
		checkComponents(m3([-0.19425625842204075, 0.39999999999999997, -0.8956921938165306, 0.0, -0.39999999999999997, -0.8660254037844387,
			-0.29999999999999993, 0.0, -0.8956921938165306, 0.29999999999999993, 0.3282308546376024, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0,
			0, 0, 0], [-0.7404912710189819, 1.109985589981079, 2.022890567779541, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([-0.19425625842204075, 0.39999999999999997, -0.8956921938165306, 0.0, -0.39999999999999997, -0.8660254037844387,
			-0.29999999999999993, 0.0, -0.8956921938165306, 0.29999999999999993, 0.3282308546376024, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0,
			0, 0, 0], [-0.6000000834465027, 9.981885540355506e-9, 0.800000011920929, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([-0.19425625842204075, 0.39999999999999997, -0.8956921938165306, 0.0, -0.39999999999999997, -0.8660254037844387,
			-0.29999999999999993, 0.0, -0.8956921938165306, 0.29999999999999993, 0.3282308546376024, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0,
			0, 0, 0], [-0.5795555710792542, 9.641761167245022e-9, 0.7727406620979309, 0.2588190734386444], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[1.5707963705062866, 0, 1.5707963705062866, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.5773502588272095, 0.5773502588272095, 0.5773502588272095, 2.094395160675049], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0], [0.5,
			0.5, 0.5, 0.5], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.9330127018922192, 0.3535533905932737, 0.0, -0.9330127018922192, 0.06698729810778048, 0.3535533905932737,
			0.0, -0.3535533905932737, -0.3535533905932737, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[2.7539961338043213, -0.3613671064376831, -1.4991225004196167, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.9330127018922192, 0.3535533905932737, 0.0, -0.9330127018922192, 0.06698729810778048, 0.3535533905932737,
			0.0, -0.3535533905932737, -0.3535533905932737, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.7071068286895752, -0.7071067690849304, -1.1293213475482844e-8, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.9330127018922192, 0.3535533905932737, 0.0, -0.9330127018922192, 0.06698729810778048, 0.3535533905932737,
			0.0, -0.3535533905932737, -0.3535533905932737, -0.8660254037844387, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[0.6830127239227295, -0.6830126643180847, -1.0908406622434086e-8, 0.258819043636322], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.3535533905932737, -0.9330127018922192, 0.0, 0.3535533905932737, -0.8660254037844387, 0.3535533905932737,
			0.0, -0.9330127018922192, -0.3535533905932737, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[1.383547306060791, 1.2026963233947754, -1.3835471868515015, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.3535533905932737, -0.9330127018922192, 0.0, 0.3535533905932737, -0.8660254037844387, 0.3535533905932737,
			0.0, -0.9330127018922192, -0.3535533905932737, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.7071068286895752, 1.1293213475482844e-8, -0.7071067690849304, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([0.06698729810778048, -0.3535533905932737, -0.9330127018922192, 0.0, 0.3535533905932737, -0.8660254037844387, 0.3535533905932737,
			0.0, -0.9330127018922192, -0.3535533905932737, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[0.6830127239227295, 1.0908406622434086e-8, -0.6830126643180847, 0.258819043636322], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.3535533905932737, -0.3535533905932737, 0.0, 0.3535533905932737, 0.06698729810778048, -0.9330127018922192,
			0.0, 0.3535533905932737, -0.9330127018922192, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.EULER_ANGLES, [0, 0, 0, 0],
			[-1.4991225004196167, 0.3613671362400055, -2.753995895385742, 2.0653636634095437e-35], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.3535533905932737, -0.3535533905932737, 0.0, 0.3535533905932737, 0.06698729810778048, -0.9330127018922192,
			0.0, 0.3535533905932737, -0.9330127018922192, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[-1.1293213475482844e-8, 0.7071068286895752, -0.7071067690849304, 2.6179938316345215], [1, 1, 1, 0]);
		checkComponents(m3([-0.8660254037844387, -0.3535533905932737, -0.3535533905932737, 0.0, 0.3535533905932737, 0.06698729810778048, -0.9330127018922192,
			0.0, 0.3535533905932737, -0.9330127018922192, 0.06698729810778048, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[-1.0908406622434086e-8, 0.6830127239227295, -0.6830126643180847, 0.258819043636322], [1, 1, 1, 0]);
		checkComponents(m3([0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.7071067690849304, -0.7071067690849304, 0, 3.1415927410125732], [1, 1, 1, 0]);
		checkComponents(m3([0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[0.7071067690849304, -0.7071067690849304, 0, 0], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.7071067690849304, 0, -0.7071067690849304, 3.1415927410125732], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0],
			[0.7071067690849304, 0, -0.7071067690849304, 0], [1, 1, 1, 0]);
		checkComponents(m3([-1.0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0], [0,
			0.7071067690849304, -0.7071067690849304, 3.1415927410125732], [1, 1, 1, 0]);
		checkComponents(m3([-1.0, 0.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0], [0,
			0.7071067690849304, -0.7071067690849304, 0], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.5773502588272095, 0.5773502588272095, -0.5773502588272095, 2.094395160675049], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0], [0.5,
			0.5, -0.5, 0.5], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.5773502588272095, -0.5773502588272095, -0.5773502588272095, 4.188790321350098], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, -1.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0], [0.5,
			-0.5, -0.5, -0.5], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, 1.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.AXIS_ANGLE, [0, 0, 0, 0],
			[0.5773502588272095, -0.5773502588272095, 0.5773502588272095, 2.094395160675049], [1, 1, 1, 0]);
		checkComponents(m3([0.0, 0.0, 1.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), Orientation3D.QUATERNION, [0, 0, 0, 0], [0.5,
			-0.5, 0.5, 0.5], [1, 1, 1, 0]);

		#if !flash
		// With an axis of no length, AIR gives values of no meaning (uninitialized ones); OpenFL keeps
		// them finite, the other axes as they are
		for (raw in [[0.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1], [1.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1],
			[1.0, 0, 0, 0, 0, 1, 0, 0, 2, 0, 0, 0, 1, 2, 3, 1]])
		{
			for (style in [Orientation3D.EULER_ANGLES, Orientation3D.AXIS_ANGLE, Orientation3D.QUATERNION])
			{
				var components = m3(raw).decompose(style);
				for (vector in components)
				{
					for (value in [vector.x, vector.y, vector.z, vector.w])
					{
						Assert.isFalse(Math.isNaN(value) || !Math.isFinite(value), style + " " + raw);
					}
				}
			}
		}
		Assert.equals(0.0, m3([0.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]).decompose()[2].x);
		Assert.equals(0.0, m3([1.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]).decompose()[2].y);
		Assert.equals(0.0, m3([1.0, 0, 0, 0, 0, 1, 0, 0, 2, 0, 0, 0, 1, 2, 3, 1]).decompose()[2].z);

		// decomposeToOutput(), OpenFL's own, fills the vectors it is given, all of them
		var output = new Vector<Vector3D>();
		var position = new Vector3D(9, 9, 9, 9), rotation = new Vector3D(1, 2, 3, 4), scale = new Vector3D(5, 6, 7, 8);
		output.push(position);
		output.push(rotation);
		output.push(scale);
		new Matrix3D().decomposeToOutput(Orientation3D.AXIS_ANGLE, output);
		Assert.equals(position, output[0]);
		Assert.equals(rotation, output[1]);
		Assert.equals(scale, output[2]);
		Assert.equals(0.0, position.x + position.y + position.z + position.w);
		Assert.equals(0.0, rotation.x + rotation.y + rotation.z + rotation.w);
		Assert.equals(3.0, scale.x + scale.y + scale.z + scale.w);

		// It makes those that are missing, and leaves out what a fixed Vector has no room for
		var matrix = m3([1.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 2, 0, 4, 5, 6, 1]);
		output = new Vector<Vector3D>(3, true);
		output[1] = rotation;
		matrix.decomposeToOutput(Orientation3D.EULER_ANGLES, output);
		Assert.equals(4.0, output[0].x);
		Assert.equals(rotation, output[1]);
		Assert.equals(2.0, output[2].z);
		#if !openfl_vector_range_errors
		output = new Vector<Vector3D>(2, true);
		matrix.decomposeToOutput(Orientation3D.EULER_ANGLES, output);
		Assert.equals(4.0, output[0].x);
		Assert.equals(0.0, output[1].x);
		#end
		#end
	}

	public function test_deltaTransformVector()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.deltaTransformVector;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();

		var expected = new Vector3D(59.280609130859375, 2.3881149291992188, 50.9227294921875, 0);
		var actual = matrix3D.deltaTransformVector(new Vector3D(10, 20, 30));

		assertVector3DnearEquals(expected, actual);

		var v = new Vector<Float>();
		for (i in 0...16)
			v.push(i + 1);

		var a = new Vector3D(1, 2, 3, 4);
		var b = new Matrix3D(v);
		var c = b.deltaTransformVector(a);

		Assert.equals(1, a.x);
		Assert.equals(2, a.y);
		Assert.equals(3, a.z);
		Assert.equals(4, a.w);

		Assert.equals(38, c.x);
		Assert.equals(44, c.y);
		Assert.equals(50, c.z);
		Assert.equals(56, c.w);
	}

	public function test_identity()
	{
		var identity = Vector.ofArray([1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]);

		var matrix = Vector.ofArray([3.0, 2.0, 7.0, 1.0, 5.0, 1.0, 1.1, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 3.2, 1.0]);

		var matrix3D = new Matrix3D(matrix);
		matrix3D.identity();

		assertMatrix3DnearEquals(new Matrix3D(), matrix3D);
	}

	public function test_interpolateTo()
	{
		// AIR 32 gives these: as interpolate(), into the matrix itself, from it to toMat
		var from = new Matrix3D(Vector.ofArray([3.0, 2.0, 7.0, 1.0, 5.0, 1.0, 1.1, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 3.2, 1.0]));
		var to = new Matrix3D(Vector.ofArray([1.0, 10.0, 2.0, 1.0, 2.0, 4.0, 2.0, 1.0, 3.0, 6.0, 1.0, 0.0, 0.0, 0.0, 3.5, 1.0]));

		for (percent in [-0.5, 0, 0.3, 0.5, 1, 1.5])
		{
			var matrix3D = from.clone();
			matrix3D.interpolateTo(to, percent);
			assertRawData([for (value in Matrix3D.interpolate(from, to, percent).rawData) value], matrix3D);
		}

		from.interpolateTo(to, 0.5);
		assertRawData(BETWEEN, from);

		assertTypeError("Error #2007: Parameter toMat must be non-null.", function() from.interpolateTo(null, 0));
		assertRawData(BETWEEN, from);
	}


	public function test_invert()
	{
		var matrix3D = new Matrix3D(Vector.ofArray([1.0, 2.0, 3.0, 4.0, 2.0, 1.0, 2.0, 3.0, 3.0, 2.0, 1.0, 2.0, 4.0, 3.0, 2.0, 1.0]));
		var inverted = matrix3D.invert();
		var expected = new Matrix3D(Vector.ofArray([-0.4, 0.5, 0, 0.1, 0.5, -1, 0.5, 0, 0, 0.5, -1, 0.5, 0.1, 0, 0.5, -0.4]));

		Assert.isTrue(inverted);

		assertMatrix3DnearEquals(expected, matrix3D);
	}
	public function test_invert_determinant()
	{
		// AIR 32 gives these: any matrix whose determinant is not 0 has an inverse, however small it is, and
		// one whose determinant is 0 stays as it is
		var matrix3D = m3([1e-3, 0, 0, 0, 0, 1e-3, 0, 0, 0, 0, 1e-6, 0, 1, 2, 3, 1]);
		Assert.isTrue(matrix3D.invert());
		Assert.floatEquals(1e3, matrix3D.rawData[0], 1e-3);
		Assert.floatEquals(1e3, matrix3D.rawData[5], 1e-3);
		Assert.floatEquals(1e6, matrix3D.rawData[10], 1);
		Assert.floatEquals(-1e3, matrix3D.rawData[12], 1e-3);

		matrix3D = m3([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]);
		Assert.isFalse(matrix3D.invert());
		assertRawData([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1], matrix3D);
	}


	public function test_pointAt()
	{
		var matrix3D = new Matrix3D();

		// AIR 32 gives these; test_pointAtAsFlash has the rest
		matrix3D.pointAt(new Vector3D(1, 1, 1, 1));

		var expected = new Matrix3D(Vector.ofArray([
			0.7071067690849304,
			0,
			-0.7071067690849304,
			0,
			0.5773502588272095,
			0.5773502588272095,
			0.5773502588272095,
			0,
			0.40824827551841736,
			-0.8164965510368347,
			0.40824827551841736,
			0,
			0,
			0,
			0,
			1
		]));
		assertMatrix3DnearEquals(expected, matrix3D);

		assertTypeError("Error #2007: Parameter position must be non-null.", function() matrix3D.pointAt(null));
		assertMatrix3DnearEquals(expected, matrix3D);
	}

	public function test_pointAtAsFlash()
	{
		// AIR 32 gives these: the at axis (by default +y) turns toward the position, the up axis (+z)
		// toward the screen's up (0, -1, 0) made perpendicular to it; the scales go along the turned
		// frame as forward z, up y and the third x; nothing changes where the position is the matrix's
		// own, straight up or down from it, or at and up are parallel
		checkPointAt(new Matrix3D(), [new Vector3D(2, 2, 2, 2), new Vector3D(0, 1, 0, 0), new Vector3D(0, 0, 1, 0)], [0.7071067690849304, 0,
			-0.7071067690849304, 0, 0.5773502588272095, 0.5773502588272095, 0.5773502588272095, 0, 0.40824827551841736, -0.8164965510368347,
			0.40824827551841736, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(10, 0, 0)], [0, 0, -1, 0, 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(0, 0, 10)], [1, 0, 0, 0, 0, 0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1]);
		checkPointAt(translated(5, 6, 7), [new Vector3D(10, 20, 30)], [0.9771763682365417, 0, -0.21242964267730713, 0, 0.18257418274879456, 0.5112076997756958,
			0.8398412466049194, 0, 0.10859566926956177, -0.8594571948051453, 0.4995400905609131, 0, 5, 6, 7, 1]);
		checkPointAt(scaledTurned(), [new Vector3D(1, 2, 3), new Vector3D(0, 0, -1), new Vector3D(0, -1, 0)], [1.7320507764816284, 0, -1, 0, 0, 3, 0, 0, 2, 0,
			3.464101552963257, 0, 1, -2, 3, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(3, -4, 5), new Vector3D(0, 2, 0), new Vector3D(0, 0, 3)], [0.8574929237365723, 0, -0.5144957304000854, 0,
			0.4242640733718872, -0.5656854510307312, 0.7071068286895752, 0, -0.2910427451133728, -0.8246211409568787, -0.4850712716579437, 0, 0, 0, 0, 1]);
		checkPointAt(translated(1, 2, 3), [new Vector3D(1, 2, 3)], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(0, -10, 0)], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		checkPointAt(turnedX(), [new Vector3D(7, -1, 9), new Vector3D(1, 0, 0), new Vector3D(0, 1, 0)], [0.7273929715156555, -0.36369648575782776,
			0.5819143652915955, 0, -0.2839992642402649, -0.9315176010131836, -0.22719940543174744, 0, 0.6246950626373291, 0, -0.7808688879013062, 0, -3, 4, 1,
			1]);
		checkPointAt(new Matrix3D(), [new Vector3D(-6, 2, -8), new Vector3D(0, 0, 1), new Vector3D(0, 1, 0)], [0.7999999523162842, 0, -0.5999999642372131, 0,
			-0.11766967177391052, -0.9805806279182434, -0.15689289569854736, 0, -0.588348388671875, 0.1961161345243454, -0.7844645380973816, 0, 0, 0, 0, 1]);
		checkPointAt(scaledTurned(), [new Vector3D(10, 2, 3)], [0, 0, -2, 0, 3.6552462577819824, 1.624553918838501, 0, 0, 1.2184154987335205,
			-2.7414345741271973, 0, 0, 1, -2, 3, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(3, 4, 5), new Vector3D(0, 1, 0), new Vector3D(0, 2, 0)], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(3, 4, 5), new Vector3D(1, 1, 0), new Vector3D(0, 1, 1)], [0.6762560606002808, 0.7366501688957214,
			0.00492626428604126, 0, -0.07625603675842285, 0.06334984302520752, 0.9950737357139587, 0, 0.7327091693878174, -0.6733003258705139,
			0.0990147590637207, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(3, 4, 5), new Vector3D(0, 0, 0), new Vector3D(0, 1, 0)], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		checkPointAt(scaled(-1, 1, 1), [new Vector3D(3, 4, 5)], [0.8574929237365723, 0, -0.5144957304000854, 0, -0.4242640733718872, -0.5656854510307312,
			-0.7071068286895752, 0, 0.2910427451133728, -0.8246211409568787, 0.4850712716579437, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(0, 10, 0)], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(0.001, -10, 0)], [0, 0, -1, 0, 0.00010000000474974513, -1, 0, 0, -1, -0.00010000000474974513, 0, 0, 0, 0, 0,
			1]);
		checkPointAt(new Matrix3D(Vector.ofArray([1.0, 0, 0, 0.5, 0, 1, 0, 0, 0, 0, 1, 0, 1, 2, 3, 2])), [new Vector3D(5, 5, 5)], [0.4472135901451111, 0,
			-0.8944271802902222, 0, 0.7427813410758972, 0.5570859909057617, 0.3713906705379486, 0, 0.4982728660106659, -0.8304547667503357,
			0.24913643300533295, 0, 1, 2, 3, 1]);
		checkPointAt(new Matrix3D(), [new Vector3D(4, -3, 6), new Vector3D(0, 0, 3), new Vector3D(2, 5, 1)], [-0.8516701459884644, -0.34290024638175964,
			0.39632996916770935, 0, 0.11118866503238678, -0.8572506308555603, -0.5027510523796082, 0, 0.5121475458145142, -0.3841106593608856,
			0.7682213187217712, 0, 0, 0, 0, 1]);
		checkPointAt(translated(1, 1, 1), [new Vector3D(-2, 5, 4), new Vector3D(1, 2, 2), new Vector3D(-1, 1, 3)], [0.5943650603294373, 0.7774603366851807,
			0.20563490688800812, 0, -0.728664755821228, 0.6288281679153442, -0.2713352143764496, 0, -0.34026139974594116, 0.011433243751525879,
			0.9402614831924438, 0, 1, 1, 1, 1]);
	}

	public function test_prepend()
	{
		var matrix3D = setupTestMatrix3D();
		matrix3D.prepend(new Matrix3D(Vector.ofArray([
			1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0
		])));

		var expected = new Matrix3D(Vector.ofArray([
			-24.418357849121094,
			271.3417053222656,
			3892.315185546875,
			4,
			-43.601524353027344,
			544.386474609375,
			7804.5283203125,
			8,
			-62.784690856933594,
			817.4312744140625,
			11716.7412109375,
			12,
			-81.96785736083984,
			1090.47607421875,
			15628.9541015625,
			16
		]));

		assertMatrix3DnearEquals(expected, matrix3D);
	}

	public function test_prependRotation()
	{
		var matrix3D = setupTestMatrix3D();

		// Append rotations
		matrix3D.prependRotation(25, Vector3D.X_AXIS);
		matrix3D.prependRotation(-35, Vector3D.Y_AXIS);
		matrix3D.prependRotation(45, Vector3D.Z_AXIS);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var rotation = v1[1];
		var expectedRotation = v2[1];
		var expectedRotatedMatrix3D = new Matrix3D(Vector.ofArray([
			1.74116849899292,
			0.3082742691040039,
			3.5007357597351074,
			0,
			-0.7260121703147888,
			-0.6244180798530579,
			-3.412437915802002,
			0,
			0.42952263355255127,
			-0.3345402479171753,
			-4.533524990081787,
			0,
			-7.586604595184326,
			67.77572631835938,
			971.8057250976563,
			1
		]));

		assertVector3DnearEquals(expectedRotation, rotation);

		// Test the rotation matches to the rotation values in Flash
		assertMatrix3DnearEquals(expectedRotatedMatrix3D, matrix3D);
	}

	public function test_prependScale()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.prependScale;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		matrix3D.prependScale(3, 5, 7);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var scale = v1[2];
		var expectedScale = v2[2];
		var expectedScaledMatrix3D = new Matrix3D(Vector.ofArray([
			3.5480880737304688,
			2.196377754211426,
			19.813880920410156,
			0,
			0.39492762088775635,
			-1.2332863807678223,
			2.2054269313812256,
			0,
			10.703919410705566,
			0,
			-5.587223052978516,
			0,
			-7.586604595184326,
			67.77572631835938,
			971.8057250976563,
			1
		]));

		assertVector3DnearEquals(expectedScale, scale);

		// Test the scaling matches to the scaling values in Flash
		assertMatrix3DnearEquals(expectedScaledMatrix3D, matrix3D);
	}

	public function test_prependTranslation()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.prependTranslation;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();
		matrix3D.prependTranslation(123, -456, 789);

		var recomposed = new Matrix3D();
		recomposed.recompose(matrix3D.decompose());

		var v1 = matrix3D.decompose();
		var v2 = recomposed.decompose();
		var translation = v1[0];
		var expectedTranslation = v2[0];
		var expectedTranslatedMatrix3D = new Matrix3D(Vector.ofArray([
			1.182695984840393,
			0.7321259379386902,
			6.604626655578613,
			0,
			0.07898552715778351,
			-0.24665726721286774,
			0.4410853981971741,
			0,
			1.529131293296814,
			0,
			-0.7981747388839722,
			0,
			1308.352294921875,
			270.30291748046875,
			953.2799682617188,
			1
		]));

		assertVector3DnearEquals(expectedTranslation, translation);

		// Test the translation matches to the translation values in Flash
		assertMatrix3DnearEquals(expectedTranslatedMatrix3D, matrix3D);

		// the same as prepending a matrix that only translates, for a matrix with perspective too
		var perspective = new Matrix3D(Vector.ofArray([2.0, 0.5, -1, 0.25, -3, 4, 0.75, -0.5, 1.5, -2, 5, 1, 10, -20, 30, 2]));
		var expected = perspective.clone();
		var translationOnly = new Matrix3D();
		translationOnly.position = new Vector3D(123, -456, 789);
		expected.prepend(translationOnly);
		perspective.prependTranslation(123, -456, 789);

		assertMatrix3DnearEquals(expected, perspective);
	}

	public function test_recompose()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.recompose;

		Assert.notNull(exists);
	}

	public function test_transformVector()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.transformVector;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();

		var transformed = matrix3D.transformVector(new Vector3D(100, 200, 300));

		// Test transformed values match transformed values from Flash
		assertVector3DnearEquals(new Vector3D(585.2195, 91.6569, 1481.0330), transformed);

		var v = new Vector<Float>();
		for (i in 0...16)
			v.push(i + 1);

		var a = new Vector3D(1, 2, 3, 4);
		var b = new Matrix3D(v);
		var c = b.deltaTransformVector(a);

		Assert.equals(1, a.x);
		Assert.equals(2, a.y);
		Assert.equals(3, a.z);
		Assert.equals(4, a.w);

		Assert.equals(38, c.x);
		Assert.equals(44, c.y);
		Assert.equals(50, c.z);
		Assert.equals(56, c.w);
	}

	public function test_transformVectors()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.transformVectors;

		Assert.notNull(exists);

		matrix3D = setupTestMatrix3D();

		var vIn:Vector<Float> = Vector.ofArray([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0]);
		var actual:Vector<Float> = Vector.ofArray([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]);
		matrix3D.transformVectors(vIn, actual);

		var expected:Vector<Float> = Vector.ofArray([
			-1.6585435612600001,
			68.0145399603,
			976.8979877785,
			6.71389482185,
			69.470946012,
			995.6405996761,
			15.086333204960003,
			70.9273520637,
			1014.3832115737
		]);

		assertVectorNearEquals(expected, actual);
	}

	public function test_transpose()
	{
		// TODO: Confirm functionality

		var matrix3D = new Matrix3D();
		var exists = matrix3D.transpose;

		Assert.notNull(exists);

		var matrix3D = setupTestMatrix3D();
		var clone = matrix3D.clone();
		matrix3D.transpose();

		var expected = clone.rawData;
		var actual = matrix3D.rawData;

		Assert.equals(expected[1], actual[4]);
		Assert.equals(expected[2], actual[8]);
		Assert.equals(expected[3], actual[12]);
		Assert.equals(expected[4], actual[1]);
		Assert.equals(expected[6], actual[9]);
		Assert.equals(expected[7], actual[13]);
		Assert.equals(expected[8], actual[2]);
		Assert.equals(expected[9], actual[6]);
		Assert.equals(expected[11], actual[14]);
		Assert.equals(expected[12], actual[3]);
		Assert.equals(expected[13], actual[7]);
		Assert.equals(expected[14], actual[11]);
	}

	public function test_interpolate()
	{
		// AIR 32 gives these: the position goes in a straight line, the rotation by the shortest turn between
		// the two, and the scales, the skews and the w row are dropped, at both ends too
		var from = new Matrix3D(Vector.ofArray([3.0, 2.0, 7.0, 1.0, 5.0, 1.0, 1.1, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 3.2, 1.0]));
		var to = new Matrix3D(Vector.ofArray([1.0, 10.0, 2.0, 1.0, 2.0, 4.0, 2.0, 1.0, 3.0, 6.0, 1.0, 0.0, 0.0, 0.0, 3.5, 1.0]));

		assertRawData([-0.23391127586364746, -0.39782997965812683, 0.8871396780014038, 0, 0.3680458962917328, 0.8083183169364929, 0.45952555537223816, 0,
			-0.8999042510986328, 0.4339963495731354, -0.04265506565570831, 0, 0, 0, 3.200000047683716, 1], Matrix3D.interpolate(from, to, 0));
		assertRawData(BETWEEN, Matrix3D.interpolate(from, to, 0.5));
		assertRawData([0, 0.7999998331069946, -0.5999999642372131, 0, -0.9230767488479614, -0.23076915740966797, -0.3076922297477722, 0, -0.38461536169052124,
			0.5538460612297058, 0.7384615540504456, 0, 0, 0, 3.5, 1], Matrix3D.interpolate(from, to, 1));

		// The two are as they were
		assertRawData([3, 2, 7, 1, 5, 1, 1.1, 0, 0, 1, 1, 0, 0, 0, 3.2, 1], from);
		assertRawData([1, 10, 2, 1, 2, 4, 2, 1, 3, 6, 1, 0, 0, 0, 3.5, 1], to);

		// Half a turn has no shorter way: it goes the positive one, from either end
		var half = 0.7071067690849304;
		var turns = [
			{raw: [1.0, 0, 0, 0, 0, -1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1], to: [1.0, 0, 0, 0, 0, half, half, 0, 0, -half, half, 0, 0, 0, 0, 1], from: [1.0, 0, 0, 0, 0, -half, half, 0, 0, -half, -half, 0, 0, 0, 0, 1]},
			{raw: [-1.0, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1], to: [half, 0, -half, 0, 0, 1, 0, 0, half, 0, half, 0, 0, 0, 0, 1], from: [-half, 0, -half, 0, 0, 1, 0, 0, half, 0, -half, 0, 0, 0, 0, 1]},
			{raw: [-1.0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], to: [half, half, 0, 0, -half, half, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], from: [-half, half, 0, 0, -half, -half, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]}
		];

		for (turn in turns)
		{
			var turned = new Matrix3D(Vector.ofArray(turn.raw));
			assertRawData(turn.to, Matrix3D.interpolate(new Matrix3D(), turned, 0.25));
			assertRawData(turn.from, Matrix3D.interpolate(turned, new Matrix3D(), 0.25));
			assertRawData(turn.raw, Matrix3D.interpolate(turned, turned, 0.25));
		}

		// Without a scale, the ends are the two matrices, and percent stays between them
		from = euler(10, 20, 30, 1, 1, 1, 0, 0, 0);
		to = euler(50, -40, 100, 1, 1, 1, 10, 20, 30);
		var first:Array<Float> = [0.813797652721405, 0.46984633803367615, -0.3420201241970062, 0, -0.4409696161746979, 0.882564127445221, 0.16317591071128845,
			0, 0.3785223066806793, 0.01802831143140793, 0.9254165887832642, 0, 0, 0, 0, 1];
		var last:Array<Float> = [-0.1330222338438034, 0.7544065117835999, 0.6427875757217407, 0, -0.5475172400474548, -0.5965420007705688, 0.5868240594863892,
			0, 0.8261537551879883, -0.2738766074180603, 0.49240392446517944, 0, 10, 20, 30, 1];
		assertRawData(first, Matrix3D.interpolate(from, to, 0));
		assertRawData(first, Matrix3D.interpolate(from, to, -0.5));
		assertRawData(last, Matrix3D.interpolate(from, to, 1));
		assertRawData(last, Matrix3D.interpolate(from, to, 1.5));
		assertRawData([0.6117714643478394, 0.7699440717697144, -0.18144352734088898, 0, -0.6471256017684937, 0.6190475821495056, 0.4449813961982727, 0,
			0.4549329876899719, -0.1548101305961609, 0.8769662380218506, 0, 2.5, 5, 7.5, 1], Matrix3D.interpolate(from, to, 0.25));

		// With scales, one of them negative, each end is a turn without them. At the first end it is not the
		// matrix's own: AIR leaves the quaternions as they come from its floats.
		from = euler(10, 20, 30, 2, 3, 4, 1, 2, 3);
		to = euler(-150, 60, 170, 0.5, 6, -1, 10, 20, 30);
		assertRawData([0.7805970311164856, 0.4680531322956085, -0.41423967480659485, 0, -0.4275936186313629, 0.8832865357398987, 0.19227203726768494, 0,
			0.4558858573436737, 0.027039267122745514, 0.8896273970603943, 0, 1, 2, 3, 1], Matrix3D.interpolate(from, to, 0));
		assertRawData([0.9395553469657898, -0.2928796112537384, -0.1773621290922165, 0, 0.23077909648418427, 0.9243451952934265, -0.3038536012172699, 0,
			0.25293633341789246, 0.24455580115318298, 0.9360639452934265, 0, 5.5, 11, 16.5, 1], Matrix3D.interpolate(from, to, 0.5));
		assertRawData([0.5354560017585754, -0.7739452719688416, 0.3380763828754425, 0, 0.8107350468635559, 0.35887274146080017, -0.4625139832496643, 0,
			0.23663409054279327, 0.5217462182044983, 0.8196250200271606, 0, 10, 20, 30, 1], Matrix3D.interpolate(from, to, 1));

		assertTypeError("Error #2007: Parameter fromMat must be non-null.", function() Matrix3D.interpolate(null, to, 0));
		assertTypeError("Error #2007: Parameter toMat must be non-null.", function() Matrix3D.interpolate(from, null, 0));
	}

	public function test_decomposeWithWRow()
	{
		// AIR 32 gives these: the w row is a part of the axes it measures
		var components = m3([2, 0, 0, 0.5, 0, 3, 0, 0.25, 0, 0, 4, 0.125, 6, 7, 8, 1]).decompose();
		assertVector3DnearEquals(new Vector3D(2, 3.0006508827209473, 4.000132083892822), components[2], 1e-5);

		var matrix3D = new Matrix3D();
		matrix3D.appendRotation(30, new Vector3D(1, 2, 3));
		matrix3D.appendScale(2, 3, 4);
		var rawData = matrix3D.rawData;
		rawData[3] = 0.5;
		rawData[7] = -0.75;
		rawData[11] = 0.3;
		matrix3D.rawData = rawData;
		components = matrix3D.decompose(Orientation3D.QUATERNION);
		assertVector3DnearEquals(new Vector3D(0.10538765788078308, 0.2382858395576477, 0.24316680431365967), components[1], 1e-5);
		Assert.floatEquals(0.9331496953964233, components[1].w, 1e-5);
		assertVector3DnearEquals(new Vector3D(2.3590288162231445, 2.8676631450653076, 3.558217763900757), components[2], 1e-5);
		components = matrix3D.decompose(Orientation3D.EULER_ANGLES);
		assertVector3DnearEquals(new Vector3D(0.3567277491092682, 0.41642388701438904, 0.623735785484314), components[1], 1e-5);
	}

	public function test_decomposeNearOne()
	{
		// AIR 32 gives 1 for a scale less than 0.001 away from it
		for (value in [0.9992, 0.9995, 1.0001, 1.0009])
		{
			var scale = m3([value, 0, 0, 0, 0, value, 0, 0, 0, 0, -value, 0, 0, 0, 0, 1]).decompose()[2];
			Assert.equals(1.0, scale.x);
			Assert.equals(1.0, scale.y);
			Assert.equals(-1.0, scale.z);
		}

		for (value in [0.9988, 1.0012])
		{
			var scale = m3([value, 0, 0, 0, 0, value, 0, 0, 0, 0, value, 0, 0, 0, 0, 1]).decompose()[2];
			Assert.floatEquals(value, scale.x, 1e-6);
			Assert.floatEquals(value, scale.y, 1e-6);
			Assert.floatEquals(value, scale.z, 1e-6);
		}
	}


	// interpolate() of the two matrices of its test, halfway
	private static var BETWEEN:Array<Float> = [0.49253448843955994, 0.6382991671562195, 0.5915942192077637, 0, -0.24415461719036102, 0.7538095712661743,
		-0.6100488305091858, 0, -0.8353431224822998, 0.1560295671224594, 0.5271209478378296, 0, 0, 0, 3.3499999046325684, 1];

	private static function translated(x:Float, y:Float, z:Float):Matrix3D
	{
		var m = new Matrix3D();
		m.appendTranslation(x, y, z);
		return m;
	}

	private static function scaled(x:Float, y:Float, z:Float):Matrix3D
	{
		var m = new Matrix3D();
		m.appendScale(x, y, z);
		return m;
	}

	private static function scaledTurned():Matrix3D
	{
		var m = scaled(2, 3, 4);
		m.appendRotation(30, Vector3D.Y_AXIS);
		m.appendTranslation(1, -2, 3);
		return m;
	}

	private static function turnedX():Matrix3D
	{
		var m = new Matrix3D();
		m.appendRotation(40, Vector3D.X_AXIS);
		m.appendTranslation(-3, 4, 1);
		return m;
	}

	// Each orientation style's position, rotation, scale and recomposed matrix, as Flash gives them (float32)
	private static function checkDecompose(matrix:Matrix3D, expected:Array<Array<Array<Float>>>, ?pos:haxe.PosInfos):Void
	{
		var styles = [Orientation3D.EULER_ANGLES, Orientation3D.AXIS_ANGLE, Orientation3D.QUATERNION];

		for (i in 0...3)
		{
			var components = matrix.decompose(styles[i]);
			#if flash
			// Flash has no decomposeToOutput()
			var toOutput = components;
			#else
			var output = new Vector<Vector3D>();
			if (i == 1) output.push(new Vector3D(9, 9, 9, 9));
			var toOutput = matrix.decomposeToOutput(styles[i], output);
			Assert.equals(output, toOutput, pos);
			#end

			for (j in 0...3)
			{
				for (vector in [components[j], toOutput[j]])
				{
					var values = [vector.x, vector.y, vector.z, vector.w];

					for (k in 0...4)
					{
						// Flash leaves the Euler angles' w undefined (a tiny number)
						if (i == 0 && j == 1 && k == 3) continue;
						Assert.floatEquals(expected[i][j][k], values[k], 5e-6 * Math.max(1, Math.abs(expected[i][j][k])), styles[i] + " " + j + " " + k, pos);
					}
				}
			}

			var recomposed = new Matrix3D();
			Assert.isTrue(recomposed.recompose(components, styles[i]), pos);

			for (k in 0...16)
			{
				Assert.floatEquals(expected[i][3][k], recomposed.rawData[k], 5e-6 * Math.max(1, Math.abs(expected[i][3][k])), styles[i] + " recomposed " + k,
					pos);
			}
		}
	}

	private static function checkPointAt(matrix:Matrix3D, args:Array<Vector3D>, expected:Array<Float>, ?pos:haxe.PosInfos):Void
	{
		matrix.pointAt(args[0], args[1], args[2]);

		for (k in 0...16)
		{
			Assert.floatEquals(expected[k], matrix.rawData[k], 2e-6 * Math.max(1, Math.abs(expected[k])), "rawData " + k, pos);
		}
	}

	private static function m3(raw:Array<Float>):Matrix3D
	{
		return new Matrix3D(Vector.ofArray(raw));
	}

	private static function checkComponents(matrix:Matrix3D, style:Orientation3D, position:Array<Float>, rotation:Array<Float>, scale:Array<Float>,
			?pos:haxe.PosInfos):Void
	{
		var components = matrix.decompose(style);
		var expected = [position, rotation, scale];

		for (j in 0...3)
		{
			var vector = components[j];
			var values = [vector.x, vector.y, vector.z, vector.w];

			for (k in 0...4)
			{
				// Flash leaves the Euler angles' w undefined (a tiny number)
				if (style == Orientation3D.EULER_ANGLES && j == 1 && k == 3) continue;
				Assert.floatEquals(expected[j][k], values[k], 5e-6 * Math.max(1, Math.abs(expected[j][k])), style + " " + j + " " + k, pos);
			}
		}
	}

	// Turned about x, y, then z, in degrees, with a scale and a position
	private static function euler(x:Float, y:Float, z:Float, scaleX:Float, scaleY:Float, scaleZ:Float, moveX:Float, moveY:Float, moveZ:Float):Matrix3D
	{
		var m = new Matrix3D();
		var radians = Math.PI / 180;
		m.recompose(Vector.ofArray([new Vector3D(moveX, moveY, moveZ), new Vector3D(x * radians, y * radians, z * radians), new Vector3D(scaleX, scaleY, scaleZ)]));
		return m;
	}

	private static function assertRawData(expected:Array<Float>, actual:Matrix3D, ?pos:haxe.PosInfos):Void
	{
		for (k in 0...16)
		{
			Assert.floatEquals(expected[k], actual.rawData[k], 2e-6 * Math.max(1, Math.abs(expected[k])), "rawData " + k, pos);
		}
	}

	private static function assertTypeError(message:String, f:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var error:Error = null;

		try
		{
			f();
		}
		catch (e:TypeError)
		{
			error = e;
		}

		Assert.notNull(error, message, pos);
		if (error == null) return;
		Assert.equals(2007, error.errorID, null, pos);
		Assert.equals(message, error.message, null, pos);
	}

	private inline function setupTestMatrix3D():Matrix3D
	{
		var m1 = new Matrix3D();
		m1.prependTranslation(100, 200, 300);
		m1.prependRotation(30, Vector3D.X_AXIS);
		m1.prependRotation(45, Vector3D.Y_AXIS);
		m1.prependRotation(60, Vector3D.Z_AXIS);
		m1.prependScale(3, 4, 5);

		return new Matrix3D(Vector.ofArray([
			1.182695964,
			0.7321259575,
			6.604626666,
			0,
			0.07898552537,
			-0.2466572736,
			0.4410853871,
			0,
			1.529131305,
			0,
			-0.7981747539,
			0,
			-7.586604491,
			67.77572855,
			971.8057146,
			1
		]));
	}

	private function assertMatrix3DnearEquals(expected:Matrix3D, actual:Matrix3D, ?tolerance:Float = 0.001, ?pos:haxe.PosInfos)
	{
		var rdExpected = expected.rawData;
		var rdActual = actual.rawData;

		// trace("Test : "+pos.methodName+" ("+pos.lineNumber+")");
		// trace("Expected (Matrix3D)("+tolerance+"):"+rdExpected.join(", "));
		// trace("Actual   (Matrix3D)("+tolerance+"):"+rdActual.join(", "));

		Assert.isTrue(nearEquals(rdExpected[0], rdActual[0], tolerance));
		Assert.isTrue(nearEquals(rdExpected[1], rdActual[1], tolerance));
		Assert.isTrue(nearEquals(rdExpected[2], rdActual[2], tolerance));
		Assert.isTrue(nearEquals(rdExpected[3], rdActual[3], tolerance));
		Assert.isTrue(nearEquals(rdExpected[4], rdActual[4], tolerance));
		Assert.isTrue(nearEquals(rdExpected[5], rdActual[5], tolerance));
		Assert.isTrue(nearEquals(rdExpected[6], rdActual[6], tolerance));
		Assert.isTrue(nearEquals(rdExpected[7], rdActual[7], tolerance));
		Assert.isTrue(nearEquals(rdExpected[8], rdActual[8], tolerance));
		Assert.isTrue(nearEquals(rdExpected[9], rdActual[9], tolerance));
		Assert.isTrue(nearEquals(rdExpected[10], rdActual[10], tolerance));
		Assert.isTrue(nearEquals(rdExpected[11], rdActual[11], tolerance));
		Assert.isTrue(nearEquals(rdExpected[12], rdActual[12], tolerance));
		Assert.isTrue(nearEquals(rdExpected[13], rdActual[13], tolerance));
		Assert.isTrue(nearEquals(rdExpected[14], rdActual[14], tolerance));
		Assert.isTrue(nearEquals(rdExpected[15], rdActual[15], tolerance));
	}

	private function assertVector3DnearEquals(expected:Vector3D, actual:Vector3D, ?tolerance:Float = 0.001, ?pos:haxe.PosInfos)
	{
		// trace("Test : "+pos.methodName+" ("+pos.lineNumber+")");
		// trace("Expected (Vector3D)("+tolerance+"):"+expected.x+", "+expected.y+", "+expected.z+", "+expected.w);
		// trace("Actual   (Vector3D)("+tolerance+"):"+actual.x+", "+actual.y+", "+actual.z+", "+actual.w);

		Assert.isTrue(nearEquals(expected.x, actual.x, tolerance));
		Assert.isTrue(nearEquals(expected.y, actual.y, tolerance));
		Assert.isTrue(nearEquals(expected.z, actual.z, tolerance));
	}

	private function assertVectorNearEquals(expected:Vector<Float>, actual:Vector<Float>, ?tolerance:Float = 0.001, ?pos:haxe.PosInfos)
	{
		// trace("Test : "+pos.methodName+" ("+pos.lineNumber+")");

		Assert.equals(expected.length, actual.length);
		for (i in 0...expected.length)
		{
			// trace("Expected (Vector)("+tolerance+"):"+expected[i]+" == "+actual[i]);
			Assert.isTrue(nearEquals(expected[i], actual[i], tolerance));
		}
	}

	private function nearEquals(expected:Float, actual:Float, tolerance:Float = 0.001):Bool
	{
		return (actual > expected - tolerance) && (actual < expected + tolerance);
	}
}

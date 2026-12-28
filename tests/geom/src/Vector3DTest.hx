package;

import openfl.geom.Vector3D;
import utest.Assert;
import utest.Test;

class Vector3DTest extends Test
{
	public function test_length()
	{
		var zero = new Vector3D(0.0, 0.0, 0.0, 0.0);
		var vector = new Vector3D(3.0, 4.0, 5.0, 6.0);

		Assert.equals(0.0, zero.length);
		Assert.equals(7.07107, Math.round(vector.length * 100000.0) / 100000.0);
	}

	public function test_lengthSquared()
	{
		var zero = new Vector3D(0.0, 0.0, 0.0, 0.0);
		var vector = new Vector3D(3.0, 4.0, 5.0, 6.0);

		Assert.equals(0.0, zero.lengthSquared);
		Assert.equals(50, vector.lengthSquared);
	}

	public function test_w()
	{
		var vector = new Vector3D(3, 4, 5, 6);

		Assert.equals(6, vector.w);
	}

	public function test_x()
	{
		var vector = new Vector3D(3, 4, 5, 6);

		Assert.equals(3, vector.x);
	}

	public function test_y()
	{
		var vector = new Vector3D(3, 4, 5, 6);

		Assert.equals(4, vector.y);
	}

	public function test_z()
	{
		var vector = new Vector3D(3, 4, 5, 6);

		Assert.equals(5, vector.z);
	}

	public function test_new_()
	{
		var a = new Vector3D();

		Assert.equals(0.0, a.x);
		Assert.equals(0.0, a.y);
		Assert.equals(0.0, a.z);
		Assert.equals(0.0, a.w);

		var b = new Vector3D(3, 4, 5, 6);

		Assert.equals(3, b.x);
		Assert.equals(4, b.y);
		Assert.equals(5, b.z);
		Assert.equals(6, b.w);
	}

	public function test_add()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		var vector2 = new Vector3D(2, 2, 2, 2);

		var result = vector.add(vector2);

		Assert.equals(3, result.x);
		Assert.equals(3, result.y);
		Assert.equals(3, result.z);

		Assert.equals(0, result.w); // stays default
	}

	public function test_copyFrom()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		var vector2 = new Vector3D(2, 2, 2, 2);

		vector2.copyFrom(vector);

		Assert.equals(1, vector2.x);
		Assert.equals(1, vector2.y);
		Assert.equals(1, vector2.z);

		Assert.equals(2, vector2.w); // ignored
	}

	public function test_crossProduct()
	{
		var v1 = new Vector3D(1, 0, 0, 0);
		var v2 = new Vector3D(0, 1, 0, 0);

		var crossV1V2 = v1.crossProduct(v2);

		Assert.equals(0, crossV1V2.x);
		Assert.equals(0, crossV1V2.y);
		Assert.equals(1, crossV1V2.z);
		Assert.equals(1, crossV1V2.w);

		var a = new Vector3D(2, 3, 4, 4);
		var b = new Vector3D(3, 4, 5, 6);
		var c = new Vector3D(3, 4, 5, 10); // w ignored

		var crossAB = a.crossProduct(b);
		var crossAC = a.crossProduct(c);

		Assert.equals(-1, crossAB.x);
		Assert.equals(2, crossAB.y);
		Assert.equals(-1, crossAB.z);
		Assert.equals(1, crossAB.w);

		Assert.equals(-1, crossAC.x);
		Assert.equals(2, crossAC.y);
		Assert.equals(-1, crossAC.z);
		Assert.equals(1, crossAC.w);
	}

	public function test_decrementBy()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		var vector2 = new Vector3D(2, 2, 2, 2);

		vector2.decrementBy(vector);

		Assert.equals(1, vector2.x);
		Assert.equals(1, vector2.y);
		Assert.equals(1, vector2.z);

		Assert.equals(2, vector2.w); // ignored
	}

	public function test_dotProduct()
	{
		var v1 = new Vector3D(1, 0, 0, 0);
		var v2 = new Vector3D(0, 1, 0, 0);

		Assert.equals(0, v1.dotProduct(v2));

		var a = new Vector3D(2, 3, 4, 4);
		var b = new Vector3D(3, 4, 5, 6);
		var c = new Vector3D(3, 4, 5, 10); // w ignored

		Assert.equals(29, a.dotProduct(a));
		Assert.equals(38, a.dotProduct(b));
		Assert.equals(38, a.dotProduct(c));
	}

	public function test_equals()
	{
		var a = new Vector3D(1, 2, 3, 4);
		var a_cloned = a.clone();

		var a_w_diff_only = new Vector3D(1, 2, 3, 5);

		var b = new Vector3D(2, 3, 4, 4);
		var c = new Vector3D(3, 4, 5, 6);

		Assert.equals(true, a.equals(a_w_diff_only, false));
		Assert.equals(false, a.equals(a_w_diff_only, true));

		Assert.equals(true, a.equals(a_cloned, true));

		Assert.equals(false, a.equals(b, true));
		Assert.equals(false, a.equals(c, true));
	}

	public function test_incrementBy()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		var vector2 = new Vector3D(2, 2, 2, 2);

		vector.incrementBy(vector2);

		Assert.equals(3, vector.x);
		Assert.equals(3, vector.y);
		Assert.equals(3, vector.z);

		Assert.equals(1, vector.w); // ignored
	}

	public function test_nearEquals()
	{
		var a = new Vector3D(3.7, -1.1, 6.9, 2.3);
		var a_w_diff_only = new Vector3D(3.7, -1.1, 6.9, 2.28);

		var b = new Vector3D(3.6, -1.0, 6.9, 2.2);
		var c = new Vector3D(3.72, -1.11, 6.88, 2.31);

		Assert.equals(true, a.nearEquals(a_w_diff_only, 0.01, false));

		Assert.equals(false, a.nearEquals(b, 0.1, true));
		Assert.equals(false, a.nearEquals(c, 0.02, true));

		Assert.equals(true, a.nearEquals(b, 0.11, false));
		Assert.equals(true, a.nearEquals(c, 0.03, false));

		// AIR 32 gives these: with allFour, where x, y and z are near enough, it sets w to the other
		// vector's, and compares that itself with the tolerance, not the difference of the two
		Assert.equals(false, a.nearEquals(b, 0.11, true));
		Assert.equals(2.2, a.w);
		Assert.equals(2.2, b.w);
		Assert.equals(false, a.nearEquals(c, 0.03, true));
		Assert.equals(2.31, a.w);
		Assert.equals(false, a.nearEquals(b, 2.2, true));
		Assert.equals(true, a.nearEquals(b, 2.21, true));
		Assert.equals(false, a.nearEquals(c, 2.31, true));
		Assert.equals(true, a.nearEquals(c, 2.32, true));
		Assert.equals(2.31, a.w);

		// Without it, and where x, y or z is too far, w stays
		a.nearEquals(b, 1);
		a.nearEquals(new Vector3D(9, -1.1, 6.9, 5), 1, true);
		a.nearEquals(new Vector3D(3.7, 9, 6.9, 5), 1, true);
		a.nearEquals(new Vector3D(3.7, -1.1, 9, 5), 1, true);
		Assert.equals(2.31, a.w);
	}

	public function test_negate()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		vector.negate();

		Assert.equals(-1, vector.x);
		Assert.equals(-1, vector.y);
		Assert.equals(-1, vector.z);

		Assert.equals(1, vector.w); // ignored
	}

	public function test_normalize()
	{
		var vector = new Vector3D(4, 4, 4, 4);

		var normalizedValue = 4 / vector.length;
		vector.normalize();

		Assert.equals(normalizedValue, vector.x);
		Assert.equals(normalizedValue, vector.y);
		Assert.equals(normalizedValue, vector.z);

		Assert.equals(4, vector.w); // ignored
	}

	public function test_project()
	{
		var vector = new Vector3D(3.7, -1.1, 6.9, 2.3);
		vector.project();

		Assert.equals(3.7 / 2.3, vector.x);
		Assert.equals(-1.1 / 2.3, vector.y);
		Assert.equals(6.9 / 2.3, vector.z);
		Assert.equals(2.3, vector.w);
	}

	public function test_scaleBy()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		vector.scaleBy(4);

		Assert.equals(4, vector.x);
		Assert.equals(4, vector.y);
		Assert.equals(4, vector.z);

		Assert.equals(1, vector.w); // ignored
	}

	public function test_setTo()
	{
		var vector = new Vector3D(1, 1, 1, 1);
		vector.setTo(4, 4, 4);

		Assert.equals(4, vector.x);
		Assert.equals(4, vector.y);
		Assert.equals(4, vector.z);
		Assert.equals(1, vector.w);
	}

	public function test_subtract()
	{
		var vector = new Vector3D(5, 5, 5, 5);
		var vector2 = new Vector3D(2, 2, 2, 2);

		var result = vector.subtract(vector2);

		Assert.equals(3, result.x);
		Assert.equals(3, result.y);
		Assert.equals(3, result.z);

		Assert.equals(0, result.w); // ignored
	}

	public function test_clone()
	{
		var a = new Vector3D(5.1, 3.2, 4.4, 1.0);
		var a_cloned = a.clone();

		Assert.equals(a.x, a_cloned.x);
		Assert.equals(a.y, a_cloned.y);
		Assert.equals(a.z, a_cloned.z);
		Assert.equals(a.w, a_cloned.w);

		a.x = 123.0;
		a.y = 234.0;
		a.z = 345.0;
		a.w = 456.0;

		Assert.notEquals(a.x, a_cloned.x);
		Assert.notEquals(a.y, a_cloned.y);
		Assert.notEquals(a.z, a_cloned.z);
		Assert.notEquals(a.w, a_cloned.w);

		Assert.equals(5.1, a_cloned.x);
		Assert.equals(3.2, a_cloned.y);
		Assert.equals(4.4, a_cloned.z);
		Assert.equals(1.0, a_cloned.w);
	}

	public function test_angleBetween()
	{
		var a = new Vector3D(5.1, 3.2, 4.4, 1.0);
		var b = new Vector3D(3.1, 6.2, -5.3, 2.0);
		var c = new Vector3D(3.1, 6.2, -5.3, 5.1); // w ignored

		// AIR 32 gives these
		Assert.equals(0.0, Vector3D.angleBetween(a, a));
		Assert.floatEquals(1.380156328601877, Vector3D.angleBetween(a, b), 1e-12);
		Assert.floatEquals(1.380156328601877, Vector3D.angleBetween(a, c), 1e-12);
		Assert.floatEquals(Math.PI / 2, Vector3D.angleBetween(new Vector3D(1, 0, 0), new Vector3D(0, 1, 0)), 1e-12);

		// Along the same line, rounding takes nothing away from the angle, in vectors of any length
		Assert.equals(0.0, Vector3D.angleBetween(new Vector3D(1, 1, 1), new Vector3D(1, 1, 1)));
		Assert.equals(0.0, Vector3D.angleBetween(new Vector3D(1, 2, 3), new Vector3D(2, 4, 6)));
		Assert.floatEquals(Math.PI, Vector3D.angleBetween(new Vector3D(1, 2, 3), new Vector3D(-2, -4, -6)), 1e-12);

		// Here the cosine would round to a little past 1, or past -1
		for (vector in [new Vector3D(1, 1, 1), new Vector3D(1, 1, 2), new Vector3D(1, 1, 4)])
		{
			for (factor in [2, 3])
			{
				var longer = new Vector3D(vector.x * factor, vector.y * factor, vector.z * factor);
				Assert.floatEquals(0, Vector3D.angleBetween(vector, longer), 1e-7);
				longer.negate();
				Assert.floatEquals(Math.PI, Vector3D.angleBetween(vector, longer), 1e-7);
			}
		}

		// A vector of no length has no angle
		Assert.isTrue(Math.isNaN(Vector3D.angleBetween(new Vector3D(), a)));
		Assert.isTrue(Math.isNaN(Vector3D.angleBetween(a, new Vector3D())));
	}

	public function test_distance()
	{
		var a = new Vector3D(1.1, 2.2, 3.3, 4.4);
		var b = new Vector3D(-33.3, -31.2, 32.1, 12.3);
		var c = new Vector3D(-33.3, -31.2, 32.1, 7.7); // w ignored

		Assert.equals(0.0, Vector3D.distance(a, a));
		Assert.equals(55.9317, Math.round(Vector3D.distance(a, b) * 10000.0) / 10000.0);
		Assert.equals(55.9317, Math.round(Vector3D.distance(a, c) * 10000.0) / 10000.0);
	}
	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_addToOutput()
	{
		var a = new Vector3D(1, 2, 3, 4);
		var b = new Vector3D(10, 20, 30, 40);
		var output = new Vector3D(-1, -1, -1, -1);

		Assert.equals(output, a.addToOutput(b, output));
		Assert.equals(11, output.x);
		Assert.equals(22, output.y);
		Assert.equals(33, output.z);

		var result = a.addToOutput(b, null);
		Assert.equals(11, result.x);
		Assert.equals(22, result.y);
		Assert.equals(33, result.z);
		Assert.notEquals(a, result);
		Assert.notEquals(b, result);
	}
	#end

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_crossProductToOutput()
	{
		var a = new Vector3D(1, 0, 0);
		var b = new Vector3D(0, 1, 0);
		var output = new Vector3D(-1, -1, -1, 7);

		Assert.equals(output, a.crossProductToOutput(b, output));
		Assert.equals(0, output.x);
		Assert.equals(0, output.y);
		Assert.equals(1, output.z);
		Assert.equals(1, output.w);

		var result = new Vector3D(1, 2, 3).crossProductToOutput(new Vector3D(4, 5, 6), null);
		Assert.equals(-3, result.x);
		Assert.equals(6, result.y);
		Assert.equals(-3, result.z);
		Assert.equals(1, result.w);
	}
	#end

	public function test_equals_differs_on_one_component()
	{
		var a = new Vector3D(1, 2, 3, 4);

		Assert.isTrue(a.equals(new Vector3D(1, 2, 3, 9)));
		Assert.isFalse(a.equals(new Vector3D(9, 2, 3, 4)));
		Assert.isFalse(a.equals(new Vector3D(1, 9, 3, 4)));
		Assert.isFalse(a.equals(new Vector3D(1, 2, 9, 4)));

		Assert.isTrue(a.equals(new Vector3D(1, 2, 3, 4), true));
		Assert.isFalse(a.equals(new Vector3D(1, 2, 3, 9), true));
	}

	public function test_nearEquals_tolerance()
	{
		var a = new Vector3D(1, 2, 3, 4);

		Assert.isTrue(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, 9), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, 9), 1, true));
		// AIR 32 gives false here, though every component is within the tolerance, and true for a w near 0
		Assert.isFalse(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, 4.5), 1, true));
		Assert.isTrue(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, 0.5), 1, true));
		Assert.isTrue(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, -0.5), 1, true));
		Assert.isFalse(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, 1), 1, true));
		Assert.isFalse(a.nearEquals(new Vector3D(1.5, 2.5, 3.5, -1), 1, true));

		// the difference must be less than the tolerance, not equal to it
		Assert.isFalse(a.nearEquals(new Vector3D(2, 2, 3, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1, 3, 3, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1, 2, 4, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(0, 2, 3, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1, 2, 3, 5), 1, true));
		Assert.isFalse(a.nearEquals(a, 0));
		Assert.isFalse(a.nearEquals(a, -1));
		Assert.isFalse(a.nearEquals(a, Math.NaN));
		Assert.isTrue(a.nearEquals(a, 0.0001));

		// every component must be within the tolerance
		Assert.isFalse(a.nearEquals(new Vector3D(3, 2, 3, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1, 4, 3, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(1, 2, 5, 4), 1));
		Assert.isFalse(a.nearEquals(new Vector3D(3, 4, 3, 4), 1));
	}

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_subtractToOutput()
	{
		var a = new Vector3D(10, 20, 30, 40);
		var b = new Vector3D(1, 2, 3, 4);
		var output = new Vector3D(-1, -1, -1, -1);

		Assert.equals(output, a.subtractToOutput(b, output));
		Assert.equals(9, output.x);
		Assert.equals(18, output.y);
		Assert.equals(27, output.z);

		var result = a.subtractToOutput(b, null);
		Assert.equals(9, result.x);
		Assert.equals(18, result.y);
		Assert.equals(27, result.z);
		Assert.notEquals(a, result);
	}
	#end

	public function test_toString()
	{
		Assert.equals("Vector3D(1, 2, 3)", new Vector3D(1, 2, 3, 4).toString());
		Assert.equals("Vector3D(0, 1e-9, 1000000000)", new Vector3D(-1 / Math.POSITIVE_INFINITY, 1e-9, 1e9).toString());
	}
}

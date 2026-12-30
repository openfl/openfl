package;

import openfl.geom.Point;
import utest.Assert;
import utest.Test;

class PointTest extends Test
{
	public function test_length()
	{
		Assert.equals(10, new Point(0, 10).length);
		Assert.equals(10, new Point(10, 0).length);
		Assert.equals(20, new Point(-20, 0).length);
		Assert.equals(0, new Point().length);

		Assert.equals(Math.sqrt(40 * 40 + 40 * 40), new Point(40, 40).length);
	}

	public function test_x()
	{
		var point = new Point();

		Assert.equals(0, point.x);

		point.x = 100;

		Assert.equals(100, point.x);
	}

	public function test_y()
	{
		var point = new Point();

		Assert.equals(0, point.x);

		point.x = 100;

		Assert.equals(100, point.x);
	}

	/*public function test_new_ () {



	}*/
	public function test_add()
	{
		var point = new Point();

		Assert.isTrue(point.add(new Point(20, 20)).equals(new Point(20, 20)));

		point = new Point(-20, 0);

		Assert.isTrue(point.add(new Point(20, 20)).equals(new Point(0, 20)));

		point = new Point();
		point.add(new Point(20, 100));

		Assert.isTrue(point.equals(new Point()));
	}

	public function test_clone()
	{
		var point = new Point();

		Assert.notEquals(point, point.clone());
		Assert.isTrue(point.equals(point.clone()));

		point = new Point(-20, 100);

		Assert.notEquals(point, point.clone());
		Assert.isTrue(point.equals(point.clone()));
	}

	// public function test_copyFrom() {}

	public function test_equals()
	{
		var point = new Point();

		Assert.isTrue(point.equals(new Point()));

		var point = new Point(-40, 100);

		Assert.isTrue(point.equals(new Point(-40, 100)));
	}

	public function test_normalize()
	{
		var point = new Point();
		point.normalize(0);

		Assert.isTrue(point.equals(new Point()));

		point = new Point();
		point.normalize(1);

		Assert.isTrue(point.equals(new Point()));

		point = new Point(100, 100);
		point.normalize(point.length / 2);

		Assert.isTrue(point.equals(new Point(50, 50)));

		point = new Point(0, 100);
		point.normalize(1);

		Assert.isTrue(point.equals(new Point(0, 1)));
	}

	public function test_offset()
	{
		var point = new Point();
		point.offset(10, 100);

		Assert.isTrue(point.equals(new Point(10, 100)));

		point.offset(-10, 0);

		Assert.isTrue(point.equals(new Point(0, 100)));
	}

	public function test_setTo()
	{
		var point = new Point(1.0, 2.0);
		point.setTo(5.0, 6.0);

		Assert.equals(5.0, point.x);
		Assert.equals(6.0, point.y);
	}

	public function test_subtract()
	{
		var point = new Point();

		Assert.isTrue(point.subtract(new Point(20, 20)).equals(new Point(-20, -20)));

		point = new Point(-20, 0);

		Assert.isTrue(point.subtract(new Point(20, 20)).equals(new Point(-40, -20)));

		point = new Point();
		point.subtract(new Point(20, 100));

		Assert.isTrue(point.equals(new Point()));
	}

	public function test_distance()
	{
		Assert.equals(100, Point.distance(new Point(), new Point(100, 0)));
		Assert.equals(120, Point.distance(new Point(0, -20), new Point(0, 100)));

		var differenceX = 100 - 20;
		var differenceY = 20 - 10;

		var distance = Math.sqrt((differenceX * differenceX) + (differenceY * differenceY));

		Assert.equals(distance, Point.distance(new Point(100, 20), new Point(20, 10)));
	}

	public function test_interpolate()
	{
		Assert.isTrue(Point.interpolate(new Point(), new Point(100, 100), 0.5).equals(new Point(50, 50)));
		Assert.isTrue(Point.interpolate(new Point(), new Point(100, 100), 0.2).equals(new Point(80, 80)));

		var point = new Point(-200, 100);

		Assert.equals(point.length * 0.1, Point.interpolate(point, new Point(), 0.1).length);
	}

	public function test_polar()
	{
		Assert.isTrue(Point.polar(1, 0).equals(new Point(1, 0)));
		Assert.equals(-10, Point.polar(10, -Math.PI).x);
	}
	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_addToOutput()
	{
		var point = new Point(1, 2);
		var other = new Point(10, 20);
		var output = new Point(-1, -1);

		Assert.equals(output, point.addToOutput(other, output));
		Assert.equals(11, output.x);
		Assert.equals(22, output.y);

		var result = point.addToOutput(other, null);
		Assert.equals(11, result.x);
		Assert.equals(22, result.y);
		Assert.notEquals(point, result);
		Assert.notEquals(other, result);
	}
	#end

	public function test_copyFrom()
	{
		var point = new Point(1, 2);
		var source = new Point(10, 20);
		point.copyFrom(source);

		Assert.equals(10, point.x);
		Assert.equals(20, point.y);
		Assert.equals(10, source.x);
		Assert.equals(20, source.y);
	}

	public function test_equals_differs_on_one_axis()
	{
		var point = new Point(1, 2);

		Assert.isTrue(point.equals(new Point(1, 2)));
		Assert.isFalse(point.equals(new Point(5, 2)));
		Assert.isFalse(point.equals(new Point(1, 5)));
		Assert.isFalse(point.equals(new Point(5, 5)));
		#if !flash
		// Flash's Point.equals(null) throws a TypeError
		Assert.isFalse(point.equals(null));
		#end
	}

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_interpolateToOutput()
	{
		var pt1 = new Point(10, 20);
		var pt2 = new Point(2, 4);
		var output = new Point(-1, -1);

		Assert.equals(output, Point.interpolateToOutput(pt1, pt2, 0.25, output));
		Assert.equals(4, output.x);
		Assert.equals(8, output.y);

		Point.interpolateToOutput(pt1, pt2, 1, output);
		Assert.equals(10, output.x);
		Assert.equals(20, output.y);

		Point.interpolateToOutput(pt1, pt2, 0, output);
		Assert.equals(2, output.x);
		Assert.equals(4, output.y);

		var result = Point.interpolateToOutput(pt1, pt2, 0.25, null);
		Assert.equals(4, result.x);
		Assert.equals(8, result.y);
	}
	#end

	public function test_normalize_zero_point()
	{
		var point = new Point();
		point.normalize(5);

		Assert.equals(0, point.x);
		Assert.equals(0, point.y);

		point = new Point(3, 4);
		point.normalize(10);

		Assert.floatEquals(6, point.x, 0.000001);
		Assert.floatEquals(8, point.y, 0.000001);
	}

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_polarToOutput()
	{
		var output = new Point(-1, -1);

		Assert.equals(output, Point.polarToOutput(2, Math.PI / 2, output));
		Assert.floatEquals(0, output.x, 0.000001);
		Assert.floatEquals(2, output.y, 0.000001);

		var result = Point.polarToOutput(2, Math.PI, null);
		Assert.floatEquals(-2, result.x, 0.000001);
		Assert.floatEquals(0, result.y, 0.000001);
	}
	#end

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_subtractToOutput()
	{
		var point = new Point(10, 20);
		var other = new Point(1, 2);
		var output = new Point(-1, -1);

		Assert.equals(output, point.subtractToOutput(other, output));
		Assert.equals(9, output.x);
		Assert.equals(18, output.y);

		var result = point.subtractToOutput(other, null);
		Assert.equals(9, result.x);
		Assert.equals(18, result.y);
		Assert.notEquals(point, result);
	}
	#end

	public function test_toString()
	{
		Assert.equals("(x=0, y=0)", new Point().toString());
		Assert.equals("(x=1.5, y=0)", new Point(1.5, -1 / Math.POSITIVE_INFINITY).toString());
		Assert.equals("(x=1e-9, y=1e+21)", new Point(1e-9, 1e21).toString());
		Assert.equals("(x=NaN, y=-Infinity)", new Point(Math.NaN, Math.NEGATIVE_INFINITY).toString());
	}
}

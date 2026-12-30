package;

import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class RectangleTest extends Test
{
	public function test_bottom()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(100, rect.bottom);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(0, rect.bottom);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.bottom);
	}

	public function test_bottomRight()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.notNull(rect.bottomRight);
		Assert.isOfType(rect.bottomRight, openfl.geom.Point);

		Assert.equals(100, rect.bottomRight.x);
		Assert.equals(100, rect.bottomRight.y);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(0, rect.bottomRight.x);
		Assert.equals(0, rect.bottomRight.y);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.bottomRight.x);
		Assert.equals(0, rect.bottomRight.y);
	}

	public function test_height()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(100, rect.height);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(100, rect.height);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.height);
	}

	public function test_left()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(0, rect.left);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(-100, rect.left);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.left);
	}

	public function test_right()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(100, rect.right);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(0, rect.right);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.right);
	}

	public function test_size()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.notNull(rect.size);
		Assert.isOfType(rect.size, openfl.geom.Point);

		Assert.equals(100, rect.size.x);
		Assert.equals(100, rect.size.y);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(100, rect.size.x);
		Assert.equals(100, rect.size.y);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.size.x);
		Assert.equals(0, rect.size.y);
	}

	public function test_top()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(0, rect.top);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(-100, rect.top);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.top);
	}

	public function test_topLeft()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.notNull(rect.topLeft);
		Assert.isOfType(rect.topLeft, openfl.geom.Point);

		Assert.equals(0, rect.topLeft.x);
		Assert.equals(0, rect.topLeft.y);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(-100, rect.topLeft.x);
		Assert.equals(-100, rect.topLeft.y);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.topLeft.x);
		Assert.equals(0, rect.topLeft.y);
	}
	public function test_topLeftKeepsTheOtherCorner()
	{
		var rect = new Rectangle(1, 2, 4, 3);
		rect.topLeft = new Point(-1.5, 2.25);

		Assert.equals("(x=-1.5, y=2.25, w=6.5, h=2.75)", rect.toString());
		Assert.equals(5, rect.right);
		Assert.equals(5, rect.bottom);
	}


	public function test_width()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(100, rect.width);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(100, rect.width);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.width);
	}

	public function test_x()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(0, rect.x);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(-100, rect.x);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.x);
	}

	public function test_y()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.equals(0, rect.y);

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.equals(-100, rect.y);

		rect = new Rectangle(0, 0, 0, 0);

		Assert.equals(0, rect.y);
	}

	public function test_new_()
	{
		var rect = new Rectangle();

		Assert.notNull(rect);
		Assert.equals(0, rect.x);
		Assert.equals(0, rect.y);
		Assert.equals(0, rect.width);
		Assert.equals(0, rect.height);

		rect = new Rectangle(100, 100, 100, 100);

		Assert.equals(100, rect.x);
		Assert.equals(100, rect.y);
		Assert.equals(100, rect.width);
		Assert.equals(100, rect.height);
	}

	public function test_clone()
	{
		var rect = new Rectangle(0, 0, 100, 100);
		var clone = rect.clone();

		Assert.notEquals(rect, clone);
		Assert.equals(rect.x, clone.x);
		Assert.equals(rect.y, clone.y);
		Assert.equals(rect.width, clone.width);
		Assert.equals(rect.height, clone.height);
	}

	public function test_contains()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isTrue(rect.contains(0, 0));
		Assert.isTrue(rect.contains(99, 99));
		Assert.isFalse(rect.contains(100, 100));

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.isTrue(rect.contains(-1, -1));
		Assert.isTrue(rect.contains(-100, -100));
		Assert.isFalse(rect.contains(-101, -101));
	}

	public function test_containsPoint()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isTrue(rect.containsPoint(new Point(0, 0)));
		Assert.isTrue(rect.containsPoint(new Point(99, 99)));
		Assert.isFalse(rect.containsPoint(new Point(100, 100)));

		rect = new Rectangle(-100, -100, 100, 100);

		Assert.isTrue(rect.containsPoint(new Point(-1, -1)));
		Assert.isTrue(rect.containsPoint(new Point(-100, -100)));
		Assert.isFalse(rect.containsPoint(new Point(-101, -101)));
	}

	public function test_containsRect()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isTrue(rect.containsRect(new Rectangle(0, 0, 100, 100)));
		Assert.isFalse(rect.containsRect(new Rectangle()));
		Assert.isFalse(rect.containsRect(new Rectangle(0, 0, 1, 0)));
		Assert.isTrue(rect.containsRect(new Rectangle(0, 0, 1, 1)));
		Assert.isTrue(rect.containsRect(new Rectangle(1, 1)));
		Assert.isFalse(rect.containsRect(new Rectangle(-1, 0, 100, 100)));
		Assert.isFalse(rect.containsRect(new Rectangle(0, 0, 100, 101)));

		rect = new Rectangle(-100, -100, 200, 200);

		Assert.isTrue(rect.containsRect(new Rectangle(-100, -100, 200, 200)));
		Assert.isTrue(rect.containsRect(new Rectangle()));
		Assert.isFalse(rect.containsRect(new Rectangle(-100, -100)));
		Assert.isFalse(rect.containsRect(new Rectangle(100, 100)));
		Assert.isTrue(rect.containsRect(new Rectangle(99, 99)));
		Assert.isFalse(rect.containsRect(new Rectangle(-101, -100, 200, 200)));
		Assert.isFalse(rect.containsRect(new Rectangle(-100, -100, 201, 201)));
	}

	public function test_copyFrom()
	{
		var source = new Rectangle(5.0, 6.0, 70.0, 90.0);
		var dest = new Rectangle(1.0, 2.0, 100.0, 101.0);

		source.copyFrom(dest);

		Assert.equals(1.0, source.x);
		Assert.equals(2.0, source.y);
		Assert.equals(100.0, source.width);
		Assert.equals(101.0, source.height);

		// to check if dest reference is not modified
		Assert.equals(1.00, dest.x);
		Assert.equals(2.0, dest.y);
		Assert.equals(100.00, dest.width);
		Assert.equals(101.0, dest.height);
	}

	public function test_equals()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isTrue(rect.equals(new Rectangle(0, 0, 100, 100)));
		Assert.isTrue(rect.equals(rect.clone()));
		Assert.isFalse(rect.equals(new Rectangle(1, 0, 100, 100)));
		Assert.isFalse(rect.equals(new Rectangle(0, 0, 100, 101)));
	}

	public function test_inflate()
	{
		var rect = new Rectangle(0, 0, 100, 100);
		rect.inflate(1, 0);

		Assert.equals(102, rect.width);
		Assert.equals(100, rect.height);
		Assert.equals(-1, rect.x);
		Assert.equals(0, rect.y);

		rect = new Rectangle(-100, -100, 100, 100);
		rect.inflate(2, 2);

		Assert.equals(104, rect.width);
		Assert.equals(2, rect.right);
		Assert.equals(-102, rect.x);
		Assert.equals(-102, rect.y);

		rect.inflate(-2, -2);

		Assert.equals(100, rect.width);
		Assert.equals(-100, rect.x);
	}

	public function test_inflatePoint()
	{
		var rect = new Rectangle(0, 0, 100, 100);
		rect.inflatePoint(new Point(1, 0));

		Assert.equals(102, rect.width);
		Assert.equals(100, rect.height);
		Assert.equals(-1, rect.x);
		Assert.equals(0, rect.y);

		rect = new Rectangle(-100, -100, 100, 100);
		rect.inflatePoint(new Point(2, 2));

		Assert.equals(104, rect.width);
		Assert.equals(2, rect.right);
		Assert.equals(-102, rect.x);
		Assert.equals(-102, rect.y);

		rect.inflatePoint(new Point(-2, -2));

		Assert.equals(100, rect.width);
		Assert.equals(-100, rect.x);
	}

	public function test_intersection()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isTrue(rect.intersection(new Rectangle()).equals(new Rectangle()));
		Assert.isTrue(rect.intersection(new Rectangle(50, 50, 100, 100)).equals(new Rectangle(50, 50, 50, 50)));
		Assert.isTrue(rect.intersection(new Rectangle(-50, -50, 100, 100)).equals(new Rectangle(0, 0, 50, 50)));
		Assert.isTrue(rect.intersection(new Rectangle(-100, -100, 100, 100)).equals(new Rectangle()));
	}

	public function test_intersects()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		Assert.isFalse(rect.intersects(new Rectangle()));
		Assert.isTrue(rect.intersects(new Rectangle(50, 50, 100, 100)));
		Assert.isTrue(rect.intersects(new Rectangle(-50, -50, 100, 100)));
		Assert.isFalse(rect.intersects(new Rectangle(-100, -100, 100, 100)));
	}

	public function test_isEmpty()
	{
		Assert.isTrue(new Rectangle().isEmpty());
		Assert.isTrue(new Rectangle(100, 100, -1, -1).isEmpty());
		Assert.isTrue(new Rectangle(0, 0, -1, -1).isEmpty());
		Assert.isTrue(new Rectangle(0, 0, 1, 0).isEmpty());
		Assert.isFalse(new Rectangle(0, 0, 1, 1).isEmpty());
	}

	public function test_offset()
	{
		var rect = new Rectangle();
		rect.offset(-1, -1);

		Assert.isTrue(rect.equals(new Rectangle(-1, -1, 0, 0)));

		rect.offset(1, 1);

		Assert.isTrue(rect.equals(new Rectangle()));

		rect = new Rectangle(0, 0, 100, 100);
		rect.offset(20, 0);

		Assert.isTrue(rect.equals(new Rectangle(20, 0, 100, 100)));
	}

	public function test_offsetPoint()
	{
		var rect = new Rectangle();
		rect.offsetPoint(new Point(-1, -1));

		Assert.isTrue(rect.equals(new Rectangle(-1, -1, 0, 0)));

		rect = new Rectangle(0, 0, 100, 100);
		rect.offsetPoint(new Point(20, 0));

		Assert.isTrue(rect.equals(new Rectangle(20, 0, 100, 100)));
	}

	public function test_setEmpty()
	{
		var rect = new Rectangle(0, 0, 100, 100);
		rect.setEmpty();

		Assert.isTrue(rect.isEmpty());

		rect = new Rectangle(0, 0, 100, 100);
		rect.setEmpty();

		Assert.isTrue(rect.equals(new Rectangle()));
	}

	public function test_setTo()
	{
		var rect = new Rectangle(0.0, 0.0, 100.0, 100.0);
		rect.setTo(5.0, 6.0, 7.0, 8.0);

		Assert.equals(5.0, rect.x);
		Assert.equals(6.0, rect.y);
		Assert.equals(7.0, rect.width);
		Assert.equals(8.0, rect.height);
	}

	public function test_union()
	{
		Assert.isTrue(new Rectangle().union(new Rectangle()).isEmpty());
		Assert.isTrue(new Rectangle().union(new Rectangle(0, 0, 100, 100)).equals(new Rectangle(0, 0, 100, 100)));
		Assert.isTrue(new Rectangle(-100, -100, 100, 100).union(new Rectangle(-20, -20, 100, 100)).equals(new Rectangle(-100, -100, 180, 180)));
		Assert.isTrue(new Rectangle(-100, -100, 10, 10).union(new Rectangle(100, 100, 10, 10)).equals(new Rectangle(-100, -100, 210, 210)));
	}

	public function test_unionWithNegativeSize()
	{
		// Such a rectangle is empty, and an empty one adds nothing
		var rectangle = new Rectangle(1, 2, 4, 3);
		Assert.equals("(x=1, y=2, w=4, h=3)", rectangle.union(new Rectangle(5, 5, -3, 2)).toString());
		Assert.equals("(x=1, y=2, w=4, h=3)", rectangle.union(new Rectangle(5, 5, 3, -2)).toString());
		Assert.equals("(x=1, y=2, w=4, h=3)", new Rectangle(5, 5, 3, -2).union(rectangle).toString());
		Assert.equals("(x=6, y=6, w=-1, h=-1)", new Rectangle(5, 5, -3, -2).union(new Rectangle(6, 6, -1, -1)).toString());
	}

	public function test_contains_edges()
	{
		var rect = new Rectangle(10, 20, 30, 40);

		// the left and top edges are inside, the right and bottom edges are outside
		Assert.isTrue(rect.contains(10, 20));
		Assert.isTrue(rect.contains(39, 59));
		Assert.isFalse(rect.contains(40, 30));
		Assert.isFalse(rect.contains(20, 60));
		Assert.isFalse(rect.contains(40, 60));
		Assert.isFalse(rect.contains(9, 30));
		Assert.isFalse(rect.contains(20, 19));

		// inside on one axis only
		Assert.isFalse(rect.contains(5, 30));
		Assert.isFalse(rect.contains(20, 5));
		Assert.isFalse(rect.contains(5, 5));
	}

	public function test_containsRect_edges()
	{
		var rect = new Rectangle(0, 0, 100, 100);

		// a rectangle may touch the edges
		Assert.isTrue(rect.containsRect(new Rectangle(0, 0, 100, 100)));
		Assert.isTrue(rect.containsRect(new Rectangle(1, 1, 98, 98)));
		Assert.isFalse(rect.containsRect(new Rectangle(-1, 0, 50, 50)));
		Assert.isFalse(rect.containsRect(new Rectangle(0, -1, 50, 50)));
		Assert.isFalse(rect.containsRect(new Rectangle(50, 0, 51, 50)));
		Assert.isFalse(rect.containsRect(new Rectangle(0, 50, 50, 51)));
	}

	public function test_equals_same_instance()
	{
		var rect = new Rectangle(1, 2, 3, 4);

		Assert.isTrue(rect.equals(rect));
		#if !flash
		// Flash's Rectangle.equals(null) throws a TypeError
		Assert.isFalse(rect.equals(null));
		#end
		Assert.isFalse(rect.equals(new Rectangle(1, 2, 3, 5)));
	}

	public function test_inflate_asymmetric()
	{
		var rect = new Rectangle(10, 10, 20, 20);
		rect.inflate(2, 3);

		Assert.equals(8, rect.x);
		Assert.equals(7, rect.y);
		Assert.equals(24, rect.width);
		Assert.equals(26, rect.height);
	}

	private function assertRect(x:Float, y:Float, width:Float, height:Float, rect:Rectangle, ?pos:haxe.PosInfos)
	{
		Assert.notNull(rect, null, pos);
		if (rect == null) return;
		Assert.equals(x, rect.x, null, pos);
		Assert.equals(y, rect.y, null, pos);
		Assert.equals(width, rect.width, null, pos);
		Assert.equals(height, rect.height, null, pos);
	}

	public function test_intersection_away_from_origin()
	{
		var a = new Rectangle(10, 20, 30, 40);
		var b = new Rectangle(20, 30, 40, 50);

		assertRect(20, 30, 20, 30, a.intersection(b));
		assertRect(20, 30, 20, 30, b.intersection(a));

		// one rectangle inside the other
		var inner = new Rectangle(15, 25, 5, 5);
		assertRect(15, 25, 5, 5, a.intersection(inner));
		assertRect(15, 25, 5, 5, inner.intersection(a));

		// overlapping on one axis only
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(20, 100, 10, 10)));
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(100, 30, 10, 10)));

		// touching edges and separate rectangles do not intersect
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(40, 20, 10, 40)));
		assertRect(0, 0, 0, 0, new Rectangle(40, 20, 10, 40).intersection(a));
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(10, 60, 30, 10)));
		assertRect(0, 0, 0, 0, new Rectangle(10, 60, 30, 10).intersection(a));
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(50, 20, 10, 40)));
		assertRect(0, 0, 0, 0, new Rectangle(50, 20, 10, 40).intersection(a));
		assertRect(0, 0, 0, 0, a.intersection(new Rectangle(10, 70, 30, 10)));
		assertRect(0, 0, 0, 0, new Rectangle(10, 70, 30, 10).intersection(a));
	}

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_intersectionToOutput()
	{
		var a = new Rectangle(10, 20, 30, 40);
		var b = new Rectangle(20, 30, 40, 50);
		var output = new Rectangle(-1, -2, -3, -4);

		Assert.equals(output, a.intersectionToOutput(b, output));
		assertRect(20, 30, 20, 30, output);
		Assert.equals(output, b.intersectionToOutput(a, output));
		assertRect(20, 30, 20, 30, output);

		// no output given
		assertRect(20, 30, 20, 30, a.intersectionToOutput(b, null));
		assertRect(20, 30, 20, 30, b.intersectionToOutput(a, null));

		var inner = new Rectangle(15, 25, 5, 5);
		assertRect(15, 25, 5, 5, a.intersectionToOutput(inner, output));
		assertRect(15, 25, 5, 5, inner.intersectionToOutput(a, output));

		// no intersection sets the output to empty
		var others = [
			new Rectangle(20, 100, 10, 10),
			new Rectangle(100, 30, 10, 10),
			new Rectangle(40, 20, 10, 40),
			new Rectangle(10, 60, 30, 10),
			new Rectangle(50, 20, 10, 40),
			new Rectangle(10, 70, 30, 10)
		];
		for (other in others)
		{
			output.setTo(-1, -2, -3, -4);
			Assert.equals(output, a.intersectionToOutput(other, output));
			assertRect(0, 0, 0, 0, output);
			output.setTo(-1, -2, -3, -4);
			Assert.equals(output, other.intersectionToOutput(a, output));
			assertRect(0, 0, 0, 0, output);
			assertRect(0, 0, 0, 0, a.intersectionToOutput(other, null));
		}
	}
	#end

	public function test_intersects_edges()
	{
		var a = new Rectangle(10, 20, 30, 40);

		Assert.isTrue(a.intersects(new Rectangle(20, 30, 40, 50)));
		Assert.isTrue(new Rectangle(20, 30, 40, 50).intersects(a));
		Assert.isTrue(a.intersects(new Rectangle(15, 25, 5, 5)));
		Assert.isTrue(new Rectangle(15, 25, 5, 5).intersects(a));
		Assert.isTrue(a.intersects(a));

		// touching edges and separate rectangles do not intersect
		Assert.isFalse(a.intersects(new Rectangle(40, 20, 10, 40)));
		Assert.isFalse(new Rectangle(40, 20, 10, 40).intersects(a));
		Assert.isFalse(a.intersects(new Rectangle(10, 60, 30, 10)));
		Assert.isFalse(new Rectangle(10, 60, 30, 10).intersects(a));
		Assert.isFalse(a.intersects(new Rectangle(50, 20, 10, 40)));
		Assert.isFalse(new Rectangle(50, 20, 10, 40).intersects(a));
		Assert.isFalse(a.intersects(new Rectangle(10, 70, 30, 10)));
		Assert.isFalse(new Rectangle(10, 70, 30, 10).intersects(a));
		Assert.isFalse(a.intersects(new Rectangle(0, 20, 10, 40)));
		Assert.isFalse(new Rectangle(0, 20, 10, 40).intersects(a));
		Assert.isFalse(a.intersects(new Rectangle(10, 0, 30, 20)));
		Assert.isFalse(new Rectangle(10, 0, 30, 20).intersects(a));

		// overlapping on one axis only
		Assert.isFalse(a.intersects(new Rectangle(20, 100, 10, 10)));
		Assert.isFalse(a.intersects(new Rectangle(100, 30, 10, 10)));
	}

	public function test_isEmpty_zero_size()
	{
		Assert.isTrue(new Rectangle(0, 0, 0, 10).isEmpty());
		Assert.isTrue(new Rectangle(0, 0, 10, 0).isEmpty());
		Assert.isTrue(new Rectangle(0, 0, -1, 10).isEmpty());
		Assert.isTrue(new Rectangle(0, 0, 10, -1).isEmpty());
		Assert.isFalse(new Rectangle(0, 0, 1, 1).isEmpty());
	}

	public function test_left_top_setters()
	{
		var rect = new Rectangle(10, 10, 20, 20);
		rect.left = 15;

		assertRect(15, 10, 15, 20, rect);

		rect.left = 5;

		assertRect(5, 10, 25, 20, rect);

		rect.top = 15;

		assertRect(5, 15, 25, 15, rect);

		rect.top = 5;

		assertRect(5, 5, 25, 25, rect);
	}

	public function test_union_empty_and_order()
	{
		var a = new Rectangle(0, 0, 10, 10);
		var b = new Rectangle(20, 30, 10, 10);

		assertRect(0, 0, 30, 40, a.union(b));
		assertRect(0, 0, 30, 40, b.union(a));

		var outer = new Rectangle(0, 0, 100, 100);
		var inner = new Rectangle(10, 10, 10, 10);

		assertRect(0, 0, 100, 100, outer.union(inner));
		assertRect(0, 0, 100, 100, inner.union(outer));

		// a rectangle with a zero width or height is ignored
		assertRect(5, 5, 10, 10, new Rectangle(0, 0, 10, 0).union(new Rectangle(5, 5, 10, 10)));
		assertRect(5, 5, 10, 10, new Rectangle(0, 0, 0, 10).union(new Rectangle(5, 5, 10, 10)));
		assertRect(5, 5, 10, 10, new Rectangle(5, 5, 10, 10).union(new Rectangle(0, 0, 10, 0)));
		assertRect(5, 5, 10, 10, new Rectangle(5, 5, 10, 10).union(new Rectangle(0, 0, 0, 10)));

		// and the result is a new rectangle
		var rect = new Rectangle(5, 5, 10, 10);
		Assert.notEquals(rect, rect.union(new Rectangle()));
	}

	// OpenFL only: Flash has no *ToOutput methods
	#if !flash
	public function test_unionToOutput()
	{
		var a = new Rectangle(0, 0, 10, 10);
		var b = new Rectangle(20, 30, 10, 10);
		var output = new Rectangle(-1, -2, -3, -4);

		Assert.equals(output, a.unionToOutput(b, output));
		assertRect(0, 0, 30, 40, output);
		Assert.equals(output, b.unionToOutput(a, output));
		assertRect(0, 0, 30, 40, output);
		assertRect(0, 0, 30, 40, a.unionToOutput(b, null));

		var outer = new Rectangle(0, 0, 100, 100);
		var inner = new Rectangle(10, 10, 10, 10);

		assertRect(0, 0, 100, 100, outer.unionToOutput(inner, output));
		assertRect(0, 0, 100, 100, inner.unionToOutput(outer, output));

		// a rectangle with a zero width or height is ignored
		var full = new Rectangle(5, 5, 10, 10);
		var flat = new Rectangle(0, 0, 10, 0);
		var thin = new Rectangle(0, 0, 0, 10);

		Assert.equals(output, flat.unionToOutput(full, output));
		assertRect(5, 5, 10, 10, output);
		assertRect(5, 5, 10, 10, thin.unionToOutput(full, output));
		assertRect(5, 5, 10, 10, flat.unionToOutput(full, null));
		Assert.equals(output, full.unionToOutput(flat, output));
		assertRect(5, 5, 10, 10, output);
		assertRect(5, 5, 10, 10, full.unionToOutput(thin, output));
		assertRect(5, 5, 10, 10, full.unionToOutput(flat, null));
	}
	#end

	public function test_toString()
	{
		// what AIR 32 gives
		Assert.equals("(x=0, y=0, w=0, h=0)", new Rectangle().toString());
		Assert.equals("(x=1, y=2, w=3.5, h=-4)", new Rectangle(1, 2, 3.5, -4).toString());
		Assert.equals("(x=NaN, y=1e+21, w=1e-7, h=Infinity)", new Rectangle(Math.NaN, 1e21, 1e-7, Math.POSITIVE_INFINITY).toString());
	}
}

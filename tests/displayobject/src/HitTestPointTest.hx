package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Graphics;
import openfl.display.GraphicsPathWinding;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.TriangleCulling;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.Lib;
import openfl.Vector;
import utest.Assert;
import utest.Async;
import utest.Test;

/** `hitTestPoint()` and `getObjectsUnderPoint()`, with the answers of AIR 32. **/
class HitTestPointTest extends Test
{
	private var root:Sprite;

	public function setup()
	{
		root = new Sprite();
		root.name = "root";
		#if flash
		Lib.current.stage.addChild(root);
		#end
	}

	public function teardown()
	{
		#if flash
		Lib.current.stage.removeChild(root);
		#end
		root = null;
	}

	private static function shape(x:Float, y:Float, width:Float, height:Float, name:String = "shape"):Shape
	{
		var shape = new Shape();
		shape.name = name;
		shape.graphics.beginFill(0);
		shape.graphics.drawRect(x, y, width, height);
		return shape;
	}

	private static function sprite(x:Float, y:Float, width:Float, height:Float, name:String = "sprite"):Sprite
	{
		var sprite = new Sprite();
		sprite.name = name;
		sprite.graphics.beginFill(0);
		sprite.graphics.drawRect(x, y, width, height);
		return sprite;
	}

	private function check(box:Bool, shape:Bool, object:DisplayObject, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(box, HitTest.test(object, x, y, false), "box of " + object.name + " at " + x + ", " + y, pos);
		Assert.equals(shape, HitTest.test(object, x, y, true), "shape of " + object.name + " at " + x + ", " + y, pos);
	}

	private function checkUnder(names:Array<String>, container:DisplayObjectContainer, x:Float, y:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.same(names, [for (object in container.getObjectsUnderPoint(new Point(x, y))) object.name], null, "at " + x + ", " + y, pos);
	}

	public function test_oneBox()
	{
		// Without the shape there is one box around all in a container, with what lies between them
		root.addChild(shape(0, 0, 10, 10));
		root.addChild(shape(40, 0, 10, 10));
		check(true, true, root, 5, 5);
		check(true, false, root, 20, 5);
		check(true, true, root, 45, 5);
		check(false, false, root, 55, 5);
	}

	public function test_oneBoxOfTurned()
	{
		// and that box lies straight on the stage
		var object = shape(-20, -20, 40, 40);
		object.x = object.y = 50;
		object.rotation = 45;
		root.addChild(object);
		check(true, false, object, 25, 25);
		check(true, true, object, 50, 50);
		check(false, false, object, 20, 20);
	}

	public function test_boxEdges()
	{
		var object = shape(10, 10, 20, 20);
		root.addChild(object);

		for (x in [10.0, 30.0, 30.02, 30.04]) Assert.isTrue(HitTest.test(object, x, 20, false), "x " + x);
		for (x in [9.94, 9.99, 30.05, Math.NaN]) Assert.isFalse(HitTest.test(object, x, 20, false), "x " + x);
		for (y in [10.0, 30.0]) Assert.isTrue(HitTest.test(object, 20, y, false), "y " + y);
		for (y in [9.94, 30.05]) Assert.isFalse(HitTest.test(object, 20, y, false), "y " + y);

		// cut off toward 0 on both sides of it
		object.x = object.y = -20;
		Assert.isTrue(HitTest.test(object, -10.04, 0, false));
		Assert.isTrue(HitTest.test(object, 10.04, 0, false));
		Assert.isFalse(HitTest.test(object, 10.05, 0, false));
		Assert.isFalse(HitTest.test(object, Math.POSITIVE_INFINITY, 0, false));
		Assert.isFalse(HitTest.test(object, 1e10, 0, false));
	}

	public function test_boxOfNothing()
	{
		check(false, false, root, 0, 0);

		var line = new Shape();
		line.graphics.beginFill(0);
		line.graphics.moveTo(0, 10);
		line.graphics.lineTo(50, 10);
		root.addChild(line);
		Assert.isTrue(HitTest.test(line, 20, 10, false));
	}

	public function test_hidden()
	{
		// Flash finds what is hidden, and OpenFL does not. getObjectsUnderPoint() does not in either.
		var found = #if flash true #else false #end;
		var text = new TextField();
		text.text = "wwwwwww";
		var state = shape(0, 0, 20, 20);
		var objects:Array<DisplayObject> = [
			new Bitmap(new BitmapData(20, 20)),
			text,
			shape(0, 0, 20, 20),
			sprite(0, 0, 20, 20),
			new SimpleButton(state, state, state, state)
		];

		for (object in objects)
		{
			root.addChild(object);
			check(true, true, object, 10, 10);
			Assert.equals(1, root.getObjectsUnderPoint(new Point(10, 10)).length);

			object.visible = false;
			check(found, found, object, 10, 10);
			check(found, found, root, 10, 10);
			Assert.equals(0, root.getObjectsUnderPoint(new Point(10, 10)).length);

			object.visible = true;
			root.visible = false;
			check(true, true, object, 10, 10);
			check(found, found, root, 10, 10);
			Assert.equals(0, root.getObjectsUnderPoint(new Point(10, 10)).length);

			root.visible = true;
			root.removeChild(object);
		}
	}

	public function test_hiddenChild()
	{
		// What is hidden does not make the box larger in OpenFL
		var found = #if flash true #else false #end;
		var hidden = sprite(30, 0, 20, 20);
		hidden.visible = false;
		root.addChild(sprite(0, 0, 20, 20));
		root.addChild(hidden);

		check(true, true, root, 10, 10);
		check(found, false, root, 25, 10);
		check(found, found, root, 40, 10);
		check(found, found, hidden, 40, 10);
	}

	public function test_mask()
	{
		var object = sprite(0, 0, 20, 20);
		var mask = sprite(0, 0, 5, 20, "mask");
		root.addChild(object);
		root.addChild(mask);
		object.mask = mask;

		check(true, false, mask, 3, 10);
		check(true, true, object, 3, 10);
		check(true, false, object, 10, 10);
		check(true, false, root, 10, 10);
		checkUnder(["sprite"], root, 3, 10);
		checkUnder([], root, 10, 10);
	}

	public function test_hitArea()
	{
		// It is for the mouse only
		var object = sprite(0, 0, 5, 16);
		var area = sprite(0, 0, 30, 16, "area");
		object.hitArea = area;
		root.addChild(object);
		check(true, true, object, 3, 5);
		check(false, false, object, 10, 5);
		checkUnder(["sprite"], root, 3, 5);
		checkUnder([], root, 10, 5);
	}

	public function test_edges()
	{
		// Of a shape and of a bitmap the left edge is out and the right one in, the top one in and the bottom one out
		var bitmap = new Bitmap(new BitmapData(10, 10));
		var filled = shape(0, 0, 10, 10);
		var curved = new Shape();
		curved.graphics.beginFill(0);
		curved.graphics.drawRoundRect(0, 0, 10, 10, 2, 2);

		for (object in [bitmap, filled, curved])
		{
			object.name = "object";
			object.x = object.y = 10;
			root.addChild(object);

			for (point in [[20, 15], [15, 10], [11, 15], [15, 19]])
			{
				Assert.isTrue(HitTest.test(object, point[0], point[1], true), "at " + point);
				checkUnder(["object"], root, point[0], point[1]);
			}

			for (point in [[10, 15], [15, 20], [21, 15], [15, 9]])
			{
				Assert.isFalse(HitTest.test(object, point[0], point[1], true), "at " + point);
				checkUnder([], root, point[0], point[1]);
			}

			root.removeChild(object);
		}
	}

	public function test_triangles()
	{
		var vertices = Vector.ofArray(([5, 5, 25, 5, 5, 55] : Array<Float>));
		var uvtData = Vector.ofArray(([0, 0, 1, 0, 0, 1] : Array<Float>));

		function add(name:String, draw:Graphics->Void):Shape
		{
			var shape = new Shape();
			shape.name = name;
			draw(shape.graphics);
			root.addChild(shape);
			return shape;
		}

		var object = add("triangle", function(graphics)
		{
			graphics.beginFill(0, 0);
			graphics.drawTriangles(vertices);
		});
		check(true, true, object, 10, 20);
		check(true, false, object, 22, 50);

		// Points and lines are no triangles, and have no inside
		object = add("collapsed triangles", function(graphics)
		{
			graphics.beginFill(0);
			graphics.drawTriangles(Vector.ofArray(([5, 5, 25, 5, 5, 55, 50, 50, 50, 50, 50, 50, 0, 30, 60, 30, 30, 30] : Array<Float>)));
		});
		check(true, true, object, 10, 20);
		check(true, false, object, 40, 40);
		check(true, false, object, 40, 30);

		object = add("triangle without a fill", function(graphics) graphics.drawTriangles(vertices));
		check(true, false, object, 10, 20);

		for (culling in [TriangleCulling.POSITIVE, TriangleCulling.NEGATIVE])
		{
			object = add("culled triangle, " + culling, function(graphics)
			{
				graphics.beginFill(0);
				graphics.drawTriangles(vertices, null, null, culling);
			});
			check(true, culling == TriangleCulling.NEGATIVE, object, 10, 20);
		}

		object = add("triangle of a bitmap", function(graphics)
		{
			graphics.beginBitmapFill(new BitmapData(8, 8, true, 0));
			graphics.drawTriangles(vertices, null, uvtData);
		});
		check(true, true, object, 10, 20);
		check(true, false, object, 22, 50);

		// Nothing is drawn of this
		object = add("triangle of a color with uvtData", function(graphics)
		{
			graphics.beginFill(0);
			graphics.drawTriangles(vertices, null, uvtData);
		});
		check(true, false, object, 10, 20);

		object = add("triangle and rectangle", function(graphics)
		{
			graphics.beginFill(0);
			graphics.drawRect(0, 0, 60, 60);
			graphics.drawTriangles(vertices);
		});
		check(true, true, object, 10, 20);
		check(true, true, object, 40, 40);

		// A shape that has been hit takes nothing along that the next one is hit with
		#if !flash
		@:privateAccess object.__cleanup();
		#end
		object = add("circle", function(graphics)
		{
			graphics.beginFill(0);
			graphics.drawCircle(30, 30, 25);
		});
		check(true, true, object, 30, 30);
		check(true, false, object, 7, 7);
	}

	public function test_winding()
	{
		// A square in a square, both clockwise
		for (winding in [GraphicsPathWinding.EVEN_ODD, GraphicsPathWinding.NON_ZERO])
		{
			var object = new Shape();
			object.name = "path, " + winding;
			object.graphics.beginFill(0);
			object.graphics.drawPath(Vector.ofArray([1, 2, 2, 2, 2, 1, 2, 2, 2, 2]),
				Vector.ofArray(([5, 5, 55, 5, 55, 55, 5, 55, 5, 5, 20, 20, 40, 20, 40, 40, 20, 40, 20, 20] : Array<Float>)), winding);
			root.addChild(object);
			check(true, winding == GraphicsPathWinding.NON_ZERO, object, 30, 30);
			check(true, true, object, 10, 30);
		}
	}

	public function test_edgesOfText()
	{
		// All four are in
		var text = new TextField();
		text.name = "text";
		text.width = text.height = 10;
		text.x = text.y = 10;
		root.addChild(text);

		for (point in [[10, 15], [20, 15], [15, 10], [15, 20], [10, 10], [20, 10], [20, 20], [10, 20]])
		{
			Assert.isTrue(HitTest.test(text, point[0], point[1], true), "at " + point);
			checkUnder(["text"], root, point[0], point[1]);
		}

		for (point in [[9, 15], [21, 15], [15, 9], [15, 21]])
		{
			Assert.isFalse(HitTest.test(text, point[0], point[1], true), "at " + point);
			checkUnder([], root, point[0], point[1]);
		}
	}

	public function test_scrollRect(async:Async)
	{
		// Once it is drawn, the box is what the scrollRect shows, where it is drawn on the stage. Of an object inside, it
		// is the whole object, moved with the rest.
		var probe = sprite(0, 0, 4, 4, "probe");
		root.addChild(probe);
		var add = function(object:Sprite, x:Float, y:Float, size:Float):Sprite
		{
			object.scrollRect = new Rectangle(x, y, size, size);
			root.addChild(object);
			return object;
		};
		var within = function(object:DisplayObject):Sprite
		{
			var parent = new Sprite();
			parent.name = "parent";
			parent.addChild(object);
			return parent;
		};

		var itself = add(sprite(0, 0, 50, 50, "itself"), 0, 0, 20);
		var scrolled = add(sprite(0, 0, 50, 50, "scrolled"), 10, 10, 20);
		var wide = add(sprite(0, 0, 50, 50, "wide"), 0, 0, 80);
		var empty = add(sprite(0, 0, 50, 50, "empty"), 60, 60, 20);
		var parent = add(within(sprite(0, 0, 50, 50, "child")), 10, 10, 20);
		var child = parent.getChildAt(0);
		var grandparent = add(within(within(sprite(0, 0, 50, 50, "grandchild"))), 10, 10, 20);
		var grandchild = cast(grandparent.getChildAt(0), Sprite).getChildAt(0);
		var kid = add(sprite(0, 0, 50, 50, "kid"), 20, 20, 20);
		var both = add(within(kid), 10, 10, 30);
		var bitmap = new Bitmap(new BitmapData(50, 50));
		bitmap.name = "bitmap";
		bitmap.scrollRect = new Rectangle(0, 0, 20, 20);
		root.addChild(bitmap);

		// for each of the points, whether the box and the shape are hit
		var points = [-15, -5, 5, 15, 25, 35, 45, 60];
		var checkAll = function(expected:String, object:DisplayObject, ?pos:haxe.PosInfos):Void
		{
			var found = [];
			for (x in points)
			{
				found.push((HitTest.test(object, x, x, false) ? "B" : "-") + (HitTest.test(object, x, x, true) ? "S" : "-"));
				probe.x = probe.y = x - 2;
				Assert.equals(found[found.length - 1].charAt(0) == "B", object.hitTestObject(probe), object.name + " hits the probe at " + x, pos);
			}
			Assert.equals(expected, found.join(" "), object.name, pos);
		};

		DisplayObject3DTest.whenDrawn(async, function()
		{
			checkAll("-- -- BS BS -- -- -- --", itself);
			checkAll("-- -- BS BS -- -- -- --", scrolled);
			checkAll("-- -- BS BS BS BS BS B-", wide);
			checkAll("-- -- B- B- -- -- -- --", empty);
			checkAll("-- -- BS BS -- -- -- --", parent);
			checkAll("-- B- BS BS B- B- -- --", child);
			checkAll("-- B- BS BS B- B- -- --", grandchild);
			checkAll("-- B- BS -- -- -- -- --", kid);
			checkAll("-- -- BS B- B- -- -- --", both);
			checkAll("-- -- BS BS -- -- -- --", bitmap);
		});
	}

	public function test_objectsUnderPoint()
	{
		// What a sprite draws itself comes before its children
		for (name in ["a", "b"])
		{
			var child = sprite(0, 0, 20, 20, name);
			child.addChild(shape(0, 0, 10, 10, name + "1"));
			root.addChild(child);
		}

		checkUnder(["a", "a1", "b", "b1"], root, 5, 5);
		checkUnder(["a", "b"], root, 15, 5);
		checkUnder([], root, 25, 5);

		root.graphics.beginFill(0);
		root.graphics.drawRect(0, 0, 30, 30);
		checkUnder(["root", "a", "a1", "b", "b1"], root, 5, 5);
		checkUnder(["root"], root, 25, 5);

		// also where they take no mouse
		root.mouseEnabled = root.mouseChildren = false;
		checkUnder(["root", "a", "a1", "b", "b1"], root, 5, 5);
	}

	public function test_objectsUnderPointByShape()
	{
		var triangle = new Shape();
		triangle.name = "triangle";
		triangle.graphics.beginFill(0);
		triangle.graphics.moveTo(0, 0);
		triangle.graphics.lineTo(100, 0);
		triangle.graphics.lineTo(0, 100);
		root.addChild(triangle);
		checkUnder(["triangle"], root, 10, 10);
		checkUnder([], root, 90, 90);

		root.removeChild(triangle);
		var apart = shape(0, 0, 10, 10, "apart");
		apart.graphics.drawRect(90, 0, 10, 10);
		root.addChild(apart);
		checkUnder(["apart"], root, 5, 5);
		checkUnder([], root, 50, 5);
		checkUnder(["apart"], root, 95, 5);
	}
}

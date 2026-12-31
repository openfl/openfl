package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.filters.DropShadowFilter;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// Filters on objects with a scrollRect. As in Flash, they see only what the scrollRect leaves. The shadow here is 30 pixels
// to the right of an object of 20 x 20 pixels, so that there is nothing between them, but the bitmap that the filter is
// made in reaches over that gap. Each is checked with draw(), and on the stage where there is a window that can be read.
class ScrollRectFilterTest extends Test
{
	private static inline var BLUE:Int = 0x336699;
	private static inline var GREEN:Int = 0x40FF80;
	private static inline var ORANGE:Int = 0xFF8040;
	private static inline var RED:Int = 0xC00000;

	private var root:Sprite;

	public function setup():Void
	{
		root = new Sprite();
		root.graphics.beginFill(BLUE);
		root.graphics.drawRect(0, 0, 120, 80);
		#if !flash
		if (Lib.current.stage != null) Lib.current.stage.addChild(root);
		#end
	}

	public function teardown():Void
	{
		if (root.parent != null) root.parent.removeChild(root);
	}

	// 100 x 100 pixels, orange on the left and green on the right
	private static function createShape():Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(ORANGE);
		shape.graphics.drawRect(0, 0, 50, 100);
		shape.graphics.beginFill(GREEN);
		shape.graphics.drawRect(50, 0, 50, 100);
		return shape;
	}

	private static function createObjects():Map<String, DisplayObject>
	{
		var sprite = new Sprite();
		sprite.addChild(createShape());

		var bitmapData = new BitmapData(100, 100, false, ORANGE);
		bitmapData.fillRect(new Rectangle(50, 0, 50, 100), GREEN);

		var state = createShape();

		return [
			"sprite" => sprite,
			"shape" => createShape(),
			"bitmap" => new Bitmap(bitmapData),
			"button" => new SimpleButton(state, state, state, state)
		];
	}

	private function add(object:DisplayObject, rotation:Float):Void
	{
		object.scrollRect = new Rectangle(25, 30, 20, 20);
		object.filters = [new DropShadowFilter(30, 0, RED, 1, 0, 0, 1, 1)];
		object.x = 40;
		object.y = 30;
		object.rotation = rotation;
		root.addChild(object);
	}

	private function check(name:String, rotation:Float, color:Int):Void
	{
		var bitmapData = new BitmapData(120, 80, true, 0);
		bitmapData.draw(root);
		compare(name + " with draw()", rotation, color, function(x, y) return bitmapData.getPixel(x, y));

		#if (!flash && lime)
		var stage = Lib.current.stage;
		if (root.stage == null || stage.context3D == null || stage.window == null) return;
		var image = DisplayObject3DRenderTest.renderNext(stage);
		compare(name + " on the stage", rotation, color, function(x, y) return image.getPixel32(x, y, ARGB32) & 0xFFFFFF);
		#end
	}

	private function compare(name:String, rotation:Float, color:Int, pixel:Int->Int->Int):Void
	{
		// the middle of what the scrollRect shows
		var angle = rotation * Math.PI / 180;
		var middle = new Point(40 + 10 * Math.cos(angle) - 10 * Math.sin(angle), 30 + 10 * Math.sin(angle) + 10 * Math.cos(angle));
		var y = Std.int(middle.y);

		// inside, in the gap, in the shadow, and right of it
		var expected = [color, BLUE, RED, BLUE];
		var actual = [for (x in [0, 15, 30, 48]) pixel(Std.int(middle.x + x), y)];
		// left of it, above and below
		for (offset in [new Point(-15, 0), new Point(0, -15), new Point(0, 15)])
		{
			expected.push(BLUE);
			actual.push(pixel(Std.int(middle.x + offset.x), Std.int(middle.y + offset.y)));
		}

		Assert.equals([for (value in expected) StringTools.hex(value, 6)].join(" "), [for (value in actual) StringTools.hex(value, 6)].join(" "), name);
	}

	public function test_filterSeesOnlyWhatIsShown():Void
	{
		for (rotation in [0, 30, 90])
		{
			var objects = createObjects();
			for (name in objects.keys())
			{
				var object = objects[name];
				add(object, rotation);
				check(name + " turned by " + rotation, rotation, ORANGE);
				root.removeChild(object);
			}
		}
	}

	public function test_scrollRectMovedAfterFirstFrame():Void
	{
		for (rotation in [0, 30])
		{
			var objects = createObjects();
			for (name in objects.keys())
			{
				var object = objects[name];
				add(object, rotation);
				check(name + " turned by " + rotation + " at first", rotation, ORANGE);
				object.scrollRect = new Rectangle(60, 40, 20, 20);
				check(name + " turned by " + rotation + " and moved", rotation, GREEN);
				object.scrollRect = new Rectangle(25, 40, 20, 20);
				check(name + " turned by " + rotation + " and moved back", rotation, ORANGE);
				root.removeChild(object);
			}
		}
	}
}

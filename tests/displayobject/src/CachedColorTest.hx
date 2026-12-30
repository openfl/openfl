package;

import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.filters.BitmapFilter;
import openfl.filters.BitmapFilterQuality;
import openfl.filters.BlurFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.ColorTransform;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// Color transforms of objects that are drawn through a bitmap, and of their parents. As in Flash, filters see an object in
// its own colors, and the color transform changes what they give. Without filters it changes each fill. The expected
// values are what AIR 32 draws. Each is checked with draw(), and on the stage where there is a window that can be read.
class CachedColorTest extends Test
{
	private static inline var BLUE:Int = 0x336699;
	private static inline var GREEN:Int = 0x40FF80;
	private static inline var ORANGE:Int = 0xFF8040;

	private var child:Sprite;
	private var parent:Sprite;
	private var root:Sprite;

	public function setup():Void
	{
		root = new Sprite();
		parent = new Sprite();
		child = new Sprite();
		root.addChild(parent);
		parent.addChild(child);

		parent.graphics.beginFill(BLUE);
		parent.graphics.drawRect(0, 0, 60, 40);

		var shape = new Shape();
		shape.graphics.beginFill(ORANGE);
		shape.graphics.drawRect(0, 0, 20, 20);
		child.addChild(shape);
		shape = new Shape();
		shape.graphics.beginFill(GREEN);
		shape.graphics.drawRect(20, 0, 20, 20);
		child.addChild(shape);
		child.x = 10;
		child.y = 10;
	}

	private static function colored(color:Int, transforms:Array<ColorTransform>):Int
	{
		var red:Float = (color >> 16) & 0xFF, green:Float = (color >> 8) & 0xFF, blue:Float = color & 0xFF;

		for (transform in transforms)
		{
			red = limit(red * transform.redMultiplier + transform.redOffset);
			green = limit(green * transform.greenMultiplier + transform.greenOffset);
			blue = limit(blue * transform.blueMultiplier + transform.blueOffset);
		}

		return (Math.round(red) << 16) | (Math.round(green) << 8) | Math.round(blue);
	}

	private static function limit(value:Float):Float
	{
		return value < 0 ? 0 : value > 0xFF ? 0xFF : value;
	}

	private static function isNear(a:Int, b:Int):Bool
	{
		for (shift in [16, 8, 0])
		{
			if (Math.abs(((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)) > 3) return false;
		}

		return true;
	}

	private function check(name:String, expected:Array<Int>):Void
	{
		var bitmapData = new BitmapData(60, 40, true, 0);
		bitmapData.draw(root);
		compare(name + " with draw()", expected, function(x, y) return bitmapData.getPixel(x, y));

		#if (!flash && lime)
		var stage = Lib.current.stage;
		if (root.stage == null || stage.context3D == null || stage.window == null) return;
		var image = DisplayObject3DRenderTest.renderNext(stage);
		compare(name + " on the stage", expected, function(x, y) return image.getPixel32(x, y, ARGB32) & 0xFFFFFF);
		#end
	}

	private function compare(name:String, expected:Array<Int>, pixel:Int->Int->Int):Void
	{
		var actual = [pixel(5, 20), pixel(20, 20), pixel(40, 20)];
		var isSame = true;
		for (i in 0...3) if (!isNear(actual[i], expected[i])) isSame = false;
		Assert.isTrue(isSame, name + ": " + [for (color in actual) StringTools.hex(color, 6)].join(" ") + " for "
			+ [for (color in expected) StringTools.hex(color, 6)].join(" "));
	}

	private function eachKind(run:String->Bool->Void):Void
	{
		for (parentKind in ["plain", "filtered", "cached"])
		{
			for (childKind in ["filtered", "blurred", "cached", "plain"])
			{
				setup();
				// red and green change places
				if (childKind == "filtered") child.filters = [new ColorMatrixFilter([0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0])];
				if (childKind == "blurred") child.filters = [new BlurFilter(3, 3, BitmapFilterQuality.LOW)];
				if (childKind == "cached") child.cacheAsBitmap = true;
				if (parentKind == "filtered") parent.filters = [new BlurFilter(3, 3, BitmapFilterQuality.LOW)];
				if (parentKind == "cached") parent.cacheAsBitmap = true;

				#if !flash
				if (Lib.current.stage != null) Lib.current.stage.addChild(root);
				#end
				run(childKind + " child of a " + parentKind + " parent", childKind == "filtered");
				if (root.parent != null) root.parent.removeChild(root);
			}
		}
	}

	private static function getSteps():Array<ColorTransform>
	{
		return [
			new ColorTransform(0, 0, 0, 1, 90, 30, 90, 0),
			new ColorTransform(),
			new ColorTransform(0.5, 0.5, 0.5, 1, 90, 30, 90, 0),
			new ColorTransform(1, 0, 1, 1, 0, 0, 0, 0),
			new ColorTransform(0, 1, 0.5),
			new ColorTransform(-1, -1, -1, 1, 255, 255, 255, 0),
			new ColorTransform(0.004, 0.004, 0.004, 1, 40, 80, 120, 0),
			new ColorTransform(0, 0, 0),
			new ColorTransform(2, 2, 2, 1, -100, -100, -100, 0),
			new ColorTransform()
		];
	}

	private static function getColors(isFiltered:Bool):Array<Int>
	{
		return [BLUE, isFiltered ? 0x80FF40 : ORANGE, isFiltered ? 0xFF4080 : GREEN];
	}

	public function test_parent()
	{
		eachKind(function(name, isFiltered)
		{
			for (i in 0...getSteps().length)
			{
				var transform = getSteps()[i];
				parent.transform.colorTransform = transform;
				check(name + ", step " + i, [for (color in getColors(isFiltered)) colored(color, [transform])]);
			}
		});
	}

	public function test_child()
	{
		// The color transform of the object with the filter itself
		eachKind(function(name, isFiltered)
		{
			var colors = getColors(isFiltered);

			for (i in 0...getSteps().length)
			{
				var transform = getSteps()[i];
				child.transform.colorTransform = transform;
				check(name + ", step " + i, [colors[0], colored(colors[1], [transform]), colored(colors[2], [transform])]);
			}
		});
	}

	public function test_both()
	{
		eachKind(function(name, isFiltered)
		{
			var colors = getColors(isFiltered);
			var black = new ColorTransform(0, 0, 0, 1, 40, 80, 120, 0);
			var half = new ColorTransform(0.5, 0.5, 0.5);
			var none = new ColorTransform();
			var i = 0;

			for (transforms in [[black, half], [half, black], [none, black], [black, none], [half, half], [none, none]])
			{
				child.transform.colorTransform = transforms[0];
				parent.transform.colorTransform = transforms[1];
				check(name + ", step " + i++, [
					colored(colors[0], [transforms[1]]),
					colored(colors[1], transforms),
					colored(colors[2], transforms)
				]);
			}
		});
	}

	public function test_alpha()
	{
		// Colors and an alpha together, over white
		eachKind(function(name, isFiltered)
		{
			var background = new Shape();
			background.graphics.beginFill(0xFFFFFF);
			background.graphics.drawRect(0, 0, 60, 40);
			root.addChildAt(background, 0);
			var colors = getColors(isFiltered);
			parent.graphics.clear();

			for (alpha in [0.5, 1, 0.25])
			{
				var transform = new ColorTransform(0, 0, 0, alpha, 90, 30, 90, 0);
				parent.transform.colorTransform = transform;
				var over = new ColorTransform(alpha, alpha, alpha, 1, 0xFF * (1 - alpha), 0xFF * (1 - alpha), 0xFF * (1 - alpha), 0);
				check(name + ", black with an alpha of " + alpha, [0xFFFFFF, colored(colors[1], [transform, over]), colored(colors[2], [transform, over])]);

				transform = new ColorTransform(1, 1, 1, alpha);
				parent.transform.colorTransform = transform;
				check(name + ", its colors with an alpha of " + alpha, [0xFFFFFF, colored(colors[1], [over]), colored(colors[2], [over])]);
			}
		});
	}

	public function test_fills()
	{
		// Two fills that are half transparent, and overlap: the values are those of the first, of both and of the second
		var transforms = [
			new ColorTransform(),
			new ColorTransform(1, 1, 1, 0.5, 0, 0, 0, 64),
			new ColorTransform(1, 1, 1, 1, 0, 0, 0, 64),
			new ColorTransform(1, 1, 1, 2),
			new ColorTransform(1, 1, 1, 2, 0, 0, 0, -64),
			new ColorTransform(2, 2, 2, 1, -100, -100, -100, 0)
		];
		// each fill in its new color
		var fills = [
			[0x80FF0000, 0xC055AA00, 0x8000FF00],
			[0x80FF0000, 0xC055AA00, 0x8000FF00],
			[0xC0FF0000, 0xF033CC00, 0xC000FF00],
			[0xFFFF0000, 0xFF00FF00, 0xFF00FF00],
			[0xC0FF0000, 0xF033CC00, 0xC000FF00],
			[0x80FF0000, 0xC055AA00, 0x8000FF00]
		];
		// the picture of both in its new colors
		var picture = [
			[0x80FF0000, 0xC055AA00, 0x8000FF00],
			[0x80FF0000, 0xA055AA00, 0x8000FF00],
			[0xC0FF0000, 0xFF55AA00, 0xC000FF00],
			[0x80FF0000, 0xC055AA00, 0x8000FF00],
			[0xC0FF0000, 0xFF55AA00, 0xC000FF00],
			[0x80FF0000, 0xC046F000, 0x8000FF00]
		];

		for (kind in [
			"plain", "cached", "cached parent", "filtered", "filtered in cached", "plain in filtered", "cached in filtered"
		])
		{
			root = new Sprite();
			parent = new Sprite();
			child = new Sprite();
			root.addChild(parent);
			parent.addChild(child);
			child.graphics.beginFill(0xFF0000, 0.5);
			child.graphics.drawRect(0, 0, 40, 40);
			child.graphics.endFill();
			child.graphics.beginFill(0x00FF00, 0.5);
			child.graphics.drawRect(20, 0, 40, 40);

			// a filter that changes nothing
			var filters:Array<BitmapFilter> = [new ColorMatrixFilter()];
			if (kind == "cached" || kind == "cached in filtered") child.cacheAsBitmap = true;
			if (kind == "filtered" || kind == "filtered in cached") child.filters = filters;
			if (kind == "cached parent" || kind == "filtered in cached") parent.cacheAsBitmap = true;
			if (kind == "plain in filtered" || kind == "cached in filtered") parent.filters = filters;
			var colored = kind == "plain" || kind == "cached" || kind == "filtered" ? child : parent;

			for (i in 0...transforms.length)
			{
				colored.transform.colorTransform = transforms[i];
				checkFills(kind + ", transform " + i, kind.indexOf("filtered") == -1 ? fills[i] : picture[i]);
			}
		}
	}

	private function checkFills(name:String, expected:Array<Int>):Void
	{
		var places = [10, 30, 50];
		var bitmapData = new BitmapData(60, 40, true, 0);
		bitmapData.draw(root);
		var actual = [for (x in places) bitmapData.getPixel32(x, 20)];
		var isSame = true;

		for (i in 0...3)
		{
			if (Math.abs((actual[i] >>> 24) - (expected[i] >>> 24)) > 3 || !isNear(actual[i], expected[i])) isSame = false;
		}

		Assert.isTrue(isSame, name + " with draw(): " + [for (color in actual) StringTools.hex(color, 8)].join(" ") + " for "
			+ [for (color in expected) StringTools.hex(color, 8)].join(" "));

		#if (!flash && lime)
		var stage = Lib.current.stage;
		if (stage == null || stage.context3D == null || stage.window == null) return;

		var white = new Shape();
		white.graphics.beginFill(0xFFFFFF);
		white.graphics.drawRect(0, 0, 60, 40);
		stage.addChild(white);
		stage.addChild(root);
		var image = DisplayObject3DRenderTest.renderNext(stage);
		stage.removeChild(root);
		stage.removeChild(white);

		compare(name + " on the stage", [
			for (color in expected)
			{
				var alpha = (color >>> 24) / 0xFF;
				colored(color, [new ColorTransform(alpha, alpha, alpha, 1, 0xFF * (1 - alpha), 0xFF * (1 - alpha), 0xFF * (1 - alpha), 0)]);
			}
		], function(x, y) return image.getPixel32(places[Std.int(x / 20)], y, ARGB32) & 0xFFFFFF);
		#end
	}
}

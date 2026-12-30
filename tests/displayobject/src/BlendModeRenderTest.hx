package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.Lib;
#if !flash
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
#end
import utest.Assert;
import utest.Test;

// What blend modes draw, by the formulas that AIR 32 follows: draw() of these objects gives the same values there, and so
// does its window. Each is checked with draw(), and on the stage where there is a window that can be read.
class BlendModeRenderTest extends Test
{
	private static inline var BLUE:Int = 0x336699;
	private static inline var GREEN:Int = 0x20C040;
	private static inline var NOTHING:Int = -1;
	private static inline var ORANGE:Int = 0xE0A040;
	private static inline var PINK:Int = 0xFF60E0;

	private static var MODES:Array<BlendMode> = [
		BlendMode.NORMAL, BlendMode.LAYER, BlendMode.MULTIPLY, BlendMode.SCREEN, BlendMode.LIGHTEN, BlendMode.DARKEN, BlendMode.DIFFERENCE,
		BlendMode.ADD, BlendMode.SUBTRACT, BlendMode.INVERT, BlendMode.OVERLAY, BlendMode.HARDLIGHT, BlendMode.ALPHA, BlendMode.ERASE
	];

	private var root:Sprite;

	public function setup():Void
	{
		root = new Sprite();
	}

	// A color with an alpha, not multiplied by it, drawn on another one. All of them go from 0 to 1.
	private static function blend(mode:BlendMode, front:Array<Float>, back:Array<Float>):Array<Float>
	{
		var frontAlpha = front[3], backAlpha = back[3];
		var alpha = frontAlpha + backAlpha * (1 - frontAlpha);

		// These leave the colors alone
		if (mode == BlendMode.ERASE) return [back[0], back[1], back[2], backAlpha * (1 - frontAlpha)];
		if (mode == BlendMode.ALPHA) return [back[0], back[1], back[2], backAlpha * frontAlpha];

		if (mode == BlendMode.ADD || mode == BlendMode.SUBTRACT) alpha = Math.min(1, frontAlpha + backAlpha);
		var result = [for (i in 0...3) blendChannel(mode, front[i], back[i], frontAlpha, backAlpha)];
		if (alpha > 0) for (i in 0...3) result[i] /= alpha;
		result.push(alpha);
		return result;
	}

	private static function blendChannel(mode:BlendMode, front:Float, back:Float, frontAlpha:Float, backAlpha:Float):Float
	{
		if (mode == BlendMode.ADD) return Math.min(1, front * frontAlpha + back * backAlpha);
		if (mode == BlendMode.SUBTRACT) return Math.max(0, back * backAlpha - front * frontAlpha);
		if (mode == BlendMode.INVERT) front = 1;

		var both = if (mode == BlendMode.MULTIPLY) front * back; else if (mode == BlendMode.SCREEN) front + back - front * back; else
			if (mode == BlendMode.LIGHTEN) Math.max(front, back); else if (mode == BlendMode.DARKEN) Math.min(front, back); else
			if (mode == BlendMode.DIFFERENCE) Math.abs(front - back); else if (mode == BlendMode.INVERT) 1 - back; else
			if (mode == BlendMode.HARDLIGHT) hardLight(front, back); else if (mode == BlendMode.OVERLAY) hardLight(back, front); else front;

		return front * frontAlpha * (1 - backAlpha) + both * frontAlpha * backAlpha + back * backAlpha * (1 - frontAlpha);
	}

	private static function hardLight(front:Float, back:Float):Float
	{
		return front <= 0.5 ? 2 * front * back : 1 - 2 * (1 - front) * (1 - back);
	}

	private static function toColor(color:Int, alpha:Float = 1):Array<Float>
	{
		return [((color >> 16) & 0xFF) / 0xFF, ((color >> 8) & 0xFF) / 0xFF, (color & 0xFF) / 0xFF, alpha];
	}

	private static function toString(color:Array<Float>):String
	{
		return [for (i in [3, 0, 1, 2]) StringTools.hex(Math.round(color[i] * 0xFF), 2)].join("");
	}

	private static function addRect(container:Sprite, color:Int, alpha:Float, x:Float, width:Float):Shape
	{
		var shape = new Shape();
		shape.graphics.beginFill(color, alpha);
		shape.graphics.drawRect(x, 0, width, 20);
		container.addChild(shape);
		return shape;
	}

	// The colors at these places, 10 pixels apart from x = 5, over an opaque background or over nothing
	private function check(name:String, expected:Array<Array<Float>>, background:Int = BLUE, hasStage:Bool = true, distance:Int = 3):Void
	{
		var bitmapData = new BitmapData(expected.length * 10, 20, true, background == NOTHING ? 0 : 0xFF000000 | background);
		bitmapData.draw(root);
		compare(name + " with draw()", expected, function(x) return bitmapData.getPixel32(x, 10), distance);

		#if (!flash && lime)
		if (Lib.current.stage != null && Lib.current.stage.context3D != null && Lib.current.stage.window != null)
		{
			// Without its image it is drawn on in hardware
			bitmapData = new BitmapData(expected.length * 10, 20, true, background == NOTHING ? 0 : 0xFF000000 | background);
			bitmapData.disposeImage();
			bitmapData.draw(root);
			bitmapData.restoreImage();
			compare(name + " with draw() in hardware", expected, function(x) return bitmapData.getPixel32(x, 10), distance);
		}
		#end

		if (hasStage && background != NOTHING) checkOnStage(name, expected, background, distance);
	}

	private function checkOnStage(name:String, expected:Array<Array<Float>>, background:Int = BLUE, distance:Int = 3):Void
	{
		#if (!flash && lime)
		var stage = Lib.current.stage;
		if (stage == null || stage.window == null) return;
		#if !(js && html5)
		if (stage.context3D == null) return;
		#end

		var shape = new Shape();
		shape.graphics.beginFill(background);
		shape.graphics.drawRect(0, 0, expected.length * 10, 20);
		stage.addChild(shape);
		stage.addChild(root);

		for (frame in ["first", "second"])
		{
			var image = DisplayObject3DRenderTest.render(stage);
			compare(name + " on the stage, " + frame + " frame", expected, function(x) return image.getPixel32(x, 10, ARGB32) | 0xFF000000, distance);
		}

		stage.removeChild(root);
		stage.removeChild(shape);
		#end
	}

	private function compare(name:String, expected:Array<Array<Float>>, pixel:Int->Int, distance:Int):Void
	{
		var actual = [for (i in 0...expected.length) pixel(i * 10 + 5)];
		var isSame = true;

		for (i in 0...expected.length)
		{
			var alpha = Math.round(expected[i][3] * 0xFF);
			if (Math.abs((actual[i] >>> 24) - alpha) > 2) isSame = false;
			// a color with little alpha is rounded far
			var colorDistance = distance - 1 + (alpha > 0 ? 0xFF / alpha : 0xFF);

			for (j in 0...3)
			{
				var channel = (actual[i] >> (16 - j * 8)) & 0xFF;
				if (Math.abs(channel - expected[i][j] * 0xFF) > colorDistance) isSame = false;
			}
		}

		Assert.isTrue(isSame, name + ": " + [for (color in actual) StringTools.hex(color, 8)].join(" ") + " for "
			+ [for (color in expected) toString(color)].join(" "));
	}

	private static function isForLayers(mode:BlendMode):Bool
	{
		return mode == BlendMode.ALPHA || mode == BlendMode.ERASE;
	}

	public function test_modes()
	{
		// The alpha of a fill, of an object and of its parent, over a color and over nothing
		for (mode in MODES)
		{
			for (alpha in [1, 0.6])
			{
				for (kind in ["fill", "object", "parent", "bitmap", "cached", "filtered", "rotated"])
				{
					setup();
					var parent = new Sprite();
					root.addChild(parent);
					addRect(parent, ORANGE, 1, 0, 10);
					var shape = kind == "bitmap" ? null : addRect(parent, PINK, kind == "fill" ? alpha : 1, 0, 20);
					var object:DisplayObject = shape;

					if (kind == "bitmap")
					{
						object = new Bitmap(new BitmapData(20, 20, true, (Math.round(alpha * 0xFF) << 24) | PINK));
						parent.addChild(object);
					}
					else if (kind == "rotated")
					{
						object.rotation = 180;
						object.x = object.y = 20;
					}

					object.blendMode = mode;
					if (kind == "cached") object.cacheAsBitmap = true;
					if (kind == "filtered") object.filters = [new ColorMatrixFilter()];
					if (kind != "fill" && kind != "bitmap") object.alpha = alpha;
					if (kind == "parent") object.alpha = parent.alpha = Math.sqrt(alpha);

					var front = toColor(PINK, alpha);
					var name = mode + " of a " + kind + " with an alpha of " + alpha;
					var orange = toColor(ORANGE, kind == "parent" ? Math.sqrt(alpha) : 1);
					var back = [blend(BlendMode.NORMAL, orange, toColor(BLUE)), toColor(BLUE)];
					check(name, [blend(mode, front, back[0]), blend(mode, front, back[1]), toColor(BLUE)], BLUE, !isForLayers(mode));

					check(name + " over nothing", [blend(mode, front, orange), blend(mode, front, [0, 0, 0, 0]), [0, 0, 0, 0]], NOTHING);
				}
			}
		}
	}

	public function test_parents()
	{
		// An object blends with what its parent has drawn, and not with what is behind the parent, if the parent is drawn
		// through a bitmap
		for (mode in MODES)
		{
			for (kind in ["cached", "filtered", "layer", "add"])
			{
				for (parentAlpha in [1, 0.5])
				{
					setup();
					var parent = new Sprite();
					parent.graphics.beginFill(ORANGE);
					parent.graphics.drawRect(0, 0, 20, 20);
					root.addChild(parent);
					addRect(parent, PINK, 0.6, 10, 20).blendMode = mode;
					// Below other objects of no effect
					addRect(parent, GREEN, 0, 0, 40);

					if (kind == "cached") parent.cacheAsBitmap = true;
					if (kind == "filtered") parent.filters = [new ColorMatrixFilter()];
					if (kind == "layer") parent.blendMode = BlendMode.LAYER;
					if (kind == "add") parent.blendMode = BlendMode.ADD;
					// These two blend in the bitmap, whose alpha is not in what they blend with
					if (kind == "cached" && parentAlpha != 1) continue;
					parent.alpha = parentAlpha;

					var front = toColor(PINK, 0.6), nothing = [0., 0, 0, 0];
					var alone = blend(mode, front, nothing);
					// Where a layer is empty, these two are drawn as they are
					if ((kind == "layer" || kind == "add") && (mode == BlendMode.INVERT || mode == BlendMode.SUBTRACT)) alone = front;
					// AIR does the same with these in draw(), but not in a window
					if ((kind == "layer" || kind == "add") && isForLayers(mode)) alone = #if flash front #else nothing #end;

					check(mode + " in a " + kind + " parent with an alpha of " + parentAlpha, [
						for (color in [toColor(ORANGE), blend(mode, front, toColor(ORANGE)), alone, nothing])
							blend(kind == "add" ? BlendMode.ADD : BlendMode.NORMAL, [color[0], color[1], color[2], color[3] * parentAlpha], toColor(BLUE))
					]);
				}
			}
		}
	}

	public function test_containers()
	{
		// A container is blended as a whole: its children cover each other first, and its alpha and color transform change
		// what they give together
		for (mode in MODES)
		{
			for (alpha in [1, 0.5])
			{
				for (transform in [null, new ColorTransform(0.5, 0.5, 0.5, 0.5, 60, 60, 60, 32), new ColorTransform(0, 0, 0, 1, 40, 80, 120, 0)])
				{
					for (kind in ["shapes", "bitmap", "deep"])
					{
						setup();
						var parent = new Sprite(), container = parent;
						root.addChild(parent);
						addRect(parent, GREEN, alpha, 0, 20);

						if (kind == "deep")
						{
							container = new Sprite();
							parent.addChild(container);
						}

						if (kind == "bitmap")
						{
							var bitmap = new Bitmap(new BitmapData(20, 20, true, (Math.round(alpha * 0xFF) << 24) | PINK));
							bitmap.x = 10;
							container.addChild(bitmap);
						}
						else
						{
							addRect(container, PINK, alpha, 10, 20);
						}

						parent.blendMode = mode;
						if (transform != null) parent.transform.colorTransform = transform;

						var green = toColor(GREEN, alpha), pink = toColor(PINK, alpha);
						var colors = [green, blend(BlendMode.NORMAL, pink, green), pink];
						if (transform != null)
						{
							// a container that only has a blend mode of normal is not one picture
							if (mode == BlendMode.NORMAL) continue;
							for (color in colors) applyTransform(color, transform);
						}

						check(mode + " of a container of " + kind + " with an alpha of " + alpha + (transform != null ? " and " + transform : ""),
							[for (color in colors) blend(mode, color, toColor(BLUE))].concat([toColor(BLUE)]), BLUE, !isForLayers(mode));
					}
				}
			}
		}
	}

	private static function applyTransform(color:Array<Float>, transform:ColorTransform):Void
	{
		function limit(value:Float):Float return value < 0 ? 0 : value > 1 ? 1 : value;
		color[0] = limit(color[0] * transform.redMultiplier + transform.redOffset / 0xFF);
		color[1] = limit(color[1] * transform.greenMultiplier + transform.greenOffset / 0xFF);
		color[2] = limit(color[2] * transform.blueMultiplier + transform.blueOffset / 0xFF);
		color[3] = limit(color[3] * transform.alphaMultiplier + transform.alphaOffset / 0xFF);
	}

	public function test_fills()
	{
		// The alpha of an object without children changes each of its fills, which are blended as a whole then
		for (mode in MODES)
		{
			if (mode == BlendMode.NORMAL) continue;
			setup();
			var sprite = new Sprite();
			sprite.graphics.beginFill(GREEN);
			sprite.graphics.drawRect(0, 0, 20, 20);
			sprite.graphics.endFill();
			sprite.graphics.beginFill(PINK);
			sprite.graphics.drawRect(10, 0, 20, 20);
			sprite.alpha = 0.5;
			sprite.blendMode = mode;
			root.addChild(sprite);

			var green = toColor(GREEN, 0.5), pink = toColor(PINK, 0.5);
			check(mode + " of two fills", [
				for (color in [green, blend(BlendMode.NORMAL, pink, green), pink]) blend(mode, color, toColor(BLUE))
			].concat([toColor(BLUE)]), BLUE, !isForLayers(mode));

			// and that of its parent changes the picture
			setup();
			var parent = new Sprite();
			root.addChild(parent);
			parent.addChild(sprite);
			sprite.alpha = 1;
			sprite.blendMode = BlendMode.NORMAL;
			parent.alpha = 0.5;
			parent.blendMode = mode;
			check(mode + " of a parent of two fills", [for (color in [green, pink, pink]) blend(mode, color, toColor(BLUE))].concat([toColor(BLUE)]),
				BLUE, !isForLayers(mode));
		}
	}

	public function test_nested()
	{
		// A container with a blend mode in another one, and a child with one in it
		for (mode in [BlendMode.LAYER, BlendMode.MULTIPLY, BlendMode.HARDLIGHT, BlendMode.ADD])
		{
			for (childMode in MODES)
			{
				setup();
				var outer = new Sprite(), inner = new Sprite();
				root.addChild(outer);
				addRect(outer, ORANGE, 1, 0, 40);
				outer.addChild(inner);
				addRect(inner, GREEN, 0.8, 10, 20);
				addRect(inner, PINK, 0.6, 20, 10).blendMode = childMode;
				outer.blendMode = mode;
				inner.blendMode = mode;

				var green = toColor(GREEN, 0.8);
				var blended = blend(childMode, toColor(PINK, 0.6), green);
				check(childMode + " in two containers with " + mode, [
					toColor(ORANGE),
					blend(mode, green, toColor(ORANGE)),
					blend(mode, blended, toColor(ORANGE)),
					toColor(ORANGE)
				].map(function(color) return blend(mode, color, toColor(BLUE))), BLUE, true, 6);
			}
		}
	}

	public function test_alphaCovers()
	{
		// A blend mode of alpha changes what an object covers, also where it is transparent: all of a bitmap, but of a shape
		// its fills only
		var orange = toColor(ORANGE), blue = toColor(BLUE);
		var half = blend(BlendMode.NORMAL, toColor(ORANGE, 0.5), blue);

		for (kind in ["bitmap", "shape", "cached", "sprite"])
		{
			setup();
			var layer = new Sprite();
			layer.blendMode = BlendMode.LAYER;
			layer.graphics.beginFill(ORANGE);
			layer.graphics.drawRect(0, 0, 50, 20);
			root.addChild(layer);

			var expected = [orange, half, orange, half, orange];

			if (kind == "bitmap")
			{
				var bitmapData = new BitmapData(30, 20, true, 0);
				bitmapData.fillRect(new Rectangle(0, 0, 10, 20), 0x80FF0000);
				bitmapData.fillRect(new Rectangle(20, 0, 10, 20), 0x80FF0000);
				var bitmap = new Bitmap(bitmapData);
				bitmap.x = 10;
				bitmap.blendMode = BlendMode.ALPHA;
				layer.addChild(bitmap);
				expected[2] = blue;
			}
			else if (kind == "sprite")
			{
				var sprite = new Sprite();
				addRect(sprite, PINK, 0.5, 10, 10);
				addRect(sprite, PINK, 0.5, 30, 10);
				sprite.blendMode = BlendMode.ALPHA;
				layer.addChild(sprite);
			}
			else
			{
				var shape = new Shape();
				shape.graphics.beginFill(PINK, 0.5);
				shape.graphics.drawRect(10, 0, 10, 20);
				shape.graphics.drawRect(30, 0, 10, 20);
				shape.blendMode = BlendMode.ALPHA;
				if (kind == "cached")
				{
					shape.cacheAsBitmap = true;
					expected[2] = blue;
				}
				layer.addChild(shape);
			}

			check("alpha of a " + kind, expected);
		}
	}

	public function test_masks()
	{
		for (mode in MODES)
		{
			if (mode == BlendMode.NORMAL) continue;

			for (kind in ["object", "container", "scrollRect"])
			{
				setup();
				var parent = new Sprite();
				parent.graphics.beginFill(ORANGE);
				parent.graphics.drawRect(0, 0, 40, 20);
				root.addChild(parent);
				var container = new Sprite();
				addRect(container, GREEN, 1, 0, 40);
				if (kind != "object") addRect(container, PINK, 1, 0, 40);
				container.alpha = 0.6;
				container.blendMode = mode;
				parent.addChild(container);

				if (kind == "scrollRect")
				{
					container.scrollRect = new Rectangle(0, 0, 20, 20);
					container.x = 10;
				}
				else
				{
					var mask = addRect(parent, 0, 1, 10, 20);
					container.mask = mask;
				}

				var orange = toColor(ORANGE), color = blend(mode, toColor(kind == "object" ? GREEN : PINK, 0.6), orange);
				check(mode + " of a masked " + kind, [orange, color, color, orange], BLUE, !isForLayers(mode));
			}
		}
	}

	public function test_drawArgument()
	{
		var blue = toColor(BLUE);

		for (mode in MODES)
		{
			var pink = toColor(PINK, 0.6), green = toColor(GREEN, 0.6);
			var both = blend(BlendMode.NORMAL, pink, green);
			var name = "draw() with " + mode + " of ";

			// It takes the place of the object's own blend mode, which draw() leaves out
			var shape = addRect(new Sprite(), PINK, 0.6, 10, 10);
			shape.blendMode = BlendMode.SCREEN;
			var bitmapData = new BitmapData(30, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(shape, null, null, mode);
			compare(name + "a shape", [blue, blend(mode, pink, blue), blue], function(x) return bitmapData.getPixel32(x, 10), 3);
			Assert.equals(BlendMode.SCREEN, shape.blendMode);

			// An object with children is blended as a whole
			var container = new Sprite();
			addRect(container, GREEN, 0.6, 0, 20);
			addRect(container, PINK, 0.6, 10, 20);
			bitmapData = new BitmapData(40, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(container, null, null, mode);
			compare(name + "a container", [blend(mode, green, blue), blend(mode, both, blue), blend(mode, pink, blue), blue],
				function(x) return bitmapData.getPixel32(x, 10), 3);

			// The color transform changes each fill of it
			bitmapData = new BitmapData(40, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(container, null, new ColorTransform(1, 1, 1, 0.5), mode);
			var fadedGreen = toColor(GREEN, 0.3), fadedPink = toColor(PINK, 0.3);
			var expected = [fadedGreen, blend(BlendMode.NORMAL, fadedPink, fadedGreen), fadedPink].map(function(color) return blend(mode, color, blue));
			expected.push(blue);
			compare(name + "a faded container", expected, function(x) return bitmapData.getPixel32(x, 10), 3);

			// but that of an object in it with a blend mode
			container.blendMode = mode;
			var parent = new Sprite();
			parent.addChild(container);
			bitmapData = new BitmapData(40, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(parent, null, new ColorTransform(1, 1, 1, 0.5));
			expected = [for (color in [green, both, pink]) blend(mode, [color[0], color[1], color[2], color[3] * 0.5], blue)];
			expected.push(blue);
			if (mode != BlendMode.NORMAL) compare(name + "a parent of a container", expected, function(x) return bitmapData.getPixel32(x, 10), 3);

			// ALPHA and ERASE do nothing with a BitmapData, but they do with a Bitmap of it
			var source = new BitmapData(10, 20, true, 0x99000000 | PINK);
			bitmapData = new BitmapData(30, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(new Bitmap(source), new Matrix(1, 0, 0, 1, 10, 0), null, mode);
			compare(name + "a bitmap", [blue, blend(mode, pink, blue), blue], function(x) return bitmapData.getPixel32(x, 10), 3);

			bitmapData = new BitmapData(30, 20, true, 0xFF000000 | BLUE);
			bitmapData.draw(source, new Matrix(1, 0, 0, 1, 10, 0), null, mode);
			compare(name + "a BitmapData", [blue, isForLayers(mode) ? blue : blend(mode, pink, blue), blue],
				function(x) return bitmapData.getPixel32(x, 10), 3);
		}
	}

	public function test_otherObjects()
	{
		var blue = toColor(BLUE);

		for (mode in MODES)
		{
			var expected = [blue, blend(mode, toColor(PINK, 0.6), blue), blue];

			setup();
			var state = addRect(new Sprite(), PINK, 0.6, 10, 10);
			var button = new SimpleButton(state, state, state, state);
			button.blendMode = mode;
			root.addChild(button);
			check(mode + " of a button", expected, BLUE, !isForLayers(mode));

			#if !flash
			// What a tile covers is where it has an alpha, so that this changes nothing
			if (mode == BlendMode.ALPHA) continue;

			setup();
			var tileset = new Tileset(new BitmapData(10, 20, true, 0x99000000 | PINK), [new Rectangle(0, 0, 10, 20)]);
			var tilemap = new Tilemap(10, 20, tileset);
			tilemap.addTile(new Tile(0));
			tilemap.x = 10;
			tilemap.blendMode = mode;
			root.addChild(tilemap);
			check(mode + " of a tilemap", expected, BLUE, !isForLayers(mode));

			// Tiles are drawn many at once, and can't have all blend modes
			if (mode != BlendMode.ERASE && mode != BlendMode.ADD && mode != BlendMode.SCREEN) continue;

			tilemap.blendMode = BlendMode.NORMAL;
			tilemap.getTileAt(0).blendMode = mode;
			check(mode + " of a tile", expected, BLUE, false);
			// A window has no alpha to erase
			checkOnStage(mode + " of a tile", mode == BlendMode.ERASE ? [blue, blue, blue] : expected);
			#end
		}
	}

	public function test_changes()
	{
		// The blend mode of an object that is shown changes, and so do its children
		setup();
		var parent = new Sprite();
		root.addChild(parent);
		addRect(parent, ORANGE, 1, 0, 40);
		var container = new Sprite();
		parent.addChild(container);
		var green = addRect(container, GREEN, 0.8, 10, 20);
		var first = toColor(GREEN, 0.8), second = blend(BlendMode.NORMAL, toColor(PINK, 0.6), first), orange = toColor(ORANGE);

		for (mode in MODES)
		{
			if (isForLayers(mode)) continue;
			container.blendMode = mode;
			var color = blend(mode, first, orange);
			check(mode + " of one child", [orange, color, color, orange]);
			var pink = addRect(container, PINK, 0.6, 20, 10);
			check(mode + " of two children", [orange, color, blend(mode, second, orange), orange]);
			container.cacheAsBitmap = true;
			check(mode + " of two children, cached", [orange, color, blend(mode, second, orange), orange]);
			container.cacheAsBitmap = false;
			container.removeChild(pink);
			check(mode + " of one child again", [orange, color, color, orange]);
			green.blendMode = mode;
			container.blendMode = BlendMode.NORMAL;
			check(mode + " of a child", [orange, color, color, orange]);
			green.blendMode = BlendMode.NORMAL;
		}
	}
}

package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
#if !flash
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
#end
import openfl.filters.BlurFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.DropShadowFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// A mask masks by its alpha when it and what it masks are both drawn through a bitmap. The expected values are what
// AIR 32 draws. Each is checked with draw(), and on the stage where there is a window that can be read.
class AlphaMaskTest extends Test
{
	private static var SOFT:Array<Int> = [0, 0x3E, 0x7E, 0xBE, 0xFF, 0];
	private static var HALF:Array<Int> = [0, 0x1F, 0x3F, 0x5E, 0x7F, 0];
	private static var HARD:Array<Int> = [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0];

	private var background:Shape;
	private var container:Sprite;
	private var mask:Sprite;
	private var object:Sprite;
	private var root:Sprite;

	public function setup():Void
	{
		root = new Sprite();
		container = new Sprite();
		object = new Sprite();
		mask = new Sprite();
		root.addChild(container);
		container.addChild(object);
		container.addChild(mask);

		object.graphics.beginFill(0xFF0000);
		object.graphics.drawRect(0, 0, 60, 20);

		// steps of 8 pixels, from nothing to opaque
		for (i in 0...5)
		{
			mask.graphics.beginFill(0x00FF00, i / 4);
			mask.graphics.drawRect(i * 8, 0, 8, 20);
		}

		object.mask = mask;
	}

	private function cache():Void
	{
		object.cacheAsBitmap = true;
		mask.cacheAsBitmap = true;
	}

	// Checks how much of the red object is drawn at each of these places, over nothing and over white
	private function check(name:String, expected:Array<Int>, places:Array<Int> = null, color:Int = 0xFF0000, distance:Int = 2):Void
	{
		if (places == null) places = [4, 12, 20, 28, 36, 44];

		var bitmapData = new BitmapData(100, 60, true, 0);
		bitmapData.draw(root);
		var actual = [];
		var isSame = true;

		for (i in 0...places.length)
		{
			var pixel = bitmapData.getPixel32(places[i], 10);
			var alpha = pixel >>> 24;
			actual.push(StringTools.hex(pixel));
			if (Math.abs(alpha - expected[i]) > distance) isSame = false;
			// a color with little alpha is rounded far
			if (alpha > 0x10 && !isNear(pixel, color, 8)) isSame = false;
		}

		Assert.isTrue(isSame, name + ": " + actual.join(" ") + " for " + [for (alpha in expected) StringTools.hex(alpha)].join(" "));

		#if (!flash && lime)
		var stage = Lib.current.stage;
		if (stage == null || stage.context3D == null || stage.window == null) return;

		showOnStage();
		// also in the second frame, where nothing has changed
		checkFrame(name + ", first frame", expected, places, color, distance, true);
		checkFrame(name + ", second frame", expected, places, color, distance, true);
		hideFromStage();
		#end
	}

	#if (!flash && lime)
	private function showOnStage():Bool
	{
		var stage = Lib.current.stage;
		if (stage == null || stage.context3D == null || stage.window == null)
		{
			Assert.pass("No window");
			return false;
		}

		background = new Shape();
		background.graphics.beginFill(0xFFFFFF);
		background.graphics.drawRect(0, 0, 100, 60);
		stage.addChild(background);
		stage.addChild(root);
		return true;
	}

	private function hideFromStage():Void
	{
		var stage = Lib.current.stage;
		stage.removeChild(root);
		stage.removeChild(background);
	}

	// What the stage shows in its next frame. Unless `isForced`, it has to notice by itself that something has changed.
	private function checkFrame(name:String, expected:Array<Int>, places:Array<Int> = null, color:Int = 0xFF0000, distance:Int = 2,
			isForced:Bool = false):Void
	{
		if (places == null) places = [4, 12, 20, 28, 36, 44];

		var stage = Lib.current.stage;
		var image = isForced ? DisplayObject3DRenderTest.render(stage) : DisplayObject3DRenderTest.renderNext(stage);
		var actual = [];
		var isSame = true;

		for (i in 0...places.length)
		{
			var pixel = image.getPixel32(places[i], 10, ARGB32);
			var left = 0xFF - expected[i];
			var mixed = 0;
			for (shift in [16, 8, 0])
			{
				mixed |= Math.round((((color >> shift) & 0xFF) * expected[i] + 0xFF * left) / 0xFF) << shift;
			}
			actual.push(StringTools.hex(pixel & 0xFFFFFF, 6));
			if (!isNear(pixel, mixed, distance + 1)) isSame = false;
		}

		Assert.isTrue(isSame, name + ": " + actual.join(" ") + " for " + [for (alpha in expected) StringTools.hex(alpha)].join(" "));
	}

	public function test_maskBelowTheObject()
	{
		// The mask comes first in the display list, and nothing but the stage draws it
		for (kind in ["sprite", "bitmap"])
		{
			setup();
			cache();
			var steps:DisplayObject = mask;

			if (kind == "bitmap")
			{
				var bitmapData = new BitmapData(40, 20, true, 0);
				for (i in 0...5) bitmapData.fillRect(new Rectangle(i * 8, 0, 8, 20), (Std.int(i * 0xFF / 4) << 24) | 0x00FF00);
				steps = new Bitmap(bitmapData);
				steps.cacheAsBitmap = true;
				container.addChild(steps);
				object.mask = steps;
				container.removeChild(mask);
			}

			container.setChildIndex(steps, 0);
			if (!showOnStage()) return;
			checkFrame(kind, SOFT);
			steps.scaleX = 0.5;
			checkFrame(kind + " scaled", [0, 0x3E, 0x7E, 0xBE, 0xFF, 0], [2, 6, 10, 14, 18, 28]);
			steps.scaleX = 1;
			checkFrame(kind + " scaled back", SOFT);
			steps.x = 8;
			checkFrame(kind + " moved", [0, 0, 0x3E, 0x7E, 0xBE, 0xFF]);
			steps.alpha = 0.5;
			checkFrame(kind + " half as strong", [0, 0, 0x1F, 0x3F, 0x5E, 0x7F]);
			hideFromStage();
		}
	}

	public function test_kindsOfObjects()
	{
		// The same for whatever is masked, or masks, also where only the stage draws it
		var solid = new BitmapData(60, 20, false, 0xFF0000);
		var textField = new TextField();
		textField.width = 60;
		textField.height = 20;
		textField.background = true;
		textField.backgroundColor = 0xFF0000;
		var tilemap = new Tilemap(60, 20, new Tileset(solid, [solid.rect]));
		tilemap.addTile(new Tile(0));
		var state = new Shape();
		state.graphics.beginFill(0xFF0000);
		state.graphics.drawRect(0, 0, 60, 20);
		var objects:Array<DisplayObject> = [new Bitmap(solid), textField, tilemap, new SimpleButton(state, state, state, state)];

		for (item in objects)
		{
			setup();
			container.removeChild(object);
			container.addChild(item);
			item.mask = mask;
			if (!showOnStage()) return;
			var name = Type.getClassName(Type.getClass(item));
			checkFrame(name, HARD);
			item.cacheAsBitmap = true;
			mask.cacheAsBitmap = true;
			checkFrame(name + " cached", SOFT);
			mask.x = 8;
			checkFrame(name + " with a moved mask", [0, 0, 0x3E, 0x7E, 0xBE, 0xFF]);
			hideFromStage();
		}
	}

	public function test_maskAlphaWithFilters()
	{
		cache();
		// a filter that changes nothing
		object.filters = [new ColorMatrixFilter()];
		if (!showOnStage()) return;
		checkFrame("filter", SOFT);
		mask.alpha = 0.5;
		checkFrame("half as strong", HALF);
		mask.alpha = 0;
		checkFrame("clear", [0, 0, 0, 0, 0, 0]);
		mask.alpha = 1;
		checkFrame("opaque", SOFT);
		hideFromStage();
	}

	@:access(openfl.display.Stage)
	public function test_stageRests()
	{
		cache();
		if (!showOnStage()) return;
		checkFrame("first", SOFT);
		checkFrame("second", SOFT);
		var stage = Lib.current.stage;
		stage.__enterFrame(16);
		Assert.isFalse(stage.__renderDirty);
		hideFromStage();
	}
	#end

	public function test_opaqueBackgroundWithFilters()
	{
		// AIR 32 masks the background first, and filters it with the rest
		var object = new Shape();
		object.graphics.beginFill(0x00FF00);
		object.graphics.drawRect(0, 0, 5, 60);
		object.graphics.drawRect(55, 0, 5, 60);
		object.opaqueBackground = 0x00FF00;
		object.filters = [new BlurFilter(4, 4, 1)];
		var mask = new Shape();
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(20, 20, 20, 20);
		var container = new Sprite();
		container.addChild(object);
		container.addChild(mask);
		object.mask = mask;

		var bitmapData = new BitmapData(80, 80, true, 0);
		bitmapData.draw(container);
		var expected = [0, 0x20, 0x60, 0xA0, 0xE0, 0xFF];
		for (i in 0...expected.length)
		{
			var alpha = bitmapData.getPixel32(17 + i, 30) >>> 24;
			// how even the blur is, is tested elsewhere
			Assert.isTrue(Math.abs(alpha - expected[i]) <= 0x20, "at " + (17 + i) + ": " + alpha + " for " + expected[i]);
		}
	}

	#if !flash
	// AIR 32 shows all of the object when its mask is a button
	public function test_buttonAsMask()
	{
		var shape = new Shape();
		shape.graphics.beginFill(0, 0.5);
		shape.graphics.drawRect(0, 0, 20, 20);
		var button = new SimpleButton(shape, shape, shape, shape);
		container.removeChild(mask);
		container.addChild(button);
		object.mask = button;
		check("hard", [0xFF, 0xFF, 0, 0, 0, 0]);
		object.cacheAsBitmap = true;
		button.cacheAsBitmap = true;
		check("soft", [0x7F, 0x7F, 0, 0, 0, 0]);
	}
	#end

	private static function isNear(a:Int, b:Int, distance:Int):Bool
	{
		for (shift in [16, 8, 0])
		{
			if (Math.abs(((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)) > distance) return false;
		}
		return true;
	}

	public function test_bothCached()
	{
		check("none", HARD);
		object.cacheAsBitmap = true;
		check("object", HARD);
		object.cacheAsBitmap = false;
		mask.cacheAsBitmap = true;
		check("mask", HARD);
		object.cacheAsBitmap = true;
		check("both", SOFT);
		mask.cacheAsBitmap = false;
		check("object again", HARD);
		mask.cacheAsBitmap = true;
		check("both again", SOFT);
		object.mask = null;
		mask.visible = false;
		check("no mask", [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]);
	}

	public function test_filters()
	{
		// an object with filters is a bitmap too
		object.filters = [new ColorMatrixFilter()];
		mask.cacheAsBitmap = true;
		check("object", SOFT);
		mask.cacheAsBitmap = false;
		mask.filters = [new ColorMatrixFilter()];
		check("both", SOFT);
		object.filters = null;
		check("mask", HARD);
		object.cacheAsBitmap = true;
		check("mask and cached object", SOFT);
	}

	public function test_blurredMask()
	{
		object.cacheAsBitmap = true;
		mask.graphics.clear();
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(16, 0, 16, 20);
		mask.filters = [new BlurFilter(8, 0, 1)];
		// the edge of a blur is not quite the same in OpenFL
		check("blur", [0, 0, 0x4E, 0xCE, 0xFF, 0xFF, 0xAE, 0x2E, 0], [8, 10, 14, 18, 20, 24, 30, 34, 38], 0xFF0000, 12);
	}

	public function test_filtersAfterMask()
	{
		// a shadow follows the edge of the mask, and is not cut by it
		var places = [4, 8, 12, 16, 19, 21, 24, 28, 32, 40];
		object.graphics.clear();
		object.graphics.beginFill(0xFF0000);
		object.graphics.drawRect(10, 0, 20, 20);
		object.filters = [new DropShadowFilter(10, 0, 0xFF0000, 1, 0, 0, 1, 1)];
		mask.graphics.clear();
		mask.graphics.beginFill(0, 0.5);
		mask.graphics.drawRect(0, 0, 20, 20);
		check("shadow", [0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0], places);
		mask.cacheAsBitmap = true;
		check("shadow of half", [0, 0, 0x7E, 0x7E, 0x7E, 0x7E, 0x7E, 0x7E, 0, 0], places);
		mask.cacheAsBitmap = false;
		object.alpha = 0.5;
		check("half of a shadow", [0, 0, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0, 0], places);
		object.alpha = 1;

		// it is drawn again when the mask is moved or changes, or something in it does
		mask.x = -5;
		check("moved", [0, 0, 0xFF, 0, 0, 0xFF, 0xFF, 0, 0, 0], places);
		mask.x = 0;
		check("moved back", [0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0], places);
		mask.graphics.clear();
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(0, 0, 15, 20);
		check("smaller", [0, 0, 0xFF, 0, 0, 0xFF, 0xFF, 0, 0, 0], places);
		var child = new Shape();
		child.graphics.beginFill(0);
		child.graphics.drawRect(20, 0, 5, 20);
		mask.addChild(child);
		check("with a child", [0, 0, 0xFF, 0, 0, 0xFF, 0xFF, 0, 0xFF, 0], places);
		child.x = -3;
		check("child moved", [0, 0, 0xFF, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0], places);
		mask.x = 300;
		check("far away", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], places);
		object.mask = null;
		mask.visible = false;
		check("no mask", [0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0], places);
	}

	public function test_filtersOfOthers()
	{
		var places = [4, 8, 12, 16, 19, 21, 24, 28, 32, 40];
		var shadow = new DropShadowFilter(10, 0, 0xFF0000, 1, 0, 0, 1, 1);
		object.graphics.clear();
		object.graphics.beginFill(0xFF0000);
		object.graphics.drawRect(10, 0, 20, 20);
		mask.graphics.clear();
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(0, 0, 20, 20);

		// the filters of what is in the object come before its mask
		var parent = new Sprite();
		container.addChildAt(parent, 0);
		parent.addChild(object);
		object.mask = null;
		object.filters = [shadow];
		parent.mask = mask;
		check("child", [0, 0, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0, 0], places);

		// and those of what the object is in come after it
		object.filters = null;
		parent.mask = null;
		object.mask = mask;
		parent.filters = [shadow];
		check("parent", [0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0], places);
		mask.x = -5;
		check("parent, mask moved", [0, 0, 0xFF, 0, 0, 0xFF, 0xFF, 0, 0, 0], places);

		mask.x = 0;
		parent.filters = null;
		var wide = new Shape();
		wide.graphics.beginFill(0);
		wide.graphics.drawRect(0, 0, 28, 20);
		container.addChild(wide);
		parent.mask = wide;
		object.filters = [shadow];
		check("mask of the parent", [0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0], places);
	}

	public function test_displayList()
	{
		cache();
		container.removeChild(mask);
		check("not in a list", HARD);

		var other = new Sprite();
		other.addChild(mask);
		check("in another list", HARD);

		root.addChild(other);
		check("in the same list", SOFT);

		// the alpha of what the mask is in does not count, and neither does whether it is visible
		other.alpha = 0.5;
		check("alpha of the parent", SOFT);
		other.alpha = 1;
		other.visible = false;
		check("invisible parent", SOFT);
		other.visible = true;
		other.scaleX = 0.5;
		check("scaled parent", [0x3E, 0xBE, 0, 0, 0, 0]);
	}

	public function test_maskInObject()
	{
		object.addChild(mask);
		check("hard", HARD);
		cache();
		check("both", SOFT);
		object.x = 8;
		check("moved", [0, 0, 0x3E, 0x7E, 0xBE, 0xFF]);
		object.x = 0;
		object.alpha = 0.5;
		check("half", HALF);
	}

	public function test_maskAlpha()
	{
		cache();
		mask.alpha = 0.5;
		check("half", HALF);
		mask.alpha = 0;
		check("none", [0, 0, 0, 0, 0, 0]);
		mask.alpha = 1;
		mask.visible = false;
		check("invisible", SOFT);
		mask.visible = true;
		mask.transform.colorTransform = new ColorTransform(1, 1, 1, 1, 0, 0, 0, -128);
		check("less", [0, 0, 0, 0x3E, 0x7E, 0]);
		mask.transform.colorTransform = new ColorTransform();
		mask.blendMode = BlendMode.ADD;
		check("add", SOFT);
		mask.blendMode = BlendMode.MULTIPLY;
		check("multiply", SOFT);
	}

	public function test_objectAlpha()
	{
		cache();
		object.alpha = 0.5;
		check("object", HALF);
		object.alpha = 1;
		container.alpha = 0.5;
		check("parent", HALF);
		container.alpha = 1;
		check("neither", SOFT);
	}

	public function test_maskChildren()
	{
		var parent = new Sprite();
		container.addChild(parent);
		parent.addChild(mask);
		object.mask = parent;
		cache();
		// the mask has to be cached, not what is in it
		check("cached child", HARD);
		parent.cacheAsBitmap = true;
		check("cached mask", SOFT);
		mask.alpha = 0.5;
		check("half of a child", HALF);
		// what is in it is drawn before its alpha is used
		mask.alpha = 1;
		var second = new Shape();
		second.graphics.beginFill(0, 0.5);
		second.graphics.drawRect(0, 0, 20, 20);
		parent.addChild(second);
		check("two children", [0x7F, 0x9F, 0x7E, 0xBE, 0xFF, 0]);
	}

	public function test_moved()
	{
		cache();
		check("first", SOFT);
		mask.x = 8;
		check("moved", [0, 0, 0x3E, 0x7E, 0xBE, 0xFF]);
		mask.scaleX = 0.5;
		check("scaled", [0, 0x3E, 0xBE, 0, 0, 0]);
		mask.graphics.clear();
		mask.graphics.beginFill(0, 0.25);
		mask.graphics.drawRect(0, 0, 40, 20);
		check("drawn again", [0, 0x3E, 0x3E, 0, 0, 0]);
		mask.scaleX = 1;
		mask.x = 40;
		mask.rotation = 90;
		check("turned", [0, 0x3E, 0x3E, 0x3E, 0x3E, 0], [18, 22, 26, 30, 38, 42]);
		mask.x = 300;
		check("far away", [0, 0, 0, 0, 0, 0]);
		mask.x = 40;
		check("back again", [0, 0x3E, 0x3E, 0x3E, 0x3E, 0], [18, 22, 26, 30, 38, 42]);
		mask.graphics.clear();
		check("empty", [0, 0, 0, 0, 0, 0]);
	}

	public function test_scaledObject()
	{
		cache();
		object.scaleX = 2;
		mask.scaleX = 1.5;
		check("scaled", [0, 0x3E, 0x3E, 0x7E, 0xBE, 0xBE]);
		object.scaleX = 1;
		object.rotation = -90;
		object.y = 60;
		mask.scaleX = 1;
		check("turned", [0, 0x3E, 0x7E, 0, 0], [4, 12, 16, 22, 28]);
	}

	public function test_scrollRect()
	{
		cache();
		object.scrollRect = new Rectangle(10, 0, 30, 20);
		check("object", [0, 0x3E, 0x7E, 0xBE, 0, 0]);
		object.scrollRect = null;
		mask.scrollRect = new Rectangle(8, 0, 16, 20);
		check("mask", [0x3E, 0x7E, 0, 0, 0, 0]);
	}

	public function test_cachedParent()
	{
		// the bitmap of the parent is drawn again when a mask outside of it changes
		var parent = new Sprite();
		container.addChildAt(parent, 0);
		parent.addChild(object);
		parent.cacheAsBitmap = true;
		mask.x = 8;
		check("hard, moved", [0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]);
		mask.x = 0;
		check("hard, back", HARD);
		cache();
		check("both", SOFT);
		parent.alpha = 0.5;
		check("half", HALF);
		mask.x = 8;
		check("moved", [0, 0, 0x1F, 0x3F, 0x5E, 0x7F]);
	}

	public function test_text()
	{
		var textField = new TextField();
		textField.width = 60;
		textField.height = 20;
		textField.background = true;
		textField.backgroundColor = 0x0000FF;
		container.addChild(textField);
		container.removeChild(object);
		textField.mask = mask;
		cache();
		check("not cached", HARD, null, 0x0000FF);
		textField.cacheAsBitmap = true;
		check("cached", SOFT, null, 0x0000FF);
	}

	public function test_drawLarger()
	{
		cache();
		var bitmapData = new BitmapData(100, 60, true, 0);
		bitmapData.draw(root, new Matrix(2, 0, 0, 2));
		var expected = [0, 0x3E, 0x3E, 0x7E, 0xBE, 0xFF, 0];
		var places = [8, 20, 24, 40, 56, 72, 90];
		var actual = [for (x in places) bitmapData.getPixel32(x, 20) >>> 24];
		for (i in 0...places.length)
		{
			Assert.isTrue(Math.abs(actual[i] - expected[i]) <= 2, "at " + places[i] + ": " + actual[i] + " for " + expected[i]);
		}

		check("afterward", SOFT);
	}

	public function test_drawSource()
	{
		// draw() of the masked object itself uses its mask, which lies where it is in its own parent
		mask.graphics.clear();
		mask.graphics.beginFill(0, 0.5);
		mask.graphics.drawRect(0, 0, 20, 20);
		Assert.equals("FF FF 0 0 0 0", drawAlone(object));
		object.cacheAsBitmap = true;
		Assert.equals("FF FF 0 0 0 0", drawAlone(object));
		mask.cacheAsBitmap = true;
		check("both", [0x7F, 0x7F, 0, 0, 0, 0]);
		Assert.isTrue(~/^(7E|7F|80) (7E|7F|80) 0 0 0 0$/.match(drawAlone(object)));
		object.x = 20;
		mask.x = 20;
		check("in its parent", [0, 0, 0x7F, 0x7F, 0x7F, 0]);
		Assert.isTrue(~/^0 0 (7E|7F|80) (7E|7F|80) (7E|7F|80) 0$/.match(drawAlone(object)));
		object.addChild(mask);
		mask.x = 0;
		Assert.isTrue(~/^(7E|7F|80) (7E|7F|80) 0 0 0 0$/.match(drawAlone(object)));
		// and nothing is drawn of a mask
		Assert.equals("0 0 0 0 0 0", drawAlone(mask));
		check("mask in the object", [0, 0, 0x7F, 0x7F, 0x7F, 0]);
	}

	private static function drawAlone(object:DisplayObject):String
	{
		var bitmapData = new BitmapData(100, 60, true, 0);
		bitmapData.draw(object);
		return [for (x in [4, 12, 20, 28, 36, 44]) StringTools.hex(bitmapData.getPixel32(x, 10) >>> 24)].join(" ");
	}

	public function test_twoObjects()
	{
		// one after the other, so that nothing of the first is left
		cache();
		check("first", SOFT);
		var second = new Shape();
		second.graphics.beginFill(0xFF0000);
		second.graphics.drawRect(0, 0, 60, 20);
		second.cacheAsBitmap = true;
		container.addChild(second);
		container.removeChild(object);
		second.mask = mask;
		check("second", SOFT);
		container.addChildAt(object, 0);
		check("first without its mask", [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]);
		second.mask = null;
		Assert.isNull(second.mask);
	}
}

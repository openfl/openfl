package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObject;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.errors.Error;
import openfl.filters.BitmapFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.geom.Transform;
import openfl.Lib;
import utest.Assert;
import utest.Test;

@:access(openfl.display.DisplayObject)
class DisplayObjectTest extends Test
{
	#if (!flash && lime && (lime_cairo || (js && html5)))
	@:access(openfl.display.BitmapData)
	@:access(openfl.display.CairoRenderer)
	@:access(openfl.display.CanvasRenderer)
	@:access(lime.graphics.ImageBuffer)
	public function test_pixelRatioOfCachedBitmap()
	{
		// The window can move to a screen that shows each point as more or fewer pixels
		var draw = function(object:DisplayObject, ratio:Float):BitmapData
		{
			var size = Std.int(60 * ratio);
			var bitmapData = new BitmapData(size, size, true, 0);
			#if (js && html5)
			lime._internal.graphics.ImageCanvasUtil.convertToCanvas(bitmapData.image);
			var renderer = new openfl.display.CanvasRenderer(bitmapData.image.buffer.__srcContext);
			#else
			var renderer = new openfl.display.CairoRenderer(new lime.graphics.cairo.Cairo(bitmapData.getSurface()));
			#end
			renderer.__pixelRatio = ratio;
			renderer.__worldTransform = new Matrix(ratio, 0, 0, ratio);
			#if (js && html5)
			bitmapData.__drawCanvas(object, renderer);
			#else
			bitmapData.__drawCairo(object, renderer);
			#end
			return bitmapData;
		}

		for (kind in ["cacheAsBitmap", "filter"])
		{
			for (ratios in [[2.0, 1.0], [1.0, 2.0], [2.0, 2.0]])
			{
				var name = kind + " from " + ratios[0] + " to " + ratios[1];
				var shape = new Shape();
				shape.graphics.beginFill(0xFF0000);
				shape.graphics.drawRect(0, 0, 20, 20);
				if (kind == "filter") shape.filters = [new DropShadowFilter(0, 0, 0, 0, 0, 0)];
				else shape.cacheAsBitmap = true;

				shape.x = 10;
				shape.__update(false, true);
				var first = draw(shape, ratios[0]);
				Assert.equals(20 * ratios[0], first.getColorBoundsRect(0xFFFFFFFF, 0xFFFF0000).width, name);

				// as after the stage has drawn it
				shape.__renderDirty = false;
				shape.x = 30;
				shape.__update(false, true);
				var second = draw(shape, ratios[1]);
				var bounds = second.getColorBoundsRect(0xFFFFFFFF, 0xFFFF0000);
				Assert.equals(30 * ratios[1], bounds.x, name);
				Assert.equals(20 * ratios[1], bounds.width, name);
				Assert.equals(20 * ratios[1], bounds.height, name);
			}
		}
	}
	#end

	public function test_getBounds()
	{
		var sprite = new Sprite();
		var bounds = sprite.getBounds(sprite);

		Assert.isTrue(bounds.isEmpty());

		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.graphics.endFill();

		bounds = sprite.getBounds(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.x = 100;

		bounds = sprite.getBounds(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		var sprite2 = new Sprite();
		sprite2.addChild(sprite);

		bounds = sprite.getBounds(sprite2);
		Assert.equals(100, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.rotation = 90;

		bounds = sprite.getBounds(sprite2);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		bounds = sprite2.getBounds(sprite2);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.x = 200;

		bounds = sprite.getBounds(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		bounds = sprite2.getBounds(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);
	}

	#if !flash
	public function test_getRectAfterAnError()
	{
		var shape = new Shape();
		shape.graphics.lineStyle(10, 0);
		shape.graphics.drawRect(0, 0, 100, 100);
		Assert.equals(110, shape.getBounds(shape).width);

		var failing = new FailingBounds();
		var message:Dynamic = null;

		try
		{
			failing.getRect(failing);
		}
		catch (e:Dynamic)
		{
			message = e;
		}

		Assert.equals("no bounds", Std.string(message));
		Assert.equals(110, shape.getBounds(shape).width);

		// one that asks for a rect itself still leaves its own lines out
		var asking = new AskingBounds(shape);
		asking.graphics.lineStyle(10, 0);
		asking.graphics.drawRect(0, 0, 50, 50);
		Assert.equals(50, asking.getRect(asking).width);
		Assert.equals(60, asking.getBounds(asking).width);
	}
	#end

	public function test_getRect()
	{
		var sprite = new Sprite();
		var bounds = sprite.getRect(sprite);

		Assert.isTrue(bounds.isEmpty());

		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.graphics.endFill();

		bounds = sprite.getRect(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.x = 100;

		bounds = sprite.getRect(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		var sprite2 = new Sprite();
		sprite2.addChild(sprite);

		bounds = sprite.getRect(sprite2);
		Assert.equals(100, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.rotation = 90;

		bounds = sprite.getRect(sprite2);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		bounds = sprite2.getRect(sprite2);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		sprite.x = 200;

		bounds = sprite.getRect(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);

		bounds = sprite2.getRect(sprite);
		Assert.equals(0, bounds.x);
		Assert.equals(0, bounds.y);
		Assert.equals(100, bounds.width);
		Assert.equals(100, bounds.height);
	}
	public function test_getRectWithoutLines()
	{
		var sprite = new Sprite();
		sprite.graphics.lineStyle(2);
		sprite.graphics.moveTo(5, 5);
		sprite.graphics.lineTo(20, 9);
		sprite.graphics.lineTo(9, 30);

		Assert.equals("(x=4, y=4, w=17, h=27)", sprite.getBounds(sprite).toString());
		Assert.equals("(x=5, y=5, w=15, h=25)", sprite.getRect(sprite).toString());

		// Of the children too, and the next getBounds() has the lines again
		var parent = new Sprite();
		parent.addChild(sprite);
		sprite.x = 10;
		Assert.equals("(x=15, y=5, w=15, h=25)", parent.getRect(parent).toString());
		Assert.equals("(x=14, y=4, w=17, h=27)", parent.getBounds(parent).toString());

		var copy = new Sprite();
		copy.graphics.copyFrom(sprite.graphics);
		Assert.equals("(x=5, y=5, w=15, h=25)", copy.getRect(copy).toString());

		sprite.graphics.clear();
		Assert.isTrue(sprite.getRect(sprite).isEmpty());
	}


	public function test_globalToLocal()
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0, 0, 150, 100);
		sprite.graphics.endFill();
		sprite.x = 10;
		sprite.y = 5;

		var global = new Point(50, 25);
		var local = sprite.globalToLocal(global);

		Assert.equals(40, local.x);
		Assert.equals(20, local.y);

		var container = new Sprite();
		container.x = 15;
		container.y = 5;
		container.addChild(sprite);

		var global = new Point(50, 25);
		var local = sprite.globalToLocal(global);

		Assert.equals(25, local.x);
		Assert.equals(15, local.y);

		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping globalToLocal stage test");
			return;
		}

		Lib.current.addChild(container);

		var global = new Point(50, 25);
		var local = sprite.globalToLocal(global);

		Assert.equals(25, local.x);
		Assert.equals(15, local.y);

		Lib.current.addChild(sprite);

		var global = new Point(50, 25);
		var local = sprite.globalToLocal(global);

		Assert.equals(40, local.x);
		Assert.equals(20, local.y);

		Lib.current.removeChild(container);
		Lib.current.removeChild(sprite);
	}

	public function test_hitTestObject()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.hitTestObject;

		Assert.notNull(exists);
	}

	public function test_hitTestPoint()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.hitTestPoint;

		Assert.notNull(exists);
	}

	public function test_localToGlobal()
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0, 0, 150, 100);
		sprite.graphics.endFill();
		sprite.x = 10;
		sprite.y = 5;

		var global = new Point(40, 20);
		var local = sprite.localToGlobal(global);

		Assert.equals(50, local.x);
		Assert.equals(25, local.y);

		var container = new Sprite();
		container.x = 15;
		container.y = 5;
		container.addChild(sprite);

		var global = new Point(25, 15);
		var local = sprite.localToGlobal(global);

		Assert.equals(50, local.x);
		Assert.equals(25, local.y);

		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping localToGlobal stage test");
			return;
		}

		Lib.current.addChild(container);

		var global = new Point(25, 15);
		var local = sprite.localToGlobal(global);

		Assert.equals(50, local.x);
		Assert.equals(25, local.y);

		Lib.current.addChild(sprite);

		var global = new Point(40, 20);
		var local = sprite.localToGlobal(global);

		Assert.equals(50, local.x);
		Assert.equals(25, local.y);

		Lib.current.removeChild(container);
		Lib.current.removeChild(sprite);
	}

	/*public function test_testRect () {

			var sprite = new Sprite ();
			sprite.x = 100;
			sprite.y = 100;
			sprite.scaleX = 0.5;
			sprite.scaleY = 0.5;

			var bitmap = new Bitmap (new BitmapData (100, 100));
			sprite.addChild (bitmap);

			var rect = sprite.getRect (sprite);

			Assert.equals (0.0, rect.x);
			Assert.equals (0.0, rect.y);
			Assert.equals (100.0, rect.width);
			Assert.equals (100.0, rect.height);

			rect = sprite.getRect (Lib.current.stage);

			Assert.equals (100.0, rect.x);
			Assert.equals (100.0, rect.y);
			Assert.equals (50.0, rect.width);
			Assert.equals (50.0, rect.height);

			sprite.removeChild (bitmap);
			sprite.graphics.beginFill (0xFFFFFF);
			sprite.graphics.lineStyle (10);
			sprite.graphics.drawRect (0, 0, 100, 100);

			var bounds = sprite.getRect (sprite);

			Assert.isTrue (bounds.x <= 0);
			Assert.isTrue (bounds.y <= 0);
			Assert.isTrue (bounds.width >= 100);
			Assert.isTrue (bounds.height >= 100);

			bounds = sprite.getRect (Lib.current.stage);

			Assert.isTrue (bounds.x <= 100);
			Assert.isTrue (bounds.y <= 100);
			Assert.isTrue (bounds.width >= 50);
			Assert.isTrue (bounds.height >= 50);

		}


		public function test_testCoordinates () {

			var sprite = new Sprite ();
			sprite.x = 100;
			sprite.y = 100;
			sprite.scaleX = 0.5;
			sprite.scaleY = 0.5;

			var globalPoint = sprite.localToGlobal (new Point ());

			Assert.equals (100.0, globalPoint.x);
			Assert.equals (100.0, globalPoint.y);

			var localPoint = sprite.globalToLocal (new Point ());

			// It should be -200, not -100, because the scale of the Sprite is reduced

			Assert.equals (-200.0, localPoint.x);
			Assert.equals (-200.0, localPoint.y);

			var bitmap = new Bitmap (new BitmapData (100, 100));
			sprite.addChild (bitmap);

			Assert.isTrue (sprite.hitTestPoint (100, 100));
			Assert.isFalse (sprite.hitTestPoint (151, 151));

	}*/
	// Properties
	public function test_alpha()
	{
		var object = new Sprite();

		Assert.equals(1.0, object.alpha);

		object.alpha = 0.732;

		#if flash
		Assert.equals(Std.int(0.732 * 256) / 256, object.alpha);
		#else
		Assert.equals(0.732, object.alpha);
		#end

		object.alpha = 1.321;

		#if flash
		Assert.equals(Std.int(1.321 * 256) / 256, object.alpha);
		#else
		Assert.equals(1.0, object.alpha);
		#end

		object.alpha = -1.432;

		#if flash
		Assert.equals(Std.int(-1.432 * 256) / 256, object.alpha);
		#else
		Assert.equals(0.0, object.alpha);
		#end

		var sprite = new Sprite();
		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 1.0, 1.0);
		sprite.graphics.endFill();

		var container = new Sprite();
		container.addChild(sprite);

		var bitmapData = new BitmapData(1, 1);
		bitmapData.draw(container);
		Assert.equals(0xff0000, bitmapData.getPixel(0, 0));
		bitmapData.dispose();

		sprite.alpha = 0.0;

		var bitmapData = new BitmapData(1, 1);
		bitmapData.draw(container);
		Assert.equals(0xffffff, bitmapData.getPixel(0, 0));
		bitmapData.dispose();
	}

	public function test_blendMode()
	{
		var object = new Sprite();

		Assert.equals(BlendMode.NORMAL, object.blendMode);

		object.blendMode = BlendMode.ADD;

		Assert.equals(BlendMode.ADD, object.blendMode);

		#if !flash
		object.blendMode = null;

		Assert.equals(BlendMode.NORMAL, object.blendMode);
		#end
	}

	public function test_cacheAsBitmap()
	{
		var object = new Sprite();

		var filter = new GlowFilter();

		Assert.isFalse(object.cacheAsBitmap);

		object.cacheAsBitmap = true;

		Assert.isTrue(object.cacheAsBitmap);

		object.cacheAsBitmap = false;

		Assert.isFalse(object.cacheAsBitmap);

		object.filters = [filter];

		Assert.isTrue(object.cacheAsBitmap);

		object.filters = [];

		Assert.isFalse(object.cacheAsBitmap);
	}

	public function test_filters()
	{
		var sprite = new Sprite();

		var glow_filter = new GlowFilter();
		var drop_shadow_filter = new DropShadowFilter();

		var filters = new Array<BitmapFilter>();

		Assert.equals(0, sprite.filters.length);

		filters.push(glow_filter);

		sprite.filters = filters;

		Assert.equals(1, filters.length);
		Assert.equals(glow_filter, filters[0]);

		var clonedFilters:Array<BitmapFilter> = sprite.filters;
		clonedFilters.pop();

		filters = sprite.filters;

		Assert.equals(1, filters.length);
		Assert.isOfType(filters[0], GlowFilter);

		filters = new Array<BitmapFilter>();
		filters.push(drop_shadow_filter);

		sprite.filters = filters;

		Assert.equals(1, filters.length);
		Assert.isOfType(filters[0], DropShadowFilter);
	}

	public function test_height()
	{
		var sprite = new Sprite();
		Assert.equals(0.0, sprite.height);

		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 1.0, 2.0);
		sprite.graphics.endFill();
		Assert.equals(2.0, sprite.height);

		sprite.scaleY = 2.0;
		Assert.equals(4.0, sprite.height);

		sprite.graphics.clear();
		Assert.equals(0.0, sprite.height);

		sprite.graphics.beginFill(0xff0000);
		// don't start from 0.0
		sprite.graphics.drawRect(0.0, 1.0, 1.0, 2.0);
		sprite.graphics.endFill();
		Assert.equals(4.0, sprite.height); // scale is still 2.0

		sprite.scaleY = 1.0;
		Assert.equals(2.0, sprite.height);

		sprite.scaleY = 0.0;
		Assert.equals(0.0, sprite.height);
	}

	public function test_loaderInfo()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.loaderInfo);

		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping loaderInfo stage test");
			return;
		}

		openfl.Lib.current.addChild(sprite);

		Assert.notNull(sprite.loaderInfo);

		openfl.Lib.current.removeChild(sprite);

		Assert.isNull(sprite.loaderInfo);
	}

	public function test_mask()
	{
		var sprite1 = new Sprite();
		Assert.isNull(sprite1.mask);

		var theMask = new Sprite();
		sprite1.mask = theMask;
		Assert.notNull(sprite1.mask);

		var sprite2 = new Sprite();
		sprite2.mask = theMask;
		Assert.notNull(sprite2.mask);

		// must remove mask from previous owner
		Assert.isNull(sprite1.mask);
	}

	#if !flash
	public function test_mouseX()
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping mouseX test");
			return;
		}

		// even a sprite that isn't on stage, its mouse position is affected.
		// an earlier test might have updated the mouse position, so reset it
		// before checking the value.
		openfl.Lib.current.stage.window.onMouseMove.dispatch(0.0, 0.0);
		// ensure that pending mouse events are dispatched
		openfl.Lib.current.stage.application.onUpdate.dispatch(0);

		var sprite = new Sprite();
		Assert.equals(0.0, sprite.mouseX);
	}

	public function test_mouseY()
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping mouseY test");
			return;
		}

		// even a sprite that isn't on stage, its mouse position is affected.
		// an earlier test might have updated the mouse position, so reset it
		// before checking the value.
		openfl.Lib.current.stage.window.onMouseMove.dispatch(0.0, 0.0);
		// ensure that pending mouse events are dispatched
		openfl.Lib.current.stage.application.onUpdate.dispatch(0);

		var sprite = new Sprite();
		Assert.equals(0.0, sprite.mouseY);
	}
	#end

	public function test_name()
	{
		var object = new Sprite();

		Assert.match(new EReg("^(instance)[0-9]+$", "g"), object.name);

		object.name = 'Test Name';

		Assert.equals('Test Name', object.name);

		var container = new Sprite();

		Assert.isNull(container.getChildByName('Test Name'));

		container.addChild(object);

		Assert.equals(object, container.getChildByName('Test Name'));

		container.removeChild(object);

		Assert.isNull(container.getChildByName('Test Name'));
	}

	public function test_opaqueBackground()
	{
		// TODO: Confirm functionality

		var sprite = new Sprite();
		var exists = sprite.opaqueBackground;

		Assert.isNull(exists);
	}

	public function test_parent()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.parent);

		var sprite2 = new Sprite();
		sprite2.addChild(sprite);
		Assert.equals(sprite2, sprite.parent);

		sprite2.removeChild(sprite);
		Assert.isNull(sprite.parent);
	}

	public function test_root()
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping root test");
			return;
		}

		Assert.equals(Lib.current, Lib.current.root);
		Assert.equals(Lib.current.stage, Lib.current.stage.root);

		var sprite = new Sprite();
		Assert.isNull(sprite.root);

		var sprite2 = new Sprite();
		sprite2.addChild(sprite);
		// needs to be on stage!
		Assert.isNull(sprite.root);
		Assert.isNull(sprite2.root);

		Lib.current.addChild(sprite2);
		Assert.equals(Lib.current, sprite.root);
		Assert.equals(Lib.current, sprite2.root);

		sprite2.removeChild(sprite);
		Assert.isNull(sprite.root);
		Assert.equals(Lib.current, sprite2.root);

		sprite2.addChild(sprite);
		Lib.current.stage.addChild(sprite2);
		Assert.equals(Lib.current.stage, sprite.root);
		Assert.equals(Lib.current.stage, sprite2.root);
		Lib.current.stage.removeChild(sprite2);
		Assert.isNull(sprite.root);
		Assert.isNull(sprite2.root);

		Lib.current.stage.addChildAt(sprite, 0);
		Assert.equals(Lib.current.stage, sprite.root);
		Assert.equals(Lib.current, Lib.current.root);
		Assert.equals(Lib.current.stage, Lib.current.stage.root);
		Lib.current.stage.removeChild(sprite);
		Assert.isNull(sprite.root);
	}

	public function test_scrollRectOfParentWithCachedChild()
	{
		// A child that is cached as a bitmap follows the scrollRect of its parent, also when that is removed
		for (filtered in [true, false])
		{
			var root = new Sprite();
			var parent = new Sprite();
			var child = new Sprite();
			child.graphics.beginFill(0xFF0000);
			child.graphics.drawRect(10, 0, 5, 10);
			if (filtered) child.filters = [new openfl.filters.ColorMatrixFilter()];
			else child.cacheAsBitmap = true;
			parent.addChild(child);
			root.addChild(parent);

			var found = [];
			for (rect in [null, new Rectangle(8, 0, 30, 10), new Rectangle(4, 0, 30, 10), null])
			{
				parent.scrollRect = rect;
				var bitmapData = new BitmapData(30, 10, true, 0);
				bitmapData.draw(root);
				#if !flash
				// as after a frame on the stage
				for (object in [root, parent, child]) @:privateAccess object.__renderDirty = false;
				#end
				found.push([for (x in 0...30) if (bitmapData.getPixel32(x, 5) == 0xFFFF0000) x].join(" "));
			}

			Assert.equals("10 11 12 13 14, 2 3 4 5 6, 6 7 8 9 10, 10 11 12 13 14", found.join(", "));
		}
	}

	public function test_transformNaN()
	{
		// NaN stays in the property, and draws as a rotation of 0 or a scale of 0
		var object = new Sprite();
		object.graphics.beginFill(0xFF0000);
		object.graphics.drawRect(0, 0, 200, 20);
		object.rotation = 30;
		object.rotation = Math.NaN;
		Assert.isTrue(Math.isNaN(object.rotation));
		var matrix = object.transform.matrix;
		Assert.floatEquals(1, matrix.a);
		Assert.floatEquals(0, matrix.b);
		Assert.floatEquals(0, matrix.c);
		Assert.floatEquals(1, matrix.d);
		Assert.floatEquals(200, object.width);

		object.rotation = 30;
		object.scaleX = Math.NaN;
		matrix = object.transform.matrix;
		Assert.floatEquals(0, matrix.a);
		Assert.floatEquals(0, matrix.b);
		Assert.floatEquals(-0.5, matrix.c, 0.001);
		Assert.floatEquals(0.866, matrix.d, 0.001);
		object.scaleX = 1;
		object.scaleY = Math.NaN;
		matrix = object.transform.matrix;
		Assert.floatEquals(0.866, matrix.a, 0.001);
		Assert.floatEquals(0.5, matrix.b, 0.001);
		Assert.floatEquals(0, matrix.c);
		Assert.floatEquals(0, matrix.d);
		object.scaleY = 1;

		var width = object.width;
		var height = object.height;
		object.width = Math.NaN;
		object.height = Math.NaN;
		Assert.floatEquals(width, object.width);
		Assert.floatEquals(height, object.height);
		Assert.floatEquals(1, object.scaleX);
	}

	public function test_rotation()
	{
		var object = new Sprite();

		var rotation:Float = 17.0;

		var scaleX:Float = 0.17;
		var scaleY:Float = 0.19;

		var rads:Float = rotation * (Math.PI / 180.0);

		var sine:Float = Math.sin(rads);
		var sineScaledX:Float = sine * scaleX;
		var sineScaledY:Float = sine * scaleY;

		var cosine:Float = Math.cos(rads);
		var cosineScaledX:Float = cosine * scaleX;
		var cosineScaledY:Float = cosine * scaleY;

		Assert.equals(0.0, object.rotation);

		object.rotation = rotation;

		Assert.equals(rotation, object.rotation);

		var matrix:Matrix = object.transform.matrix;

		// TODO: Radians are OK. Sin/Cos are OK. Matrix has some roundings somewhere
		#if flash
		Assert.equals(Math.round(cosine * 1000.0) / 1000.0, Math.round(matrix.a * 1000.0) / 1000.0);
		Assert.equals(Math.round(sine * 1000.0) / 1000.0, Math.round(matrix.b * 1000.0) / 1000.0);
		Assert.equals(Math.round(-sine * 1000.0) / 1000.0, Math.round(matrix.c * 1000.0) / 1000.0);
		Assert.equals(Math.round(cosine * 1000.0) / 1000.0, Math.round(matrix.d * 1000.0) / 1000.0);
		#else
		Assert.equals(cosine, matrix.a);
		Assert.equals(sine, matrix.b);
		Assert.equals(-sine, matrix.c);
		Assert.equals(cosine, matrix.d);
		#end

		object.scaleX = scaleX;
		object.scaleY = scaleY;

		matrix = object.transform.matrix;

		// TODO: Matrix has some roundings somewhere
		#if flash
		Assert.equals(Math.round(cosineScaledX * 1000.0) / 1000.0, Math.round(matrix.a * 1000.0) / 1000.0);
		Assert.equals(Math.round(sineScaledX * 1000.0) / 1000.0, Math.round(matrix.b * 1000.0) / 1000.0);
		Assert.equals(Math.round(-sineScaledY * 1000.0) / 1000.0, Math.round(matrix.c * 1000.0) / 1000.0);
		Assert.equals(Math.round(cosineScaledY * 1000.0) / 1000.0, Math.round(matrix.d * 1000.0) / 1000.0);
		#else
		Assert.equals(cosineScaledX, matrix.a);
		Assert.equals(sineScaledX, matrix.b);
		Assert.equals(-sineScaledY, matrix.c);
		Assert.equals(cosineScaledY, matrix.d);
		#end
	}

	public function test_scale9Grid()
	{
		var sprite = new Sprite();

		// top left
		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// top center
		sprite.graphics.beginFill(0x00ff00);
		sprite.graphics.drawRect(2.0, 0.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// top right
		sprite.graphics.beginFill(0x0000ff);
		sprite.graphics.drawRect(4.0, 0.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// middle left
		sprite.graphics.beginFill(0xff00ff);
		sprite.graphics.drawRect(0.0, 2.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// middle center
		sprite.graphics.beginFill(0xffff00);
		sprite.graphics.drawRect(2.0, 2.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// middle right
		sprite.graphics.beginFill(0x00ffff);
		sprite.graphics.drawRect(4.0, 2.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// bottom left
		sprite.graphics.beginFill(0x000000);
		sprite.graphics.drawRect(0.0, 4.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// bottom center
		sprite.graphics.beginFill(0xffffff);
		sprite.graphics.drawRect(2.0, 4.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// bottom right
		sprite.graphics.beginFill(0x888888);
		sprite.graphics.drawRect(4.0, 4.0, 2.0, 2.0);
		sprite.graphics.endFill();

		sprite.scale9Grid = new Rectangle(2.0, 2.0, 2.0, 2.0);

		sprite.width = 12.0;
		sprite.height = 12.0;

		var container = new Sprite();
		container.addChild(sprite);

		var bitmapData = new BitmapData(12, 12);
		bitmapData.draw(container);

		// top left
		Assert.equals(0xff0000, bitmapData.getPixel(1, 1));

		// top center
		Assert.equals(0x00ff00, bitmapData.getPixel(2, 1));
		Assert.equals(0x00ff00, bitmapData.getPixel(9, 1));

		// top right
		Assert.equals(0x0000ff, bitmapData.getPixel(10, 1));

		// middle left
		Assert.equals(0xff00ff, bitmapData.getPixel(1, 2));
		Assert.equals(0xff00ff, bitmapData.getPixel(1, 9));

		// middle center
		Assert.equals(0xffff00, bitmapData.getPixel(2, 2));
		Assert.equals(0xffff00, bitmapData.getPixel(9, 2));
		Assert.equals(0xffff00, bitmapData.getPixel(2, 9));
		Assert.equals(0xffff00, bitmapData.getPixel(9, 9));

		// middle right
		Assert.equals(0x00ffff, bitmapData.getPixel(10, 2));
		Assert.equals(0x00ffff, bitmapData.getPixel(10, 9));

		// bottom left
		Assert.equals(0x000000, bitmapData.getPixel(1, 10));

		// bottom center
		Assert.equals(0xffffff, bitmapData.getPixel(2, 10));
		Assert.equals(0xffffff, bitmapData.getPixel(9, 10));

		// bottom right
		Assert.equals(0x888888, bitmapData.getPixel(10, 10));

		bitmapData.dispose();
	}

	public function test_scaleX()
	{
		var sprite = new Sprite();
		Assert.equals(1.0, sprite.scaleX);

		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 2.0, 1.0);
		sprite.graphics.endFill();
		// scale doesn't change when drawing
		Assert.equals(1.0, sprite.scaleX);

		sprite.width = 4.0;
		Assert.equals(2.0, sprite.scaleX);

		sprite.width = 2.0;
		Assert.equals(1.0, sprite.scaleX);

		sprite.height = 10000.0;
		Assert.equals(1.0, sprite.scaleX);

		sprite.scaleY = 0.0;
		Assert.equals(1.0, sprite.scaleX);

		sprite.width = 0.0;
		Assert.equals(0.0, sprite.scaleX);
	}

	public function test_scaleY()
	{
		var sprite = new Sprite();
		Assert.equals(1.0, sprite.scaleY);

		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 1.0, 2.0);
		sprite.graphics.endFill();
		// scale doesn't change when drawing
		Assert.equals(1.0, sprite.scaleY);

		sprite.height = 4.0;
		Assert.equals(2.0, sprite.scaleY);

		sprite.height = 2.0;
		Assert.equals(1.0, sprite.scaleY);

		sprite.width = 10000.0;
		Assert.equals(1.0, sprite.scaleY);

		sprite.scaleX = 0.0;
		Assert.equals(1.0, sprite.scaleY);

		sprite.height = 0.0;
		Assert.equals(0.0, sprite.scaleY);
	}

	public function test_scrollRect()
	{
		var sprite = new Sprite();

		// top left
		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// top right
		sprite.graphics.beginFill(0x0000ff);
		sprite.graphics.drawRect(2.0, 0.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// bottom left
		sprite.graphics.beginFill(0x00ff00);
		sprite.graphics.drawRect(0.0, 2.0, 2.0, 2.0);
		sprite.graphics.endFill();

		// bottom right
		sprite.graphics.beginFill(0xff00ff);
		sprite.graphics.drawRect(2.0, 2.0, 2.0, 2.0);
		sprite.graphics.endFill();

		Assert.equals(4.0, sprite.width);
		Assert.equals(4.0, sprite.height);

		sprite.scrollRect = new Rectangle(0.0, 0.0, 3.0, 2.0);

		var bitmapData = new BitmapData(4, 4);
		bitmapData.draw(sprite);

		Assert.equals(0xff0000, bitmapData.getPixel(0, 0));
		Assert.equals(0xff0000, bitmapData.getPixel(1, 0));
		Assert.equals(0x0000ff, bitmapData.getPixel(2, 0));
		Assert.equals(0xffffff, bitmapData.getPixel(3, 0));
		Assert.equals(0xff0000, bitmapData.getPixel(0, 0));
		Assert.equals(0xff0000, bitmapData.getPixel(0, 1));
		Assert.equals(0xffffff, bitmapData.getPixel(0, 2));

		bitmapData.dispose();

		sprite.scrollRect = new Rectangle(2.0, 2.0, 3.0, 2.0);

		var bitmapData = new BitmapData(4, 4);
		bitmapData.draw(sprite);

		Assert.equals(0xff00ff, bitmapData.getPixel(0, 0));
		Assert.equals(0xff00ff, bitmapData.getPixel(1, 0));
		Assert.equals(0xffffff, bitmapData.getPixel(2, 0));
		Assert.equals(0xffffff, bitmapData.getPixel(3, 0));
		Assert.equals(0xff00ff, bitmapData.getPixel(0, 0));
		Assert.equals(0xff00ff, bitmapData.getPixel(0, 1));
		Assert.equals(0xffffff, bitmapData.getPixel(0, 2));

		bitmapData.dispose();
	}

	public function test_stage()
	{
		var sprite = new Sprite();
		Assert.isNull(sprite.stage);

		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			Assert.pass("Skipping stage test");
			return;
		}

		Lib.current.addChild(sprite);
		Assert.equals(Lib.current.stage, sprite.stage);
		Lib.current.removeChild(sprite);
		Assert.isNull(sprite.stage);
	}

	public function test_transform()
	{
		var sprite = new Sprite();
		Assert.notNull(sprite.transform);
		Assert.notNull(sprite.transform.matrix);
		Assert.equals(1.0, sprite.transform.matrix.a);
		Assert.equals(0.0, sprite.transform.matrix.b);
		Assert.equals(0.0, sprite.transform.matrix.c);
		Assert.equals(1.0, sprite.transform.matrix.d);
		Assert.equals(0.0, sprite.transform.matrix.tx);
		Assert.equals(0.0, sprite.transform.matrix.ty);

		sprite.scaleX = 1.0;
		sprite.scaleY = 1.0;
		sprite.rotation = 0.0;
		sprite.x = 10.0;
		sprite.y = 15.0;
		Assert.equals(1.0, sprite.transform.matrix.a);
		Assert.equals(0.0, sprite.transform.matrix.b);
		Assert.equals(0.0, sprite.transform.matrix.c);
		Assert.equals(1.0, sprite.transform.matrix.d);
		Assert.equals(10.0, sprite.transform.matrix.tx);
		Assert.equals(15.0, sprite.transform.matrix.ty);

		sprite.scaleX = 2.0;
		sprite.scaleY = 0.5;
		sprite.rotation = 0.0;
		sprite.x = 0.0;
		sprite.y = 0.0;
		Assert.equals(2.0, sprite.transform.matrix.a);
		Assert.equals(0.0, sprite.transform.matrix.b);
		Assert.equals(0.0, sprite.transform.matrix.c);
		Assert.equals(0.5, sprite.transform.matrix.d);
		Assert.equals(0.0, sprite.transform.matrix.tx);
		Assert.equals(0.0, sprite.transform.matrix.ty);

		sprite.scaleX = 1.0;
		sprite.scaleY = 1.0;
		sprite.rotation = 90.0;
		sprite.x = 0.0;
		sprite.y = 0.0;
		// Assert.equals(0.0, sprite.transform.matrix.a);
		Assert.isTrue(sprite.transform.matrix.a < 0.00001);
		Assert.equals(1.0, sprite.transform.matrix.b);
		Assert.equals(-1.0, sprite.transform.matrix.c);
		// Assert.equals(0.0, sprite.transform.matrix.d);
		Assert.isTrue(sprite.transform.matrix.d < 0.00001);
		Assert.equals(0.0, sprite.transform.matrix.tx);
		Assert.equals(0.0, sprite.transform.matrix.ty);

		sprite.transform.matrix = new Matrix(0.0, 2.0, -2.0, 0.0, 10.0, 15.0);
		Assert.equals(2.0, sprite.scaleX);
		Assert.equals(2.0, sprite.scaleY);
		Assert.equals(90.0, sprite.rotation);
		Assert.equals(10.0, sprite.x);
		Assert.equals(15.0, sprite.y);
	}

	public function test_visible()
	{
		var sprite = new Sprite();
		Assert.isTrue(sprite.visible);

		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 1.0, 1.0);
		sprite.graphics.endFill();
		Assert.isTrue(sprite.visible);

		var container = new Sprite();
		container.addChild(sprite);

		var bitmapData = new BitmapData(1, 1);
		bitmapData.draw(container);
		Assert.equals(0xff0000, bitmapData.getPixel(0, 0));
		bitmapData.dispose();

		sprite.visible = false;

		Assert.isFalse(sprite.visible);

		var bitmapData = new BitmapData(1, 1);
		bitmapData.draw(container);
		Assert.equals(0xffffff, bitmapData.getPixel(0, 0));
		bitmapData.dispose();
	}

	public function test_width()
	{
		var sprite = new Sprite();
		Assert.equals(0.0, sprite.width);

		sprite.graphics.beginFill(0xff0000);
		sprite.graphics.drawRect(0.0, 0.0, 2.0, 1.0);
		sprite.graphics.endFill();
		Assert.equals(2.0, sprite.width);

		sprite.scaleX = 2.0;
		Assert.equals(4.0, sprite.width);

		sprite.graphics.clear();
		Assert.equals(0.0, sprite.width);

		sprite.graphics.beginFill(0xff0000);
		// don't start from 0.0
		sprite.graphics.drawRect(1.0, 0.0, 2.0, 1.0);
		sprite.graphics.endFill();
		Assert.equals(4.0, sprite.width); // scale is still 2.0

		sprite.scaleX = 1.0;
		Assert.equals(2.0, sprite.width);

		sprite.scaleX = 0.0;
		Assert.equals(0.0, sprite.width);
	}

	public function test_x()
	{
		var sprite = new Sprite();
		Assert.equals(0.0, sprite.x);
	}

	public function test_y()
	{
		var sprite = new Sprite();
		Assert.equals(0.0, sprite.y);
	}

	// public function test_z() {}

	public function test_missingArguments()
	{
		var sprite = new Sprite();
		sprite.addChild(new Sprite());

		assertMissing("point", function() sprite.globalToLocal(null));
		assertMissing("point", function() sprite.localToGlobal(null));
		assertMissing("point", function() sprite.globalToLocal3D(null));
		assertMissing("position", function() sprite.local3DToGlobal(null));
		assertMissing("soundTransform", function() sprite.soundTransform = null);
		assertMissing("colorTransform", function() sprite.transform.colorTransform = null);
	}

	public function test_filtersThatAreNone()
	{
		var sprite = new Sprite();
		var others:Array<Dynamic> = ["blur", 5];

		assertError("Error #2005: Parameter 0 is of the incorrect type. Should be type Filter.", function() sprite.filters = [null]);
		assertError("Error #2005: Parameter 0 is of the incorrect type. Should be type Filter.", function() sprite.filters = [new GlowFilter(), null]);
		assertError("Error #2005: Parameter 0 is of the incorrect type. Should be type Filter.", function() sprite.filters = cast others);

		Assert.equals(0, sprite.filters.length);
	}

	private function assertError(expected:String, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		var message = "nothing thrown";

		try
		{
			call();
		}
		catch (error:Error)
		{
			message = error.message;
		}

		Assert.equals(expected, message, null, pos);
	}

	private function assertMissing(parameter:String, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		assertError("Error #2007: Parameter " + parameter + " must be non-null.", call, pos);
	}
}

#if !flash
private class FailingBounds extends Sprite
{
	public function new()
	{
		super();
	}

	public override function getBounds(targetCoordinateSpace:DisplayObject):Rectangle
	{
		throw "no bounds";
	}
}

private class AskingBounds extends Sprite
{
	private var other:DisplayObject;

	public function new(other:DisplayObject)
	{
		super();
		this.other = other;
	}

	public override function getBounds(targetCoordinateSpace:DisplayObject):Rectangle
	{
		other.getRect(other);
		return super.getBounds(targetCoordinateSpace);
	}
}
#end

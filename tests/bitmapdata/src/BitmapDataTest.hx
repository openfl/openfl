package;

import openfl.Vector;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.BitmapDataChannel;
import openfl.display.DisplayObject;
import openfl.display.IBitmapDrawable;
#if !flash
import openfl.display.Shader;
#end
import openfl.display.Shape;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.display.Tilemap;
import openfl.errors.Error;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BitmapFilterType;
import openfl.filters.BlurFilter;
import openfl.filters.ColorMatrixFilter;
import openfl.filters.ConvolutionFilter;
import openfl.filters.DisplacementMapFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.filters.GradientBevelFilter;
import openfl.filters.GradientGlowFilter;
import openfl.filters.ShaderFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.system.Capabilities;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

@:access(openfl.display.BitmapData)
@:access(openfl.display.DisplayObject)
class BitmapDataTest extends Test
{
	#if flash
	@Ignored
	#end
	public function test_fromBase64()
	{
		#if !flash
		Assert.notNull(BitmapData.fromBase64);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_fromBytes()
	{
		#if !flash
		Assert.notNull(BitmapData.fromBytes);
		#end
	}

	#if !(flash || html5)
	public function test_fromBytes_nothing()
	{
		for (bytes in [null, new ByteArray()])
		{
			var bitmapData = BitmapData.fromBytes(bytes);
			Assert.equals(0, bitmapData.width);
			Assert.equals(0, bitmapData.height);
		}
	}
	#end

	#if (!js || !html5)
	@Ignored
	#end
	public function test_fromCanvas()
	{
		#if (js && html5)
		Assert.notNull(BitmapData.fromCanvas);
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_fromFile()
	{
		#if !flash
		Assert.notNull(BitmapData.fromFile);
		#end
	}

	#if !lime
	@Ignored
	#end
	public function test_fromImage()
	{
		#if lime
		Assert.notNull(BitmapData.fromImage);
		#end
	}

	public function test_new_()
	{
		var bitmapData = new BitmapData(100, 100, true, 0xFFFF0000);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));

		bitmapData = new BitmapData(100, 100);

		Assert.equals(hex(0xFFFFFFFF), hex(bitmapData.getPixel32(0, 0)));
	}

	#if !flash
	@Ignored
	#end
	public function test_applyFilter()
	{
		// TODO: Test more filters

		var filter = new GlowFilter(0xFFFF0000, 1, 10, 10, 100);

		var bitmapData = new BitmapData(100, 100, true, 0xFFFF0000);
		var bitmapData2 = new BitmapData(100, 100);
		bitmapData2.applyFilter(bitmapData, bitmapData.rect, new Point(), filter);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData2.getPixel32(1, 1)));

		var filterRect = bitmapData2.generateFilterRect(bitmapData2.rect, filter);

		Assert.isTrue(filterRect.width > 100 && filterRect.width <= 115);
		Assert.isTrue(filterRect.height > 100 && filterRect.height <= 115);
	}

	public function test_applyFilter_area()
	{
		// the area that is written: the rect and what its pixels reach, also where nothing is drawn
		var source = new BitmapData(40, 40, true, 0);
		var filters:Array<BitmapFilter> = [
			new BlurFilter(2, 2, 1), new BlurFilter(5, 5, 3), new BlurFilter(1, 1, 1), new GlowFilter(0xFF, 1, 4, 4, 2, 1),
			new DropShadowFilter(4, 0, 0, 1, 4, 4, 1, 1), new ConvolutionFilter(3, 3, [0, 0, 0, 0, 1, 0, 0, 0, 0])
		];
		var check = function(x:Float, y:Float, width:Float, height:Float, expected:Array<String>)
		{
			for (i in 0...filters.length)
			{
				var bitmapData = new BitmapData(80, 80, true, 0xFFFFFFFF);
				bitmapData.applyFilter(source, new Rectangle(x, y, width, height), new Point(30, 30), filters[i]);
				var changed = bitmapData.getColorBoundsRect(0xFFFFFFFF, 0xFFFFFFFF, false);
				Assert.equals(expected[i], [changed.x - 30, changed.y - 30, changed.right - 30, changed.bottom - 30].join(" "));
			}
		};
		check(10, 10, 8, 8, ["-1 -1 9 9", "-7 -7 15 15", "-1 -1 9 9", "-2 -2 10 10", "0 -2 14 10", "-1 -1 9 9"]);
		check(12, 12, 0, 0, ["-1 -1 1 1", "-7 -7 7 7", "-1 -1 1 1", "-2 -2 2 2", "0 -2 6 2", "-1 -1 1 1"]);
		check(12, 12, 4, 0, ["-1 -1 5 1", "-7 -7 11 7", "-1 -1 5 1", "-2 -2 6 2", "0 -2 10 2", "-1 -1 5 1"]);
		check(-5, -5, 8, 8, ["-1 -1 9 9", "-7 -7 15 15", "-1 -1 9 9", "-2 -2 10 10", "0 -2 14 10", "-1 -1 9 9"]);
		check(36, 36, 10, 10, ["-1 -1 11 11", "-7 -7 17 17", "-1 -1 11 11", "-2 -2 12 12", "0 -2 16 12", "-1 -1 11 11"]);
		check(50, 50, 5, 5, ["-1 -1 6 6", "-7 -7 12 12", "-1 -1 6 6", "-2 -2 7 7", "0 -2 11 7", "-1 -1 6 6"]);
	}

	public function test_applyFilter_reach()
	{
		// What lies beside the rect of the source counts in all of the area that is written, as in AIR 32
		function getChanged(source:BitmapData, rect:Rectangle, filter:BitmapFilter):String
		{
			var bitmapData = new BitmapData(60, 1, true, 0xFF00FF00);
			bitmapData.applyFilter(source, rect, new Point(rect.x, 0), filter);
			var parts = [];
			var from = 0;
			for (x in 1...61)
			{
				if (x < 60 && bitmapData.getPixel32(x, 0) == bitmapData.getPixel32(from, 0)) continue;
				if (bitmapData.getPixel32(from, 0) != 0xFF00FF00) parts.push(from + "-" + (x - 1) + " " + hex(bitmapData.getPixel32(from, 0)));
				from = x;
			}
			return parts.join(", ");
		}

		var red = new BitmapData(60, 1, true, 0xFFFF0000);
		Assert.equals("30-59 FF000000", getChanged(red, new Rectangle(30, 0, 10, 1), new DropShadowFilter(20, 0, 0, 1, 0, 0, 1, 1, false, false, true)));
		Assert.equals("4-12 FF0000FF", getChanged(red, new Rectangle(10, 0, 3, 1), new DropShadowFilter(5, 180, 0x0000FF, 1, 0, 0, 1, 1, false, false, true)));
		Assert.equals("10-19 FFFF0000", getChanged(red, new Rectangle(10, 0, 3, 1), new DropShadowFilter(5, 0, 0x0000FF, 1, 2, 2, 1, 1)));

		var part = new BitmapData(60, 1, true, 0);
		part.fillRect(new Rectangle(8, 0, 22, 1), 0xFFFF0000);
		Assert.equals("10-12 FF0000FF, 13-21 FFFF0000", getChanged(part, new Rectangle(10, 0, 6, 1), new DropShadowFilter(5, 0, 0x0000FF, 1, 0, 0, 1, 1, true)));
	}

	public function test_applyFilter_withoutTransparency()
	{
		// What is clear in the filter's result shows the color that is there, as in AIR 32
		var half = new BitmapData(20, 20, true, 0x80FF0000);
		var bitmapData = new BitmapData(20, 20, false, 0x00FF00);
		bitmapData.applyFilter(half, half.rect, new Point(), new BlurFilter(4, 4));
		Assert.equals("FF807F00", hex(bitmapData.getPixel32(10, 10)));

		#if !flash
		// AIR 32 refuses filters that hide the object here
		bitmapData = new BitmapData(20, 20, false, 0xFF0000);
		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new DropShadowFilter(5, 0, 0x0000FF, 1, 0, 0, 1, 1, false, false, true));
		Assert.equals("FFFF0000", hex(bitmapData.getPixel32(2, 10)));
		Assert.equals("FF0000FF", hex(bitmapData.getPixel32(10, 10)));
		var copy = new BitmapData(20, 20, true, 0);
		copy.draw(bitmapData);
		Assert.equals("FFFF0000", hex(copy.getPixel32(2, 10)));
		#end
	}

	public function test_applyFilter_source()
	{
		// The source is filtered, not the bitmap that takes the result, and only the filter's result is put into it
		var source = new BitmapData(8, 4, true, 0xFFFF0000);
		source.fillRect(new Rectangle(2, 1, 2, 2), 0xFF00FF00);
		var bitmapData = new BitmapData(8, 4, true, 0xFF111111);
		var redToBlue = new ColorMatrixFilter([0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0]);
		bitmapData.applyFilter(source, new Rectangle(2, 1, 3, 2), new Point(4, 0), redToBlue);
		Assert.equals("FF111111 FF111111 FF111111 FF111111 FF0000FF FF0000FF FF00FF00 FF111111", row(bitmapData, 0));
		Assert.equals("FF111111 FF111111 FF111111 FF111111 FF0000FF FF0000FF FF00FF00 FF111111", row(bitmapData, 1));
		Assert.equals("FF111111 FF111111 FF111111 FF111111 FF111111 FF111111 FF111111 FF111111", row(bitmapData, 2));
		Assert.equals("FFFF0000 FFFF0000 FF00FF00 FF00FF00 FFFF0000 FFFF0000 FFFF0000 FFFF0000", row(source, 1));

		// past the edge of the source there is nothing to filter
		bitmapData = new BitmapData(4, 1, true, 0xFF111111);
		bitmapData.applyFilter(source, new Rectangle(-1, 0, 2, 1), new Point(1, 0), redToBlue);
		Assert.equals("FF00FF00", hex(bitmapData.getPixel32(2, 0)));
		Assert.equals("FF111111", hex(bitmapData.getPixel32(3, 0)));

		// a shadow lies beside its object
		source = new BitmapData(4, 3, true, 0xFFFF0000);
		bitmapData = new BitmapData(12, 9, true, 0xFF111111);
		bitmapData.applyFilter(source, source.rect, new Point(4, 3), new DropShadowFilter(2, 0, 0x00FF00, 1, 0, 0, 1, 1));
		Assert.equals("FF111111 FF111111 FF111111 FF111111 FFFF0000 FFFF0000 FFFF0000 FFFF0000 FF00FF00 FF00FF00", row(bitmapData, 4).substr(0, 89));
		Assert.equals("FF111111 FF111111 FF111111 FF111111 FF111111", row(bitmapData, 1).substr(0, 44));
		Assert.equals("FF111111", hex(bitmapData.getPixel32(11, 4)));

		// a blur reaches into what is around the rect, and leaves the rest
		bitmapData = new BitmapData(20, 19, true, 0xFF111111);
		bitmapData.applyFilter(source, source.rect, new Point(8, 8), new BlurFilter(4, 4, 1));
		var middle = bitmapData.getPixel32(9, 9);
		Assert.isTrue((middle >>> 24) > 0x40 && (middle >>> 24) < 0xFF);
		Assert.isTrue(((middle >> 16) & 0xFF) >= 0xFE);
		var beside = bitmapData.getPixel32(7, 9) >>> 24;
		Assert.isTrue(beside > 0 && beside < 0x80);
		Assert.equals("FF111111", hex(bitmapData.getPixel32(1, 9)));
		Assert.equals("FF111111", hex(bitmapData.getPixel32(9, 1)));
		Assert.equals("FFFF0000", hex(source.getPixel32(0, 0)));

		// so does a part of a bitmap that is filtered in place
		bitmapData = new BitmapData(20, 19, true, 0xFFFF0000);
		bitmapData.applyFilter(bitmapData, new Rectangle(8, 8, 4, 3), new Point(8, 8), redToBlue);
		Assert.equals("FF00FF00", hex(bitmapData.getPixel32(9, 9)));
		Assert.equals("FFFF0000", hex(bitmapData.getPixel32(7, 9)));
	}

	private function row(bitmapData:BitmapData, y:Int):String
	{
		return [for (x in 0...bitmapData.width) hex(bitmapData.getPixel32(x, y))].join(" ");
	}

	public function test_clone()
	{
		var bitmapData = new BitmapData(100, 100);
		var bitmapData2 = bitmapData.clone();

		Assert.notEquals(bitmapData, bitmapData2);
		Assert.equals(bitmapData.width, bitmapData2.width);
		Assert.equals(bitmapData.height, bitmapData2.height);
		Assert.equals(bitmapData.transparent, bitmapData2.transparent);
		Assert.equals(bitmapData.getPixel32(0, 0), bitmapData2.getPixel32(0, 0));

		var bitmapData = new BitmapData(100, 100, false, 0x00FF0000);
		var bitmapData2 = bitmapData.clone();

		Assert.notEquals(bitmapData, bitmapData2);
		Assert.equals(bitmapData.width, bitmapData2.width);
		Assert.equals(bitmapData.height, bitmapData2.height);
		Assert.equals(bitmapData.transparent, bitmapData2.transparent);
		Assert.equals(bitmapData.getPixel32(0, 0), bitmapData2.getPixel32(0, 0));
	}

	public function test_colorTransform()
	{
		var colorTransform = new ColorTransform(0, 0, 0, 1, 0xFF, 0, 0, 0);

		var bitmapData = new BitmapData(100, 100);
		bitmapData.colorTransform(new Rectangle(0, 0, 50, 50), colorTransform);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFFFFFF), hex(bitmapData.getPixel32(50, 50)));

		bitmapData = new BitmapData(100, 100);
		bitmapData.colorTransform(bitmapData.rect, colorTransform);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(50, 50)));

		// premultiplied

		#if !flash
		var colorTransform = new ColorTransform(0, 0, 0, 1, 0xFF, 0, 0, 0);

		var bitmapData = new BitmapData(100, 100);
		bitmapData.image.premultiplied = true;
		bitmapData.colorTransform(new Rectangle(0, 0, 50, 50), colorTransform);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFFFFFF), hex(bitmapData.getPixel32(50, 50)));

		bitmapData = new BitmapData(100, 100);
		bitmapData.image.premultiplied = true;
		bitmapData.colorTransform(bitmapData.rect, colorTransform);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(50, 50)));

		var colorTransform = new ColorTransform(0, 0, 0, 1, 0x88, 0, 0, 0);

		var bitmapData = new BitmapData(100, 100);
		bitmapData.image.premultiplied = true;
		bitmapData.colorTransform(new Rectangle(0, 0, 50, 50), colorTransform);

		Assert.equals(hex(0xFF880000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFFFFFF), hex(bitmapData.getPixel32(50, 50)));
		#end
	}

	public function test_compare()
	{
		var bitmapData = new BitmapData(50, 50, true, 0xFFFF8800);
		var bitmapData2 = new BitmapData(50, 50, true, 0xFFCC6600);
		// var bitmapData2 = new BitmapData (50, 50, true, 0xCCCC6600);
		var bitmapData3:BitmapData = cast bitmapData.compare(bitmapData2);

		// Assert.equals (hex (0xFF8800), hex (bitmapData.getPixel (0, 0)));
		// Assert.equals (hex (0xFFFF8800), hex (bitmapData.getPixel32 (0, 0)));
		// Assert.equals (hex (0xCC6600), hex (bitmapData.getPixel (0, 0)));
		// Assert.equals (hex (0xCCCC6600), hex (bitmapData.getPixel32 (0, 0)));

		Assert.equals(hex(0x332200), hex(bitmapData3.getPixel(0, 0)));

		bitmapData = new BitmapData(50, 50, true, 0xFFFFAA00);
		bitmapData2 = new BitmapData(50, 50, true, 0xCCFFAA00);
		bitmapData3 = cast bitmapData.compare(bitmapData2);

		Assert.equals(hex(0x33FFFFFF), hex(bitmapData3.getPixel32(0, 0)));

		bitmapData = new BitmapData(50, 50, false, 0xFFFF0000);
		bitmapData2 = new BitmapData(50, 50, false, 0xFFFF0000);

		Assert.equals(0, bitmapData.compare(bitmapData));
		Assert.equals(0, bitmapData.compare(bitmapData2));

		bitmapData = new BitmapData(50, 50);
		bitmapData2 = new BitmapData(60, 50);

		Assert.equals(-3, bitmapData.compare(bitmapData2));

		bitmapData = new BitmapData(50, 50);
		bitmapData2 = new BitmapData(60, 60);

		Assert.equals(-3, bitmapData.compare(bitmapData2));

		bitmapData = new BitmapData(50, 50);
		bitmapData2 = new BitmapData(50, 60);

		Assert.equals(-4, bitmapData.compare(bitmapData2));
	}

	public function test_copyChannel()
	{
		var bitmapData = new BitmapData(100, 100, true, 0xFF000000);
		var bitmapData2 = new BitmapData(100, 100, true, 0xFFFF0000);

		Assert.equals(hex(0xFF000000), hex(bitmapData.getPixel32(0, 0)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData2.getPixel32(0, 0)));

		bitmapData.copyChannel(bitmapData2, bitmapData2.rect, new Point(), BitmapDataChannel.RED, BitmapDataChannel.RED);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(100, 100, false);
		var bitmapData2 = new BitmapData(100, 100, true, 0x00FF0000);

		bitmapData.copyChannel(bitmapData2, bitmapData2.rect, new Point(), BitmapDataChannel.ALPHA, BitmapDataChannel.ALPHA);

		Assert.equals(hex(0xFFFFFFFF), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(100, 100, true);
		var bitmapData2 = new BitmapData(100, 100, true, 0x22FF0000);

		bitmapData.copyChannel(bitmapData2, bitmapData2.rect, new Point(), BitmapDataChannel.ALPHA, BitmapDataChannel.ALPHA);

		// #if (!flash && !disable_cffi)
		// if (bitmapData.image.premultiplied) {
		//
		// Assert.equals (hex (0x22F7F7F7), hex (bitmapData.getPixel32 (0, 0)));
		//
		// } else
		// #end
		{
			Assert.equals(hex(0x22FFFFFF), hex(bitmapData.getPixel32(0, 0)));
		}

		var bitmapData = new BitmapData(100, 80, false, 0x00FF0000);

		bitmapData.copyChannel(bitmapData, new Rectangle(0, 0, 20, 20), new Point(10, 10), BitmapDataChannel.RED, BitmapDataChannel.BLUE);

		Assert.equals(hex(0xFFFF00FF), hex(bitmapData.getPixel32(10, 10)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(30, 30)));
	}

	public function test_copyPixels()
	{
		var bitmapData = new BitmapData(100, 100);
		var bitmapData2 = new BitmapData(100, 100, true, 0xFFFF0000);

		bitmapData.copyPixels(bitmapData2, bitmapData2.rect, new Point());

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(40, 40, false, 0x000000FF);
		var bitmapData2 = new BitmapData(80, 40, false, 0x0000CC44);

		bitmapData2.copyPixels(bitmapData, new Rectangle(0, 0, 20, 20), new Point(10, 10));

		Assert.equals(hex(0xFF00CC44), hex(bitmapData2.getPixel32(0, 0)));
		Assert.equals(hex(0xFF0000FF), hex(bitmapData2.getPixel32(10, 10)));
		Assert.equals(hex(0xFF00CC44), hex(bitmapData2.getPixel32(30, 30)));

		// what is copied into an image without transparency mixes with the color there, a part or the whole of it
		bitmapData = new BitmapData(4, 4, true, 0x80FF0000);
		bitmapData2 = new BitmapData(4, 4, false, 0x00FF00);
		bitmapData2.copyPixels(bitmapData, new Rectangle(0, 0, 2, 4), new Point());
		Assert.equals("FF807F00", hex(bitmapData2.getPixel32(1, 1)));
		Assert.equals("FF00FF00", hex(bitmapData2.getPixel32(2, 1)));

		bitmapData2 = new BitmapData(4, 4, false, 0x00FF00);
		bitmapData2.copyPixels(bitmapData, bitmapData.rect, new Point());
		Assert.equals("FF807F00", hex(bitmapData2.getPixel32(1, 1)));
	}

	public function test_dispose()
	{
		var bitmapData = new BitmapData(100, 100);
		bitmapData.dispose();

		#if flash
		try
		{
			bitmapData.width;
		}
		catch (e:Dynamic)
		{
			Assert.isTrue(true);
		}
		Assert.isTrue(true);
		#else
		Assert.equals(0, bitmapData.width);
		Assert.equals(0, bitmapData.height);
		#end
	}

	public function test_draw()
	{
		var bitmapData = new BitmapData(100, 100);
		var bitmapData2 = new BitmapData(100, 100, true, 0xFF0000FF);

		bitmapData.draw(bitmapData2);

		Assert.equals(hex(0xFF0000FF), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(100, 100);
		var bitmap = new Bitmap(new BitmapData(100, 100, true, 0xFF0000FF));

		bitmapData.draw(bitmap);

		Assert.equals(hex(0xFF0000FF), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(100, 100, true, 0);
		var bitmap = new Bitmap(new BitmapData(100, 100, true, 0xFF0000FF));
		bitmap.alpha = 0.5;

		bitmapData.draw(bitmap);

		Assert.equals(hex(0xFF0000FF), hex(bitmapData.getPixel32(0, 0)));

		var bitmapData = new BitmapData(100, 100, true, 0);
		var bitmap = new Bitmap(new BitmapData(100, 100, true, 0xFF0000FF));
		var colorTransform = new ColorTransform(1, 1, 1, 0.5);

		bitmapData.draw(bitmap, null, colorTransform);

		Assert.equals(hex(0x7F0000FF), hex(bitmapData.getPixel32(0, 0)));

		var sprite = new Sprite();
		sprite.graphics.beginFill(0xFFFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);

		bitmapData.draw(sprite);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(0, 0)));

		var sprite2 = new Sprite();
		sprite2.graphics.beginFill(0x00FF00);
		sprite2.graphics.drawRect(0, 0, 100, 100);

		sprite.x = 50;
		sprite.y = 50;
		sprite2.addChild(sprite);

		bitmapData.draw(sprite2);

		// TODO: Look into software renderer to find why alpha is off by one
		Assert.isTrue(hex(bitmapData.getPixel32(50, 50)) == hex(0xFFFF0000) || hex(bitmapData.getPixel32(50, 50)) == hex(0xFEFF0000));
	}

	#if flash
	@Ignored
	#end
	public function test_drawStencilOnlyForMasks()
	{
		#if !flash
		var sprite = new Sprite();
		var shape = new Shape();
		sprite.addChild(shape);

		Assert.isFalse(BitmapData.__requiresRTTDepthStencil(new BitmapData(1, 1)));
		Assert.isFalse(BitmapData.__requiresRTTDepthStencil(sprite));

		var container = new Sprite();
		var mask = new Shape();
		container.addChild(mask);
		sprite.addChild(container);
		shape.mask = mask;

		Assert.isTrue(BitmapData.__requiresRTTDepthStencil(sprite));
		Assert.isFalse(BitmapData.__requiresRTTDepthStencil(container));

		var button = new SimpleButton(new Shape());
		Assert.isFalse(BitmapData.__requiresRTTDepthStencil(button));

		button.upState = sprite;
		Assert.isTrue(BitmapData.__requiresRTTDepthStencil(button));
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_drawStencilForScrollRects()
	{
		#if !flash
		// A scissor test clips a scroll rect that lies straight; one that is turned, or in the plane of a 3D
		// object, takes the stencil. A 3D object's own scroll rect does not clip it
		var parent = new Sprite();
		var child = new Sprite();
		parent.addChild(child);
		child.scrollRect = new Rectangle(0, 0, 5, 5);

		Assert.isFalse(requiresStencil(parent));
		child.rotation = 30;
		Assert.isTrue(requiresStencil(parent));
		child.rotation = 0;
		Assert.isFalse(requiresStencil(parent));
		parent.rotationY = 30;
		Assert.isTrue(requiresStencil(parent));
		child.scrollRect = null;
		parent.scrollRect = new Rectangle(0, 0, 5, 5);
		Assert.isFalse(requiresStencil(parent));

		// so does the size of a tilemap
		var tilemapParent = new Sprite();
		tilemapParent.addChild(new Tilemap(5, 5));
		Assert.isFalse(requiresStencil(tilemapParent));
		tilemapParent.rotationY = 30;
		Assert.isTrue(requiresStencil(tilemapParent));
		#end
	}

	#if !flash
	private function requiresStencil(object:DisplayObject):Bool
	{
		// a draw updates its source first
		object.__update(false, true);
		return BitmapData.__requiresRTTDepthStencil(object);
	}
	#end

	#if !(js && html5 && openfl_power_of_two)
	@Ignored
	#end
	public function test_textureWithPowerOfTwo()
	{
		#if (js && html5 && openfl_power_of_two)
		// with this define, textures have sizes that are powers of two, and an image that has one is taken as it is
		var context = openfl.Lib.current.stage != null ? openfl.Lib.current.stage.context3D : null;
		if (context == null)
		{
			Assert.pass();
			return;
		}

		for (size in [[64, 32, 64, 32, 0], [65, 32, 128, 32, 1], [64, 33, 64, 64, 1]])
		{
			var bitmapData = new BitmapData(size[0], size[1], true, 0xFFFF0000);
			var image:Dynamic = bitmapData.image;
			var clone:Dynamic = image.clone;
			var clones = 0;
			image.clone = function():Dynamic
			{
				clones++;
				return Reflect.callMethod(image, clone, []);
			};
			bitmapData.getTexture(context);
			Assert.equals(size[4], clones, "clones of " + size);
			Assert.equals(size[2], @:privateAccess bitmapData.__textureWidth);
			Assert.equals(size[3], @:privateAccess bitmapData.__textureHeight);
			Assert.equals(size[0], bitmapData.width);
		}
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_drawWithCacheAsBitmapMatrix()
	{
		// cacheAsBitmapMatrix is how the bitmap is made, and not where it is drawn. AIR 32 gives the same for each.
		#if !flash
		for (matrix in [null, new Matrix(), new Matrix(2, 0, 0, 2), new Matrix(1, 0, 0, 1, 7, 3), new Matrix(0, 1, -1, 0), new Matrix(0.5, 0, 0, 2)])
		{
			var root = new Sprite();
			var holder = new Sprite();
			holder.x = 10;
			holder.y = 20;
			holder.scaleX = holder.scaleY = 0.25;
			root.addChild(holder);
			var shape = new Shape();
			shape.graphics.beginFill(0xFF0000);
			shape.graphics.drawRect(100, 40, 80, 80);
			shape.x = 20;
			shape.y = 8;
			shape.cacheAsBitmap = true;
			shape.cacheAsBitmapMatrix = matrix;
			holder.addChild(shape);

			// where it is made, and when it moves after that
			for (moved in [0, 4])
			{
				holder.x = 10 + moved;
				var bitmapData = new BitmapData(100, 100, true, 0);
				bitmapData.draw(root);
				Assert.equals(new Rectangle(40 + moved, 32, 20, 20).toString(), bitmapData.getColorBoundsRect(0xFF000000, 0, false).toString(),
					matrix + ", moved by " + moved);
				Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(50 + moved, 42)));
			}
		}
		#end
	}

	#if flash
	@Ignored
	#end
	public function test_drawFilteredTextFieldWithTextOffset()
	{
		#if !flash
		// SWF text keeps the offset of its text bounds in __offsetX and __offsetY: a text field drawn through
		// a cache bitmap, as with a filter, is drawn at the same place as without one
		var container = new Sprite();
		var textField = new openfl.text.TextField();
		textField.background = true;
		textField.backgroundColor = 0xFF0000;
		textField.width = 10;
		textField.height = 10;
		@:privateAccess textField.__offsetX = 20;
		@:privateAccess textField.__offsetY = 5;
		container.addChild(textField);

		var plain = new BitmapData(40, 20, true, 0);
		plain.draw(container);
		Assert.equals(hex(0xFFFF0000), hex(plain.getPixel32(25, 10)));
		Assert.equals(hex(0), hex(plain.getPixel32(5, 10)));

		textField.filters = [new GlowFilter(0, 0, 0, 0)];
		var filtered = new BitmapData(40, 20, true, 0);
		filtered.draw(container);
		Assert.equals(hex(0xFFFF0000), hex(filtered.getPixel32(25, 10)));
		Assert.equals(hex(0), hex(filtered.getPixel32(5, 10)));

		// also when it is scaled or rotated, by itself or by its parent
		var transforms = [new Matrix(2, 0, 0, 2), new Matrix(0.5, 0, 0, 3), new Matrix(0, 1, -1, 0, 40, 0), new Matrix(-1, 0, 0, 1, 60, 0), new Matrix(2, 0, 0, 2, 6, 9)];
		for (transform in transforms)
		{
			for (ofParent in [false, true])
			{
				container.transform.matrix = ofParent ? transform : new Matrix();
				textField.transform.matrix = ofParent ? new Matrix() : transform;

				function getBounds(filters:Array<openfl.filters.BitmapFilter>):String
				{
					textField.filters = filters;
					var root = new Sprite();
					root.addChild(container);
					var bitmapData = new BitmapData(80, 80, true, 0);
					bitmapData.draw(root);
					return bitmapData.getColorBoundsRect(0xFFFF0000, 0xFFFF0000, true).toString();
				}

				var expected = getBounds([]);
				Assert.notEquals(new Rectangle().toString(), expected);
				Assert.equals(expected, getBounds([new GlowFilter(0, 0, 0, 0)]), transform + (ofParent ? " of the parent" : ""));
			}
		}
		#end
	}

	public function test_drawInOwnSpace()
	{
		// the pixels of a drawn display object do not depend on its place in the display list
		var parent = new Sprite();
		parent.x = 37.3;
		var spinner = new Sprite();
		spinner.graphics.beginFill(0xFFCC00);
		spinner.graphics.drawCircle(0, 0, 35);
		spinner.graphics.endFill();
		parent.addChild(spinner);

		var first:String = null;
		for (rotation in [0, 17, 45, 133])
		{
			spinner.rotation = rotation;
			var bitmapData = new BitmapData(200, 200, true, 0);
			bitmapData.draw(spinner, new Matrix(2.4, 0, 0, 2.4, 100, 100), null, null, null, true);
			var pixels = bitmapData.getPixels(bitmapData.rect).toString();
			if (first == null) first = pixels;
			Assert.isTrue(pixels == first, "rotation " + rotation);
		}

		// a clipping layer of the parent's timeline is not the source's mask, and is not drawn
		var container = new Sprite();
		var masked = new Sprite();
		masked.graphics.beginFill(0xFF00FF00);
		masked.graphics.drawRect(0, 0, 40, 40);
		masked.graphics.endFill();
		var layer = new Sprite();
		layer.graphics.beginFill(0xFFFFFFFF);
		layer.graphics.drawRect(0, 0, 10, 10);
		layer.graphics.endFill();
		container.addChild(layer);
		container.addChild(masked);
		#if !flash
		// clippingLayer is set by the swf library, and Flash has no such property
		@:privateAccess masked.clippingLayer = layer;
		#end

		var bitmapData = new BitmapData(100, 100, true, 0);
		bitmapData.draw(masked);
		Assert.equals(hex(0xFF00FF00), hex(bitmapData.getPixel32(30, 30)));

		// AIR draws nothing for a source masked by a sprite that is not on the stage, as here, and Flash
		// has no clippingLayer, so this part runs on the other targets
		#if !flash
		// a mask set on the source itself still is
		var mask = new Sprite();
		mask.graphics.beginFill(0xFFFFFFFF);
		mask.graphics.drawRect(0, 0, 10, 10);
		mask.graphics.endFill();
		container.addChild(mask);
		@:privateAccess masked.clippingLayer = null;
		masked.mask = mask;
		var bitmapData = new BitmapData(100, 100, true, 0);
		bitmapData.draw(masked);
		Assert.equals(hex(0xFF00FF00), hex(bitmapData.getPixel32(5, 5)));
		Assert.equals(hex(0), hex(bitmapData.getPixel32(30, 30)));
		#end

		// nor does its own scale: a source scaled to 0, such as an empty progress bar, is drawn
		var bar = new Sprite();
		var fill = new Sprite();
		fill.graphics.beginFill(0xFF0000FF);
		fill.graphics.drawRect(0, 0, 40, 10);
		fill.graphics.endFill();
		bar.addChild(fill);
		parent.addChild(bar);
		for (scale in [[0.0, 1.0], [1.0, 0.0]])
		{
			bar.scaleX = scale[0];
			bar.scaleY = scale[1];
			var bitmapData = new BitmapData(50, 20, true, 0);
			bitmapData.draw(bar);
			Assert.equals(hex(0xFF0000FF), hex(bitmapData.getPixel32(30, 5)), "scale " + scale);
		}
	}

	public function test_drawWithoutTheColorTransformOfTheSource()
	{
		// AIR 32 gives these pixels: the color transform and the alpha of the source and of its parents do not
		// apply, also when a part of them is 0, while those of its children and the one given to draw() do
		var parent = new Sprite();
		parent.x = 3;
		var source = new Sprite();
		source.x = 7;
		parent.addChild(source);
		var changed = new Shape();
		changed.graphics.beginFill(0x4080C0);
		changed.graphics.drawRect(0, 0, 5, 5);
		changed.transform.colorTransform = new ColorTransform(0.5, 1, 1, 1);
		source.addChild(changed);
		var plain = new Shape();
		plain.graphics.beginFill(0x4080C0);
		plain.graphics.drawRect(5, 0, 5, 5);
		source.addChild(plain);

		function drawn(source:DisplayObject, colorTransform:ColorTransform = null, matrix:Matrix = null):String
		{
			var bitmapData = new BitmapData(20, 10, true, 0);
			bitmapData.draw(source, matrix, colorTransform);
			return [for (x in [1, 6, 12, 16]) hex(bitmapData.getPixel32(x, 1))].join(" ");
		}

		Assert.equals("FF2080C0 FF4080C0 00000000 00000000", drawn(source));
		source.transform.colorTransform = new ColorTransform(0, 0, 0, 1, 255);
		Assert.equals("FF2080C0 FF4080C0 00000000 00000000", drawn(source));
		// drawn as a child, it has its color transform
		Assert.equals("00000000 00000000 FFFF0000 FFFF0000", drawn(parent));

		parent.transform.colorTransform = new ColorTransform(0, 1, 1, 0.5);
		source.alpha = 0;
		Assert.equals("FF2080C0 FF4080C0 00000000 00000000", drawn(source));
		Assert.equals("FF2000C0 FF4000C0 00000000 00000000", drawn(source, new ColorTransform(1, 0, 1)));
		Assert.equals("FF20A0C0 FF40A0C0 00000000 00000000", drawn(source, new ColorTransform(1, 1, 1, 1, 0, 0x20)));
		Assert.equals("00000000 FF2000C0 FF4000C0 00000000", drawn(source, new ColorTransform(1, 0, 1), new Matrix(1, 0, 0, 1, 6, 0)));
		Assert.equals(0.0, source.alpha);

		source.alpha = 1;
		source.filters = [new GlowFilter(0, 0, 0, 0)];
		Assert.equals("FF2080C0 FF4080C0 00000000 00000000", drawn(source));
		source.filters = [];
		source.cacheAsBitmap = true;
		Assert.equals("FF2080C0 FF4080C0 00000000 00000000", drawn(source));

		var bitmap = new Bitmap(new BitmapData(5, 5, false, 0x4080C0));
		bitmap.transform.colorTransform = new ColorTransform(0, 0, 0, 0.5, 255);
		Assert.equals("FF4080C0 00000000 00000000 00000000", drawn(bitmap));
		bitmap.alpha = 0;
		Assert.equals("FF4080C0 00000000 00000000 00000000", drawn(bitmap));
	}

	public function test_drawAtTheSamePlaceWithAColorTransform()
	{
		// a color transform that changes nothing changes no pixel either, whatever the source and its place are
		var shape = new Sprite();
		shape.graphics.lineStyle(3, 0x00FF00);
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(-4, -3, 9, 8);

		var scrolled = new Sprite();
		scrolled.graphics.beginFill(0xFF0000);
		scrolled.graphics.drawRect(0, 0, 8, 8);
		scrolled.graphics.beginFill(0x00FF00);
		scrolled.graphics.drawRect(8, 0, 8, 8);
		scrolled.scrollRect = new Rectangle(6, 1, 6, 6);

		var bitmap = new Bitmap(new BitmapData(6, 5, false, 0x4080C0));

		var sources:Array<DisplayObject> = [shape, scrolled, bitmap];

		#if !flash
		// as SWF text, whose bounds do not begin at 0
		var textField = new openfl.text.TextField();
		textField.background = true;
		textField.width = 10;
		textField.height = 10;
		@:privateAccess textField.__offsetX = 5;
		@:privateAccess textField.__offsetY = 2;
		sources.push(textField);

		var tilemap = new Tilemap(6, 6, new openfl.display.Tileset(new BitmapData(4, 4, false, 0x4080C0)));
		@:privateAccess tilemap.__tileset.addRect(new Rectangle(0, 0, 4, 4));
		tilemap.addTile(new openfl.display.Tile(0, 1, 1));
		sources.push(tilemap);
		#end

		var parent = new Sprite();
		for (i in 0...sources.length)
		{
			var source = sources[i];
			source.x = 7;
			source.y = 5;
			parent.addChild(source);
			for (matrix in [null, new Matrix(1, 0, 0, 1, 5, 6), new Matrix(2, 0, 0, 2, 9, 9)])
			{
				var expected = new BitmapData(40, 40, true, 0);
				expected.draw(source, matrix);
				var bitmapData = new BitmapData(40, 40, true, 0);
				bitmapData.draw(source, matrix, new ColorTransform());
				Assert.isTrue(expected.getColorBoundsRect(0xFFFFFFFF, 0, false).width > 0);
				Assert.isTrue(expected.compare(bitmapData) == 0, "source " + i + ", matrix " + matrix);
			}
		}

		// AIR 32 draws what is in the scroll rect at 0, 0
		var bitmapData = new BitmapData(20, 20, true, 0);
		bitmapData.draw(scrolled, null, new ColorTransform(1, 1, 1, 1, 0, 0, 0x80));
		Assert.equals("FFFF0080 FF00FF80 FF00FF80 00000000", [for (x in [1, 2, 5, 6]) hex(bitmapData.getPixel32(x, 1))].join(" "));
	}

	public function test_drawFilteredWithAColorTransform()
	{
		// AIR 32 gives these pixels: a color transform changes the shadow too, and everything only once
		var parent = new Sprite();
		var shape = new Shape();
		shape.graphics.beginFill(0x4080C0);
		shape.graphics.drawRect(4, 4, 5, 5);
		shape.filters = [new DropShadowFilter(3, 0, 0x00FF00, 1, 0, 0, 1, 1)];
		parent.addChild(shape);
		var half = new ColorTransform(0.5, 0.5, 0.5);

		function drawn(source:DisplayObject, colorTransform:ColorTransform = null, clipRect:Rectangle = null):String
		{
			var bitmapData = new BitmapData(20, 20, true, 0);
			bitmapData.draw(source, null, colorTransform, null, clipRect);
			return [for (x in [3, 4, 8, 9, 11, 12]) hex(bitmapData.getPixel32(x, 6))].join(" ");
		}

		Assert.equals("00000000 FF4080C0 FF4080C0 FF00FF00 FF00FF00 00000000", drawn(parent));
		Assert.equals("00000000 FF204060 FF204060 FF007F00 FF007F00 00000000", drawn(shape, half));
		Assert.equals("00000000 00000000 FF204060 FF007F00 00000000 00000000", drawn(shape, half, new Rectangle(6, 5, 4, 2)));
		Assert.equals("00000000 00000000 00000000 00000000 00000000 00000000", drawn(shape, half, new Rectangle(30, 5, 4, 2)));
		shape.transform.colorTransform = half;
		Assert.equals("00000000 FF204060 FF204060 FF007F00 FF007F00 00000000", drawn(parent));
		Assert.equals("00000000 FF4080C0 FF4080C0 FF00FF00 FF00FF00 00000000", drawn(shape));
		Assert.equals("00000000 FF204060 FF204060 FF007F00 FF007F00 00000000", drawn(shape, half));
	}

	#if flash
	@Ignored
	#end
	public function test_shaderFilterCacheSize()
	{
		#if !flash
		// a shader is given the size of its texture, so the texture is as large as what is drawn
		var parent = new Sprite();
		var filtered = new Sprite();
		var child = new Shape();
		child.graphics.beginFill(0xFF0000);
		child.graphics.drawRect(0, 0, 10, 10);
		filtered.addChild(child);
		filtered.filters = [new ShaderFilter(new Shader())];
		parent.addChild(filtered);

		var bitmapData = new BitmapData(64, 64, true, 0);
		bitmapData.draw(parent);
		Assert.equals(11, filtered.__cacheBitmapData.width);

		// the child of the filtered object grows, then shrinks
		child.scaleX = child.scaleY = 3;
		bitmapData.draw(parent);
		Assert.equals(31, filtered.__cacheBitmapData.width);
		Assert.equals(31, filtered.__cacheBitmapData.height);

		child.scaleX = child.scaleY = 2;
		bitmapData.draw(parent);
		Assert.equals(21, filtered.__cacheBitmapData.width);

		// and the texture is kept while the size is
		var cache = filtered.__cacheBitmapData;
		child.alpha = 0.5;
		bitmapData.draw(parent);
		Assert.isTrue(filtered.__cacheBitmapData == cache);
		#end
	}

	public function test_drawFilteredChildAtTheMatrixScale()
	{
		// as in Flash, a filtered object is cached at the scale it is drawn at, not cached and then stretched
		var square = new Shape();
		square.graphics.beginFill(0xFF0000);
		square.graphics.drawRect(0, 0, 10, 10);
		square.filters = [new GlowFilter(0x0000FF, 0, 2, 2)];
		var container = new Sprite();
		container.addChild(square);

		var bitmapData = new BitmapData(64, 64, true, 0);
		bitmapData.draw(container, new Matrix(4, 0, 0, 4, 8, 8), null, null, null, true);

		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(46, 20)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(47, 20)));
		Assert.equals(hex(0), hex(bitmapData.getPixel32(48, 20)));
		Assert.equals(hex(0xFFFF0000), hex(bitmapData.getPixel32(20, 47)));
		Assert.equals(hex(0), hex(bitmapData.getPixel32(20, 48)));

		#if !flash
		// a scaled stage scales the filters too, so what it shows is cached at the size it has on the stage
		var renderer = @:privateAccess new openfl.display.DisplayObjectRenderer();
		@:privateAccess renderer.__worldTransform = new Matrix(2, 0, 0, 2);
		Assert.isTrue(@:privateAccess renderer.__getCacheBitmapMatrix(square) == square.__renderTransform);
		@:privateAccess renderer.__cacheBitmapsAtDrawScale = true;
		Assert.equals(2 * square.__renderTransform.a, @:privateAccess renderer.__getCacheBitmapMatrix(square).a);
		#end
	}

	#if neko
	@Ignored
	#end
	public function test_drawWithQuality()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(1, 1);
		#if !neko
		var exists = bitmapData.drawWithQuality;
		Assert.notNull(exists);
		#end
	}

	public function test_encode()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.encode;

		Assert.notNull(exists);
	}

	public function test_copyPixels_alphaPoint()
	{
		// The fraction of the point is cut in AIR 32, while the corner of the rect is rounded
		var source = new BitmapData(6, 1, true, 0xFFFF0000);
		var alpha = new BitmapData(6, 1, true, 0);
		for (i in 0...6) alpha.setPixel32(i, 0, (0x20 * (i + 1)) << 24);

		for (item in [[0.4, 0], [0.5, 0], [0.6, 0], [1.4, 1], [1.5, 1], [1.6, 1], [-0.6, 0]])
		{
			var bitmapData = new BitmapData(6, 1, true, 0);
			bitmapData.copyPixels(source, new Rectangle(0, 0, 2, 1), new Point(), alpha, new Point(item[0], 0));
			for (x in 0...2)
			{
				var expected = 0x20 * (x + 1 + Std.int(item[1]));
				Assert.isTrue(Math.abs((bitmapData.getPixel32(x, 0) >>> 24) - expected) <= 1, "for " + item[0] + " at " + x);
			}
		}
	}

	public function test_fillRect()
	{
		var bitmapData = new BitmapData(100, 100);
		bitmapData.fillRect(bitmapData.rect, 0xFFCC8833);

		var pixel = bitmapData.getPixel32(1, 1);
		Assert.equals(StringTools.hex(0xFFCC8833), StringTools.hex(pixel));

		var bitmapData = new BitmapData(100, 100);
		bitmapData.fillRect(new Rectangle(99, 99), 0xFFCC8833);

		var pixel = bitmapData.getPixel32(99, 99);
		Assert.equals(StringTools.hex(0xFFFFFFFF), StringTools.hex(pixel));

		var bitmapData = new BitmapData(100, 100, false);
		bitmapData.fillRect(bitmapData.rect, 0x00CC8833);

		var pixel = bitmapData.getPixel32(0, 0);
		Assert.equals(StringTools.hex(0xFFCC8833), StringTools.hex(pixel));
	}

	public function test_floodFill()
	{
		var bitmapData = new BitmapData(3, 3, true, 0xFF000000);
		bitmapData.setPixel32(1, 1, 0xFF112233);

		// a pixel that has none of its color beside it
		bitmapData.floodFill(1, 1, 0xFF445566);
		Assert.equals("ff000000 ff000000 ff000000\nff000000 ff445566 ff000000\nff000000 ff000000 ff000000", getColors(bitmapData));

		bitmapData.floodFill(2, 0, 0xFFFF0000);
		Assert.equals("ffff0000 ffff0000 ffff0000\nffff0000 ff445566 ffff0000\nffff0000 ffff0000 ffff0000", getColors(bitmapData));

		// outside of the image
		bitmapData.floodFill(-1, 0, 0xFF00FF00);
		bitmapData.floodFill(0, 3, 0xFF00FF00);
		Assert.equals("ffff0000 ffff0000 ffff0000\nffff0000 ff445566 ffff0000\nffff0000 ffff0000 ffff0000", getColors(bitmapData));
	}

	private static function getFilterRect(filter:BitmapFilter, x:Float = 15, y:Float = 15, width:Float = 6, height:Float = 6):String
	{
		var rect = new BitmapData(40, 40, true, 0).generateFilterRect(new Rectangle(x, y, width, height), filter);
		return rect.left + " " + rect.top + " " + rect.right + " " + rect.bottom;
	}

	public function test_draw_clipRectIsWholePixels()
	{
		var bitmapData = new BitmapData(40, 40, true, 0xFF402010);

		for (source in ([bitmapData, new Bitmap(bitmapData)] : Array<IBitmapDrawable>))
		{
			// each edge goes to the nearest pixel, and from the middle to the even one
			Assert.equals("10 10 18 18", getDrawn(source, new Rectangle(10, 10, 8.5, 8.5)));
			Assert.equals("10 11 18 19", getDrawn(source, new Rectangle(10.4, 10.6, 8, 8)));
			Assert.equals("10 10 18 18", getDrawn(source, new Rectangle(9.5, 10.5, 8, 8)));
			Assert.equals("10 10 18 18", getDrawn(source, new Rectangle(10, 10, 7.5, 7.6)));
			Assert.equals("0 2 2 8", getDrawn(source, new Rectangle(-3.5, 2.5, 5, 5)));
			Assert.equals("10 10 11 15", getDrawn(source, new Rectangle(10, 10, 0.6, 5)));
			// nothing is left of these
			Assert.equals("0 0 0 0", getDrawn(source, new Rectangle(10, 10, 0.4, 5)));
			Assert.equals("0 0 0 0", getDrawn(source, new Rectangle(10, 10, -5, 5)));
			Assert.equals("0 0 0 0", getDrawn(source, new Rectangle()));
		}
	}

	private static function getDrawn(source:IBitmapDrawable, clipRect:Rectangle):String
	{
		var bitmapData = new BitmapData(40, 40, true, 0);
		bitmapData.draw(source, null, null, null, clipRect);
		var bounds = bitmapData.getColorBoundsRect(0xFFFFFFFF, 0, false);
		// and what is drawn is drawn in full
		var full = bitmapData.getColorBoundsRect(0xFF000000, 0xFF000000, true);
		Assert.isTrue(bounds.equals(full), clipRect + " " + bounds + " " + full);
		return bounds.left + " " + bounds.top + " " + bounds.right + " " + bounds.bottom;
	}

	public function test_generateFilterRect()
	{
		Assert.equals("15 15 21 21", getFilterRect(new ColorMatrixFilter()));

		// how far a blur goes, for the sizes 0 to 9
		var blurs = [
			[1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5],
			[2, 1, 1, 2, 3, 4, 5, 7, 8, 9, 10],
			[3, 2, 2, 3, 4, 6, 7, 8, 10, 11, 12],
			[4, 2, 2, 3, 5, 6, 8, 10, 11, 13, 14],
			[5, 2, 2, 4, 6, 7, 9, 11, 13, 14, 16],
			[6, 2, 2, 4, 6, 8, 10, 12, 14, 15, 17],
			[7, 2, 2, 4, 6, 8, 10, 12, 14, 16, 18],
			[8, 2, 2, 4, 7, 9, 11, 13, 15, 17, 19],
			[9, 2, 2, 5, 7, 9, 11, 13, 16, 18, 20],
			[10, 3, 3, 5, 7, 9, 12, 14, 16, 19, 21],
			[11, 3, 3, 5, 8, 10, 13, 15, 18, 20, 23],
			[12, 3, 3, 6, 9, 12, 15, 18, 21, 24, 27],
			[13, 3, 3, 6, 9, 12, 15, 18, 21, 24, 27],
			[14, 4, 4, 7, 11, 14, 18, 21, 25, 28, 32],
			[15, 4, 4, 7, 11, 14, 18, 21, 25, 28, 32]
		];
		var glows = [
			[1, 1, 1, 2, 2, 2, 3, 4, 4, 4, 5],
			[2, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10],
			[3, 2, 2, 3, 5, 6, 7, 9, 10, 11, 13],
			[4, 2, 2, 4, 5, 7, 8, 10, 11, 13, 14],
			[5, 2, 2, 4, 6, 8, 9, 11, 13, 14, 16],
			[6, 2, 2, 4, 6, 8, 10, 12, 14, 16, 18],
			[7, 2, 2, 4, 6, 8, 10, 12, 14, 16, 18],
			[8, 3, 3, 5, 7, 9, 11, 13, 15, 17, 19],
			[9, 3, 3, 5, 7, 9, 12, 14, 16, 18, 20],
			[10, 3, 3, 5, 7, 10, 12, 14, 17, 19, 21],
			[11, 3, 3, 6, 8, 10, 13, 16, 18, 20, 23],
			[12, 4, 4, 6, 10, 12, 16, 18, 22, 24, 28],
			[13, 4, 4, 6, 10, 12, 16, 18, 22, 24, 28],
			[14, 4, 4, 8, 11, 14, 18, 22, 25, 28, 32],
			[15, 4, 4, 8, 11, 14, 18, 22, 25, 28, 32]
		];

		for (i in 0...15)
		{
			for (j in 0...10)
			{
				var reach = blurs[i][j + 1];
				Assert.equals((15 - reach) + " " + (15 - reach) + " " + (21 + reach) + " " + (21 + reach),
					getFilterRect(new BlurFilter(j, j, blurs[i][0])));
				reach = glows[i][j + 1];
				Assert.equals((15 - reach) + " " + (15 - reach) + " " + (21 + reach) + " " + (21 + reach),
					getFilterRect(new GlowFilter(0, 1, j, j, 1, glows[i][0])));
			}
		}

		Assert.equals("15 15 21 21", getFilterRect(new BlurFilter(4, 4, 0)));
		Assert.equals("14 14 22 22", getFilterRect(new BlurFilter(2.25, 2.25, 1)));
		Assert.equals("13 13 23 23", getFilterRect(new BlurFilter(2.5, 2.5, 1)));
		Assert.equals("11 13 25 23", getFilterRect(new BlurFilter(8, 3, 1)));

		Assert.equals("14 14 22 22", getFilterRect(new ConvolutionFilter(3, 3, [0, 1, 0, 1, 1, 1, 0, 1, 0])));
		Assert.equals("14 13 22 23", getFilterRect(new ConvolutionFilter(2, 5, [0, 1, 0, 1, 1, 1, 0, 1, 0, 1])));
		Assert.equals("15 14 21 22", getFilterRect(new DisplacementMapFilter(new BitmapData(4, 4), new Point(), 1, 1, 2, 2.1)));
		Assert.equals("11 14 25 22", getFilterRect(new DisplacementMapFilter(new BitmapData(4, 4), new Point(), 1, 1, 10, -3)));
		// what counts is the color of the map that is furthest from the middle
		var map = new BitmapData(4, 4, false, 0xA08040);
		Assert.equals("7 15 29 21", getFilterRect(new DisplacementMapFilter(map, new Point(), 1, 2, 64, 64)));
		map.setPixel(3, 2, 0x10A040);
		Assert.equals("0 7 40 29", getFilterRect(new DisplacementMapFilter(map, new Point(), 1, 2, 64, 64)));
	}

	public function test_generateFilterRect_shadow()
	{
		// what moves is the shadow, and the object stays
		Assert.equals("15 15 25 25", getFilterRect(new DropShadowFilter(4, 45, 0, 1, 4, 4)));
		Assert.equals("15 13 27 23", getFilterRect(new DropShadowFilter(4, 0, 0, 1, 4, 4)));
		Assert.equals("9 13 21 23", getFilterRect(new DropShadowFilter(-4, 0, 0, 1, 4, 4)));
		Assert.equals("9 11 21 21", getFilterRect(new DropShadowFilter(4, 200, 0, 1, 4, 4)));
		Assert.equals("14 15 22 24", getFilterRect(new DropShadowFilter(2, 90, 0, 1, 0, 0)));
		Assert.equals("15 15 25 24", getFilterRect(new DropShadowFilter(4, 30, 0, 1, 0, 0)));
		Assert.equals("12 15 21 25", getFilterRect(new DropShadowFilter(4, 120, 0, 1, 0, 0)));
		Assert.equals("15 15 25 25", getFilterRect(new GradientGlowFilter(4, 45, [0], [1], [0], 4, 4, 1, 1, BitmapFilterType.OUTER)));

		// a bevel goes to both sides
		Assert.equals("11 11 25 25", getFilterRect(new BevelFilter(4, 45, 0, 1, 0, 1, 4, 4)));
		Assert.equals("9 13 27 23", getFilterRect(new BevelFilter(4, 0, 0, 1, 0, 1, 4, 4)));
		Assert.equals("9 11 27 25", getFilterRect(new BevelFilter(4, 200, 0, 1, 0, 1, 4, 4)));
		Assert.equals("11 11 25 25", getFilterRect(new GradientBevelFilter(4, 45, [0], [1], [0], 4, 4, 1, 1, BitmapFilterType.OUTER)));
	}

	public function test_generateFilterRect_edges()
	{
		// only what lies in the image counts, and some filters draw nothing outside of it
		Assert.equals("-2 -2 42 42", getFilterRect(new BlurFilter(4, 4, 1), 0, 0, 40, 40));
		Assert.equals("-2 -2 42 42", getFilterRect(new BlurFilter(4, 4, 1), -5, -5, 50, 50));
		Assert.equals("-1 -1 41 41", getFilterRect(new ConvolutionFilter(3, 3, [0, 1, 0, 1, 1, 1, 0, 1, 0]), 0, 0, 40, 40));
		Assert.equals("0 0 40 40", getFilterRect(new ColorMatrixFilter(), -5, -5, 50, 50));
		Assert.equals("0 0 40 40", getFilterRect(new DisplacementMapFilter(new BitmapData(4, 4), new Point(), 1, 1, 10, 20), 0, 0, 40, 40));
		Assert.equals("-4 -9 44 49", getFilterRect(new DisplacementMapFilter(new BitmapData(4, 4), new Point(), 1, 1, 10, 20, "color"), 0, 0, 40, 40));
		Assert.equals("0 0 40 40", getFilterRect(new GlowFilter(0, 1, 4, 4, 1, 1, true), 0, 0, 40, 40));
		Assert.equals("0 0 40 40", getFilterRect(new DropShadowFilter(4, 45, 0, 1, 4, 4, 1, 1, true), 0, 0, 40, 40));
		Assert.equals("0 0 40 40", getFilterRect(new BevelFilter(4, 45, 0, 1, 0, 1, 4, 4, 1, 1, BitmapFilterType.INNER), 0, 0, 40, 40));
		Assert.equals("-4 -4 44 44", getFilterRect(new BevelFilter(4, 45, 0, 1, 0, 1, 4, 4, 1, 1, BitmapFilterType.FULL), 0, 0, 40, 40));

		// whole pixels
		Assert.equals("1 2 5 5", getFilterRect(new ColorMatrixFilter(), 1.4, 1.6, 3.5, 3.4));
		Assert.equals("-1 0 7 7", getFilterRect(new BlurFilter(4, 4, 1), 1.4, 1.6, 3.5, 3.4));
	}

	public function test_getColorBoundsRect()
	{
		var bounds = function(transparent:Bool, mask:Int, color:Int, findColor:Bool):String
		{
			var bitmapData = new BitmapData(20, 10, transparent, 0xFF000000);
			bitmapData.fillRect(new Rectangle(5, 4, 3, 2), 0xFF102030);
			bitmapData.fillRect(new Rectangle(9, 6, 2, 1), 0x80FF0000);
			bitmapData.setPixel32(1, 8, 0);
			return bitmapData.getColorBoundsRect(mask, color, findColor).toString();
		}
		var everything = "(x=0, y=0, w=20, h=10)";
		var nothing = "(x=0, y=0, w=0, h=0)";

		Assert.equals("(x=5, y=4, w=3, h=2)", bounds(true, 0xFFFFFFFF, 0xFF102030, true));
		Assert.equals("(x=1, y=4, w=10, h=5)", bounds(true, 0xFFFFFFFF, 0xFF000000, false));
		Assert.equals("(x=9, y=6, w=2, h=1)", bounds(true, 0xFF000000, 0x80000000, true));
		Assert.equals("(x=5, y=4, w=6, h=3)", bounds(true, 0xFFFFFF, 0, false));
		Assert.equals(nothing, bounds(true, 0xFFFFFF, 0xFF102030, true));

		// With transparency, a color without alpha is an empty pixel, whatever else it says
		Assert.equals("(x=1, y=8, w=1, h=1)", bounds(true, 0xFFFFFFFF, 0x102030, true));
		Assert.equals(everything, bounds(true, 0xFFFFFF, 0x102030, true));
		Assert.equals(everything, bounds(true, 0, 1, true));
		Assert.equals(nothing, bounds(true, 0, 1, false));

		// Without it, alpha does not count
		Assert.equals("(x=5, y=4, w=3, h=2)", bounds(false, 0xFFFFFFFF, 0x102030, true));
		Assert.equals("(x=5, y=4, w=3, h=2)", bounds(false, 0xFFFFFF, 0xFF102030, true));
		Assert.equals("(x=5, y=4, w=6, h=3)", bounds(false, 0xFFFFFF, 0, false));
		Assert.equals(nothing, bounds(false, 0, 1, true));
	}


	public function test_getPixel()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.getPixel;

		Assert.notNull(exists);
	}

	public function test_getPixel32()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.getPixel32;

		Assert.notNull(exists);
	}

	public function test_getPixels()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(1, 1);
		var exists = bitmapData.getPixels;

		Assert.notNull(exists);
	}

	public function test_getVector()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.getVector;

		Assert.notNull(exists);
	}

	// The columns and rows of the pixels that are not black
	private static function getChanged(bitmapData:BitmapData):String
	{
		var left = 99;
		var top = 99;
		var right = 0;
		var bottom = 0;

		for (y in 0...bitmapData.height)
		{
			for (x in 0...bitmapData.width)
			{
				if (bitmapData.getPixel(x, y) != 0)
				{
					if (x < left) left = x;
					if (y < top) top = y;
					if (x + 1 > right) right = x + 1;
					if (y + 1 > bottom) bottom = y + 1;
				}
			}
		}

		return right == 0 ? "" : left + "-" + right + " " + top + "-" + bottom;
	}

	private static function getFilled(x:Float, width:Float):String
	{
		var bitmapData = new BitmapData(6, 2, false, 0);
		bitmapData.fillRect(new Rectangle(x, 0, width, 2), 0xFFFFFF);
		return getChanged(bitmapData).split(" ")[0];
	}

	public function test_fractions()
	{
		// each edge goes to the nearest pixel, and from the middle to the even one
		Assert.equals("0-2", getFilled(-0.6, 2.5));
		Assert.equals("0-2", getFilled(0.4, 1.5));
		Assert.equals("0-2", getFilled(0.5, 1));
		Assert.equals("1-2", getFilled(0.6, 1));
		Assert.equals("1-3", getFilled(0.6, 2.5));
		Assert.equals("", getFilled(0.6, 0.6));
		Assert.equals("", getFilled(1.5, 1));
		Assert.equals("2-3", getFilled(1.5, 1.5));
		Assert.equals("2-4", getFilled(2.5, 1));
		Assert.equals("2-3", getFilled(2.5, 0.4));

		var rect = new Rectangle(0.6, 0.4, 1.6, 1.4);
		var source = new BitmapData(6, 6, true, 0xFF010101);
		var bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.setVector(rect, source.getVector(source.rect));
		Assert.equals("1-2 0-2", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		var pixels = source.getPixels(source.rect);
		pixels.position = 0;
		bitmapData.setPixels(rect, pixels);
		Assert.equals("1-2 0-2", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.colorTransform(rect, new ColorTransform(1, 1, 1, 1, 1, 1, 1));
		Assert.equals("1-2 0-2", getChanged(bitmapData));
		Assert.equals(1, bitmapData.getVector(new Rectangle(0, 0, 1.4, 1.4)).length);
		Assert.equals(4, bitmapData.getVector(new Rectangle(0, 0, 1.5, 1.5)).length);
		Assert.equals(4, bitmapData.getVector(new Rectangle(0.5, 0.5, 1.4, 1.4)).length);

		// a point loses its fraction
		var point = new Point(1.6, 1.5);
		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.copyPixels(source, rect, point);
		Assert.equals("1-2 1-3", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.copyChannel(source, rect, point, BitmapDataChannel.RED, BitmapDataChannel.RED);
		Assert.equals("1-2 1-3", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.merge(source, rect, point, 256, 256, 256, 256);
		Assert.equals("1-2 1-3", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.threshold(source, rect, point, ">=", 0, 0xFF020202);
		Assert.equals("1-2 1-3", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.paletteMap(source, rect, point);
		Assert.equals("1-2 1-3", getChanged(bitmapData));

		bitmapData = new BitmapData(6, 6, true, 0xFF000000);
		bitmapData.applyFilter(source, rect, point, new ColorMatrixFilter());
		Assert.equals("1-2 1-3", getChanged(bitmapData));
	}

	private static function getCopied(rect:Rectangle, point:Point, paletteMap:Bool):String
	{
		var source = new BitmapData(5, 4, true, 0xFF000000);

		for (y in 0...4)
		{
			for (x in 0...5)
			{
				source.setPixel(x, y, 0x80 + y * 16 + x);
			}
		}

		var bitmapData = new BitmapData(5, 4, true, 0xFF000000);

		if (paletteMap)
		{
			bitmapData.paletteMap(source, rect, point);
		}
		else
		{
			bitmapData.copyChannel(source, rect, point, BitmapDataChannel.BLUE, BitmapDataChannel.BLUE);
		}

		return StringTools.replace(StringTools.replace(StringTools.replace(getColors(bitmapData), "ff0000", ""), "\n", "/"), "00", "0");
	}

	public function test_colorWithoutAlpha()
	{
		// a pixel without alpha has no color either, however it is set
		var color = 0x00112233;
		var point = new Point();
		var clear = new BitmapData(1, 1, true, color);
		Assert.equals(0, clear.getPixel32(0, 0), "constructor");

		function check(name:String, change:BitmapData->Void)
		{
			var bitmapData = new BitmapData(1, 1, true, 0xFF445566);
			change(bitmapData);
			Assert.equals(0, bitmapData.getPixel32(0, 0), name + ": " + StringTools.hex(bitmapData.getPixel32(0, 0), 8));
			Assert.equals(0, bitmapData.getPixel(0, 0), name);
			Assert.equals(0, bitmapData.getVector(bitmapData.rect)[0], name);
			// nor does it come back with the alpha
			bitmapData.copyChannel(new BitmapData(1, 1, true, 0xFF000000), bitmapData.rect, point, BitmapDataChannel.ALPHA, BitmapDataChannel.ALPHA);
			Assert.equals(0xFF000000, bitmapData.getPixel32(0, 0), name + " with alpha again: " + StringTools.hex(bitmapData.getPixel32(0, 0), 8));
		}

		check("setPixel32", function(bitmapData) bitmapData.setPixel32(0, 0, color));
		check("setPixels", function(bitmapData)
		{
			var bytes = new ByteArray();
			bytes.writeUnsignedInt(color);
			bytes.position = 0;
			bitmapData.setPixels(bitmapData.rect, bytes);
		});
		check("setVector", function(bitmapData)
		{
			var vector = new Vector<UInt>(1);
			vector[0] = color;
			bitmapData.setVector(bitmapData.rect, vector);
		});
		check("fillRect", function(bitmapData) bitmapData.fillRect(bitmapData.rect, color));
		check("floodFill", function(bitmapData) bitmapData.floodFill(0, 0, color));
		check("threshold", function(bitmapData) bitmapData.threshold(bitmapData, bitmapData.rect, point, "==", 0xFF445566, color));
		check("colorTransform", function(bitmapData) bitmapData.colorTransform(bitmapData.rect, new ColorTransform(1, 1, 1, 0)));
		check("copyChannel", function(bitmapData)
		{
			bitmapData.copyChannel(clear, bitmapData.rect, point, BitmapDataChannel.ALPHA, BitmapDataChannel.ALPHA);
		});
		check("copyPixels", function(bitmapData) bitmapData.copyPixels(clear, bitmapData.rect, point));
		check("applyFilter", function(bitmapData)
		{
			var matrix:Array<Float> = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0];
			bitmapData.applyFilter(bitmapData, bitmapData.rect, point, new ColorMatrixFilter(matrix));
		});
		check("paletteMap", function(bitmapData)
		{
			var none = [for (i in 0...256) 0];
			bitmapData.paletteMap(new BitmapData(1, 1, false, color), bitmapData.rect, point, null, null, null, none);
		});
		check("merge", function(bitmapData) bitmapData.merge(clear, bitmapData.rect, point, 256, 256, 256, 256));

		// what has no alpha takes no color
		var bitmapData = new BitmapData(1, 1, true, 0);
		bitmapData.setPixel(0, 0, 0x112233);
		Assert.equals(0, bitmapData.getPixel32(0, 0), "setPixel");
		bitmapData.copyChannel(new BitmapData(1, 1, true, 0xFFFF0000), bitmapData.rect, point, BitmapDataChannel.RED, BitmapDataChannel.RED);
		Assert.equals(0, bitmapData.getPixel32(0, 0), "red of copyChannel");
		bitmapData.colorTransform(bitmapData.rect, new ColorTransform(1, 1, 1, 1, 255));
		Assert.equals(0, bitmapData.getPixel32(0, 0), "red of colorTransform");
		bitmapData.colorTransform(bitmapData.rect, new ColorTransform(1, 1, 1, 1, 100, 0, 0, 255));
		Assert.equals(0, bitmapData.getPixel32(0, 0), "red and alpha of colorTransform");
	}

	public function test_outside()
	{
		// only the pixels that both images have are copied
		for (paletteMap in [false, true])
		{
			Assert.equals("0 0 0 0 0/0 0 0 0 0/92 93 0 0 0/a2 a3 0 0 0", getCopied(new Rectangle(1, 1, 3, 2), new Point(-1.5, 2.25), paletteMap));
			Assert.equals("0 0 0 0 0/0 80 81 82 0/0 90 91 92 0/0 a0 a1 a2 0", getCopied(new Rectangle(-1, -1, 4, 4), new Point(), paletteMap));
			Assert.equals("0 0 0 0 0/0 0 80 81 82/0 0 90 91 92/0 0 a0 a1 a2", getCopied(new Rectangle(0, 0, 9, 9), new Point(2, 1), paletteMap));
			Assert.equals("0 0 0 0 0/0 0 0 0 0/0 0 0 0 0/0 0 0 0 0", getCopied(new Rectangle(2, 1, 2, 2), new Point(-3, 0), paletteMap));
			Assert.equals("0 0 0 0 0/0 0 0 80 0/0 0 0 90 0/0 0 0 0 0", getCopied(new Rectangle(-2, 0, 3, 2), new Point(1, 1), paletteMap));
		}
	}

	public function test_copyChannel_unknown()
	{
		var bitmapData = new BitmapData(2, 1, true, 0xFF102030);
		var source = new BitmapData(2, 1, true, 0xFF405060);

		// there is nothing in a channel that is none
		bitmapData.copyChannel(source, source.rect, new Point(), 0, BitmapDataChannel.RED);
		Assert.equals("ff002030 ff002030", getColors(bitmapData));

		bitmapData.copyChannel(source, source.rect, new Point(), 3, BitmapDataChannel.GREEN);
		Assert.equals("ff000030 ff000030", getColors(bitmapData));

		// and nothing goes into one
		bitmapData.copyChannel(source, source.rect, new Point(), BitmapDataChannel.RED, 0);
		Assert.equals("ff000030 ff000030", getColors(bitmapData));
	}

	private static function getHistogram(bitmapData:BitmapData, rect:Rectangle = null):String
	{
		var histogram = bitmapData.histogram(rect);
		var counts:Array<String> = [];

		for (i in 0...4)
		{
			for (j in 0...256)
			{
				if (histogram[i][j] != 0) counts.push(i + ":" + j + "=" + histogram[i][j]);
			}
		}

		return counts.join(" ");
	}

	public function test_histogram()
	{
		var bitmapData = new BitmapData(3, 2, true, 0xFF102030);
		bitmapData.setPixel32(0, 0, 0xFF405060);

		// red, green, blue and alpha
		Assert.equals("0:16=5 0:64=1 1:32=5 1:80=1 2:48=5 2:96=1 3:255=6", getHistogram(bitmapData));
		Assert.equals("0:16=1 0:64=1 1:32=1 1:80=1 2:48=1 2:96=1 3:255=2", getHistogram(bitmapData, new Rectangle(0, 0, 2, 1)));
		Assert.equals("", getHistogram(bitmapData, new Rectangle(5, 5, 2, 1)));
	}

	public function test_hitTest_fractions()
	{
		// The sides of a rect are rounded to the nearest pixel
		var bitmapData = new BitmapData(4, 4, true, 0);
		bitmapData.setPixel32(2, 2, 0xFFFFFFFF);
		var rects = [
			new Rectangle(0, 0, 2.4, 2.4), new Rectangle(0, 0, 2.6, 2.6), new Rectangle(2.4, 2.4, 1, 1), new Rectangle(2.6, 2.6, 1, 1),
			new Rectangle(0.4, 0.4, 2, 2), new Rectangle(0.6, 0.6, 2, 2)
		];
		Assert.same([false, true, true, false, false, true], [for (rect in rects) bitmapData.hitTest(new Point(), 1, rect)]);
	}

	public function test_hitTest()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(1, 1);
		var exists = bitmapData.hitTest;

		Assert.notNull(exists);
	}

	private function hex(value:Int):String
	{
		return StringTools.hex(value, 8);
	}

	public function test_lock()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.lock;

		Assert.notNull(exists);
	}

	public function test_merge()
	{
		var color = 0xFF000000;
		var color2 = 0xFFFF0000;

		var bitmapData = new BitmapData(100, 100, true, color);
		var sourceBitmapData = new BitmapData(100, 100, true, color2);

		bitmapData.merge(sourceBitmapData, sourceBitmapData.rect, new Point(), 256, 256, 256, 256);

		var pixel = bitmapData.getPixel32(1, 1);
		Assert.equals(StringTools.hex(0xFFFF0000), StringTools.hex(pixel));
	}

	// The pixels of each row in hexadecimal digits
	private static function getColors(bitmapData:BitmapData):String
	{
		var rows:Array<String> = [];

		for (y in 0...bitmapData.height)
		{
			var colors:Array<String> = [];

			for (x in 0...bitmapData.width)
			{
				colors.push(StringTools.hex(bitmapData.getPixel32(x, y), 8).toLowerCase());
			}

			rows.push(colors.join(" "));
		}

		return rows.join("\n");
	}

	private static function getNoise(randomSeed:Int, low:Int = 0, high:Int = 255, channelOptions:Int = 7, grayScale:Bool = false, transparent:Bool = true):String
	{
		var bitmapData = new BitmapData(4, 1, transparent, 0);
		bitmapData.noise(randomSeed, low, high, channelOptions, grayScale);
		return getColors(bitmapData);
	}

	public function test_noise()
	{
		Assert.equals("ffa7f1d9 ff2a82c8 ffd8fe43 ff4d9855", getNoise(1));

		// the smallest and the largest seeds
		Assert.equals("ffa7f1d9 ff2a82c8 ffd8fe43 ff4d9855", getNoise(0));
		Assert.equals("ff4ee2b3 ff540590 ffb0fd87 ff9b30ab", getNoise(2));
		Assert.equals("ff580e26 ffd57d37 ff2701bc ffb267aa", getNoise(2147483647));

		// AIR takes 2147483647 for these on macOS. This is what it does on Windows
		#if flash
		if (Capabilities.os.indexOf("Mac") == -1)
		#end
		{
			Assert.equals("ff4ee2b3 ff540590 ffb0fd87 ff9b30ab", getNoise(-1));
			Assert.equals("fff5d38d ff7f8758 ff88fccb ffe9c900", getNoise(0x80000000));
		}

		// the channels
		Assert.equals("ffa70000 fff10000 ffd90000 ff2a0000", getNoise(1, 0, 255, 1));
		Assert.equals("ffa7f100 ffd92a00 ff82c800 ffd8fe00", getNoise(1, 0, 255, 3));
		Assert.equals("ff000000 ff000000 ff000000 ff000000", getNoise(1, 0, 255, 0));
		Assert.equals("a7000000 f1000000 d9000000 2a000000", getNoise(1, 0, 255, 8));
		Assert.equals("ffa7a7a7 fff1f1f1 ffd9d9d9 ff2a2a2a", getNoise(1, 0, 255, 7, true));
		Assert.equals("ffa7f1d9 ff2a82c8 ffd8fe43 ff4d9855", getNoise(1, 0, 255, 15, false, false));

		// high is one of the values
		Assert.equals("ff140b0a ff10120d ff0c0a13 ff0e1010", getNoise(1, 10, 20));
		Assert.equals("ff010101 ff000000 ff000001 ff010001", getNoise(1, 0, 1));
		Assert.equals("ff050505 ff050505 ff050505 ff050505", getNoise(1, 5, 5));
		Assert.equals("ff141414 ff141414 ff141414 ff141414", getNoise(1, 20, 10));
		Assert.equals("ffa7f1d9 ff2a82c8 ffd8fe43 ff4d9855", getNoise(1, 0, 256));
	}

	#if neko
	@Ignored
	#end
	public function test_paletteMap()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(1, 1);
		#if !neko
		var exists = bitmapData.paletteMap;

		Assert.notNull(exists);
		#end
	}

	public function test_perlinNoise()
	{
		var bitmapData:BitmapData;

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 10, 1, 1, false, true);
		Assert.equals("ff7f7f7f ff827780 ff836c85 ff84628c ff845b92 ff835896 ff825998 ff805f96\nff8b8776 ff8d7e77 ff8e727c ff8f6683 ff8e5d8a ff8d578f ff8c5691 ff8a5991", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 10, 1, 1, false, false);
		Assert.equals("ff000000 ff051102 ff08260c ff0a3a19 ff094826 ff084f2e ff054c32 ff02402e\nff170f12 ff1c0210 ff1e1a06 ff1f3208 ff1e4515 ff1c5120 ff195324 ff164d23", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 3, 5, false, true);
		Assert.equals("ff7f7f7f ffa974a2 ffbd68b3 ffc16bb1 ffc16fa9 ffb566ac ffa966a1 ffa67b89\nff8c4e80 ffb4539d ffd051b2 ffe053b7 ffe459bb ffdd62ba ffd16da3 ffc9778c", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(0, 7, 2, 5, false, true);
		Assert.equals("ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f\nff895983 ff895983 ff895983 ff895983 ff895983 ff895983 ff895983 ff895983", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(-10, 7, 2, 5, false, true);
		Assert.equals("ff7f7f7f ff9d7997 ffb76dad ffc364b7 ffc061b5 ffb566ac ffad749c ffa58289\nff895983 ffa6599a ffc256af ffd255bb ffd559bc ffd061b5 ffcb6ea8 ffc67c99", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(0.4, 7, 2, 5, false, true);
		Assert.equals("ff7f7f7f ff75468e ff7f7f7f ffbab77c ff7f7f7f ffba6b9f ff7f7f7f ff4d514f\nff895983 ff913895 ff9d7094 ffc19a73 ff848594 ffc28c97 ff88606b ff695258", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 0, 5, false, true);
		Assert.equals("ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f\nff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f ff7f7f7f", getColors(bitmapData));

		// the channels
		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 7, true);
		Assert.equals("ff7f7f7f ff9d9d9d ffb7b7b7 ffc3c3c3 ffc0c0c0 ffb5b5b5 ffadadad ffa5a5a5\nff898989 ffa6a6a6 ffc2c2c2 ffd2d2d2 ffd5d5d5 ffd0d0d0 ffcbcbcb ffc6c6c6", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 4);
		Assert.equals("ff00007f ff00009d ff0000b7 ff0000c3 ff0000c0 ff0000b5 ff0000ad ff0000a5\nff000089 ff0000a6 ff0000c2 ff0000d2 ff0000d5 ff0000d0 ff0000cb ff0000c6", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, -5, false, true, 0);
		Assert.equals("ff000000 ff000000 ff000000 ff000000 ff000000 ff000000 ff000000 ff000000\nff000000 ff000000 ff000000 ff000000 ff000000 ff000000 ff000000 ff000000", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, false, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 15);
		Assert.equals("ff7f7f7f ff9d7997 ffb76dad ffc364b7 ffc061b5 ffb566ac ffad749c ffa58289\nff895983 ffa6599a ffc256af ffd255bb ffd559bc ffd061b5 ffcb6ea8 ffc67c99", getColors(bitmapData));

		#if (flash || (lime >= "8.4.0"))
		// an alpha that is smaller than the other colors, which Lime rounded another way before 8.4.0
		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 15);
		Assert.equals("7fffffff 72ffffff 72fff4ff 79ffd3ff 80ffc1ff 80ffcbff 76fffbff 6dffffff\n6affd6ff 61ffeaff 61ffe2ff 67ffd2ff 6dffd0ff 6fffdfff 6cffffff 6bffffff", getColors(bitmapData));
		#end

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, false, 15, true);
		// getPixel32() gives 211 in Flash for a color of 211.65, and Lime goes to the nearest number
		var last = #if flash "64d3d3d3" #else "64d4d4d4" #end;
		Assert.equals("00000000 0dffffff 25ffffff 37ffffff 3cffffff 32ffffff 51ffffff " + last + "\n4d3f3f3f 4dffffff 53ffffff 54ffffff 4cffffff 3cffffff 4cffffff 53ffffff", getColors(bitmapData));

		// each octave moves on its own
		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 7, false, [new Point(3, 4), new Point(-2, 1.5)]);
		Assert.equals("ff935d85 ffac5386 ffc2528c ffd15695 ffd9599b ffd85d97 ffcf628a ffc86b7a\nff8a6e82 ff9f677e ffb2697e ffbc6f84 ffbf6f88 ffbc6b86 ffb7657c ffb8646f", getColors(bitmapData));

		bitmapData = new BitmapData(8, 2, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, false, true, 7, false, [new Point(300, 4000)]);
		Assert.equals("ff7d869b ff8d80ae ff9771bb ff9564ba ff865caf ff735aa0 ff696191 ff656883\nff876b9e ff926caf ff9867b9 ff9261b8 ff845ead ff745d9f ff6c6091 ff6b6386", getColors(bitmapData));
	}

	public function test_perlinNoise_stitch()
	{
		var bitmapData = new BitmapData(8, 5, true, 0);
		bitmapData.perlinNoise(10, 7, 3, 5, true, true);
		Assert.equals("ff7f7f7f ffa974a2 ffa6739f ff988387 ff7f7f7f ff657b6f ff598b5f ff578b66\nff8a577f ffad6199 ffb75f9e ffb36199 ffa0708c ff82746b ff726565 ff715671\nff88797d ff968590 ff91809a ff856985 ff7f6a79 ff77756a ff6d696a ff74687b\nff79828c ff8c9594 ff949794 ff87867d ff7d8f7b ff769970 ff6a8a6d ff6c7e86\nff72aa77 ff7fa78b ff89998f ff818a7c ff60937b ff539e6c ff4b9664 ff549d73", getColors(bitmapData));

		bitmapData = new BitmapData(8, 5, true, 0);
		bitmapData.perlinNoise(10, 7, 3, 5, true, false);
		Assert.equals("ff000000 ff541845 ff4d1940 ff313241 ff000000 ff35322f ff4d1940 ff501833\nff15501e ff5b4034 ff6f4048 ff673d34 ff42211a ff22222e ff203534 ff1d531f\nff12351c ff3d242d ff561835 ff4e2c22 ff3a2b1b ff383a2a ff253f2f ff223b3d\nff0c3c28 ff1f3f2a ff2a3c31 ff374044 ff371f1f ff48341e ff511d24 ff451a3e\nff1a561f ff3a4f24 ff263332 ff292432 ff3f281b ff583e3f ff694350 ff574048", getColors(bitmapData));

		bitmapData = new BitmapData(8, 5, true, 0);
		bitmapData.perlinNoise(3, 2, 2, 5, true, true);
		Assert.equals("ff7f7f7f ffc261b7 ffa18782 ff717d7b ff80b94c ff838f6d ff4f749e ff52616f\nff8d5f77 ffa97a9c ffab5d8b ff9e7c5f ffb7837c ffab94aa ff8a7179 ff716775\nff7f78a0 ff93aca3 ff7f8781 ff839f8c ff7e707d ff79646c ff517f53 ff5f8b6e\nff8daf6f ff7cb38a ff6ea293 ff468a88 ff494a52 ff3f4e74 ff6e9390 ffa0abc0\nff59838c ff737187 ff897f6c ff798243 ff7f6c40 ff918864 ff99b29a ff7f7a96", getColors(bitmapData));

		bitmapData = new BitmapData(8, 5, true, 0);
		bitmapData.perlinNoise(10, 7, 2, 5, true, true, 7, false, [new Point(3, 4), new Point(-2, 1.5)]);
		Assert.equals("ff628c86 ff6c7a73 ff7c776a ff867e6f ff908177 ff98827d ffa77f83 ffb07288\nff6a7d8f ff6c7984 ff787f79 ff7d8b7a ff7c8d7f ff7f8686 ff927c8e ffa46d97\nff79617f ff716d84 ff787886 ff7e7b8a ff7b768e ff776f90 ff816c94 ff916b9a\nff7d5565 ff785b69 ff815e73 ff8c567e ff924b85 ff8f4a82 ff91557f ff95637f\nff745c6a ff7a4c67 ff88436e ff963f7b ffa24083 ffa64c80 ffa8607a ffa66d77", getColors(bitmapData));

		bitmapData = new BitmapData(8, 5, true, 0);
		bitmapData.perlinNoise(100, 120, 3, 5, true, true);
		Assert.equals("ff7f7f7f ffa974a2 ffa6739f ff988387 ff7f7f7f ff657b6f ff598b5f ff578b66\nff8a577f ffad6199 ffb75f9e ffb36199 ffa0708c ff82746b ff726565 ff715671\nff88797d ff968590 ff91809a ff856985 ff7f6a79 ff77756a ff6d696a ff74687b\nff79828c ff8c9594 ff949794 ff87867d ff7d8f7b ff769970 ff6a8a6d ff6c7e86\nff72aa77 ff7fa78b ff89998f ff818a7c ff60937b ff539e6c ff4b9664 ff549d73", getColors(bitmapData));
	}

	private static function getDissolved(bitmapData:BitmapData):String
	{
		var rows:Array<String> = [];

		for (y in 0...bitmapData.height)
		{
			var row = "";

			for (x in 0...bitmapData.width)
			{
				row += bitmapData.getPixel(x, y) == 0xFF0000 ? "#" : ".";
			}

			rows.push(row);
		}

		return rows.join("/");
	}

	public function test_pixelDissolve()
	{
		// the same image: the pixels get the color
		var bitmapData = new BitmapData(8, 4, true, 0xFF000000);
		var seed = 7;
		var steps = [25, 3, 19, 18, 4, 10, 17, 23];
		var images = [
			"#......#/......../.......#/...#...#", "#.....##/....#.../.......#/##.#...#", "#..#..##/....#..#/.....#.#/##.#..##",
			"#..#..##/....##.#/...#.#.#/####.###", "#..#..##/##..##.#/#.##.#.#/####.###", "#####.##/##..##.#/#.####.#/####.###",
			"########/######.#/#.######/####.###", "########/########/########/########"
		];

		for (i in 0...8)
		{
			seed = bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), seed, 4, 0xFFFF0000);
			Assert.equals(steps[i], seed);
			Assert.equals(images[i], getDissolved(bitmapData));
		}

		// another image: the pixels are copied
		var source = new BitmapData(8, 4, true, 0xFFFF0000);
		bitmapData = new BitmapData(8, 4, true, 0xFF000000);
		Assert.equals(1, bitmapData.pixelDissolve(source, source.rect, new Point(), 1));
		Assert.equals("#......./......../......../........", getDissolved(bitmapData));

		bitmapData = new BitmapData(8, 4, true, 0xFF000000);
		Assert.equals(21, bitmapData.pixelDissolve(source, new Rectangle(1, 1, 5, 3), new Point(2, 0), 0, 6));
		Assert.equals("..#..#../....###./...#..#./........", getDissolved(bitmapData));

		bitmapData = new BitmapData(8, 4, true, 0xFF000000);
		Assert.equals(12, bitmapData.pixelDissolve(source, new Rectangle(-1, 1, 20, 30), new Point(2, 2), 5, 6));
		Assert.equals("......../......../...###.#/...##.#.", getDissolved(bitmapData));

		// a pixel that is the same already does not get the color
		bitmapData = new BitmapData(4, 2, true, 0xFF000001);
		source = bitmapData.clone();
		bitmapData.pixelDissolve(source, source.rect, new Point(), 1, 8, 0xFFFF0000);
		Assert.equals("..../....", getDissolved(bitmapData));
	}

	public function test_pixelDissolve_samePicture()
	{
		// destPoint does not move the pixels, but what would land outside is left out
		var expected = ["1111111111111111", "1100110011000000", "0111011101110111", "0000000000000000"];
		var points = [new Point(), new Point(2, 1), new Point(-1, 0), new Point(9, 9)];

		for (i in 0...points.length)
		{
			var bitmapData = new BitmapData(4, 4, false, 0xFFFFFF);
			bitmapData.pixelDissolve(bitmapData, bitmapData.rect, points[i], 0, 16, 0);
			Assert.equals(expected[i], [for (y in 0...4) for (x in 0...4) bitmapData.getPixel(x, y) == 0 ? "1" : "0"].join(""));
		}
	}

	public function test_pixelDissolve_seeds()
	{
		var seeds = [
			0, 10, 1, 20, 2, 1, 7, 6, 15, 29, 32, 8, 33, 2, 63, 17, 1000, 29, 1000000, 6, -1, 8, -7, 17, -1000, 28, 0x80000000, 8, 2147483647, 0
		];

		for (i in 0...Std.int(seeds.length / 2))
		{
			var bitmapData = new BitmapData(5, 3, true, 0xFF000000);
			Assert.equals(seeds[i * 2 + 1], bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), seeds[i * 2], 1, 0xFFFF0000));
		}

		// each size has its own order
		var sizes = [2, 2, 0x3, 4, 2, 0x6, 4, 4, 0xC, 8, 8, 0x30, 16, 16, 0xB8, 32, 32, 0x240, 64, 64, 0xCA0, 128, 128, 0x3500, 256, 256, 0xB400, 512, 512, 0x20400];

		for (i in 0...Std.int(sizes.length / 3))
		{
			var bitmapData = new BitmapData(sizes[i * 3], sizes[i * 3 + 1], false, 0);
			Assert.equals(sizes[i * 3 + 2], bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), 1, 1, 1));
		}

		// nothing happens to a single row or column
		var bitmapData = new BitmapData(16, 1, true, 0xFF000000);
		Assert.equals(1, bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), 1, 5, 0xFFFF0000));
		Assert.equals("................", getDissolved(bitmapData));

		// more than all of them
		bitmapData = new BitmapData(5, 3, true, 0xFF000000);
		Assert.equals(6, bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), 1, 1000, 0xFFFF0000));
		Assert.equals("#####/#####/#####", getDissolved(bitmapData));
	}

	public function test_scroll()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.scroll;

		Assert.notNull(exists);
	}

	public function test_setPixel()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.setPixel;

		Assert.notNull(exists);
	}

	public function test_setPixel32()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.setPixel32;

		Assert.notNull(exists);
	}

	public function test_setPixels()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.setPixels;

		Assert.notNull(exists);
	}

	public function test_clearPixelsHaveNoColor()
	{
		var bitmapData = new BitmapData(2, 1, true, 0xFFFFFFFF);
		bitmapData.setPixel32(0, 0, 0x00FF0000);
		Assert.equals(0, bitmapData.getPixel32(0, 0));
		bitmapData.setVector(bitmapData.rect, openfl.Vector.ofArray(([0x0000FF00, 0xFF0000FF] : Array<UInt>)));
		Assert.equals(0, bitmapData.getPixel32(0, 0));
		Assert.equals(0x0000FF, bitmapData.getPixel(1, 0));

		// without transparency the alpha of the color does not count
		bitmapData = new BitmapData(1, 1, false, 0xFFFFFF);
		bitmapData.setPixel32(0, 0, 0x00FF0000);
		Assert.equals(0xFF0000, bitmapData.getPixel(0, 0));
		bitmapData.setVector(bitmapData.rect, openfl.Vector.ofArray(([0x0000FF00] : Array<UInt>)));
		Assert.equals(0x00FF00, bitmapData.getPixel(0, 0));
	}

	public function test_drawSmoothKeepsEdges()
	{
		// a smooth bitmap that is scaled is as opaque at its edges as in the middle
		var red = new BitmapData(4, 4, true, 0xFFFF0000);
		var bitmap = new Bitmap(red, AUTO, true);
		bitmap.scaleX = bitmap.scaleY = 10;
		var holder = new Sprite();
		holder.addChild(bitmap);

		for (source in 0...2)
		{
			var target = new BitmapData(60, 60, true, 0);
			if (source == 0) target.draw(holder, new Matrix(1, 0, 0, 1, 5, 5), null, null, null, true);
			else target.draw(red, new Matrix(10, 0, 0, 10, 5, 5), null, null, null, true);

			for (x in [5, 6, 25, 43, 44])
			{
				Assert.equals(StringTools.hex(0xFFFF0000, 8), StringTools.hex(target.getPixel32(x, 25), 8), 'source $source, x $x');
				Assert.equals(StringTools.hex(0xFFFF0000, 8), StringTools.hex(target.getPixel32(25, x), 8), 'source $source, y $x');
			}
			Assert.equals(0, target.getPixel32(3, 25));
			Assert.equals(0, target.getPixel32(46, 25));
		}
	}

	public function test_setVector()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.setVector;

		Assert.notNull(exists);
	}

	#if neko
	@Ignored
	#end
	public function test_threshold()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		#if !neko
		var exists = bitmapData.threshold;

		Assert.notNull(exists);
		#end
	}

	public function test_unlock()
	{
		// TODO: Confirm functionality

		var bitmapData = new BitmapData(100, 100);
		var exists = bitmapData.unlock;

		Assert.notNull(exists);
	}

	private static inline var TEST_WIDTH:Int = 100;
	private static inline var TEST_HEIGHT:Int = 100;

	private function getSetPixels(color:Int, sourceAlpha:Bool, destAlpha:Bool)
	{
		var bitmapData = new BitmapData(TEST_WIDTH, TEST_HEIGHT, sourceAlpha, color);
		var pixels = bitmapData.getPixels(bitmapData.rect);

		Assert.equals(TEST_WIDTH * TEST_HEIGHT * 4, pixels.length);

		var expectedColor = color;
		if (sourceAlpha)
		{
			// TODO: Native behavior is different than the flash target here.
			//	   The flash target premultiplies RGB by the alpha value.
			//	   If the native behavior is changed, this test needs to be
			//	   updated.
			if ((expectedColor & 0xFF000000) == 0)
			{
				expectedColor = 0;
			}
		}
		else
		{
			// Surfaces that don't support alpha return FF for the alpha value, so
			// set our expected alpha to FF no matter what the initial value was
			expectedColor |= 0xFF000000;
		}

		var i:Int;
		var pixel:Int;
		pixels.position = 0;

		for (i in 0...Std.int(TEST_WIDTH * TEST_HEIGHT))
		{
			pixel = pixels.readInt();
			Assert.isTrue(Math.abs(((expectedColor >> 24) & 0xFF) - ((pixel >> 24) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor >> 16) & 0xFF) - ((pixel >> 16) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor >> 8) & 0xFF) - ((pixel >> 8) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor) & 0xFF) - ((pixel) & 0xFF)) <= 1);
		}

		// Now run the same test again to make sure the source
		// did not get changed by reading the first time.
		pixels = bitmapData.getPixels(bitmapData.rect);

		Assert.equals(TEST_WIDTH * TEST_HEIGHT * 4, pixels.length);

		pixels.position = 0;
		for (i in 0...Std.int(TEST_WIDTH * TEST_HEIGHT))
		{
			pixel = pixels.readInt();
			Assert.isTrue(Math.abs(((expectedColor >> 24) & 0xFF) - ((pixel >> 24) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor >> 16) & 0xFF) - ((pixel >> 16) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor >> 8) & 0xFF) - ((pixel >> 8) & 0xFF)) <= 1);
			Assert.isTrue(Math.abs(((expectedColor) & 0xFF) - ((pixel) & 0xFF)) <= 1);
		}

		bitmapData = new BitmapData(TEST_WIDTH, TEST_HEIGHT, destAlpha);

		pixels.position = 0;
		bitmapData.setPixels(bitmapData.rect, pixels);

		var pixel:Int = bitmapData.getPixel32(1, 1);

		if (!destAlpha)
		{
			expectedColor |= 0xFF000000;
		}

		Assert.isTrue(Math.abs(((expectedColor >> 24) & 0xFF) - ((pixel >> 24) & 0xFF)) <= 1);
		Assert.isTrue(Math.abs(((expectedColor >> 16) & 0xFF) - ((pixel >> 16) & 0xFF)) <= 1);
		Assert.isTrue(Math.abs(((expectedColor >> 8) & 0xFF) - ((pixel >> 8) & 0xFF)) <= 1);
		Assert.isTrue(Math.abs(((expectedColor) & 0xFF) - ((pixel) & 0xFF)) <= 1);
	}

	// There are 6 combinations with an ARGB source that all must be tested:
	//	Fill color: Fully transparent, semi-transparent, fully opaque
	//   Dest bitmap: ARGB or RGB
	// Test each of these using a different test function so we
	// can easily tell which ones fails.
	public function test_testGetAndSetPixelsTransparentARGBToARGB()
	{
		getSetPixels(0x00112233, true, true);
	}

	#if (cpp || neko || hl)
	@Ignored
	#end
	public function test_testGetAndSetPixelsSemiARGBToARGB()
	{
		// TODO: Native targets do not match the flash behavior here.
		//	   If the native target is changed to match flash,
		//	   testGetSetPixels() must be changed to match.
		#if (!cpp && !neko)
		getSetPixels(0x80112233, true, true);
		#end
	}

	public function test_testGetAndSetPixelsOpqaueARGBToARGB()
	{
		getSetPixels(0xFF112233, true, true);
	}

	public function test_testGetAndSetPixelsTransparentARGBToRGB()
	{
		getSetPixels(0x00112233, true, false);
	}

	#if (cpp || neko || hl)
	@Ignored
	#end
	public function test_testGetAndSetPixelsSemiARGBToRGB()
	{
		// TODO
		#if (!cpp && !neko)
		getSetPixels(0x80112233, true, false);
		#end
	}

	public function test_testGetAndSetPixelsOpqaueARGBToRGB()
	{
		getSetPixels(0xFF112233, true, false);
	}

	// There are also 2 combinations with an RGB source that must be tested:
	//   Dest bitmap: ARGB or RGB
	public function test_testGetAndSetPixelsRGBToARGB()
	{
		getSetPixels(0x112233, false, true);
	}

	public function test_testGetAndSetPixelsRGBToRGB()
	{
		getSetPixels(0x112233, false, false);
	}

	/*
		public function test_testDispose () {

			var bitmapData = new BitmapData (100, 100);
			bitmapData.dispose ();

			#if flash

			try {
				bitmapData.width;
			} catch (e:Dynamic) {
				Assert.isTrue (true);
			}

			#elseif neko

			Assert.equals (null, bitmapData.width);
			Assert.equals (null, bitmapData.height);

			#else

			Assert.equals (0, bitmapData.width);
			Assert.equals (0, bitmapData.height);

			#end

		}


		public function test_testDraw () {

			var color = 0xFFFF0000;
			var bitmapData = new BitmapData (100, 100);
			var sourceBitmap = new Bitmap (new BitmapData (100, 100, true, color));

			bitmapData.draw (sourceBitmap);

			var pixel = bitmapData.getPixel32 (1, 1);

			Assert.equals (StringTools.hex (0xFFFF0000, 8), StringTools.hex (pixel, 8));

		}


		#if (cpp || neko)

		public function test_testEncode () {

			var color = 0xFFFF0000;
			var bitmapData = new BitmapData (100, 100, true, color);

			var png = bitmapData.encode ("png");
			bitmapData = BitmapData.loadFromBytes (png);

			var pixel = bitmapData.getPixel32 (1, 1);

			Assert.equals (0xFFFF0000, pixel);

			var jpg = bitmapData.encode ("jpg", 1);
			bitmapData = BitmapData.loadFromBytes (jpg);

			pixel = bitmapData.getPixel32 (1, 1);

			// Since JPG is a lossy format, we need to allow for slightly different values

			Assert.isTrue ((0xFFFF0000 == pixel) || (0xFFFE0000 == pixel));

		}

		#end


		public function test_testColorBoundsRect () {

			var mask = 0xFFFFFFFF;
			var color = 0xFFFFFFFF;

			var bitmapData = new BitmapData (100, 100);

			var colorBoundsRect = bitmapData.getColorBoundsRect (mask, color);

			Assert.equals (100.0, colorBoundsRect.width);
			Assert.equals (100.0, colorBoundsRect.height);

		}


		//@Test
		public function test_HitTest () {

			var bitmapData = new BitmapData (100, 100);

			Assert.isFalse (bitmapData.hitTest (new Point (), 0, new Point (101, 101)));
			Assert.isTrue (bitmapData.hitTest (new Point (), 0, new Point (100, 100)));

		}


		//@Test
		public function test_Merge () {

			#if neko

			var color = { a: 0xFF, rgb: 0x000000 };
			var color2 = { a: 0xFF, rgb: 0xFF0000 };

			#else

			var color = 0xFF000000;
			var color2 = 0xFFFF0000;

			#end

			var bitmapData = new BitmapData (100, 100, true, color);
			var sourceBitmapData = new BitmapData (100, 100, true, color2);

			bitmapData.merge (sourceBitmapData, sourceBitmapData.rect, new Point (), 1, 1, 1, 1);

			var pixel = bitmapData.getPixel32 (1, 1);

			#if neko

			Assert.equals (0xFF, pixel.a);
			Assert.equals (0xFF0000, pixel.rgb);

			#else

			Assert.equals (0xFFFF0000, pixel);

			#end

		}


		public function test_testScroll () {

			var color = 0xFFFF0000;
			var bitmapData = new BitmapData (100, 100);

			bitmapData.fillRect (new Rectangle (0, 0, 100, 10), color);
			bitmapData.scroll (0, 10);

			var pixel = bitmapData.getPixel32 (1, 1);

			Assert.equals (StringTools.hex (0xFFFF0000, 8), StringTools.hex (pixel, 8));

			bitmapData.scroll (0, -20);

			pixel = bitmapData.getPixel32 (1, 1);

			Assert.equals (StringTools.hex (0xFFFFFFFF, 8), StringTools.hex (pixel, 8));

	}*/
	// Properties
	public function test_height()
	{
		var bitmapData = new BitmapData(1, 1);

		Assert.equals(1, bitmapData.height);

		bitmapData = new BitmapData(100, 100, true, 0xFFFF0000);

		Assert.equals(100.0, bitmapData.height);
	}

	public function test_image()
	{
		#if lime
		var bitmapData = new BitmapData(1, 1);
		#if flash
		Assert.isNull(bitmapData.image);
		#else
		Assert.notNull(bitmapData.image);
		#end
		#end
	}

	public function test_rect()
	{
		var bitmapData = new BitmapData(1, 1);

		Assert.equals(0, bitmapData.rect.x);
		Assert.equals(0, bitmapData.rect.y);
		Assert.equals(1, bitmapData.rect.width);
		Assert.equals(1, bitmapData.rect.height);

		bitmapData = new BitmapData(100, 100, true, 0xFFFF0000);

		Assert.equals(0, bitmapData.rect.x);
		Assert.equals(0, bitmapData.rect.y);
		Assert.equals(100.0, bitmapData.rect.width);
		Assert.equals(100.0, bitmapData.rect.height);
	}

	public function test_transparent()
	{
		var bitmapData = new BitmapData(100, 100);

		Assert.isTrue(bitmapData.transparent);
		Assert.equals(hex(0xFFFFFF), hex(bitmapData.getPixel(0, 0)));
		Assert.equals(0xFF, bitmapData.getPixel32(0, 0) >> 24 & 0xFF);

		bitmapData.setPixel32(0, 0, 0x00FFFFFF);

		Assert.equals(0, bitmapData.getPixel32(0, 0) >> 24 & 0xFF);

		bitmapData = new BitmapData(100, 100, false);

		Assert.isFalse(bitmapData.transparent);
		Assert.equals(hex(0xFFFFFF), hex(bitmapData.getPixel(0, 0)));
		Assert.equals(0xFF, bitmapData.getPixel32(0, 0) >> 24 & 0xFF);

		bitmapData.setPixel32(0, 0, 0x00FFFFFF);

		Assert.equals(0xFF, bitmapData.getPixel32(0, 0) >> 24 & 0xFF);

		bitmapData = new BitmapData(100, 100, true);
		bitmapData.setPixel32(0, 0, 0x00FFFFFF);

		var pixels = bitmapData.getPixels(bitmapData.rect);
		pixels.position = 0;

		bitmapData = new BitmapData(100, 100, false);
		bitmapData.setPixels(bitmapData.rect, pixels);

		Assert.equals(0xFF, bitmapData.getPixel32(0, 0) >> 24 & 0xFF);
	}

	public function test_width()
	{
		var bitmapData = new BitmapData(1, 1);

		Assert.equals(1, bitmapData.width);

		bitmapData = new BitmapData(100, 100, true, 0xFFFF0000);

		Assert.equals(100.0, bitmapData.width);
	}

	public function testDrawInvisibleContainer()
	{
		var bitmapData = new BitmapData(10, 10, false, 0xFFFFFF00);

		var invisibleContainer = new Sprite();
		invisibleContainer.graphics.beginFill(0xff0000);
		invisibleContainer.graphics.drawRect(0.0, 0.0, 5.0, 5.0);
		invisibleContainer.graphics.endFill();
		invisibleContainer.visible = false;

		var visibleChild = new Shape();
		visibleChild.graphics.beginFill(0x00ff00);
		visibleChild.graphics.drawRect(4.0, 4.0, 5.0, 5.0);
		visibleChild.graphics.endFill();
		invisibleContainer.addChild(visibleChild);

		var invisibleChild = new Shape();
		invisibleChild.graphics.beginFill(0x0000ff);
		invisibleChild.graphics.drawRect(0.0, 0.0, 10.0, 10.0);
		invisibleChild.graphics.endFill();
		invisibleChild.visible = false;
		invisibleContainer.addChild(invisibleChild);

		bitmapData.draw(invisibleContainer);

		// invisibleContainer and invisibleChild are drawn here
		// draw() forces invisibleContainer visible, but not invisibleChild
		Assert.equals(0xff0000, bitmapData.getPixel(1, 1));
		// visibleChild overlaps with invisibleContainer and invisibleChild
		Assert.equals(0x00ff00, bitmapData.getPixel(4, 4));
		// nothing is drawn here, so it's the constructor fill color
		Assert.equals(0xFFFF00, bitmapData.getPixel(9, 9));
	}

	public function test_missingArguments()
	{
		var bitmapData = new BitmapData(2, 2);
		var rect = bitmapData.rect;
		var point = new Point();

		assertMissing("sourceRect", function() bitmapData.applyFilter(bitmapData, null, point, new BlurFilter()));
		assertMissing("destPoint", function() bitmapData.applyFilter(bitmapData, rect, null, new BlurFilter()));
		assertMissing("filterObject", function() bitmapData.applyFilter(bitmapData, rect, point, null));
		assertMissing("rect", function() bitmapData.colorTransform(null, new ColorTransform()));
		assertMissing("colorTransform", function() bitmapData.colorTransform(rect, null));
		assertMissing("sourceBitmapData", function() bitmapData.copyChannel(null, rect, point, 1, 1));
		assertMissing("sourceRect", function() bitmapData.copyChannel(bitmapData, null, point, 1, 1));
		assertMissing("destPoint", function() bitmapData.copyChannel(bitmapData, rect, null, 1, 1));
		assertMissing("sourceRect", function() bitmapData.copyPixels(bitmapData, null, point));
		assertMissing("destPoint", function() bitmapData.copyPixels(bitmapData, rect, null));
		assertMissing("rect", function() bitmapData.copyPixelsToByteArray(null, new ByteArray()));
		assertMissing("data", function() bitmapData.copyPixelsToByteArray(rect, null));
		assertMissing("sourceRect", function() bitmapData.generateFilterRect(null, new BlurFilter()));
		assertMissing("sourceBitmapData", function() bitmapData.paletteMap(null, rect, point));
		assertMissing("sourceRect", function() bitmapData.paletteMap(bitmapData, null, point));
		assertMissing("destPoint", function() bitmapData.paletteMap(bitmapData, rect, null));
		assertMissing("sourceBitmapData", function() bitmapData.pixelDissolve(null, rect, point));
		assertMissing("inputByteArray", function() bitmapData.setPixels(rect, null));
		// Flash writes this one imputVector
		assertMissing(#if flash "imputVector" #else "inputVector" #end, function() bitmapData.setVector(rect, null));

		Assert.equals(0xFFFFFF, bitmapData.getPixel(0, 0));
	}

	public function test_tooFewPixels()
	{
		var bitmapData = new BitmapData(2, 2, false);
		var bytes = new ByteArray();
		bytes.length = 15;
		var pixels = new Vector<UInt>();
		pixels.push(1);
		pixels.push(2);
		pixels.push(3);

		assertError("Error #2006: The supplied index is out of bounds.", function() bitmapData.setVector(bitmapData.rect, pixels));

		Assert.equals(0xFFFFFF, bitmapData.getPixel(0, 0));

		assertError("Error #2030: End of file was encountered.", function() bitmapData.setPixels(bitmapData.rect, bytes));

		pixels.push(4);
		bitmapData.setVector(bitmapData.rect, pixels);

		Assert.equals(1, bitmapData.getPixel(0, 0));
		Assert.equals(4, bitmapData.getPixel(1, 1));

		bytes.length = 16;
		bytes.position = 0;
		bitmapData.setPixels(bitmapData.rect, bytes);

		Assert.equals(0, bitmapData.getPixel(1, 1));
	}

	public function test_pixelsOutsideTheImage()
	{
		var bitmapData = new BitmapData(2, 2, false);
		var pixels = new Vector<UInt>();
		var bytes = new ByteArray();

		for (i in 1...5)
		{
			pixels.push(i);
			bytes.writeInt(i + 4);
		}

		// only the four pixels that are in the image are read
		bitmapData.setVector(new Rectangle(-1, -1, 3, 3), pixels);

		Assert.equals(1, bitmapData.getPixel(0, 0));
		Assert.equals(2, bitmapData.getPixel(1, 0));
		Assert.equals(3, bitmapData.getPixel(0, 1));
		Assert.equals(4, bitmapData.getPixel(1, 1));

		bytes.position = 0;
		bitmapData.setPixels(new Rectangle(0, 0, 4, 4), bytes);

		Assert.equals(5, bitmapData.getPixel(0, 0));
		Assert.equals(6, bitmapData.getPixel(1, 0));
		Assert.equals(7, bitmapData.getPixel(0, 1));
		Assert.equals(8, bitmapData.getPixel(1, 1));

		// and none are needed where none are in it
		bitmapData.setVector(new Rectangle(5, 5, 2, 2), new Vector<UInt>());
		bitmapData.setPixels(new Rectangle(5, 5, 2, 2), new ByteArray());

		Assert.equals(5, bitmapData.getPixel(0, 0));
	}

	public function test_pixelDissolveWithLessThanNoPixels()
	{
		var bitmapData = new BitmapData(2, 2);

		assertError("Error #2027: Parameter numPixels must be a non-negative number; got -1.",
			function() bitmapData.pixelDissolve(bitmapData, bitmapData.rect, new Point(), 0, -1));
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

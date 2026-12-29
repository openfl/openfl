package;

import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.filters.DisplacementMapFilter;
import openfl.filters.DisplacementMapFilterMode;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class DisplacementMapFilterTest extends Test
{
	public function test_limits()
	{
		var filter = new DisplacementMapFilter(new BitmapData(2, 2), new Point(1.5, -2.5), 1, 2, -1e9, 70000, "color", 0x80FF8040, 1.5);
		Assert.equals("1 -2 -65535 65535 16744512 1", getValues(filter));

		filter.mapPoint = new Point(-1.5, 2.25);
		filter.scaleX = 1e9;
		filter.scaleY = -1e9;
		filter.color = 0xFFFFFFFF;
		filter.alpha = -2.25;
		Assert.equals("-1 2 65535 -65535 16777215 0", getValues(filter));

		filter.scaleX = 65534.5;
		filter.alpha = Math.NaN;
		Assert.equals("-1 2 65534.5 -65535 16777215 0", getValues(filter));
	}

	public function test_mapPointIsCopied()
	{
		var point = new Point(1, 2);
		var filter = new DisplacementMapFilter(new BitmapData(2, 2), point);
		point.x = 5;
		Assert.equals(1, filter.mapPoint.x);

		filter.mapPoint = point;
		point.x = 6;
		Assert.equals(5, filter.mapPoint.x);
	}

	public function test_modes()
	{
		// what each mode gives where a pixel comes from outside of the object
		check("wrap", [
			"ffa02803 ffdb2804 ff162800 ff512801 ff8c2802 ffc72803 ff022800 ff3d2801",
			"ffa02402 fddb2303 ff162400 fd512301 ff8c2402 fdc72303 ff022400 fd3c2301",
			"ffa0c00f ffdbc014 ff16c002 ff51c007 ff8cc00d ffc7c012 ff02c000 ff3dc005",
			"ffa08c0a fddb8b0e ff168c01 fd518b05 ff8c8c09 fdc78b0d ff028c00 fd3c8b04"
		]);
		check("clamp", [
			"ff000000 ff000000 ff160000 ff510000 ff8c0000 ffc70000 ffe00000 ffe00000",
			"ff000000 fd000000 ff160000 fd510000 ff8c0000 fdc70000 ffe00000 fde00000",
			"ff00c000 ff00c000 ff16c002 ff51c007 ff8cc00d ffc7c012 ffe0c015 ffe0c015",
			"ff00c000 fd00bf00 ff16c002 fd51bf07 ff8cc00d fdc7bf12 ffe0c015 fde0bf14"
		]);
		check("ignore", [
			"ff002800 ff3b2801 ff162800 ff512801 ff8c2802 ffc72803 ffc22803 ffe02804",
			"ff007400 fd3a7403 ff167401 fd517404 ff8c7407 fdc7740b ffc2740a fde0740c",
			"ff00c000 ff3bc005 ff16c002 ff51c007 ff8cc00d ffc7c012 ffc2c012 ffe0c015",
			"ff00c000 fd3abf05 ff16c002 fd51bf07 ff8cc00d fdc7bf12 ffc2c012 fde0bf14"
		]);
	}

	public function test_colorAroundTheObject()
	{
		// the color is also around the object, as far as the map can move a pixel
		var filter = createFilter("color", 6, 8);
		var rows = [
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 fdff8000 ff411800 fd711700 ffa11800 fdd11700 ffff8000 fdff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ff16c002 ff51c007 ff8cc00d ffc7c012 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 fdff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000"
		];
		equalRows(rows, draw(filter), 1, 0);

		var around = draw(filter);
		Assert.equals("(x=1, y=0, w=14, h=10)", around.getColorBoundsRect(0xFF000000, 0, false).toString());
	}

	public function test_applyFilterToAPart()
	{
		checkPart("wrap", [
			"ffdb780c ff167801 ff517804 ff8c7808 ffc7780b ff027800 ff3d7803 ff010203 ff010203 ff010203 ff010203 ff010203",
			"fddb8b0e ff168c01 fd518b05 ff8c8c09 fdc78b0d ff028c00 fd3c8b04 ff010203 ff010203 ff010203 ff010203 ff010203",
			"ffdb4006 ff164000 ff514002 ff8c4004 ffc74006 ff024000 ff3d4001 ff010203 ff010203 ff010203 ff010203 ff010203",
			"fddb2303 ff162400 fd512301 ff8c2402 fdc72303 ff022400 fd3c2301 ff010203 ff010203 ff010203 ff010203 ff010203",
			"ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203",
			"ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203",
			"ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203",
			"ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203"
		]);
		checkPart("color", [
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 ffff8000 ff6da801 ff92a804 ffb7a808 ffdca80b ffff8000 ffff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 fdff8000 ff168c01 fd518b05 ff8c8c09 fdc78b0d ffff8000 fdff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 ffff8000 ff164000 ff514002 ff8c4004 ffc74006 ffff8000 ffff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 fdff8000 ff411800 fd711700 ffa11800 fdd11700 ffff8000 fdff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ff010203 ff010203",
			"ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ffff8000 ff010203 ff010203",
			"ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203 ff010203"
		]);
	}

	public function test_mapThatIsSmaller()
	{
		var map = new BitmapData(3, 2, true, 0xFFC04080);
		var filter = new DisplacementMapFilter(map, new Point(2, 1), 1, 2, 128, 128, "clamp");
		var result = new BitmapData(8, 4, true, 0);
		var source = createSource();
		result.applyFilter(source, source.rect, new Point(), filter);

		// nothing moves where there is no map
		equalRows([
			"ff000000 ff200000 ff400000 ff600000 ff800000 ffa00000 ffc00000 ffe00000",
			"ff004000 ff204001 ffe00000 ffe00000 ffe00000 ffa04005 ffc04006 ffe04007",
			"ff008000 ff208002 ffe00000 ffe00000 ffe00000 ffa0800a ffc0800c ffe0800e",
			"ff00c000 ff20c003 ff40c006 ff60c009 ff80c00c ffa0c00f ffc0c012 ffe0c015"
		], result, 0, 0);
	}

	public function test_noMap()
	{
		var source = createSource();
		var result = new BitmapData(8, 4, true, 0);
		result.applyFilter(source, source.rect, new Point(), new DisplacementMapFilter(null, new Point(), 1, 2, 128, 128, "clamp"));
		Assert.equals(0xFFE0C015, result.getPixel32(7, 3));

		// a component that is none moves nothing
		result = new BitmapData(8, 4, true, 0);
		result.applyFilter(source, source.rect, new Point(), new DisplacementMapFilter(new BitmapData(8, 4, false, 0), new Point(), 0, 3, 128, 128, "clamp"));
		Assert.equals(0xFFE0C015, result.getPixel32(7, 3));
	}

	public function test_mapWithAlpha()
	{
		// the colors of the map count without their alpha, and what is transparent is black
		Assert.equals("e0 e0 e0 e0 e0 e0 e0 e0", getRow(0x80C04080));
		Assert.equals("00 00 00 00 00 00 00 00", getRow(0));
		Assert.equals("00 10 30 50 70 90 b0 d0", getRow(0xFF7F8080));
	}

	public function test_sameImage()
	{
		var source = createSource();
		source.applyFilter(source, source.rect, new Point(), new DisplacementMapFilter(new BitmapData(8, 4, true, 0xFFC0A080), new Point(), 1, 2, 16, 16, "clamp"));
		equalRows([
			"ff808008 ffa0800a ffc0800c ffe0800e ffe0800e ffe0800e ffe0800e ffe0800e",
			"ff80c00c ffa0c00f ffc0c012 ffe0c015 ffe0c015 ffe0c015 ffe0c015 ffe0c015",
			"ff80c00c ffa0c00f ffc0c012 ffe0c015 ffe0c015 ffe0c015 ffe0c015 ffe0c015"
		], source, 0, 0);
	}

	private static function getRow(color:Int):String
	{
		var source = createSource();
		var result = new BitmapData(8, 4, true, 0);
		result.applyFilter(source, source.rect, new Point(), new DisplacementMapFilter(new BitmapData(8, 4, true, color), new Point(), 1, 0, 128, 0, "clamp"));
		return [for (x in 0...8) StringTools.hex((result.getPixel32(x, 0) >> 16) & 0xFF, 2).toLowerCase()].join(" ");
	}

	private static function check(mode:String, rows:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var result = draw(createFilter(mode, 6, 8));
		equalRows(rows, result, 4, 3, pos);
		Assert.equals("(x=4, y=3, w=8, h=4)", result.getColorBoundsRect(0xFF000000, 0, false).toString(), pos);

		var source = createSource();
		result = new BitmapData(8, 4, true, 0);
		result.applyFilter(source, source.rect, new Point(), createFilter(mode, 6, 8));
		equalRows(rows, result, 0, 0, pos);
	}

	private static function checkPart(mode:String, rows:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var result = new BitmapData(12, 8, true, 0xFF010203);
		result.applyFilter(createSource(), new Rectangle(2, 1, 4, 2), new Point(3, 2), createFilter(mode, 6, -8));
		equalRows(rows, result, 0, 0, pos);
	}

	private static function createFilter(mode:String, scaleX:Float, scaleY:Float):DisplacementMapFilter
	{
		var map = new BitmapData(8, 4, true, 0);

		for (y in 0...4)
		{
			for (x in 0...8)
			{
				map.setPixel32(x, y, 0xFF000000 | ((x * 36) << 16) | ((y * 70 + 20) << 8));
			}
		}

		return new DisplacementMapFilter(map, new Point(), 1, 2, scaleX, scaleY, cast mode, 0xFF8000, 1);
	}

	private static function createSource():BitmapData
	{
		var source = new BitmapData(8, 4, true, 0);

		for (y in 0...4)
		{
			for (x in 0...8)
			{
				source.setPixel32(x, y, 0xFF000000 | ((x * 32) << 16) | ((y * 64) << 8) | (x * y));
			}
		}

		return source;
	}

	private static function draw(filter:DisplacementMapFilter):BitmapData
	{
		var bitmap = new Bitmap(createSource());
		bitmap.x = 4;
		bitmap.y = 3;
		bitmap.filters = [filter];

		var container = new Sprite();
		container.addChild(bitmap);

		var result = new BitmapData(18, 11, true, 0);
		result.draw(container);
		return result;
	}

	private static function equalRows(rows:Array<String>, bitmapData:BitmapData, left:Int, top:Int, ?pos:haxe.PosInfos):Void
	{
		for (y in 0...rows.length)
		{
			var expected = rows[y].split(" ");
			var pixels = [for (x in 0...expected.length) bitmapData.getPixel32(left + x, top + y)];
			var isEqual = true;

			// a color with an alpha is rounded in another way than in Flash
			for (x in 0...expected.length)
			{
				var pixel = Std.parseInt("0x" + expected[x]);

				for (shift in [24, 16, 8, 0])
				{
					if (Math.abs(((pixel >> shift) & 0xFF) - ((pixels[x] >> shift) & 0xFF)) > 1) isEqual = false;
				}
			}

			Assert.isTrue(isEqual, "row " + y + " is " + [for (pixel in pixels) StringTools.hex(pixel, 8).toLowerCase()].join(" "), pos);
		}
	}

	#if !flash
	@:access(openfl.filters.BitmapFilter)
	public function test_pixelRatio()
	{
		// On a screen with two pixels for each one of the stage, all of it is twice as large: the map, and how far it moves
		var map = new BitmapData(4, 2, false, 0x808080);
		map.setPixel(1, 0, 0xC08080);
		map.setPixel(2, 1, 0x80C080);
		var source = new BitmapData(6, 4, true, 0);
		var largeSource = new BitmapData(12, 8, true, 0);

		for (y in 0...8)
		{
			for (x in 0...12)
			{
				var color = 0xFF000000 | (Std.int(x / 2) * 40 << 16) | (Std.int(y / 2) * 60 << 8);
				source.setPixel32(Std.int(x / 2), Std.int(y / 2), color);
				largeSource.setPixel32(x, y, color);
			}
		}

		for (mode in [DisplacementMapFilterMode.WRAP, DisplacementMapFilterMode.CLAMP, DisplacementMapFilterMode.COLOR])
		{
			var filter = new DisplacementMapFilter(map, new Point(1, 1), 1, 2, 8, 4, mode, 0xFF8000, 1);
			var target = new BitmapData(6, 4, true, 0);
			filter.__applyFilter(target, source, source.rect, new Point());

			filter.__pixelRatio = 2;
			var largeTarget = new BitmapData(12, 8, true, 0);
			filter.__applyFilter(largeTarget, largeSource, largeSource.rect, new Point());

			var different = 0;
			var moved = 0;
			for (y in 0...8)
			{
				for (x in 0...12)
				{
					var pixel = largeTarget.getPixel32(x, y);
					if (pixel != target.getPixel32(Std.int(x / 2), Std.int(y / 2))) different++;
					if (pixel != largeSource.getPixel32(x, y)) moved++;
				}
			}
			Assert.equals(0, different);
			Assert.equals(8, moved);
		}
	}

	@:access(openfl.filters.DisplacementMapFilter)
	public function test_room()
	{
		var map = new BitmapData(10, 10, false, 0x000000);
		Assert.equals(50, new DisplacementMapFilter(map, null, 1, 1, 100, 100, COLOR).__leftExtension);
		// not more than a texture can hold
		Assert.equals(2048, new DisplacementMapFilter(map, null, 1, 1, 60000, 60000, COLOR).__leftExtension);
		Assert.equals(0, new DisplacementMapFilter(map, null, 1, 1, 60000, 60000, WRAP).__leftExtension);

		var filter = new DisplacementMapFilter(map, null, 1, 1, 100, 100, COLOR);
		var clone:DisplacementMapFilter = cast filter.clone();
		Assert.equals(50, clone.__leftExtension);
		Assert.isTrue(clone.mapBitmap == map);
		clone.mapBitmap = new BitmapData(10, 10, false, 0x808080);
		Assert.equals(0, clone.__leftExtension);
		Assert.equals(50, filter.__leftExtension);
	}
	#end

	private static function getValues(filter:DisplacementMapFilter):String
	{
		return [filter.mapPoint.x, filter.mapPoint.y, filter.scaleX, filter.scaleY, filter.color, filter.alpha].join(" ");
	}
}

package;

import openfl.display.BitmapData;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;
import openfl.filters.GradientBevelFilter;
import openfl.filters.GradientGlowFilter;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

/**
	The pixels that BitmapData.applyFilter() gives. The ones expected are from AIR 32.
**/
class FilterPixelsTest extends Test
{
	// the bitmap as text, with one string for each row
	private static function getRows(bitmapData:BitmapData, shift:Int = 0):Array<String>
	{
		return [
			for (y in 0...bitmapData.height)
				[
					for (x in 0...bitmapData.width) StringTools.hex(bitmapData.getPixel32(x, y) >>> shift).toLowerCase()
				].join(" ")
		];
	}

	public function test_blur()
	{
		// the alpha of a bar of 8 pixels
		var source = new BitmapData(20, 1, true, 0);
		source.fillRect(new Rectangle(6, 0, 8, 1), 0xFFFF0000);
		var bitmapData = new BitmapData(20, 1, true, 0);
		var getRow = function(blur:Float, quality:Int):String
		{
			bitmapData.applyFilter(source, source.rect, new Point(), new BlurFilter(blur, 0, quality));
			return getRows(bitmapData, 24)[0];
		}

		Assert.equals("0 0 0 0 0 3f bf ff ff ff ff ff ff bf 3f 0 0 0 0 0", getRow(2, 1));
		Assert.equals("0 0 0 0 f 4f af ef ff ff ff ff ef af 4f f 0 0 0 0", getRow(2, 2));
		Assert.equals("0 0 0 9 25 5e a0 d9 f5 ff ff f5 d9 a0 5e 25 9 0 0 0", getRow(3, 3));
		Assert.equals("0 0 0 0 1f 5f 9f df ff ff ff ff df 9f 5f 1f 0 0 0 0", getRow(4, 1));
		Assert.equals("0 3 b 1e 3e 68 96 c0 df ef ef df c0 96 68 3e 1e b 3 0", getRow(4, 3));
		Assert.equals("1 8 16 2c 48 6b 92 b6 d0 de de d0 b6 92 6b 48 2c 16 8 1", getRow(6, 2));
		Assert.equals("1b 26 34 46 5a 6f 82 93 a0 a7 a7 a0 93 82 6f 5a 46 34 26 1b", getRow(8, 3));

		// every color is blurred, multiplied by its alpha
		source = new BitmapData(12, 12, true, 0);
		source.fillRect(new Rectangle(4, 4, 4, 4), 0xC0FF8040);
		source.setPixel32(5, 5, 0xFF0000FF);
		bitmapData = new BitmapData(12, 12, true, 0);
		bitmapData.applyFilter(source, source.rect, new Point(), new BlurFilter(5, 3.5, 2));
		assertRows([
			"0 0 0 0 0 0 0 0 0 0 0 0",
			"0 0 27f0000 3ff5500 4ff7f40 5ff6633 5ff6633 4ff7f40 3ff5500 27f0000 0 0",
			"0 3ff5500 7db6d49 cea6a40 11f0694b 14e5734c 14e5734c 11f0784b cff6a40 7ff6d24 3ff5500 0",
			"2ff0000 8df4040 11d2694b 1ce46d52 28df6c53 2ede6953 2ee36f4e 28e56c4c 1ced6d49 10ef7040 7ff6d24 2ff0000",
			"3ff5500 ec85b49 1cdb6452 30df6a50 44dd6d52 4edb6c55 4de46d53 43e8724c 30e4704a 1ce46d49 dff7627 3ff5500",
			"5ff3300 11e1694b 24dc6a55 3dde6d4f 56de6e53 63db6c55 62e26d51 55e76f4e 3cea7348 23e97549 10ff7f30 5ff3300",
			"5ff3300 11e1693c 24dc6a4e 3ce56e4c 55e76f4e 62e27051 61ea714c 55ea724b 3cee7348 23f07542 10ff7f30 5ff3300",
			"3ff5500 deb623b 1ce46d49 2fef7246 43ec7248 4de8704c 4cee754a 43f07244 2ff47741 1ced6d40 dff7627 3ff5500",
			"2ff0000 7ff6d24 10ef7040 1cf67640 27f87641 2df47744 2df47744 27f87641 1cf67637 10ff7030 7ff6d24 2ff0000",
			"0 3ff5500 7ff6d24 cff6a2a 11ff783c 14f27340 14ff7333 11ff783c cff6a2a 7ff6d24 3ff5500 0",
			"0 0 2ff0000 3ff5500 4ff7f00 5ff6633 5ff6633 4ff7f00 3ff5500 2ff0000 0 0",
			"0 0 0 0 0 0 0 0 0 0 0 0"
		], bitmapData);
	}

	public function test_blurInPlace()
	{
		// A bitmap that is blurred into itself: outside is what is at its edges, and no blur is larger than half of it. With
		// one pass and a larger blur than the bitmap it is as with another bitmap.
		var getRow = function(blur:Float, quality:Int, width:Int):String
		{
			var bitmapData = new BitmapData(width, 1, true, 0);
			bitmapData.setPixel32(Std.int(width / 3), 0, 0xFFFF0000);
			bitmapData.setPixel32(width - 1, 0, 0x80FF0000);
			bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new BlurFilter(blur, 0, quality));
			return [for (x in 0...width) bitmapData.getPixel32(x, 0) >>> 24].join(" ");
		}

		Assert.equals("42 191 149", getRow(3, 1, 3));
		Assert.equals("0 28 56 85 56 28 14 42 70", getRow(3, 2, 9));
		Assert.equals("76 76 76", getRow(5, 1, 3));
		Assert.equals("76 102 76 38 89", getRow(5, 1, 5));
		Assert.equals("31 31 39 47 47 47 31", getRow(8, 1, 7));
		Assert.equals("31 63 63 63 31 16 48 80", getRow(8, 1, 8));
		Assert.equals("0 36 36 36 36 36 36 36 0 0 18 36 54 73", getRow(8, 1, 14));
		Assert.equals("0 0 0 0 0 15 31 31 31 31 31 31 31 15 0 0 0 0 0 0 0 0 8 24 40 56 72", getRow(8, 1, 27));
		Assert.equals("255 128", getRow(8, 2, 2));
		Assert.equals("37 52 64 57 52 55 67", getRow(8, 2, 7));
		Assert.equals("7 11 15 19 23 27 29 27 23 19 15 12 10 10 13 20 29 38 47 56", getRow(8, 2, 20));
		Assert.equals("5 7 8 10 11 13 14 16 17 19 17 16 14 13 12 12 13 14 17 20 23 27 31 36 41 47 52", getRow(13, 2, 27));

		var check = function(width:Int, height:Int, blurX:Float, blurY:Float, quality:Int, rows:Array<String>)
		{
			var bitmapData = new BitmapData(width, height, true, 0);
			bitmapData.setPixel32(0, 0, 0xFFFF0000);
			bitmapData.setPixel32(width - 1, height - 1, 0x800000FF);
			bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new BlurFilter(blurX, blurY, quality));
			assertRows(rows, bitmapData);
		}
		check(4, 12, 8, 4, 1, [
			"7ff0000 7ff0000 7ff0000 7ff0000",
			"7ff0000 7ff0000 7ff0000 7ff0000",
			"3ff0000 3ff0000 3ff0000 3ff0000",
			"0 0 0 0",
			"0 0 0 0",
			"0 0 0 0",
			"0 0 0 0",
			"0 0 0 0",
			"0 0 0 0",
			"20000ff 20000ff 20000ff 20000ff",
			"40000ff 40000ff 40000ff 40000ff",
			"40000ff 40000ff 40000ff 40000ff"
		]);
		check(12, 4, 4, 8, 1, [
			"7ff0000 7ff0000 3ff0000 0 0 0 0 0 0 20000ff 40000ff 40000ff",
			"7ff0000 7ff0000 3ff0000 0 0 0 0 0 0 20000ff 40000ff 40000ff",
			"7ff0000 7ff0000 3ff0000 0 0 0 0 0 0 20000ff 40000ff 40000ff",
			"7ff0000 7ff0000 3ff0000 0 0 0 0 0 0 20000ff 40000ff 40000ff"
		]);
		check(4, 12, 8, 4, 2, [
			"4fff0000 27ff0000 7ff0000 0",
			"38ff0000 1bff0000 4ff0000 0",
			"1fff0000 fff0000 2ff0000 0",
			"cff0000 5ff0000 0 0",
			"2ff0000 1ff0000 0 0",
			"0 0 0 0",
			"0 0 0 0",
			"0 0 0 10000ff",
			"0 0 30000ff 60000ff",
			"0 10000ff 80000ff 100000ff",
			"0 20000ff e0000ff 1c0000ff",
			"0 40000ff 140000ff 280000ff"
		]);
		check(4, 4, 8, 8, 1, [
			"5990066 5990066 5990066 5990066",
			"5990066 5990066 5990066 5990066",
			"5990066 5990066 5990066 5990066",
			"5990066 5990066 5990066 5990066"
		]);

		// the edges of an opaque bitmap stay opaque
		var bitmapData = new BitmapData(24, 1, false, 0x336699);
		bitmapData.setPixel(3, 0, 0xFF0000);
		bitmapData.setPixel(0, 0, 0xFF00FF);
		bitmapData.applyFilter(bitmapData, bitmapData.rect, new Point(), new BlurFilter(5, 0, 1));
		Assert.equals("ffad28d6 ffad28a3 ff843d8e ff5b517a ff5b517a ff5b517a ff336699", getRows(bitmapData)[0].substr(0, 62));

		// also with a rect that is larger
		for (rect in [new Rectangle(-3, -3, 30, 30), new Rectangle(0, 0, 40, 40)])
		{
			bitmapData = new BitmapData(12, 2, true, 0xFFFF0000);
			bitmapData.applyFilter(bitmapData, rect, rect.topLeft, new BlurFilter(5, 0, 1));
			Assert.equals(0xFFFF0000, bitmapData.getPixel32(0, 0));
			Assert.equals(0xFFFF0000, bitmapData.getPixel32(11, 1));
		}

		// but not where only a part of it is blurred
		bitmapData = new BitmapData(24, 1, true, 0xFF336699);
		bitmapData.applyFilter(bitmapData, new Rectangle(0, 0, 12, 1), new Point(), new BlurFilter(5, 0, 1));
		Assert.equals(0x99, bitmapData.getPixel32(0, 0) >>> 24);
		Assert.equals(0xCC, bitmapData.getPixel32(1, 0) >>> 24);
		Assert.equals(0xFF, bitmapData.getPixel32(2, 0) >>> 24);
	}

	public function test_blurOfAWholeBitmap()
	{
		// Where all of the target is written, it does not get fainter at its edges, also if the source is another bitmap
		var getRow = function(isFull:Bool, blur:Float, quality:Int, width:Int):String
		{
			var source = new BitmapData(width, 1, true, isFull ? 0xFFFF0000 : 0);
			source.setPixel32(2, 0, isFull ? 0 : 0xFFFF0000);
			var bitmapData = new BitmapData(width, 1, true, 0);
			bitmapData.applyFilter(source, source.rect, new Point(), new BlurFilter(blur, 0, quality));
			return [for (x in 0...width) bitmapData.getPixel32(x, 0) >>> 24].join(" ");
		}

		Assert.equals("204 204 204 204 204 255 255 255 255 255 255 255", getRow(true, 5, 1, 12));
		Assert.equals("204 206 210 216 224 234 242 248 252 255 255 255", getRow(true, 5, 3, 12));
		Assert.equals("212 212 212 212 212 233 255 255 255 255 255 255", getRow(true, 8, 1, 12));
		Assert.equals("223 223 224 227 231 235 239 243 247 251 254 255 255 255 255 255 255 255 255 255", getRow(true, 8, 2, 20));
		Assert.equals("51 51 51 51 51 0 0 0 0 0 0 0", getRow(false, 5, 1, 12));
		Assert.equals("51 48 44 38 30 20 12 6 2 0 0 0", getRow(false, 5, 3, 12));
		Assert.equals("42 42 42 42 42 21 0 0 0 0 0 0", getRow(false, 8, 1, 12));
		Assert.equals("31 31 30 27 23 19 15 11 7 3 0 0 0 0 0 0 0 0 0 0", getRow(false, 8, 2, 20));
	}

	public function test_blurOfAPart()
	{
		// what lies around the rect counts, and what the blur reaches is written: "-" is what is left as it was
		var source = new BitmapData(40, 1, true, 0);
		for (i in 0...8) source.fillRect(new Rectangle(i * 5, 0, 3, 1), 0xFFFF0000);
		var getRow = function(quality:Int, x:Int, width:Int, destX:Int):String
		{
			var bitmapData = new BitmapData(20, 1, true, 0xFF00FF00);
			bitmapData.applyFilter(source, new Rectangle(x, 0, width, 1), new Point(destX, 0), new BlurFilter(5, 0, quality));
			var row = [];
			for (i in 0...20)
			{
				var pixel = bitmapData.getPixel32(i, 0);
				row.push(pixel == 0xFF00FF00 ? "-" : Std.string(pixel >>> 24));
			}
			return row.join(" ");
		}

		Assert.equals("255 204 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 102 51", getRow(1, 0, 40, 0));
		Assert.equals("- - - 0 51 102 153 153 153 153 153 153 153 153 153 153 153 153 153 153", getRow(1, 0, 40, 6));
		Assert.equals("255 204 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 102 51", getRow(1, 0, 20, 0));
		Assert.equals("- - - 0 51 102 153 153 153 153 153 153 153 153 153 153 153 153 153 153", getRow(1, 0, 20, 6));
		Assert.equals("51 102 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 204 255", getRow(1, 8, 20, 0));
		Assert.equals("- - - 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153", getRow(1, 8, 20, 6));
		Assert.equals("153 153 153 153 153 153 153 153 153 - - - - - - - - - - -", getRow(1, 8, 6, 0));
		Assert.equals("- - - 153 153 153 153 153 153 153 153 153 153 153 153 - - - - -", getRow(1, 8, 6, 6));
		Assert.equals("224 204 183 163 153 153 153 153 153 153 153 153 153 153 153 153 142 122 102 81", getRow(2, 0, 40, 0));
		Assert.equals("- 0 10 30 61 91 122 142 153 153 153 153 153 153 153 153 153 153 153 153", getRow(2, 0, 40, 6));
		Assert.equals("224 204 183 163 153 153 153 153 153 153 153 153 153 153 153 153 142 122 102 81", getRow(2, 0, 20, 0));
		Assert.equals("- 0 10 30 61 91 122 142 153 153 153 153 153 153 153 153 153 153 153 153", getRow(2, 0, 20, 6));
		Assert.equals("81 102 122 142 153 153 153 153 153 153 153 153 153 153 153 153 163 183 204 224", getRow(2, 8, 20, 0));
		Assert.equals("- 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153", getRow(2, 8, 20, 6));
		Assert.equals("153 153 153 153 153 153 153 153 153 153 153 - - - - - - - - -", getRow(2, 8, 6, 0));
		Assert.equals("- 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 - - -", getRow(2, 8, 6, 6));
		Assert.equals("211 199 185 171 161 155 153 153 153 153 153 153 153 153 150 144 134 120 105 93", getRow(3, 0, 40, 0));
		Assert.equals("2 8 20 38 62 89 113 132 144 150 153 153 153 153 153 150 146 140 134 128", getRow(3, 0, 40, 6));
		Assert.equals("211 199 185 171 161 155 153 153 153 153 153 153 153 153 150 144 134 120 105 93", getRow(3, 0, 20, 0));
		Assert.equals("2 8 20 38 62 89 113 132 144 150 153 153 153 153 153 150 146 140 134 128", getRow(3, 0, 20, 6));
		Assert.equals("93 105 120 134 144 150 153 153 153 153 153 153 153 153 155 161 171 185 199 211", getRow(3, 8, 20, 0));
		Assert.equals("153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 155 159 165 171 177", getRow(3, 8, 20, 6));
		Assert.equals("153 153 153 153 153 153 153 153 153 153 153 153 153 - - - - - - -", getRow(3, 8, 6, 0));
		Assert.equals("144 150 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 153 -", getRow(3, 8, 6, 6));

		// also with an empty rect
		var bitmapData = new BitmapData(20, 1, true, 0xFF00FF00);
		bitmapData.applyFilter(source, new Rectangle(8, 0, 0, 0), new Point(8, 0), new BlurFilter(5, 0, 1));
		Assert.equals(0xFF00FF00, bitmapData.getPixel32(4, 0));
		Assert.equals(0x99, bitmapData.getPixel32(5, 0) >>> 24);
		Assert.equals(0x99, bitmapData.getPixel32(10, 0) >>> 24);
		Assert.equals(0xFF00FF00, bitmapData.getPixel32(11, 0));
	}

	// A color with little alpha is not kept exactly, so what is compared is what it is drawn with
	private static function assertRows(expected:Array<String>, bitmapData:BitmapData):Void
	{
		for (y in 0...expected.length)
		{
			var colors = expected[y].split(" ");
			for (x in 0...colors.length)
			{
				var color = Std.parseInt("0x" + colors[x]);
				var pixel = bitmapData.getPixel32(x, y);
				var alpha = color >>> 24;
				var isSame = alpha == pixel >>> 24;
				for (shift in [16, 8, 0])
				{
					if (Math.abs(((color >> shift) & 0xFF) - ((pixel >> shift) & 0xFF)) * alpha > 0xFF) isSame = false;
				}
				Assert.isTrue(isSame, x + " " + y + ": " + StringTools.hex(pixel, 8) + " for " + colors[x]);
			}
		}
	}

	public function test_glow()
	{
		check(new GlowFilter(0x3366CC, 0.7, 4, 2, 2, 2), [
			"183560ca 403468cb 7b3465cb ffff0000 ffff0000 ffff0000 b23366cb ffff0000 ffff0000 743265ca 3d3268cd 183560ca",
			"0a3366cc 1b2f68c6 343167c9 a8ceda30 b5c2d23b bcbece41 bcbece41 b5c2d23b a8ceda30 343167c9 1b2f68c6 0a3366cc"
		]);
		check(new GlowFilter(0x3366CC, 0.7, 4, 4, 1, 1, false, true), [
			"00000000 113c69d2 363463cb 00000000 00000000 00000000 853465cb 00000000 00000000 363463cb 113c69d2 00000000",
			"00000000 084060bf 18356aca 143366cc 1d3561ca 212e64c9 212e64c9 1d3561ca 143366cc 18356aca 084060bf 00000000"
		]);
		check(new GlowFilter(0x3366CC, 1, 4, 4, 2, 1, true), [
			"00000000 00000000 00000000 ff3764c8 ff7d4182 ff9a3265 00000000 ff71478e ff3366cc 00000000 00000000 00000000",
			"00000000 00000000 00000000 803466cb 803466cb 803466cb 803466cb 803466cb 803466cb 00000000 00000000 00000000"
		]);
		check(new GlowFilter(0x3366CC, 0.5, 4, 4, 2, 1, true, true), [
			"00000000 00000000 00000000 7d3366cc 513265cc 3f3165ca 00000000 593167cb 7f3266cd 00000000 00000000 00000000",
			"00000000 00000000 00000000 403468cb 403468cb 403468cb 403468cb 403468cb 403468cb 00000000 00000000 00000000"
		]);
	}

	public function test_shadow()
	{
		check(new DropShadowFilter(3, 45, 0x3366CC, 0.7, 4, 2, 2, 2), [
			"00000000 00000000 04407fbf ffff0000 ffff0000 ffff0000 4a3467cb ffff0000 ffff0000 4b3366cc 3b3463cb 263665c9",
			"00000000 0100ffff 123963c6 9bdbe523 b5c3d23c d4aec150 d9abbf53 d9abbf53 d9abbf53 b23366cb b13466cb 753466cd"
		]);
		check(new DropShadowFilter(2, 0, 0x3366CC, 1, 4, 4, 1, 1, false, true), [
			"00000000 00000000 00000000 00000000 00000000 00000000 ad3466cb 00000000 00000000 a53366cc 793365cc 4d3267cd",
			"00000000 00000000 00000000 053366cc 112d69d2 1d356aca 293263cd 2f3167ce 2f3167ce 533465cb 3b3468cb 233366cc"
		]);
		check(new DropShadowFilter(2, 0, 0x3366CC, 1, 4, 4, 1, 1, false, false, true), [
			"00000000 00000000 00000000 193366cc 4d3267cd 813367cc ad3466cb bf3365cc bf3365cc a53366cc 793365cc 4d3267cd",
			"00000000 00000000 00000000 0b2e5dd1 233366cc 3b3468cb 533465cb 5f3366cc 5f3366cc 533465cb 3b3468cb 233366cc"
		]);
		check(new DropShadowFilter(2, 90, 0x3366CC, 1, 4, 4, 1, 1, true), [
			"00000000 00000000 00000000 ff634e9c ff73468c ff794386 00000000 ff70488f ff60509f 00000000 00000000 00000000",
			"00000000 00000000 00000000 809bb364 80bdcd42 80cdd932 80cdd932 80b7c948 8095af6a 00000000 00000000 00000000"
		]);
		check(new DropShadowFilter(2, 90, 0x3366CC, 0.5, 4, 4, 1, 1, true, true), [
			"00000000 00000000 00000000 613266cd 573267cd 533165ce 00000000 593467ce 633367ce 00000000 00000000 00000000",
			"00000000 00000000 00000000 1f316bce 143366cc 103070cf 103070cf 163a68d1 21366cd1 00000000 00000000 00000000"
		]);
	}

	public function test_bevel()
	{
		check(new BevelFilter(2, 45, 0xFFCC00, 1, 0x003366, 0.8, 2, 2), [
			"00000000 00000000 00000000 ffff8a00 ffff5700 ffff2e00 00000000 fff10305 ffb20f1f 00000000 00000000 00000000",
			"00000000 00000000 00000000 80f9f904 80bdc91a 8089a130 807c9536 807c9536 80748f38 00000000 00000000 00000000"
		]);
		check(new BevelFilter(2, 45, 0xFFCC00, 1, 0x003366, 0.8, 4, 4, 2, 2, "outer"), [
			"58ffcb00 8effcc00 b6ffcc00 ffff0000 ffff0000 ffff0000 14ffcc00 ffff0000 ffff0000 5b003268 50003366 33003269",
			"18ffca00 1effcc00 10ffcf00 88f0f206 9eced813 b9b0bf20 cd9fb227 da95ab2a d996ab2a 9a003366 72003367 43003567"
		]);
		check(new BevelFilter(1, 0, 0xFFCC00, 1, 0x003366, 0.8, 4, 2, 1, 1, "full", true), [
			"1fffce00 5fffcc00 80ffcb00 70ffcd00 40ffcb00 10ffcf00 1a003162 40003468 4d003267 5a003366 4c003268 19003366",
			"0cffd400 24ffcd00 30ffca00 30ffca00 24ffcd00 0cffd400 0a003366 1d00356a 26003665 26003665 1d00356a 0a003366"
		]);
	}

	public function test_gradientGlow()
	{
		check(new GradientGlowFilter(0, 45, [0xFF0000, 0xFFFF00, 0x0000FF], [0, 0.5, 1], [0, 100, 255], 4, 4, 1, 2, "outer"), [
			"0fff1100 2bff5300 53ffa900 ffff0000 ffff0000 ffff0000 a4b3b34b ffff0000 ffff0000 51ffa400 29ff5100 0fff1100",
			"08ff0000 19ff3300 31ff6300 a6ffe800 b2fef000 b9fef600 b8fef600 b2feef00 a6ffe800 31ff6300 19ff3300 08ff0000"
		]);
		check(new GradientGlowFilter(3, 0, [0x00FF00, 0x0000FF], [0, 1], [50, 200], 2, 4, 2, 1, "full"), [
			"00000000 00000000 00000000 ffff0000 ffff0000 ffa7391e ff0000ff ff0000ff ff0000ff ff0000ff ff0000ff ff0000ff",
			"00000000 00000000 00000000 80ffff00 80ffff00 80ffff00 ce3e8875 f70919e5 f70919e5 ee0010ee ee0010ee 9c00629b"
		]);
		check(new GradientGlowFilter(2, 90, [0x00FF00, 0x0000FF], [1, 0.5], [0, 255], 4, 4, 1, 1, "inner"), [
			"00000000 00000000 00000000 ff1ead34 ff289442 ff2c8b48 00000000 ff26993f ff1cb230 00000000 00000000 00000000",
			"00000000 00000000 00000000 80429f60 80588d72 80608778 80608778 80548f70 803ea35c 00000000 00000000 00000000"
		]);
		check(new GradientGlowFilter(2, 90, [0x00FF00, 0x0000FF], [0.2, 1], [0, 255], 4, 4, 1, 1, "outer", true), [
			"3300ff00 3b00f609 4f00db20 00000000 00000000 00000000 7800a857 00000000 00000000 4f00db20 3b00f609 3300ff00",
			"3300ff00 4700e619 7000b14b 4d007e81 5e0051ad 65003fc0 65003fc0 5b005aa5 49008577 7000b14b 4700e619 3300ff00"
		]);
	}

	public function test_gradientBevel()
	{
		check(new GradientBevelFilter(2, 45, [0xFFFFFF, 0xFF0000, 0x000000], [1, 0, 1], [0, 128, 255], 2, 2), [
			"00000000 00000000 00000000 ff8a0000 ffd10000 fff20000 00000000 ffff0101 ffff2323 00000000 00000000 00000000",
			"00000000 00000000 00000000 80fff700 80ffc71a 80ffbf54 80ffc36a 80ffc36a 80ffc776 00000000 00000000 00000000"
		]);
		check(new GradientBevelFilter(2, 45, [0xFFFFFF, 0x00FF00, 0x000000], [1, 0.2, 1], [0, 128, 255], 4, 4, 1, 1, "full"), [
			"5400d400 7900a600 96008100 ff664b00 ff774f00 ff974d00 4100eb00 ffbf4707 ffb36216 6d48ff48 6239ff39 4a1cff1c",
			"3700fa00 3f00ef00 3c00f200 9f9fff05 b091fe1e c296ff44 cea2fe65 d5aaff76 d3a8ff73 9277ff77 7451ff51 5225ff25"
		]);
		check(new GradientBevelFilter(1, 0, [0xFFFFFF, 0x00FF00, 0x000000], [1, 0, 1], [0, 128, 255], 4, 2, 2, 3, "outer", true), [
			"5400aa00 76008800 86007800 00000000 00000000 00000000 2522ff22 00000000 00000000 8382ff82 7171ff71 4f4dff4d",
			"2600d700 3a00c600 4400bb00 2000bf00 1700d300 0800df00 0800ff00 162eff2e 1e3bff3b 4341ff41 3936ff36 2522ff22"
		]);
	}

	// the rows expected are those at 3 and at 6 of an image with a hole and with a part that is half transparent
	private static function check(filter:BitmapFilter, rows:Array<String>, ?pos:haxe.PosInfos):Void
	{
		var source = new BitmapData(12, 10, true, 0);
		source.fillRect(new Rectangle(3, 2, 6, 5), 0xFFFF0000);
		source.fillRect(new Rectangle(3, 5, 6, 2), 0x80FFFF00);
		source.setPixel32(6, 3, 0);

		var result = new BitmapData(12, 10, true, 0);
		result.applyFilter(source, source.rect, new Point(), filter);

		for (i in 0...2)
		{
			var y = i == 0 ? 3 : 6;
			var pixels = [for (x in 0...12) result.getPixel32(x, y)];
			var expected = [for (pixel in rows[i].split(" ")) Std.parseInt("0x" + pixel)];
			var difference = 0;

			for (x in 0...12)
			{
				var most = getDifference(expected[x], pixels[x]);
				if (most > difference) difference = most;
			}

			Assert.isTrue(difference <= 2, "row " + y + " is " + [for (pixel in pixels) StringTools.hex(pixel, 8).toLowerCase()].join(" "), pos);
		}
	}

	// how far apart the alphas and the visible parts of the colors are
	private static function getDifference(first:Int, second:Int):Int
	{
		var firstAlpha = first >>> 24;
		var secondAlpha = second >>> 24;
		var most = Math.abs(firstAlpha - secondAlpha);

		for (shift in [16, 8, 0])
		{
			most = Math.max(most, Math.abs(((first >> shift) & 0xFF) * firstAlpha - ((second >> shift) & 0xFF) * secondAlpha) / 0xFF);
		}

		return Math.round(most);
	}

	#if !flash
	@:access(openfl.filters.BitmapFilter)
	public function test_pixelRatio()
	{
		// On a stage that is shown larger, AIR gives the very pixels of a filter whose distance is multiplied by that, and
		// whose blur reaches that much further past each pixel: 1 more than (blur - 1) times that, and 255 at most
		var create = function(scale:Float):Array<BitmapFilter>
		{
			var blur = function(value:Float):Float return (value - 1) * scale + 1;
			return [
				new BlurFilter(blur(8), blur(8), 1),
				new BlurFilter(blur(5), blur(3), 2),
				new BlurFilter(1, 1, 1),
				new BlurFilter(blur(200), 1, 1),
				new GlowFilter(0xFF0000, 1, blur(6), blur(6), 2, 1),
				new GlowFilter(0xFF0000, 1, blur(6), blur(3), 2, 2, true),
				new DropShadowFilter(3 * scale, 90, 0, 1, blur(4), blur(4), 1, 1),
				new DropShadowFilter(4 * scale, 0, 0, 1, 0, 0, 1, 1),
				new DropShadowFilter(3 * scale, 180, 0, 1, blur(4), blur(4), 1, 1, true),
				new BevelFilter(4 * scale, 45, 0xFFFFFF, 1, 0, 1, blur(4), blur(4), 1, 1),
				new BevelFilter(4 * scale, 200, 0xFFFFFF, 1, 0, 1, blur(4), blur(4), 1, 1, "outer"),
				new GradientGlowFilter(3 * scale, 0, [0xFF0000, 0x00FF00], [0, 1], [0, 255], blur(6), blur(6), 1, 1),
				new GradientBevelFilter(3 * scale, 90, [0xFF0000, 0, 0x00FF00], [1, 0, 1], [0, 128, 255], blur(4), blur(4), 1, 1)
			];
		}

		for (ratio in [0.5, 1.5, 2, 3])
		{
			var size = Std.int(48 * ratio);
			var source = new BitmapData(size, size, true, 0);
			source.fillRect(new Rectangle(Std.int(16 * ratio), Std.int(16 * ratio), Std.int(16 * ratio), Std.int(16 * ratio)), 0xFF3366CC);
			var filters = create(1);
			var scaledFilters = create(ratio);

			for (i in 0...filters.length)
			{
				var expected = scaledFilters[i].__applyFilter(new BitmapData(size, size, true, 0), source, source.rect, new Point());

				filters[i].__pixelRatio = ratio;
				var actual = filters[i].__applyFilter(new BitmapData(size, size, true, 0), source, source.rect, new Point());

				Assert.isTrue(expected.compare(actual) == 0, "filter " + i + " at " + ratio);
			}
		}
	}
	#end
}

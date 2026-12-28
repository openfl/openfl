package;

import openfl.display.BitmapData;
import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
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
}

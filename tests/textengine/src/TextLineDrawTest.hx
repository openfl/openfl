package;

import openfl.display.BitmapData;
import openfl.display.Shape;
import openfl.geom.Matrix;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.TextBaseline;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.text.engine.TextRotation;
import utest.Assert;

/**
	Where the letters of a line are drawn. The values are what AIR 32 gives with the font in
	OpenFL's assets folder.
**/
class TextLineDrawTest extends EngineTest
{
	public function setup()
	{
		#if !flash
		TestFonts.register();
		#end
	}

	public function teardown()
	{
		#if !flash
		TestFonts.restore();
		#end
	}

	private function format(size:Float = 40, color:UInt = 0):ElementFormat
	{
		return new ElementFormat(new FontDescription("Noto Serif", FontWeight.NORMAL, FontPosture.NORMAL, FontLookup.EMBEDDED_CFF), size, color);
	}

	private function draw(line:TextLine, x:Float = 20, y:Float = 60, scale:Float = 1):BitmapData
	{
		var bitmap = new BitmapData(200, 200, true, 0);
		bitmap.draw(line, new Matrix(scale, 0, 0, scale, x, y));
		return bitmap;
	}

	private function make(content:ContentElement):TextLine
	{
		return new TextBlock(content).createTextLine();
	}

	/** The box of what is at least half opaque, as left, top, right and bottom. **/
	private function assertInk(expected:Array<Int>, bitmap:BitmapData, ?pos:haxe.PosInfos):Void
	{
		var left = 1000, top = 1000, right = -1, bottom = -1;
		for (y in 0...bitmap.height)
		{
			for (x in 0...bitmap.width)
			{
				if (bitmap.getPixel32(x, y) >>> 24 < 0x80) continue;
				if (x < left) left = x;
				if (x >= right) right = x + 1;
				if (y < top) top = y;
				bottom = y + 1;
			}
		}
		var found = [left, top, right, bottom], isSame = expected.length == 4;
		if (isSame) for (i in 0...4) if (Math.abs(found[i] - expected[i]) > 1) isSame = false;
		Assert.isTrue(isSame, "expected " + expected.join(", ") + " but it is " + found.join(", "), pos);
	}

	public function test_place()
	{
		assertInk([22, 31, 50, 60], draw(make(new TextElement("H", format()))));
		assertInk([20, 31, 126, 70], draw(make(new TextElement("AVx g", format()))));
		assertInk([23, 43, 125, 119], draw(make(new TextElement("Hg", format())), 20, 100, 2));
	}

	public function test_color()
	{
		var line = make(new TextElement("H", format(80, 0x336699)));
		var bitmap = draw(line, 20, 100), found = 0, other = 0;
		for (y in 0...200)
		{
			for (x in 0...200)
			{
				var pixel = bitmap.getPixel32(x, y);
				if (pixel >>> 24 < 0xF0) continue;
				var isSame = Math.abs((pixel >> 16 & 0xFF) - 0x33) < 3 && Math.abs((pixel >> 8 & 0xFF) - 0x66) < 3 && Math.abs((pixel & 0xFF) - 0x99) < 3;
				if (isSame) found++; else other++;
			}
		}
		Assert.isTrue(found > 500, "" + found);
		Assert.equals(0, other);

		var faint = format(80);
		faint.alpha = 0.5;
		bitmap = draw(make(new TextElement("H", faint)), 20, 100);
		var most = 0;
		for (y in 0...200) for (x in 0...200) most = Std.int(Math.max(most, bitmap.getPixel32(x, y) >>> 24));
		Assert.isTrue(Math.abs(most - 128) < 3, "" + most);
	}

	public function test_rotation()
	{
		var block = new TextBlock(new TextElement("Hg", format()));
		block.lineRotation = TextRotation.ROTATE_90;
		assertInk([90, 102, 129, 152], draw(block.createTextLine(), 100, 100));
		block.lineRotation = TextRotation.ROTATE_180;
		assertInk([48, 90, 98, 129], draw(block.createTextLine(), 100, 100));
		block.lineRotation = TextRotation.ROTATE_270;
		assertInk([71, 48, 110, 98], draw(block.createTextLine(), 100, 100));
	}

	public function test_baselines()
	{
		var shifted = format();
		shifted.baselineShift = 12;
		assertInk([22, 43, 50, 72], draw(make(new TextElement("H", shifted))));

		var block = new TextBlock(new TextElement("H", format()));
		block.baselineZero = TextBaseline.ASCENT;
		assertInk([22, 74, 50, 103], draw(block.createTextLine()));

		// beside larger text
		for (baseline in [TextBaseline.ROMAN, TextBaseline.ASCENT, TextBaseline.IDEOGRAPHIC_CENTER, TextBaseline.DESCENT])
		{
			var small = format(20);
			small.dominantBaseline = cast baseline;
			var line = make(new GroupElement(list([new TextElement("H", small), new TextElement(" ", format(60))])));
			if (baseline == TextBaseline.ROMAN) assertInk([21, 46, 35, 60], draw(line));
			if (baseline == TextBaseline.ASCENT) assertInk([21, 3, 35, 17], draw(line));
			if (baseline == TextBaseline.IDEOGRAPHIC_CENTER) assertInk([21, 30, 35, 44], draw(line));
			if (baseline == TextBaseline.DESCENT) assertInk([21, 58, 35, 72], draw(line));
		}
	}

	/** The baseline of the text, and that of the line that it is put on. **/
	public function test_alignmentBaseline()
	{
		var tops = [];
		for (dominant in [TextBaseline.ROMAN, TextBaseline.ASCENT, TextBaseline.DESCENT])
		{
			for (alignment in [TextBaseline.USE_DOMINANT_BASELINE, TextBaseline.ROMAN, TextBaseline.IDEOGRAPHIC_CENTER, TextBaseline.DESCENT])
			{
				var small = format(20);
				small.dominantBaseline = dominant;
				small.alignmentBaseline = alignment;
				var line = make(new GroupElement(list([new TextElement("H", small), new TextElement(" ", format(60))])));
				tops.push(Std.int(draw(line, 20, 100).getColorBoundsRect(0x80000000, 0x80000000, true).y));
			}
		}
		assertTops([86, 86, 63, 104, 43, 107, 84, 125, 98, 80, 57, 98], tops);
	}

	private function assertTops(expected:Array<Int>, found:Array<Int>, ?pos:haxe.PosInfos):Void
	{
		var isSame = expected.length == found.length;
		if (isSame) for (i in 0...found.length) if (Math.abs(expected[i] - found[i]) > 1) isSame = false;
		Assert.isTrue(isSame, "expected " + expected.join(", ") + " but it is " + found.join(", "), pos);
	}

	/** Letters of several looks on a line, one after the other and in between. **/
	public function test_looks()
	{
		function look(text:String, size:Float, color:Int, shift:Float = 0):TextElement
		{
			var format = format(size, color);
			format.baselineShift = shift;
			return new TextElement(text, format);
		}

		var line = make(new GroupElement(list([
			look("H", 40, 0xFF0000),
			look("H", 40, 0x00FF00),
			look("H", 20, 0x00FF00),
			look("H", 20, 0xFF0000, -30),
			look("H", 40, 0x0000FF, 30)
		])));
		var bitmap = draw(line, 20, 60), found = [];
		for (shift in [16, 8, 0])
		{
			// what is mostly of one of the three colors
			var left = 1000, top = 1000, right = -1, bottom = -1;
			for (y in 0...bitmap.height)
			{
				for (x in 0...bitmap.width)
				{
					var pixel = bitmap.getPixel32(x, y);
					if (pixel >>> 24 < 0x80 || pixel >> shift & 0xFF < 0x80) continue;
					if (x < left) left = x;
					if (x >= right) right = x + 1;
					if (y < top) top = y;
					bottom = y + 1;
				}
			}
			for (value in [left, top, right, bottom]) found.push(value);
		}
		assertTops([22, 16, 114, 60, 53, 31, 99, 60, 117, 61, 145, 90], found);
	}

	/** Letters with marks, and letters that are drawn as one, with others after them, also where the text goes from right to left. **/
	public function test_marks()
	{
		assertInk([21, 22, 46, 60], draw(make(new TextElement("X\u0301", format()))));
		assertInk([22, 29, 73, 67], draw(make(new TextElement("o\u0323\u0301H", format()))));
		assertInk([21, 29, 76, 60], draw(make(new TextElement("fi\u00ADH", format()))));
		assertInk([21, 22, 46, 60], draw(make(new TextElement("\u202EX\u0301", format()))));
		assertInk([22, 29, 72, 67], draw(make(new TextElement("\u202Eo\u0323\u0301H", format()))));
	}

	/** Two letters that are drawn as one from right to left, a letter of another font among others, and a space that a font has a sign for. **/
	public function test_fontsOfWindows()
	{
		if (!WindowsFonts.areThere())
		{
			Assert.pass();
			return;
		}
		function look(text:String, font:String):TextElement return new TextElement(text, new ElementFormat(new FontDescription(font), 40));
		assertInk([22, 31, 40, 57], draw(make(look("\u0644\u0627", "Arial"))));
		assertInk([22, 31, 54, 61], draw(make(look("\u0628\u0644\u0627", "Arial"))));
		assertInk([22, 27, 104, 63], draw(make(new TextElement("a\u4E2Da", format()))));
		assertInk([21, 27, 102, 68], draw(make(look("a\u4E2Dg", "Arial"))));
		assertInk([19, 48, 37, 49], draw(make(look("\u1680", "Segoe UI Historic"))));
		assertInk([24, 32, 89, 60], draw(make(look("H\u1680H", "Segoe UI Historic"))));
	}

	/** What reaches out of the box of the line is drawn too. **/
	public function test_overhang()
	{
		assertInk([59, 39, 76, 119], draw(make(new TextElement("j", format(80))), 60, 100));
		assertInk([60, 39, 132, 128], draw(make(new TextElement("\u1EA8g\u0328", format(60))), 60, 100));
		var shifted = format(60);
		shifted.baselineShift = -40;
		assertInk([62, 67, 122, 150], draw(make(new GroupElement(list([new TextElement("H", shifted), new TextElement("H", format(20))]))), 60, 150));
		shifted = format(60);
		shifted.baselineShift = 40;
		assertInk([60, 39, 132, 128], draw(make(new TextElement("\u1EA8g\u0328", shifted)), 60, 60));
		var block = new TextBlock(new TextElement("\u1EA8g\u0328", format(60)));
		block.baselineZero = TextBaseline.ASCENT;
		assertInk([60, 63, 132, 152], draw(block.createTextLine(), 60, 60));
		block.baselineZero = TextBaseline.DESCENT;
		assertInk([60, 71, 132, 161], draw(block.createTextLine(), 60, 150));

		#if !flash
		// one that cannot be placed is not drawn, but the others are. AIR 32 cuts it off at the top of the line
		shifted = format(60);
		shifted.baselineShift = Math.NaN;
		assertInk([109, 136, 123, 150], draw(make(new GroupElement(list([new TextElement("H", shifted), new TextElement("H", format(20))]))), 60, 150));
		#end
	}

	public function test_hyphen()
	{
		var block = new TextBlock(new GroupElement(list([
			new TextElement("H\u00AD", format(40, 0xFF0000)),
			new TextElement("HH\u00ADH", format(20, 0x0000FF))
		])));
		var line = block.createTextLine(null, 60);
		Assert.equals(2, line.rawTextLength);
		assertInk([22, 31, 63, 60], draw(line));
		line = block.createTextLine(line, 45);
		Assert.equals(3, line.rawTextLength);
		assertInk([21, 46, 57, 60], draw(line));
		line = block.createTextLine();
		assertInk([22, 31, 98, 60], draw(line));
	}

	/** A line that is made again is drawn anew. **/
	public function test_recreated()
	{
		var element = new TextElement("H", format()), block = new TextBlock(element), line = block.createTextLine();
		var bitmap = draw(line);
		Assert.isFalse(bitmap.getColorBoundsRect(0xFF000000, 0, false).isEmpty());
		element.text = "HH";
		block.recreateTextLine(line);
		assertInk([22, 31, 82, 60], draw(line));
		element.text = " ";
		block.recreateTextLine(line);
		Assert.isTrue(draw(line).getColorBoundsRect(0xFF000000, 0, false).isEmpty());
	}

	public function test_graphic()
	{
		var shape = new Shape();
		shape.graphics.beginFill(0xFF0000);
		shape.graphics.drawRect(0, 0, 10, 30);
		var line = make(new GroupElement(list([new TextElement(" ", format()), new GraphicElement(shape, 10, 30, format())])));
		assertInk([30, 30, 40, 60], draw(line));
	}

	public function test_tracking()
	{
		var tracked = format();
		tracked.trackingRight = 20;
		assertInk([22, 31, 102, 60], draw(make(new TextElement("HH", tracked))));
		tracked = format();
		tracked.trackingLeft = 20;
		assertInk([22, 31, 102, 60], draw(make(new TextElement("HH", tracked))));
		// kerning
		assertInk([20, 43, 124, 100], draw(make(new TextElement("AV", format(80))), 20, 100));
		assertInk([20, 43, 124, 100], draw(make(new TextElement("VA", format(80))), 20, 100));
		// and from right to left, on a line that is not the last one
		assertInk([20, 43, 174, 100], draw(new TextBlock(new TextElement("\u202EAVAVAV", format(80))).createTextLine(null, 148), 20, 100));
	}

	public function test_emptyLines()
	{
		for (value in [" ", "\n", "\t"])
		{
			var bitmap = draw(make(new TextElement(value, format())));
			Assert.isTrue(bitmap.getColorBoundsRect(0xFF000000, 0, false).isEmpty());
		}
	}
}

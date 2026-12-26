package;

#if !flash
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.text._internal.TextFieldLayout;
import openfl.text._internal.TextFormatRange;
import openfl.text._internal.TextUnicode;
import utest.Assert;
import utest.Test;

/**
	The lines and letters of a field. The values are what a TextField of AIR 32 gives with
	the font in OpenFL's assets folder embedded.
**/
class TextFieldLayoutTest extends Test
{
	private static inline var LONG:String = "The quick brown fox jumps over the lazy dog\rand runs away";

	// a browser gives the widths of letters without the rounding of a SWF's font
	private static inline var TOLERANCE:Float = #if (js && html5) 1.5 #else 0.011 #end;

	public function setup()
	{
		TestFonts.register();
	}

	public function teardown()
	{
		TestFonts.restore();
	}

	private function layOut(text:String, props:Dynamic, width:Float, wordWrap:Bool, from:Int = 0, to:Int = 0, size:Int = 0, input:Bool = false):TextFieldLayout
	{
		var units = TextUnicode.getUnits(text);
		var ranges = [];
		if (to > 0)
		{
			ranges.push(new TextFormatRange(getFormat(props), 0, from));
			var format = getFormat(props);
			format.size = size;
			ranges.push(new TextFormatRange(format, from, to));
		}
		ranges.push(new TextFormatRange(getFormat(props), to, units.length));
		return new TextFieldLayout(units, ranges, width, wordWrap, true, input);
	}

	private function getFormat(props:Dynamic):TextFormat
	{
		var format = new TextFormat(TestFonts.SERIF, 14);
		for (name in Reflect.fields(props)) Reflect.setProperty(format, name, Reflect.field(props, name));
		return format;
	}

	private function near(expected:Float, value:Float, ?pos:haxe.PosInfos):Void
	{
		Assert.floatEquals(expected, value, TOLERANCE, null, pos);
	}

	private function checkLines(expected:Array<Array<Float>>, layout:TextFieldLayout, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected.length, layout.lines.length, null, pos);
		for (i in 0...expected.length)
		{
			var line = layout.lines[i];
			if (line == null) return;
			var values = [line.begin, line.length, line.x, line.width, line.ascent, line.descent, line.leading];
			for (j in 0...values.length)
			{
				Assert.floatEquals(expected[i][j], values[j], j < 2 ? 0 : TOLERANCE, "value " + j + " of line " + i + " is " + values[j] + " and not " + expected[i][j], pos);
			}
		}
	}

	private function checkLetters(expected:Array<Null<Float>>, layout:TextFieldLayout, ?pos:haxe.PosInfos):Void
	{
		for (i in 0...expected.length)
		{
			var bounds = layout.getCharBoundaries(i);
			if (expected[i] == null) Assert.isNull(bounds, "letter " + i + " has a place", pos);
			else if (bounds == null) Assert.fail("letter " + i + " has no place", pos);
			else Assert.floatEquals(expected[i], bounds.x, TOLERANCE, "letter " + i + " is at " + bounds.x + " and not " + expected[i], pos);
		}
	}

	public function test_plain()
	{
		var layout = layOut(LONG, {}, 150, true);
		checkLines([
			[0, 20, 2, 141.55, 14.95, 4.05, 0],
			[20, 20, 2, 134.05, 14.95, 4.05, 0],
			[40, 4, 2, 24.1, 14.95, 4.05, 0],
			[44, 13, 2, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 10.55, 19.4, 26.85, 30.45, 39, 47.85, 52.3, 59.15, 67.3, 70.9, 79.45, 86, 94.05, 106.1, 115.1, 118.7, 123.85, 131.9, 139.95, 2,
			6.2, 15.05, 28.25, 36.8, 43.1, 46.7, 54.75, 62.85, 70.3, 76.85, 80.45, 85.35, 94.2, 101.65, 105.25, 109.55, 117.4, 124.55, 132.45,
			2, 10.55, 18.6, null, 2, 9.85, 18.85, 27.4, 31, 37.55, 46.4, 55.4, 61.7, 65.3, 73.15, 85.2, 93.05
		], layout);
		near(141.55, layout.textWidth);
		var bounds = layout.getCharBoundaries(45);
		near(59, bounds.y);
		near(19, bounds.height);
		near(76, layout.textHeight);
	}

	public function test_notWrapped()
	{
		var layout = layOut(LONG, {}, 150, false);
		checkLines([
			[0, 44, 2, 299.7, 14.95, 4.05, 0],
			[44, 13, 2, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 10.55, 19.4, 26.85, 30.45, 39, 47.85, 52.3, 59.15, 67.3, 70.9, 79.45, 86, 94.05, 106.1, 115.1, 118.7, 123.85, 131.9, 139.95,
			143.55, 147.75, 156.6, 169.8, 178.35, 184.65, 188.25, 196.3, 204.4, 211.85, 218.4, 222, 226.9, 235.75, 243.2, 246.8, 251.1, 258.95,
			266.1, 274, 277.6, 286.15, 294.2, null, 2, 9.85, 18.85, 27.4, 31, 37.55, 46.4, 55.4, 61.7, 65.3, 73.15, 85.2, 93.05
		], layout);
		near(299.7, layout.textWidth);
		near(38, layout.textHeight);
	}

	public function test_center()
	{
		var layout = layOut(LONG, {align: TextFormatAlign.CENTER}, 150, true);
		checkLines([
			[0, 20, 6, 137.95, 14.95, 4.05, 0],
			[20, 20, 9.75, 130.45, 14.95, 4.05, 0],
			[40, 4, 62.95, 24.1, 14.95, 4.05, 0],
			[44, 13, 25.5, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			6, 14.55, 23.4, 30.85, 34.45, 43, 51.85, 56.3, 63.15, 71.3, 74.9, 83.45, 90, 98.05, 110.1, 119.1, 122.7, 127.85, 135.9, 143.95,
			9.75, 13.95, 22.8, 36, 44.55, 50.85, 54.45, 62.5, 70.6, 78.05, 84.6, 88.2, 93.1, 101.95, 109.4, 113, 117.3, 125.15, 132.3, 140.2,
			62.95, 71.5, 79.55, null, 25.5, 33.35, 42.35, 50.9, 54.5, 61.05, 69.9, 78.9, 85.2, 88.8, 96.65, 108.7, 116.55
		], layout);
		near(137.95, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_right()
	{
		var layout = layOut(LONG, {align: TextFormatAlign.RIGHT}, 150, true);
		checkLines([
			[0, 20, 10, 137.95, 14.95, 4.05, 0],
			[20, 20, 17.5, 130.45, 14.95, 4.05, 0],
			[40, 4, 123.85, 24.1, 14.95, 4.05, 0],
			[44, 13, 49, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			10, 18.55, 27.4, 34.85, 38.45, 47, 55.85, 60.3, 67.15, 75.3, 78.9, 87.45, 94, 102.05, 114.1, 123.1, 126.7, 131.85, 139.9, 147.95,
			17.5, 21.7, 30.55, 43.75, 52.3, 58.6, 62.2, 70.25, 78.35, 85.8, 92.35, 95.95, 100.85, 109.7, 117.15, 120.75, 125.05, 132.9, 140.05,
			147.95, 123.85, 132.4, 140.45, null, 49, 56.85, 65.85, 74.4, 78, 84.55, 93.4, 102.4, 108.7, 112.3, 120.15, 132.2, 140.05
		], layout);
		near(137.95, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_justify()
	{
		var layout = layOut(LONG, {align: TextFormatAlign.JUSTIFY}, 150, true);
		checkLines([
			[0, 20, 2, 137.95, 14.95, 4.05, 0],
			[20, 20, 2, 130.45, 14.95, 4.05, 0],
			[40, 4, 2, 24.1, 14.95, 4.05, 0],
			[44, 13, 2, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 10.55, 19.4, 26.85, 33.1, 41.65, 50.5, 54.95, 61.8, 69.95, 76.25, 84.8, 91.35, 99.4, 111.45, 120.45, 126.75, 131.9, 139.95, 148,
			2, 6.2, 15.05, 28.25, 36.8, 43.1, 51.85, 59.9, 68, 75.45, 82, 90.8, 95.7, 104.55, 112, 120.8, 125.1, 132.95, 140.1, 148, 2, 10.55,
			18.6, null, 2, 9.85, 18.85, 27.4, 31, 37.55, 46.4, 55.4, 61.7, 65.3, 73.15, 85.2, 93.05
		], layout);
		near(137.95, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_margins()
	{
		var layout = layOut(LONG, {leftMargin: 10, rightMargin: 15, indent: 20, blockIndent: 5}, 150, true);
		checkLines([
			[0, 10, 37, 68.9, 14.95, 4.05, 0],
			[10, 16, 17, 117.35, 14.95, 4.05, 0],
			[26, 18, 17, 113.45, 14.95, 4.05, 0],
			[44, 9, 37, 63.3, 14.95, 4.05, 0],
			[53, 4, 17, 35.65, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			37, 45.55, 54.4, 61.85, 65.45, 74, 82.85, 87.3, 94.15, 102.3, 17, 25.55, 32.1, 40.15, 52.2, 61.2, 64.8, 69.95, 78, 86.05, 89.65,
			93.85, 102.7, 115.9, 124.45, 130.75, 17, 25.05, 33.15, 40.6, 47.15, 50.75, 55.65, 64.5, 71.95, 75.55, 79.85, 87.7, 94.85, 102.75,
			106.35, 114.9, 122.95, null, 37, 44.85, 53.85, 62.4, 66, 72.55, 81.4, 90.4, 96.7, 17, 24.85, 36.9, 44.75
		], layout);
		near(117.35, layout.textWidth);
		near(95, layout.textHeight);
	}

	public function test_bullet()
	{
		var layout = layOut(LONG, {bullet: true, leading: 4}, 150, true);
		checkLines([
			[0, 10, 38, 68.9, 14.95, 4.05, 4],
			[10, 10, 38, 72.65, 14.95, 4.05, 4],
			[20, 15, 38, 103.25, 14.95, 4.05, 4],
			[35, 9, 38, 54.9, 14.95, 4.05, 4],
			[44, 13, 38, 98.95, 14.95, 4.05, 4]
		], layout);
		checkLetters([
			38, 46.55, 55.4, 62.85, 66.45, 75, 83.85, 88.3, 95.15, 103.3, 38, 46.55, 53.1, 61.15, 73.2, 82.2, 85.8, 90.95, 99, 107.05, 38,
			42.2, 51.05, 64.25, 72.8, 79.1, 82.7, 90.75, 98.85, 106.3, 112.85, 116.45, 121.35, 130.2, 137.65, 38, 42.3, 50.15, 57.3, 65.2,
			68.8, 77.35, 85.4, null, 38, 45.85, 54.85, 63.4, 67, 73.55, 82.4, 91.4, 97.7, 101.3, 109.15, 121.2, 129.05
		], layout);
		near(103.25, layout.textWidth);
		near(111, layout.textHeight);
	}

	public function test_letterSpacing()
	{
		var layout = layOut(LONG, {letterSpacing: 1.5}, 150, true);
		checkLines([
			[0, 16, 2, 140.7, 14.95, 4.05, 0],
			[16, 15, 2, 125.8, 14.95, 4.05, 0],
			[31, 13, 2, 97.7, 14.95, 4.05, 0],
			[44, 13, 2, 118.45, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 12.05, 22.4, 31.35, 36.45, 46.5, 56.85, 62.8, 71.15, 80.8, 85.9, 95.95, 104, 113.55, 127.1, 137.6, 2, 8.65, 18.2, 27.75, 32.85,
			38.55, 48.9, 63.6, 73.65, 81.45, 86.55, 96.1, 105.7, 114.65, 122.7, 2, 8.4, 18.75, 27.7, 32.8, 38.6, 47.95, 56.6, 66, 71.1, 81.15,
			90.7, null, 2, 11.35, 21.85, 31.9, 37, 45.05, 55.4, 65.9, 73.7, 78.8, 88.15, 101.7, 111.05
		], layout);
		near(140.7, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_letterSpacingRight()
	{
		var layout = layOut(LONG, {letterSpacing: 2, align: TextFormatAlign.RIGHT}, 150, true);
		checkLines([
			[0, 16, 4.85, 143.1, 14.95, 4.05, 0],
			[16, 15, 20.25, 127.7, 14.95, 4.05, 0],
			[31, 13, 44.25, 103.7, 14.95, 4.05, 0],
			[44, 13, 23, 124.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			4.85, 15.4, 26.25, 35.7, 41.3, 51.85, 62.7, 69.15, 78, 88.15, 93.75, 104.3, 112.85, 122.9, 136.95, 147.95, 20.25, 27.4, 37.45,
			47.5, 53.1, 59.3, 70.15, 85.35, 95.9, 104.2, 109.8, 119.85, 129.95, 139.4, 147.95, 44.25, 51.15, 62, 71.45, 77.05, 83.35, 93.2,
			102.35, 112.25, 117.85, 128.4, 138.45, null, 23, 32.85, 43.85, 54.4, 60, 68.55, 79.4, 90.4, 98.7, 104.3, 114.15, 128.2, 138.05
		], layout);
		near(143.1, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_letterSpacingJustified()
	{
		var layout = layOut(LONG, {letterSpacing: 2, align: TextFormatAlign.JUSTIFY}, 150, true);
		checkLines([
			[0, 16, 2, 141.1, 14.95, 4.05, 0],
			[16, 15, 2, 125.7, 14.95, 4.05, 0],
			[31, 13, 2, 101.7, 14.95, 4.05, 0],
			[44, 13, 2, 122.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 12.55, 23.4, 32.85, 40.9, 51.45, 62.3, 68.75, 77.6, 87.75, 95.8, 106.35, 114.9, 124.95, 139, 150, 2, 9.15, 19.2, 29.25, 45,
			51.2, 62.05, 77.25, 87.8, 96.1, 111.85, 121.9, 132, 141.45, 150, 2, 8.9, 19.75, 29.2, 34.8, 41.1, 50.95, 60.1, 70, 75.6, 86.15,
			96.2, null, 2, 11.85, 22.85, 33.4, 39, 47.55, 58.4, 69.4, 77.7, 83.3, 93.15, 107.2, 117.05
		], layout);
		near(141.1, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_defaultTabs()
	{
		var layout = layOut("a\tbb\tccc\r\td", {}, 300, true);
		checkLines([
			[0, 9, 2, 94.55, 14.95, 4.05, 0],
			[9, 2, 2, 44.55, 14.95, 4.05, 0]
		], layout);
		checkLetters([2, 9.85, 38, 46.55, 55.1, 76, 82.85, 89.7, null, 2, 38], layout);
		near(94.55, layout.textWidth);
		near(38, layout.textHeight);
	}

	public function test_tabStops()
	{
		var layout = layOut("a\tbb\tccc\td", {tabStops: [40, 90], leftMargin: 10, indent: 5}, 300, true);
		checkLines([
			[0, 10, 17, 114.1, 14.95, 4.05, 0]
		], layout);
		checkLetters([17, 24.85, 52, 60.55, 69.1, 102, 108.85, 115.7, null, 122.55], layout);
		near(114.1, layout.textWidth);
		near(19, layout.textHeight);
	}

	public function test_lineEnds()
	{
		var layout = layOut("one\r\rtwo\r\rthree\r", {}, 150, true);
		checkLines([
			[0, 4, 2, 24.5, 14.95, 4.05, 0],
			[4, 1, 2, 0, 14.95, 4.05, 0],
			[5, 4, 2, 25, 14.95, 4.05, 0],
			[9, 1, 2, 0, 14.95, 4.05, 0],
			[10, 6, 2, 35.2, 14.95, 4.05, 0],
			[16, 0, 2, 0, 14.95, 4.05, 0]
		], layout);
		checkLetters([2, 10.05, 19.05, null, null, 2, 6.9, 18.95, null, null, 2, 6.9, 15.75, 22.3, 29.75, null], layout);
		near(35.2, layout.textWidth);
		near(95, layout.textHeight);
	}

	public function test_empty()
	{
		var layout = layOut("", {align: TextFormatAlign.RIGHT}, 150, true);
		checkLines([
			[0, 0, 147.95, 0, 14.95, 4.05, 0]
		], layout);
		checkLetters([], layout);
		near(0, layout.textWidth);
		near(0, layout.textHeight);
	}

	public function test_longWord()
	{
		var layout = layOut("a Donaudampfschifffahrt b", {}, 80, true);
		checkLines([
			[0, 2, 2, 11.45, 14.95, 4.05, 0],
			[2, 8, 2, 73.5, 14.95, 4.05, 0],
			[10, 11, 2, 72.3, 14.95, 4.05, 0],
			[21, 4, 2, 23.6, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 9.85, 2, 12.15, 20.2, 29.2, 37.05, 45.9, 54.45, 62.3, 2, 10.55, 15.7, 22, 28.85, 37.7, 42.15, 47.3, 52.45, 57.6, 65.45, 2, 8.55,
			13.45, 17.05
		], layout);
		near(73.5, layout.textWidth);
		near(76, layout.textHeight);
	}

	public function test_hyphens()
	{
		var layout = layOut("well-known one/two/three dash\u2014dash ex\u00ADtra ten\u00A0thousand", {}, 80, true);
		checkLines([
			[0, 5, 2, 32.4, 14.95, 4.05, 0],
			[5, 6, 2, 49.85, 14.95, 4.05, 0],
			[11, 10, 2, 71.25, 14.95, 4.05, 0],
			[21, 4, 2, 25.05, 14.95, 4.05, 0],
			[25, 8, 2, 68.25, 14.95, 4.05, 0],
			[33, 9, 2, 55.15, 14.95, 4.05, 0],
			[42, 10, 2, 69.75, 14.95, 4.05, 0],
			[52, 2, 2, 17.55, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 14.05, 21.5, 25.8, 30.1, 2, 10.15, 19.15, 27.2, 39.25, 48.25, 2, 10.05, 19.05, 26.5, 30.5, 35.4, 47.45, 55.5, 59.5, 64.4, 2,
			8.55, 16, 23.45, 2, 10.55, 18.4, 24.7, 33.55, 47.55, 56.1, 63.95, 2, 10.85, 14.45, 21.9, 29.95, 34.25, 39.15, 45.7, 53.55, 2, 6.9,
			14.35, 23.35, 26.95, 31.85, 40.7, 48.75, 57.6, 63.9, 2, 11
		], layout);
		near(71.25, layout.textWidth);
		near(152, layout.textHeight);
	}

	public function test_spaces()
	{
		var layout = layOut("  quick     brown  fox", {}, 80, true);
		checkLines([
			[0, 12, 2, 62.05, 14.95, 4.05, 0],
			[12, 10, 2, 72.65, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 5.6, 9.2, 17.75, 26.6, 31.05, 37.9, 46.05, 49.65, 53.25, 56.85, 60.45, 2, 10.55, 17.1, 25.15, 37.2, 46.2, 49.8, 53.4, 58.55,
			66.6
		], layout);
		near(72.65, layout.textWidth);
		near(38, layout.textHeight);
	}

	#if !(js && html5)
	// a browser takes them from another font
	public function test_missing()
	{
		var layout = layOut("a\u4E2D\u6587b", {}, 150, true);
		checkLines([
			[0, 4, 2, 16.4, 14.95, 4.05, 0]
		], layout);
		checkLetters([2, null, null, 9.85], layout);
		near(16.4, layout.textWidth);
		near(19, layout.textHeight);
	}
	#end

	public function test_styles()
	{
		var layout = layOut(LONG, {}, 150, true, 10, 25, 20);
		checkLines([
			[0, 16, 2, 137.25, 21.35, 5.8, 0],
			[16, 15, 2, 131.65, 21.35, 5.8, 0],
			[31, 13, 2, 79.7, 14.95, 4.05, 0],
			[44, 13, 2, 98.95, 14.95, 4.05, 0]
		], layout);
		checkLetters([
			2, 10.55, 19.4, 26.85, 30.45, 39, 47.85, 52.3, 59.15, 67.3, 70.9, 83.15, 92.55, 104.05, 121.25, 134.1, 2, 9.35, 20.85, 32.4, 37.55,
			43.55, 56.2, 75.05, 87.3, 96.3, 99.9, 107.95, 116.05, 123.5, 130.05, 2, 6.9, 15.75, 23.2, 26.8, 31.1, 38.95, 46.1, 54, 57.6, 66.15,
			74.2, null, 2, 9.85, 18.85, 27.4, 31, 37.55, 46.4, 55.4, 61.7, 65.3, 73.15, 85.2, 93.05
		], layout);
		near(137.25, layout.textWidth);
		near(92.3, layout.textHeight);
	}

	public function test_heightOfInput()
	{
		// AIR counts the line after the last line end, and one of no text, in a field that is written in
		near(38, layOut("a\r", {}, 150, true, 0, 0, 0, true).textHeight);
		near(19, layOut("a\r", {}, 150, true).textHeight);
		near(19, layOut("", {}, 150, true, 0, 0, 0, true).textHeight);
	}

	public function test_getFieldSize()
	{
		Assert.equals(14, TextFieldLayout.getFieldSize(13.5));
		Assert.equals(14, TextFieldLayout.getFieldSize(14.5));
		Assert.equals(16, TextFieldLayout.getFieldSize(15.5));
		Assert.equals(15, TextFieldLayout.getFieldSize(14.6));
		Assert.equals(24, TextFieldLayout.getFieldSize(24.5));
		Assert.equals(2, TextFieldLayout.getFieldSize(1.5));
		for (size in [1.0, 0.6, 0.5, 0.2, 0]) Assert.equals(1, TextFieldLayout.getFieldSize(size));
	}

	/** What a format says nothing about is as in a new TextField, but for the size and the color, which has no text either. **/
	public function test_formatWithoutValues()
	{
		function layOutWith(set:TextFormat->Void):TextFieldLayout
		{
			var format = new TextFormat(TestFonts.SERIF);
			set(format);
			return new TextFieldLayout(TextUnicode.getUnits("ab\tc"), [new TextFormatRange(format, 0, 4)], 150, true, true);
		}

		var plain = layOutWith(function(_) {}), full = layOutWith(function(format)
		{
			format.size = 12;
			format.color = 0;
			format.bold = format.italic = format.bullet = false;
			format.align = TextFormatAlign.LEFT;
			format.leftMargin = format.rightMargin = format.blockIndent = format.indent = format.leading = 0;
			format.letterSpacing = 0;
			format.tabStops = [];
		});
		Assert.equals(1, plain.lines.length);
		Assert.isTrue(plain.textWidth > 0);
		Assert.equals(full.textWidth, plain.textWidth);
		Assert.equals(full.textHeight, plain.textHeight);
		for (i in 0...4) Assert.equals(full.getCharBoundaries(i).x, plain.getCharBoundaries(i).x);

		for (layout in [plain, full])
		{
			var style = layout.lines[0].composed.paragraph.styles[0];
			Assert.equals(12.0, style.size);
			Assert.equals(0, style.color);
			Assert.equals(0.0, style.trackingRight);
		}
		var red = layOutWith(function(format) format.color = 0xFF0000);
		Assert.equals(0xFF0000, red.lines[0].composed.paragraph.styles[0].color);
	}

	/** Letters from right to left are drawn in the other order, while their boxes stay in that of the text. **/
	public function test_getDrawnX()
	{
		var layout = layOut("ab\r\u202Eabc\u202Cd", {}, 150, true);
		for (i in 0...2) Assert.floatEquals(layout.getCharBoundaries(i).x, layout.getDrawnX(i), TOLERANCE);

		var boxes = [for (i in 4...8) i == 7 ? layout.getCharBoundaries(8) : layout.getCharBoundaries(i)];
		var a = boxes[0], b = boxes[1], c = boxes[2], d = boxes[3];
		near(2, layout.getDrawnX(6));
		near(2 + c.width, layout.getDrawnX(5));
		near(2 + c.width + b.width, layout.getDrawnX(4));
		near(d.x, layout.getDrawnX(8));
		near(a.x + a.width, b.x);

		// the letters of a justified line without a space are not moved apart
		var word = layOut("aaaaaaaaaaaaaaaa", {align: TextFormatAlign.JUSTIFY}, 70, true);
		Assert.isTrue(word.lines.length > 1);
		for (i in 0...16) near(word.getCharBoundaries(i).x, word.getDrawnX(i));

		// there is nothing at these
		Assert.equals(0.0, layout.getDrawnX(-1));
		Assert.equals(0.0, layout.getDrawnX(9));

		var line = layout.lines[1];
		Assert.equals("3 2 1 5", [for (i in [4, 5, 6, 8]) line.getPlace(i)].join(" "));
		Assert.equals(-1, layOut("", {}, 150, true).lines[0].getPlace(0));
	}

	public function test_getLineOfChar()
	{
		var layout = layOut(LONG, {}, 150, true);
		Assert.equals(layout.lines[0], layout.getLineOfChar(19));
		Assert.equals(layout.lines[1], layout.getLineOfChar(20));
		Assert.equals(layout.lines[3], layout.getLineOfChar(56));
		Assert.isNull(layout.getLineOfChar(57));
		Assert.isNull(layout.getLineOfChar(-1));
	}
}
#end

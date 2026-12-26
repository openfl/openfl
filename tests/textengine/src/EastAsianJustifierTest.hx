package;

import openfl.text.engine.EastAsianJustifier;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.JustificationStyle;
import openfl.text.engine.LineJustification;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import utest.Assert;
import utest.Test;

/**
	The lines that EastAsianJustifier makes. The numbers are what AIR 32 gives with MS Gothic,
	where every letter and mark of these scripts is a square, and an "a" is half of one.
	Another font with such letters gives the same. Without any the tests are skipped.
**/
class EastAsianJustifierTest extends Test
{
	/** One of each kind of letter or mark that is treated in its own way. **/
	private static var MARKS:Array<String> = [
		"\u4E2D", "\u3041", "\uFF11", "\uFFE5", "\uFF05", "\u2026", "\uFF1F", "\uFF08", "\u300D", "\u3002", "\u3001", "\u30FB", "\u301C", "\u3000", " ", "a"
	];

	private static var TEXTS:Array<String> = [
		"\u4E2D\u6587\uFF1F\u6392\u7248\uFF01\u4F60\u597D\uFF1A\u4E16\u754C\uFF1B\u4F60\u597D\u30FB\u4E2D\u6587\u30FC\u4F60\u597D\u3041\u3063\u3005\u4E16\u754C",
		"\u4E2D\u6587\uFF0C\u6392\u3041\u7248\uFF0C\u4F60\u30FC\u597D\u3002\u4E16\u3005\u754C\uFF0C\u4F60\u301C\u597D\u3001\u4E2D\uFF1F\u6587\uFF0C\u4E2D\u30FB\u6587\uFF0C\u4E2D\u2026\u6392",
		"\u300C\u4E2D\u6587\u3002\u300D\uFF08\u6392\u7248\uFF09\u3001\u300E\u4F60\u597D\u300F\u3002\u201C\u4E16\u754C\uFF01\u201D\u4F60\u3001\uFF08\u597D\uFF09\uFF0C\u4E2D\u6587\u2026\u2026\u6392\u7248",
		"\u4E2D\u6587 (ab), \uFFE5\uFF11\uFF12\uFF0C\u6392\u7248 100% \u4F60\uFF11\uFF10\uFF05\u3002The \u201Cfox\u201D, \u4E16\u754C."
	];

	private function make(text:String, size:Float, justification:LineJustification, style:JustificationStyle, trailing:Bool = false):TextBlock
	{
		var block = new TextBlock(new TextElement(text, new ElementFormat(new FontDescription("MS Gothic"), size)));
		var justifier = new EastAsianJustifier("ja", justification, style);
		justifier.composeTrailingIdeographicSpaces = trailing;
		block.textJustifier = justifier;
		return block;
	}

	private function hasFont():Bool
	{
		var line = make("a\u4E2D\u3002\u4E2D", 20, UNJUSTIFIED, PUSH_OUT_ONLY).createTextLine(null, 1000);
		if (line != null && getWidths(line) == "10 25 20 20" && hasSquareMarks()) return true;
		Assert.pass("no font with ideographs");
		return false;
	}

	// The marks may come from another font than the ideographs, where they are narrow
	private function hasSquareMarks():Bool
	{
		for (mark in MARKS)
		{
			var line = new TextBlock(new TextElement(mark, new ElementFormat(new FontDescription("MS Gothic"), 20))).createTextLine(null, 1000);
			if (line == null || getWidths(line) != (mark == " " || mark == "a" ? "10" : "20")) return false;
		}
		return true;
	}

	private function getWidths(line:TextLine):String
	{
		return [for (i in 0...line.atomCount) Math.round(line.getAtomBounds(i).width * 100) / 100].join(" ");
	}

	private function assertWidths(expected:String, line:TextLine, message:String, ?pos:haxe.PosInfos):Void
	{
		var a = expected.split(" "), b = line == null ? [] : getWidths(line).split(" ");
		var same = a.length == b.length;
		if (same) for (i in 0...a.length) if (Math.abs(Std.parseFloat(a[i]) - Std.parseFloat(b[i])) > 0.03) same = false;
		Assert.isTrue(same, message + ": " + expected + " expected, but it is " + b.join(" "), pos);
	}

	private function assertLines(expected:Array<String>, block:TextBlock, width:Float, message:String, ?pos:haxe.PosInfos):Void
	{
		var line:TextLine = null;
		for (i in 0...expected.length)
		{
			line = block.createTextLine(line, width);
			assertWidths(expected[i], line, message + ", line " + i, pos);
			if (line == null) return;
		}
		Assert.isNull(block.createTextLine(line, width), message, pos);
	}

	// The widths of two in a row, in quarters of a square: which half of a mark stays, and where a quarter comes between
	public function test_pairs():Void
	{
		if (!hasFont()) return;
		var expected = [
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 52",
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 52",
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 42",
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 42",
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 52",
			"44 44 44 44 44 44 44 44 42 42 42 43 44 44 42 42",
			"44 44 44 44 44 44 44 52 42 42 42 43 44 44 42 52",
			"24 24 24 24 24 24 24 22 22 22 22 23 24 24 22 22",
			"44 44 44 44 44 44 44 42 22 22 22 23 24 24 22 42",
			"44 44 44 44 44 44 44 24 22 22 22 22 44 24 22 42",
			"44 44 44 44 44 44 44 24 22 22 22 22 24 24 22 42",
			"34 34 34 34 34 34 34 32 32 32 32 23 34 24 22 32",
			"44 44 44 44 44 44 44 42 42 42 42 43 44 44 42 42",
			"44 44 44 44 44 44 44 42 42 42 42 43 44 44 42 42",
			"24 24 24 24 24 24 24 22 22 22 22 22 24 24 22 22",
			"25 25 25 34 24 24 34 24 22 22 22 23 24 24 22 22"
		];
		for (i in 0...MARKS.length)
		{
			var widths = expected[i].split(" ");
			for (j in 0...MARKS.length)
			{
				var text = MARKS[i] + MARKS[j];
				var line = make(text, 20, UNJUSTIFIED, PUSH_OUT_ONLY).createTextLine(null, 1000);
				assertWidths(Std.parseInt(widths[j].charAt(0)) * 5 + " " + Std.parseInt(widths[j].charAt(1)) * 5, line, i + " and " + j);
			}
		}
	}

	// Which of the two gets the space where there is only this place for it, or a dot where the line stays short
	public function test_places():Void
	{
		if (!hasFont()) return;
		var expected = [
			"111111.21..2...1",
			"111111.2...2...1",
			"111111.2...2...1",
			"111111.2...2....",
			"111111.2...2...1",
			"11111..2...2....",
			"1.1111.1...2...1",
			"1.1111.....2....",
			"11111111...2...1",
			"11111112....1..1",
			"11111112.......1",
			"1111111111121..1",
			"1.1111.....2....",
			"1.1111.....2....",
			"1111111111111..1",
			"22211.12...2...."
		];
		for (i in 0...MARKS.length)
		{
			for (j in 0...MARKS.length)
			{
				var text = MARKS[i] + MARKS[j];
				var natural = make(text, 20, UNJUSTIFIED, PUSH_OUT_ONLY).createTextLine(null, 1000);
				var line = make(text, 20, ALL_INCLUDING_LAST, PUSH_OUT_ONLY).createTextLine(null, natural.textWidth + 300);
				var place = expected[i].charAt(j);
				var first = natural.getAtomBounds(0).width + (place == "1" ? 300 : 0);
				var second = natural.getAtomBounds(1).width + (place == "2" ? 300 : 0);
				assertWidths(first + " " + second, line, i + " and " + j);
				Assert.floatEquals(place == "." ? natural.textWidth : natural.textWidth + 300, line.textWidth, 0.03);
			}
		}
	}

	public function test_lines():Void
	{
		if (!hasFont()) return;
		assertLines(["14 14 14 14", "14 14 14 14 10.5", "14 14 14 14", "14 14 14 14 14", "14 14 14 14 14", "14 14"],
			make(TEXTS[0], 14, UNJUSTIFIED, PUSH_IN_KINSOKU), 70, "text 0, 70 wide");
		assertLines(["23.5 14 23.5 14", "14 18.25 18.25 14 10.5", "33 14 14 14", "14 14 16.5 16.5 14", "15.25 15.25 15.25 15.25 14", "14 14"],
			make(TEXTS[0], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 75, "text 0, 75 wide");
		assertLines(["14.5 14 14.5 14.5 14 14.5 14", "14 14 30 14 14 14", "14 14 19.33 19.33 19.33 14", "14 14 14 14 14 14"],
			make(TEXTS[0], 14, ALL_BUT_LAST, PUSH_OUT_ONLY), 100, "text 0, 100 wide");
		assertLines(["14 14 9 14 14", "14 14 23 14", "14 14 23 14", "14 23 14 14", "14 23 14 14", "14 14 14 23", "14 14 23 14", "14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 65, "text 1, 65 wide");
		assertLines(["16.5 14 14 16.5 14", "14 12 14 14 14 7", "27 27 14 7", "14 40 14 7", "14 14 14 12 14 7", "14 14 14 14 14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 75, "text 1, 75 wide");
		assertLines(["15 14 14 15 15 14 14 15 14", "14 11 14 14 14 14 14 14 14 7", "14 14 14 12.5 14 7 14 12.5 14 14", "14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 130, "text 1, 130 wide");
		assertLines(["14 14 14 14 14", "14 14 28 14", "14 14 28 14", "14 28 14 14", "14 28 14 14", "14 14 14 28", "14 14 14 14 14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PUSH_OUT_ONLY), 70, "text 1, 70 wide");
		assertLines(["19 14 14 19 14", "14 14 15.5 15.5 14 7", "14 14 14 10 14 14", "14 14 14 17 14 7", "14 10.01 14 14 14 14", "14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 80, "text 1, 80 wide");
		assertLines(["18.67 14 14 18.67 18.67 14 7", "14 14 14 14 14 14 14 7", "14 14 14 14 14 14 14 7", "14 14 14 14 14 14 14"],
			make(TEXTS[1], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 105, "text 1, 105 wide");
		assertLines(["17.5 24.5 14 7 7", "7 14 14 7 7 7 14", "21 7 7 21 14", "14 14 21 14 7", "14 21 7 14 14", "14 14 14 14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 70, "text 2, 70 wide");
		assertLines(["7 14 14 7 14 7 14 14 7 7 11 14", "17.66 7 7 17.66 17.66 14 14 14 14 7", "7 14 7 14 14 14 14 14 14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 130, "text 2, 130 wide");
		assertLines(["17.5 24.5 14 7 7", "14 21 21 7 7", "56 14", "21 7 7 21 14", "14 14 21 14 7", "14 21 7 14 14", "14 14 14 14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PUSH_OUT_ONLY), 70, "text 2, 70 wide");
		assertLines(["7.5 14.5 14 7 7", "7.33 14.33 14.33 7 7", "36 14", "22 7 7 14", "14", "14 14 7", "14 7", "14.5 21.5 7 7", "14", "22 14 14", "14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 50, "text 2, 50 wide");
		assertLines(["10 17 14 7 7", "9 16 16 7 7", "41 14", "14 7 7 13 14", "14 14 7", "14 7", "17 24 7 7", "14", "27 14 14", "14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 55, "text 2, 55 wide");
		assertLines(["14.67 21.67 14 7 14 14.67 14", "14 7 7 9 14 14 7 7 7 14", "14 14 14 14 7 9 14 7 7", "14 14 14 14 14 14"],
			make(TEXTS[2], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 100, "text 2, 100 wide");
		assertLines(["24 14 12 7 7 7 7 7 7", "14.33 14.33 14 14 14.33 14 7", "7 7 7 7 14.5 28.5 14", "32 14 18 7 7 7 7", "7 7 7 7 14 7 22 14", "17.5 7"],
			make(TEXTS[3], 14, ALL_BUT_LAST, PUSH_IN_KINSOKU), 85, "text 3, 85 wide");
		assertLines(["46 14 7", "7 7 7 7 7 7", "19.5 19.5 14 7", "46 14 7", "7 7 7 7 18 14", "19.5 19.5 14 7", "7 7 7 7", "7 7 7 7 25 7 7", "14 17.5 7"],
			make(TEXTS[3], 14, ALL_BUT_LAST, PUSH_OUT_ONLY), 60, "text 3, 60 wide");
		assertLines(["19 14 9.5 7 7 7 7 7 9.5 19 14", "14 14 18 14 9 7 7 7 7 9 14", "33 33 14 19 7 7 7 7", "7 7 7 7 14 7 7 14 17.5 7"],
			make(TEXTS[3], 14, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 120, "text 3, 120 wide");
	}

	// The full stops and the space beside letters give way first, then middle dots, and commas last
	public function test_what_gives_way():Void
	{
		if (!hasFont()) return;
		assertSqueezed("20 20 20 13 20 20 10", "\u4E2D\u3001\u6587\u3002\u597D\u6392\u3002", 7, PUSH_IN_KINSOKU);
		assertSqueezed("20 13 20 10 20 20 10", "\u4E2D\u3001\u6587\u3002\u597D\u6392\u3002", 17, PUSH_IN_KINSOKU);
		assertSqueezed("20 20 20 28 20", "\u4E2D\u3001\u6587\u3002\u597D\u6392\u3002", 22, PUSH_IN_KINSOKU);
		assertSqueezed("20 13.01 20 20 20 20 10", "\u4E2D\u30FB\u6587\u3001\u597D\u6392\u3002", 7, PUSH_IN_KINSOKU);
		assertSqueezed("20 20 20 13 20 20 20", "\u4E2D\u30FB\u6587\u3002\u597D\uFF08\u6392", 7, PUSH_IN_KINSOKU);
		assertSqueezed("20 15.33 23.84 10 23.84 20 20", "\u4E2D\u3002\u6587a\u597D\uFF08\u6392", 7, PUSH_IN_KINSOKU);
		assertSqueezed("20 24.33 34.33 10 34.33", "\u4E2D\u3002\u6587a\u597D\uFF08\u6392", 17, PUSH_IN_KINSOKU);
		assertSqueezed("20 20 24 10 24 20 10", "\u4E2D\u3001\u6587a\u597D\u6392\u3002", 2, PUSH_IN_KINSOKU);
		assertSqueezed("20 13 22.5 10 22.5 20 10", "\u4E2D\u3001\u6587a\u597D\u6392\u3002", 12, PUSH_IN_KINSOKU);
		assertSqueezed("20 31.5 20 31.5 20", "\u4E2D\u30FB\u6587\u30FB\u597D\u6392\u3002", 7, PUSH_IN_KINSOKU);
		assertSqueezed("20 35.33 20 22.67", "\u4E2D\u30FB\u6587\u30FB\u597D\u6392\u3002", 32, PUSH_IN_KINSOKU);
		assertSqueezed("20 18 20 20 20 20 10", "\u4E2D\u3002\u6587\u7248\u597D\u6392\u3002", 2, PRIORITIZE_LEAST_ADJUSTMENT);
		assertSqueezed("20 20 31.5 31.5 20", "\u4E2D\u3002\u6587\u7248\u597D\u6392\u3002", 7, PRIORITIZE_LEAST_ADJUSTMENT);
		assertSqueezed("20 20 34 34 20", "\u4E2D\u3001\u6587\u7248\u597D\u6392\u3002", 2, PRIORITIZE_LEAST_ADJUSTMENT);
		assertSqueezed("23.25 10 26.5 10 23.25 20 10", "\u4E2Da\u6587a\u597D\u6392\u3002", 7, PRIORITIZE_LEAST_ADJUSTMENT);
		assertSqueezed("29.5 10 39 10 29.5", "\u4E2Da\u6587a\u597D\u6392\u3002", 12, PRIORITIZE_LEAST_ADJUSTMENT);
	}

	private function assertSqueezed(expected:String, text:String, less:Float, style:JustificationStyle, ?pos:haxe.PosInfos):Void
	{
		var width = make(text, 20, UNJUSTIFIED, PUSH_OUT_ONLY).createTextLine(null, 1000).textWidth - less;
		var line = make(text + "\u4E2D\u4E2D\u4E2D\u4E2D", 20, ALL_BUT_LAST, style).createTextLine(null, width);
		assertWidths(expected, line, "less " + less, pos);
	}

	public function test_beside_spaces():Void
	{
		if (!hasFont()) return;
		assertStretched("20 10 10 20", "20 10 40 20", "\u4E2D\u3001 \u6587");
		assertStretched("20 10 10 20", "20 10 40 20", "\u4E2D\u3002 \u6587");
		assertStretched("20 15 10 20", "20 15 40 20", "\u4E2D\u30FB \u6587");
		assertStretched("10 10 10 10", "10 10 40 10", "a\u300D b");
		assertStretched("20 10 10 20", "20 20 30 20", "\u4E2D \uFF08\u6587");
		assertStretched("20 10 15 20", "20 40 15 20", "\u4E2D \u30FB\u6587");
		assertStretched("20 20 20 20", "20 25 45 20", "\u4E2D\u3002\u3000\u6587");
		assertStretched("20 10 20 20", "20 10 50 20", "\u4E2D\u3001\u3000\u6587");
		assertStretched("20 20 10 20", "20 20 40 20", "\u4E2D\u3000\uFF08\u6587");
		assertStretched("20 20 10 10 20", "35 20 17.5 17.5 20", "\u4E2D\u3042  \u6587");
	}

	private function assertStretched(natural:String, stretched:String, text:String, ?pos:haxe.PosInfos):Void
	{
		var line = make(text, 20, UNJUSTIFIED, PUSH_OUT_ONLY).createTextLine(null, 1000);
		assertWidths(natural, line, "natural", pos);
		assertWidths(stretched, make(text, 20, ALL_INCLUDING_LAST, PUSH_OUT_ONLY).createTextLine(null, line.textWidth + 30), "stretched", pos);
	}

	public function test_trailing_wide_spaces():Void
	{
		if (!hasFont()) return;
		assertLines(["16 14 16 14", "14 16 16 14 14 14", "14 14 14 14"],
			make("\u4E2D\u6587\u3000\u6392\u7248\u3000\u4F60\u597D\u3000\u3000\u4E16\u754C\u4E2D\u6587", 14, ALL_BUT_LAST, PUSH_IN_KINSOKU, false), 60, "60 wide");
		assertLines(["16 14 16 14", "14 32 14", "14 14 18 14", "14 14 14"],
			make("\u4E2D\u6587\u3000\u6392\u7248\u3000\u4F60\u597D\u3000\u3000\u4E16\u754C\u4E2D\u6587", 14, ALL_BUT_LAST, PUSH_IN_KINSOKU, true), 60, "60 wide");
		assertLines(["21 14 21 14", "14 42 14", "14 14 14 14 14", "14 14"],
			make("\u4E2D\u6587\u3000\u6392\u7248\u3000\u4F60\u597D\u3000\u3000\u4E16\u754C\u4E2D\u6587", 14, ALL_BUT_LAST, PUSH_IN_KINSOKU, true), 70, "70 wide");
	}

	// A mark is taken on the line for all that follows it, but a space or a line end, unless the least is to be changed
	public function test_ends():Void
	{
		if (!hasFont()) return;
		assertLines(["20 20 17 20 20 10"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002", 20, ALL_BUT_LAST, PUSH_IN_KINSOKU), 107, "end");
		assertLines(["20 20 17 20 20 10"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002", 20, ALL_INCLUDING_LAST, PUSH_IN_KINSOKU), 107, "end");
		assertLines(["47 20 20 20", "20 10 10", "20"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002\n\u4E2D", 20, ALL_BUT_LAST, PUSH_IN_KINSOKU), 107, "end");
		assertLines(["20 20 17 20 20 10 10", "20"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002\n\u4E2D", 20, ALL_BUT_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 107, "end");
		assertLines(["47 20 20 20", "20 10 57 20"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002 \u4E2D", 20, ALL_INCLUDING_LAST, PUSH_IN_KINSOKU), 107, "end");
		assertLines(["20 20 17 20 20 10 10", "20"],
			make("\u4E2D\u6587\uFF0C\u6392\u7248\u3002 \u4E2D", 20, ALL_INCLUDING_LAST, PRIORITIZE_LEAST_ADJUSTMENT), 107, "end");
	}
}

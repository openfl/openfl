package;

import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.text.engine.ContentElement;
import openfl.text.engine.EastAsianJustifier;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.GroupElement;
import openfl.text.engine.JustificationStyle;
import openfl.text.engine.LineJustification;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.Vector;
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

	// hasFont() asks a line of the justifier itself, and would take a fault of it for a font that is not there
	public function test_hasFont():Void
	{
		if (hasSquareMarks()) Assert.isTrue(hasFont());
		else Assert.pass();
	}

	// Lines as `LineCase` has them, with marks of every kind among each other
	public function test_cases():Void
	{
		if (!hasFont()) return;
		LineCase.check([
			"w103 all eastleast trailing|10:\u30FC\u4E2D\u2026\u201C\u6587\u3002\u300D.|20 r0: a\uFF115\u4E2D\uFF61" => "0 10 103 90 17.19 2.81 0 0 6.63 13.25 19.88 26.5 31.5 36.5 43.13 49.76 54.76 59.76 62.26 64.76 69.76 74.76 77.26 79.76 86.38 93.01 98.01 103.01 0 10 20 30 40 50 60 70 80 90; 10 4 70 70 17.19 2.81 0 0 10 20 25 30 45 60 65 70 100 110 120 130",
			"w6 fit all eastin|20:\uFF1A." => "0 1 10 10 17.19 2.81 1 0 5 10 0; 1 1 10 10 17.19 2.81 0 0 5 10 10",
			"w23 all eastout|20:5\u300D\u4E2D^\u30005\u201C\u30FB" => "0 2 20 20 17.19 2.81 0 0 5 10 15 20 0 10; 2 3 23 23 17.19 2.81 0 0 10 20 21.5 23 33 43 20 30 40; 5 1 10 10 17.19 2.81 1 0 5 10 50; 6 1 10 10 17.19 2.81 1 0 5 10 60; 7 1 10 10 17.19 2.81 0 0 5 10 70",
			"w68 mandatory eastin|20 l4 r4:\u6587\u4E2D\u201C.\u3002\uFF11\uFF11a\uFF10a" => "0 1 20 20 17.19 2.81 0 0 10 20 0; 1 3 68 66.02 17.19 2.81 1 0 12 24 39 54 61 68 10 20 30; 4 2 68 48.01 17.19 2.81 0 0 22 44 56 68 40 50; 6 2 68 38.01 17.19 2.81 0 0 27 54 61 68 60 70; 8 2 38.01 38.01 17.19 2.81 0 0 12 24 31.01 38.01 80 90",
			"w68 mandatory eastleast|20:\uFF10\uFF65a\uFF10\u30FB\uFF19\uFF11\u301C\u65875" => "0 3 68 40 17.19 2.81 0 0 24 48 53 58 63 68 0 10 20; 3 3 68 60 17.19 2.81 0 0 10 20 34 48 58 68 30 40 50; 6 3 68 60 17.19 2.81 0 0 10 20 34 48 58 68 60 70 80; 9 1 10 10 17.19 2.81 0 0 5 10 90",
			"w61 all eastin trailing|20:\u3001a|10:5\u4E2D\u3001a\u300D\uFF0C\uFF08\u4E2D\u4E2D\u3000|20:b\uFF11\uFF10\uFF19=bb" => "0 8 61 72.5 17.19 2.81 0 0 6.59 13.17 18.17 23.17 25.67 28.17 33.8 39.42 42.72 46.01 48.51 51.01 53.51 56.01 58.51 61.01 0 10 20 30 40 50 60 70; 8 5 61 45 17.19 2.81 0 0 6.5 13 22 31 36 41 46 51 56 61 80 90 100 110 120; 13 4 61 60 17.19 2.81 0 0 10.25 20.5 30.75 41 51 61 61 61 130 140 150 160; 17 2 20 20 17.19 2.81 0 0 5 10 15 20 170 180",
			"w10 all eastout|13:b\u301C\u3041" => "0 1 7.01 7.01 11.17 1.83 1 0 3.5 7.01 0",
			"ragged eastleast|13 bany:a\u30FB\u3041\u2100\u4E2D\uFF1F\u30FC" => "0 7 79.02 79.02 11.17 1.83 0 0 3.5 7.01 13.51 20.01 26.51 33.01 36.51 40.02 46.52 53.02 59.52 66.02 72.52 79.02 0 10 20 30 40 50 60",
			"w133 last eastin|10:.\u2E80" => "0 2 133 17.5 8.59 1.41 0 0 2.5 5 69 133 0 10",
			"w73 all eastin|20 l4:\uFF19\u201Db\uFF1F" => "0 3 73 58.01 17.19 2.81 1 0 10 20 39.5 59 66 73 0 10 20; 3 1 20 20 17.19 2.81 0 0 10 20 30",
			"w96 all eastin|20:\uFF08 \u3000\uFF1F\uFF05\u301C\u4E2D\u201C.\uFF08" => "0 4 96 60 17.19 2.81 0 0 5 10 33 56 66 76 86 96 0 10 20 30; 4 5 96 90 17.19 2.81 0 0 10 20 33 46 56 66 76 86 91 96 40 50 60 70 80; 9 1 10 10 17.19 2.81 0 0 5 10 90",
			"mandatory eastout|20:5\uFF10\uFF11~\uFF11\u201C\u3001-\uFF0C\u30FC" => "0 4 55 55 17.19 2.81 0 0 5 10 22.5 35 45 55 60 65 0 10 20 30; 4 6 110 110 17.19 2.81 0 0 10 20 30 40 50 60 65 70 80 90 100 110 40 50 60 70 80 90",
			"w130 all eastleast|20:\u4E2D\u4E2D\u3002\u4E2D\u3002\u4E2D\u4E2D\u4E2D\u4E2D" => "0 6 130 120 17.19 2.81 0 0 15 30 40 50 60 70 80 90 100 110 120 130 0 10 20 30 40 50; 6 3 60 60 17.19 2.81 0 0 10 20 30 40 50 60 60 70 80",
			"w125 all eastin|20 bnone:\u4E2D\u3002\u4E2D\u3002\u4E2D\u3002\uFF08\u4E2D" => "0 8 125 150 17.19 2.81 0 0 10 20 25.83 31.67 41.67 51.67 57.5 63.34 73.34 83.34 88.34 93.34 99.17 105.01 115.01 125.01 0 10 20 30 40 50 60 70",
			"w120 all eastin|20 bnone:\u4E2D\u30FB\u4E2D\u30FB\u4E2D\u30FB\uFF08\u4E2D" => "0 6 120 115 17.19 2.81 1 0 10 20 31 42 52 62 73 84 94 104 112 120 0 10 20 30 40 50; 6 2 30 30 17.19 2.81 0 0 5 10 20 30 60 70",
			"w120 all eastin|20 bnone:\u4E2D\u3002\u4E2D\u30FB\u4E2D\u30FB\uFF08\u4E2D" => "0 6 120 115 17.19 2.81 1 0 10 20 32.5 45 55 65 75 85 95 105 112.5 120 0 10 20 30 40 50; 6 2 30 30 17.19 2.81 0 0 5 10 20 30 60 70",
			"w75 all eastin|20 bnone:\u4E2D\u3002\u4E2D\u30FB" => "0 4 75 75 17.19 2.81 0 0 10 20 30 40 50 60 67.5 75 0 10 20 30",
			"w67 mandatory eastleast|20:\u30FB\uFF0C\u30FC\u301C^\uFFE5\u4E2D\uFF08\uFF08\u4E2D|20:.|20:b\u4E2D\u4E2D\u4E2D" => "0 3 67 55 17.19 2.81 1 0 13.5 27 37 47 57 67 0 10 20; 3 2 48 48 17.19 2.81 0 0 10 20 34 48 30 40; 5 2 67 40 17.19 2.81 0 0 23.5 47 57 67 50 60; 7 5 67 65 17.19 2.81 0 0 5 10 15.8 21.6 34.3 47 52 57 62 67 70 80 90 100 110; 12 3 60 60 17.19 2.81 0 0 10 20 30 40 50 60 120 130 140",
			"w54 mandatory eastin|20:\u3002\uFF0C\u30FB\u3001\u30FB\uFF05\u4E2D\u30FB\uFF05~|20:5|13:\uFF11" => "0 4 54 45 17.19 2.81 1 0 5 10 15 20 32 44 49 54 0 10 20 30; 4 2 54 35 17.19 2.81 0 0 17 34 44 54 40 50; 6 2 54 35 17.19 2.81 0 0 10 20 37 54 60 70; 8 2 20 20 17.19 2.81 0 0 10 20 25 30 80 90; 10 2 26.25 26.25 17.19 2.81 0 0 5 10 18.12 26.25 100 110",
			"w29 fit mandatory eastout trailing|13:.\uFF19\uFF05\uFF1A~\uFF1F" => "0 1 7.01 7.01 11.17 1.83 0 0 3.5 7.01 0; 1 2 29 26 11.17 1.83 1 0 8 16 22.5 29 10 20; 3 2 6.5 6.5 11.17 1.83 0 0 3.25 6.5 10 13.51 30 40; 5 1 13 13 11.17 1.83 0 0 6.5 13 50",
			"w22 all eastin|10:\u201C\uFF10\uFF61a\uFF1F\uFF19\u6587" => "0 3 22 20 8.59 1.41 0 0 3.17 6.33 11.67 17 19.5 22 0 10 20; 3 2 22 17.5 8.59 1.41 0 0 6 12 17 22 30 40; 5 2 20 20 8.59 1.41 0 0 5 10 15 20 50 60",
			"w93 fit last eastin|20:\u3041\u3000\uFF19-" => "0 4 93 70 17.19 2.81 0 0 10 20 37.67 55.33 69.17 83 88 93 0 10 20 30",
			"w47 all eastout|@MS+PGothic 20:\u3044\u300D\uFF09\uFF08\u4E2D\u6587\u3002" => "0 3 47 38.98 17.19 2.81 0 0 13.5 27 32 37 42 47 0 10 20; 3 2 47 30 17.19 2.81 0 0 13.5 27 37 47 30 40; 5 2 32.97 32.97 17.19 2.81 0 0 10 20 26.48 32.97 50 60",
			"w100 all eastleast|@MS+Gothic 20:\u4E2D\u3002\u6587\u3002\u6587\u5B57" => "0 5 100 100 17.19 2.81 0 0 10 20 30 40 50 60 70 80 90 100 0 10 20 30 40; 5 1 20 20 17.19 2.81 0 0 10 20 50",
			"w70 last eastleast|@MS+Gothic 20:\u3002\u4E2D\u300D\u6587\u4E2D" => "0 3 70 50 17.19 2.81 0 0 10 20 40 60 65 70 0 10 20; 3 2 70 40 17.19 2.81 0 0 25 50 60 70 30 40",
			"w5 fit all eastin|@MS+Gothic 20:\u6587 \u4E2D" => "0 2 20 20 17.19 2.81 0 0 10 20 25 30 0 10; 2 1 20 20 17.19 2.81 0 0 10 20 20",
			"w5 fit all eastin trailing|@MS+Gothic 20:\u6587\u3000\u4E2D" => "0 1 20 20 17.19 2.81 1 0 10 20 0; 1 1 20 20 17.19 2.81 0 0 10 20 10; 2 1 20 20 17.19 2.81 0 0 10 20 20",
			"w5 fit all eastin|@MS+Gothic 20:\u6587\u3002\u4E2D" => "0 1 20 20 17.19 2.81 1 0 10 20 0; 1 1 10 10 17.19 2.81 0 0 5 10 10; 2 1 20 20 17.19 2.81 0 0 10 20 20"
		], "MS Gothic", false, 0.03);
	}

	// Nothing moves away from a graphic, but the marks beside it keep only the half that they fill, as beside a space.
	// A soft hyphen that shows is as wide as a hyphen, and Flash does not look whether there is room for it
	public function test_graphicsAndSoftHyphens():Void
	{
		if (!hasFont()) return;
		LineCase.check([
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u4EBA\u4EBA|g20x20:|@MS+Gothic 20:\u4EBA\u4EBA\u4EBA" => "0 7 200 140 20 2.81 0 0 17.5 35 52.5 70 80 90 100 110 127.5 145 162.5 180 190 200 0 10 20 30 40 50 60",
			"w200 last eastin|@MS+Gothic 20:\u4EBAx\u4EBA|g20x20:|@MS+Gothic 20:x\u4EBAx" => "0 7 200 130 20 2.81 0 0 21.25 42.5 47.5 52.5 73.75 95 105 115 120 125 157.5 190 195 200 0 10 20 30 40 50 60",
			"w200 last eastin|@MS+Gothic 20:\u300C\u4EBA\u300D|g20x20:|@MS+Gothic 20:\u300C\u4EBA\u300D" => "0 7 200 100 20 2.81 0 0 17.5 35 57.5 80 85 90 100 110 127.5 145 167.5 190 195 200 0 10 20 30 40 50 60",
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u300C|g20x20:|@MS+Gothic 20:\u300D\u4EBA" => "0 5 200 100 20 2.81 0 0 10 20 55 90 100 110 145 180 190 200 0 10 20 30 40",
			"w200 last eastin|@MS+Gothic 20:\u3001|g20x20:|@MS+Gothic 20:\u3002x" => "0 4 200 60 20 2.81 0 0 5 10 20 30 110 190 195 200 0 10 20 30",
			"w200 last eastin|@MS+Gothic 20:\u30FB|g20x20:|@MS+Gothic 20:\u30FBx" => "0 4 200 55 20 2.81 0 0 5 10 20 30 110 190 195 200 0 10 20 30",
			"w200 last eastin|@MS+Gothic 20:x |g20x20:|@MS+Gothic 20: x" => "0 5 200 60 20 2.81 0 0 5 10 15 20 30 40 115 190 195 200 0 10 20 30 40",
			"w200 last eastin|g20x20:|g20x20:" => "0 2 40 40 20 0 0 0 10 20 30 40 0 10",
			"w79 last eastin|@MS+Gothic 20:\u4EBA\u4EBA\u4EBA|g20x20:|@MS+Gothic 20:\u4EBA\u4EBA" => "0 3 79 60 17.19 2.81 0 0 14.75 29.5 44.25 59 69 79 0 10 20; 3 3 79 60 20 2.81 0 0 10 20 39.5 59 69 79 30 40 50",
			"w115 all eastout|@MS+Gothic 20:\u4EBA\u3002\u3001\u4EBA|g30x20:|@MS+Gothic 20:\u3002\u4EBA\u4EBA" => "0 6 115 110 20 2.81 0 0 10 20 25 30 42.5 55 65 75 90 105 110 115 0 10 20 30 40 50; 6 2 40 40 17.19 2.81 0 0 10 20 30 40 60 70",
			"w200 last eastin|@MS+Gothic 20 l3 r2:\u4EBA\u4EBA|g20x20 l3 r2:|@MS+Gothic 20 l3 r2:\u4EBA\u4EBA" => "0 5 200 120 20 2.81 0 0 31 62 74.5 87 99.5 112 144.5 177 188.5 200 0 10 20 30 40",
			"w81 last eastin|@MS+Gothic 20:\u4EBA\u4EBA\u4EBA_\u4EBA\u4EBA" => "0 5 81 80 17.19 2.81 0 0 10.17 20.33 30.5 40.66 50.83 61 61 61 71 81 0 10 20 30 40; 5 1 20 20 17.19 2.81 0 0 10 20 50",
			"w75 last eastin|@MS+Gothic 20:\u4EBAx_xxx" => "0 6 75 65 17.19 2.81 0 0 17.5 35 40 45 45 45 50 55 60 65 70 75 0 10 20 30 40 50",
			"w69 last eastin|@MS+Gothic 20:\u4EBAx_xxx" => "0 6 69 65 17.19 2.81 0 0 14.5 29 34 39 39 39 44 49 54 59 64 69 0 10 20 30 40 50",
			"w60 last eastin|@MS+Gothic 20:\u4EBAx_xxx" => "0 3 60 45 17.19 2.81 0 0 20 40 45 50 55 60 0 10 20; 3 3 30 30 17.19 2.81 0 0 5 10 15 20 25 30 30 40 50",
			"w40 last eastin|@MS+Gothic 20:xxxx_xxx" => "0 5 50 50 17.19 2.81 0 0 5 10 15 20 25 30 35 40 45 50 0 10 20 30 40; 5 3 30 30 17.19 2.81 0 0 5 10 15 20 25 30 50 60 70",
			"w65 all eastin|@MS+Gothic 20:xx xxx_xxx" => "0 7 70 70 17.19 2.81 0 0 5 10 15 20 25 30 35 40 45 50 55 60 65 70 0 10 20 30 40 50 60; 7 3 30 30 17.19 2.81 0 0 5 10 15 20 25 30 70 80 90",
			"w69 all eastin|@MS+Gothic 20 l3 r2:xx_xxx" => "0 3 40 40 17.19 2.81 0 0 6 12 19.5 27 33.5 40 0 10 20; 3 3 40 40 17.19 2.81 0 0 6 12 19.5 27 33.5 40 30 40 50",
			"w75 last eastin|@MS+Gothic 20:\u4EBAx\u4EBA__\u4EBA" => "0 5 75 60 17.19 2.81 0 0 16.25 32.5 37.5 42.5 58.75 75 75 75 75 75 0 10 20 30 40; 5 1 20 20 17.19 2.81 0 0 10 20 50",
			"w75 last eastin|@MS+Gothic 20:\u4EBA _\u4EBAx" => "0 5 75 65 17.19 2.81 0 0 10 20 25 30 30 30 47.5 65 70 75 0 10 20 30 40",
			"w75 last eastin|@MS+Gothic 20:\u4EBA_ \u4EBAx" => "0 5 75 65 17.19 2.81 0 0 10 20 20 20 28.33 36.67 50.83 65 70 75 0 10 20 30 40",
			"w75 last eastin|@MS+Gothic 20:\u4EBA=_\u4EBAx" => "0 5 75 55 17.19 2.81 0 0 10 20 20 20 20 20 42.5 65 70 75 0 10 20 30 40",
			"w69 last eastin|@MS+Gothic 20:\u4EBA\u3002x_\u4EBAx" => "0 4 69 50 17.19 2.81 0 0 10 20 39.5 59 64 69 69 69 0 10 20 30; 4 2 69 35 17.19 2.81 0 0 29.5 59 64 69 40 50"
		], "MS Gothic", false, 0.03);
	}

	// What is left goes to the letters by their size, and all spaces but the wide one act as the space between words
	public function test_sizesAndSpaces():Void
	{
		if (!hasFont()) return;
		LineCase.check([
			"w100 last eastin|@MS+Gothic 20:\u4EBA|@MS+Gothic 10:\u4EBA\u4EBA" => "0 3 100 40 17.19 2.81 0 0 30 60 75 90 95 100 0 10 20",
			"w300 last eastin|@MS+Gothic 20:\u4EBA\u3002|@MS+Gothic 10:\u4EBA\u3002\u4EBA" => "0 5 300 70 17.19 2.81 0 0 10 20 106.67 193.33 198.33 203.33 246.67 290 295 300 0 10 20 30 40",
			"w300 last eastin|@MS+Gothic 20:x|@MS+Gothic 10:\u4EBAx x" => "0 5 300 40 17.19 2.81 0 0 5 10 103.33 196.67 199.17 201.67 248.33 295 297.5 300 0 10 20 30 40",
			"w300 last eastin|@MS+Gothic 10:x|@MS+Gothic 20:\u4EBA|@MS+Gothic 30:x x" => "0 5 300 80 25.78 4.22 0 0 2.5 5 80.71 156.43 163.93 171.43 228.21 285 292.5 300 0 10 20 30 40",
			"w300 last eastin|@MS+Gothic 20:x x|@MS+Gothic 10:\u4EBA\u4EBA x" => "0 7 300 62.5 17.19 2.81 0 0 5 10 62 114 119 124 178.5 233 238 243 269 295 297.5 300 0 10 20 30 40 50 60",
			"w300 last eastin|@MS+Gothic 20:x\u3001|@MS+Gothic 10:x\u3001x" => "0 5 300 50 17.19 2.81 0 0 5 10 103.33 196.67 199.17 201.67 248.33 295 297.5 300 0 10 20 30 40",
			"w200 last eastin|@MS+Gothic 20:\u4EBA`x x" => "0 5 200 60 17.19 2.81 0 0 10 20 60 100 105 110 150 190 195 200 0 10 20 30 40",
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u3002#x x" => "0 6 200 80 17.19 2.81 0 0 10 20 25 30 70 110 115 120 155 190 195 200 0 10 20 30 40 50",
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u2009\u300C\u4EBA" => "0 4 200 60 17.19 2.81 0 0 10 20 57.5 95 137.5 180 190 200 0 10 20 30",
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u3002\u2007\u4EBA" => "0 4 200 60 17.19 2.81 0 0 10 20 25 30 105 180 190 200 0 10 20 30",
			"w100 last eastin|@MS+Gothic 20 l3 r2:\u4EBA`xx" => "0 4 100 65 17.19 2.81 0 0 11 22 47 72 79.5 87 93.5 100 0 10 20 30",
			"w200 last eastin|@MS+Gothic 20:\u4EBA\u3000x x" => "0 5 200 70 17.19 2.81 0 0 10 20 30 40 45 50 120 190 195 200 0 10 20 30 40"
		], "MS Gothic", false, 0.03);
	}

	/**
		What does not show, as a zero width space, is not there for the space around the marks and letters beside it. One that is
		no part of the letter before it stands there like an ideograph without a width.
	**/
	public function test_hiddenCharacters():Void
	{
		if (!hasFont()) return;
		LineCase.check([
			"w66 all eastin|20:\u4E2D>\u3000" => "0 3 20 20 17.19 2.81 0 0 10 20 20 20 30 40 0 10 20",
			"w52 all eastin|20:=\uFF12\u3000=" => "0 4 20 20 17.19 2.81 0 0 0 0 10 20 30 40 40 40 0 10 20 30",
			"w95 all eastin|20:\u300C=\u4E2D\u6587" => "0 4 50 50 17.19 2.81 0 0 5 10 10 10 20 30 40 50 0 10 20 30",
			"w66 last eastin|20:\u3063=\uFF5E" => "0 3 66 40 17.19 2.81 0 0 23 46 46 46 56 66 0 10 20",
			"w110 all eastin|20:\u300C\uFF5E*" => "0 3 30 30 17.19 2.81 0 0 5 10 20 30 30 30 0 10 20",
			"w30 all eastout|@MS+PGothic 20:\u3001\u3001>" => "0 3 25.94 25.94 17.19 2.81 0 0 6.48 12.97 19.45 25.94 25.94 25.94 0 10 20",
			"w52 all eastin|@MS+PGothic 20:\u30FB\u300D=\u300C" => "0 4 45 45 17.19 2.81 0 0 7.5 15 25 35 35 35 40 45 0 10 20 30",
			"w66 all eastin|20:*\u2026\u3001=\u5B57" => "0 5 60 60 17.19 2.81 0 0 0 0 10 20 30 40 40 40 50 60 0 10 20 30 40",
			"w66 last eastin|20:\u4E2D\uFF05*\u30FC" => "0 4 66 60 17.19 2.81 0 0 11.5 23 34.5 46 46 46 56 66 0 10 20 30",
			"w52 all eastin|@MS+PGothic 20:\u2026\u3002>\u3001>" => "0 5 45.94 45.94 17.19 2.81 0 0 10 20 26.48 32.97 32.97 32.97 39.45 45.94 45.94 45.94 0 10 20 30 40",
			"w80 all eastin|20:\u2026=\u5B57=\uFF11=" => "0 6 60 60 17.19 2.81 0 0 10 20 20 20 30 40 40 40 50 60 60 60 0 10 20 30 40 50",
			"w66 all eastout|@MS+PGothic 20:\u300C\uFF08*\u300C" => "0 4 30 30 17.19 2.81 0 0 5 10 15 20 20 20 25 30 0 10 20 30",
			"w30 all eastin|@MS+PGothic 20:a\u4E2D*\u3002>" => "0 1 10 10 17.19 2.81 0 0 5 10 0; 1 2 20 20 17.19 2.81 1 0 10 20 20 20 10 20; 3 2 12.97 12.97 17.19 2.81 0 0 6.48 12.97 12.97 12.97 30 40",
			"w45 all eastout|20:b=\u3000\u300D*" => "0 5 40 40 17.19 2.81 0 0 5 10 10 10 20 30 35 40 40 40 0 10 20 30 40",
			"w52 all eastin|20:\uFF05*\u3001a\u300C\u3042=" => "0 3 30 30 17.19 2.81 0 0 10 20 20 20 25 30 0 10 20; 3 4 50 50 17.19 2.81 0 0 5 10 20 30 40 50 50 50 30 40 50 60",
			"w30 ragged eastin|20:b=\u30FB*" => "0 4 25 25 17.19 2.81 0 0 5 10 10 10 17.5 25 25 25 0 10 20 30",
			"w80 all eastin|@MS+PGothic 20:\uFF1F\u2026\u4E2D>\uFFE5*" => "0 6 80 80 17.19 2.81 0 0 10 20 30 40 50 60 60 60 70 80 80 80 0 10 20 30 40 50",
			"w45 all eastin|@MS+PGothic 20:=\uFF01\u3000\u3000>\uFF09>" => "0 1 0 0 17.19 2.81 0 0 0 0 0; 1 4 20 20 17.19 2.81 1 0 10 20 26.48 32.97 39.45 45.94 45.94 45.94 10 20 30 40; 5 2 10 10 17.19 2.81 0 0 5 10 10 10 50 60",
			"w30 all eastin|20:\u2014\uFF09*\u2014\u2014\uFFE5>\uFF5E" => "0 3 20 20 17.19 2.81 0 0 5 10 15 20 20 20 0 10 20; 3 2 20 20 17.19 2.81 0 0 5 10 15 20 30 40; 5 2 20 20 17.19 2.81 1 0 10 20 20 20 50 60; 7 1 20 20 17.19 2.81 0 0 10 20 70",
			"w95 last eastin|20:\uFF01=\uFF01\u300C=\u300D\uFF12" => "0 7 95 95 17.19 2.81 0 0 10 20 20 20 32.5 45 50 55 55 55 65 75 85 95 0 10 20 30 40 50 60",
			"w66 last eastin|20:\u3002\uFF09\uFFE5\u3000*\uFF12*" => "0 5 66 50 17.19 2.81 0 0 5 10 28 46 56 66 76 86 86 86 0 10 20 30 40; 5 2 20 20 17.19 2.81 0 0 10 20 20 20 50 60",
			"w95 last eastin|20:\uFF5E=\uFF08\uFF05*\u3063\u3002" => "0 7 95 90 17.19 2.81 0 0 10 20 20 20 31.25 42.5 53.75 65 65 65 75 85 90 95 0 10 20 30 40 50 60",
			"w45 last eastleast|20:\u6587>\u2014=" => "0 4 45 30 17.19 2.81 0 0 17.5 35 35 35 40 45 45 45 0 10 20 30",
			"w30 last eastout|20:\u4E2D\u2014\u3000\uFFE5=\uFF05>" => "0 3 30 30 17.19 2.81 0 0 10 20 25 30 40 50 0 10 20; 3 2 20 20 17.19 2.81 0 0 10 20 20 20 30 40; 5 2 20 20 17.19 2.81 0 0 10 20 20 20 50 60",
			"w80 all eastin|20:\u3000\u4E2D\u3000\u3063\u3001=\u3002b=" => "0 1 0 0 17.19 2.81 0 0 10 20 0; 1 6 80 80 17.19 2.81 0 0 10 20 30 40 50 60 65 70 70 70 75 80 10 20 30 40 50 60; 7 2 10 10 17.19 2.81 0 0 5 10 10 10 70 80",
			"w95 last eastin|20:\u2014*\u2014\uFF09\u2014\u30FC*\uFF01" => "0 8 95 90 17.19 2.81 0 0 5 10 10 10 15 20 30 40 47.5 55 65 75 75 75 85 95 0 10 20 30 40 50 60 70",
			"w30 last eastin|@MS+PGothic 20:=\u30FB>\u6587\u3002\u3044*" => "0 3 10 10 17.19 2.81 0 0 0 0 5 10 10 10 0 10 20; 3 1 20 20 17.19 2.81 1 0 10 20 30; 4 1 12.97 12.97 17.19 2.81 0 0 6.48 12.97 40; 5 2 18.98 18.98 17.19 2.81 0 0 9.49 18.98 18.98 18.98 50 60",
			"w66 all eastin|20:\uFF11=\u30FB\uFF08>\u30FC\u3000\u4E2D\u2026" => "0 3 66 35 17.19 2.81 0 0 10 20 20 20 43 66 0 10 20; 3 4 30 30 17.19 2.81 0 0 5 10 10 10 20 30 40 50 30 40 50 60; 7 2 40 40 17.19 2.81 0 0 10 20 30 40 70 80",
			"w110 all eastleast|20:\uFF11=\u3044\u3063=" => "0 5 60 60 17.19 2.81 0 0 10 20 20 20 30 40 50 60 60 60 0 10 20 30 40",
			"w95 ragged eastout|20:\u5B57*\u4E2D\u2014\u6587>" => "0 6 70 70 17.19 2.81 0 0 10 20 20 20 30 40 45 50 60 70 70 70 0 10 20 30 40 50",
			"w80 all eastin|20:\uFF12>\u3044\uFF12>\u3001\uFFE5 \u4E2Da" => "0 6 80 70 17.19 2.81 0 0 12.5 25 25 25 37.5 50 60 70 70 70 75 80 0 10 20 30 40 50; 6 4 65 65 17.19 2.81 0 0 10 20 25 30 42.5 55 60 65 60 70 80 90",
			"w95 ragged eastin|20:\uFF05b\uFF1F*\uFF09\u2026*" => "0 5 70 70 17.19 2.81 0 0 12.5 25 32.5 40 50 60 60 60 65 70 0 10 20 30 40; 5 2 20 20 17.19 2.81 0 0 10 20 20 20 50 60",
			"w95 all eastout|20:\uFF5E=\uFFE5=\uFF12>\u2014\u6587\u3000" => "0 9 90 90 17.19 2.81 0 0 10 20 20 20 30 40 40 40 50 60 60 60 65 70 80 90 100 110 0 10 20 30 40 50 60 70 80",
			"w66 all eastout|20:\u2014\u3000*\u4E2D\u3002\uFF1F\u3001*b" => "0 3 10 10 17.19 2.81 0 0 5 10 20 30 30 30 0 10 20; 3 3 66 60 17.19 2.81 1 0 10 20 33 46 56 66 30 40 50; 6 3 30 30 17.19 2.81 0 0 10 20 20 20 25 30 60 70 80",
			"w52 last eastout|@MS+PGothic 20:\u2014\u2014*\u3063\uFF5E=\u30FC" => "0 4 52 41.95 17.19 2.81 0 0 6.48 12.97 24.48 35.99 35.99 35.99 43.99 52 0 10 20 30; 4 3 52 38.98 17.19 2.81 0 0 16.51 33.02 33.02 33.02 42.51 52 40 50 60",
			"w45 last eastin|@MS+PGothic 20:\uFFE5>\u6587\u4E2D\u30FCb*\uFF08" => "0 3 45 40 17.19 2.81 0 0 12.5 25 25 25 35 45 0 10 20; 3 2 45 38.98 17.19 2.81 0 0 13.01 26.02 35.51 45 30 40; 5 3 45 30 17.19 2.81 0 0 5 10 10 10 27.5 45 50 60 70",
			"w95 all eastin|@MS+PGothic 20:\uFF5E=\u3000 =\u2014=a\uFF01" => "0 9 86.95 86.95 17.19 2.81 0 0 10 20 20 20 26.48 32.97 35.98 38.98 38.98 38.98 45.47 51.95 51.95 51.95 59.45 66.95 76.95 86.95 0 10 20 30 40 50 60 70 80",
			"w400 all eastin|20:\u3000\u3063*\uFF11\uFF09=\u5B57*\u2026=" => "0 10 120 120 17.19 2.81 0 0 10 20 30 40 40 40 50 60 70 80 80 80 90 100 100 100 110 120 120 120 0 10 20 30 40 50 60 70 80 90",
			"w80 ragged eastin|@MS+PGothic 20:\u3044\u3001*\u2026=\u4E2D*" => "0 5 61.95 61.95 17.19 2.81 0 0 9.49 18.98 30.47 41.95 41.95 41.95 51.95 61.95 61.95 61.95 0 10 20 30 40; 5 2 20 20 17.19 2.81 0 0 10 20 20 20 50 60",
			"w95 last eastout|20:\uFF05>\uFF09\uFF08>\u3000\u3063\u30FC*" => "0 3 30 30 17.19 2.81 0 0 10 20 20 20 25 30 0 10 20; 3 6 95 70 17.19 2.81 0 0 5 10 10 10 20 30 52.5 75 85 95 95 95 30 40 50 60 70 80",
			"w95 last eastin|20:\u3001\u3002\u300D\u5B57=\uFF01*\u2014>\uFF01" => "0 7 95 80 17.19 2.81 0 0 5 10 15 20 37.5 55 65 75 75 75 85 95 95 95 0 10 20 30 40 50 60; 7 3 30 30 17.19 2.81 0 0 5 10 10 10 20 30 70 80 90",
			"w95 last eastout|20:\uFF11\u3042>\u3063=\u6587=\u3000\uFF11" => "0 8 95 80 17.19 2.81 0 0 12.5 25 37.5 50 50 50 62.5 75 75 75 85 95 95 95 105 115 0 10 20 30 40 50 60 70; 8 1 20 20 17.19 2.81 0 0 10 20 80",
			"w30 ragged eastin|20:\u3000*\u2014>\u2014\u3000*b" => "0 2 0 0 17.19 2.81 0 0 10 20 20 20 0 10; 2 5 20 20 17.19 2.81 0 0 5 10 10 10 15 20 30 40 40 40 20 30 40 50 60; 7 1 10 10 17.19 2.81 0 0 5 10 70",
			"w52 last eastin|@MS+PGothic 20:\u3044\uFF5E>\u2014\uFF1F\u5B57\u3063\u300C=" => "0 3 52 38.98 17.19 2.81 0 0 16 32 42 52 52 52 0 10 20; 3 2 32.97 32.97 17.19 2.81 0 0 6.48 12.97 22.97 32.97 30 40; 5 2 52 36.02 17.19 2.81 0 0 17.99 35.99 43.99 52 50 60; 7 2 10 10 17.19 2.81 0 0 5 10 10 10 70 80",
			"w52 fit all eastin|20: >\u3042>\uFF5E*\u30FB" => "0 4 52 30 17.19 2.81 0 0 8.67 17.33 24.67 32 42 52 52 52 0 10 20 30; 4 3 35 35 17.19 2.81 0 0 10 20 20 20 27.5 35 40 50 60",
			"w95 last eastin|20:\uFF01*\u6587\uFF09*a\u300D\uFF09\u3002\uFF1F" => "0 5 95 50 17.19 2.81 0 0 21.25 42.5 42.5 42.5 63.75 85 90 95 95 95 0 10 20 30 40; 5 5 95 70 17.19 2.81 0 0 5 10 15 20 25 30 52.5 75 85 95 50 60 70 80 90",
			"w95 all eastin|20:\u3000*\u2014\u2026=\u3000\uFF09\uFFE5\u300C*a" => "0 7 95 80 17.19 2.81 0 0 17.5 35 35 35 40 45 55 65 65 65 75 85 90 95 0 10 20 30 40 50 60; 7 4 50 50 17.19 2.81 0 0 10 20 30 40 40 40 45 50 70 80 90 100",
			"w95 all eastin|@MS+PGothic 20:\u3044\u3000\uFF01*\u5B57b=\uFFE5\uFF05\u6587" => "0 7 95 86.95 17.19 2.81 0 0 9.49 18.98 25.47 31.95 45.17 58.39 58.39 58.39 71.69 85 90 95 95 95 0 10 20 30 40 50 60; 7 3 60 60 17.19 2.81 0 0 10 20 30 40 50 60 70 80 90",
			"w66 last eastleast|20:a=\uFF1F=\uFF12>\u300C" => "0 6 66 55 17.19 2.81 0 0 8.6 17.2 17.2 17.2 31.6 46 46 46 56 66 66 66 0 10 20 30 40 50; 6 1 10 10 17.19 2.81 0 0 5 10 60",
			"w80 last eastin|20: >\u3044=\uFF11*\u300C\u3000\u30FC*" => "0 6 80 50 17.19 2.81 0 0 8 16.01 22.01 28.01 44.01 60.01 60.01 60.01 70.01 80.01 80.01 80.01 0 10 20 30 40 50; 6 4 50 50 17.19 2.81 0 0 5 10 20 30 40 50 50 50 60 70 80 90",
			"w95 last eastout|20:\u2026=\u5B57\u5B57=ab>\u300D" => "0 9 95 95 17.19 2.81 0 0 10 20 20 20 30 40 52.5 65 65 65 70 75 80 85 85 85 90 95 0 10 20 30 40 50 60 70 80",
			"w66 last eastin|20:\u2014=\u3002\u30FB\uFF1F  \uFF01=\u3001*" => "0 2 10 10 17.19 2.81 0 0 5 10 10 10 0 10; 2 5 66 45 17.19 2.81 1 0 5 10 28 46 56 66 71 76 81 86 20 30 40 50 60; 7 4 30 30 17.19 2.81 0 0 10 20 20 20 25 30 30 30 70 80 90 100",
			"w95 ragged eastout|20:\u2014 *\u2014\u6587=\u5B57*" => "0 8 70 70 17.19 2.81 0 0 5 10 15 20 20 20 25 30 40 50 50 50 60 70 70 70 0 10 20 30 40 50 60 70",
			"w400 fit all eastout|20:\u4E2D=\u2026\u30FC>\uFF5E" => "0 6 80 80 17.19 2.81 0 0 10 20 20 20 30 40 50 60 60 60 70 80 0 10 20 30 40 50",
			"w95 all eastout|20:\u2026\u2014\uFF12>\u300D=\u3042 \uFF05*\u300D" => "0 8 95 90 17.19 2.81 0 0 10 20 27.5 35 45 55 55 55 65 75 75 75 85 95 100 105 0 10 20 30 40 50 60 70; 8 3 30 30 17.19 2.81 0 0 10 20 20 20 25 30 80 90 100",
			"w80 all eastleast|@MS+PGothic 20:\u3000=\u3042\u6587\uFF08=\uFF1F>" => "0 6 80 71.95 17.19 2.81 0 0 8.5 16.99 16.99 16.99 28.5 40 50 60 70 80 80 80 0 10 20 30 40 50; 6 2 20 20 17.19 2.81 0 0 10 20 20 20 60 70",
			"w66 all eastin|20:\u30FB*\u30FB\u2014\uFF1F*\u3000\u3001*\u5B57a*" => "0 3 66 25 17.19 2.81 0 0 5 10 10 10 38 66 0 10 20; 3 6 60 60 17.19 2.81 0 0 5 10 20 30 30 30 40 50 55 60 60 60 30 40 50 60 70 80; 9 3 35 35 17.19 2.81 0 0 12.5 25 30 35 35 35 90 100 110",
			"w95 last eastin|20:\u2014\u4E2D\u300D\u4E2D\u4E2D*\u5B57\u2014*\uFF09\u3002" => "0 6 95 90 17.19 2.81 0 0 5.83 11.67 22.5 33.34 43.34 53.34 64.17 75.01 85.01 95.01 95.01 95.01 0 10 20 30 40 50; 6 5 95 50 17.19 2.81 0 0 32.5 65 70 75 75 75 80 85 90 95 60 70 80 90 100",
			"w110 ragged eastin|20:\u3044*\u2014*\u300D\u4E2D*\uFF05" => "0 8 90 90 17.19 2.81 0 0 10 20 20 20 25 30 30 30 40 50 60 70 70 70 80 90 0 10 20 30 40 50 60 70",
			"w95 fit all eastin|@MS+PGothic 20:\u300C\u5B57\u2014\uFF08=\uFF01>" => "0 7 82.97 82.97 17.19 2.81 0 0 5 10 20 30 36.48 42.97 52.97 62.97 62.97 62.97 72.97 82.97 82.97 82.97 0 10 20 30 40 50 60",
			"w400 ragged eastin|20:*\u30FB\u4E2D" => "0 3 40 40 17.19 2.81 0 0 0 0 10 20 30 40 0 10 20",
			"w400 ragged eastin|20:*\uFF08\u4E2D" => "0 3 40 40 17.19 2.81 0 0 0 0 10 20 30 40 0 10 20",
			"w400 ragged eastin|20:*b\u4E2D" => "0 3 40 40 17.19 2.81 0 0 2.5 5 10 15 27.5 40 0 10 20",
			"w400 ragged eastin|20:a *\u30FB\u4E2D" => "0 5 60 60 17.19 2.81 0 0 5 10 15 20 20 20 30 40 50 60 0 10 20 30 40",
			"w400 ragged eastin|20:a *\uFF08\u4E2D" => "0 5 60 60 17.19 2.81 0 0 5 10 15 20 20 20 30 40 50 60 0 10 20 30 40",
			"w400 ragged eastin|20:a *b\u4E2D" => "0 5 60 60 17.19 2.81 0 0 5 10 15 20 22.5 25 30 35 47.5 60 0 10 20 30 40",
			"w400 ragged eastin|20:\u4E2D *\u30FB\u4E2D" => "0 5 70 70 17.19 2.81 0 0 10 20 25 30 30 30 40 50 60 70 0 10 20 30 40",
			"w400 ragged eastin|20:\u4E2D *\uFF08\u4E2D" => "0 5 70 70 17.19 2.81 0 0 10 20 25 30 30 30 40 50 60 70 0 10 20 30 40",
			"w400 ragged eastin|20:\u6587*\u4E2D" => "0 3 40 40 17.19 2.81 0 0 10 20 20 20 30 40 0 10 20",
			"w400 ragged eastin|20:\u6587*a" => "0 3 35 35 17.19 2.81 0 0 12.5 25 25 25 30 35 0 10 20",
			"w400 ragged eastin|20:a*\u4E2D" => "0 3 35 35 17.19 2.81 0 0 5 10 10 10 22.5 35 0 10 20",
			"w400 ragged eastin|20:\u6587*\u3002" => "0 3 30 30 17.19 2.81 0 0 10 20 20 20 25 30 0 10 20",
			"w400 ragged eastin|20:\u3002*\u4E2D" => "0 3 40 40 17.19 2.81 0 0 10 20 20 20 30 40 0 10 20",
			"w400 ragged eastin|20:\uFF08*\u4E2D" => "0 3 30 30 17.19 2.81 0 0 5 10 10 10 20 30 0 10 20",
			"w400 ragged eastin|20:\u6587*A\u4E2D" => "0 4 60 60 17.19 2.81 0 0 12.5 25 25 25 30 35 47.5 60 0 10 20 30",
			"w400 ragged eastin|20:\u6587*" => "0 2 20 20 17.19 2.81 0 0 10 20 20 20 0 10",
			"w400 ragged eastin|20:=\u30FB\u300C" => "0 3 25 25 17.19 2.81 0 0 0 0 7.5 15 20 25 0 10 20",
			"w100 last eastin|20:*\u4E2D" => "0 2 100 20 17.19 2.81 0 0 40 80 90 100 0 10",
			"w5 fit all eastin|20:\u6587*\u3000\u4E2D" => "0 3 20 20 17.19 2.81 0 0 10 20 20 20 30 40 0 10 20; 3 1 20 20 17.19 2.81 0 0 10 20 30",
			"w5 fit all eastin|20:\u6587*\u3002\u4E2D" => "0 2 20 20 17.19 2.81 1 0 10 20 20 20 0 10; 2 1 10 10 17.19 2.81 0 0 5 10 20; 3 1 20 20 17.19 2.81 0 0 10 20 30",
			"w5 fit all eastin|20:\uFF08*\u4E2D" => "0 2 10 10 17.19 2.81 1 0 5 10 10 10 0 10; 2 1 20 20 17.19 2.81 0 0 10 20 20",
			"w5 fit all eastin|20:\u3002*\u4E2D" => "0 2 10 10 17.19 2.81 0 0 5 10 10 10 0 10; 2 1 20 20 17.19 2.81 0 0 10 20 20",
			"w5 fit last eastout|20:\u300C>\u4E2D" => "0 2 10 10 17.19 2.81 1 0 5 10 10 10 0 10; 2 1 20 20 17.19 2.81 0 0 10 20 20",
			"w5 fit all eastin|20:\u3001*\u3001\u4E2D" => "0 2 10 10 17.19 2.81 1 0 5 10 10 10 0 10; 2 1 10 10 17.19 2.81 0 0 5 10 20; 3 1 20 20 17.19 2.81 0 0 10 20 30",
			"w30 ragged eastin|20:=\uFF08\u4E2D" => "0 3 30 30 17.19 2.81 0 0 0 0 5 10 20 30 0 10 20"
		], "MS Gothic", false, #if (js && html5) 0.2 #else 0.03 #end); // a browser rounds the widths of MS PGothic
	}

	#if (flash || lime_cairo)
	/**
		Where a mark is drawn, as the left and the right end of its ink. A case has the font, the justification, the style and
		how much wider the line is than its text, then after "|" what is before the mark, the mark, and what is after it.
	**/
	public function test_ink():Void
	{
		if (!hasFont()) return;
		var cases = [
			"MS PGothic;last;in;-8||\u30FB|\u4E2D\u3001\u4E2D\u3002" => "7 13",
			"MS Gothic;last;in;-8|\u4E2D\u3001\u4E2D|\u30FB|\u4E2D\u4E2D\u3002" => "133 139",
			"MS PGothic;last;in;-8|\u3001|\uFF08|\u4E2D" => "46 55",
			"MS Gothic;last;in;-8|\u4E2D|\u30FB|\u4E2D" => "99 105",
			"MS Gothic;last;in;-8|\u4E2D\u3002|\u30FB|\u4E2D\u3002" => "67 73",
			"MS Gothic;last;in;-8|\u4E2D|\u30FB|\u4E2D\u3001\u4E2D\u3002" => "53 59",
			"MS Gothic;last;in;-8|\u4E2D\u200E|\u30FB|\u4E2D\u3001\u4E2D\u3002" => "53 59"
		];
		for (spec in cases.keys())
		{
			var parts = spec.split("|"), words = parts[0].split(";");
			var line = makeInk(parts, words[0], words[1] == "last" ? ALL_INCLUDING_LAST : UNJUSTIFIED, words[2],
				makeInk(parts, words[0], UNJUSTIFIED, words[2], 1000).textWidth + Std.parseFloat(words[3]));
			var bitmap = new BitmapData(300, 60, true, 0);
			bitmap.draw(line, new Matrix(1, 0, 0, 1, 20, 45));
			var ink = bitmap.getColorBoundsRect(0x80000000, 0x80000000, true), expected = cases[spec].split(" ");
			var isSame = Math.abs(ink.left - 20 - Std.parseInt(expected[0])) <= 1 && Math.abs(ink.right - 20 - Std.parseInt(expected[1])) <= 1;
			Assert.isTrue(isSame, spec + " is from " + (ink.left - 20) + " to " + (ink.right - 20) + " and not " + cases[spec]);
		}
	}

	private function makeInk(parts:Array<String>, font:String, justification:LineJustification, style:String, width:Float):TextLine
	{
		var elements = new Vector<ContentElement>();
		for (i in 1...4)
		{
			var format = new ElementFormat(new FontDescription(font), 40);
			// only the mark can be seen
			format.alpha = i == 2 ? 1 : 0;
			if (parts[i] != "") elements.push(new TextElement(parts[i], format));
		}
		var block = new TextBlock(new GroupElement(elements));
		block.textJustifier = new EastAsianJustifier("ja", justification, style == "in" ? PUSH_IN_KINSOKU : PUSH_OUT_ONLY);
		return block.createTextLine(null, width);
	}
	#end
}

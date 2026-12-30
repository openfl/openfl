package;

import openfl.display.Sprite;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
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
	What `TextLine.dump()` and `TextBlock.dump()` write.
**/
class TextLineDumpTest extends EngineTest
{
	private static inline var HEADER:String = "<?xml version='1.0' encoding='UTF-8'?>\n";

	private function text(text:String, size:Float = 20):TextElement
	{
		return new TextElement(text, new ElementFormat(new FontDescription("Arial"), size));
	}

	private function graphic(width:Float, height:Float):GraphicElement
	{
		return new GraphicElement(new Sprite(), width, height, new ElementFormat(new FontDescription("Arial"), 20));
	}

	private function makeLines(block:TextBlock, width:Float):Array<TextLine>
	{
		var lines = [], line = block.createTextLine(null, width);
		while (line != null)
		{
			lines.push(line);
			line = block.createTextLine(line, width);
		}
		return lines;
	}

	private function count(text:String, part:String):Int
	{
		return text.split(part).length - 1;
	}

	/** The values of an attribute in all elements that have it, without the zeros at the end of a number. **/
	private function read(dump:String, element:String, attribute:String):String
	{
		var values = [];
		for (part in dump.split("<" + element + " ").slice(1))
		{
			var value = part.split("/>")[0].split(attribute + "='")[1].split("'")[0];
			values.push(value.indexOf(".") == -1 ? value : ~/\.?0+$/.replace(value, ""));
		}
		return values.join(" ");
	}

	public function test_wholeText()
	{
		if (!isWindows() #if html5 || true #end)
		{
			Assert.pass();
			return;
		}
		var line = "<line ascent='14.56054687500' descent='4.20898437500' rotation='0'>\n" + "  <elements>\n"
			+ "    <glyph isEmbedded='n' fontName='Arial' isBold='n' isItalic='n' gid='68' pointSize='20.00000000000' x='0.00000000000' y='0.00000000000' rotation='0' color='#FF000000'/>\n"
			+ "    <glyph isEmbedded='n' fontName='Arial' isBold='n' isItalic='n' gid='55' pointSize='20.00000000000' x='10.99609375000' y='0.00000000000' rotation='0' color='#FF000000'/>\n"
			+ "  </elements>\n" + "  <clusters>\n"
			+ "    <cluster xLeft='0.00000000000' xCenter='5.49804687500' xRight='10.99609375000' cursorOnLeft='n' cursorOnRight='y' wordBoundaryOnLeft='y' wordBoundaryOnRight='n'/>\n"
			+ "    <cluster xLeft='10.99609375000' xCenter='16.99707031250' xRight='22.99804687500' cursorOnLeft='y' cursorOnRight='y' wordBoundaryOnLeft='n' wordBoundaryOnRight='y'/>\n"
			+ "  </clusters>\n" + "</line>\n";
		var block = new TextBlock(text("aT"));
		Assert.equals(HEADER + line, block.createTextLine().dump());
		// each row has two more spaces before it there
		Assert.equals(HEADER + "<block>\n  " + line.split("\n").slice(0, -1).join("\n  ") + "\n</block>\n", block.dump());
	}

	public function test_glyphs()
	{
		if (!isWindows() #if html5 || true #end)
		{
			Assert.pass();
			return;
		}
		// a tab and a line end have the glyph of a space, and a line end of two characters has two
		var dump = new TextBlock(text("a\tb\r\n")).createTextLine().dump();
		Assert.equals("68 3 69 3 3", read(dump, "glyph", "gid"));
		Assert.equals("0 10.99609375 48 58.99609375 64.9921875", read(dump, "glyph", "x"));
		Assert.equals(4, count(dump, "<cluster "));
		// what does not show has none
		dump = new TextBlock(text("a\u00ADb\u200Bc")).createTextLine().dump();
		Assert.equals("68 69 70", read(dump, "glyph", "gid"));
		Assert.equals("0 10.99609375 10.99609375 21.9921875 21.9921875", read(dump, "cluster", "xLeft"));
		dump = new TextBlock(text("a\x0B")).createTextLine().dump();
		Assert.equals("68", read(dump, "glyph", "gid"));
		// but a soft hyphen at the end of a line is a hyphen
		dump = new TextBlock(text("aaa\u00ADbbb")).createTextLine(null, 50).dump();
		Assert.equals("68 68 68 16", read(dump, "glyph", "gid"));

		var format = new ElementFormat(new FontDescription("_serif", FontWeight.BOLD), 12.5, 0x12ABCD, 0.5);
		format.baselineShift = 2.25;
		var other = new ElementFormat(new FontDescription("ARIAL", FontWeight.NORMAL, FontPosture.ITALIC), 20, 0xFF, 0);
		dump = new TextBlock(new GroupElement(list([new TextElement("a", format), new TextElement("b", other)]))).createTextLine().dump();
		Assert.equals("Times New Roman Arial", read(dump, "glyph", "fontName"));
		Assert.equals("y n", read(dump, "glyph", "isBold"));
		Assert.equals("n y", read(dump, "glyph", "isItalic"));
		Assert.equals("12.5 20", read(dump, "glyph", "pointSize"));
		Assert.equals("2.25 0", read(dump, "glyph", "y"));
		Assert.equals("#7F12ABCD #000000FF", read(dump, "glyph", "color"));

		for (rotation in [TextRotation.ROTATE_90, TextRotation.ROTATE_180, TextRotation.ROTATE_270])
		{
			var block = new TextBlock(new GroupElement(list([text("a"), graphic(20, 30.5)])));
			block.lineRotation = rotation;
			dump = block.createTextLine().dump();
			var degrees = rotation == TextRotation.ROTATE_90 ? "90" : rotation == TextRotation.ROTATE_180 ? "180" : "270";
			Assert.isTrue(dump.indexOf("' rotation='" + degrees + "'>\n") > -1, degrees);
			Assert.equals(degrees, read(dump, "glyph", "rotation"));
			Assert.equals(degrees, read(dump, "graphic", "rotation"));
			Assert.equals(rotation == TextRotation.ROTATE_90 ? "30.5" : rotation == TextRotation.ROTATE_180 ? "-10.99609375" : "-30.5",
				read(dump, "graphic", "x"));
			Assert.equals(rotation == TextRotation.ROTATE_90 ? "10.99609375" : rotation == TextRotation.ROTATE_180 ? "30.5" : "-10.99609375",
				read(dump, "graphic", "y"));
			// the atoms are told as if the line was not turned
			Assert.equals("0 10.99609375", read(dump, "cluster", "xLeft"));
		}
	}

	public function test_graphics()
	{
		var elements = [graphic(20, 30.5), new GraphicElement(null, 10, 10.25, new ElementFormat()), graphic(5, 3.5)];
		var line = new TextBlock(new GroupElement(list([elements[0], elements[1], elements[2]]))).createTextLine();
		var dump = line.dump();
		Assert.equals(3, count(dump, "<graphic "));
		Assert.equals(0, count(dump, "<glyph "));
		Assert.equals("0 20 30", read(dump, "graphic", "x"));
		Assert.equals("-30.5 -10.25 -3.5", read(dump, "graphic", "y"));
		Assert.equals("0 20 30", read(dump, "cluster", "xLeft"));
		Assert.equals("10 25 32.5", read(dump, "cluster", "xCenter"));
		Assert.equals("20 30 35", read(dump, "cluster", "xRight"));

		// the child is -1 where the element has no graphic, or that is no longer on the line
		var children = read(dump, "graphic", "child").split(" ");
		Assert.equals("0", children[0]);
		Assert.equals("-1", children[1]);
		line.addChildAt(new Sprite(), 0);
		Assert.equals("1", read(line.dump(), "graphic", "child").split(" ")[0]);
		line.removeChildAt(1);
		Assert.equals("-1", read(line.dump(), "graphic", "child").split(" ")[0]);

		#if !flash
		// AIR 32 writes a whole number below 0 as one too much, as -29 for this -30
		Assert.equals("-30", read(new TextBlock(graphic(20, 30)).createTextLine().dump(), "graphic", "y"));
		#end
	}

	public function test_cursorsAndWords()
	{
		var block = new TextBlock(text("ab cd"));
		var lines = makeLines(block, 30);
		Assert.equals(2, lines.length);
		// there is no cursor before the first character of the text block
		Assert.equals("n y y", read(lines[0].dump(), "cluster", "cursorOnLeft"));
		Assert.equals("y y y", read(lines[0].dump(), "cluster", "cursorOnRight"));
		Assert.equals("y y", read(lines[1].dump(), "cluster", "cursorOnLeft"));
		Assert.equals("y y", read(lines[1].dump(), "cluster", "cursorOnRight"));
		Assert.equals("y n y", read(lines[0].dump(), "cluster", "wordBoundaryOnLeft"));
		Assert.equals("n y y", read(lines[0].dump(), "cluster", "wordBoundaryOnRight"));

		// which is the one on the right in text from right to left
		var dump = new TextBlock(text("\u05D0\u05D1 \u05D2")).createTextLine().dump();
		Assert.equals("y y y y", read(dump, "cluster", "cursorOnLeft"));
		Assert.equals("y y y n", read(dump, "cluster", "cursorOnRight"));
		Assert.equals("y y y n", read(dump, "cluster", "wordBoundaryOnLeft"));
		Assert.equals("y y n y", read(dump, "cluster", "wordBoundaryOnRight"));

		block = new TextBlock(text("a \u05D0"));
		block.bidiLevel = 1;
		dump = block.createTextLine().dump();
		Assert.equals("y y n", read(dump, "cluster", "cursorOnLeft"));
		Assert.equals("y y y", read(dump, "cluster", "cursorOnRight"));
	}

	public function test_baselines()
	{
		var block = new TextBlock(graphic(20, 30.5));
		block.baselineFontDescription = new FontDescription("Arial");
		block.baselineFontSize = 20;
		block.baselineZero = TextBaseline.ASCENT;
		var line = block.createTextLine(), dump = line.dump();
		Assert.equals("0", read(dump, "line", "ascent"));
		Assert.floatEquals(line.descent, Std.parseFloat(read(dump, "line", "descent")));
		Assert.floatEquals(line.getBaselinePosition("roman") - 30.5, Std.parseFloat(read(dump, "graphic", "y")), 0.0001);
	}

	public function test_linesThatAreNotValid()
	{
		Assert.equals(HEADER + "<block>\n</block>\n", new TextBlock().dump());
		var block = new TextBlock(text("aa bb cc dd"));
		Assert.equals(HEADER + "<block>\n</block>\n", block.dump());
		var lines = makeLines(block, 30);
		Assert.equals(4, lines.length);
		Assert.equals(4, count(block.dump(), "  <line "));
		Assert.equals(11, count(block.dump(), "<cluster "));

		// it needs nothing of what these drop
		lines[0].flushAtomData();
		block.releaseLineCreationData();
		Assert.equals(4, count(block.dump(), "  <line "));
		Assert.equals(3, count(lines[0].dump(), "<cluster "));

		lines[2].validity = "invalid";
		Assert.isNull(lines[2].dump());
		Assert.equals(3, count(lines[1].dump(), "<cluster "));
		Assert.equals(2, count(lines[3].dump(), "<cluster "));
		Assert.equals(2, count(block.dump(), "  <line "));

		lines[1].validity = "static";
		Assert.isNull(lines[1].dump());
		Assert.equals(1, count(block.dump(), "  <line "));

		lines = makeLines(block, 30);
		block.releaseLines(lines[1], lines[1]);
		Assert.isNull(lines[1].dump());
		Assert.isNull(lines[2].dump());
		Assert.equals(1, count(block.dump(), "  <line "));

		cast(block.content, TextElement).text = "b";
		Assert.isNull(lines[0].dump());
		Assert.equals(HEADER + "<block>\n</block>\n", block.dump());
	}
}

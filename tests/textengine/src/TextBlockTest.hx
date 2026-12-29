package;

import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.text.engine.BreakOpportunity;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.LineJustification;
import openfl.text.engine.SpaceJustifier;
import openfl.text.engine.TabAlignment;
import openfl.text.engine.TabStop;
import openfl.text.engine.TextBaseline;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.text.engine.TextLineCreationResult;
import openfl.text.engine.TextRotation;
import openfl.Vector;
import utest.Assert;

/**
	Making, releasing and finding the lines of a text block, as AIR 32 does it.
**/
class TextBlockTest extends EngineTest
{
	private var format:ElementFormat = new ElementFormat(new FontDescription("Arial"), 14);

	/** Five lines, a word of three characters each. **/
	private function makeBlock():TextBlock
	{
		return new TextBlock(new TextElement("mm mm mm mm mm ", format));
	}

	private function makeLines(block:TextBlock, width:Float = 30):Array<TextLine>
	{
		var lines = [], line = block.createTextLine(null, width);
		while (line != null)
		{
			lines.push(line);
			line = block.createTextLine(line, width);
		}
		return lines;
	}

	/** The lines from the first on, as begin, length and the first letter of the validity. **/
	private function assertLines(expected:String, block:TextBlock, ?pos:haxe.PosInfos):Void
	{
		var found = [], line = block.firstLine, last:TextLine = null;
		while (line != null)
		{
			Assert.isTrue(line.previousLine == last, "previousLine", pos);
			found.push(line.textBlockBeginIndex + "+" + line.rawTextLength + Std.string(line.validity).charAt(0));
			last = line;
			line = line.nextLine;
		}
		Assert.isTrue(block.lastLine == last, "lastLine", pos);
		Assert.equals(expected, found.join(" "), pos);
	}

	public function test_defaults()
	{
		var block = new TextBlock();
		Assert.isNull(block.content);
		Assert.isNull(block.tabStops);
		Assert.isTrue(block.lineRotation == TextRotation.ROTATE_0);
		Assert.isTrue(block.baselineZero == TextBaseline.ROMAN);
		Assert.equals(0, block.bidiLevel);
		Assert.isTrue(block.applyNonLinearFontScaling);
		Assert.isNull(block.baselineFontDescription);
		Assert.equals(12.0, block.baselineFontSize);
		Assert.isNull(block.firstLine);
		Assert.isNull(block.lastLine);
		Assert.isNull(block.firstInvalidLine);
		Assert.isNull(block.textLineCreationResult);
		Assert.isTrue(block.userData == null);

		var justifier:SpaceJustifier = cast block.textJustifier;
		Assert.equals("en", justifier.locale);
		Assert.isTrue(justifier.lineJustification == LineJustification.UNJUSTIFIED);
		Assert.isFalse(justifier.letterSpacing);
	}

	public function test_propertiesOfConstructor()
	{
		var stops = new Vector<TabStop>();
		stops.push(new TabStop(TabAlignment.START, 20));
		// two may be at one place
		stops.push(new TabStop(TabAlignment.END, 20));
		var element = new TextElement("a", format), font = new FontDescription("Arial");
		var block = new TextBlock(element, stops, new SpaceJustifier("de", LineJustification.ALL_INCLUDING_LAST, true), TextRotation.ROTATE_90,
			TextBaseline.ASCENT, 1, false, font, 0);
		Assert.isTrue(block.content == element);
		Assert.equals(2, block.tabStops.length);
		Assert.equals("de", block.textJustifier.locale);
		Assert.isTrue(block.textJustifier.lineJustification == LineJustification.ALL_INCLUDING_LAST);
		Assert.isTrue(block.lineRotation == TextRotation.ROTATE_90);
		Assert.isTrue(block.baselineZero == TextBaseline.ASCENT);
		Assert.equals(1, block.bidiLevel);
		Assert.isFalse(block.applyNonLinearFontScaling);
		Assert.isTrue(block.baselineFontDescription == font);
		Assert.equals(0.0, block.baselineFontSize);
	}

	public function test_errorsOfProperties()
	{
		var block = new TextBlock(), element = new TextElement("a", format);
		var group = new GroupElement(list([element]));
		assertError(ArgumentError, 2004, function() block.content = element);
		assertError(ArgumentError, 2004, function() block.bidiLevel = -1);
		assertError(ArgumentError, 2004, function() block.baselineFontSize = -1);
		assertError(ArgumentError, 2008, function() block.lineRotation = TextRotation.AUTO);
		assertError(TypeError, 2007, function() block.lineRotation = null);
		assertError(ArgumentError, 2008, function() block.baselineZero = TextBaseline.USE_DOMINANT_BASELINE);
		assertError(TypeError, 2007, function() block.baselineZero = null);
		assertError(TypeError, 2007, function() block.textJustifier = null);
		var stops = new Vector<TabStop>();
		stops.push(new TabStop(TabAlignment.START, 50));
		stops.push(new TabStop(TabAlignment.START, 40));
		assertError(ArgumentError, 2004, function() block.tabStops = stops);
		assertError(ArgumentError, 2004, function() new TextBlock(element));
		block.content = group;
		Assert.isTrue(element.textBlock == block);
		block.content = null;
		Assert.isNull(element.textBlock);
		block.baselineFontSize = 0;
		Assert.equals(0.0, block.baselineFontSize);
	}

	public function test_contentOfAnotherBlock()
	{
		var block = makeBlock(), content = block.content;
		makeLines(block);
		var other = new TextBlock(content);
		Assert.isTrue(block.content == content);
		Assert.isTrue(other.content == content);
		Assert.isTrue(content.textBlock == other);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
		makeLines(other);
		content.elementFormat = format;
		assertLines("0+3i 3+3i 6+3i 9+3i 12+3i", other);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
	}

	public function test_copies()
	{
		var block = new TextBlock(), stop = new TabStop(TabAlignment.START, 50);
		var stops = new Vector<TabStop>();
		stops.push(stop);
		block.tabStops = stops;
		stops.push(new TabStop(TabAlignment.START, 60));
		Assert.equals(1, block.tabStops.length);
		Assert.isTrue(block.tabStops[0] == stop);
		Assert.isFalse(block.tabStops == block.tabStops);

		var justifier = new SpaceJustifier("en", LineJustification.ALL_BUT_LAST);
		block.textJustifier = justifier;
		justifier.letterSpacing = true;
		Assert.isFalse((cast block.textJustifier : SpaceJustifier).letterSpacing);
		Assert.isTrue(block.textJustifier.lineJustification == LineJustification.ALL_BUT_LAST);
	}

	public function test_results()
	{
		var block = new TextBlock();
		Assert.isNull(block.createTextLine());
		Assert.isNull(block.textLineCreationResult);

		block.content = new TextElement();
		Assert.isNull(block.createTextLine());
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);

		block = makeBlock();
		Assert.isNull(block.createTextLine(null, 0));
		Assert.isNull(block.textLineCreationResult);
		Assert.isNull(block.createTextLine(null, 5));
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.INSUFFICIENT_WIDTH);
		Assert.isNull(block.createTextLine(null, Math.NaN));
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.INSUFFICIENT_WIDTH);
		Assert.equals(1, block.createTextLine(null, 0, 0, true).rawTextLength);
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.EMERGENCY);
		var line = block.createTextLine();
		Assert.equals(15, line.rawTextLength);
		Assert.equals(1000000.0, line.specifiedWidth);
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.SUCCESS);
		Assert.isNull(block.createTextLine(line));
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);

		// a graphic alone is no emergency
		block = new TextBlock(new GraphicElement(null, 50, 10, format));
		Assert.isNull(block.createTextLine(null, 30));
		Assert.equals(50.0, block.createTextLine(null, 30, 0, true).textWidth);
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.SUCCESS);
	}

	/** If something has to fit, any width will do that is not too large: a tab has a width of 1 then, and a word its first letter. **/
	public function test_widthsForSomething()
	{
		var widths:Array<Float> = [0, -1, -1000000000, Math.NaN, Math.NEGATIVE_INFINITY];
		for (width in widths)
		{
			for (isNew in [true, false])
			{
				function make(text:String):TextLine
				{
					var block = new TextBlock(new TextElement(text, format));
					return isNew ? block.createTextLine(null, width, 0, true) : block.recreateTextLine(block.createTextLine(), null, width, 0, true);
				}
				var line = make("\ta");
				Assert.equals(1.0, line.textWidth);
				Assert.equals(1, line.rawTextLength);
				Assert.equals(Std.string(width), Std.string(line.specifiedWidth));
				Assert.isTrue(line.textBlock.textLineCreationResult == TextLineCreationResult.SUCCESS);
				line = make("ab");
				Assert.equals(1, line.rawTextLength);
				Assert.isTrue(line.textWidth > 5);
				Assert.equals(Std.string(width), Std.string(line.specifiedWidth));
				Assert.isTrue(line.textBlock.textLineCreationResult == TextLineCreationResult.EMERGENCY);
			}
		}

		var block = new TextBlock(new TextElement("\ta", format));
		Assert.isNull(block.createTextLine(null, 0));
		for (fits in [false, true])
		{
			Assert.equals(0.5, block.createTextLine(null, 0.5, 0, fits).textWidth);
			Assert.equals(1.0, block.createTextLine(null, 1, 0, fits).textWidth);
			Assert.equals(2, block.createTextLine(null, 1000000, 0, fits).atomCount);
			assertError(ArgumentError, 2004, function() block.createTextLine(null, 1000001, 0, fits));
			assertError(ArgumentError, 2004, function() block.createTextLine(null, Math.POSITIVE_INFINITY, 0, fits));
		}
		// a space or a tab has room in any width but none
		for (text in ["\ta", " a"])
		{
			block = new TextBlock(new TextElement(text, format));
			Assert.isNull(block.recreateTextLine(block.createTextLine(), null, 0));
			Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.INSUFFICIENT_WIDTH);
			var line = block.createTextLine(null, 0.0004);
			Assert.equals(1, line.rawTextLength);
			Assert.isTrue(line.textWidth < 0.0005);
		}
		block = new TextBlock(new TextElement("\ta", format));
		assertError(ArgumentError, 2004, function() block.createTextLine(null, Math.NEGATIVE_INFINITY));
		assertError(ArgumentError, 2004, function() block.recreateTextLine(block.createTextLine(), null, -1));
	}

	/** A line that was taken out can be made again, as one of the same text block or of another. **/
	public function test_recreateTextLine_released()
	{
		for (isSame in [true, false])
		{
			var block = makeBlock(), other = isSame ? block : makeBlock(), line = block.createTextLine(null, 50);
			block.releaseLines(line, line);
			Assert.isNull(line.textBlock);
			Assert.isTrue(other.recreateTextLine(line, null, 100) == line);
			Assert.isTrue(line.textBlock == other);
			Assert.isTrue(other.firstLine == line);
			Assert.equals("valid", line.validity);
			Assert.equals(100.0, line.specifiedWidth);
		}
	}

	public function test_softHyphen_beforeASurrogatePair()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		// a line may end before an ideograph without the hyphen, but not before a letter
		var letters = [
			"b" => 32.9970703125,
			"\u{1D400}" => 32.9970703125,
			"\u{10400}" => 32.9970703125,
			"\u{20000}" => 28.0
		];
		for (letter in letters.keys())
		{
			var element = new TextElement("xxxx\u00AD" + letter + letter + letter + letter + letter + letter,
				new ElementFormat(new FontDescription("Arial"), 14));
			var line = new TextBlock(element).createTextLine(null, 40);
			Assert.equals(5, line.rawTextLength, letter);
			Assert.isTrue(Math.abs(line.textWidth - letters[letter]) < 0.05, letter + " " + line.textWidth);
		}
	}

	public function test_softHyphen_atTheStartOfALine()
	{
		if (!isWindows())
		{
			Assert.pass();
			return;
		}
		// the letters of each line and how wide they are, by the text with BreakOpportunity.ALL and the text after it
		var cases = [
			"abc_|_defghi" => "1:8 1:8 1:7 1:0 4:20 3:19",
			"abc|defghi" => "1:8 1:8 1:7 3:20 3:19",
			"|_defghi" => "4:20 3:19",
			"|__defghi" => "2:5 3:20 3:19",
			"|aaa _defghi" => "2:16 2:8 4:20 3:19"
		];
		for (key in cases.keys())
		{
			var parts = key.split("_").join("\u00AD").split("|"), elements:Array<openfl.text.engine.ContentElement> = [];
			for (i in 0...2)
			{
				var format = new ElementFormat(new FontDescription("Arial"), 14);
				format.breakOpportunity = i == 0 ? BreakOpportunity.ALL : BreakOpportunity.AUTO;
				elements.push(new TextElement(parts[i], format));
			}
			var block = new TextBlock(new GroupElement(list(elements)));
			var lines = [], line = block.createTextLine(null, 20);
			while (line != null)
			{
				lines.push(line.rawTextLength + ":" + Math.round(line.textWidth));
				line = block.createTextLine(line, 20);
			}
			Assert.equals(cases[key], lines.join(" "), key);
		}
	}

	public function test_createTextLine_noContent()
	{
		// there is no line of any width then, not even of a wrong one
		var block = new TextBlock();
		Assert.isNull(block.createTextLine());
		Assert.isNull(block.createTextLine(null, -1));
		Assert.isNull(block.textLineCreationResult);
	}

	public function test_errorsOfCreation()
	{
		var block = makeBlock(), lines = makeLines(block);
		assertError(ArgumentError, 2004, function() block.createTextLine(null, -1));
		assertError(ArgumentError, 2004, function() block.createTextLine(null, 1000001));
		assertError(ArgumentError, 2004, function() block.createTextLine(makeLines(makeBlock())[0], 30));
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);
		assertError(ArgumentError, 2004, function() block.recreateTextLine(null));
		assertError(ArgumentError, 2004, function() block.recreateTextLine(lines[0], lines[0]));
		lines[1].validity = "invalid";
		assertError(ArgumentError, 2004, function() block.createTextLine(lines[1], 30));
		lines[1].validity = "static";
		assertError(ArgumentError, 2004, function() block.createTextLine(lines[1], 30));
		#if !flash
		// these end a program in AIR 32, even inside of a try block
		assertError(ArgumentError, 2005, function() new TextBlock().recreateTextLine(lines[0]));
		assertError(openfl.errors.Error, 2175, function() new TextBlock(new TextElement("a")).createTextLine());
		#end
	}

	public function test_lines()
	{
		var block = makeBlock(), lines = makeLines(block);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
		Assert.isTrue(block.firstLine == lines[0]);
		Assert.isNull(block.firstInvalidLine);

		// one that ends where another begins changes none of the others
		var line = block.createTextLine(null, 30);
		Assert.isFalse(line == lines[0]);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
		Assert.isTrue(lines[0].validity == "invalid");
		Assert.isNull(lines[0].nextLine);
		Assert.isTrue(lines[0].textBlock == block);

		// a shorter one leaves what it does not reach
		line = block.createTextLine(lines[1], 15);
		Assert.equals(1, line.rawTextLength);
		assertLines("0+3v 3+3v 6+1v 6+2i 9+3p 12+3p", block);
		Assert.isTrue(block.firstInvalidLine == lines[2]);
		assertError(ArgumentError, 2004, function() block.createTextLine(lines[3], 30));

		// those that were no longer right stay so
		var other = makeBlock(), others = makeLines(other);
		others[3].validity = "invalid";
		other.createTextLine(null, 15);
		assertLines("0+1v 0+2i 3+3p 6+3p 9+3i 12+3p", other);

		// a longer one takes others out
		line = block.createTextLine(line);
		assertLines("0+3v 3+3v 6+1v 7+8v", block);
		Assert.isTrue(lines[2].validity == "invalid");
		Assert.isTrue(lines[4].validity == "invalid");
	}

	public function test_invalidLines()
	{
		var block = makeBlock();
		for (change in [
			function() block.content = block.content,
			function() block.lineRotation = TextRotation.ROTATE_0,
			function() block.bidiLevel = 0,
			function() block.tabStops = null,
			function() block.textJustifier = block.textJustifier
		])
		{
			makeLines(block);
			assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
			change();
			assertLines("0+3i 3+3i 6+3i 9+3i 12+3i", block);
			Assert.isNull(block.textLineCreationResult);
			Assert.isTrue(block.firstInvalidLine == block.firstLine);
			Assert.isTrue(block.firstLine.textBlock == block);
		}

		makeLines(block);
		block.baselineZero = TextBaseline.ASCENT;
		block.baselineFontSize = 20;
		block.baselineFontDescription = new FontDescription("Arial");
		block.applyNonLinearFontScaling = false;
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
	}

	public function test_releaseLines()
	{
		var block = makeBlock(), lines = makeLines(block);
		assertError(TypeError, 2007, function() block.releaseLines(null, lines[0]));
		assertError(TypeError, 2007, function() block.releaseLines(lines[0], null));
		assertError(ArgumentError, 2004, function() block.releaseLines(lines[0], makeLines(makeBlock())[0]));

		block.releaseLines(lines[2], lines[1]);
		assertLines("0+3v 9+3i 12+3i", block);
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);
		for (line in [lines[1], lines[2]])
		{
			Assert.isNull(line.textBlock);
			Assert.isNull(line.previousLine);
			Assert.isNull(line.nextLine);
			Assert.isTrue(line.validity == "invalid");
			Assert.equals(3, line.atomCount);
		}
		assertError(ArgumentError, 2004, function() block.releaseLines(lines[1], lines[1]));
		Assert.isTrue(block.getTextLineAtCharIndex(4) == lines[3]);

		block.releaseLines(block.firstLine, block.lastLine);
		assertLines("", block);

		// one of them
		block = makeBlock();
		lines = makeLines(block);
		block.releaseLines(lines[1], lines[1]);
		assertLines("0+3v 6+3i 9+3i 12+3i", block);
	}

	/** Lines that a new one has pushed out of their block stay together, until one of them is used again. **/
	public function test_linesCutOff()
	{
		// each line with the numbers of those beside it
		function getNames(lines:Array<TextLine>):String
		{
			function name(line:TextLine):String return line == null ? "-" : Std.string(lines.indexOf(line));
			return [for (line in lines) name(line.previousLine) + name(line.nextLine) + Std.string(line.validity).charAt(0)].join(" ");
		}
		function cutOff():Array<TextLine>
		{
			var block = new TextBlock(new TextElement("mm mm mm mm ", format)), lines = makeLines(block);
			Assert.equals("-1v 02v 13v 2-v", getNames(lines));
			block.createTextLine();
			Assert.equals("-1i 02i 13i 2-i", getNames(lines));
			return lines;
		}

		var expected = ["--v -2i 13i 2-i", "--i --v -3i 2-i", "-1i 0-i --v --i", "-1i 02i 1-i --v"];
		for (i in 0...4)
		{
			var lines = cutOff();
			new TextBlock(new TextElement("mm", format)).recreateTextLine(lines[i]);
			Assert.equals(expected[i], getNames(lines));
			// the same block has another line there, which begins where the text does
			lines = cutOff();
			var block = lines[i].textBlock;
			block.recreateTextLine(lines[i], null, 30);
			Assert.isTrue(block.firstLine == lines[i]);
			lines[i] = new TextBlock(new TextElement("mm", format)).recreateTextLine(lines[i]);
			Assert.equals(expected[i], getNames(lines));

			// it is no line of the block any more
			lines = cutOff();
			block = lines[i].textBlock;
			assertError(ArgumentError, 2004, function() block.releaseLines(lines[i], lines[i]));
			assertError(ArgumentError, 2004, function() block.createTextLine(lines[i], 30));
		}
	}

	public function test_recreateTextLine()
	{
		var block = makeBlock(), lines = makeLines(block);
		var first = lines[0];
		first.x = 20;
		first.rotation = 40;
		first.alpha = 0.5;
		first.name = "name";
		first.userData = 1;
		first.mouseChildren = false;
		first.mouseEnabled = false;
		first.visible = false;
		first.cacheAsBitmap = true;
		first.doubleClickEnabled = true;
		first.opaqueBackground = 0xFF0000;
		first.scrollRect = new openfl.geom.Rectangle(0, 0, 5, 5);
		first.blendMode = openfl.display.BlendMode.ADD;
		first.transform.colorTransform = new openfl.geom.ColorTransform(0.5);
		first.addChild(new openfl.display.Sprite());
		first.addEventListener("test", function(_) {});

		Assert.isTrue(block.recreateTextLine(first, null, 30) == first);
		Assert.equals(0.0, first.x);
		Assert.equals(0.0, first.rotation);
		Assert.equals(1.0, first.alpha);
		Assert.equals("name", first.name);
		Assert.isTrue(first.userData == null);
		Assert.isTrue(first.mouseChildren);
		Assert.isTrue(first.mouseEnabled);
		Assert.isTrue(first.visible);
		Assert.isFalse(first.cacheAsBitmap);
		Assert.isFalse(first.doubleClickEnabled);
		Assert.isNull(first.opaqueBackground);
		Assert.isNull(first.scrollRect);
		Assert.isTrue(first.blendMode == openfl.display.BlendMode.NORMAL);
		Assert.equals(1.0, first.transform.colorTransform.redMultiplier);
		Assert.equals(0, first.numChildren);
		Assert.isFalse(first.hasEventListener("test"));
		// the line after it is gone too
		assertLines("0+3v 6+3i 9+3i 12+3i", block);

		// all of the lines, one after another
		var line:TextLine = null;
		for (other in lines) line = block.recreateTextLine(other, line, 30);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);

		// one of another block goes from there to here
		var other = makeBlock(), others = makeLines(other);
		Assert.isTrue(block.recreateTextLine(others[0], null, 30) == others[0]);
		Assert.isTrue(others[0].textBlock == block);
		Assert.isTrue(other.firstLine == others[1]);

		// one for which there is no room, or nothing left, is released
		Assert.isNull(block.recreateTextLine(lines[4], null, 1));
		Assert.isNull(lines[4].textBlock);
		block = makeBlock();
		lines = makeLines(block);
		Assert.isNull(block.recreateTextLine(lines[1], lines[4], 30));
		Assert.isNull(lines[1].textBlock);
		assertLines("0+3v 6+3i 9+3i 12+3i", block);
		Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);
	}

	/** Lines that are kept for the next text, as programs do which save the work of making new ones. **/
	public function test_recreateLinesOfAnotherText()
	{
		var element = new TextElement("mm mm mm mm ", format), block = new TextBlock(element);
		var kept = makeLines(block);
		for (words in [
			{text: "mm mm ", lines: "0+3v 3+3v"},
			{text: "mm mm mm mm mm ", lines: "0+3v 3+3v 6+3v 9+3v 12+3v"},
			{text: "", lines: ""},
			{text: "m", lines: "0+1v"},
			{text: null, lines: ""},
			{text: "mm\nmm ", lines: "0+3v 3+3v"}
		])
		{
			element.text = words.text;
			var pool = kept.copy(), line:TextLine = null;
			kept = [];
			while (true)
			{
				var old = pool.shift();
				var made = old == null ? block.createTextLine(line, 30, 0, true) : block.recreateTextLine(old, line, 30, 0, true);
				if (made == null) break;
				if (old != null) Assert.isTrue(made == old);
				kept.push(made);
				line = made;
			}
			Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE);
			// without any text, those that were there stay until they are released
			if (line == null && block.firstLine != null) block.releaseLines(block.firstLine, block.lastLine);
			assertLines(words.lines, block);
			for (old in pool) Assert.isTrue(old.validity == "invalid");
		}
	}

	/** Which lines a new one takes the place of. **/
	public function test_linesAfterANewOne()
	{
		function check(expected:String, old:Int, previous:Int, ?text:String, ?pos:haxe.PosInfos)
		{
			var element = new TextElement("mm mm mm mm mm ", format), block = new TextBlock(element);
			var lines = makeLines(block);
			Assert.equals(5, lines.length, pos);
			if (text != null) element.text = text;
			var before = previous == -1 ? null : lines[previous];
			var made = old == -1 ? block.createTextLine(before, 30) : block.recreateTextLine(lines[old], before, 30);
			Assert.isTrue(made != null, pos);
			if (old == -1) lines.push(made);
			var found = [], line = block.firstLine;
			while (line != null)
			{
				found.push(lines.indexOf(line));
				line = line.nextLine;
			}
			Assert.equals(expected, found.join(" "), pos);
			Assert.isTrue(block.lastLine == lines[found[found.length - 1]], pos);
			// the others still tell their block, but are no longer right
			for (i in 0...lines.length)
			{
				Assert.isTrue(lines[i].textBlock == block, pos);
				if (found.indexOf(i) == -1) Assert.isTrue(lines[i].validity == "invalid", pos);
			}
		}

		check("5 1 2 3 4", -1, -1);
		check("0 1 5 3 4", -1, 1);
		// a line taken from the block: the one after it goes in its stead
		check("0 2 3 4", 0, -1);
		check("0 1 3 4", 1, 0);
		check("0 1 2 4", 2, 1);
		check("0 1 2 3 4", 4, 3);
		// or the one whose place it takes
		check("2 1 3 4", 2, -1);
		check("0 3 2 4", 3, 0);
		// or both, if it was before that
		check("1 0 4", 0, 1);
		check("0 2 1", 1, 2);
		// nothing follows the end of the text
		check("5", -1, -1, "mm ");
		check("3", 3, -1, "mm ");
		check("5 1 2 3 4", -1, -1, "mm mm ");
	}

	/** The edges of an atom belong to it, and one between two to the first. A point on the stage counts in whole twips, cut toward zero. **/
	public function test_getAtomIndexAtPoint_edges()
	{
		// a line of whole numbers with any font: atoms from 0 to 30 and from 30 to 50, the second 20 high, and a letter
		var line = new TextBlock(new GroupElement(list([makeGraphic(30, 20), makeGraphic(20, 20), new TextElement("a", format)]))).createTextLine(null, 100);
		for (place in [100, -100])
		{
			line.x = line.y = place;
			line.rotation = 0;
			Assert.equals(0, line.getAtomIndexAtPoint(place, place - 5));
			Assert.equals(-1, line.getAtomIndexAtPoint(place - 0.06, place - 5));
			Assert.equals(0, line.getAtomIndexAtPoint(place + 30, place - 5));
			Assert.equals(1, line.getAtomIndexAtPoint(place + 30.06, place - 5));
			Assert.equals(place > 0 ? 0 : 1, line.getAtomIndexAtPoint(place + 30.02, place - 5));
			Assert.equals(1, line.getAtomIndexAtPoint(place + 50, place - 5));
			Assert.equals(2, line.getAtomIndexAtPoint(place + 50.06, place - 5));
			Assert.equals(1, line.getAtomIndexAtPoint(place + 40, place - 20));
			Assert.equals(-1, line.getAtomIndexAtPoint(place + 40, place - 20.06));
			Assert.equals(place > 0 ? -1 : 1, line.getAtomIndexAtPoint(place + 40, place - 20.02));

			line.rotation = 90;
			Assert.equals(0, line.getAtomIndexAtPoint(place + 5, place + 30));
			Assert.equals(1, line.getAtomIndexAtPoint(place + 5, place + 30.06));
			Assert.equals(1, line.getAtomIndexAtPoint(place + 20, place + 40));
			Assert.equals(-1, line.getAtomIndexAtPoint(place + 20.06, place + 40));
		}
	}

	public function test_getAtomIndexAtPoint_turned()
	{
		var block = new TextBlock(new TextElement("MM", format));
		// for each turn, points in the first and the second letter, and on the other side of the origin
		for (turn in [
			{rotation: TextRotation.ROTATE_0, first: [5, -5], second: [17, -5], other: [5, 11]},
			{rotation: TextRotation.ROTATE_90, first: [5, 5], second: [5, 17], other: [-11, 5]},
			{rotation: TextRotation.ROTATE_180, first: [-5, 5], second: [-17, 5], other: [-5, -11]},
			{rotation: TextRotation.ROTATE_270, first: [-5, -5], second: [-5, -17], other: [11, -5]}
		])
		{
			block.lineRotation = turn.rotation;
			var line = block.createTextLine();
			Assert.equals(0, line.getAtomIndexAtPoint(turn.first[0], turn.first[1]), Std.string(turn.rotation));
			Assert.equals(1, line.getAtomIndexAtPoint(turn.second[0], turn.second[1]), Std.string(turn.rotation));
			Assert.equals(-1, line.getAtomIndexAtPoint(turn.other[0], turn.other[1]), Std.string(turn.rotation));
		}
	}

	private function makeGraphic(width:Float, height:Float, ?format:ElementFormat):GraphicElement
	{
		return new GraphicElement(new openfl.display.Shape(), width, height, format == null ? this.format : format);
	}

	/** A graphic's box has its height only where no other graphic follows on the line. **/
	public function test_getAtomBounds_graphics()
	{
		function check(expected:String, sizes:Array<Array<Float>>, width:Float, level:Int, ?tracked:ElementFormat, ?pos:haxe.PosInfos)
		{
			var block = new TextBlock(new GroupElement(list([for (size in sizes) makeGraphic(size[0], size[1], tracked)])));
			block.bidiLevel = level;
			var found = [];
			for (line in makeLines(block, width))
			{
				found.push([
					for (i in 0...line.atomCount)
					{
						var bounds = line.getAtomBounds(i);
						Math.round(bounds.x) + ":" + Math.round(bounds.y) + "+" + Math.round(bounds.height);
					}
				].join(" "));
			}
			Assert.equals(expected, found.join(", "), pos);
		}

		check("0:-20+20", [[30, 20]], 100, 0);
		check("0:0+0 30:0+0 50:-15+15", [[30, 20], [20, 10], [10, 15]], 100, 0);
		check("0:0+0 30:-10+10, 0:-15+15", [[30, 20], [20, 10], [10, 15]], 50, 0);
		check("0:0+0 10:0+0 30:-20+20", [[30, 20], [20, 10], [10, 15]], 100, 1);
		// at one place, both have that of the last
		check("0:-20+20 0:-20+20", [[0, 10], [30, 20]], 100, 0);

		var tracked = format.clone();
		tracked.trackingLeft = 5;
		check("0:-20+20", [[30, 20]], 100, 0, tracked);
		check("0:0+0 30:0+0", [[30, 20], [20, 10]], 100, 0, tracked);

		// with letters, no less than theirs
		var line = new TextBlock(new GroupElement(list([
			makeGraphic(30, 50),
			makeGraphic(20, 50),
			new TextElement("a", format),
			makeGraphic(20, 50)
		]))).createTextLine(null, 200);
		var tops = [for (i in 0...4) line.getAtomBounds(i).y];
		Assert.floatEquals(-line.ascent, tops[0]);
		Assert.equals(-50.0, tops[1]);
		Assert.floatEquals(-line.ascent, tops[2]);
		Assert.equals(-50.0, tops[3]);
		for (i in 0...4) Assert.floatEquals(line.descent, line.getAtomBounds(i).bottom);
	}

	public function test_getTextLineAtCharIndex()
	{
		Assert.isNull(new TextBlock().getTextLineAtCharIndex(-5));
		var block = makeBlock();
		Assert.isNull(block.getTextLineAtCharIndex(0));
		assertError(RangeError, 2006, function() block.getTextLineAtCharIndex(-5));
		var lines = makeLines(block);
		Assert.isTrue(block.getTextLineAtCharIndex(0) == lines[0]);
		Assert.isTrue(block.getTextLineAtCharIndex(2) == lines[0]);
		Assert.isTrue(block.getTextLineAtCharIndex(3) == lines[1]);
		Assert.isTrue(block.getTextLineAtCharIndex(14) == lines[4]);
		assertError(RangeError, 2006, function() block.getTextLineAtCharIndex(-1));
		assertError(RangeError, 2006, function() block.getTextLineAtCharIndex(15));
	}

	public function test_boundaries()
	{
		var text = "ab cd\u00ADef, e\u0301x ";
		var block = new TextBlock(new TextElement(text, format));
		Assert.equals("1 2 3 4 5 6 7 8 9 10 12 12 13 14", [for (i in 0...14) block.findNextAtomBoundary(i)].join(" "));
		Assert.equals("0 1 2 3 4 5 6 7 8 9 10 10 12", [for (i in 1...14) block.findPreviousAtomBoundary(i)].join(" "));
		Assert.equals("2 2 3 8 8 8 8 8 9 10 13 13 13 14", [for (i in 0...14) block.findNextWordBoundary(i)].join(" "));
		Assert.equals("0 0 2 3 3 3 3 3 8 9 10 10 10", [for (i in 1...14) block.findPreviousWordBoundary(i)].join(" "));

		for (index in [-1, 14])
		{
			assertError(RangeError, 2006, function() block.findNextAtomBoundary(index));
			assertError(RangeError, 2006, function() block.findPreviousAtomBoundary(index));
			assertError(RangeError, 2006, function() block.findNextWordBoundary(index));
			assertError(RangeError, 2006, function() block.findPreviousWordBoundary(index));
		}
		assertError(RangeError, 2006, function() new TextBlock().findNextAtomBoundary(0));
		assertError(ArgumentError, 2006, function() block.findPreviousAtomBoundary(0));
		assertError(ArgumentError, 2006, function() block.findPreviousWordBoundary(0));
	}

	public function test_propertiesThatALineLacks()
	{
		var line = makeBlock().createTextLine();
		for (call in [
			function() line.contextMenu = null,
			function() line.tabChildren = true,
			function() line.tabChildren = false,
			function() line.tabEnabled = true,
			function() line.tabEnabled = false,
			function() line.tabIndex = 1,
			function() line.tabIndex = -1
		])
		{
			assertError(IllegalOperationError, 2181, call);
		}
		Assert.isNull(line.contextMenu);
		Assert.isFalse(line.tabChildren);
		Assert.isFalse(line.tabEnabled);
		Assert.equals(-1, line.tabIndex);
	}

	public function test_releaseLineCreationData()
	{
		var block = makeBlock();
		block.releaseLineCreationData();
		assertLines("", block);
		makeLines(block);
		block.releaseLineCreationData();
		#if !flash
		Assert.isNull(@:privateAccess block.__paragraph);
		#end
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
		block.createTextLine(block.lastLine.previousLine, 30);
		assertLines("0+3v 3+3v 6+3v 9+3v 12+3v", block);
	}
}

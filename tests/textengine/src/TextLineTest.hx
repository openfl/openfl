package;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.geom.Rectangle;
import openfl.text.engine.BreakOpportunity;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.FontLookup;
import openfl.text.engine.FontPosture;
import openfl.text.engine.FontWeight;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.Kerning;
import openfl.text.engine.LigatureLevel;
import openfl.text.engine.LineJustification;
import openfl.text.engine.SpaceJustifier;
import openfl.text.engine.TabAlignment;
import openfl.text.engine.TabStop;
import openfl.text.engine.TextBaseline;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.text.engine.TextRotation;
import openfl.text.engine.TypographicCase;
import openfl.Vector;
import utest.Assert;

/**
	Where the atoms of a line are, with the font in OpenFL's assets folder. The values are what
	AIR 32 gives for the same file.
**/
class TextLineTest extends EngineTest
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

	private function format(size:Float = 20):ElementFormat
	{
		return new ElementFormat(new FontDescription("Noto Serif", FontWeight.NORMAL, FontPosture.NORMAL, FontLookup.EMBEDDED_CFF), size);
	}

	private function text(value:String, size:Float = 20):TextElement
	{
		return new TextElement(value, format(size));
	}

	private function make(content:ContentElement, width:Float = 1000000):TextLine
	{
		return new TextBlock(content).createTextLine(null, width);
	}

	private function group(elements:Array<ContentElement>):GroupElement
	{
		return new GroupElement(list(elements));
	}

	private function assertNumbers(expected:Array<Float>, found:Array<Float>, ?pos:haxe.PosInfos):Void
	{
		// a canvas measures text a bit coarser
		var tolerance = #if (js && html5) 0.06 #else 0.006 #end;
		var isSame = expected.length == found.length;
		if (isSame) for (i in 0...expected.length) if (!(Math.abs(expected[i] - found[i]) <= tolerance)) isSame = false;
		Assert.isTrue(isSame, "expected " + expected.join(", ") + " but it is " + [for (value in found) Math.round(value * 1000) / 1000].join(", "), pos);
	}

	private function all<T>(line:TextLine, get:Int->T):Array<T>
	{
		return [for (i in 0...line.atomCount) get(i)];
	}

	private function getXs(line:TextLine):Array<Float>
	{
		return all(line, function(i) return line.getAtomBounds(i).x);
	}

	private function getWidths(line:TextLine):Array<Float>
	{
		return all(line, function(i) return line.getAtomBounds(i).width);
	}

	private function getNumbers(rect:Rectangle):Array<Float>
	{
		return [rect.x, rect.y, rect.width, rect.height];
	}

	private function getMetrics(line:TextLine):Array<Float>
	{
		return [line.textWidth, line.textHeight, line.ascent, line.descent, line.totalAscent, line.totalDescent, line.totalHeight, line.unjustifiedTextWidth];
	}

	#if !(js && html5)
	/** Widths are whole 2048ths of a pixel. **/
	public function test_unitsOfWidths()
	{
		Assert.equals(11.259765625, make(text("a")).textWidth);
		Assert.equals(12.27978515625, make(text("b")).textWidth);
	}
	#end

	public function test_atoms()
	{
		var line = make(text("AVATo fi "));
		Assert.equals(9, line.atomCount);
		Assert.equals(9, line.rawTextLength);
		// "fi" is one glyph, whose width its letters share. AIR 32 has 6.64 and 6.62, as the font wants it
		assertNumbers([0, 13.3, 25.2, 37.9, 49.06, 60.1, 65.3, 71.935, 78.56], getXs(line));
		assertNumbers([13.3, 11.9, 12.7, 11.16, 11.04, 5.2, #if flash 6.64, 6.62 #else 6.63, 6.63 #end, 5.2], getWidths(line));
		assertNumbers([7.05, 19.25, 31.45, 43.43, 54.33, 62.7, 68.62, 75.25, 81.16], all(line, line.getAtomCenter));
		assertNumbers([78.56, 27.2, 21.36, 5.84, 21.36, 5.84, 27.2, 78.56], getMetrics(line));
		assertNumbers([25.2, -21.36, 12.7, 27.2], getNumbers(line.getAtomBounds(2)));
		Assert.isFalse(line.hasTabs);
		Assert.isFalse(line.hasGraphicElement);
	}

	public function test_ligatures()
	{
		var none = format(), common = format();
		none.ligatureLevel = LigatureLevel.NONE;
		common.ligatureLevel = LigatureLevel.COMMON;
		assertNumbers([0, 11.54, 18.92, 26.3, 32.7, 42.54, 53.24, 58.44, 71.74], getXs(make(new TextElement("office AV", none))));
		assertNumbers([0, 11.54, 18.22, 24.9, 31.58, 41.42, 52.12, 57.32, 70.62], getXs(make(new TextElement("office AV", common))));
	}

	public function test_kerning()
	{
		var off = format();
		off.kerning = Kerning.OFF;
		assertNumbers([14.1, 13.5, 14.1, 12.26, 11.54], getWidths(make(new TextElement("AVATo", off))));
	}

	public function test_atomIndexes()
	{
		var line = make(group([text("e\u0301x\t"), new GraphicElement(null, 10, 10, format()), text("a\u200Bb")]));
		Assert.equals("0 2 3 4 5 6 7", all(line, line.getAtomTextBlockBeginIndex).join(" "));
		Assert.equals("2 3 4 5 6 7 8", all(line, line.getAtomTextBlockEndIndex).join(" "));
		Assert.equals("-1 0 0 1 2 3 4 5 6 -1", [for (i in -1...9) line.getAtomIndexAtCharIndex(i)].join(" "));
		Assert.isTrue(line.hasTabs);
		Assert.isTrue(line.hasGraphicElement);
		Assert.equals(0.0, line.getAtomBounds(5).width);
	}

	public function test_errors()
	{
		var line = make(text("ab"));
		for (index in [-1, 2])
		{
			assertError(RangeError, 2006, function() line.getAtomBidiLevel(index));
			assertError(RangeError, 2006, function() line.getAtomBounds(index));
			assertError(RangeError, 2006, function() line.getAtomCenter(index));
			assertError(RangeError, 2006, function() line.getAtomGraphic(index));
			assertError(RangeError, 2006, function() line.getAtomTextBlockBeginIndex(index));
			assertError(RangeError, 2006, function() line.getAtomTextBlockEndIndex(index));
			assertError(RangeError, 2006, function() line.getAtomTextRotation(index));
			assertError(RangeError, 2006, function() line.getAtomWordBoundaryOnLeft(index));
		}
		assertError(TypeError, 2007, function() line.getBaselinePosition(null), "baseline");
		assertError(ArgumentError, 2008, function() line.getBaselinePosition(cast TextBaseline.USE_DOMINANT_BASELINE), "dominantBaseline");
	}

	public function test_bidi()
	{
		var block = new TextBlock(text("ab \u05D0\u05D1 1 "));
		var line = block.createTextLine();
		Assert.equals("0 1 2 6 5 4 3 7", all(line, line.getAtomTextBlockBeginIndex).join(" "));
		Assert.equals("0 0 0 2 1 1 1 0", all(line, line.getAtomBidiLevel).join(" "));
		block.bidiLevel = 1;
		line = block.createTextLine();
		Assert.equals("7 6 5 4 3 2 0 1", all(line, line.getAtomTextBlockBeginIndex).join(" "));
		Assert.equals("1 2 1 1 1 1 2 2", all(line, line.getAtomBidiLevel).join(" "));
		Assert.equals("true true true true false true true false", all(line, line.getAtomWordBoundaryOnLeft).join(" "));
	}

	public function test_typographicCase()
	{
		// Latin, Vietnamese, Greek and Cyrillic, with their accents
		var capitals = "AZ\u00C0\u00D6\u00D8\u00DE\u0100\u0132\u0147\u0178\u017D\u01A0\u01AF\u01CD\u021E\u1E00\u1EA0\u1EF8"
			+ "\u0386\u0388\u038C\u038E\u0391\u03A9\u0400\u040F\u0410\u042F\u0462\u0490\u04C0\u04D0";
		var small = "az\u00E0\u00F6\u00F8\u00FE\u0101\u0133\u0148\u00FF\u017E\u01A1\u01B0\u01CE\u021F\u1E01\u1EA1\u1EF9"
			+ "\u03AC\u03AD\u03CC\u03CD\u03B1\u03C9\u0450\u045F\u0430\u044F\u0463\u0491\u04CF\u04D1";
		assertNumbers(getCaseWidths(capitals, TypographicCase.DEFAULT), getCaseWidths(small, TypographicCase.UPPERCASE));
		assertNumbers(getCaseWidths(capitals, TypographicCase.DEFAULT), getCaseWidths(capitals, TypographicCase.UPPERCASE));
		assertNumbers(getCaseWidths(small, TypographicCase.DEFAULT), getCaseWidths(capitals, TypographicCase.LOWERCASE));
		assertNumbers(getCaseWidths(small, TypographicCase.DEFAULT), getCaseWidths(small, TypographicCase.LOWERCASE));
	}

	private function getCaseWidths(value:String, typographicCase:TypographicCase):Array<Float>
	{
		var format = format();
		format.kerning = Kerning.OFF;
		format.typographicCase = typographicCase;
		var line = make(new TextElement(value, format));
		return [for (i in 0...line.atomCount) line.getAtomBounds(i).width];
	}

	public function test_getBaselinePosition()
	{
		var block = new TextBlock(text("x"));
		var baselines = [
			TextBaseline.ROMAN, TextBaseline.ASCENT, TextBaseline.DESCENT, TextBaseline.IDEOGRAPHIC_TOP, TextBaseline.IDEOGRAPHIC_CENTER,
			TextBaseline.IDEOGRAPHIC_BOTTOM
		];
		var line = block.createTextLine();
		assertNumbers([0, -21.36, 5.84, -21.36, -7.76, 5.84], [for (baseline in baselines) line.getBaselinePosition(cast baseline)]);
		block.baselineZero = TextBaseline.IDEOGRAPHIC_CENTER;
		line = block.createTextLine();
		assertNumbers([7.76, -13.6, 13.6, -13.6, 0, 13.6], [for (baseline in baselines) line.getBaselinePosition(cast baseline)]);
		assertNumbers([11.56, 27.2, 13.6, 13.6, 13.6, 13.6, 27.2, 11.56], getMetrics(line));
		// a font of its own
		block.baselineFontDescription = format().fontDescription;
		block.baselineFontSize = 40;
		line = block.createTextLine();
		assertNumbers([11.56, 54.4, 27.2, 27.2, 27.2, 27.2, 54.4, 11.56], getMetrics(line));
	}

	public function test_sizes()
	{
		// the first of the largest gives the height
		assertNumbers([33.89, 40.8, 32.04, 8.76, 32.04, 8.76, 40.8, 33.89], getMetrics(make(group([text("a", 10), text("b", 30), text("c", 20)]))));
		var shifted = format();
		shifted.baselineShift = 10;
		var line = make(group([text("a"), new TextElement("b", shifted)]));
		assertNumbers(getNumbers(make(text("a")).getBounds(null)).slice(1, 2), getNumbers(line.getBounds(null)).slice(1, 2));
	}

	public function test_rotation()
	{
		var block = new TextBlock(text("ab c "));
		for (rotation in [TextRotation.ROTATE_90, TextRotation.ROTATE_180, TextRotation.ROTATE_270])
		{
			block.lineRotation = rotation;
			var line = block.createTextLine();
			var numbers = getNumbers(line.getAtomBounds(1)).concat(getNumbers(line.getBounds(line)));
			numbers.push(line.getAtomCenter(1));
			Assert.equals(Std.string(rotation), Std.string(line.getAtomTextRotation(0)));
			if (rotation == TextRotation.ROTATE_90) assertNumbers([-5.84, 11.26, 27.2, 12.28, -5.85, 0, 27.25, 38.6, 17.399], numbers);
			if (rotation == TextRotation.ROTATE_180) assertNumbers([-23.54, -5.84, 12.28, 27.2, -38.6, -5.85, 38.6, 27.25, -17.399], numbers);
			if (rotation == TextRotation.ROTATE_270) assertNumbers([-21.36, -23.54, 27.2, 12.28, -21.4, -38.6, 27.25, 38.6, -17.399], numbers);
		}

		// the turns of the line and of its text come together
		var turns = [TextRotation.ROTATE_0, TextRotation.ROTATE_90, TextRotation.ROTATE_180, TextRotation.ROTATE_270];
		for (i in 0...4)
		{
			for (j in 0...4)
			{
				var element = text("ab");
				element.textRotation = turns[j];
				block = new TextBlock(element);
				block.lineRotation = turns[i];
				Assert.equals(Std.string(turns[(i + j) % 4]), Std.string(block.createTextLine().getAtomTextRotation(0)));
			}
		}
	}

	public function test_graphics()
	{
		var shape = new Shape();
		shape.x = 5;
		var element = new GraphicElement(shape, 10, 30, format());
		var block = new TextBlock(group([text("ab"), element, new GraphicElement(null, 7, 3, format()), text("c")]));
		var line = block.createTextLine();
		Assert.equals(2, line.numChildren);
		Assert.isOfType(line.getChildAt(0), Sprite);
		Assert.isTrue(shape.parent == line.getChildAt(0));
		Assert.equals(5.0, shape.x);
		#if !flash
		// AIR 32 gives it for the letters around it too, and for this atom that of the next one
		Assert.isTrue(line.getAtomGraphic(2) == shape);
		#end
		Assert.isNull(line.getAtomGraphic(3));
		Assert.isNull(line.getAtomGraphic(0));
		assertNumbers([0, 11.26, 23.54, 33.54, 40.54], getXs(line));
		// both of the letters and of the graphic
		assertNumbers([23.54, -30, 10, 35.84], getNumbers(make(group([text("ab"), new GraphicElement(null, 10, 30, format()), text("c")])).getAtomBounds(2)));
		assertNumbers([50.379, 27.2, 21.36, 5.84, 30, 5.84, 35.84, 50.379], getMetrics(line));
		for (rotation in [TextRotation.ROTATE_0, TextRotation.ROTATE_90, TextRotation.ROTATE_180, TextRotation.ROTATE_270])
		{
			block.lineRotation = rotation;
			line = block.createTextLine();
			var child = line.getChildAt(0);
			var numbers = [child.x, child.y, child.rotation];
			if (rotation == TextRotation.ROTATE_0) assertNumbers([23.5, -30, 0], numbers);
			if (rotation == TextRotation.ROTATE_90) assertNumbers([30, 23.5, 90], numbers);
			if (rotation == TextRotation.ROTATE_180) assertNumbers([-23.5, 30, 180], numbers);
			if (rotation == TextRotation.ROTATE_270) assertNumbers([-30, -23.5, -90], numbers);
		}
	}

	/** An element of which the line only has spaces at its end gets no mirror region, but one with characters that never show does. **/
	public function test_mirrorRegionsAtTheEnd()
	{
		var expected = [
			"ab|\u200E" => "0 1",
			"ab|\u00AD" => "0 1",
			"ab|\u200B" => "0 1",
			"ab| " => "0",
			"ab|\u200E|cd" => "0 1 2",
			"ab |\u200E" => "0 1",
			"\u200E|ab" => "0 1",
			"\u200E" => "0",
			"\u200B" => "0",
			"ab|\u200E| " => "0 1",
			"ab| |\u200E" => "0 1 2",
			"ab|\u3000" => "0",
			"ab|\u2003" => "0",
			"ab|\u00A0" => "0",
			"ab|\t" => "0 1",
			"ab|\n" => "0",
			"ab|\u2028" => "0",
			"ab| \u200B" => "0",
			"ab|\u200B " => "0 1",
			"ab| |\u200B" => "0",
			"ab|\u200B| " => "0 1",
			"ab| | " => "0",
			" " => "",
			" |\u200B" => "",
			"ab| \n" => "0"
		];
		for (parts in expected.keys())
		{
			var elements:Array<ContentElement> = [];
			for (part in parts.split("|"))
			{
				var element = text(part);
				element.eventMirror = new EventDispatcher();
				elements.push(element);
			}
			var line = new TextBlock(group(elements)).createTextLine();
			var regions = line.mirrorRegions, found = [];
			if (regions != null) for (region in regions) found.push(elements.indexOf(region.element));
			Assert.equals(expected[parts], found.join(" "), [for (i in 0...parts.length) StringTools.hex(parts.charCodeAt(i))].join(" ") + " has " + found.join(" "));
		}
	}

	/** The graphics of a line are its children from left to right, whatever their order in the text. **/
	public function test_orderOfGraphics()
	{
		// g is a graphic, R and L are letters, and what stands between < and > goes from right to left
		var texts = ["gLgRgLg", "RgRgR", "LgRgRgL", "<LgLgL>", "L<LgLgL>Lg", "gg"], found = [];
		for (level in 0...2)
		{
			for (text in texts)
			{
				var elements:Array<ContentElement> = [], shapes = [];
				for (letter in text.split(""))
				{
					if (letter == "g")
					{
						shapes.push(new Shape());
						elements.push(new GraphicElement(shapes[shapes.length - 1], 10, 10, format()));
					}
					else elements.push(new TextElement(switch (letter)
					{
						case "R": "\u05D0";
						case "<": "\u202E";
						case ">": "\u202C";
						default: "a";
					}, format()));
				}
				var block = new TextBlock(group(elements));
				block.bidiLevel = level;
				var line = block.createTextLine();
				var order = [for (i in 0...line.numChildren) shapes.indexOf(cast cast(line.getChildAt(i), Sprite).getChildAt(0))];
				found.push(order.join(""));
				for (i in 1...line.numChildren) Assert.isTrue(line.getChildAt(i).x > line.getChildAt(i - 1).x, text);
			}
		}
		Assert.equals("0123 10 012 10 102 01, 3210 10 210 10 210 10", found.slice(0, 6).join(" ") + ", " + found.slice(6).join(" "));
	}

	public function test_graphicsAndBaselines()
	{
		var block = new TextBlock(group([text("a"), new GraphicElement(new Shape(), 10, 40, format())])), found = [];
		for (baseline in [TextBaseline.ROMAN, TextBaseline.ASCENT, TextBaseline.DESCENT, TextBaseline.IDEOGRAPHIC_CENTER])
		{
			block.baselineZero = cast baseline;
			var line = block.createTextLine();
			found = found.concat([line.getChildAt(0).y, line.getAtomBounds(0).y, line.getAtomBounds(1).y, line.getAtomBounds(1).height]);
		}
		assertNumbers([-40, -21.36, -40, 45.84, -18.6, 0, -18.64, 45.84, -45.8, -27.2, -45.84, 45.84, -32.2, -13.6, -32.24, 45.84], found);
	}

	/**
		The box of an atom has the height of a graphic that begins in it, but only if that begins where the atom does and has
		no space of its own there. Each case is written as in `LineCase`, and has x, width, y and height of all the atoms.
	**/
	public function test_boxesBesideGraphics()
	{
		var cases = [
			"g0x40|20:ab" => "0 0 -40 45.84, 0 11.26 -40 45.84, 11.26 12.28 -21.36 27.2",
			"20:a|g10x40 l4" => "0 11.26 -21.36 27.2, 11.26 14.004 -21.36 27.2",
			"20:a|g10x40 r4" => "0 11.26 -21.36 27.2, 11.26 10 -40 45.84",
			"g10x40|g10x50|g10x60 l-15" => "0 10 0 0, 10 10 0 0, 20 -4.99 0 0",
			"g10x40|g10x50|g10x60 l-15|20:b" => "0 10 -21.36 27.2, 10 10 -21.36 27.2, 20 -4.99 -21.36 27.2, 15.01 12.28 -21.36 27.2",
			"20:a|g0x40|20:b" => "0 11.26 -21.36 27.2, 11.26 0 -40 45.84, 11.26 12.28 -40 45.84",
			"g0x40|20:b" => "0 0 -40 45.84, 0 12.28 -40 45.84",
			"g0x40|g0x50" => "0 0 -50 50, 0 0 -50 50",
			"g0x50|g0x40" => "0 0 -40 40, 0 0 -40 40",
			"20:a|g0x50|g0x40|20:b" => "0 11.26 -21.36 27.2, 11.26 0 -40 45.84, 11.26 0 -40 45.84, 11.26 12.28 -40 45.84",
			"g0x40 l3|20:b" => "0 0 -40 45.84, 0 12.28 -40 45.84",
			"g0x40 l3" => "0 0 -40 40",
			"g10x40 l3" => "0 10 -40 40",
			"20 l3:a|g10x40" => "0 11.26 -21.36 27.2, 11.26 10 -40 45.84",
			"20 l3:a|g0x40|20:b" => "0 11.26 -21.36 27.2, 11.26 0 -40 45.84, 11.26 12.28 -40 45.84",
			"g0x40|20 l3:b" => "0 0 -40 45.84, 0 15.278 -40 45.84",
			"20:a|g0x40" => "0 11.26 -21.36 27.2, 11.26 0 -40 45.84",
			"20:a|g10x40|g0x50" => "0 11.26 -21.36 27.2, 11.26 10 -21.36 27.2, 21.26 0 -50 55.84",
			"20:a|g0x50|g10x40" => "0 11.26 -21.36 27.2, 11.26 0 -40 45.84, 11.26 10 -40 45.84",
			"20:ab|g0x40|20:cd" => "0 11.26 -21.36 27.2, 11.26 12.28 -21.36 27.2, 23.54 0 -40 45.84, 23.54 9.84 -40 45.84, 33.379 12.28 -21.36 27.2",
			"20 l-11.26:a|g10x40|20:b" => "0 11.26 -21.36 27.2, 11.26 10 -40 45.84, 21.26 12.28 -21.36 27.2",
			"20:a|g10x40 l-10|20:b" => "0 11.26 -21.36 27.2, 11.26 0.01 -21.36 27.2, 11.27 12.28 -21.36 27.2",
			"20:a|g10x40 l-15|20:b" => "0 11.26 -21.36 27.2, 11.26 -4.99 -21.36 27.2, 6.27 12.28 -21.36 27.2",
			"g10x40 l-10|20:b" => "0 10 -40 45.84, 10 12.28 -21.36 27.2",
			"20:a|g-5x40|20:b" => "0 11.26 -21.36 27.2, 11.26 -5 -40 45.84, 6.26 12.28 -21.36 27.2",
			"g10x40 l-5|g10x50 l-10|20:c" => "0 10 -21.36 27.2, 10 0.01 -21.36 27.2, 10.01 9.84 -21.36 27.2"
		];
		for (spec in cases.keys())
		{
			var line = new LineCase("|" + spec, "Noto Serif").block.createTextLine(), expected = cases[spec].split(", ");
			Assert.equals(expected.length, line.atomCount, spec);
			for (i in 0...line.atomCount)
			{
				var bounds = line.getAtomBounds(i);
				assertNumbers([for (value in expected[i].split(" ")) Std.parseFloat(value)], [bounds.x, bounds.width, bounds.y, bounds.height]);
			}
		}
	}

	private function isHit(line:TextLine, x:Float, y:Float):Bool
	{
		// hitTestPoint() needs a Stage, which these tests are without
		return #if flash line.hitTestPoint(x, y, true) #else @:privateAccess line.__hitTest(x, y, true, null, false, line) #end;
	}

	@:access(openfl.text.engine.TextLine)
	public function test_displayObject()
	{
		var line = make(text("Hxg AV  "));
		assertNumbers([0, -21.4, 69.4, 27.25], getNumbers(line.getBounds(line)));
		assertNumbers([0, 0, 69.4, 27.25], [line.x, line.y, line.width, line.height]);
		Assert.isTrue(line.mouseEnabled);
		Assert.isTrue(line.mouseChildren);
		Assert.isFalse(line.doubleClickEnabled);
		Assert.isFalse(line.tabEnabled);
		Assert.isFalse(line.tabChildren);
		Assert.equals(-1, line.tabIndex);
		Assert.isNull(line.contextMenu);
		Assert.isNull(line.parent);
		Assert.equals(0, line.numChildren);
		assertError(openfl.errors.IllegalOperationError, 2181, function() line.tabEnabled = true);
		assertError(openfl.errors.IllegalOperationError, 2181, function() line.tabChildren = true);
		assertError(openfl.errors.IllegalOperationError, 2181, function() line.tabIndex = 1);
		assertError(openfl.errors.IllegalOperationError, 2181, function() line.contextMenu = null);

		var parent = new Sprite();
		parent.addChild(line);
		openfl.Lib.current.addChild(parent);
		line.x = 100;
		line.y = 50;
		line.scaleX = 2;
		Assert.isTrue(isHit(line, 101, 49));
		Assert.isFalse(isHit(line, 99, 49));
		Assert.isFalse(isHit(line, 101, 100));
		#if !flash
		// one without a width or a height is under no point. AIR 32 tells the same, if the line is on a Stage
		var count = function():Int
		{
			var found = [], point = line.localToGlobal(new openfl.geom.Point(5, -5));
			line.__hitTest(point.x, point.y, true, found, false, line);
			return found.length;
		}
		Assert.equals(1, count());
		line.scaleX = 0;
		Assert.equals(0, count());
		line.scaleX = 1;
		line.scaleY = 0;
		Assert.equals(0, count());
		#end
		openfl.Lib.current.removeChild(parent);
	}

	#if !flash
	/** What `getObjectsUnderPoint()` and the mouse find, which need a Stage in AIR. **/
	@:access(openfl.text.engine.TextLine)
	public function test_hitTest()
	{
		var line = make(text("ab"));
		openfl.Lib.current.addChild(line);

		function find(x:Float, y:Float, interactiveOnly:Bool):String
		{
			var stack = [];
			var isHit = line.__hitTest(x, y, true, stack, interactiveOnly, line);
			return isHit + " " + [for (object in stack) object == line ? "line" : "child"].join(" ");
		}

		Assert.equals("true line", find(5, -5, true));
		Assert.equals("true line", find(5, -5, false));
		Assert.equals("false ", find(5, 50, true));

		line.mouseEnabled = false;
		Assert.equals("true ", find(5, -5, true));
		Assert.equals("true line", find(5, -5, false));
		line.mouseChildren = false;
		Assert.equals("false ", find(5, -5, true));
		Assert.equals("true line", find(5, -5, false));
		line.mouseEnabled = true;
		Assert.equals("true line", find(5, -5, true));
		line.mouseChildren = true;

		line.visible = false;
		Assert.equals("false ", find(5, -5, false));
		line.visible = true;

		// only what shows of it
		line.scrollRect = new Rectangle(8, -20, 100, 40);
		Assert.isFalse(line.__hitTest(-2, 15, true, null, false, line));
		Assert.isTrue(line.__hitTest(2, 15, true, null, false, line));
		line.scrollRect = null;
		var mask = new Shape();
		mask.graphics.beginFill(0);
		mask.graphics.drawRect(8, -20, 100, 40);
		openfl.Lib.current.addChild(mask);
		line.mask = mask;
		Assert.equals("false ", find(5, -5, false));
		Assert.equals("true line", find(12, -5, false));
		line.mask = null;

		// a line that is a mask is not found, but shows what is behind its box
		var other = new Shape();
		other.mask = line;
		Assert.equals("false ", find(5, -5, false));
		Assert.isTrue(line.__hitTestMask(5, -5));
		Assert.isFalse(line.__hitTestMask(5, 50));
		other.mask = null;

		// a child is on top of it
		var child = new Sprite();
		child.graphics.beginFill(0);
		child.graphics.drawRect(0, -10, 10, 40);
		line.addChild(child);
		Assert.equals("false child", find(5, 25, false));
		Assert.isTrue(line.__hitTest(5, 25, true, null, false, line));
		Assert.isTrue(line.__hitTest(5, 25, true, null, true, line));
		Assert.isTrue(line.__hitTest(5, 25, true, [], true, line));
		Assert.isTrue(line.__hitTestMask(5, 25));
		line.removeChild(child);

		// seen from its edge
		line.rotationY = 90;
		Assert.equals("false ", find(5, -5, false));
		openfl.Lib.current.removeChild(mask);
		openfl.Lib.current.removeChild(line);
	}
	#end

	public function test_getAtomIndexAtPoint()
	{
		var line = make(text("ab c "));
		line.x = 100;
		line.y = 50;
		var found = [for (x in [99, 101, 109, 115, 123, 128, 137, 142, 200]) line.getAtomIndexAtPoint(x, 45)];
		Assert.equals("-1 0 0 1 1 2 3 4 -1", found.join(" "));
		Assert.equals("-1 0 0 0 0 -1", [for (y in [20, 29, 40, 50, 55, 70]) line.getAtomIndexAtPoint(102, y)].join(" "));
		// just to its edges
		line.x = line.y = 0;
		Assert.equals("-1 0 0 -1", [for (y in [-21.4, -21.35, 5.84, 5.85]) line.getAtomIndexAtPoint(2, y)].join(" "));
		// these are multiples of 1/1024, and a point is one of 1/20
		var other = new TextBlock(text("ab", 25)).createTextLine();
		Assert.equals("-1 0 0 -1", [for (y in [-26.75, -26.7, 7.3, 7.35]) other.getAtomIndexAtPoint(2, y)].join(" "));
		line.x = 100;
		line.y = 50;
		line.scaleX = 2;
		Assert.equals("0 0 0 2", [for (x in [101, 115, 120, 150]) line.getAtomIndexAtPoint(x, 45)].join(" "));
	}

	public function test_words()
	{
		var line = make(text("ab, c d"));
		Assert.equals("true false true true true true true", all(line, line.getAtomWordBoundaryOnLeft).join(" "));
		var block = new TextBlock(text("ab cd"));
		block.bidiLevel = 1;
		line = block.createTextLine();
		Assert.equals("true false true true false", all(line, line.getAtomWordBoundaryOnLeft).join(" "));
		block.content = text("\u05D0\u05D1 \u05D2");
		line = block.createTextLine();
		Assert.equals("true true true false", all(line, line.getAtomWordBoundaryOnLeft).join(" "));
	}

	public function test_tracking()
	{
		var tracked = format();
		tracked.trackingLeft = 3;
		tracked.trackingRight = 5;
		var line = make(new TextElement("abc ", tracked));
		assertNumbers([0, 16.26, 36.538, 49.375], getXs(line));
		assertNumbers([16.26, 20.278, 12.838, 5.2], getWidths(line));
		assertNumbers([49.375, 27.2, 21.36, 5.84, 21.36, 5.84, 27.2, 49.375], getMetrics(line));
	}

	public function test_tabs()
	{
		var stops = new Vector<TabStop>();
		stops.push(new TabStop(TabAlignment.CENTER, 60));
		stops.push(new TabStop(TabAlignment.END, 120));
		stops.push(new TabStop(TabAlignment.DECIMAL, 160, "."));
		stops.push(new TabStop(TabAlignment.START, 200));
		var block = new TextBlock(text("a\tbcd\tef\t1.25\tg\th"), stops);
		assertNumbers([0, 11.26, 42.801, 55.081, 64.92, 77.2, 101.92, 112.62, 120, 146.32, 157.5, 162.5, 173.68, 184.86, 200, 210.76, 240], getXs(block.createTextLine()));
		assertNumbers([0, 11.26, 22.801, 35.081, 44.92, 57.2, 81.92, 92.62, 100, 126.32, 137.5, 142.5, 153.68, 164.86, 180, 190.76, 220], getXs(block.createTextLine(null, 1000, 20)));
	}

	#if !flash
	/** AIR 32 puts what follows the tab at 0 then, over what is before it. **/
	public function test_offsetNoNumber()
	{
		var block = new TextBlock(text("a\tb"));
		assertNumbers([0, 11.26, 48], getXs(block.createTextLine(null, 1000, Math.NaN)));
	}
	#end

	public function test_justification()
	{
		var block = new TextBlock(text("aa bb cc dd ee"));
		block.textJustifier = new SpaceJustifier("en", LineJustification.ALL_BUT_LAST, false);
		var line = block.createTextLine(null, 100);
		assertNumbers([0, 11.26, 22.52, 25.414, 37.694, 49.974, 52.868, 62.708, 72.548, 75.442, 87.722, 100.002], getXs(line));
		assertNumbers([100, 27.2, 21.36, 5.84, 21.36, 5.84, 27.2, 106.919], getMetrics(line));
		line = block.createTextLine(line, 100);
		assertNumbers([0, 10.7], getXs(line));

		// too narrow for the spaces at their size
		line = block.createTextLine(null, 87);
		assertNumbers([0, 11.26, 22.52, 32.64, 44.92, 57.2, 67.32, 77.16, 87], getXs(line));

		block.textJustifier = new SpaceJustifier("en", LineJustification.ALL_INCLUDING_LAST, true);
		line = block.createTextLine(null, 300);
		assertNumbers([0, 17.266, 40.537, 60.349, 84.641, 108.932, 128.744, 150.596, 172.447, 192.259, 216.551, 240.842, 260.654, 283.366], getXs(line));
	}

	private function getLengths(value:String, opportunity:BreakOpportunity, width:Float):String
	{
		var breaking = format();
		breaking.breakOpportunity = opportunity;
		var block = new TextBlock(new TextElement(value, breaking));
		var lengths = [], line = block.createTextLine(null, width);
		while (line != null)
		{
			lengths.push(line.rawTextLength + Std.string(block.textLineCreationResult).charAt(0));
			line = block.createTextLine(line, width);
		}
		return lengths.join(" ") + " " + block.textLineCreationResult;
	}

	public function test_breaks()
	{
		var value = "The quick-brown fox jumped, \"over\" the\u00A0lazy (dog) 1,000.5\nand\u2028so incomprehensibilities";
		Assert.equals("4s 6s 6s 4s 8s 7s 9s 6s 8s 4s 3s 7e 9e 5s complete", getLengths(value, BreakOpportunity.AUTO, 90));
		Assert.equals("8s 8s 8s 9s 11s 9s 9s 8s 8s 8s complete", getLengths(value, BreakOpportunity.ANY, 90));
		Assert.equals("8e 8e 8e 9e 11e 9e 9e 8e 8e 8s complete", getLengths(value, BreakOpportunity.NONE, 90));
		Assert.equals("1s 1s 1s 1s complete", getLengths("ab c", BreakOpportunity.ALL, 90));
		Assert.equals("5s 3s 4s complete", getLengths("soft\u00ADhy\u00ADphen", BreakOpportunity.AUTO, 60));
	}

	public function test_validity()
	{
		var line = make(text("ab"));
		assertError(ArgumentError, 2008, function() line.validity = "possiblyInvalid", "validity");
		assertError(TypeError, 2007, function() line.validity = null, "validity");
		line.validity = "valid";
		line.validity = "invalid";
		for (value in ["valid", "possiblyInvalid", "own"]) assertError(ArgumentError, 2008, function() line.validity = value, "validity");
		line.validity = "static";
		assertError(ArgumentError, 2008, function() line.validity = "valid", "validity");
		assertError(ArgumentError, 2008, function() line.validity = "invalid", "validity");
		Assert.isNull(line.textBlock);

		// a word that AIR does not know is no error for a valid line, which then is no longer one
		line = make(text("ab"));
		line.validity = "own";
		Assert.isTrue(line.validity == "own");
		Assert.isTrue(line.textBlock.firstInvalidLine == line);

		line = make(text("ab"));
		var block = line.textBlock;
		line.validity = "static";
		Assert.isTrue(block.firstLine == line);
		Assert.isTrue(block.firstInvalidLine == line);
		block.bidiLevel = 0;
		Assert.isTrue(line.validity == "invalid");
		Assert.isNull(line.textBlock);
		Assert.isTrue(block.firstLine == line);
		block.recreateTextLine(line);
		Assert.isTrue(line.textBlock == block);
	}

	public function test_afterRelease()
	{
		var line = make(text("ab")), block = line.textBlock;
		block.releaseLines(line, line);
		Assert.equals(2, line.atomCount);
		Assert.equals(2, line.rawTextLength);
		Assert.equals(1, line.getAtomTextBlockBeginIndex(1));
		Assert.isTrue(line.textWidth > 10);
	}
}

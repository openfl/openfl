package;

import openfl.Vector;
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
import openfl.text.engine.TextLineCreationResult;

/**
	A text and how it is set, written as one string: first the block, and then each element after a "|".

	Of the block: `w80` is the width of the lines, `o5` their offset and `fit` that something has to fit on each. `all`,
	`last`, `mandatory` and `ragged` justify all lines but the last, the last too, all but those that a line end ends, or
	none, with `letters` moved apart too and `m0.5/1/1.5` for the least, best and most room of a space. `rtl` is a block
	from right to left, `zascent` its zero line, and `ts30,c50,e80,d95=.` its tab stops.

	An element is a size, how it is formatted, ":" and its text, as in `20 l4 r7:text`: `l` and `r` for the tracking, `s` for
	the baseline shift, `k` for no kerning, `f` for no ligatures, `bany`, `bnone` and `ball` for the break opportunities, `d`
	and `a` with the name of a baseline. `g10x20` is a graphic of that size.
**/
class LineCase
{
	public var block:TextBlock;

	private var __fitSomething:Bool = false;
	private var __offset:Float = 0;
	private var __width:Float = 1000000;

	public function new(spec:String, font:String)
	{
		var parts = spec.split("|"), elements = new Vector<ContentElement>();
		for (i in 1...parts.length) elements.push(__getElement(parts[i], font));
		block = new TextBlock(elements.length == 1 ? elements[0] : new GroupElement(elements));
		__setBlock(parts[0].split(" "));
	}

	/**
		For each line, up to six of them: where it begins, how long it is, its width and that without justification, its
		ascent and descent, 1 for an emergency break, the left side and the middle of each atom, the right side of the last,
		and ten times the place of each atom in the text plus its level.
	**/
	public function getLines():Array<Array<Float>>
	{
		var lines = [], line = block.createTextLine(null, __width, __offset, __fitSomething);
		while (line != null && lines.length < 6)
		{
			var numbers:Array<Float> = [
				line.textBlockBeginIndex, line.rawTextLength, line.textWidth, line.unjustifiedTextWidth, line.totalAscent, line.totalDescent,
				block.textLineCreationResult == TextLineCreationResult.EMERGENCY ? 1 : 0
			];
			for (i in 0...line.atomCount)
			{
				numbers.push(line.getAtomBounds(i).x);
				numbers.push(line.getAtomCenter(i));
			}
			numbers.push(line.getAtomBounds(line.atomCount - 1).right);
			for (i in 0...line.atomCount) numbers.push(line.getAtomTextBlockBeginIndex(i) * 10 + line.getAtomBidiLevel(i));
			lines.push(numbers);
			line = block.createTextLine(line, __width, __offset, __fitSomething);
		}
		return lines;
	}

	/**
		The text of a case: "~" is a line end, "^" a tab, "_" a soft hyphen, "`" a no-break space, "#" an em space, "=" a zero
		width space, "<" and ">" begin and end letters from right to left, "{" is U+202A, and "*" and "}" are the marks of left
		to right and of right to left.
	**/
	public static function getText(text:String):String
	{
		var characters = ["~\n", "^\t", "_\u00AD", "`\u00A0", "<\u202E", ">\u202C", "#\u2003", "=\u200B", "{\u202A", "*\u200E", "}\u200F"];
		for (pair in characters) text = text.split(pair.charAt(0)).join(pair.substr(1));
		return text;
	}

	private function __setBlock(words:Array<String>):Void
	{
		var justification = null, letters = false, spacing:Array<Float> = null;
		for (word in words)
		{
			switch (word)
			{
				case "":
				case "fit": __fitSomething = true;
				case "last": justification = LineJustification.ALL_INCLUDING_LAST;
				case "all": justification = LineJustification.ALL_BUT_LAST;
				case "mandatory": justification = LineJustification.ALL_BUT_MANDATORY_BREAK;
				case "ragged": justification = LineJustification.UNJUSTIFIED;
				case "letters": letters = true;
				case "rtl": block.bidiLevel = 1;
				default:
					var value = word.substr(1);
					switch (word.charAt(0))
					{
						case "w": __width = Std.parseFloat(value);
						case "o": __offset = Std.parseFloat(value);
						case "m": spacing = [for (part in value.split("/")) Std.parseFloat(part)];
						case "z": block.baselineZero = __getBaseline(value);
						case "t": block.tabStops = __getTabStops(value);
						default: throw "no such thing as " + word;
					}
			}
		}
		if (justification == null) return;

		var justifier = new SpaceJustifier("en", justification, letters);
		if (spacing != null)
		{
			// each of the three has to keep its order with the others at every moment
			justifier.minimumSpacing = 0;
			justifier.maximumSpacing = 100;
			justifier.optimumSpacing = spacing[1];
			justifier.minimumSpacing = spacing[0];
			justifier.maximumSpacing = spacing[2];
		}
		block.textJustifier = justifier;
	}

	private static function __getElement(part:String, font:String):ContentElement
	{
		var colon = part.indexOf(":"), size:Array<Float> = null;
		var format = new ElementFormat(new FontDescription(font, FontWeight.NORMAL, FontPosture.NORMAL, FontLookup.EMBEDDED_CFF), 20);
		for (word in (colon == -1 ? part : part.substr(0, colon)).split(" "))
		{
			var value = word.substr(1);
			switch (word.charAt(0))
			{
				case "":
				case "g": size = [for (x in value.split("x")) Std.parseFloat(x)];
				case "l": format.trackingLeft = Std.parseFloat(value);
				case "r": format.trackingRight = Std.parseFloat(value);
				case "s": format.baselineShift = Std.parseFloat(value);
				case "k": format.kerning = Kerning.OFF;
				case "f": format.ligatureLevel = LigatureLevel.NONE;
				case "b": format.breakOpportunity = value == "none" ? BreakOpportunity.NONE : value == "any" ? BreakOpportunity.ANY : BreakOpportunity.ALL;
				case "d": format.dominantBaseline = __getBaseline(value);
				case "a": format.alignmentBaseline = __getBaseline(value);
				default: format.fontSize = Std.parseFloat(word);
			}
		}
		if (size != null) return new GraphicElement(null, size[0], size[1], format);
		return new TextElement(getText(part.substr(colon + 1)), format);
	}

	private static function __getTabStops(value:String):Vector<TabStop>
	{
		var stops = new Vector<TabStop>();
		for (stop in value.split(","))
		{
			var parts = stop.split("=");
			var alignment = switch (stop.charAt(0))
			{
				case "c": TabAlignment.CENTER;
				case "e": TabAlignment.END;
				case "d": TabAlignment.DECIMAL;
				default: TabAlignment.START;
			}
			stops.push(new TabStop(alignment, Std.parseFloat(parts[0].substr(1)), parts.length > 1 ? parts[1] : ""));
		}
		return stops;
	}

	private static function __getBaseline(name:String):TextBaseline
	{
		return switch (name)
		{
			case "ascent": TextBaseline.ASCENT;
			case "descent": TextBaseline.DESCENT;
			case "center": TextBaseline.IDEOGRAPHIC_CENTER;
			case "top": TextBaseline.IDEOGRAPHIC_TOP;
			case "bottom": TextBaseline.IDEOGRAPHIC_BOTTOM;
			case "dominant": TextBaseline.USE_DOMINANT_BASELINE;
			default: TextBaseline.ROMAN;
		}
	}
}

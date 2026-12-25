package openfl.text._internal;

#if !flash
/**
	Makes one line from the atoms of a paragraph: finds where it ends, spreads it
	over its width if it is justified, and only then puts its atoms in the order
	in which they stand.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextComposer
{
	public static inline var UNJUSTIFIED:Int = 0;
	public static inline var ALL_BUT_LAST:Int = 1;
	public static inline var ALL_INCLUDING_LAST:Int = 2;
	public static inline var ALL_BUT_MANDATORY_BREAK:Int = 3;

	// sums of fractions of pixels don't come out exactly
	private static inline var TOLERANCE:Float = 0.0005;

	/** The font that gives a line its height, or `null` to take the largest on it. **/
	public var baselineFace:TextFace;

	public var baselineSize:Float = 12;

	/**
		Whether the line is one of a TextField, which puts as much on each line as goes there, also where it is justified.
	**/
	public var field:Bool = false;

	/** What the letters of a line that is justified stand on multiples of, or 0. **/
	public var grid:Float = 0;

	/** Whether spaces may be given other widths than their font has. **/
	public var hasJustifier:Bool = false;

	public var justification:Int = UNJUSTIFIED;
	public var letterSpacing:Bool = false;

	// parts of the width a space has by itself
	public var maximumSpacing:Float = 1.5;
	public var minimumSpacing:Float = 0.5;
	public var optimumSpacing:Float = 1;

	/** How far the start of the line is from where the default tab stops are counted, if that is somewhere else. **/
	public var defaultTabOffset:Float = Math.NaN;

	/** How far the start of the line is from where tab stops are counted. **/
	public var tabOffset:Float = 0;

	public var tabStops:Array<TextTabStop>;

	private var __first:Int;
	private var __paragraph:TextParagraph;
	private var __width:Float;

	public function new() {}

	/**
		Makes the line that begins with an atom.

		@param fitSomething Whether a line without room for one atom gets it anyway.
		@return `null` where nothing fits.
	**/
	public function compose(paragraph:TextParagraph, firstAtom:Int, width:Float, fitSomething:Bool = false):ComposedLine
	{
		__paragraph = paragraph;
		__first = firstAtom;
		__width = width;

		var line = new ComposedLine(paragraph, firstAtom);
		if (!__findEnd(line, fitSomething)) return null;
		__measure(line);
		__place(line);
		__setHeights(line);

		__paragraph = null;
		return line;
	}

	private inline function __canBreakAfter(atom:Int):Bool
	{
		var styles = __paragraph.styles, breaks = styles[__paragraph.atomStyles[atom]].breaks;
		return switch (breaks)
		{
			case TextStyle.BREAK_NONE: false;
			case TextStyle.BREAK_AUTO if (field): TextBreaks.canBreakFieldBefore(__paragraph.units, __paragraph.atomBegins[atom + 1]);
			case TextStyle.BREAK_AUTO: TextBreaks.canBreakBefore(__paragraph.units, __paragraph.atomBegins[atom + 1]);
			default: true;
		}
	}

	private function __isOtherSpace(atom:Int):Bool
	{
		var unit = __paragraph.units[__paragraph.atomBegins[atom]];
		return __paragraph.atomKinds[atom] == TextParagraph.WHITE ? unit != 0x200B : unit == 0xA0;
	}

	// The space between two atoms that their styles ask for. There is none at the ends of a line
	private inline function __getTracking(left:Int, right:Int):Float
	{
		var paragraph = __paragraph;
		return __scaleTracking(paragraph.styles[paragraph.atomStyles[left]], false) + __scaleTracking(paragraph.styles[paragraph.atomStyles[right]], true);
	}

	private static function __scaleTracking(style:TextStyle, left:Bool):Float
	{
		return style.field ? 0 : __toEmUnits(left ? style.trackingLeft : style.trackingRight, style.size);
	}

	// Flash counts what it adds between letters in 2048ths of their size, whatever the units of the font. Negative ones
	// that are not whole come out closer to 0
	private static inline function __toEmUnits(pixels:Float, size:Float):Float
	{
		return size > 0 ? Std.int(pixels * 2048 / size + 0.5) * size / 2048 : 0;
	}

	// How much of the kerning with its neighbours an atom has on its left or right. Two letters that stand together have
	// half of it each, and none where a line ends between them
	private function __getKerning(line:ComposedLine, atom:Int, isLeft:Bool):Float
	{
		var paragraph = __paragraph;
		var isRightToLeft = paragraph.atomLevels[atom] & 1 == 1;
		var isBefore = isLeft != isRightToLeft;
		if (isBefore && atom == 0) return 0;
		if (isBefore ? atom == __first : atom + 1 == line.endAtom) return 0;
		return paragraph.atomKernings[isBefore ? atom - 1 : atom] / 2;
	}

	// The kerning that an atom has if a line begins with it and ends with it
	private inline function __getOwnKerning(atom:Int):Float
	{
		if (__paragraph.atomLevels[atom] & 1 == 0) return __paragraph.atomKernings[atom];
		return atom == 0 ? 0 : __paragraph.atomKernings[atom - 1];
	}

	private function __getNextStop(x:Float, atom:Int):TextTabStop
	{
		x += tabOffset;
		if (tabStops != null)
		{
			for (stop in tabStops)
			{
				if (stop.position > x + TOLERANCE) return new TextTabStop(stop.alignment, stop.position - tabOffset, stop.token);
			}
			// a tab after the last stop of a TextField has no width
			if (field) return new TextTabStop(TextTabStop.START, x - tabOffset);
		}
		var tab = __paragraph.styles[__paragraph.atomStyles[atom]].defaultTab;
		if (tab <= 0) return new TextTabStop(TextTabStop.START, x - tabOffset);
		var offset = Math.isNaN(defaultTabOffset) ? tabOffset : defaultTabOffset;
		x += offset - tabOffset;
		return new TextTabStop(TextTabStop.START, (Math.floor((x + TOLERANCE) / tab) + 1) * tab - offset);
	}

	// How wide a tab at x is with this much text after it, up to the next tab or the end of the line
	private function __getTabWidth(stop:TextTabStop, x:Float, field:Float, beforeToken:Float):Float
	{
		var room = Math.min(stop.position, __width) - x;
		room -= switch (stop.alignment)
		{
			case TextTabStop.CENTER: field / 2;
			case TextTabStop.END: field;
			case TextTabStop.DECIMAL: beforeToken >= 0 ? beforeToken : field;
			default: 0;
		}
		return room > 0 ? room : 0;
	}

	// The part of what the spaces of a line may grow or shrink that they have to
	private function __getChange(width:Float, spaces:Float):Float
	{
		var room = __width - width;
		if (room < 0 && room > -TOLERANCE) room = 0;
		var limit = room < 0 ? minimumSpacing - 1 : maximumSpacing - 1;
		return room == 0 ? 0 : spaces * limit == 0 ? Math.POSITIVE_INFINITY : room / (spaces * limit);
	}

	private function __findEnd(line:ComposedLine, fitSomething:Bool):Bool
	{
		var paragraph = __paragraph, count = paragraph.atomCount;
		var justified = justification != UNJUSTIFIED;
		var spaceScale = hasJustifier && !justified ? optimumSpacing : 1.0;
		// how much of a space can be taken away
		var give = hasJustifier && justified ? 1 - minimumSpacing : 0.0;

		// x where the text after the last tab starts, if that tab had no width
		var base = 0.0, stop:TextTabStop = null, beforeToken = -1.0;
		// and how far the pen is after that tab, with the spaces so far and up to what shows
		var pen = 0.0, spaces = 0.0;

		var lastBreak = -1, hyphenated = false;
		// Of the breaks that a justified line can have, Flash takes the one that changes the spaces least, as a part of what
		// they may grow or shrink
		var bestBreak = -1, bestHyphenated = false, bestChange = Math.POSITIVE_INFINITY;
		// the width up to what shows, and the spaces in it
		var shown = 0.0, shownSpaces = 0.0;
		var atom = __first;
		while (atom < count)
		{
			var kind = paragraph.atomKinds[atom], width = paragraph.atomWidths[atom] + __getOwnKerning(atom);
			if (paragraph.isMandatoryBreak(atom))
			{
				if (__isTight(shown) && lastBreak > __first)
				{
					line.endAtom = lastBreak;
					return true;
				}
				line.endAtom = atom + 1;
				line.mandatory = true;
				return true;
			}

			if (atom > __first) pen += __getTracking(atom - 1, atom);

			var overflows = false, isLast = false;
			if (kind == TextParagraph.TAB)
			{
				var x = base + (stop == null ? 0 : __getTabWidth(stop, base, pen, beforeToken)) + pen;
				if (x >= __width - TOLERANCE && atom > __first) overflows = true;
				else
				{
					base = x;
					stop = __getNextStop(x, atom);
					beforeToken = -1;
					pen = spaces = 0;
					// a tab that goes on past the end of the line is the last on it
					isLast = stop.position > __width + TOLERANCE;
				}
			}
			else
			{
				if (stop != null && stop.alignment == TextTabStop.DECIMAL && beforeToken < 0 && stop.isTokenAt(paragraph, atom))
				{
					beforeToken = pen + width - paragraph.atomCenters[atom];
				}
				if (kind == TextParagraph.SPACE) width *= spaceScale;
				pen += width;
				if (!paragraph.isWhite(atom))
				{
					var end = base + (stop == null ? 0 : __getTabWidth(stop, base, pen, beforeToken)) + pen;
					overflows = end - spaces * give > __width + TOLERANCE;
					shown = end;
					shownSpaces = spaces;
				}
				else if (kind == TextParagraph.SPACE) spaces += width;
			}

			if (overflows)
			{
				if (bestBreak > __first)
				{
					line.endAtom = bestBreak;
					line.hyphenated = bestHyphenated;
				}
				else if (lastBreak > __first)
				{
					line.endAtom = lastBreak;
					line.hyphenated = hyphenated;
				}
				else if (atom > __first)
				{
					line.endAtom = atom;
					line.emergency = true;
				}
				else if (fitSomething)
				{
					line.endAtom = atom + 1;
					line.emergency = atom + 1 < count;
				}
				else
				{
					return false;
				}
				return true;
			}

			if (atom + 1 < count && (isLast || __canBreakAfter(atom)))
			{
				var hyphen = kind == TextParagraph.SOFT_HYPHEN ? paragraph.getHyphenWidth(atom) : 0;
				var end = base + (stop == null ? 0 : __getTabWidth(stop, base, pen, beforeToken)) + pen;
				if (hyphen == 0 || end + hyphen - spaces * give <= __width + TOLERANCE)
				{
					lastBreak = atom + 1;
					hyphenated = hyphen > 0;
					if (justified && !field)
					{
						var change = __getChange(shown + hyphen, shownSpaces);
						if (change <= bestChange)
						{
							bestBreak = lastBreak;
							bestHyphenated = hyphenated;
							bestChange = change;
						}
					}
					if (isLast || paragraph.styles[paragraph.atomStyles[atom]].breaks == TextStyle.BREAK_ALL)
					{
						line.endAtom = lastBreak;
						line.hyphenated = hyphenated;
						return true;
					}
				}
			}
			atom++;
		}

		line.endAtom = __isTight(shown) && lastBreak > __first ? lastBreak : count;
		return true;
	}

	// The last word of a TextField's paragraph goes to the next line if it reaches just to the end of this one, if it is not the first
	private inline function __isTight(end:Float):Bool
	{
		return field && end > __width - TOLERANCE;
	}

	// Gives each atom its width on this line
	private function __measure(line:ComposedLine):Void
	{
		var paragraph = __paragraph;
		var first = __first, end = line.endAtom;

		// the spaces a line ends with are there, but take no part in anything
		var contentEnd = end;
		while (contentEnd > first && paragraph.isWhite(contentEnd - 1)) contentEnd--;
		line.contentEnd = contentEnd;

		var widths = [
			for (atom in first...end) paragraph.atomWidths[atom] + __getKerning(line, atom, true) + __getKerning(line, atom, false)
		];
		if (line.hyphenated) widths[contentEnd - 1 - first] = paragraph.getHyphenWidth(contentEnd - 1);
		var tracking = [for (i in 0...widths.length + 1) 0.0];
		for (atom in first + 1...contentEnd) tracking[atom - first] = __getTracking(atom - 1, atom);

		// tabs from the first on, as each one moves what follows it
		var x = 0.0, lastTab = first - 1, natural = 0.0;
		var atom = first;
		while (atom < contentEnd)
		{
			x += tracking[atom - first];
			if (paragraph.atomKinds[atom] == TextParagraph.TAB)
			{
				var stop = __getNextStop(x, atom);
				var field = 0.0, beforeToken = -1.0;
				var next = atom + 1;
				while (next < contentEnd && paragraph.atomKinds[next] != TextParagraph.TAB)
				{
					field += tracking[next - first];
					if (beforeToken < 0 && stop.alignment == TextTabStop.DECIMAL && stop.isTokenAt(paragraph, next))
					{
						beforeToken = field + widths[next - first] - paragraph.atomCenters[next];
					}
					field += widths[next - first];
					next++;
				}
				widths[atom - first] = __getTabWidth(stop, x, field, beforeToken);
				lastTab = atom;
				line.hasTabs = true;
			}
			x += widths[atom - first];
			atom++;
		}
		natural = x;

		var spaceCount = 0, spaceWidth = 0.0;
		// other spaces only give way where there is no ordinary one
		var otherSpaces = false;
		for (pass in 0...2)
		{
			for (atom in lastTab + 1...contentEnd)
			{
				if (otherSpaces ? __isOtherSpace(atom) : paragraph.atomKinds[atom] == TextParagraph.SPACE)
				{
					spaceCount++;
					spaceWidth += widths[atom - first];
				}
			}
			if (spaceCount > 0 || otherSpaces) break;
			otherSpaces = true;
		}

		var isLast = end == paragraph.atomCount;
		var justified = switch (justification)
		{
			case ALL_BUT_LAST: !isLast;
			case ALL_INCLUDING_LAST: true;
			case ALL_BUT_MANDATORY_BREAK: !isLast && !line.mandatory;
			default: false;
		}
		var optimum = hasJustifier && !otherSpaces ? spaceWidth * (optimumSpacing - 1) : 0;
		line.unjustifiedWidth = natural + optimum;
		if (hasJustifier && justification != UNJUSTIFIED && natural + optimum > __width + TOLERANCE) justified = true;

		line.letterSpacing = 0;
		if (!justified || contentEnd == first)
		{
			if (optimum != 0)
			{
				for (atom in first...end)
				{
					if (atom > lastTab && paragraph.atomKinds[atom] == TextParagraph.SPACE) widths[atom - first] *= optimumSpacing;
				}
			}
			// The text is as wide as its last letter is with all of its kerning, also that with what is not on the line
			if (contentEnd > first && !line.hyphenated && paragraph.atomLevels[contentEnd - 1] & 1 == 0)
			{
				natural += paragraph.atomKernings[contentEnd - 1] / (contentEnd < end ? 2 : 1);
			}
			line.unjustifiedWidth = line.textWidth = natural + optimum;
		}
		else
		{
			var extra = __width - natural;
			// the space after the last letter of a TextField's line stands outside of it
			if (field) extra += paragraph.styles[paragraph.atomStyles[contentEnd - 1]].trackingRight;
			var gaps = contentEnd - lastTab - 2;
			var forSpaces = extra;
			if (spaceCount == 0) forSpaces = 0;
			else if (letterSpacing && extra > 0) forSpaces = Math.min(extra, spaceWidth * (maximumSpacing - 1));
			if (forSpaces != 0)
			{
				var count = 0, given = 0.0;
				for (atom in lastTab + 1...contentEnd)
				{
					if (otherSpaces ? __isOtherSpace(atom) : paragraph.atomKinds[atom] == TextParagraph.SPACE)
					{
						count++;
						var next = forSpaces * count / spaceCount;
						if (grid > 0) next = Math.floor(next / grid + TOLERANCE) * grid;
						widths[atom - first] += next - given;
						given = next;
					}
				}
			}
			extra -= forSpaces;
			if (extra > 0 && gaps > 0 && !field)
			{
				line.letterSpacing = extra / gaps;
				extra = 0;
			}
			line.textWidth = __width - extra;
		}
		line.lastTab = lastTab;
		line.widths = widths;
	}

	// Puts the atoms in the order in which they stand, from the left
	private function __place(line:ComposedLine):Void
	{
		var paragraph = __paragraph;
		var first = __first, end = line.endAtom, contentEnd = line.contentEnd;

		var levels = [for (atom in first...end) paragraph.atomLevels[atom]];
		// rule L1 of UAX 9: a tab, and the spaces before it or at the end, are of the paragraph
		var reset = true;
		var i = levels.length;
		while (--i >= 0)
		{
			var kind = paragraph.atomKinds[first + i];
			if (kind == TextParagraph.TAB || kind == TextParagraph.LINE_END) reset = true;
			else if (!paragraph.isWhite(first + i)) reset = false;
			if (reset) levels[i] = paragraph.level;
		}

		var x = 0.0;
		if (paragraph.level & 1 == 1)
		{
			for (atom in contentEnd...end) x -= line.widths[atom - first];
		}

		var order = TextBidi.getVisualOrder(levels);
		var previous = -1;
		for (place in 0...order.length)
		{
			var index = order[place], atom = first + index;
			var style = paragraph.styles[paragraph.atomStyles[atom]];
			var width = line.widths[index], left = 0.0, right = 0.0;
			// what is added goes to both sides, but kerning is no part of this middle
			var kerning = __getKerning(line, atom, true);
			var center = paragraph.atomCenters[atom] + kerning + (width - paragraph.atomWidths[atom] - kerning - __getKerning(line, atom, false)) / 2;
			if (atom < contentEnd)
			{
				if (previous != -1)
				{
					left = __scaleTracking(style, true);
					if (atom > line.lastTab && previous > line.lastTab) left += __toEmUnits(line.letterSpacing / 2, style.size);
				}
				if (place + 1 < order.length && first + order[place + 1] < contentEnd)
				{
					right = __scaleTracking(style, false);
					if (atom > line.lastTab && first + order[place + 1] > line.lastTab) right += __toEmUnits(line.letterSpacing / 2, style.size);
				}
				previous = atom;
			}

			line.atoms.push(atom);
			line.levels.push(levels[index]);
			line.xs.push(x);
			line.glyphXs.push(x + left + kerning + (line.lefts == null ? 0 : line.lefts[index]));

			line.centers.push(x + center + (left + right) / 2);
			width += left + right;
			line.atomWidths.push(width);
			x += width;
		}
	}

	private function __setHeights(line:ComposedLine):Void
	{
		var paragraph = __paragraph;
		var face = baselineFace, size = baselineSize;
		if (face == null)
		{
			// not the highest text, but that of the largest size, and the first of those
			size = -1;
			for (atom in __first...line.endAtom)
			{
				var style = paragraph.styles[paragraph.atomStyles[atom]];
				if (style.graphic || style.size <= size) continue;
				face = style.face;
				size = style.size;
			}
		}
		var ascent = face == null ? 0 : TextParagraph.toUnits(face.ascent * size);
		var descent = face == null ? 0 : TextParagraph.toUnits(face.descent * size);
		line.setHeights(ascent, descent);
	}
}

/** A line as `TextComposer` leaves it. Its arrays have one of each to an atom, from left to right. **/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class ComposedLine
{
	/** The atoms of the paragraph that stand on the line. **/
	public var atoms:Array<Int> = [];

	public var atomWidths:Array<Float> = [];
	public var centers:Array<Float> = [];

	/** Where the glyphs of an atom are drawn from, after the space on its left. **/
	public var glyphXs:Array<Float> = [];

	public var levels:Array<Int> = [];
	public var xs:Array<Float> = [];

	public var ascent:Float = 0;
	public var descent:Float = 0;

	/** Whether the line ends where nothing should be split. **/
	public var emergency:Bool = false;

	/** The atom after the last. **/
	public var endAtom:Int;

	/** The atom after the last one that shows. **/
	public var contentEnd:Int;

	public var firstAtom:Int;
	public var hasGraphic:Bool = false;
	public var hasTabs:Bool = false;

	/** Whether the soft hyphen at the end shows. **/
	public var hyphenated:Bool = false;

	public var lastTab:Int;

	/** What each atom has on its left within its width, or `null` for nothing. **/
	public var lefts:Array<Float>;

	public var letterSpacing:Float = 0;

	/** Whether the text ends this line itself. **/
	public var mandatory:Bool = false;

	public var paragraph:TextParagraph;
	public var textWidth:Float = 0;

	// with the graphics, which a line may be higher than its text for
	public var totalAscent:Float = 0;
	public var totalDescent:Float = 0;

	public var unjustifiedWidth:Float = 0;

	/** The widths of the atoms in the order of the text, without what is added between them. **/
	public var widths:Array<Float>;

	public function new(paragraph:TextParagraph, firstAtom:Int)
	{
		this.paragraph = paragraph;
		this.firstAtom = firstAtom;
	}

	/** Sets how high the text is, and makes room for the graphics that stand on its baselines. **/
	public function setHeights(ascent:Float, descent:Float):Void
	{
		this.ascent = totalAscent = ascent;
		this.descent = totalDescent = descent;
		for (atom in firstAtom...endAtom)
		{
			var style = paragraph.styles[paragraph.atomStyles[atom]];
			if (!style.graphic) continue;
			hasGraphic = true;
			var bottom = getOffset(style);
			totalAscent = Math.max(totalAscent, style.height - bottom);
			totalDescent = Math.max(totalDescent, bottom);
		}
	}

	/** Where the baseline of text of this style is, or the bottom of a graphic, below the baseline of the line. **/
	public function getOffset(style:TextStyle):Float
	{
		var line = TextStyle.getBaseline(style.alignment, ascent, descent);
		if (style.graphic)
		{
			return line + style.shift + switch (style.dominant)
			{
				case TextStyle.ASCENT: style.height;
				case TextStyle.CENTER: style.height / 2;
				default: 0;
			}
		}
		return line + style.shift - TextStyle.getBaseline(style.dominant, style.getAscent(), style.getDescent());
	}
}

/** Where a tab goes. **/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextTabStop
{
	public static inline var START:Int = 0;
	public static inline var CENTER:Int = 1;
	public static inline var END:Int = 2;
	public static inline var DECIMAL:Int = 3;

	public var alignment:Int;
	public var position:Float;

	/** The characters that a decimal stop puts at its position. **/
	public var token:Array<Int>;

	public function new(alignment:Int, position:Float, token:Array<Int> = null)
	{
		this.alignment = alignment;
		this.position = position;
		this.token = token;
	}

	public function isTokenAt(paragraph:TextParagraph, atom:Int):Bool
	{
		if (token == null || token.length == 0) return false;
		var begin = paragraph.atomBegins[atom];
		if (begin + token.length > paragraph.length) return false;
		for (i in 0...token.length)
		{
			if (paragraph.units[begin + i] != token[i]) return false;
		}
		return true;
	}
}
#end

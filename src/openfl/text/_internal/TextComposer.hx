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

	private function __canBreakAfter(atom:Int):Bool
	{
		if (__paragraph.atomLigates[atom + 1]) return false;
		var styles = __paragraph.styles, breaks = styles[__paragraph.atomStyles[atom]].breaks;
		return switch (breaks)
		{
			case TextStyle.BREAK_NONE: false;
			case TextStyle.BREAK_AUTO if (field): TextBreaks.canBreakFieldBefore(__paragraph.units, __paragraph.atomBegins[atom + 1]);
			// as at the start of the text a soft hyphen is nothing to break after where the line starts
			case TextStyle.BREAK_AUTO if (atom == __first && __paragraph.atomKinds[atom] == TextParagraph.SOFT_HYPHEN): false;
			case TextStyle.BREAK_AUTO: TextBreaks.canBreakBefore(__paragraph.units, __paragraph.atomBegins[atom + 1]);
			// what does not show stays with the letter before it
			case TextStyle.BREAK_ANY: !__paragraph.atomJoins[atom + 1];
			default: true;
		}
	}

	private function __isOtherSpace(atom:Int):Bool
	{
		if (__paragraph.atomKinds[atom] != TextParagraph.WHITE) return __paragraph.isNoBreakSpace(atom);
		return __paragraph.units[__paragraph.atomBegins[atom]] != 0x200B;
	}

	// The space between two atoms that their styles ask for. There is none at the ends of a line, none beside a tab, none in
	// a ligature, and none before what does not show, unless it is a hyphen after all
	private function __getTracking(left:Int, right:Int, isHyphen:Bool = false):Float
	{
		var paragraph = __paragraph;
		if (paragraph.atomJoins[right] && !isHyphen) return 0;
		while (paragraph.atomJoins[left]) left--;
		if (__isTab(left) || __isTab(right) || paragraph.atomLigates[right]) return 0;
		return __getAtomTracking(left, false) + __getAtomTracking(right, true);
	}

	private inline function __getAtomTracking(atom:Int, left:Bool):Float
	{
		return __isFixed(atom) ? 0 : __scaleTracking(__paragraph.styles[__paragraph.atomStyles[atom]], left);
	}

	// Whether an atom is a space of a width of its own, which has nothing added beside it: neither tracking nor what moves the
	// letters of a justified line apart. The ogham space is a line that shows, and a letter to Flash
	private function __isFixed(atom:Int):Bool
	{
		return __isOtherSpace(atom) && __paragraph.units[__paragraph.atomBegins[atom]] != 0x1680;
	}

	private inline function __isTab(atom:Int):Bool
	{
		return __paragraph.atomKinds[atom] == TextParagraph.TAB;
	}

	private static function __scaleTracking(style:TextStyle, left:Bool):Float
	{
		return style.field ? 0 : __toEmUnits(left ? style.trackingLeft : style.trackingRight, style.size);
	}

	// Flash counts what it adds between letters in 2048ths of their size, whatever the units of the font. Negative ones
	// that are not whole come out closer to 0
	private static inline function __toEmUnits(pixels:Float, size:Float):Float
	{
		return Std.int(pixels * 2048 / size + 0.5) * size / 2048;
	}

	// How much of the kerning with its neighbours an atom has on its left or right. Two letters that stand together have
	// half of it each, and none where a line ends between them
	private function __getKerning(line:ComposedLine, atom:Int, isLeft:Bool):Float
	{
		var paragraph = __paragraph;
		if (paragraph.atomJoins[atom]) return 0;
		var isRightToLeft = paragraph.atomLevels[atom] & 1 == 1;
		var isBefore = isLeft != isRightToLeft;
		var next = atom + 1;
		while (next < line.endAtom && paragraph.atomJoins[next]) next++;
		if (isBefore ? atom == __first : next == line.endAtom) return 0;
		return paragraph.atomKernings[isBefore ? atom - 1 : atom] / 2;
	}

	// The text of a line is as wide as its last letter is with all of its kerning, also that with what is not on the line. This
	// is what that atom lacks of it
	private function __getLastKerning(line:ComposedLine):Float
	{
		var last = line.contentEnd - 1;
		return __paragraph.atomKernings[last] - __getKerning(line, last, __paragraph.atomLevels[last] & 1 == 1);
	}

	// All of the kerning of an atom with the next one, which the place where a line ends goes by
	private inline function __getNextKerning(atom:Int):Float
	{
		return __paragraph.atomJoins[atom] ? 0 : __paragraph.atomKernings[atom];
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
		var room = (this.field ? stop.position : Math.min(stop.position, __width)) - x;
		room -= switch (stop.alignment)
		{
			case TextTabStop.CENTER: field / 2;
			case TextTabStop.END: field;
			case TextTabStop.DECIMAL: beforeToken == -1 ? field : beforeToken;
			default: 0;
		}
		return room > 0 ? room : 0;
	}

	// The part of what the spaces of a line may grow or shrink from their best width that they have to
	private function __getChange(width:Float, spaces:Float):Float
	{
		var room = __width - width - spaces * (optimumSpacing - 1);
		if (room == 0) return 0;
		return room / (spaces * ((room < 0 ? minimumSpacing : maximumSpacing) - optimumSpacing));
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

		var lastBreak = -1, lastHyphen = -1;
		// Of the breaks that a justified line can have, Flash takes the one that changes the spaces least, as a part of what
		// they may grow or shrink
		var bestBreak = -1, bestHyphen = -1, bestChange = Math.POSITIVE_INFINITY;
		// the width up to what shows, and the spaces in it
		var shown = 0.0, shownSpaces = 0.0;
		// the end of the first letter and what goes with it, if that has no room and is there anyway
		var forcedEnd = -1;
		var atom = __first;
		while (atom < count)
		{
			var kind = paragraph.atomKinds[atom], width = paragraph.atomWidths[atom] + __getNextKerning(atom);
			if (paragraph.isMandatoryBreak(atom))
			{
				if (__isTight(shown) && forcedEnd == -1 && lastBreak > __first)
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
				// the tab of a TextField is a part of a word, and does not get narrower at the end of a line
				if (field) overflows = __getNextStop(x, atom).position > __width + TOLERANCE;
				else if (x >= __width - TOLERANCE && atom > __first) overflows = true;

				base = x;
				stop = __getNextStop(x, atom);
				beforeToken = -1;
				pen = spaces = 0;
				// a tab that goes on past the end of the line is the last on it
				isLast = !field && stop.position > __width + TOLERANCE;
			}
			else
			{
				if (stop != null && stop.alignment == TextTabStop.DECIMAL && beforeToken == -1 && stop.isTokenAt(paragraph, atom))
				{
					beforeToken = pen + width - paragraph.atomCenters[atom];
				}
				if (kind == TextParagraph.SPACE) width *= spaceScale;
				pen += width;
				if (!paragraph.isWhite(atom) && !paragraph.atomJoins[atom])
				{
					var end = base + (stop == null ? 0 : __getTabWidth(stop, base, pen, beforeToken)) + pen;
					overflows = forcedEnd != -1 || end - spaces * give > __width + TOLERANCE;
					shown = end;
					shownSpaces = spaces;
				}
				else if (kind == TextParagraph.SPACE) spaces += width;
			}

			if (overflows)
			{
				while (paragraph.atomLigates[atom] && atom > __first) atom--;
				if (bestBreak > __first)
				{
					line.endAtom = bestBreak;
					line.hyphenAtom = bestHyphen;
					return true;
				}
				if (lastBreak > __first)
				{
					line.endAtom = lastBreak;
					line.hyphenAtom = lastHyphen;
					return true;
				}
				if (atom > __first)
				{
					line.endAtom = forcedEnd == -1 ? atom : forcedEnd;
					line.emergency = true;
					return true;
				}
				if (!fitSomething) return false;

				while (atom + 1 < count && paragraph.atomLigates[atom + 1]) atom++;
				forcedEnd = atom + 1;
				if (paragraph.styles[paragraph.atomStyles[atom]].breaks == TextStyle.BREAK_ANY)
				{
					line.endAtom = forcedEnd;
					return true;
				}
				// The line may end after the spaces before the next letter, which all have room on that of a TextField
				while (forcedEnd < count && (paragraph.atomJoins[forcedEnd] || (field && paragraph.isWhite(forcedEnd)))) forcedEnd++;
			}

			if (atom + 1 < count && (isLast || __canBreakAfter(atom)))
			{
				// where a line may end after any letter it ends without a hyphen
				var hyphen = 0.0, isHyphen = paragraph.styles[paragraph.atomStyles[atom]].breaks == TextStyle.BREAK_AUTO;
				var hyphenAtom = isHyphen ? __findHyphen(atom) : -1;
				if (hyphenAtom != -1)
				{
					hyphen = paragraph.getHyphenWidth(hyphenAtom);
					if (paragraph.atomJoins[hyphenAtom])
					{
						// it stands between two letters that are not kerned then
						hyphen += __getTracking(hyphenAtom - 1, hyphenAtom, true) - paragraph.atomKernings[hyphenAtom - 1];
					}
				}
				var end = base + (stop == null ? 0 : __getTabWidth(stop, base, pen, beforeToken)) + pen;
				if (hyphen == 0 || forcedEnd != -1 || end + hyphen - spaces * give <= __width + TOLERANCE)
				{
					lastBreak = atom + 1;
					lastHyphen = hyphenAtom;
					if (justified && !field)
					{
						var change = __getChange(shown + hyphen, shownSpaces);
						if (change <= bestChange)
						{
							bestBreak = lastBreak;
							bestHyphen = lastHyphen;
							bestChange = change;
						}
					}
					var isAll = paragraph.styles[paragraph.atomStyles[atom]].breaks == TextStyle.BREAK_ALL;
					if (isLast || isAll)
					{
						line.endAtom = isAll ? lastBreak : __getEndAfterTab(lastBreak);
						line.hyphenAtom = lastHyphen;
						return true;
					}
				}
			}
			atom++;
		}

		line.endAtom = __isTight(shown) && forcedEnd == -1 && lastBreak > __first ? lastBreak : count;
		return true;
	}

	// The end of a line whose last tab is before this atom. What does not show after the tab goes with it, and then the
	// spaces and the line end, as far as the line may end after them, which it may not between a space and a full stop
	private function __getEndAfterTab(atom:Int):Int
	{
		var paragraph = __paragraph, end = atom, hasSpace = false;
		while (atom < paragraph.atomCount)
		{
			if (__isSpace(atom)) hasSpace = true;
			else if (!paragraph.atomJoins[atom] && (hasSpace || __isTab(atom) || paragraph.atomWidths[atom] != 0)) break;
			atom++;
			if (atom == paragraph.atomCount || paragraph.isMandatoryBreak(atom - 1)) return atom;
			if (__canBreakAfter(atom - 1)) end = atom;
		}
		return end;
	}

	private function __isSpace(atom:Int):Bool
	{
		var kind = __paragraph.atomKinds[atom];
		return kind == TextParagraph.SPACE || kind == TextParagraph.WHITE || kind == TextParagraph.LINE_END;
	}

	// The soft hyphen that shows where a line ends after one, and after what does not show: the first where some stand together,
	// and none where the line could end without them, as after a space, a hyphen or a zero width space, and before an ideograph
	private function __findHyphen(atom:Int):Int
	{
		var paragraph = __paragraph, next = atom + 1;
		while (next < paragraph.atomCount && paragraph.isInvisibleAtom(next)) next++;
		while (paragraph.atomJoins[atom] && paragraph.atomKinds[atom] == TextParagraph.TEXT) atom--;
		if (paragraph.atomKinds[atom] != TextParagraph.SOFT_HYPHEN) return -1;
		while (atom > __first && paragraph.atomKinds[atom - 1] == TextParagraph.SOFT_HYPHEN) atom--;
		if (atom == 0) return 0;
		var units = paragraph.units.slice(paragraph.atomBegins[atom - 1], paragraph.atomBegins[atom]);
		var end = units.length;
		// all of the next one, since the half of a surrogate pair has another class than the letter
		if (next < paragraph.atomCount) units = units.concat(paragraph.units.slice(paragraph.atomBegins[next], paragraph.atomBegins[next + 1]));
		else
			units.push(0x61);
		return TextBreaks.canBreakBefore(units, end) ? -1 : atom;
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

		// the spaces a line ends with, and what goes with its last letter, are there, but take no part in anything
		var contentEnd = end;
		while (contentEnd > first && contentEnd - 1 != line.hyphenAtom && (paragraph.isWhite(contentEnd - 1) || paragraph.atomJoins[contentEnd - 1])) contentEnd--;
		line.contentEnd = contentEnd;

		var widths = [
			for (atom in first...end) paragraph.atomWidths[atom] + __getKerning(line, atom, true) + __getKerning(line, atom, false)
		];
		if (line.hyphenAtom != -1) widths[line.hyphenAtom - first] = paragraph.getHyphenWidth(line.hyphenAtom);
		var tracking = [for (i in 0...widths.length + 1) 0.0];
		for (atom in first + 1...contentEnd) tracking[atom - first] = __getTracking(atom - 1, atom, atom == line.hyphenAtom);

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
					if (beforeToken == -1 && stop.alignment == TextTabStop.DECIMAL && stop.isTokenAt(paragraph, next))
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
		if (contentEnd > first && line.hyphenAtom == -1) natural += __getLastKerning(line);

		var spaceCount = 0, spaceWidth = 0.0;
		// other spaces only give way where there is no ordinary one, and not in a TextField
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
			if (spaceCount > 0 || otherSpaces || field) break;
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
		if (hasJustifier && natural + optimum > __width + TOLERANCE) justified = true;

		var gaps = __getGapSizes(line, lastTab);
		// a line with nothing in it to move apart is as it would be without
		if (spaceCount == 0 && (gaps == 0 || natural >= __width) && !field) justified = false;

		line.letterSpacing = 0;
		if (!justified || contentEnd == first)
		{
			for (atom in lastTab + 1...contentEnd)
			{
				if (optimum != 0 && paragraph.atomKinds[atom] == TextParagraph.SPACE) widths[atom - first] *= optimumSpacing;
			}
			line.textWidth = natural + optimum;
		}
		else
		{
			var extra = __width - natural;
			// the space after the last letter of a TextField's line stands outside of it
			if (field) extra += paragraph.styles[paragraph.atomStyles[contentEnd - 1]].trackingRight;
			var forLetters = 0.0;
			if (spaceCount == 0) forLetters = field ? 0 : extra;
			else if (letterSpacing && extra > 0)
			{
				// Only the spaces between words grow before the letters move apart. These go as far as twice their size, and what
				// is left then is for the spaces again
				forLetters = Math.min(gaps, otherSpaces ? extra : Math.max(0, extra - spaceWidth * (maximumSpacing - 1)));
			}
			var forSpaces = spaceCount == 0 ? 0 : extra - forLetters;
			var count = 0, given = 0.0, width = 0.0;
			for (atom in lastTab + 1...contentEnd)
			{
				if (otherSpaces ? __isOtherSpace(atom) : paragraph.atomKinds[atom] == TextParagraph.SPACE)
				{
					count++;
					width += widths[atom - first];
					// each grows by the same part of its width, but those of a TextField by as much as each other
					var next = forSpaces * (field || spaceWidth <= 0 ? count / spaceCount : width / spaceWidth);
					if (grid > 0) next = Math.floor(next / grid + TOLERANCE) * grid;
					widths[atom - first] += next - given;
					given = next;
				}
			}
			if (forLetters > 0) line.letterSpacing = forLetters / gaps;
			line.textWidth = __width;
		}
		line.lastTab = lastTab;
		line.widths = widths;
	}

	// The sizes of the letters on both sides of each place where the letters of a line may be moved apart
	private function __getGapSizes(line:ComposedLine, lastTab:Int):Float
	{
		var sizes = 0.0, previous = -1;
		for (atom in lastTab + 1...line.contentEnd)
		{
			if (__isJoined(line, atom)) continue;
			if (previous != -1 && !__paragraph.atomLigates[atom]) sizes += __getGapSize(previous) + __getGapSize(atom);
			previous = atom;
		}
		return sizes;
	}

	private inline function __getGapSize(atom:Int):Float
	{
		return __isFixed(atom) ? 0 : __paragraph.styles[__paragraph.atomStyles[atom]].size;
	}

	private inline function __isJoined(line:ComposedLine, atom:Int):Bool
	{
		return __paragraph.atomJoins[atom] && atom != line.hyphenAtom;
	}

	// Puts the atoms in the order in which they stand, from the left
	private function __place(line:ComposedLine):Void
	{
		var paragraph = __paragraph;
		var first = __first, end = line.endAtom, contentEnd = line.contentEnd;

		var levels = [for (atom in first...end) paragraph.atomLevels[atom]];
		// a hyphen that shows is a neutral character between the letters before and after it
		if (line.hyphenAtom > first)
		{
			var last = line.hyphenAtom - 1, next = line.hyphenAtom + 1;
			while (last > first && paragraph.isInvisibleAtom(last)) last--;
			while (next < paragraph.atomCount && paragraph.isInvisibleAtom(next)) next++;
			var level = paragraph.atomLevels[last];
			if (next < paragraph.atomCount && paragraph.atomLevels[next] < level) level = paragraph.atomLevels[next];
			levels[line.hyphenAtom - first] = level;
		}
		// rule L1 of UAX 9: a tab, and the spaces and what does not show before it or at the end, are of the paragraph
		var reset = true;
		var i = levels.length;
		while (--i >= 0)
		{
			var kind = paragraph.atomKinds[first + i];
			if (kind == TextParagraph.TAB || kind == TextParagraph.LINE_END) reset = true;
			else if (!paragraph.isWhite(first + i) && !paragraph.isIgnored(first + i)) reset = false;
			if (reset) levels[i] = paragraph.level;
		}

		var x = 0.0;
		if (paragraph.level & 1 == 1)
		{
			for (atom in contentEnd...end) x -= line.widths[atom - first];
		}

		var order = TextBidi.getVisualOrder(levels);
		// the one before that shows
		var previous = -1;
		for (place in 0...order.length)
		{
			var index = order[place], atom = first + index;
			var style = paragraph.styles[paragraph.atomStyles[atom]];
			var width = line.widths[index], left = 0.0, right = 0.0;
			// what is added goes to both sides, but kerning is no part of this middle
			var kerning = __getKerning(line, atom, true);
			var center = paragraph.atomCenters[atom] + kerning + (width - paragraph.atomWidths[atom] - kerning - __getKerning(line, atom, false)) / 2;
			if (atom < contentEnd && !__isJoined(line, atom))
			{
				// and the one after
				var next = -1;
				for (i in place + 1...order.length)
				{
					next = first + order[i];
					if (next >= contentEnd) next = -1;
					if (next == -1 || !__isJoined(line, next)) break;
					next = -1;
				}

				if (previous != -1 && !__isTab(atom) && !__isTab(previous) && !paragraph.atomLigates[previous > atom ? previous : atom])
				{
					left = __getAtomTracking(atom, true);
					if (atom > line.lastTab && !__isFixed(atom)) left += __toEmUnits(line.letterSpacing * style.size, style.size);
				}
				if (next != -1 && !__isTab(atom) && !__isTab(next) && !paragraph.atomLigates[next > atom ? next : atom])
				{
					right = __getAtomTracking(atom, false);
					if (atom > line.lastTab && !__isFixed(atom)) right += __toEmUnits(line.letterSpacing * style.size, style.size);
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
				if (style.graphic || style.size <= size || __isJoined(line, atom)) continue;
				face = paragraph.getFace(atom);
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

	/** The soft hyphen at the end that shows, or -1. **/
	public var hyphenAtom:Int = -1;

	public var lastTab:Int = -1;

	/** What each atom has on its left within its width, or `null` for nothing. **/
	public var lefts:Array<Float>;

	/** What moves the letters of a justified line apart, on each side of a letter and as a part of its size. **/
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
		// what takes no room is not found
		if (token == null || token.length == 0 || paragraph.atomWidths[atom] == 0) return false;
		var begin = paragraph.atomBegins[atom];
		for (i in 0...token.length)
		{
			if (paragraph.units[begin + i] != token[i]) return false;
		}
		return true;
	}
}
#end

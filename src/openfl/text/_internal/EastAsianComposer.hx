package openfl.text._internal;

#if !flash
import openfl.text._internal.TextComposer;

/**
	Makes lines as EastAsianJustifier does in Flash: brackets, commas and full stops
	give up their empty half at the ends of a line, those within it give way to have one
	more letter on the line, and what is left goes between the ideographs.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class EastAsianComposer extends TextComposer
{
	public static inline var PUSH_OUT:Int = 0;
	public static inline var PUSH_IN:Int = 1;
	public static inline var LEAST_ADJUSTMENT:Int = 2;

	// What stands on a line, as far as the space around it goes
	private static inline var HIDDEN:Int = -1; // does not show, so that what stands on both sides of it is side by side
	private static inline var LETTER:Int = 0; // of a script that is no ideograph's, and half as wide
	private static inline var IDEOGRAPH:Int = 1;
	private static inline var SMALL_KANA:Int = 2; // and what else may not begin a line, but is as wide as an ideograph
	private static inline var DIGIT:Int = 3; // as wide as an ideograph, and so are the currencies before and the units after it
	private static inline var PREFIX:Int = 4;
	private static inline var POSTFIX:Int = 5;
	private static inline var DASH:Int = 6;
	private static inline var EXCLAMATION:Int = 7;
	private static inline var OPENING:Int = 8;
	private static inline var CLOSING:Int = 9;
	private static inline var FULL_STOP:Int = 10;
	private static inline var COMMA:Int = 11;
	private static inline var MIDDLE_DOT:Int = 12; // and colons and hyphens, which are in the middle of their square
	private static inline var WAVE_DASH:Int = 13;
	private static inline var WIDE_SPACE:Int = 14;
	private static inline var SPACE:Int = 15;
	private static inline var OBJECT:Int = 16; // a graphic, which nothing moves away from, and a soft hyphen that is no part of a letter

	/** What to do with a mark that may not start a line and has no room on the one before. **/
	public var style:Int = PUSH_IN;

	/** Whether wide spaces at the end of a line take part in its width. **/
	public var trailingSpaces:Bool = false;

	// of the atoms from the first of the line on, as far as they were asked for, or `null` for a line as SpaceJustifier makes it
	private var __kinds:Array<Int>;

	public function new()
	{
		super();
	}

	// Under an EastAsianJustifier the spaces of a width of their own have tracking too
	private override function __isFixed(atom:Int):Bool
	{
		return false;
	}

	private override function __findEnd(line:ComposedLine, fitSomething:Bool):Bool
	{
		if (!__findNaturalEnd(line, fitSomething)) return false;
		var last = line.endAtom - 1;
		if (__kinds != null && last + 1 < __paragraph.atomCount && !line.mandatory && !line.emergency
			&& __paragraph.styles[__paragraph.atomStyles[last]].breaks == TextStyle.BREAK_AUTO)
		{
			// Flash does not look whether there is room for the hyphen
			line.hyphenAtom = __findHyphen(last);
		}
		return true;
	}

	private function __findNaturalEnd(line:ComposedLine, fitSomething:Bool):Bool
	{
		var paragraph = __paragraph, first = __first, count = paragraph.atomCount;

		__kinds = [];
		var room = __width + TextComposer.TOLERANCE;
		var pen = 0.0, lastBreak = -1, atom = first;
		while (atom < count)
		{
			if (paragraph.isMandatoryBreak(atom))
			{
				line.endAtom = atom + 1;
				line.mandatory = true;
				return true;
			}
			// the rules for these are SpaceJustifier's
			if (__isOther(atom)) return __findEndAsOthers(line, fitSomething);

			pen += __getNaturalWidth(atom);
			if (!__hangs(atom) && __getKind(atom) != HIDDEN && pen - __getEndCut(atom + 1) > room)
			{
				while (paragraph.atomLigates[atom] && atom > first) atom--;
				if (lastBreak > first)
				{
					var longer = __findLonger(atom, lastBreak);
					line.endAtom = longer != -1 ? longer : lastBreak;
					line.mandatory = paragraph.isMandatoryBreak(line.endAtom - 1);
				}
				else if (atom > first)
				{
					var longer = __findLonger(atom, -1);
					line.endAtom = longer != -1 ? longer : atom;
					line.emergency = longer == -1;
					line.mandatory = paragraph.isMandatoryBreak(line.endAtom - 1);
				}
				else if (fitSomething)
				{
					while (atom + 1 < count && (paragraph.atomLigates[atom + 1] || paragraph.atomJoins[atom + 1]))
					{
						atom++;
						if (__isOther(atom)) return __findEndAsOthers(line, fitSomething);
					}
					line.endAtom = atom + 1;
					line.emergency = true;
					// the spaces after it go with it if the line may end after them
					do
					{
						atom++;
						if (atom == count || __canBreakAfter(atom - 1))
						{
							line.endAtom = atom;
							line.emergency = false;
							break;
						}
					}
					while (__hangs(atom));
				}
				else
				{
					return false;
				}
				return true;
			}

			if (atom + 1 < count && __canBreakAfter(atom)) lastBreak = atom + 1;
			atom++;
		}

		line.endAtom = count;
		return true;
	}

	private function __findEndAsOthers(line:ComposedLine, fitSomething:Bool):Bool
	{
		__kinds = null;
		return super.__findEnd(line, fitSomething);
	}

	// Where the line ends if its marks give way for more text than fits, or -1 if they don't
	private function __findLonger(atom:Int, lastBreak:Int):Int
	{
		if (justification == TextComposer.UNJUSTIFIED || style == PUSH_OUT) return -1;

		var count = __paragraph.atomCount, end = atom + 1;
		while (end < count && !__canBreakAfter(end - 1)) end++;
		for (i in atom...end) if (__isOther(i)) return -1;

		// only for what is kept together by a mark that may not start a line, or not end one. A space after it is enough for Flash not to
		if (style == PUSH_IN && !__mayNotBegin(__getKind(__getLast(end))))
		{
			if (__getKind(lastBreak == -1 ? atom : lastBreak) != OPENING) return -1;
		}

		var stops = 0.0, commas = 0.0, last = __getLast(__getContentEnd(end));
		for (i in __first...last)
		{
			stops += __getScriptSpace(i) / 2;
			// middle dots give way too, but no line gets longer for what they give
			switch (__getKind(i))
			{
				case FULL_STOP: stops += __getShrink(i, last);
				case COMMA: commas += __getShrink(i, last);
				default:
			}
		}
		var over = __getLineWidth(end) - __width;
		if (over > stops + commas + TextComposer.TOLERANCE) return -1;
		if (style == PUSH_IN) return end;

		// Flash compares the part of what the letters may move apart with the part of what the full stops may give.
		// Commas give only where the letters would have to move further than they may
		var shorter = lastBreak == -1 ? atom : lastBreak;
		var most = 0.0, extra = __width - __getLineWidth(shorter);
		for (i in __first...__getLast(__getContentEnd(shorter))) most += __getStretch(i);
		if (extra > most + TextComposer.TOLERANCE) return end;
		return over * most < extra * stops ? end : -1;
	}

	private inline function __isOther(atom:Int):Bool
	{
		return __paragraph.atomKinds[atom] == TextParagraph.TAB;
	}

	private function __getContentEnd(end:Int):Int
	{
		var last = __getLast(end);
		while (last >= __first && __hangs(last))
		{
			end = last;
			last = __getLast(end);
		}
		return end;
	}

	private function __getLineWidth(end:Int):Float
	{
		var width = 0.0;
		end = __getContentEnd(end);
		for (atom in __first...end) width += __getNaturalWidth(atom);
		return width - __getEndCut(end);
	}

	// Whether an atom at the end of a line stands outside of it
	private inline function __hangs(atom:Int):Bool
	{
		return __paragraph.isWhite(atom) && !(trailingSpaces && __paragraph.units[__paragraph.atomBegins[atom]] == 0x3000);
	}

	// How wide an atom is on the line, with the space between it and the one before
	private function __getNaturalWidth(atom:Int):Float
	{
		var width = __paragraph.atomWidths[atom] + __getNextKerning(atom) + __getPadding(atom);
		if (atom > __first) width += __getTracking(atom - 1, atom);
		if (__getKind(atom) == HIDDEN) return width;
		var last = __getLast(atom);
		return last < __first ? width - __getBeginCut(atom) : width + __getScriptSpace(last) - __getRightCut(last) - __getLeftCut(atom);
	}

	// An opening bracket that begins a line leaves out its empty half
	private function __getBeginCut(atom:Int):Float
	{
		return switch (__getKind(atom))
		{
			case OPENING: __getSize(atom) / 2;
			case MIDDLE_DOT: __getSize(atom) / 4;
			default: 0;
		}
	}

	// And a mark that ends one does
	private function __getEndCut(end:Int):Float
	{
		var atom = __getLast(end);
		return atom < __first ? 0 : switch (__getKind(atom))
		{
			case CLOSING, FULL_STOP, COMMA: __getSize(atom) / 2;
			case MIDDLE_DOT: __getSize(atom) / 4;
			default: 0;
		}
	}

	// Of two marks in a row only one keeps its empty half. This is what the first gives up on its right
	private function __getRightCut(atom:Int):Float
	{
		var next = __getKind(__getNext(atom));
		return switch (__getKind(atom))
		{
			case CLOSING if (next >= CLOSING): __getSize(atom) / 2;
			case COMMA if (next >= OPENING): __getSize(atom) / 2;
			case FULL_STOP if (next >= OPENING && next <= MIDDLE_DOT || next >= SPACE): __getSize(atom) / 2;
			case MIDDLE_DOT if (next == MIDDLE_DOT || next >= SPACE): __getSize(atom) / 4;
			default: 0;
		}
	}

	// And this is what the second gives up on its left
	private function __getLeftCut(atom:Int):Float
	{
		var last = __getLast(atom);
		if (last < __first) return 0;
		var previous = __getKind(last);
		return switch (__getKind(atom))
		{
			case OPENING:
				switch (previous)
				{
					case OPENING, CLOSING, MIDDLE_DOT, EXCLAMATION, WAVE_DASH, WIDE_SPACE, SPACE, OBJECT: __getSize(atom) / 2;
					default: 0;
				}
			case MIDDLE_DOT if (previous == COMMA || previous == FULL_STOP || previous >= SPACE): __getSize(atom) / 4;
			default: 0;
		}
	}

	// A mark of a font whose marks are no wider than they look gets the empty half of its square beside it
	private function __getPadding(atom:Int):Float
	{
		return switch (__getKind(atom))
		{
			case OPENING, CLOSING, FULL_STOP, COMMA, MIDDLE_DOT if (__paragraph.atomWidths[atom] < __getSize(atom) * 0.75): __getSize(atom) / 2;
			default: 0;
		}
	}

	private inline function __getSize(atom:Int):Float
	{
		return __paragraph.styles[__paragraph.atomStyles[atom]].size;
	}

	// A quarter of an em stands between an ideograph and a letter of another script
	private function __getScriptSpace(atom:Int):Float
	{
		var following = __getNext(atom), kind = __getKind(atom), next = __getKind(following);
		if (kind == EXCLAMATION && next == OPENING) return __getSize(atom) / 4;
		if (next == LETTER)
		{
			switch (kind)
			{
				case IDEOGRAPH, SMALL_KANA, POSTFIX, EXCLAMATION:
					return __getSize(atom) / 4;
				default:
			}
		}
		else if (kind == LETTER)
		{
			switch (next)
			{
				case IDEOGRAPH, SMALL_KANA, DIGIT, PREFIX, EXCLAMATION:
					return __getSize(following) / 4;
				default:
			}
		}
		return 0;
	}

	// How much an atom may move away from the next one before all have to
	private function __getStretch(atom:Int):Float
	{
		var following = __getNext(atom), kind = __getKind(atom), next = __getKind(following);
		var em = __getSize(atom);

		return switch (kind)
		{
			case SPACE: next == OBJECT ? 0 : em / 2;
			case LETTER:
				switch (next)
				{
					case IDEOGRAPH, SMALL_KANA, DIGIT, PREFIX, EXCLAMATION: __getSize(following) / 4;
					case POSTFIX: __getSize(following);
					default: 0;
				}
			case HIDDEN, CLOSING, FULL_STOP, COMMA, MIDDLE_DOT, OBJECT: 0;
			default:
				switch (next)
				{
					case IDEOGRAPH, DIGIT, PREFIX, POSTFIX: em;
					case DASH: kind == DASH ? 0 : em;
					case SMALL_KANA: kind == EXCLAMATION || kind == OPENING || kind == WAVE_DASH || kind == WIDE_SPACE ? 0 : em;
					case CLOSING: kind == IDEOGRAPH ? em : 0;
					case LETTER:
						switch (kind)
						{
							case DIGIT: em / 2;
							case IDEOGRAPH, SMALL_KANA, POSTFIX, EXCLAMATION: em / 4;
							default: 0;
						}
					default: 0;
				}
		}
	}

	// The size that the space between an atom and the next one goes by
	private function __getStretchSize(atom:Int):Float
	{
		return __getSize(__getKind(atom) == LETTER ? __getNext(atom) : atom);
	}

	// Whether the space after an atom may take what is left where there is no other on the line that may
	private function __isLastResort(atom:Int):Bool
	{
		var kind = __getKind(atom), next = __getKind(__getNext(atom));
		if (next >= WIDE_SPACE) return next == WIDE_SPACE && kind == FULL_STOP;

		return switch (kind)
		{
			case HIDDEN, SPACE, OBJECT: false;
			case MIDDLE_DOT: true;
			case CLOSING: next < CLOSING || next == MIDDLE_DOT;
			case FULL_STOP: next < CLOSING || next == WAVE_DASH;
			case COMMA: next < CLOSING;
			case OPENING, WAVE_DASH, WIDE_SPACE: next == MIDDLE_DOT;
			default: next == OPENING || next == MIDDLE_DOT;
		}
	}

	// How much a mark may give up within a line on which `last` is the last one that shows
	private function __getShrink(atom:Int, last:Int):Float
	{
		return switch (__getKind(atom))
		{
			// before a bracket this is the half of the bracket
			case FULL_STOP, COMMA if (atom < last && __getKind(__getNext(atom)) == OPENING): __getSize(__getNext(atom)) / 2;
			case FULL_STOP, COMMA if (atom < last && __getRightCut(atom) == 0): __getSize(atom) / 2;
			case MIDDLE_DOT: (__getLast(atom) < __first || __getLeftCut(atom) > 0 ? 0 : __getSize(atom) / 4) + (atom == last || __getRightCut(atom) > 0 ? 0 : __getSize(atom) / 4);
			default: 0;
		}
	}

	private static function __mayNotBegin(kind:Int):Bool
	{
		return switch (kind)
		{
			case SMALL_KANA, POSTFIX, DASH, EXCLAMATION, CLOSING, FULL_STOP, COMMA, MIDDLE_DOT, WAVE_DASH: true;
			default: false;
		}
	}

	private override function __measure(line:ComposedLine):Void
	{
		if (__kinds == null)
		{
			super.__measure(line);
			return;
		}

		var paragraph = __paragraph, first = __first, end = line.endAtom;
		var contentEnd = __getContentEnd(end);
		line.contentEnd = contentEnd;

		var widths = [
			for (atom in first...end) paragraph.atomWidths[atom] + __getKerning(line, atom, true) + __getKerning(line, atom, false)
		];
		if (line.hyphenAtom != -1) widths[line.hyphenAtom - first] = paragraph.getHyphenWidth(line.hyphenAtom);
		var lefts = [for (width in widths) 0.0];
		line.widths = widths;
		line.lefts = lefts;
		if (contentEnd == first) return;

		var natural = 0.0, last = __getLast(contentEnd);
		for (atom in first...contentEnd)
		{
			var padding = __getPadding(atom);
			widths[atom - first] += padding;
			switch (__getKind(atom))
			{
				case OPENING: lefts[atom - first] += padding;
				case MIDDLE_DOT: lefts[atom - first] += padding / 2;
				default:
			}
			if (atom + 1 < contentEnd) natural += __getTracking(atom, atom + 1, atom + 1 == line.hyphenAtom);
			if (atom < last && __getKind(atom) != HIDDEN)
			{
				var next = __getNext(atom), cut = __getLeftCut(next);
				__widen(atom, __getScriptSpace(atom), widths, lefts);
				widths[atom - first] -= __getRightCut(atom);
				widths[next - first] -= cut;
				lefts[next - first] -= cut;
			}
		}
		if (last >= first)
		{
			var begin = __getNext(first - 1), cut = __getBeginCut(begin);
			widths[begin - first] -= cut;
			lefts[begin - first] -= cut;
			widths[last - first] -= __getEndCut(contentEnd);
		}
		for (atom in first...contentEnd) natural += widths[atom - first];

		var isLast = end == paragraph.atomCount;
		var justified = switch (justification)
		{
			case TextComposer.ALL_BUT_LAST: !isLast;
			case TextComposer.ALL_INCLUDING_LAST: true;
			case TextComposer.ALL_BUT_MANDATORY_BREAK: !isLast && !line.mandatory;
			default: false;
		}
		if (line.hyphenAtom == -1) natural += __getLastKerning(line);
		line.unjustifiedWidth = natural;
		var extra = __width - natural;
		if (justified ? Math.abs(extra) > TextComposer.TOLERANCE : extra < -TextComposer.TOLERANCE)
		{
			extra = extra > 0 ? __stretch(extra, contentEnd, widths, lefts) : -__squeeze(-extra, contentEnd, widths, lefts);
		}
		line.textWidth = __width - extra;
	}

	// Puts space between an atom and the next one: on the left of what stands in the middle of its square
	// or at its end, and of ideographs after letters
	private function __widen(atom:Int, space:Float, widths:Array<Float>, lefts:Array<Float>):Void
	{
		var next = __getNext(atom), kind = __getKind(atom);
		var onNext = switch (__getKind(next))
		{
			case MIDDLE_DOT: kind != SPACE;
			case OPENING: kind != SPACE && kind != CLOSING && kind != EXCLAMATION && kind != MIDDLE_DOT;
			case IDEOGRAPH, SMALL_KANA, DIGIT: kind == LETTER;
			default: false;
		}
		if (onNext)
		{
			widths[next - __first] += space;
			lefts[next - __first] += space;
		}
		else
		{
			widths[atom - __first] += space;
		}
	}

	// Gives the space to the letters as far as they may move apart, then the same part of the rest to them and the full
	// stops, or to the other marks if there is nothing else. Returns what is left
	private function __stretch(extra:Float, contentEnd:Int, widths:Array<Float>, lefts:Array<Float>):Float
	{
		var most = 0.0, places = [], shared = [], dots = [], others = [];
		for (atom in __first...__getLast(contentEnd))
		{
			var stretch = __getStretch(atom), kind = __getKind(atom);
			if (stretch > 0)
			{
				most += stretch;
				places.push(atom);
			}
			if (__isLastResort(atom)) (kind == FULL_STOP ? shared : kind == MIDDLE_DOT || __getKind(__getNext(atom)) == MIDDLE_DOT ? dots : others).push(atom);
			else if (stretch > 0) shared.push(atom);
		}

		var part = most == 0 ? 0 : Math.min(1, extra / most);
		for (atom in places) __widen(atom, __getStretch(atom) * part, widths, lefts);
		extra -= most;
		if (extra <= TextComposer.TOLERANCE) return 0;

		if (shared.length == 0) shared = dots.length > 0 ? dots : others;
		var sizes = 0.0;
		for (atom in shared) sizes += __getStretchSize(atom);
		for (atom in shared) __widen(atom, extra * __getStretchSize(atom) / sizes, widths, lefts);
		return shared.length == 0 ? extra : 0;
	}

	// Takes the space from the full stops and from beside the letters first, then from the middle dots and the commas.
	// Returns what is left
	private function __squeeze(extra:Float, contentEnd:Int, widths:Array<Float>, lefts:Array<Float>):Float
	{
		var last = __getLast(contentEnd);
		for (kind in [FULL_STOP, MIDDLE_DOT, COMMA])
		{
			var most = 0.0;
			for (atom in __first...last + 1)
			{
				if (__getKind(atom) == kind) most += __getShrink(atom, last);
				if (kind == FULL_STOP && atom < last) most += __getScriptSpace(atom) / 2;
			}
			if (most == 0) continue;

			var part = Math.min(1, extra / most);
			for (atom in __first...last + 1)
			{
				var index = atom - __first;
				if (kind == FULL_STOP && atom < last) __widen(atom, -__getScriptSpace(atom) / 2 * part, widths, lefts);
				if (__getKind(atom) != kind) continue;

				var shrink = __getShrink(atom, last) * part;
				var next = __getNext(atom);
				if (kind != MIDDLE_DOT && atom < last && __getKind(next) == OPENING)
				{
					widths[next - __first] -= shrink;
					lefts[next - __first] -= shrink;
					continue;
				}
				widths[index] -= shrink;
				if (kind == MIDDLE_DOT && __getLast(atom) >= __first && __getLeftCut(atom) == 0) lefts[index] -= __getSize(atom) / 4 * part;
			}
			extra -= most;
			if (extra <= TextComposer.TOLERANCE) return 0;
		}
		return extra;
	}

	// The next atom that shows, or the end of the text, and the one before, which is before the line if there is none on it
	private function __getNext(atom:Int):Int
	{
		do atom++ while (atom < __paragraph.atomCount && __getKind(atom) == HIDDEN);
		return atom;
	}

	private function __getLast(atom:Int):Int
	{
		do atom-- while (atom >= __first && __getKind(atom) == HIDDEN);
		return atom;
	}

	private function __getKind(atom:Int):Int
	{
		var index = atom - __first;
		while (__kinds.length <= index) __kinds.push(__findKind(__first + __kinds.length));
		return __kinds[index];
	}

	private function __findKind(atom:Int):Int
	{
		var unit = __paragraph.units[__paragraph.atomBegins[atom]];
		if (__paragraph.atomKinds[atom] == TextParagraph.SPACE || __paragraph.atomKinds[atom] == TextParagraph.LINE_END) return SPACE;
		switch (__paragraph.atomKinds[atom])
		{
			case TextParagraph.GRAPHIC: return OBJECT;
			case TextParagraph.SOFT_HYPHEN: return __paragraph.atomJoins[atom] ? HIDDEN : OBJECT;
			default:
		}
		// one that is no part of the letter before it counts as an ideograph, if one without a width
		if (atom < __paragraph.atomCount && __paragraph.isInvisibleAtom(atom)) return __paragraph.atomJoins[atom] || unit == 0x200B ? HIDDEN : IDEOGRAPH;
		if (unit != 0x3000 && __isOtherSpace(atom)) return SPACE;

		return switch (unit)
		{
			case 0x2018, 0x201C, 0x3008, 0x300A, 0x300C, 0x300E, 0x3010, 0x3014, 0x3016, 0x3018, 0x301A, 0x301D, 0xFF08, 0xFF3B, 0xFF5B, 0xFF5F: OPENING;
			case 0x2019, 0x201D, 0x3009, 0x300B, 0x300D, 0x300F, 0x3011, 0x3015, 0x3017, 0x3019, 0x301B, 0x301E, 0x301F, 0xFF09, 0xFF3D, 0xFF5D, 0xFF60: CLOSING;
			case 0x3002, 0xFF0E: FULL_STOP;
			case 0x3001, 0xFF0C: COMMA;
			case 0x2010, 0x30FB, 0xFF1A, 0xFF1B: MIDDLE_DOT;
			case 0xFF01, 0xFF1F: EXCLAMATION;
			case 0x2014, 0x2015, 0x2025, 0x2026: DASH;
			case 0x301C: WAVE_DASH;
			case 0x3000: WIDE_SPACE;
			case 0xFF04, 0xFFE1, 0xFFE5: PREFIX;
			case 0x2103, 0xFF05: POSTFIX;
			case 0x3005, 0x303B, 0x3041, 0x3043, 0x3045, 0x3047, 0x3049, 0x3063, 0x3083, 0x3085, 0x3087, 0x308E, 0x3095, 0x3096, 0x309D, 0x309E,
				0x30A1, 0x30A3, 0x30A5, 0x30A7, 0x30A9, 0x30C3, 0x30E3, 0x30E5, 0x30E7, 0x30EE, 0x30F5, 0x30F6, 0x30FC, 0x30FD, 0x30FE, 0xFF5E: SMALL_KANA;
			default:
				if (unit >= 0xFF10 && unit <= 0xFF19) DIGIT;
				else if (unit < 0x2100 || unit >= 0x2C00 && unit < 0x2E80 || unit >= 0xFF61 && unit <= 0xFF65) LETTER;
				else IDEOGRAPH;
		}
	}
}
#end

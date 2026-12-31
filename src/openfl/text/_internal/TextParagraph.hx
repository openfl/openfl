package openfl.text._internal;

#if !flash
import openfl.text._internal.TextShaper;

/**
	Text with its styles, cut into atoms and shaped, from which lines of any
	width can be made.

	An atom is what a caret can't stand in: a character with its marks, both
	halves of a surrogate pair, a graphic. Atoms are numbered in the order of the
	text. Where they stand on a line is only known when the line is made.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextParagraph
{
	public static inline var TEXT:Int = 0;

	/** U+0020, which gives way in a justified line. **/
	public static inline var SPACE:Int = 1;

	/** Another space that a line can end with. **/
	public static inline var WHITE:Int = 2;

	public static inline var TAB:Int = 3;
	public static inline var LINE_END:Int = 4;
	public static inline var GRAPHIC:Int = 5;
	public static inline var SOFT_HYPHEN:Int = 6;

	// The first and the last capital of a row, and how far their small letters are from them. The first row that has a letter
	// counts, so the ones at the end are only for letters that share their capital, or their small letter, with another
	private static var __CASES:Array<Int> = [
		0x41, 0x5A, 32, 0xC0, 0xD6, 32, 0xD8, 0xDE, 32, // Latin
		0x100, 0x12E, 1, 0x132, 0x136, 1, 0x139, 0x147, 1, 0x14A, 0x176, 1, 0x178, 0x178, -121, 0x179, 0x17D, 1, 0x182, 0x184, 1, 0x187, 0x187, 1,
		0x18B, 0x18B, 1, 0x191, 0x191, 1, 0x198, 0x198, 1, 0x1A0, 0x1A4, 1, 0x1A7, 0x1A7, 1, 0x1AC, 0x1AC, 1, 0x1AF, 0x1AF, 1, 0x1B3, 0x1B5, 1,
		0x1B8, 0x1B8, 1, 0x1BC, 0x1BC, 1, 0x1CD, 0x1DB, 1, 0x1DE, 0x1EE, 1, 0x1F4, 0x1F4, 1, 0x1F8, 0x21E, 1, 0x222, 0x232, 1, 0x246, 0x24E, 1,
		0x1E00, 0x1E94, 1, 0x1EA0, 0x1EFE, 1, 0xFF21, 0xFF3A, 32,
		0x370, 0x372, 1, 0x376, 0x376, 1, 0x386, 0x386, 38, 0x388, 0x38A, 37, 0x38C, 0x38C, 64, 0x38E, 0x38F, 63, 0x391, 0x3A1, 32, 0x3A3, 0x3AB, 32,
		0x3D8, 0x3EE, 1, // Greek
		0x400, 0x40F, 80, 0x410, 0x42F, 32, 0x460, 0x480, 1, 0x48A, 0x4BE, 1, 0x4C0, 0x4C0, 15, 0x4C1, 0x4CD, 1, 0x4D0, 0x52E, 1, // Cyrillic
		0x531, 0x556, 48, // Armenian
		0x49, 0x49, 0xE8, 0x53, 0x53, 0x12C, 0x3A3, 0x3A3, 31, 0x39C, 0x39C, -0x2E7
	];

	public var length(default, null):Int;
	public var level(default, null):Int;
	public var units(default, null):Array<Int>;

	/** Where each style begins, and then where the text ends. **/
	public var styleBegins(default, null):Array<Int>;

	public var styles(default, null):Array<TextStyle>;

	// One of each to an atom, but atomBegins, which has the end of the last one too

	public var atomCount(default, null):Int = 0;
	public var atomBegins(default, null):Array<Int> = [];

	/** How far the middle of an atom is from its left edge. **/
	public var atomCenters(default, null):Array<Float> = [];

	/**
		Whether an atom goes with the one before it: a character that does not show. For the two around it, it is as if it
		were not there.
	**/
	public var atomJoins(default, null):Array<Bool> = [];

	/** Whether an atom has its glyph in common with the one before it, as the second letter of a ligature. No line ends between the two. **/
	public var atomLigates(default, null):Array<Bool> = [];

	/** How much an atom and the next one of the text are moved apart, which is no part of their widths. An atom that joins has the same as the one before it. **/
	public var atomKernings(default, null):Array<Float> = [];

	public var atomKinds(default, null):Array<Int> = [];
	public var atomLevels(default, null):Array<Int> = [];
	public var atomStyles(default, null):Array<Int> = [];

	/** The width with kerning, but without what a line adds: tracking, tabs and justification. **/
	public var atomWidths(default, null):Array<Float> = [];

	/** The first of an atom's glyphs, up to that of the next atom. **/
	public var atomGlyphs(default, null):Array<Int> = [];

	// One of each to a glyph, in pixels from the left edge of its atom, on the baseline

	public var glyphs(default, null):Array<Int> = [];
	public var glyphFaces(default, null):Array<TextFace> = [];
	public var glyphXs(default, null):Array<Float> = [];
	public var glyphYs(default, null):Array<Float> = [];

	/** The text as it shows, which differs from `units` where a style changes the case of its letters. **/
	public var shownUnits(default, null):Array<Int>;

	/**
		@param styleBegins Where each of the styles begins, from 0 up.
		@param level The level of the paragraph: even for left to right.
	**/
	public function new(units:Array<Int>, styles:Array<TextStyle>, styleBegins:Array<Int>, level:Int = 0)
	{
		this.units = units;
		this.styles = styles;
		this.styleBegins = styleBegins.concat([units.length]);
		this.level = level;
		length = units.length;

		shownUnits = __applyCases();
		__makeAtoms();
		__makeRuns();
	}

	/** The atom that the character at an index is part of. **/
	public function getAtomAt(index:Int):Int
	{
		var low = 0, high = atomCount - 1;
		while (low < high)
		{
			var middle = (low + high + 1) >> 1;
			if (atomBegins[middle] <= index) low = middle;
			else
				high = middle - 1;
		}
		return low;
	}

	/** How wide the hyphen is that a soft hyphen is drawn as where a line ends with it. **/
	public function getHyphenWidth(atom:Int):Float
	{
		return getAdvance(styles[atomStyles[atom]], 0x2D);
	}

	/** Whether an atom only shows where something follows it on the line. **/
	public inline function isWhite(atom:Int):Bool
	{
		return atomKinds[atom] == SPACE || atomKinds[atom] == WHITE || atomKinds[atom] == LINE_END || isNoBreakSpace(atom);
	}

	/** Whether an atom is a space that keeps what stands on both sides of it on one line. A TextField knows only one of them. **/
	public function isNoBreakSpace(atom:Int):Bool
	{
		var unit = units[atomBegins[atom]];
		return unit == 0xA0 || ((unit == 0x2007 || unit == 0x202F) && !styles[atomStyles[atom]].field);
	}

	/** Whether an atom does not show and takes the level of the paragraph at the end of a line. Soft hyphens and the marks of a direction do not. **/
	public function isIgnored(atom:Int):Bool
	{
		var unit = units[atomBegins[atom]];
		return isInvisible(unit) && unit != 0xAD && unit != 0x200E && unit != 0x200F && unit != 0x61C;
	}

	// The text with the letters that its styles show in place of its own
	private function __applyCases():Array<Int>
	{
		var result = units;
		for (i in 0...styles.length)
		{
			if (styles[i].field && !styles[i].graphic)
			{
				// a TextField shows a soft hyphen wherever it stands
				for (j in styleBegins[i]...styleBegins[i + 1])
				{
					if (units[j] != 0xAD) continue;
					if (result == units) result = units.copy();
					result[j] = 0x2D;
				}
			}
			if (styles[i].letterCase == 0 || styles[i].graphic) continue;
			if (result == units) result = units.copy();
			for (j in styleBegins[i]...styleBegins[i + 1]) result[j] = __toCase(units[j], styles[i].letterCase > 0);
		}
		return result;
	}

	private function __makeAtoms():Void
	{
		// a line end in the text is one more neutral character to Flash, and does not start the levels again
		var levels = TextBidi.getLevels(units, 0, length, level);
		var style = 0, i = 0;
		while (i < length)
		{
			while (i >= styleBegins[style + 1]) style++;

			var styleEnd = styleBegins[style + 1];
			var codePoint = TextUnicode.getCodePoint(units, i);
			var kind = TEXT, next = i + (codePoint >= 0x10000 ? 2 : 1);

			if (styles[style].graphic) kind = GRAPHIC;
			else if (codePoint == 0x20) kind = SPACE;
			else if (codePoint == 0x09) kind = TAB;
			else if (codePoint == 0xAD && !styles[style].field) kind = SOFT_HYPHEN;
			else if (__isLineEnd(codePoint)) kind = LINE_END;
			else if (styles[style].field)
			{
				// of the other spaces only the no-break space goes past the end of a line in a TextField
				if (codePoint == 0xA0 || codePoint == 0x1680 || codePoint == 0x3000) kind = WHITE;
			}
			else if (TextUnicode.isSpace(codePoint)) kind = WHITE;

			// to a TextField a mark is one more letter, and each of its paragraphs has only one line end
			if (!styles[style].field)
			{
				while (next < styleEnd && !TextBreaks.isAtomStart(units, next)) next++;
			}

			atomBegins.push(i);
			atomKinds.push(kind);
			atomJoins.push(false);
			atomLigates.push(false);
			atomKernings.push(0);
			atomLevels.push(levels[i]);
			atomStyles.push(style);
			i = next;
		}
		atomCount = atomBegins.length;
		atomBegins.push(length);
	}

	/** The font that an atom is drawn with, which is another one than that of its style where that lacks the character. **/
	public function getFace(atom:Int):TextFace
	{
		var glyph = atomGlyphs[atom];
		return glyph < atomGlyphs[atom + 1] ? glyphFaces[glyph] : styles[atomStyles[atom]].face;
	}

	/**
		Whether a line has to end after an atom. In text that breaks anywhere or nowhere a line end
		is but a space for Flash.
	**/
	public function isMandatoryBreak(atom:Int):Bool
	{
		if (atomKinds[atom] != LINE_END) return false;
		var breaks = styles[atomStyles[atom]].breaks;
		return breaks != TextStyle.BREAK_ANY && breaks != TextStyle.BREAK_NONE;
	}

	/** Whether a character takes no room in Flash, whatever the font has for it: soft hyphens, and what only tells how text is to be laid out. **/
	public static function isInvisible(codePoint:Int):Bool
	{
		if (codePoint < 0xAD) return codePoint < 0x09 || (codePoint > 0x0D && codePoint < 0x20);
		return codePoint == 0xAD || codePoint == 0x61C || codePoint == 0x180E || codePoint == 0x200B || codePoint == 0x200E || codePoint == 0x200F
			|| (codePoint >= 0x202A && codePoint <= 0x202E) || (codePoint >= 0x2060 && codePoint <= 0x206F) || codePoint == 0xFEFF;
	}

	/** Whether an atom is a character that does not show. A TextField shows its soft hyphens. **/
	public function isInvisibleAtom(atom:Int):Bool
	{
		var codePoint = TextUnicode.getCodePoint(units, atomBegins[atom]);
		return isInvisible(codePoint) && !(codePoint == 0xAD && styles[atomStyles[atom]].field);
	}

	private static inline function __isLineEnd(unit:Int):Bool
	{
		return (unit >= 0x0A && unit <= 0x0D) || unit == 0x85 || unit == 0x2028 || unit == 0x2029;
	}

	// Finds what can be shaped together: atoms of one style, level, script and font
	private function __makeRuns():Void
	{
		var atom = 0;
		while (atom < atomCount)
		{
			var kind = atomKinds[atom], style = styles[atomStyles[atom]];
			if (kind == GRAPHIC)
			{
				__addEmpty(style.width);
				atom++;
				continue;
			}
			if (kind == TAB || kind == LINE_END)
			{
				// a line end is as wide as a space, but for the vertical tab and the form feed
				var unit = units[atomBegins[atom]];
				__addEmpty(kind == TAB || unit == 0x0B || unit == 0x0C ? 0 : getAdvance(style, 0x20));
				atom++;
				continue;
			}

			if (style.field && isInvisibleAtom(atom))
			{
				// one more letter to a TextField, if one without a width
				__addEmpty(0);
				atomWidths[atom] = style.trackingRight;
				atom++;
				continue;
			}

			if (isInvisibleAtom(atom))
			{
				atomJoins[atom] = __goesWithLast(atom);
				__addEmpty(0);
				atom++;
				continue;
			}

			var level = atomLevels[atom], script = TextShaper.getScript(TextUnicode.getCodePoint(units, atomBegins[atom]));
			var face = __findFace(style.face, atom);
			var end = atom + 1;
			while (end < atomCount && atomLevels[end] == level && atomKinds[end] != TAB && atomKinds[end] != LINE_END && atomKinds[end] != GRAPHIC)
			{
				var nextStyle = styles[atomStyles[end]];
				if (isInvisibleAtom(end))
				{
					// the letters around it are kerned and joined if it allows that, whatever font and size it has
					if (style.field || !__goesWithLast(end) || !__hasSameFeatures(nextStyle, style)) break;
					atomJoins[end] = true;
				}
				else
				{
					if (!__isAlike(nextStyle, style) || __findFace(style.face, end) != face) break;
					var next = TextShaper.getScript(TextUnicode.getCodePoint(units, atomBegins[end]));
					if (next != -1)
					{
						if (script != -1 && next != script) break;
						script = next;
					}
				}
				end++;
			}

			__shapeRun(atom, end, face, style, level & 1 == 1);
			atom = end;
		}
		atomGlyphs.push(glyphs.length);
	}

	// Whether an atom that does not show is a part of the one before it, also of one of another format. It stands alone in text
	// that breaks after every letter, and after a graphic, a line end, and a space or a zero width space if it is none itself
	private function __goesWithLast(atom:Int):Bool
	{
		var last = atom - 1;
		if (last < 0 || atomLevels[last] != atomLevels[atom]) return false;
		var breaks = styles[atomStyles[last]].breaks, kind = atomKinds[last];
		if (breaks == TextStyle.BREAK_ANY || breaks == TextStyle.BREAK_ALL || kind == GRAPHIC || kind == LINE_END) return false;
		return atomKinds[atom] == WHITE || (kind != SPACE && units[atomBegins[last]] != 0x200B);
	}

	// Whether text of the two styles is shaped as if it were of one
	private static function __isAlike(a:TextStyle, b:TextStyle):Bool
	{
		if (a == b) return true;
		if (a.face != b.face || a.size != b.size || a.field != b.field) return false;
		return __hasSameFeatures(a, b);
	}

	private static function __hasSameFeatures(a:TextStyle, b:TextStyle):Bool
	{
		return a.features == b.features || (a.features != null && b.features != null && a.features.join(",") == b.features.join(","));
	}

	private inline function __addEmpty(width:Float):Void
	{
		atomGlyphs.push(glyphs.length);
		atomWidths.push(width);
		atomCenters.push(width / 2);
	}

	private function __findFace(face:TextFace, atom:Int):TextFace
	{
		var codePoint = TextUnicode.getCodePoint(shownUnits, atomBegins[atom]);
		// a TextField with embedded fonts takes no letter from another font
		if (codePoint < 0x80 || (face.embedded && styles[atomStyles[atom]].field)) return face;
		var fallback = face.getFallback(codePoint);
		return fallback == null ? face : fallback;
	}

	private function __shapeRun(firstAtom:Int, endAtom:Int, face:TextFace, style:TextStyle, rightToLeft:Bool):Void
	{
		var begin = atomBegins[firstAtom], end = atomBegins[endAtom];
		var shaped = TextShaper.shape(face, shownUnits, begin, end, rightToLeft, style.features);
		var count = shaped.glyphs.length;
		var advances = __getAdvances(shaped, face, style, begin, end, rightToLeft);
		var scale = style.size / face.unitsPerEM;

		var glyph = 0, atom = firstAtom;
		while (atom < endAtom)
		{
			// the glyphs of this atom, and the atoms after it that have none, being part of a ligature or not shown
			var last = glyph;
			while (last < count && shaped.clusters[last] < atomBegins[atom + 1]) last++;
			var after = atom;
			while (after < endAtom && (last >= count || shaped.clusters[last] >= atomBegins[after + 1])) after++;

			var width = 0.0, kerning = 0.0, isMissing = false;
			for (i in glyph...last)
			{
				if (style.field && face.embedded && TextShaper.isMissing(face, shaped, i, units))
				{
					isMissing = true;
					continue;
				}
				// a TextField does not kern, and its advances are without it. Wide spaces that a font lacks are other ones made wider
				var part = style.field || atomKinds[atom] == WHITE ? 0 : shaped.kernings[i] * scale;
				width += advances[i] - part;
				kerning += part;
			}
			var share = 0;
			for (i in atom...after)
			{
				if (i > atom && __isWithoutShare(i)) continue;
				share++;
				if (share > 1) for (j in atom + 1...i + 1) atomLigates[j] = true;
			}
			if (!style.field) width = toUnits(width);

			atomGlyphs.push(glyphs.length);
			var pen = rightToLeft ? -width * (share - 1) / share : 0;
			for (i in glyph...last)
			{
				// from the left, which in right to left text is from the last one
				var g = rightToLeft ? last - 1 - (i - glyph) : i;
				if (style.field && face.embedded && TextShaper.isMissing(face, shaped, g, units)) continue;
				glyphs.push(shaped.glyphs[g]);
				glyphFaces.push(face);
				glyphXs.push(pen + shaped.xOffsets[g] * scale);
				glyphYs.push(-shaped.yOffsets[g] * scale);
				pen += advances[g];
			}
			for (i in atom...after)
			{
				if (i > atom) atomGlyphs.push(glyphs.length);
				if (i > atom && __isWithoutShare(i))
				{
					atomWidths.push(atomJoins[i] ? 0 : style.trackingRight);
					atomCenters.push(0);
					continue;
				}
				// in a TextField the space that a format adds after a letter is a part of it. The formats of a run may differ in that
				atomWidths.push(width / share + (style.field && !isMissing ? styles[atomStyles[i]].trackingRight : 0));
				atomCenters.push(width / share / 2);
			}
			// Kerning is told for the left one of two letters, which in right to left text is the second
			__setKerning(rightToLeft ? atom : after, kerning);

			glyph = last;
			atom = after;
		}
	}

	// Whether an atom has none of the width of the letter before it that it is drawn with: what does not show, and a mark
	private function __isWithoutShare(atom:Int):Bool
	{
		return atomJoins[atom] || TextUnicode.isMark(TextUnicode.getCodePoint(units, atomBegins[atom]));
	}

	// Sets the kerning of an atom with the one before it that shows, for all that stands between them too
	private function __setKerning(atom:Int, kerning:Float):Void
	{
		while (--atom >= 0)
		{
			atomKernings[atom] = toUnits(kerning / 2) * 2;
			if (!atomJoins[atom]) break;
		}
	}

	private function __getAdvances(shaped:TextGlyphs, face:TextFace, style:TextStyle, begin:Int, end:Int, rightToLeft:Bool):Array<Float>
	{
		var result = [], size = style.size, perEM = face.unitsPerEM, whole = Math.round(size);

		if (style.field)
		{
			if (face.embedded)
			{
				for (i in 0...shaped.glyphs.length) result.push(getFieldAdvance(shaped.advances[i] - shaped.kernings[i], perEM, size));
			}
			else
			{
				for (advance in TextShaper.getHintedAdvances(face, shaped, units, begin, end, rightToLeft, style.features, whole)) result.push(advance);
			}
			return result;
		}

		for (i in 0...shaped.glyphs.length)
		{
			var advance = shaped.advances[i];
			if (!face.embedded && whole > 0 && advance != 0)
			{
				// Flash gives a font of the system whole pixels at the nearest whole size, in the units of the font, and then kerns
				var pixels = face.getWholeAdvance(shaped.glyphs[i], advance - shaped.kernings[i], whole);
				advance = Math.round(pixels * perEM / whole) + shaped.kernings[i];
			}
			result.push(advance * size / perEM);
		}
		return result;
	}

	/** The nearest of the 2048ths of a pixel that TextLine counts in. **/
	public static inline function toUnits(pixels:Float):Float
	{
		return Math.fround(pixels * 2048) / 2048;
	}

	/** The advance of a glyph of an embedded font in a TextField, which has the 20480ths of an em of a SWF and whole twips. **/
	public static inline function getFieldAdvance(advance:Int, unitsPerEM:Int, size:Float):Float
	{
		return Math.floor(Std.int(advance * 20480 / unitsPerEM) * size / 1024 + 0.000001) / 20;
	}

	// The other case of the letters that have one of the same length. Not all of the targets have more than ASCII in their String
	private static function __toCase(unit:Int, isUpper:Bool):Int
	{
		var i = 0;
		while (i < __CASES.length)
		{
			var distance = __CASES[i + 2], capital = isUpper ? unit - distance : unit;
			// where the distance is 1, capitals and small letters take turns
			if (capital >= __CASES[i] && capital <= __CASES[i + 1] && (distance != 1 || (capital - __CASES[i]) & 1 == 0))
			{
				return isUpper ? capital : unit + distance;
			}
			i += 3;
		}
		return unit;
	}

	/** The advance of a character by itself. **/
	public static function getAdvance(style:TextStyle, codePoint:Int):Float
	{
		var paragraph = new TextParagraph([codePoint], [style], [0]);
		return paragraph.atomWidths[0];
	}
}
#end

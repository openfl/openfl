package openfl.text.engine;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.RangeError;
import openfl.text._internal.TextBreaks;
import openfl.text._internal.EastAsianComposer;
import openfl.text._internal.TextComposer;
import openfl.text._internal.TextFace;
import openfl.text._internal.TextParagraph;
import openfl.text._internal.TextStyle;
import openfl.text._internal.TextUnicode;
import openfl.text.engine._internal.EngineError;
import openfl.text.engine._internal.EngineFont;
import openfl.text.engine._internal.LineDump;
import openfl.Vector;

/**
	The TextBlock class makes the lines of one paragraph. Give it a content, and then call
	`createTextLine()` once for each line, with the line before it and the width it may
	have, until it returns `null`. Each TextLine is a display object that you place and add
	to the display list yourself.

	The lines are linked: `firstLine`, and from there `nextLine` of each. A change of the
	content makes the lines invalid, as `firstInvalidLine` tells. They still show the old
	text, until they are made again.

	@see `openfl.text.engine.ContentElement`
	@see `openfl.text.engine.TextLine`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.engine.ContentElement)
@:access(openfl.text.engine.TextLine)
@:access(openfl.text.engine.TextLineMirrorRegion)
@:final class TextBlock
{
	/**
		Whether the letters of a font at small sizes may be other ones than at large sizes.
		OpenFL keeps the value, but no line depends on it.

		@default true
	**/
	public var applyNonLinearFontScaling:Bool;

	/**
		The font that gives the lines their ascent and descent, at `baselineFontSize`. If it
		is `null`, the largest text of a line gives them.

		@default null
	**/
	public var baselineFontDescription:FontDescription;

	/**
		The size of `baselineFontDescription`, in pixels. It has no effect without that.

		@default 12
		@throws ArgumentError The size is negative (#2004).
	**/
	public var baselineFontSize(get, set):Float;

	/**
		The baseline that is at y 0 of each line. It takes the constants of the TextBaseline
		class, except `USE_DOMINANT_BASELINE`.

		@default TextBaseline.ROMAN
		@throws ArgumentError The value is no accepted constant (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var baselineZero(get, set):TextBaseline;

	/**
		The direction of the paragraph as an embedding level of the Unicode Bidirectional
		Algorithm: even for left to right, odd for right to left. A change makes the lines
		invalid.

		@default 0
		@throws ArgumentError The level is negative (#2004).
	**/
	public var bidiLevel(get, set):Int;

	/**
		The text and graphics of the paragraph: a TextElement, a GraphicElement, or a
		GroupElement that holds many of them. A change makes the lines invalid.

		@default null
		@throws ArgumentError The element is in a group already (#2004).
	**/
	public var content(get, set):ContentElement;

	/**
		The first line that has to be made again, or `null`.
	**/
	public var firstInvalidLine(get, never):TextLine;

	/**
		The first line, or `null` if there are none.
	**/
	public var firstLine(get, never):TextLine;

	/**
		The last line, or `null` if there are none.
	**/
	public var lastLine(get, never):TextLine;

	/**
		The rotation of all of the lines, for text that runs down or up. It takes the constants
		of the TextRotation class, except `AUTO`. A change makes the lines invalid.

		@default TextRotation.ROTATE_0
		@throws ArgumentError The value is no accepted constant (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var lineRotation(get, set):TextRotation;

	/**
		Where the tabs of the text go, in the order of their positions. Past the last one, and
		if this is `null`, there is a stop every 48 pixels. Each read gives a new Vector, so
		assign it to change it. A change makes the lines invalid.

		@default null
		@throws ArgumentError The positions are not in order (#2004).
	**/
	public var tabStops(get, set):Vector<TabStop>;

	/**
		How the lines are spread over their width. Both the read and the assignment make a
		copy, so assign the justifier again after you change it. A change makes the lines
		invalid.

		@default a SpaceJustifier that leaves the lines as they are
		@throws TypeError The value is `null` (#2007).
	**/
	public var textJustifier(get, set):TextJustifier;

	/**
		How the last call of `createTextLine()` or `recreateTextLine()` ended, one of the
		constants of the TextLineCreationResult class. It is `null` before the first call and
		after a change.
	**/
	public var textLineCreationResult(get, never):TextLineCreationResult;

	/**
		Any data that the program wants to keep with the text block. OpenFL does not use it.
	**/
	public var userData:Dynamic;

	@:noCompletion private var __baselineFontSize:Float;
	@:noCompletion private var __baselineZero:TextBaseline;
	@:noCompletion private var __bidiLevel:Int;
	@:noCompletion private var __content:ContentElement;

	// the TextElement and GraphicElement objects of the content, and where each begins, in units of UTF-16 as the lines count
	@:noCompletion private var __elements:Array<ContentElement>;
	@:noCompletion private var __elementBegins:Array<Int>;

	@:noCompletion private var __firstLine:TextLine;
	@:noCompletion private var __lastLine:TextLine;
	@:noCompletion private var __lineRotation:TextRotation;
	@:noCompletion private var __paragraph:TextParagraph;

	// where the paragraph has text that is no longer in the content, or -1
	@:noCompletion private var __removedIndex:Int = -1;

	@:noCompletion private var __result:TextLineCreationResult;

	// the elements that have text, as the paragraph has their styles
	@:noCompletion private var __styledElements:Array<ContentElement>;

	@:noCompletion private var __tabStops:Vector<TabStop>;
	@:noCompletion private var __textJustifier:TextJustifier;
	@:noCompletion private var __units:Array<Int>;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(TextBlock.prototype, {
			"baselineFontSize": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_baselineFontSize (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_baselineFontSize (v); }")
			},
			"baselineZero": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_baselineZero (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_baselineZero (v); }")
			},
			"bidiLevel": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_bidiLevel (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_bidiLevel (v); }")
			},
			"content": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_content (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_content (v); }")
			},
			"firstInvalidLine": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_firstInvalidLine (); }")
			},
			"firstLine": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_firstLine (); }")
			},
			"lastLine": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lastLine (); }")
			},
			"lineRotation": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_lineRotation (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_lineRotation (v); }")
			},
			"tabStops": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_tabStops (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_tabStops (v); }")
			},
			"textJustifier": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textJustifier (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_textJustifier (v); }")
			},
			"textLineCreationResult": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textLineCreationResult (); }")
			}
		});
	}
	#end

	/**
		Creates a TextBlock. Each parameter sets the property of the same name.

		@throws ArgumentError `content` is in a group, `tabStops` is not in order or
		                      `bidiLevel` is negative (#2004), or `lineRotation` or
		                      `baselineZero` is no accepted constant (#2008).
	**/
	public function new(content:ContentElement = null, tabStops:Vector<TabStop> = null, textJustifier:TextJustifier = null,
			lineRotation:TextRotation = ROTATE_0, baselineZero:TextBaseline = ROMAN, bidiLevel:Int = 0, applyNonLinearFontScaling:Bool = true,
			baselineFontDescription:FontDescription = null, baselineFontSize:Float = 12.0)
	{
		this.textJustifier = textJustifier != null ? textJustifier : new SpaceJustifier();
		this.lineRotation = lineRotation;
		this.baselineZero = baselineZero;
		this.bidiLevel = bidiLevel;
		this.tabStops = tabStops;
		this.content = content;
		this.applyNonLinearFontScaling = applyNonLinearFontScaling;
		this.baselineFontDescription = baselineFontDescription;
		__baselineFontSize = baselineFontSize;
	}

	/**
		Makes the line after `previousLine`. How it went is in `textLineCreationResult`.

		Lines that were there already and that the new one covers are taken out of the block.
		If the new line ends where an old one began, that one and those after it stay valid.

		@param previousLine The line before the new one, or `null` for the first line.
		@param width        How wide the line may be, in pixels, up to
		                    `TextLine.MAX_LINE_WIDTH`.
		@param lineOffset   How far the start of the line is from where tab stops are counted.
		@param fitSomething Whether the line gets one character even if that is wider than the
		                    line.
		@return The line, or `null` if all of the text has its lines or nothing fits.
		@throws ArgumentError `width` is negative or too large, or `previousLine` is no valid
		                      line of this text block (#2004).
		@throws Error         A part of the text has no ElementFormat (#2175).
	**/
	public function createTextLine(previousLine:TextLine = null, width:Float = 1000000, lineOffset:Float = 0.0, fitSomething:Bool = false):TextLine
	{
		return __createLine(null, previousLine, width, lineOffset, fitSomething);
	}

	/**
		Describes the lines of the text block as an XML document, as `TextLine.dump()` does for
		one of them. A program should not depend on it.

		The lines after the first one that is not valid are left out.
	**/
	public function dump():String
	{
		var result = LineDump.HEADER + "<block>\n", line = __firstLine;
		while (line != null && line.__validity == VALID)
		{
			result += LineDump.getLine(line, "  ");
			line = line.__nextLine;
		}
		return result + "</block>\n";
	}

	/**
		Where the character after the one at an index begins, so that marks stay with their
		letter and pairs of surrogates together.

		@throws RangeError The index is outside of the text (#2006).
	**/
	public function findNextAtomBoundary(afterCharIndex:Int):Int
	{
		__checkIndex(afterCharIndex);
		var next = afterCharIndex + 1;
		var atoms = TextBreaks.getAtoms(__units, 0, __units.length);
		for (atom in atoms) if (atom >= next) return atom;
		return __units.length;
	}

	/**
		Where the word after the character at an index begins, or what is between two words.

		@throws RangeError The index is outside of the text (#2006).
	**/
	public function findNextWordBoundary(afterCharIndex:Int):Int
	{
		__checkIndex(afterCharIndex);
		var next = afterCharIndex + 1;
		while (!TextBreaks.isWordBoundary(__units, next)) next++;
		return next;
	}

	/**
		Where the character before an index begins.

		@throws ArgumentError The index is 0 (#2006).
		@throws RangeError    The index is outside of the text (#2006).
	**/
	public function findPreviousAtomBoundary(beforeCharIndex:Int):Int
	{
		__checkIndex(beforeCharIndex);
		if (beforeCharIndex == 0) throw new ArgumentError(EngineError.index().message, 2006);
		var previous = 0;
		for (atom in TextBreaks.getAtoms(__units, 0, __units.length))
		{
			if (atom >= beforeCharIndex) break;
			previous = atom;
		}
		return previous;
	}

	/**
		Where the word before an index begins, or what is between two words.

		@throws ArgumentError The index is 0 (#2006).
		@throws RangeError    The index is outside of the text (#2006).
	**/
	public function findPreviousWordBoundary(beforeCharIndex:Int):Int
	{
		__checkIndex(beforeCharIndex);
		if (beforeCharIndex == 0) throw new ArgumentError(EngineError.index().message, 2006);
		var previous = beforeCharIndex - 1;
		while (!TextBreaks.isWordBoundary(__units, previous)) previous--;
		return previous;
	}

	/**
		The line that has the character at an index, or `null` if there are no lines.

		@throws RangeError The index is outside of the text (#2006).
	**/
	public function getTextLineAtCharIndex(charIndex:Int):TextLine
	{
		if (__content == null) return null;
		__checkIndex(charIndex);
		var line = __firstLine;
		while (line != null)
		{
			if (charIndex < line.__beginIndex + line.__rawLength) return line;
			line = line.__nextLine;
		}
		return null;
	}

	/**
		Makes a line again, as `createTextLine()` does, in an object that is there already.
		That saves the creation of one. The line loses all that was set on it, and its
		children and listeners, but keeps its place in its parent.

		@param textLine The line to use, which need not be of this text block.
		@return `textLine`, or `null` as `createTextLine()`.
		@throws ArgumentError `textLine` is `null` or the same as `previousLine`, or as
		                      `createTextLine()` (#2004), or there is no content (#2005).
		@throws Error         A part of the text has no ElementFormat (#2175).
	**/
	public function recreateTextLine(textLine:TextLine, previousLine:TextLine = null, width:Float = 1000000, lineOffset:Float = 0.0,
			fitSomething:Bool = false):TextLine
	{
		if (textLine == null || textLine == previousLine) throw EngineError.invalid();
		// AIR 32 gives the message like this, without the names
		if (__content == null) throw new ArgumentError("Error #2005: Parameter  is of the incorrect type. Should be type .", 2005);
		return __createLine(textLine, previousLine, width, lineOffset, fitSomething);
	}

	/**
		Drops what the text block keeps to make lines faster. OpenFL makes it again when it is
		needed, so call this when the lines of a paragraph are complete.
	**/
	public function releaseLineCreationData():Void
	{
		__paragraph = null;
	}

	/**
		Takes lines out of the text block. They still show their text. The lines after them
		have to be made again.

		@throws ArgumentError A line is not of this text block (#2004).
		@throws TypeError     A line is `null` (#2007).
	**/
	public function releaseLines(firstLine:TextLine, lastLine:TextLine):Void
	{
		if (firstLine == null) throw EngineError.missing("firstLine");
		if (lastLine == null) throw EngineError.missing("lastLine");
		if (!__hasLine(firstLine) || !__hasLine(lastLine)) throw EngineError.invalid();

		if (firstLine.__beginIndex > lastLine.__beginIndex)
		{
			var line = firstLine;
			firstLine = lastLine;
			lastLine = line;
		}

		var before = firstLine.__previousLine, after = lastLine.__nextLine;
		var line = firstLine;
		while (line != after && line != null)
		{
			var next = line.__nextLine;
			line.__release();
			line = next;
		}
		__link(before, after);
		while (after != null)
		{
			after.__validity = INVALID;
			after = after.__nextLine;
		}
	}

	@:noCompletion private function __checkIndex(index:Int):Void
	{
		if (__units == null) __readContent();
		if (index < 0 || index >= __units.length) throw EngineError.index();
	}

	// Called by an element of the content after a change of it, with the index from which on the text or its look is
	// another one, or -1 if all that has lines is as before
	@:noCompletion private function __contentChanged(beginIndex:Int):Void
	{
		__paragraph = null;
		__result = null;
		__units = null;
		__elements = null;
		if (beginIndex < 0) return;

		var line = __firstLine;
		while (line != null && line.__beginIndex + line.__rawLength <= beginIndex) line = line.__nextLine;
		// the line before the one of that character too, since a word of it may now fit there
		if (line != null && line.__previousLine != null) line = line.__previousLine;
		while (line != null)
		{
			line.__validity = INVALID;
			line = line.__nextLine;
		}
	}

	// Called when an element at the index may have lost its text. As in AIR 32 all lines stay valid, and the result too
	@:noCompletion private function __textRemoved(index:Int):Void
	{
		__units = null;
		__elements = null;
		if (__paragraph != null && (__removedIndex == -1 || index < __removedIndex)) __removedIndex = index;
	}

	@:noCompletion private function __createLine(line:TextLine, previousLine:TextLine, width:Float, lineOffset:Float, fitSomething:Bool):TextLine
	{
		// AIR 32 does not even set the result without content, nor look at the width
		if (__content == null) return null;
		if ((width < 0 && !fitSomething) || width > TextLine.MAX_LINE_WIDTH) throw EngineError.invalid();
		if (previousLine != null && (!__hasLine(previousLine) || previousLine.__validity != VALID)) throw EngineError.invalid();
		// nor here
		if (line == null && width == 0 && !fitSomething) return null;

		var begin = previousLine == null ? 0 : previousLine.__beginIndex + previousLine.__rawLength;
		// AIR 32 goes on with the text that was removed. Here only a line that follows one with that text does, since the
		// indexes of the new text don't fit it, and the end of the text would be lost
		if (begin <= __removedIndex) __paragraph = null;
		var paragraph = __getParagraph();

		if (line != null && line.__isLinked) line.__owner.releaseLines(line, line);

		if (begin >= paragraph.length)
		{
			__result = COMPLETE;
			return null;
		}

		var composer = __getComposer();
		composer.tabOffset = Math.isNaN(lineOffset) ? 0 : lineOffset;
		// not even a space has room in no width, and a line that gets something has one of 1 then in AIR 32
		var hasRoom = width > 0;
		var composed = hasRoom || fitSomething ? composer.compose(paragraph, paragraph.getAtomAt(begin), hasRoom ? width : 1, fitSomething) : null;
		if (composed == null)
		{
			__result = INSUFFICIENT_WIDTH;
			return null;
		}

		if (line == null) line = TextLine.__create();
		else
		{
			TextLine.__cutOff(line, line);
			line.__reset();
		}
		line.__set(this, composed, width, begin);
		__insert(line, previousLine);
		__result = composed.emergency ? EMERGENCY : SUCCESS;
		return line;
	}

	@:noCompletion private function __makeComposer():TextComposer
	{
		if (!(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (__textJustifier, EastAsianJustifier))) return new TextComposer();

		var justifier:EastAsianJustifier = cast __textJustifier;
		var composer = new EastAsianComposer();
		composer.style = switch (justifier.justificationStyle)
		{
			case PUSH_OUT_ONLY: EastAsianComposer.PUSH_OUT;
			case PRIORITIZE_LEAST_ADJUSTMENT: EastAsianComposer.LEAST_ADJUSTMENT;
			default: EastAsianComposer.PUSH_IN;
		}
		composer.trailingSpaces = justifier.composeTrailingIdeographicSpaces;
		return composer;
	}

	@:noCompletion private function __getComposer():TextComposer
	{
		var composer = __makeComposer();
		composer.hasJustifier = true;
		composer.justification = switch (__textJustifier.lineJustification)
		{
			case ALL_BUT_LAST: TextComposer.ALL_BUT_LAST;
			case ALL_INCLUDING_LAST: TextComposer.ALL_INCLUDING_LAST;
			case ALL_BUT_MANDATORY_BREAK: TextComposer.ALL_BUT_MANDATORY_BREAK;
			default: TextComposer.UNJUSTIFIED;
		}
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (__textJustifier, SpaceJustifier))
		{
			var justifier:SpaceJustifier = cast __textJustifier;
			composer.letterSpacing = justifier.letterSpacing;
			composer.minimumSpacing = justifier.minimumSpacing;
			composer.optimumSpacing = justifier.optimumSpacing;
			composer.maximumSpacing = justifier.maximumSpacing;
		}
		if (__tabStops != null)
		{
			composer.tabStops = [];
			for (stop in __tabStops)
			{
				var alignment = switch (stop.alignment)
				{
					case CENTER: TextTabStop.CENTER;
					case END: TextTabStop.END;
					case DECIMAL: TextTabStop.DECIMAL;
					default: TextTabStop.START;
				}
				composer.tabStops.push(new TextTabStop(alignment, stop.position, TextUnicode.getUnits(stop.decimalAlignmentToken)));
			}
		}
		if (baselineFontDescription != null)
		{
			composer.baselineFace = __getFace(baselineFontDescription);
			composer.baselineSize = __baselineFontSize;
		}
		return composer;
	}

	@:noCompletion private static function __getFace(description:FontDescription):TextFace
	{
		var face = EngineFont.find(description);
		if (face != null) return face;
		return TextFace.find("_serif", description.fontWeight == BOLD, description.fontPosture == ITALIC, false);
	}

	@:noCompletion private function __getParagraph():TextParagraph
	{
		if (__paragraph != null) return __paragraph;
		if (__units == null) __readContent();

		var styles = [], begins = [], begin = 0;
		__styledElements = [];
		for (i in 0...__elements.length)
		{
			var element = __elements[i];
			var length = (i + 1 < __elements.length ? __elementBegins[i + 1] : __units.length) - __elementBegins[i];
			if (length == 0) continue;
			var format = element.elementFormat;
			if (format == null)
			{
				throw new Error("Error #2175: One or more elements of the content of the TextBlock has a null ElementFormat.", 2175);
			}
			styles.push(__getStyle(element, format));
			__styledElements.push(element);
			begins.push(begin);
			begin += length;
		}
		__removedIndex = -1;
		return __paragraph = new TextParagraph(__units, styles, begins, __bidiLevel);
	}

	@:noCompletion private static function __getStyle(element:ContentElement, format:ElementFormat):TextStyle
	{
		// no size is the default one, as in AIR 32
		var style = new TextStyle(__getFace(format.fontDescription), format.fontSize == 0 ? 12 : format.fontSize);
		style.color = format.color;
		style.alpha = format.alpha;
		style.trackingLeft = format.trackingLeft;
		style.trackingRight = format.trackingRight;
		style.shift = format.baselineShift;
		style.dominant = __getBaseline(format.dominantBaseline);
		style.alignment = format.alignmentBaseline == USE_DOMINANT_BASELINE ? style.dominant : __getBaseline(format.alignmentBaseline);
		style.breaks = switch (format.breakOpportunity)
		{
			case ANY: TextStyle.BREAK_ANY;
			case NONE: TextStyle.BREAK_NONE;
			case ALL: TextStyle.BREAK_ALL;
			default: TextStyle.BREAK_AUTO;
		}

		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (element, GraphicElement))
		{
			var graphic:GraphicElement = cast element;
			style.graphic = true;
			style.width = graphic.elementWidth;
			style.height = graphic.elementHeight;
			return style;
		}

		var features = [];
		if (format.kerning == OFF) features.push("kern=0");
		switch (format.ligatureLevel)
		{
			case NONE, MINIMUM:
				features.push("liga=0");
				features.push("clig=0");
			case UNCOMMON:
				features.push("dlig=1");
			case EXOTIC:
				features.push("dlig=1");
				features.push("hlig=1");
			default:
		}
		switch (format.digitCase)
		{
			case LINING: features.push("lnum=1");
			case OLD_STYLE: features.push("onum=1");
			default:
		}
		switch (format.digitWidth)
		{
			case PROPORTIONAL: features.push("pnum=1");
			case TABULAR: features.push("tnum=1");
			default:
		}
		switch (format.typographicCase)
		{
			case CAPS, UPPERCASE: features.push("cpsp=1");
			case TITLE:
				features.push("titl=1");
				features.push("cpsp=1");
			case SMALL_CAPS: features.push("c2sc=1");
			case CAPS_AND_SMALL_CAPS: features.push("smcp=1");
			default:
		}
		style.letterCase = switch (format.typographicCase)
		{
			case UPPERCASE: 1;
			case LOWERCASE: -1;
			default: 0;
		}
		if (features.length > 0) style.features = features;
		return style;
	}

	// The ideographic top and bottom are where the ascent and descent are
	@:noCompletion private static function __getBaseline(baseline:TextBaseline):Int
	{
		return switch (baseline)
		{
			case ASCENT, IDEOGRAPHIC_TOP: TextStyle.ASCENT;
			case DESCENT, IDEOGRAPHIC_BOTTOM: TextStyle.DESCENT;
			case IDEOGRAPHIC_CENTER: TextStyle.CENTER;
			default: TextStyle.ROMAN;
		}
	}

	// Puts a new line behind another one, and finds out what is left of the lines that were there
	@:noCompletion private function __insert(line:TextLine, previousLine:TextLine):Void
	{
		var end = line.__beginIndex + line.__rawLength;
		var old = previousLine == null ? __firstLine : previousLine.__nextLine;
		var begin = 0;
		if (old != null)
		{
			// AIR 32 does not go by the indexes of the lines, but adds up the lengths of those that are there. So where
			// one before was taken out, as to make it again, the line after the new one goes too, even if it would still be right
			var before = __firstLine;
			while (before != old)
			{
				begin += before.__rawLength;
				before = before.__nextLine;
			}

			// nothing can follow the line with the end of the text
			var isLast = end >= __paragraph.length;
			var first = old, last:TextLine = null;
			while (old != null && (isLast || begin + old.__rawLength <= end))
			{
				begin += old.__rawLength;
				last = old;
				old = old.__nextLine;
			}
			if (last != null) TextLine.__cutOff(first, last);
		}

		__link(previousLine, line);
		__link(line, old);
		if (old != null && begin < end)
		{
			old.__rawLength -= end - begin;
			old.__validity = INVALID;
			old = old.__nextLine;
			while (old != null)
			{
				if (old.__validity == VALID) old.__validity = POSSIBLY_INVALID;
				old = old.__nextLine;
			}
		}
		TextLineMirrorRegion.__link(line);
	}

	@:noCompletion private function __hasLine(line:TextLine):Bool
	{
		return line.__owner == this && line.__isLinked;
	}

	@:noCompletion private function __invalidate():Void
	{
		__paragraph = null;
		__result = null;
		var line = __firstLine;
		while (line != null)
		{
			line.__validity = INVALID;
			line = line.__nextLine;
		}
	}

	// Makes two lines neighbours, or one of them the first or last if the other is null
	@:noCompletion private function __link(before:TextLine, after:TextLine):Void
	{
		if (before != null) before.__nextLine = after;
		else
			__firstLine = after;
		if (after != null) after.__previousLine = before;
		else
			__lastLine = before;
	}

	@:noCompletion private function __readContent():Void
	{
		__elements = [];
		__elementBegins = [];
		__units = [];
		if (__content != null) __readElement(__content);
	}

	@:noCompletion private function __readElement(element:ContentElement):Void
	{
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (element, GroupElement))
		{
			var group:GroupElement = cast element;
			for (i in 0...group.elementCount) __readElement(group.getElementAt(i));
			return;
		}
		__elements.push(element);
		__elementBegins.push(__units.length);
		for (unit in TextUnicode.getUnits(element.rawText)) __units.push(unit);
	}

	// Getters & Setters

	@:noCompletion private function get_baselineFontSize():Float
	{
		return __baselineFontSize;
	}

	@:noCompletion private function set_baselineFontSize(value:Float):Float
	{
		if (value < 0) throw EngineError.invalid();
		return __baselineFontSize = value;
	}

	@:noCompletion private function get_baselineZero():TextBaseline
	{
		return __baselineZero;
	}

	@:noCompletion private function set_baselineZero(value:TextBaseline):TextBaseline
	{
		switch (value)
		{
			case ROMAN, ASCENT, DESCENT, IDEOGRAPHIC_TOP, IDEOGRAPHIC_CENTER, IDEOGRAPHIC_BOTTOM:
			default:
				throw EngineError.constant("baselineZero", value);
		}
		return __baselineZero = value;
	}

	@:noCompletion private function get_bidiLevel():Int
	{
		return __bidiLevel;
	}

	@:noCompletion private function set_bidiLevel(value:Int):Int
	{
		if (value < 0) throw EngineError.invalid();
		__invalidate();
		return __bidiLevel = value;
	}

	@:noCompletion private function get_content():ContentElement
	{
		return __content;
	}

	@:noCompletion private function set_content(value:ContentElement):ContentElement
	{
		if (value != null && value.groupElement != null) throw EngineError.invalid();
		if (__content != null && __content.__block == this) __content.__block = null;
		// a text block that had it keeps it and its lines, but hears no more of changes
		if (value != null) value.__block = this;
		__content = value;
		__contentChanged(0);
		return value;
	}

	@:noCompletion private function get_firstInvalidLine():TextLine
	{
		var line = __firstLine;
		while (line != null && line.__validity == VALID) line = line.__nextLine;
		return line;
	}

	@:noCompletion private function get_firstLine():TextLine
	{
		return __firstLine;
	}

	@:noCompletion private function get_lastLine():TextLine
	{
		return __lastLine;
	}

	@:noCompletion private function get_lineRotation():TextRotation
	{
		return __lineRotation;
	}

	@:noCompletion private function set_lineRotation(value:TextRotation):TextRotation
	{
		if (value != ROTATE_0 && value != ROTATE_90 && value != ROTATE_180 && value != ROTATE_270) throw EngineError.constant("lineRotation", value);
		__invalidate();
		return __lineRotation = value;
	}

	@:noCompletion private function get_tabStops():Vector<TabStop>
	{
		return __tabStops == null ? null : __tabStops.concat();
	}

	@:noCompletion private function set_tabStops(value:Vector<TabStop>):Vector<TabStop>
	{
		if (value != null)
		{
			var last = Math.NEGATIVE_INFINITY;
			for (stop in value)
			{
				if (stop.position < last) throw EngineError.invalid();
				last = stop.position;
			}
		}
		__invalidate();
		__tabStops = value == null ? null : value.concat();
		return value;
	}

	@:noCompletion private function get_textJustifier():TextJustifier
	{
		return __textJustifier.clone();
	}

	@:noCompletion private function set_textJustifier(value:TextJustifier):TextJustifier
	{
		if (value == null) throw EngineError.missing("textJustifier");
		__invalidate();
		__textJustifier = value.clone();
		return value;
	}

	@:noCompletion private function get_textLineCreationResult():TextLineCreationResult
	{
		return __result;
	}
}
#else
typedef TextBlock = flash.text.engine.TextBlock;
#end

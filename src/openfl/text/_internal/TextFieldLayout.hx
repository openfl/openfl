package openfl.text._internal;

#if !flash
import openfl.geom.Rectangle;
import openfl.text._internal.TextComposer;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
	Lays out the text of a field as Flash does: its paragraphs, each with the
	margins, tab stops and alignment of its first character, and their lines from
	top to bottom.

	Indexes count UTF-16 units, as in Flash, on every target. TextField does not
	use this class yet.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextFieldLayout
{
	/** The empty space around the text on each side, in pixels. **/
	public static inline var GUTTER:Float = 2;

	private static inline var BULLET_INDENT:Float = 36;

	// more than any line has, for text that is not wrapped
	private static inline var NO_WIDTH:Float = 1e9;

	public var lines(default, null):Array<TextFieldLine> = [];

	/** The width of the widest line. **/
	public var textWidth(default, null):Float = 0;

	/** The height of all lines, without the leading of the last one unless it is the only one. **/
	public var textHeight(default, null):Float = 0;

	// a TextField with embedded fonts has a glyph for each letter
	private static var __FEATURES:Array<String> = ["liga=0", "clig=0"];

	private var __embedded:Bool;
	private var __ranges:Array<TextFormatRange>;
	private var __units:Array<Int>;
	private var __width:Float;
	private var __wordWrap:Bool;

	/**
		@param units    The text, from `TextUnicode.getUnits()`.
		@param ranges   The formats of all of the text, in order, with every property set. One without a length at the end
		                is for the empty line after a last line end, which has the default format of the field in Flash.
		@param width    The width of the field.
		@param embedded Whether the fonts are those of the program.
		@param input    Whether the user can write in the field, which then has room for the line after the last line end.
	**/
	public function new(units:Array<Int>, ranges:Array<TextFormatRange>, width:Float, wordWrap:Bool, embedded:Bool, input:Bool = false)
	{
		__units = units;
		__ranges = ranges;
		__width = width;
		__wordWrap = wordWrap;
		__embedded = embedded;

		var begin = 0, range = 0;
		for (i in 0...units.length)
		{
			if (units[i] != 0x0A && units[i] != 0x0D) continue;
			range = __addParagraph(begin, i + 1, range);
			begin = i + 1;
		}
		// after a line end at the end there is a line without text
		__addParagraph(begin, units.length, range);

		var y:Float = GUTTER;
		for (line in lines)
		{
			line.y = y;
			y += line.ascent + line.descent + line.leading;
		}
		if (!input && units.length == 0) return;
		var count = lines.length;
		if (!input && lines[count - 1].length == 0) count--;
		var last = lines[count - 1];
		textHeight = __toTwips(last.y - GUTTER + last.ascent + last.descent + (count == 1 ? last.leading : 0));
	}

	/**
		The box of a character, or `null` if it has no width, as a line end. As in Flash, those of right to left
		text go on from the left like any other, which is not where they are drawn: `getDrawnX()` is.
	**/
	public function getCharBoundaries(index:Int):Rectangle
	{
		var line = getLineOfChar(index);
		if (line == null || __units[index] == 0x0A || __units[index] == 0x0D) return null;

		var x = line.getStart(index);
		var width = __toTwips(line.getStart(index, 1) - x);
		if (width == 0) return null;
		return new Rectangle(__toTwips(line.x + x), line.y, width, __toTwips(line.ascent + line.descent));
	}

	/** Where the left side of a character is drawn. **/
	public function getDrawnX(index:Int):Float
	{
		var line = getLineOfChar(index);
		return line == null ? 0 : line.x + line.composed.xs[line.getPlace(index)];
	}

	/** The line that has the character at an index. **/
	public function getLineOfChar(index:Int):TextFieldLine
	{
		if (index < 0 || index >= __units.length) return null;
		var low = 0, high = lines.length - 1;
		while (low < high)
		{
			var middle = (low + high + 1) >> 1;
			if (lines[middle].begin <= index) low = middle;
			else high = middle - 1;
		}
		return lines[low];
	}

	private function __addParagraph(begin:Int, end:Int, range:Int):Int
	{
		// text that ends with a line end has its last, empty line in the format of that
		while (range + 1 < __ranges.length && __ranges[range].end <= begin) range++;
		var first = __ranges[range].format;

		var styles = [], begins = [], i = range;
		do
		{
			begins.push(Std.int(Math.max(__ranges[i].start, begin)) - begin);
			styles.push(__getStyle(__ranges[i].format));
			i++;
		}
		while (i < __ranges.length && __ranges[i].start < end);

		var left = __orZero(first.leftMargin) + __orZero(first.blockIndent) + (first.bullet == true ? BULLET_INDENT : 0);
		var indent = __orZero(first.indent), right = __orZero(first.rightMargin);
		// no line begins before the field or after it
		var most = __width - GUTTER * 2;
		if (!__embedded) most = __toEven(most);
		indent = Math.max(0, Math.min(most, left + indent));
		left = Math.max(0, Math.min(most, left));
		indent -= left;
		var room = most - left - right;

		if (begin == end)
		{
			var line = new TextFieldLine(begin, 0, null);
			__setHeights(line, [styles[0]], first);
			__align(line, left + indent, room - indent, first);
			lines.push(line);
			return range;
		}

		var paragraph = new TextParagraph(__units.slice(begin, end), styles, begins, 0);
		var composer = new TextComposer();
		composer.field = true;
		composer.grid = __embedded ? 0.05 : 1;
		composer.hasJustifier = first.align == TextFormatAlign.JUSTIFY && __wordWrap;
		composer.justification = composer.hasJustifier ? TextComposer.ALL_BUT_LAST : TextComposer.UNJUSTIFIED;
		composer.minimumSpacing = 1;
		if (first.tabStops != null && first.tabStops.length > 0)
		{
			composer.tabStops = [for (stop in first.tabStops) new TextTabStop(TextTabStop.START, stop)];
		}

		var atom = 0;
		while (atom < paragraph.atomCount)
		{
			var x = atom == 0 ? left + indent : left;
			var available = __wordWrap ? Math.max(0, room - (x - left)) : NO_WIDTH;
			// the stops are counted from the left margin
			composer.tabOffset = x - __orZero(first.leftMargin);
			composer.defaultTabOffset = x + GUTTER;
			var composed = composer.compose(paragraph, atom, available, true);

			var line = new TextFieldLine(begin + paragraph.atomBegins[atom], paragraph.atomBegins[composed.endAtom] - paragraph.atomBegins[atom], composed);
			line.width = __toTwips(composed.unjustifiedWidth);
			var isLeft = first.align != TextFormatAlign.CENTER && first.align != TextFormatAlign.RIGHT && first.align != TextFormatAlign.END
				&& first.align != TextFormatAlign.JUSTIFY;
			if (isLeft)
			{
				// only here Flash counts the spaces that a line ends with
				for (i in composed.contentEnd...composed.endAtom)
				{
					if (paragraph.atomKinds[i] != TextParagraph.LINE_END) line.width += composed.widths[i - atom];
				}
				line.width = __toTwips(line.width);
			}
			else if (first.align == TextFormatAlign.JUSTIFY)
			{
				// without the space that the last character asks for, be it one that does not show
				var space = styles[paragraph.atomStyles[composed.endAtom - 1]].trackingRight;
				line.width = composed.contentEnd > atom ? __toTwips(line.width - space) : Math.abs(space);
			}
			var isEmpty = composed.contentEnd == atom && paragraph.atomKinds[composed.endAtom - 1] == TextParagraph.LINE_END;
			if (first.align != TextFormatAlign.JUSTIFY || !isEmpty) textWidth = Math.max(textWidth, line.width);

			var used = [], last = -1;
			for (i in atom...composed.endAtom)
			{
				if (paragraph.atomStyles[i] == last) continue;
				last = paragraph.atomStyles[i];
				used.push(styles[last]);
			}
			__setHeights(line, used, first);

			__align(line, x, room - (x - left), first);
			lines.push(line);
			atom = composed.endAtom;
		}
		return range;
	}

	private function __align(line:TextFieldLine, x:Float, room:Float, first:TextFormat):Void
	{
		line.x = GUTTER + x;
		var free = room - line.width;
		if (free <= 0) return;

		// at the right a twentieth of a pixel stays free, and with fonts of the system lines begin at whole pixels
		if (first.align == TextFormatAlign.CENTER) line.x += __embedded ? __cutToTwips(free / 2) : Math.floor(free / 2);
		else if (first.align == TextFormatAlign.RIGHT || first.align == TextFormatAlign.END)
		{
			line.x += Math.max(0, __embedded ? __toTwips(free - 0.05) : Math.floor(free - 0.05));
		}
	}

	private function __getStyle(format:TextFormat):TextStyle
	{
		var bold = format.bold == true, italic = format.italic == true;
		var face = TextFace.find(format.font, bold, italic, false);
		var size = getFieldSize(format.size == null ? 12 : format.size);
		// Windows has no fonts of a size below 2
		var style = new TextStyle(face, face.embedded ? size : Math.max(2, size));
		style.field = true;
		style.features = __FEATURES;
		style.color = format.color == null ? 0 : format.color;
		style.trackingRight = format.letterSpacing == null ? 0 : face.embedded ? format.letterSpacing : __toEven(format.letterSpacing);
		var heights = __getHeights(style);
		style.defaultTab = face.embedded ? __cutToTwips((heights[0] + heights[1]) / 2) * 4 : face.getFieldTab(Std.int(style.size));
		return style;
	}

	/** The whole size that a field takes for the one it is given: half of a pixel goes to the even one, and 1 is the least. **/
	public static function getFieldSize(size:Float):Int
	{
		var whole = __toEven(size);
		return whole < 1 ? 1 : whole;
	}

	// The nearest whole number, or the even one of two that are as near
	private static function __toEven(value:Float):Int
	{
		var whole = Math.floor(value), part = value - whole;
		return part > 0.5 || (part == 0.5 && whole & 1 == 1) ? whole + 1 : whole;
	}

	private static function __setHeights(line:TextFieldLine, styles:Array<TextStyle>, first:TextFormat):Void
	{
		for (style in styles)
		{
			var heights = __getHeights(style);
			line.ascent = Math.max(line.ascent, heights[0]);
			line.descent = Math.max(line.descent, heights[1]);
		}
		line.leading = __orZero(first.leading);
	}

	private static function __getHeights(style:TextStyle):Array<Float>
	{
		var size = Std.int(style.size);
		if (style.face.embedded) return [__cutToTwips(style.face.getFieldAscent() * size), __cutToTwips(style.face.getFieldDescent() * size)];
		return [for (height in style.face.getFieldHeights(size)) height];
	}

	private static inline function __orZero(value:Null<Int>):Float
	{
		return value == null ? 0 : value;
	}

	private static inline function __cutToTwips(value:Float):Float
	{
		return Math.floor(value * 20 + 0.0001) / 20;
	}

	private static inline function __toTwips(value:Float):Float
	{
		return Math.round(value * 20) / 20;
	}
}

/**
	A line of a `TextFieldLayout`.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextFieldLine
{
	public var ascent:Float = 0;
	public var begin:Int;

	/** `null` in an empty line. **/
	public var composed:ComposedLine;

	public var descent:Float = 0;
	public var leading:Float = 0;
	public var length:Int;

	/** The width without the spaces at the end, and without what justifying adds. **/
	public var width:Float = 0;

	public var x:Float = 0;
	public var y:Float = 0;

	private var __starts:Array<Float>;

	public function new(begin:Int, length:Int, composed:ComposedLine)
	{
		this.begin = begin;
		this.length = length;
		this.composed = composed;
	}

	/** How wide the text of the line, which has some, is before the character at an index, or before one of those after it. **/
	public function getStart(index:Int, after:Int = 0):Float
	{
		if (__starts == null)
		{
			var x = 0.0;
			__starts = [x];
			for (width in composed.widths) __starts.push(x += width);
		}
		return __starts[composed.paragraph.getAtomAt(index - begin + composed.paragraph.atomBegins[composed.firstAtom]) - composed.firstAtom + after];
	}

	/** Which atom from the left has the character at an index, or -1. **/
	public function getPlace(index:Int):Int
	{
		if (composed == null) return -1;
		var paragraph = composed.paragraph;
		var unit = index - begin + paragraph.atomBegins[composed.firstAtom];
		var atom = paragraph.getAtomAt(unit);
		for (place in 0...composed.atoms.length) if (composed.atoms[place] == atom) return place;
		return -1;
	}
}
#end

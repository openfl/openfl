package openfl.text.engine._internal;

#if !flash
import haxe.io.FPHelper;
import openfl.text._internal.TextFace;
import openfl.text._internal.TextParagraph;
import openfl.text._internal.TextShaper;

/**
	Writes down what a line consists of, as `TextLine.dump()` and `TextBlock.dump()` of AIR 32 do.
**/
@:noCompletion
@:dox(hide)
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text._internal.TextFace)
@:access(openfl.text.engine.GraphicElement)
@:access(openfl.text.engine.TextLine)
class LineDump
{
	public static inline var HEADER:String = "<?xml version='1.0' encoding='UTF-8'?>\n";

	/**
		The elements that a line is written as, each of its rows with this indent.
	**/
	public static function getLine(line:TextLine, indent:String):String
	{
		var composed = line.__composed, paragraph = composed.paragraph;
		var turns = TextLine.__getTurns(line.__lineRotation), rotation = "' rotation='" + turns * 90 + "'";

		var result = indent + "<line ascent='" + __getNumber(line.ascent) + "' descent='" + __getNumber(line.descent) + rotation + ">\n" + indent
			+ "  <elements>\n";
		for (place in 0...composed.atoms.length)
		{
			var atom = composed.atoms[place], style = paragraph.styles[paragraph.atomStyles[atom]];
			var x = composed.glyphXs[place], y = composed.getOffset(style) - line.__baselineY;
			// this is how low AIR 32 puts a superscript, whose shift is no number
			if (Math.isNaN(y)) y = -0x100000;

			if (paragraph.atomKinds[atom] == TextParagraph.GRAPHIC)
			{
				var element:GraphicElement = cast line.__getElement(place);
				var child = element.graphic == null || element.__container.parent != line ? -1 : line.getChildIndex(element.__container);
				result += indent + "    <graphic child='" + child + __getPlace(x, y - style.height, turns) + rotation + "/>\n";
				continue;
			}

			var begin = "'" + " isBold='" + __getFlag(style.face.__bold) + "' isItalic='" + __getFlag(style.face.__italic) + "' gid='";
			var end = rotation + " color='#" + StringTools.hex(Std.int(style.alpha * 0xFF), 2) + StringTools.hex(style.color & 0xFFFFFF, 6) + "'/>\n";
			var size = "' pointSize='" + __getNumber(FPHelper.i32ToFloat(FPHelper.floatToI32(style.size)));

			inline function add(face:TextFace, glyph:Int, x:Float, y:Float):Void
			{
				// a browser does not tell which glyphs it draws
				result += indent + "    <glyph isEmbedded='" + __getFlag(face.embedded) + "' fontName='" + __getName(face) + begin + (glyph < 0 ? 0 : glyph)
					+ size + __getPlace(x, y, turns) + end;
			}

			switch (paragraph.atomKinds[atom])
			{
				case TextParagraph.TAB:
					add(style.face, __getGlyph(style.face, 0x20), x, y);
				case TextParagraph.LINE_END:
					// those of the vertical tab and the form feed have no glyph, and a carriage return with its line feed has two
					var unit = paragraph.units[paragraph.atomBegins[atom]];
					if (unit == 0x0B || unit == 0x0C) continue;
					for (i in 0...paragraph.atomBegins[atom + 1] - paragraph.atomBegins[atom])
					{
						add(style.face, __getGlyph(style.face, 0x20), x + i * paragraph.atomWidths[atom], y);
					}
				default:
					if (atom == composed.hyphenAtom) add(style.face, __getGlyph(style.face, 0x2D), x, y);
					else
						for (i in paragraph.atomGlyphs[atom]...paragraph.atomGlyphs[atom + 1])
						{
							add(paragraph.glyphFaces[i], paragraph.glyphs[i], x + paragraph.glyphXs[i], y + paragraph.glyphYs[i]);
						}
			}
		}

		result += indent + "  </elements>\n" + indent + "  <clusters>\n";
		for (place in 0...composed.atoms.length)
		{
			var isRightToLeft = composed.levels[place] & 1 == 1;
			// what stands before the first character of the text block is no place for a cursor
			var isFirst = line.getAtomTextBlockBeginIndex(place) == 0;
			result += indent + "    <cluster xLeft='" + __getNumber(composed.xs[place]) + "' xCenter='" + __getNumber(composed.centers[place]) + "' xRight='"
				+ __getNumber(composed.xs[place] + composed.atomWidths[place]) + "' cursorOnLeft='" + __getFlag(!isFirst || isRightToLeft)
				+ "' cursorOnRight='" + __getFlag(!isFirst || !isRightToLeft) + "' wordBoundaryOnLeft='" + __getFlag(line.__isWordBoundary(place, true))
				+ "' wordBoundaryOnRight='" + __getFlag(line.__isWordBoundary(place, false)) + "'/>\n";
		}
		return result + indent + "  </clusters>\n" + indent + "</line>\n";
	}

	private static inline function __getFlag(value:Bool):String
	{
		return value ? "y" : "n";
	}

	private static function __getGlyph(face:TextFace, codePoint:Int):Int
	{
		#if (js && html5)
		return -1;
		#else
		return TextShaper.getGlyph(face, codePoint);
		#end
	}

	// The family of a font, whatever name it was asked for by
	private static function __getName(face:TextFace):String
	{
		if (face.font != null && face.font.fontName != null) return TextFace.__getPlainName(face.font.fontName);
		return switch (face.__name)
		{
			case "_sans": "Arial";
			case "_serif": "Times New Roman";
			case "_typewriter": "Courier New";
			default: face.__name;
		}
	}

	// A number as it is written there, with eleven digits after the point
	private static function __getNumber(value:Float):String
	{
		var size = Math.abs(value), whole = Math.ffloor(size);
		var first = Math.floor((size - whole) * 100000), last = Math.round(((size - whole) * 100000 - first) * 1000000);
		if (last == 1000000)
		{
			last = 0;
			first++;
		}
		if (first == 100000)
		{
			first = 0;
			whole++;
		}
		return (value < 0 && (whole > 0 || first > 0 || last > 0) ? "-" : "") + Std.int(whole) + "." + StringTools.lpad("" + first, "0", 5)
			+ StringTools.lpad("" + last, "0", 6);
	}

	private static function __getPlace(x:Float, y:Float, turns:Int):String
	{
		var turnedX = switch (turns)
		{
			case 1: -y;
			case 2: -x;
			case 3: y;
			default: x;
		}
		var turnedY = switch (turns)
		{
			case 1: x;
			case 2: -y;
			case 3: -x;
			default: y;
		}
		return "' x='" + __getNumber(turnedX) + "' y='" + __getNumber(turnedY);
	}
}
#end

package openfl.text._internal;

#if !flash
import openfl.display._internal.GlyphDrawing;
import openfl.text._internal.TextComposer;
#if lime_cairo
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoAntialias;
import lime.graphics.cairo.CairoFontOptions;
import lime.graphics.cairo.CairoGlyph;
import lime.graphics.cairo.CairoHintMetrics;
import lime.graphics.cairo.CairoHintStyle;
#end
#if (js && html5)
import js.html.CanvasRenderingContext2D;
#end

/**
	Draws the glyphs of a composed line, on its roman baseline.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class TextLineDrawing extends GlyphDrawing
{
	private var __baselineY:Float;
	private var __line:ComposedLine;
	private var __turns:Int;

	/**
		@param baselineY What is drawn at the origin, measured down from the roman baseline.
		@param turns     The number of quarter turns, clockwise.
	**/
	public function new(line:ComposedLine, baselineY:Float, turns:Int)
	{
		super();
		__line = line;
		__baselineY = baselineY;
		__turns = turns;
	}

	// Whether an atom is where the line ends with a hyphen that the text has not
	private inline function __isHyphen(atom:Int):Bool
	{
		return __line.hyphenated && atom == __line.contentEnd - 1;
	}

	private function __isShown(atom:Int):Bool
	{
		var kind = __line.paragraph.atomKinds[atom];
		return kind == TextParagraph.TEXT || (kind == TextParagraph.SOFT_HYPHEN && __isHyphen(atom));
	}

	#if lime_cairo
	public override function renderCairo(cairo:Cairo, x:Float, y:Float):Void
	{
		var options = new CairoFontOptions();
		options.hintStyle = CairoHintStyle.NONE;
		options.hintMetrics = CairoHintMetrics.OFF;
		options.antialias = CairoAntialias.GRAY;

		cairo.save();
		cairo.fontOptions = options;
		cairo.translate(x, y);
		if (__turns != 0) cairo.rotate(__turns * Math.PI / 2);

		var paragraph = __line.paragraph;
		var glyphs:Array<CairoGlyph> = [], face:TextFace = null, style:TextStyle = null;

		function flush():Void
		{
			if (glyphs.length > 0 && face.cairoFace != null)
			{
				cairo.fontFace = face.cairoFace;
				cairo.setFontSize(style.size);
				cairo.setSourceRGBA(((style.color >> 16) & 0xFF) / 255, ((style.color >> 8) & 0xFF) / 255, (style.color & 0xFF) / 255, style.alpha);
				cairo.showGlyphs(glyphs);
			}
			glyphs = [];
		}

		for (place in 0...__line.atoms.length)
		{
			var atom = __line.atoms[place];
			if (!__isShown(atom)) continue;
			var atomStyle = paragraph.styles[paragraph.atomStyles[atom]];
			var top = __line.getOffset(atomStyle) - __baselineY;
			if (Math.isNaN(top)) continue;

			var left = __line.glyphXs[place];
			if (__isHyphen(atom) && paragraph.atomKinds[atom] == TextParagraph.SOFT_HYPHEN)
			{
				var hyphenFace = atomStyle.face.hasCharacter(0x2D) ? atomStyle.face : atomStyle.face.getFallback(0x2D);
				if (hyphenFace != face || atomStyle != style) flush();
				face = hyphenFace;
				style = atomStyle;
				glyphs.push(new CairoGlyph(TextShaper.getGlyph(face, 0x2D), left, top));
				continue;
			}

			for (i in paragraph.atomGlyphs[atom]...paragraph.atomGlyphs[atom + 1])
			{
				if (paragraph.glyphFaces[i] != face || atomStyle != style)
				{
					flush();
					face = paragraph.glyphFaces[i];
					style = atomStyle;
				}
				glyphs.push(new CairoGlyph(paragraph.glyphs[i], left + paragraph.glyphXs[i], top + paragraph.glyphYs[i]));
			}
		}
		flush();
		cairo.restore();
	}
	#end

	#if (js && html5)
	public override function renderCanvas(context:CanvasRenderingContext2D, x:Float, y:Float):Void
	{
		context.save();
		context.translate(x, y);
		if (__turns != 0) context.rotate(__turns * Math.PI / 2);
		context.textAlign = "left";
		context.textBaseline = "alphabetic";

		var paragraph = __line.paragraph, count = __line.atoms.length;
		var place = 0;
		while (place < count)
		{
			var first = place, atom = __line.atoms[place];
			place++;
			if (!__isShown(atom)) continue;

			var styleIndex = paragraph.atomStyles[atom], level = __line.levels[first];
			var style = paragraph.styles[styleIndex];
			var top = __line.getOffset(style) - __baselineY;
			if (Math.isNaN(top)) continue;

			// Letters that stand as the browser puts them are drawn together, as it then joins them as it should
			var isSpaced = __line.letterSpacing != 0 || style.trackingLeft != 0 || style.trackingRight != 0;
			if (!isSpaced && paragraph.atomKinds[atom] == TextParagraph.TEXT)
			{
				while (place < count && paragraph.atomKinds[__line.atoms[place]] == TextParagraph.TEXT && __line.levels[place] == level
					&& paragraph.atomStyles[__line.atoms[place]] == styleIndex) place++;
			}

			// where the levels are odd, the last one is the first of the text
			var isRightToLeft = level & 1 == 1;
			var begin = isRightToLeft ? __line.atoms[place - 1] : atom;
			var end = isRightToLeft ? atom : __line.atoms[place - 1];
			var text = paragraph.atomKinds[atom] == TextParagraph.SOFT_HYPHEN ? "-" : TextUnicode.getString(paragraph.shownUnits, paragraph.atomBegins[begin],
				paragraph.atomBegins[end + 1]);

			context.font = style.face.cssStyle + style.size + "px " + style.face.cssFamily;
			(cast context : Dynamic).direction = isRightToLeft ? "rtl" : "ltr";
			(cast context : Dynamic).fontKerning = style.features != null && style.features.indexOf("kern=0") != -1 ? "none" : "normal";
			context.fillStyle = "rgba(" + ((style.color >> 16) & 0xFF) + "," + ((style.color >> 8) & 0xFF) + "," + (style.color & 0xFF) + "," + style.alpha + ")";
			context.fillText(text, __line.glyphXs[first], top);
		}
		context.restore();
	}
	#end
}
#end

package openfl.display._internal;

import openfl.text.Font;
#if !flash
import openfl.text._internal.TextEngine;
import openfl.text._internal.TextLayoutGroup;
import openfl.display.BitmapData;
import openfl.display.CairoRenderer;
import openfl.display.Graphics;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
#if lime
import lime.graphics.cairo.Cairo;
import lime.graphics.cairo.CairoAntialias;
import lime.graphics.cairo.CairoFontOptions;
import lime.graphics.cairo.CairoFTFontFace;
import lime.graphics.cairo.CairoGlyph;
import lime.graphics.cairo.CairoHintMetrics;
import lime.graphics.cairo.CairoHintStyle;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.display.Graphics)
@:access(openfl.geom.Matrix)
@:access(openfl.text.TextField)
@SuppressWarnings("checkstyle:FieldDocComment")
class CairoTextField
{
	// The selection of a text field without the focus, as Flash shows it with alwaysShowSelection
	private static inline var INACTIVE_HIGHLIGHT_COLOR:Int = 0xD4D4D4;
	private static inline var INACTIVE_TEXT_COLOR:Int = 0x000000;

	public static function render(textField:TextField, renderer:CairoRenderer, transform:Matrix):Void
	{
		#if lime_cairo
		var textEngine = textField.__textEngine;
		// textBounds maximizes rendering efficiency by clipping the rectangle to a minimal size containing only the text. Measurements
		// will always be smaller than bounds.
		var useTextBounds = !(textEngine.background || textEngine.border);
		var bounds = useTextBounds ? textEngine.textBounds : textEngine.bounds;
		var graphics = textField.__graphics;
		var cairo = graphics.__cairo;
		var cursorOffsetX = 0.0;

		if (textField.__dirty)
		{
			textField.__updateLayout();

			if (graphics.__bounds == null)
			{
				graphics.__bounds = new Rectangle();
			}
			// There might be a better way of handling this!
			if (textField.text.length == 0)
			{
				var boundsWidth = textEngine.bounds.width - 4;
				var align = textField.defaultTextFormat.align;
				cursorOffsetX = (align == LEFT) ? 0 : (align == RIGHT) ? boundsWidth : boundsWidth / 2;
				switch (align)
				{
					case LEFT:
						cursorOffsetX += textField.defaultTextFormat.leftMargin;
						cursorOffsetX += textField.defaultTextFormat.indent;
						cursorOffsetX += textField.defaultTextFormat.blockIndent;
					case RIGHT:
						cursorOffsetX -= textField.defaultTextFormat.rightMargin;
					case CENTER:
						cursorOffsetX += (textField.defaultTextFormat.leftMargin / 2);
						cursorOffsetX -= (textField.defaultTextFormat.rightMargin / 2);
						cursorOffsetX += textField.defaultTextFormat.indent;
						cursorOffsetX += textField.defaultTextFormat.blockIndent;
					case START:
						// not supported?
					case JUSTIFY:
						cursorOffsetX += textField.defaultTextFormat.leftMargin;
						cursorOffsetX += textField.defaultTextFormat.indent;
						cursorOffsetX += textField.defaultTextFormat.blockIndent;
					case END:
						// not supported in Textfield yet?
				}
				if (useTextBounds)
				{
					bounds.y = textEngine.bounds.y;
					bounds.x = cursorOffsetX;
				}
			}

			graphics.__bounds.copyFrom(bounds);

			// graphics.__bounds.x += textField.__offsetX;
			// graphics.__bounds.y += textField.__offsetY;
		}

		#if (openfl_disable_hdpi || openfl_disable_hdpi_textfield)
		var pixelRatio = 1;
		#else
		var pixelRatio = renderer.__pixelRatio;
		#end

		if (graphics.__bitmapScaleX != pixelRatio || graphics.__bitmapScaleY != pixelRatio)
		{
			// the TextField might have rendered in a context that requires a
			// different pixel ratio than normal, such as when drawing to
			// BitmapData.
			graphics.__softwareDirty = true;
		}

		graphics.__update(renderer.__worldTransform, pixelRatio, renderer.__inDraw);

		var width = Math.round(graphics.__width * pixelRatio);
		var height = Math.round(graphics.__height * pixelRatio);

		var renderable = (textEngine.border || textEngine.background || textEngine.text != null);
		var needsUpscaling = false;

		if (cairo != null)
		{
			// var surface:CairoImageSurface = cast cairo.target;
			var surface = graphics.__bitmap.getSurface();

			if (graphics.__softwareDirty && (width > surface.width || height > surface.height))
			{
				needsUpscaling = true;
			}

			if (!renderable || needsUpscaling || width <= 0 || height <= 0)
			{
				graphics.__cairo = null;
				graphics.__disposeBitmap();
				graphics.__visible = false;
				cairo = null;
			}
		}

		if (width <= 0
			|| height <= 0
			|| (!textField.__dirty && !graphics.__softwareDirty && (!graphics.__visible || graphics.__bitmap != null))
			|| !renderable)
		{
			textField.__dirty = false;
			return;
		}

		if (cairo == null)
		{
			var bitmapWidth = needsUpscaling ? Std.int(width * 1.25) : width;
			var bitmapHeight = needsUpscaling ? Std.int(height * 1.25) : height;

			if (Graphics.maxTextureWidth != null && bitmapWidth > Graphics.maxTextureWidth)
			{
				bitmapWidth = Graphics.maxTextureWidth;
			}

			if (Graphics.maxTextureHeight != null && bitmapHeight > Graphics.maxTextureHeight)
			{
				bitmapHeight = Graphics.maxTextureHeight;
			}

			var bitmap = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
			var surface = bitmap.getSurface();
			graphics.__cairo = new Cairo(surface);
			graphics.__visible = true;
			graphics.__managed = true;

			graphics.__disposeBitmap();
			graphics.__bitmap = bitmap;

			cairo = graphics.__cairo;
		}
		else
		{
			cairo.identityMatrix();
			cairo.resetClip();

			cairo.setOperator(CLEAR);
			cairo.paint();
			cairo.setOperator(OVER);
		}

		graphics.__bitmapScaleX = pixelRatio;
		graphics.__bitmapScaleY = pixelRatio;

		var options = new CairoFontOptions();

		if (textEngine.antiAliasType == ADVANCED && textEngine.sharpness == 400)
		{
			options.hintStyle = CairoHintStyle.NONE;
			options.hintMetrics = CairoHintMetrics.OFF;
			options.antialias = CairoAntialias.NONE;
		}
		else
		{
			options.hintStyle = CairoHintStyle.SLIGHT;
			options.hintMetrics = CairoHintMetrics.OFF;
			options.antialias = CairoAntialias.GOOD;
		}

		cairo.fontOptions = options;

		var matrix = Matrix.__pool.get();
		matrix.copyFrom(graphics.__renderTransform);
		matrix.scale(pixelRatio, pixelRatio);

		renderer.applyMatrix(matrix, cairo);

		Matrix.__pool.release(matrix);

		if (textEngine.border)
		{
			cairo.rectangle(0.5, 0.5, Std.int(bounds.width - 1), Std.int(bounds.height - 1));
		}
		else
		{
			cairo.rectangle(0, 0, bounds.width, bounds.height);
		}

		if (textEngine.background)
		{
			var color = textEngine.backgroundColor;
			var r = ((color & 0xFF0000) >>> 16) / 0xFF;
			var g = ((color & 0x00FF00) >>> 8) / 0xFF;
			var b = (color & 0x0000FF) / 0xFF;

			cairo.setSourceRGB(r, g, b);
			cairo.fillPreserve();
		}

		if (textEngine.border)
		{
			var color = textEngine.borderColor;
			var r = ((color & 0xFF0000) >>> 16) / 0xFF;
			var g = ((color & 0x00FF00) >>> 8) / 0xFF;
			var b = (color & 0x0000FF) / 0xFF;

			cairo.setSourceRGB(r, g, b);
			cairo.lineWidth = 1;
			cairo.stroke();
		}

		if (textEngine.text != null && textEngine.text != "")
		{
			cairo.rectangle(0, 0, bounds.width - (textField.border ? 1 : 0), bounds.height - (textField.border ? 1 : 0));
			cairo.clip();

			var text = textEngine.text;

			var scrollX = -textField.scrollH;
			var scrollY = 0.0;

			for (i in 0...textField.scrollV - 1)
			{
				scrollY -= textEngine.lineHeights[i];
			}

			var advance:Float;

			for (bullet in textEngine.bullets)
			{
				if (bullet.lineIndex < textField.scrollV - 1) continue;
				if (bullet.lineIndex > textEngine.bottomScrollV - 1) break;

				renderGroup(cairo, textEngine, bullet, TextEngine.BULLET, scrollX - bounds.x, scrollY - bounds.y);
			}

			for (group in textEngine.layoutGroups)
			{
				if (group.lineIndex < textField.scrollV - 1) continue;
				if (group.lineIndex > textEngine.bottomScrollV - 1) break;

				var glyphs = renderGroup(cairo, textEngine, group, text.substring(group.startIndex, group.endIndex), scrollX - bounds.x, scrollY - bounds.y);

				if (glyphs != null)
				{
					var font = textEngine.__font;

					if (textField.__caretIndex > -1 && textEngine.selectable)
					{
						if (textField.__selectionIndex == textField.__caretIndex)
						{
							if (textField.__showCursor
								&& group.startIndex <= textField.__caretIndex
								&& group.endIndex >= textField.__caretIndex)
							{
								advance = 0.0;

								for (i in 0...(textField.__caretIndex - group.startIndex))
								{
									if (group.positions.length <= i) break;
									advance += group.getAdvance(i);
								}

								var scrollY = 0.0;

								for (i in textField.scrollV...(group.lineIndex + 1))
								{
									scrollY += textEngine.lineHeights[i - 1];
								}

								cairo.moveTo(Math.floor(group.offsetX + advance) + 0.5 - textField.scrollH - bounds.x, scrollY + 2.5 - bounds.y);
								cairo.lineWidth = 1;
								cairo.lineTo(Math.floor(group.offsetX + advance)
									+ 0.5
									- textField.scrollH
									- bounds.x,
									scrollY
									+ textEngine.getCaretHeight(group)
									- 1
									- bounds.y);
								cairo.stroke();
							}
						}
						else if (textField.__showsSelection()
							&& ((group.startIndex <= textField.__caretIndex && group.endIndex >= textField.__caretIndex)
								|| (group.startIndex <= textField.__selectionIndex && group.endIndex >= textField.__selectionIndex)
								|| (group.startIndex > textField.__caretIndex && group.endIndex < textField.__selectionIndex)
								|| (group.startIndex > textField.__selectionIndex && group.endIndex < textField.__caretIndex)))
						{
							var selectionStart = Std.int(Math.min(textField.__selectionIndex, textField.__caretIndex));
							var selectionEnd = Std.int(Math.max(textField.__selectionIndex, textField.__caretIndex));

							if (group.startIndex > selectionStart)
							{
								selectionStart = group.startIndex;
							}

							if (group.endIndex < selectionEnd)
							{
								selectionEnd = group.endIndex;
							}

							var start:Rectangle;
							var end:Rectangle;

							start = textField.getCharBoundaries(selectionStart);

							if (selectionEnd >= group.endIndex)
							{
								end = textField.getCharBoundaries(group.endIndex - 1);

								if (end != null)
								{
									end.x += end.width + 2;
								}
							}
							else
							{
								end = textField.getCharBoundaries(selectionEnd);
							}

							if (start != null && end != null)
							{
								var inactive = textField.__showsInactiveSelection();
								var selectionHighlightColor = inactive ? INACTIVE_HIGHLIGHT_COLOR : textField.selectionHighlightColor;
								var r = ((selectionHighlightColor & 0xFF0000) >>> 16) / 0xFF;
								var g = ((selectionHighlightColor & 0x00FF00) >>> 8) / 0xFF;
								var b = (selectionHighlightColor & 0x0000FF) / 0xFF;
								cairo.setSourceRGB(r, g, b);
								cairo.rectangle(scrollX + start.x - bounds.x, start.y + scrollY, end.x - start.x, group.height);
								cairo.fill();

								var selectionTextColor = inactive ? INACTIVE_TEXT_COLOR : textField.selectionTextColor;
								var r = ((selectionTextColor & 0xFF0000) >>> 16) / 0xFF;
								var g = ((selectionTextColor & 0x00FF00) >>> 8) / 0xFF;
								var b = (selectionTextColor & 0x0000FF) / 0xFF;
								cairo.setSourceRGB(r, g, b);

								// TODO: draw only once

								var selectedGylphs:Array<CairoGlyph> = [];

								selectionStart -= group.startIndex;
								selectionEnd -= group.startIndex;
								if (selectionEnd > group.positions.length)
								{
									selectionEnd = group.positions.length;
								}

								// Not every position has a glyph
								var glyphIndex = 0;

								for (i in 0...selectionEnd)
								{
									var position = group.positions[i];
									if (position == null || position.glyph == 0) continue;
									if (i >= selectionStart) selectedGylphs.push(glyphs[glyphIndex]);
									glyphIndex++;
								}

								cairo.showGlyphs(selectedGylphs);

								// TODO: Avoid creating glyph array every time.
							}
						}
					}

					if (group.format.underline)
					{
						var underlineThickness:Float;
						if (font != null && font.underlineThickness != 0.0)
						{
							underlineThickness = (font.underlineThickness / font.unitsPerEM) * group.format.size;
						}
						else
						{
							underlineThickness = Math.max(1.0, 0.05 * group.format.size);
						}

						var underlinePosition:Float;
						if (font != null && font.underlinePosition != 0.0)
						{
							underlinePosition = -(font.underlinePosition / font.unitsPerEM) * group.format.size;
						}
						else
						{
							underlinePosition = Math.floor(group.ascent * 0.185) + 0.5;
						}

						cairo.newPath();
						cairo.lineWidth = underlineThickness;
						var x = group.offsetX + scrollX - bounds.x;
						var y = group.offsetY + scrollY + group.ascent - bounds.y + underlinePosition;
						cairo.moveTo(x, y);
						cairo.lineTo(x + group.width, y);
						cairo.stroke();
						cairo.closePath();
					}

					if (group.format.strikethrough)
					{
						#if (lime >= "8.3.0")
						var strikethroughThickness:Float;
						if (font != null && font.strikethroughThickness != 0.0)
						{
							strikethroughThickness = (font.strikethroughThickness / font.unitsPerEM) * group.format.size;
						}
						else
						{
							strikethroughThickness = Math.max(1.0, 0.05 * group.format.size);
						}
						var strikethroughPosition:Float;
						if (font != null && font.strikethroughPosition != 0.0)
						{
							strikethroughPosition = -(font.strikethroughPosition / font.unitsPerEM) * group.format.size;
						}
						else
						{
							strikethroughPosition = -group.ascent / 3.0;
						}
						#else
						var strikethroughThickness = Math.max(1.0, 0.05 * group.format.size);
						var strikethroughPosition = -group.ascent / 3.0;
						#end

						cairo.newPath();
						cairo.lineWidth = strikethroughThickness;
						var x = group.offsetX + scrollX - bounds.x;
						var y = group.offsetY + scrollY + group.ascent - bounds.y + strikethroughPosition;
						cairo.moveTo(x, y);
						cairo.lineTo(x + group.width, y);
						cairo.stroke();
						cairo.closePath();
					}
				}
			}
		}
		else if (textField.__caretIndex > -1 && textEngine.selectable && textField.__showCursor)
		{
			var scrollX = -textField.scrollH + (useTextBounds ? 0 : cursorOffsetX);
			var scrollY = 0.0;

			for (i in 0...textField.scrollV - 1)
			{
				scrollY += textEngine.lineHeights[i];
			}

			var color = textField.defaultTextFormat.color;
			var r = ((color & 0xFF0000) >>> 16) / 0xFF;
			var g = ((color & 0x00FF00) >>> 8) / 0xFF;
			var b = (color & 0x0000FF) / 0xFF;

			cairo.setSourceRGB(r, g, b);

			cairo.newPath();
			cairo.moveTo(scrollX + 2.5, scrollY + 2.5);
			cairo.lineWidth = 1;
			cairo.lineTo(scrollX + 2.5, scrollY
				+ TextEngine.getFormatHeight(textField.defaultTextFormat)
				- textField.defaultTextFormat.leading
				- 1);
			cairo.stroke();
			cairo.closePath();
		}

		graphics.__bitmap.image.dirty = true;
		graphics.__bitmap.image.version++;
		textField.__dirty = false;
		graphics.__softwareDirty = false;
		graphics.__dirty = false;
		#end
	}

	public static inline function renderDrawable(textField:TextField, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		renderer.__updateCacheBitmap(textField, textField.__dirty);

		if (textField.__cacheBitmap != null && !textField.__isCacheBitmapRender)
		{
			CairoBitmap.render(textField.__cacheBitmap, renderer);
		}
		else
		{
			// Drawn in 3D, the text is rasterized in its own space and drawn as a plane
			textField.__graphics.__renderIn3D = textField.__renderTransform3D != null;
			CairoTextField.render(textField, renderer, textField.__worldTransform);
			textField.__graphics.__renderIn3D = false;
			CairoDisplayObject.render(textField, renderer);
		}

		renderer.__renderEvent(textField);
		#end
	}

	public static inline function renderDrawableMask(textField:TextField, renderer:CairoRenderer):Void
	{
		CairoDisplayObject.renderDrawableMask(textField, renderer);
	}

	#if lime_cairo
	// Returns the glyphs that it has drawn, or null if there is no font
	private static function renderGroup(cairo:Cairo, textEngine:TextEngine, group:TextLayoutGroup, text:String, x:Float, y:Float):Array<CairoGlyph>
	{
		var color = group.format.color;
		var r = ((color & 0xFF0000) >>> 16) / 0xFF;
		var g = ((color & 0x00FF00) >>> 8) / 0xFF;
		var b = (color & 0x0000FF) / 0xFF;

		cairo.setSourceRGB(r, g, b);

		var font = TextEngine.getFontInstance(group.format);

		if (font == null || group.format.size == null) return null;

		if (textEngine.__cairoFont == null || textEngine.__font != font)
		{
			textEngine.__font = font;
			textEngine.__cairoFont = CairoFTFontFace.create(font, 0);
		}

		cairo.fontFace = textEngine.__cairoFont;
		cairo.setFontSize(Std.int(group.format.size));

		x += group.offsetX;
		y += group.offsetY + group.ascent;

		cairo.moveTo(x, y);

		var glyphs:Array<CairoGlyph> = [];

		#if openfl_cairo_show_text
		cairo.showText(text);
		#else
		// TODO: Improve performance

		cairo.translate(0, 0);

		for (position in group.positions)
		{
			if (position == null) continue;

			// A character that the font does not have, such as a tab, is not drawn but takes its room
			if (position.glyph != 0)
			{
				glyphs.push(new CairoGlyph(position.glyph, x + position.offset.x + 0.5, y - position.offset.y + 0.5));
			}

			x += position.advance.x;
			y -= position.advance.y;
		}

		cairo.showGlyphs(glyphs);
		#end

		return glyphs;
	}
	#end
}
#end

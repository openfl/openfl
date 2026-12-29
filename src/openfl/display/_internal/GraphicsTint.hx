package openfl.display._internal;

#if !flash
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.geom.ColorTransform;
import openfl.geom.Point;
#if (js && html5 && lime)
import lime._internal.graphics.ImageCanvasUtil;
#end

/**
	Draws a shape with the colors that its alpha and its color transform give.

	Flash changes the color of each fill and line before it draws them, and not the
	finished picture. So a fill shows through a half transparent one above it, soft
	edges stay soft with an alpha offset, and a gradient goes from one changed color
	to the next.

	Where that makes no difference, the picture of a shape is used as it is, so that it
	is not drawn again each time that the alpha changes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display._internal.DrawCommandBuffer)
@:access(openfl.display._internal.DrawCommandReader)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Graphics)
@:access(openfl.geom.ColorTransform)
@SuppressWarnings("checkstyle:FieldDocComment")
class GraphicsTint
{
	private static var reader:DrawCommandReader = new DrawCommandReader(null);
	private static var bitmaps:Array<BitmapData> = [];
	private static var copies:Array<BitmapData> = [];

	/**
		Whether the renderers that draw in software can do without a picture of the
		object whose colors are changed, as it has none of its own that they can't draw
		in other colors.
	**/
	public static function isSupported(object:DisplayObject):Bool
	{
		#if openfl_legacy_scale9grid
		return false;
		#else
		switch (object.__drawableType)
		{
			case DISPLAY_OBJECT, SHAPE, SPRITE, STAGE, SIMPLE_BUTTON:
			default:
				return false;
		}

		if (object.opaqueBackground != null) return false;

		// the children of an object with a blend mode are blended together there
		if (object.__children != null && object.__blendMode != null && object.__blendMode != NORMAL) return false;

		return object.__graphics == null || getLayers(object.__graphics) > 0;
		#end
	}

	/**
		To be called before a shape is drawn in software. Returns whether the picture has
		the changed colors then, and is to be drawn as it is. `always` is for renderers
		that can't change those of a picture.
	**/
	public static function update(graphics:Graphics, colorTransform:ColorTransform, alpha:Float, always:Bool):Bool
	{
		// As in Flash, in steps of 1/256, so that a shape is drawn again only for a change that can be seen
		inline function step(value:Float):Float return Math.fround(value * 256) / 256;

		alpha = step(alpha);
		var alphaOffset = Math.fround(colorTransform.alphaOffset);
		var redMultiplier = step(colorTransform.redMultiplier);
		var greenMultiplier = step(colorTransform.greenMultiplier);
		var blueMultiplier = step(colorTransform.blueMultiplier);
		var redOffset = Math.fround(colorTransform.redOffset);
		var greenOffset = Math.fround(colorTransform.greenOffset);
		var blueOffset = Math.fround(colorTransform.blueOffset);

		var hasOffset = redOffset != 0 || greenOffset != 0 || blueOffset != 0;
		var hasColor = hasOffset || redMultiplier != 1 || greenMultiplier != 1 || blueMultiplier != 1;
		var tinted = false;

		if (!graphics.__managed && (hasColor || alpha != 1 || alphaOffset != 0))
		{
			var layers = getLayers(graphics);

			if (layers > 0)
			{
				// colors that go past black or white have to end there before they are mixed
				tinted = alphaOffset != 0
					|| alpha > 1
					|| (alpha != 1 && layers > 1)
					|| (hasColor && always)
					|| (graphics.__hasMixedColors && (hasOffset || redMultiplier > 1 || greenMultiplier > 1 || blueMultiplier > 1));
			}
		}

		var tint = graphics.__tint;

		if (!tinted)
		{
			if (tint != null)
			{
				graphics.__tint = null;
				graphics.__softwareDirty = true;
			}
			return false;
		}

		if (tint == null) tint = graphics.__tint = new ColorTransform(0, 0, 0, 0);

		if (tint.redMultiplier != redMultiplier
			|| tint.greenMultiplier != greenMultiplier
			|| tint.blueMultiplier != blueMultiplier
			|| tint.alphaMultiplier != alpha
			|| tint.redOffset != redOffset
			|| tint.greenOffset != greenOffset
			|| tint.blueOffset != blueOffset
			|| tint.alphaOffset != alphaOffset)
		{
			tint.redMultiplier = redMultiplier;
			tint.greenMultiplier = greenMultiplier;
			tint.blueMultiplier = blueMultiplier;
			tint.alphaMultiplier = alpha;
			tint.redOffset = redOffset;
			tint.greenOffset = greenOffset;
			tint.blueOffset = blueOffset;
			tint.alphaOffset = alphaOffset;
			graphics.__softwareDirty = true;
		}

		return true;
	}

	/**
		For a shape that is drawn in its own colors, such as a mask.
	**/
	public static function clear(graphics:Graphics):Void
	{
		if (graphics.__tint == null) return;

		graphics.__tint = null;
		graphics.__softwareDirty = true;
	}

	/**
		The commands of a shape in the colors that they are to be drawn with. Once they are
		drawn, `release()` frees the bitmaps that were made for them.
	**/
	public static function getCommands(graphics:Graphics):DrawCommandBuffer
	{
		var commands = graphics.__commands;
		var tint = graphics.__tint;
		if (tint == null) return commands;

		var tinted = new DrawCommandBuffer();
		tinted.types = commands.types;
		tinted.b = commands.b;
		tinted.i = commands.i.copy();
		tinted.f = commands.f.copy();
		tinted.o = commands.o.copy();
		tinted.ff = commands.ff.copy();
		tinted.ii = commands.ii.copy();

		reader.reset();
		reader.buffer = commands;

		for (type in commands.types)
		{
			reader.skip(type);

			switch (type)
			{
				case BEGIN_FILL, LINE_STYLE:
					tinted.i[reader.iPos] = getColor(commands.i[reader.iPos], tint);
					tinted.f[reader.fPos] = getAlpha(commands.f[reader.fPos], tint);

				case BEGIN_GRADIENT_FILL, LINE_GRADIENT_STYLE:
					tinted.ii[reader.iiPos] = [for (color in commands.ii[reader.iiPos]) getColor(color, tint)];
					tinted.ff[reader.ffPos] = [for (alpha in commands.ff[reader.ffPos]) getAlpha(alpha, tint)];

				case BEGIN_BITMAP_FILL, LINE_BITMAP_STYLE:
					tinted.o[reader.oPos] = getBitmap(commands.o[reader.oPos], tint);

				default:
			}
		}

		reader.destroy();
		return tinted;
	}

	/**
		Frees the bitmaps that were made for the commands.
	**/
	public static function release():Void
	{
		if (copies.length == 0) return;

		for (copy in copies) copy.dispose();
		bitmaps = [];
		copies = [];
	}

	private static inline function getAlpha(alpha:Float, tint:ColorTransform):Float
	{
		return Math.max(0, Math.min(1, alpha * tint.alphaMultiplier + tint.alphaOffset / 255));
	}

	private static function getBitmap(bitmap:BitmapData, tint:ColorTransform):BitmapData
	{
		if (bitmap == null || bitmap.width == 0 || bitmap.height == 0) return bitmap;

		// One bitmap is often used for many fills, such as the parts of an atlas
		var index = bitmaps.indexOf(bitmap);
		if (index >= 0) return copies[index];

		var copy = new BitmapData(bitmap.width, bitmap.height, true, 0);
		#if (js && html5 && lime)
		if (isOnlyAlpha(tint))
		{
			// the browser does this without a look at each pixel
			ImageCanvasUtil.convertToCanvas(bitmap.image);
			ImageCanvasUtil.convertToCanvas(copy.image);
			var context = @:privateAccess copy.image.buffer.__srcContext;
			context.globalAlpha = tint.alphaMultiplier;
			context.drawImage(bitmap.image.src, 0, 0);
			context.globalAlpha = 1;
		}
		else
		#end
		{
			copy.copyPixels(bitmap, bitmap.rect, new Point());
			copy.colorTransform(copy.rect, tint);
		}

		bitmaps.push(bitmap);
		copies.push(copy);
		return copy;
	}

	#if (js && html5 && lime)
	private static function isOnlyAlpha(tint:ColorTransform):Bool
	{
		return tint.alphaMultiplier >= 0
			&& tint.alphaMultiplier <= 1
			&& tint.redMultiplier == 1
			&& tint.greenMultiplier == 1
			&& tint.blueMultiplier == 1
			&& tint.redOffset == 0
			&& tint.greenOffset == 0
			&& tint.blueOffset == 0
			&& tint.alphaOffset == 0;
	}
	#end

	private static function getColor(color:Int, tint:ColorTransform):Int
	{
		return (getComponent((color >> 16) & 0xFF, tint.redMultiplier, tint.redOffset) << 16)
			| (getComponent((color >> 8) & 0xFF, tint.greenMultiplier, tint.greenOffset) << 8)
			| getComponent(color & 0xFF, tint.blueMultiplier, tint.blueOffset);
	}

	private static inline function getComponent(value:Int, multiplier:Float, offset:Float):Int
	{
		return Std.int(Math.max(0, Math.min(255, value * multiplier + offset)));
	}

	// How many fills and lines there are that can be seen, 0 with something that can't be drawn in other colors
	private static function getLayers(graphics:Graphics):Int
	{
		if (graphics.__layers >= 0) return graphics.__layers;

		var layers = 0;
		var hasGradient = false;
		var isOpaque = true;
		var isSupported = true;

		reader.reset();
		reader.buffer = graphics.__commands;

		for (type in graphics.__commands.types)
		{
			switch (type)
			{
				case BEGIN_FILL:
					var c = reader.readBeginFill();
					if (c.alpha < 1) isOpaque = false;
					if (c.alpha >= 0.005) layers++;

				case BEGIN_GRADIENT_FILL, LINE_GRADIENT_STYLE:
					reader.skip(type);
					hasGradient = true;
					layers++;

				case BEGIN_BITMAP_FILL:
					var c = reader.readBeginBitmapFill();
					if (c.bitmap != null && !c.bitmap.readable) isSupported = false;
					if (c.bitmap != null && c.bitmap.transparent) isOpaque = false;
					layers++;

				case LINE_BITMAP_STYLE:
					var c = reader.readLineBitmapStyle();
					if (c.bitmap != null && !c.bitmap.readable) isSupported = false;
					if (c.bitmap != null && c.bitmap.transparent) isOpaque = false;
					layers++;

				case LINE_STYLE:
					var c = reader.readLineStyle();
					if (c.alpha < 1) isOpaque = false;
					if (c.thickness != null && c.alpha > 0) layers++;

				case BEGIN_SHADER_FILL, LINE_SHADER_STYLE, DRAW_GLYPHS:
					reader.skip(type);
					isSupported = false;

				default:
					reader.skip(type);
			}
		}

		reader.destroy();

		graphics.__hasMixedColors = hasGradient || (layers > 1 && !isOpaque);
		return graphics.__layers = !isSupported ? 0 : layers > 0 ? layers : 1;
	}
}
#end

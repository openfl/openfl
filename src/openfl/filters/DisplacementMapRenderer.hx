package openfl.filters;

#if (!flash && lime)
import lime.graphics.Image;
import openfl.display.BitmapDataChannel;
import openfl.Vector;

/**
	Moves the pixels of an image by the colors of a map, for `DisplacementMapFilter`.

	This is for the renderers without shaders and for `BitmapData.applyFilter()`. It gives the pixels that Flash gives.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class DisplacementMapRenderer
{
	// What counts as the source, and what comes from outside of it with the mode "color"
	private var sourceLeft:Int;
	private var sourceTop:Int;
	private var sourceWidth:Int;
	private var sourceHeight:Int;
	private var alphas:Vector<Int>;
	private var reds:Vector<Int>;
	private var greens:Vector<Int>;
	private var blues:Vector<Int>;

	private var usesColor:Bool;
	private var usesEdge:Bool;
	private var staysInside:Bool;

	/**
		@param source  The image with the pixels. It is copied, so the target may be the same image.
		@param left    Where in the image the source starts.
		@param color   The color for places outside of the source, not multiplied by its alpha.
	**/
	public function new(source:Image, left:Int, top:Int, width:Int, height:Int, mode:DisplacementMapFilterMode, color:Int, alpha:Int)
	{
		usesColor = mode == COLOR;
		staysInside = mode == IGNORE;
		usesEdge = staysInside || mode == CLAMP;
		sourceLeft = left;
		sourceTop = top;
		sourceWidth = width;
		sourceHeight = height;

		// the color is behind the last pixel
		var length = width * height + 1;
		alphas = new Vector<Int>(length, true);
		reds = new Vector<Int>(length, true);
		greens = new Vector<Int>(length, true);
		blues = new Vector<Int>(length, true);

		alphas[length - 1] = alpha;
		reds[length - 1] = __divide(((color >> 16) & 0xFF) * alpha);
		greens[length - 1] = __divide(((color >> 8) & 0xFF) * alpha);
		blues[length - 1] = __divide((color & 0xFF) * alpha);

		var data = source.data;
		var stride = source.buffer.stride;
		var isMultiplied = source.buffer.premultiplied;
		var isTransparent = source.transparent;
		var alphaOffset = getOffset(source, BitmapDataChannel.ALPHA);
		var redOffset = getOffset(source, BitmapDataChannel.RED);
		var greenOffset = getOffset(source, BitmapDataChannel.GREEN);
		var blueOffset = getOffset(source, BitmapDataChannel.BLUE);
		var index = 0;

		for (y in 0...height)
		{
			var from = (source.offsetY + top + y) * stride + (source.offsetX + left) * 4;

			for (x in 0...width)
			{
				var pixelAlpha:Int = isTransparent ? data[from + alphaOffset] : 0xFF;
				var red:Int = data[from + redOffset];
				var green:Int = data[from + greenOffset];
				var blue:Int = data[from + blueOffset];

				if (!isMultiplied && pixelAlpha != 0xFF)
				{
					red = __divide(red * pixelAlpha);
					green = __divide(green * pixelAlpha);
					blue = __divide(blue * pixelAlpha);
				}

				alphas[index] = pixelAlpha;
				reds[index] = red;
				greens[index] = green;
				blues[index] = blue;
				index++;
				from += 4;
			}
		}
	}

	/**
		Draws a part of the source, whose places count from its first pixel.

		@param map   The image with the map, or null if nothing is moved.
		@param mapX  Where the map starts in the source.
		@param toX   Where the target gets the first pixel of the source.
		@param pixelRatio  How many pixels of the source are one pixel of the map.
	**/
	public function draw(target:Image, map:Image, mapX:Int, mapY:Int, componentX:Int, componentY:Int, scaleX:Float, scaleY:Float, left:Int, top:Int,
			right:Int, bottom:Int, toX:Int, toY:Int, pixelRatio:Float = 1):Void
	{
		if (sourceWidth <= 0 || sourceHeight <= 0) return;

		left = __max(left, -toX);
		top = __max(top, -toY);
		right = __min(right, target.width - toX);
		bottom = __min(bottom, target.height - toY);

		var data = target.data;
		var stride = target.buffer.stride;
		var isMultiplied = target.buffer.premultiplied;
		var isTransparent = target.transparent;
		var alphaOffset = getOffset(target, BitmapDataChannel.ALPHA);
		var redOffset = getOffset(target, BitmapDataChannel.RED);
		var greenOffset = getOffset(target, BitmapDataChannel.GREEN);
		var blueOffset = getOffset(target, BitmapDataChannel.BLUE);

		var mapOffsetX = map == null ? -1 : getOffset(map, componentX);
		var mapOffsetY = map == null ? -1 : getOffset(map, componentY);
		var mapRight = map == null ? mapX : mapX + map.width;
		var mapBottom = map == null ? mapY : mapY + map.height;

		for (y in top...bottom)
		{
			var at = (target.offsetY + toY + y) * stride + (target.offsetX + toX + left) * 4;

			for (x in left...right)
			{
				var moveX = 0;
				var moveY = 0;
				var atX = pixelRatio == 1 ? x : Math.floor((x + 0.5) / pixelRatio);
				var atY = pixelRatio == 1 ? y : Math.floor((y + 0.5) / pixelRatio);

				if (atX >= mapX && atY >= mapY && atX < mapRight && atY < mapBottom)
				{
					if (mapOffsetX >= 0) moveX = Math.floor((getValue(map, atX - mapX, atY - mapY, mapOffsetX) - 128) * scaleX + 1e-6);
					if (mapOffsetY >= 0) moveY = Math.floor((getValue(map, atX - mapX, atY - mapY, mapOffsetY) - 128) * scaleY + 1e-6);
				}

				// 256 are one pixel
				var column = x + (moveX >> 8);
				var row = y + (moveY >> 8);
				var partX = moveX & 0xFF;
				var partY = moveY & 0xFF;

				if (staysInside)
				{
					// Flash still moves by the part of a pixel
					if (column < 0 || column >= sourceWidth) column = x;
					if (row < 0 || row >= sourceHeight) row = y;
				}

				var index = __getIndex(column, row);
				var alpha = alphas[index];
				var red = reds[index];
				var green = greens[index];
				var blue = blues[index];

				if (partX != 0 || partY != 0)
				{
					var index2 = __getIndex(column + 1, row);
					var index3 = __getIndex(column, row + 1);
					var index4 = __getIndex(column + 1, row + 1);

					// the fractions are left out here, so that colors come out a little darker at times
					var weight = ((256 - partX) * (256 - partY)) >> 8;
					var weight2 = (partX * (256 - partY)) >> 8;
					var weight3 = ((256 - partX) * partY) >> 8;
					var weight4 = (partX * partY) >> 8;

					alpha = (alpha * weight + alphas[index2] * weight2 + alphas[index3] * weight3 + alphas[index4] * weight4) >> 8;
					red = (red * weight + reds[index2] * weight2 + reds[index3] * weight3 + reds[index4] * weight4) >> 8;
					green = (green * weight + greens[index2] * weight2 + greens[index3] * weight3 + greens[index4] * weight4) >> 8;
					blue = (blue * weight + blues[index2] * weight2 + blues[index3] * weight3 + blues[index4] * weight4) >> 8;
				}

				if (!isTransparent)
				{
					alpha = 0xFF;
				}
				else if (!isMultiplied && alpha != 0 && alpha != 0xFF)
				{
					red = __min(0xFF, Std.int((red * 0x1FE + alpha) / (alpha * 2)));
					green = __min(0xFF, Std.int((green * 0x1FE + alpha) / (alpha * 2)));
					blue = __min(0xFF, Std.int((blue * 0x1FE + alpha) / (alpha * 2)));
				}

				data[at + alphaOffset] = alpha;
				data[at + redOffset] = red;
				data[at + greenOffset] = green;
				data[at + blueOffset] = blue;
				at += 4;
			}
		}

		target.dirty = true;
		target.version++;
	}

	/**
		Where the bytes of a pixel have this channel, or -1 if there is no such channel.
	**/
	public static function getOffset(image:Image, channel:Int):Int
	{
		var isAlphaFirst = image.buffer.format == ARGB32;
		var isBlueFirst = image.buffer.format == BGRA32;

		return switch (channel)
		{
			case BitmapDataChannel.RED: isAlphaFirst ? 1 : isBlueFirst ? 2 : 0;
			case BitmapDataChannel.GREEN: isAlphaFirst ? 2 : 1;
			case BitmapDataChannel.BLUE: isAlphaFirst ? 3 : isBlueFirst ? 0 : 2;
			case BitmapDataChannel.ALPHA: isAlphaFirst ? 0 : 3;
			default: -1;
		}
	}

	/**
		The value of a channel as Flash reads it, not multiplied by the alpha.
	**/
	public static function getValue(image:Image, x:Int, y:Int, offset:Int):Int
	{
		var data = image.data;
		var from = (image.offsetY + y) * image.buffer.stride + (image.offsetX + x) * 4;
		var alphaOffset = image.buffer.format == ARGB32 ? 0 : 3;
		var value:Int = data[from + offset];
		if (offset == alphaOffset) return image.transparent ? value : 0xFF;

		var alpha:Int = data[from + alphaOffset];
		if (alpha == 0xFF || !image.transparent) return value;
		if (alpha == 0) return 0;
		if (!image.buffer.premultiplied) return value;

		return __min(0xFF, (value * Std.int(0xFF00 / alpha) + 127) >> 8);
	}

	private function __getIndex(column:Int, row:Int):Int
	{
		if (column < 0 || row < 0 || column >= sourceWidth || row >= sourceHeight)
		{
			if (usesColor) return sourceWidth * sourceHeight;

			if (usesEdge)
			{
				column = column < 0 ? 0 : __min(column, sourceWidth - 1);
				row = row < 0 ? 0 : __min(row, sourceHeight - 1);
			}
			else
			{
				column %= sourceWidth;
				if (column < 0) column += sourceWidth;
				row %= sourceHeight;
				if (row < 0) row += sourceHeight;
			}
		}

		return row * sourceWidth + column;
	}

	private static inline function __divide(value:Int):Int
	{
		return Std.int((value + 127) / 0xFF);
	}

	private static inline function __max(a:Int, b:Int):Int
	{
		return a > b ? a : b;
	}

	private static inline function __min(a:Int, b:Int):Int
	{
		return a < b ? a : b;
	}
}
#end

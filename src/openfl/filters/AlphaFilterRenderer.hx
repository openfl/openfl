package openfl.filters;

#if (!flash && lime)
import haxe.io.Bytes;
import lime.graphics.Image;

/**
	Draws the filters that give a blurred copy of an object's alpha their own colors: glow, drop shadow, bevel,
	gradient glow and gradient bevel.

	This is for the renderers without shaders and for BitmapData.applyFilter(). It gives the pixels that Flash gives.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class AlphaFilterRenderer
{
	/** The alpha is the place in 256 colors. **/
	public static inline var GLOW:Int = 0;

	/** What is missing from the alpha is the place in 256 colors. **/
	public static inline var INNER_GLOW:Int = 1;

	/** The difference between both sides is the place in 511 colors, with none at 255. **/
	public static inline var BEVEL:Int = 2;

	/** Half the difference between both sides is the place in 256 colors, with none at 128. **/
	public static inline var GRADIENT_BEVEL:Int = 3;

	/** The object is over the colors. **/
	public static inline var OUTER:Int = 0;

	/** The colors are over the object, and only there. **/
	public static inline var INNER:Int = 1;

	/** The colors are over the object and around it. **/
	public static inline var FULL:Int = 2;

	private var alphas:Bytes;
	private var height:Int;
	private var line:Array<Int>;
	private var marginX:Int;
	private var marginY:Int;
	private var width:Int;

	private function new(image:Image, blurX:Float, blurY:Float, quality:Int)
	{
		var passesX = BoxBlurShader.getNumPasses(blurX, quality);
		var passesY = BoxBlurShader.getNumPasses(blurY, quality);

		// what a pass moves past the edge of the image can come back in the next one
		marginX = passesX * Math.ceil(blurX / 2);
		marginY = passesY * Math.ceil(blurY / 2);
		width = image.width + marginX * 2;
		height = image.height + marginY * 2;
		alphas = Bytes.alloc(width * height);
		line = [];

		#if (sys && !neko)
		alphas.fill(0, alphas.length, 0);
		#end

		var data = image.data;
		var stride = image.buffer.stride;
		var first = (image.buffer.format == ARGB32 ? 0 : 3) + image.offsetY * stride + image.offsetX * 4;

		for (y in 0...image.height)
		{
			var from = first + y * stride;
			var to = (y + marginY) * width + marginX;

			for (x in 0...image.width)
			{
				alphas.set(to + x, data[from + x * 4]);
			}
		}

		for (i in 0...passesX)
		{
			for (y in 0...height)
			{
				__blur(y * width, 1, width, blurX);
			}
		}

		for (i in 0...passesY)
		{
			for (x in 0...width)
			{
				__blur(x, width, height, blurY);
			}
		}
	}

	/**
		Draws the object and the colors of a filter.

		@param target      The image that gets both. What it holds is replaced.
		@param object      The image with the object, as large as `target`. It stays as it is.
		@param ramp        The colors, not multiplied by their alpha.
		@param kind        How a color is chosen: `GLOW`, `INNER_GLOW`, `BEVEL` or `GRADIENT_BEVEL`.
		@param place       Where the colors are: `OUTER`, `INNER` or `FULL`.
		@param knockout    Whether the object is cut out of the colors.
		@param hideObject  Whether the object is left out, but not cut out of the colors.
	**/
	public static function draw(target:Image, object:Image, ramp:Array<Int>, kind:Int, blurX:Float, blurY:Float, quality:Int, strength:Float,
			offsetX:Float, offsetY:Float, place:Int, knockout:Bool, hideObject:Bool = false):Void
	{
		// Flash keeps sixteenths of a pixel
		blurX = Math.floor(blurX * 16) / 16;
		blurY = Math.floor(blurY * 16) / 16;

		var blurred = new AlphaFilterRenderer(object, blurX, blurY, quality);
		var colors = __multiply(ramp);

		var objectData = object.data;
		var objectStride = object.buffer.stride;
		var objectFirst = object.offsetY * objectStride + object.offsetX * 4;
		var objectOrder = __getOrder(object);
		var isObjectMultiplied = object.buffer.premultiplied;

		var targetData = target.data;
		var targetStride = target.buffer.stride;
		var targetFirst = target.offsetY * targetStride + target.offsetX * 4;
		var targetOrder = __getOrder(target);
		var isTargetMultiplied = target.buffer.premultiplied;

		var objectA = objectOrder[0];
		var objectR = objectOrder[1];
		var objectG = objectOrder[2];
		var objectB = objectOrder[3];
		var targetA = targetOrder[0];
		var targetR = targetOrder[1];
		var targetG = targetOrder[2];
		var targetB = targetOrder[3];

		var mixing = __getMixing(place, knockout, hideObject);
		var isBevel = kind == BEVEL || kind == GRADIENT_BEVEL;
		// both offsets of nearly every filter are whole numbers
		var isWhole = offsetX == Math.ffloor(offsetX) && offsetY == Math.ffloor(offsetY);
		var wholeX = Std.int(offsetX);
		var wholeY = Std.int(offsetY);

		for (y in 0...target.height)
		{
			var objectAt = objectFirst + y * objectStride;
			var targetAt = targetFirst + y * targetStride;

			for (x in 0...target.width)
			{
				var index = isWhole ? blurred.__getPixel(x - wholeX, y - wholeY) : blurred.__getAlpha(x - offsetX, y - offsetY);

				if (isBevel)
				{
					var other = isWhole ? blurred.__getPixel(x + wholeX, y + wholeY) : blurred.__getAlpha(x + offsetX, y + offsetY);
					var difference = (other - index) * strength;

					if (kind == GRADIENT_BEVEL)
					{
						index = Math.floor((256 + difference) / 2);
						if (index < 0) index = 0;
						else if (index > 0xFF) index = 0xFF;
					}
					else
					{
						index = 0xFF + (difference < -0xFF ? -0xFF : difference > 0xFF ? 0xFF : Std.int(difference));
					}
				}
				else
				{
					if (kind == INNER_GLOW) index = 0xFF - index;
					var level = index * strength;
					index = level > 0xFF ? 0xFF : Std.int(level);
				}

				var color = colors[index];
				var filterAlpha = color >>> 24;
				var objectAlpha:Int = objectData[objectAt + objectA];
				var alpha = 0;
				var red = 0;
				var green = 0;
				var blue = 0;

				if (filterAlpha != 0 || objectAlpha != 0)
				{
					red = objectData[objectAt + objectR];
					green = objectData[objectAt + objectG];
					blue = objectData[objectAt + objectB];

					if (!isObjectMultiplied && objectAlpha != 0xFF)
					{
						red = __divide(red * objectAlpha);
						green = __divide(green * objectAlpha);
						blue = __divide(blue * objectAlpha);
					}

					alpha = __mix(mixing, filterAlpha, filterAlpha, objectAlpha, objectAlpha);
					if (alpha > 0xFF) alpha = 0xFF;

					// no color is more than its alpha
					red = __mix(mixing, (color >> 16) & 0xFF, filterAlpha, red, objectAlpha);
					if (red > alpha) red = alpha;
					green = __mix(mixing, (color >> 8) & 0xFF, filterAlpha, green, objectAlpha);
					if (green > alpha) green = alpha;
					blue = __mix(mixing, color & 0xFF, filterAlpha, blue, objectAlpha);
					if (blue > alpha) blue = alpha;

					if (!isTargetMultiplied && alpha != 0 && alpha != 0xFF)
					{
						red = Std.int((red * 0x1FE + alpha) / (alpha * 2));
						green = Std.int((green * 0x1FE + alpha) / (alpha * 2));
						blue = Std.int((blue * 0x1FE + alpha) / (alpha * 2));
					}
				}

				targetData[targetAt + targetA] = alpha;
				targetData[targetAt + targetR] = red;
				targetData[targetAt + targetG] = green;
				targetData[targetAt + targetB] = blue;

				objectAt += 4;
				targetAt += 4;
			}
		}

		target.dirty = true;
		target.version++;
	}

	/**
		Colors that go from one with all of its alpha at the start, over none in the middle, to another at the end.
	**/
	public static function getBevelRamp(shadowColor:Int, shadowAlpha:Float, highlightColor:Int, highlightAlpha:Float):Array<Int>
	{
		var shadow = getRamp(shadowColor, shadowAlpha);
		shadow.reverse();
		// the color without alpha is there only once
		shadow.pop();

		return shadow.concat(getRamp(highlightColor, highlightAlpha));
	}

	/**
		One color, from no alpha to all of its alpha.
	**/
	public static function getRamp(color:Int, alpha:Float):Array<Int>
	{
		var most = Std.int(alpha * 0xFF);

		return [for (i in 0...256) (((most * (i + 1)) >> 8) << 24) | (color & 0xFFFFFF)];
	}

	private static function __getMixing(place:Int, knockout:Bool, hideObject:Bool):Int
	{
		if (place == INNER) return knockout || hideObject ? 1 : 0;
		if (place == OUTER && knockout) return 3;
		if (knockout || hideObject) return 5;
		return place == OUTER ? 2 : 4;
	}

	// one part of a pixel, from the filter's color and from the object, both multiplied by their alpha
	private static inline function __mix(mixing:Int, filter:Int, filterAlpha:Int, object:Int, objectAlpha:Int):Int
	{
		return switch (mixing)
		{
			// the filter over the object, only there
			case 0: __divide(filter * objectAlpha) + __divide(object * (0xFF - filterAlpha));
			case 1: __divide(filter * objectAlpha);
			// the object over the filter
			case 2: object + ((filter * (0x100 - objectAlpha)) >> 8);
			case 3: __divide(filter * (0xFF - objectAlpha));
			// the filter over the object, and around it
			case 4: filter + ((object * (0x100 - filterAlpha)) >> 8);
			default: filter;
		}
	}

	private static function __multiply(ramp:Array<Int>):Array<Int>
	{
		var colors:Array<Int> = [];

		for (color in ramp)
		{
			var alpha = color >>> 24;
			var red = (((color >> 16) & 0xFF) * (alpha + 1)) >> 8;
			var green = (((color >> 8) & 0xFF) * (alpha + 1)) >> 8;
			var blue = ((color & 0xFF) * (alpha + 1)) >> 8;

			colors.push((alpha << 24) | (red << 16) | (green << 8) | blue);
		}

		return colors;
	}

	// n / 255 to the nearest
	private static inline function __divide(value:Int):Int
	{
		return Std.int((value + 127) / 0xFF);
	}

	// where alpha, red, green and blue are in a pixel
	private static function __getOrder(image:Image):Array<Int>
	{
		return switch (image.buffer.format)
		{
			case ARGB32: [0, 1, 2, 3];
			case BGRA32: [3, 2, 1, 0];
			default: [3, 0, 1, 2];
		}
	}

	private function __blur(first:Int, step:Int, length:Int, blur:Float):Void
	{
		// how many pixels on each side are all inside of the box, and the part of the next one that is
		var count = Std.int((blur - 1) / 2);
		var part = (blur - 1) / 2 - count;

		var start = length;
		var end = -1;
		var at = first;

		for (i in 0...length)
		{
			var alpha = alphas.get(at);
			line[i] = alpha;

			if (alpha != 0)
			{
				if (start == length) start = i;
				end = i;
			}

			at += step;
		}

		if (end == -1) return;

		// further away there is nothing
		start -= count + 1;
		end += count + 2;
		if (start < 0) start = 0;
		if (end > length) end = length;

		var sum = 0;

		for (i in start - count...start + count)
		{
			if (i >= 0 && i < length) sum += line[i];
		}

		at = first + start * step;

		for (i in start...end)
		{
			var before = i - count - 1;
			var after = i + count + 1;

			if (after <= length) sum += line[after - 1];

			var ends = (before >= 0 ? line[before] : 0) + (after < length ? line[after] : 0);

			// rounded down, and the small number is for what a Float leaves out
			alphas.set(at, Std.int((sum + ends * part) / blur + 0.000001));

			if (before >= -1) sum -= line[before + 1];
			at += step;
		}
	}

	private function __getAlpha(x:Float, y:Float):Int
	{
		var left = Math.floor(x);
		var top = Math.floor(y);
		var partX = x - left;
		var partY = y - top;

		if (partX == 0 && partY == 0) return __getPixel(left, top);

		var above = __getPixel(left, top) * (1 - partX) + __getPixel(left + 1, top) * partX;
		var below = __getPixel(left, top + 1) * (1 - partX) + __getPixel(left + 1, top + 1) * partX;

		return Std.int(above * (1 - partY) + below * partY + 0.000001);
	}

	private inline function __getPixel(x:Int, y:Int):Int
	{
		x += marginX;
		y += marginY;
		return x < 0 || y < 0 || x >= width || y >= height ? 0 : alphas.get(y * width + x);
	}
}
#end

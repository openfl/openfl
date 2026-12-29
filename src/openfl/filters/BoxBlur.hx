package openfl.filters;

#if !flash
import haxe.io.Bytes;
#if lime
#if (js && html5)
import lime._internal.graphics.ImageCanvasUtil;
#end
import lime.graphics.Image;
#end

/**
	The blur of the filters without shaders. It gives the numbers that Flash gives: each pass gives every pixel the
	average of those in a box around it that is as wide as `blurX`, or as high as `blurY`. The pixels at both ends count
	for the part of them that is inside the box.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class BoxBlur
{
	// How far a blur goes for each pixel of its size, for quality 1 to 15: 1.05, 1.35 and so on as Flash has them, in single precision
	private static var reaches:Array<Float> = [
		0.5, 1.04999995, 1.35000002, 1.54999995, 1.75, 1.89999998, 2, 2.0999999, 2.20000005, 2.29999995, 2.5, 3, 3, 3.5, 3.5
	];

	/**
		Flash keeps sixteenths of a pixel.
	**/
	public static inline function getSize(blur:Float):Float
	{
		return Math.floor(blur * 16) / 16;
	}

	/**
		How many pixels there have to be on each side of an image. What a pass moves past the edge can come back in the
		next one.
	**/
	public static function getMargin(blur:Float, quality:Int):Int
	{
		return BoxBlurShader.getNumPasses(blur, quality) * Math.ceil(blur / 2);
	}

	/**
		How many pixels around what is blurred Flash writes too.
	**/
	public static function getReach(blur:Float, quality:Int):Int
	{
		return quality <= 0 ? 0 : Math.floor(getExactReach(blur, quality) + 0.75);
	}

	/**
		The same before it is rounded.
	**/
	public static function getExactReach(blur:Float, quality:Int):Float
	{
		return Math.max(1, blur) * reaches[quality > 15 ? 14 : quality - 1];
	}

	#if lime
	/**
		Blurs all four channels of an image.

		@param target       The image that gets the blurred one. What it holds is replaced.
		@param source       The image to blur, as large as `target`. It can be the same one.
		@param repeatEdges  Whether what is outside is as the pixels at the edge. If not it is transparent.
	**/
	public static function draw(target:Image, source:Image, blurX:Float, blurY:Float, quality:Int, repeatEdges:Bool):Void
	{
		blurX = getSize(blurX);
		blurY = getSize(blurY);

		#if (js && html5)
		// An image that was shown is a canvas, which hides what is written into its data
		ImageCanvasUtil.convertToData(source);
		ImageCanvasUtil.convertToData(target);
		#end

		var width = source.width;
		var height = source.height;
		var bytes = Bytes.alloc(width * height * 4);

		var data = source.data;
		var stride = source.buffer.stride;
		var first = source.offsetY * stride + source.offsetX * 4;
		var order = getOrder(source);
		var a = order[0];
		var r = order[1];
		var g = order[2];
		var b = order[3];
		var isMultiplied = source.buffer.premultiplied;

		for (y in 0...height)
		{
			var from = first + y * stride;
			var to = y * width * 4;

			for (x in 0...width)
			{
				var alpha:Int = data[from + a];
				var red:Int = data[from + r];
				var green:Int = data[from + g];
				var blue:Int = data[from + b];

				if (!isMultiplied && alpha != 0xFF)
				{
					red = Std.int((red * alpha + 127) / 0xFF);
					green = Std.int((green * alpha + 127) / 0xFF);
					blue = Std.int((blue * alpha + 127) / 0xFF);
				}

				bytes.set(to, alpha);
				bytes.set(to + 1, red);
				bytes.set(to + 2, green);
				bytes.set(to + 3, blue);

				from += 4;
				to += 4;
			}
		}

		blur(bytes, width, height, 4, blurX, blurY, quality, repeatEdges);

		data = target.data;
		stride = target.buffer.stride;
		first = target.offsetY * stride + target.offsetX * 4;
		order = getOrder(target);
		a = order[0];
		r = order[1];
		g = order[2];
		b = order[3];
		isMultiplied = target.buffer.premultiplied;

		for (y in 0...height)
		{
			var from = y * width * 4;
			var to = first + y * stride;

			for (x in 0...width)
			{
				var alpha = bytes.get(from);
				var red = bytes.get(from + 1);
				var green = bytes.get(from + 2);
				var blue = bytes.get(from + 3);

				if (!isMultiplied && alpha != 0 && alpha != 0xFF)
				{
					red = Std.int((red * 0x1FE + alpha) / (alpha * 2));
					green = Std.int((green * 0x1FE + alpha) / (alpha * 2));
					blue = Std.int((blue * 0x1FE + alpha) / (alpha * 2));
				}

				data[to + a] = alpha;
				data[to + r] = red;
				data[to + g] = green;
				data[to + b] = blue;

				from += 4;
				to += 4;
			}
		}

		target.dirty = true;
		target.version++;
	}

	/**
		Where alpha, red, green and blue are in a pixel.
	**/
	public static function getOrder(image:Image):Array<Int>
	{
		return switch (image.buffer.format)
		{
			case ARGB32: [0, 1, 2, 3];
			case BGRA32: [3, 2, 1, 0];
			default: [3, 0, 1, 2];
		}
	}
	#end

	/**
		Blurs bytes in place.

		@param bytes        The rows of an image, one byte for each channel of a pixel.
		@param channels     How many channels there are. Colors have to be multiplied by their alpha.
		@param repeatEdges  Whether what is outside is as the bytes at the edge. If not it is 0.
	**/
	public static function blur(bytes:Bytes, width:Int, height:Int, channels:Int, blurX:Float, blurY:Float, quality:Int, repeatEdges:Bool = false):Void
	{
		var line:Array<Int> = [];
		var stride = width * channels;

		for (i in 0...BoxBlurShader.getNumPasses(blurX, quality))
		{
			for (y in 0...height)
			{
				for (channel in 0...channels)
				{
					blurLine(bytes, line, y * stride + channel, channels, width, blurX, repeatEdges);
				}
			}
		}

		for (i in 0...BoxBlurShader.getNumPasses(blurY, quality))
		{
			for (x in 0...stride)
			{
				blurLine(bytes, line, x, stride, height, blurY, repeatEdges);
			}
		}
	}

	private static function blurLine(bytes:Bytes, line:Array<Int>, first:Int, step:Int, length:Int, blur:Float, repeatEdges:Bool):Void
	{
		// how many pixels on each side are all inside of the box, and the part of the next one that is
		var count = Std.int((blur - 1) / 2);
		var part = (blur - 1) / 2 - count;
		var scale = 1 / blur;

		var start = length;
		var end = -1;
		var at = first;

		for (i in 0...length)
		{
			var value = bytes.get(at);
			line[i] = value;

			if (value != 0)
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

		var last = length - 1;
		var left = repeatEdges ? line[0] : 0;
		var right = repeatEdges ? line[last] : 0;
		var sum = 0;

		for (i in start - count...start + count + 1)
		{
			sum += i < 0 ? left : i > last ? right : line[i];
		}

		at = first + start * step;

		for (i in start...end)
		{
			var before = i - count - 1;
			var after = i + count + 1;
			var next = after > last ? right : line[after];

			// rounded down, and the small number is for what a Float leaves out
			bytes.set(at, Std.int((sum + ((before < 0 ? left : line[before]) + next) * part) * scale + 0.000001));

			sum += next - (before < -1 ? left : line[before + 1]);
			at += step;
		}
	}
}
#end

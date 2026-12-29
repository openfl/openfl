package openfl.filters;

#if !flash
import openfl.display.BitmapData;
import openfl.errors.TypeError;

/**
	The colors, alphas and ratios of GradientGlowFilter and GradientBevelFilter.

	As in Flash, there are as many alphas and ratios as there are colors, and no more than 16.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:dox(hide) @:noCompletion class GradientColors
{
	private static inline var MOST_COLORS = 16;

	public var alphas(get, set):Array<Float>;
	public var colors(get, set):Array<Int>;
	public var ratios(get, set):Array<Int>;

	// from 0 to 255, as Flash keeps them
	private var __alphas:Array<Int>;
	private var __bitmapData:BitmapData;
	private var __colors:Array<Int>;
	// how many of the 16 values are used. As in Flash, those that are not used stay for when there are more colors
	private var __length:Int;
	private var __ratios:Array<Int>;

	public function new(colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>)
	{
		__alphas = [for (i in 0...MOST_COLORS) 0];
		__colors = [for (i in 0...MOST_COLORS) 0];
		__length = 0;
		__ratios = [for (i in 0...MOST_COLORS) 0];

		if (colors != null) this.colors = colors;
		if (alphas != null) this.alphas = alphas;
		if (ratios != null) this.ratios = ratios;
	}

	/**
		The gradient as 256 colors with their alpha, from the ratio 0 to the ratio 255.
	**/
	public function getRamp():Array<Int>
	{
		if (__length == 0) return [for (i in 0...256) 0];

		var ramp:Array<Int> = [];

		while (ramp.length <= __ratios[0])
		{
			ramp.push(__mix(0, 0, 0));
		}

		for (i in 1...__length)
		{
			var start = ramp.length - 1;
			var length = __ratios[i] - start;

			if (length <= 0)
			{
				// one step for a ratio that does not come after the one before it
				ramp.push(__mix(i - 1, i - 1, 0));
				continue;
			}

			for (j in 1...length + 1)
			{
				ramp.push(__mix(i - 1, i, j / length));
			}
		}

		var last = __length - 1;

		while (ramp.length < 256)
		{
			ramp.push(__mix(last, last, 0));
		}

		return ramp;
	}

	/**
		The gradient as an image that is 256 pixels wide and 1 pixel high.
	**/
	public function getBitmapData():BitmapData
	{
		if (__bitmapData == null)
		{
			__bitmapData = new BitmapData(256, 1, true, 0);

			var ramp = getRamp();

			for (i in 0...256)
			{
				__bitmapData.setPixel32(i, 0, ramp[i]);
			}
		}

		return __bitmapData;
	}

	private function __mix(from:Int, to:Int, part:Float):Int
	{
		var alpha = __mixPart(__alphas[from], __alphas[to], part);
		var red = __mixPart((__colors[from] >> 16) & 0xFF, (__colors[to] >> 16) & 0xFF, part);
		var green = __mixPart((__colors[from] >> 8) & 0xFF, (__colors[to] >> 8) & 0xFF, part);
		var blue = __mixPart(__colors[from] & 0xFF, __colors[to] & 0xFF, part);

		return (alpha << 24) | (red << 16) | (green << 8) | blue;
	}

	private static inline function __mixPart(from:Int, to:Int, part:Float):Int
	{
		// the small number is for what a Float leaves out
		return Std.int(from + (to - from) * part + 0.000001);
	}

	// Get & Set Methods
	private function get_alphas():Array<Float>
	{
		return [for (i in 0...__length) __alphas[i] / 0xFF];
	}

	private function set_alphas(value:Array<Float>):Array<Float>
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter alphas Array must be non-null.", 2007);
		}

		for (i in 0...__length)
		{
			// the colors that are left are opaque
			__alphas[i] = i >= value.length ? 0xFF : value[i] > 0 ? (value[i] > 1 ? 0xFF : Std.int(value[i] * 0xFF)) : 0;
		}

		__bitmapData = null;
		return value;
	}

	private function get_colors():Array<Int>
	{
		return __colors.slice(0, __length);
	}

	private function set_colors(value:Array<Int>):Array<Int>
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter colors Array must be non-null.", 2007);
		}

		__length = value.length > MOST_COLORS ? MOST_COLORS : value.length;

		for (i in 0...__length)
		{
			__colors[i] = value[i] & 0xFFFFFF;
		}

		__bitmapData = null;
		return value;
	}

	private function get_ratios():Array<Int>
	{
		return __ratios.slice(0, __length);
	}

	private function set_ratios(value:Array<Int>):Array<Int>
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter ratios must be non-null.", 2007);
		}

		if (value.length < __length) __length = value.length;

		for (i in 0...__length)
		{
			__ratios[i] = value[i] < 0 ? 0 : value[i] > 0xFF ? 0xFF : value[i];
		}

		__bitmapData = null;
		return value;
	}
}
#end

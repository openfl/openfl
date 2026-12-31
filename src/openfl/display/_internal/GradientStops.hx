package openfl.display._internal;

#if !flash
import openfl.display.InterpolationMethod;
import openfl.geom.Matrix;

/**
	The color stops that Cairo or a canvas gets for a gradient. Both can only mix colors as they are, so for
	`InterpolationMethod.LINEAR_RGB`, which mixes them as light, there are more stops, near enough to each other that the
	colors between them come out right. With `InterpolationMethod.RGB`, they are the ones of the gradient.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class GradientStops
{
	// How many pieces there are between two stops: with 16, a channel is at most 2 of 255 away
	private static inline var PIECES:Int = 16;

	public var alphas(default, null):Array<Float>;
	public var colors(default, null):Array<Int>;
	// How far the gradient is moved, in the space of the shape
	public var offsetX(default, null):Float = 0;
	public var offsetY(default, null):Float = 0;
	// From 0 to 255, but not only whole numbers
	public var ratios(default, null):Array<Float>;

	public function new(colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, interpolationMethod:InterpolationMethod,
			renderTransform:Matrix)
	{
		this.colors = [];
		this.alphas = [];
		this.ratios = [];

		var isLinear = interpolationMethod == InterpolationMethod.LINEAR_RGB;

		if (isLinear && renderTransform != null)
		{
			// Flash takes the color at the corner of a pixel, Cairo and a canvas at its center. Near black, colors change
			// so fast that this shows: half a pixel is 23 of 255 there, when the gradient is 56 pixels long.
			offsetX = 0.5 / renderTransform.a;
			offsetY = 0.5 / renderTransform.d;
		}

		for (i in 0...colors.length)
		{
			var ratio:Float = ratios[i];
			if (ratio < 0) ratio = 0;
			else if (ratio > 0xFF) ratio = 0xFF;

			if (!isLinear)
			{
				add(colors[i], alphas[i], ratio);
				continue;
			}

			if (i > 0 && colors[i] != colors[i - 1])
			{
				var lastRatio = this.ratios[this.ratios.length - 1];
				if (ratio > lastRatio)
				{
					for (j in 1...PIECES)
					{
						// Dark colors change fastest, and either end may be the dark one: the stops are closer together at both
						var position = j / PIECES;
						position = position < 0.5 ? 4 * position * position * position : 1 - 4 * (1 - position) * (1 - position) * (1 - position);
						add(mix(colors[i - 1], colors[i], position), alphas[i - 1] + (alphas[i] - alphas[i - 1]) * position,
							lastRatio + (ratio - lastRatio) * position);
					}
				}
			}

			add(mix(colors[i], colors[i], 0), alphas[i], ratio);
		}
	}

	private function add(color:Int, alpha:Float, ratio:Float):Void
	{
		colors.push(color);
		alphas.push(alpha);
		ratios.push(ratio);
	}

	private static function mix(from:Int, to:Int, position:Float):Int
	{
		return (mixChannel((from >> 16) & 0xFF, (to >> 16) & 0xFF, position) << 16) | (mixChannel((from >> 8) & 0xFF, (to >> 8) & 0xFF,
			position) << 8) | mixChannel(from & 0xFF, to & 0xFF, position);
	}

	private static function mixChannel(from:Int, to:Int, position:Float):Int
	{
		var start = toLight(from);
		var light = start + (toLight(to) - start) * position;
		return Math.round((light <= 0.0031308 ? light * 12.92 : 1.055 * Math.pow(light, 1 / 2.4) - 0.055) * 0xFF);
	}

	private static function toLight(channel:Int):Float
	{
		var value = channel / 0xFF;
		value = value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
		// Flash has whole steps of light, so it shows a dark color darker: 0x101010 as 0x0C0C0C
		return Math.floor(value * 0xFF) / 0xFF;
	}
}
#end

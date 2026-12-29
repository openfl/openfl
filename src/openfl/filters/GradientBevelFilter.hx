package openfl.filters;

#if !flash
import openfl.display.BitmapData;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
import openfl.errors.TypeError;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/**
	The GradientBevelFilter class lets you give display objects and bitmaps a bevel, which makes them look raised,
	in the colors of a gradient.

	The `colors`, `alphas` and `ratios` properties describe the gradient. There is one alpha and one ratio for
	each color, and there can be no more than 16 colors. The ratio 128 is where there is no bevel. The ratios
	below it are for the side of the shadow, and the ratios above it for the side of the light.

	To apply a filter to a display object, use its `filters` property. To apply a filter to a BitmapData object,
	use its `applyFilter()` method.

	@see `openfl.display.DisplayObject.filters`
	@see `openfl.display.BitmapData.applyFilter`
	@see `openfl.filters.GradientGlowFilter`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.filters.BlurFilter)
@:access(openfl.filters.DropShadowFilter)
@:final class GradientBevelFilter extends BitmapFilter
{
	@:noCompletion private static var __gradientShader = new GradientFilterShader();

	/**
		The alphas of the colors, from 0 to 1.

		If there are fewer alphas than colors, the other colors are opaque. Alphas that have no color are left out.

		This is a copy, so to change it, set the property again.

		@throws TypeError The array is `null`.
	**/
	public var alphas(get, set):Array<Float>;

	/**
		The angle in degrees. The default value is 45.
	**/
	public var angle(get, set):Float;

	/**
		How far the colors are blurred to the left and the right, from 0 to 255. The default value is 4. Values
		that are a power of 2 (such as 2, 4, 8, 16 and 32) are drawn faster than other values.
	**/
	public var blurX(get, set):Float;

	/**
		How far the colors are blurred up and down, from 0 to 255. The default value is 4. Values that are a power
		of 2 (such as 2, 4, 8, 16 and 32) are drawn faster than other values.
	**/
	public var blurY(get, set):Float;

	/**
		The colors of the gradient, such as 0xFF0000 for red.

		If there are more colors than before, set `alphas` and `ratios` too.

		This is a copy, so to change it, set the property again.

		@throws TypeError The array is `null`.
	**/
	public var colors(get, set):Array<Int>;

	/**
		How far the bevel is from the object, in pixels. The default value is 4.
	**/
	public var distance(get, set):Float;

	/**
		Whether the object is transparent, so that what is behind it can be seen. The default value is `false`.
	**/
	public var knockout(get, set):Bool;

	/**
		How often the blur is applied, from 0 to 15. The default value is `BitmapFilterQuality.LOW`, which is once.
	**/
	public var quality(get, set):Int;

	/**
		The place of each color in the gradient, from 0 to 255. The ratio 128 is where there is no bevel. The
		ratios below it are for the side of the shadow, and the ratios above it for the side of the light.

		If there are fewer ratios than colors, the colors without a ratio are removed. Ratios that have no color
		are left out.

		This is a copy, so to change it, set the property again.

		@throws TypeError The array is `null`.
	**/
	public var ratios(get, set):Array<Int>;

	/**
		The strength of the bevel, from 0 to 255. The higher it is, the more the colors of the ends of the
		gradient are seen. The default value is 1.
	**/
	public var strength(get, set):Float;

	/**
		Where the bevel is: `BitmapFilterType.INNER` for the inside of the object, `BitmapFilterType.OUTER` for
		the outside, and `BitmapFilterType.FULL` for both. The default value is `BitmapFilterType.INNER`. Any other
		value is the same as `BitmapFilterType.FULL`.

		@throws TypeError The value is `null`.
	**/
	public var type(get, set):String;

	@:noCompletion private var __angle:Float;
	@:noCompletion private var __blurX:Float;
	@:noCompletion private var __blurY:Float;
	@:noCompletion private var __distance:Float;
	@:noCompletion private var __gradient:GradientColors;
	@:noCompletion private var __horizontalPasses:Int;
	@:noCompletion private var __knockout:Bool;
	@:noCompletion private var __offsetX:Float;
	@:noCompletion private var __offsetY:Float;
	@:noCompletion private var __quality:Int;
	@:noCompletion private var __strength:Float;
	@:noCompletion private var __type:String;
	@:noCompletion private var __verticalPasses:Int;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(GradientBevelFilter.prototype, {
			"alphas": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alphas (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alphas (v); }")
			},
			"angle": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_angle (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_angle (v); }")
			},
			"blurX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_blurX (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blurX (v); }")
			},
			"blurY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_blurY (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blurY (v); }")
			},
			"colors": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_colors (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_colors (v); }")
			},
			"distance": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_distance (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_distance (v); }")
			},
			"knockout": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_knockout (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_knockout (v); }")
			},
			"quality": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_quality (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_quality (v); }")
			},
			"ratios": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_ratios (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_ratios (v); }")
			},
			"strength": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_strength (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_strength (v); }")
			},
			"type": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_type (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_type (v); }")
			}
		});
	}
	#end

	/**
		Creates a filter.

		@param distance How far the bevel is from the object, in pixels.
		@param angle    The angle in degrees.
		@param colors   The colors of the gradient.
		@param alphas   The alpha of each color, from 0 to 1.
		@param ratios   The place of each color in the gradient, from 0 to 255.
		@param blurX    How far the colors are blurred to the left and the right, from 0 to 255.
		@param blurY    How far the colors are blurred up and down, from 0 to 255.
		@param strength The strength of the bevel, from 0 to 255.
		@param quality  How often the blur is applied, from 0 to 15. The BitmapFilterQuality class has constants.
		@param type     Where the bevel is. The BitmapFilterType class has constants.
		@param knockout Whether the object is transparent.
	**/
	public function new(distance:Float = 4, angle:Float = 45, colors:Array<Int> = null, alphas:Array<Float> = null, ratios:Array<Int> = null,
			blurX:Float = 4, blurY:Float = 4, strength:Float = 1, quality:Int = 1, type:String = "inner", knockout:Bool = false)
	{
		super();

		__distance = distance;
		__angle = angle % 360;
		__gradient = new GradientColors(colors, alphas, ratios);
		__blurX = BitmapFilter.__limitBlur(blurX);
		__blurY = BitmapFilter.__limitBlur(blurY);
		__strength = BitmapFilter.__limit(strength, 255);
		__quality = BitmapFilter.__limitQuality(quality);
		__knockout = knockout;
		this.type = type;

		__drawsObject = true;
		__needSecondBitmapData = true;
		__preserveObject = true;
	}

	public override function clone():BitmapFilter
	{
		return new GradientBevelFilter(__distance, __angle, __gradient.colors, __gradient.alphas, __gradient.ratios, __blurX, __blurY, __strength,
			__quality, __type, __knockout);
	}

	@:noCompletion private override function __applyFilter(bitmapData:BitmapData, sourceBitmapData:BitmapData, sourceRect:Rectangle, destPoint:Point):BitmapData
	{
		#if lime
		var place = __type == "inner" ? AlphaFilterRenderer.INNER : __type == "outer" ? AlphaFilterRenderer.OUTER : AlphaFilterRenderer.FULL;

		AlphaFilterRenderer.draw(bitmapData.image, sourceBitmapData.image, __gradient.getRamp(), AlphaFilterRenderer.GRADIENT_BEVEL, __scaleBlur(__blurX),
			__scaleBlur(__blurY), __quality, __strength, __offsetX * __pixelRatio, __offsetY * __pixelRatio, place, __knockout);

		return bitmapData;
		#else
		return sourceBitmapData;
		#end
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		#if !macro
		if (pass < __horizontalPasses + __verticalPasses)
		{
			var isHorizontal = pass < __horizontalPasses;
			var blurShader = BlurFilter.__blurShader;
			blurShader.setBlur(isHorizontal, __scaleBlur(isHorizontal ? __blurX : __blurY));
			return blurShader;
		}

		var shader = __gradientShader;
		shader.sourceBitmap.input = sourceBitmapData;
		shader.gradient.input = __gradient.getBitmapData();
		shader.uOffset.value[0] = __offsetX * __pixelRatio;
		shader.uOffset.value[1] = __offsetY * __pixelRatio;
		shader.uStrength.value[0] = __strength;
		shader.uPlace.value[0] = __type == "inner" ? 1 : __type == "outer" ? 0 : 2;
		shader.uIsBevel.value[0] = true;
		shader.uKnockout.value[0] = __knockout;
		return shader;
		#else
		return null;
		#end
	}

	@:noCompletion private function __updateSize():Void
	{
		__offsetX = DropShadowFilter.__getOffset(__distance * Math.cos(__angle * Math.PI / 180));
		__offsetY = DropShadowFilter.__getOffset(__distance * Math.sin(__angle * Math.PI / 180));

		var reachX = BoxBlurShader.getReach(__blurX, __quality);
		var reachY = BoxBlurShader.getReach(__blurY, __quality);

		__leftExtension = __rightExtension = reachX;
		__topExtension = __bottomExtension = reachY;

		if (__type != "inner")
		{
			// the light is on one side of the object, and the shadow on the other
			__leftExtension = __rightExtension = reachX + Math.ceil(Math.abs(__offsetX));
			__topExtension = __bottomExtension = reachY + Math.ceil(Math.abs(__offsetY));
		}

		__horizontalPasses = BoxBlurShader.getNumPasses(__blurX, __quality);
		__verticalPasses = BoxBlurShader.getNumPasses(__blurY, __quality);
		__numShaderPasses = __horizontalPasses + __verticalPasses + 1;
		__renderDirty = true;
	}

	// Get & Set Methods
	@:noCompletion private function get_alphas():Array<Float>
	{
		return __gradient.alphas;
	}

	@:noCompletion private function set_alphas(value:Array<Float>):Array<Float>
	{
		__gradient.alphas = value;
		__renderDirty = true;
		return value;
	}

	@:noCompletion private function get_angle():Float
	{
		return __angle;
	}

	@:noCompletion private function set_angle(value:Float):Float
	{
		value = value % 360;
		if (value != __angle)
		{
			__angle = value;
			__updateSize();
		}
		return value;
	}

	@:noCompletion private function get_blurX():Float
	{
		return __blurX;
	}

	@:noCompletion private function set_blurX(value:Float):Float
	{
		value = BitmapFilter.__limitBlur(value);
		if (value != __blurX)
		{
			__blurX = value;
			__updateSize();
		}
		return value;
	}

	@:noCompletion private function get_blurY():Float
	{
		return __blurY;
	}

	@:noCompletion private function set_blurY(value:Float):Float
	{
		value = BitmapFilter.__limitBlur(value);
		if (value != __blurY)
		{
			__blurY = value;
			__updateSize();
		}
		return value;
	}

	@:noCompletion private function get_colors():Array<Int>
	{
		return __gradient.colors;
	}

	@:noCompletion private function set_colors(value:Array<Int>):Array<Int>
	{
		__gradient.colors = value;
		__renderDirty = true;
		return value;
	}

	@:noCompletion private function get_distance():Float
	{
		return __distance;
	}

	@:noCompletion private function set_distance(value:Float):Float
	{
		if (value != __distance)
		{
			__distance = value;
			__updateSize();
		}
		return value;
	}

	@:noCompletion private function get_knockout():Bool
	{
		return __knockout;
	}

	@:noCompletion private function set_knockout(value:Bool):Bool
	{
		if (value != __knockout)
		{
			__knockout = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_quality():Int
	{
		return __quality;
	}

	@:noCompletion private function set_quality(value:Int):Int
	{
		value = BitmapFilter.__limitQuality(value);
		if (value != __quality)
		{
			__quality = value;
			__updateSize();
		}
		return value;
	}

	@:noCompletion private function get_ratios():Array<Int>
	{
		return __gradient.ratios;
	}

	@:noCompletion private function set_ratios(value:Array<Int>):Array<Int>
	{
		__gradient.ratios = value;
		__renderDirty = true;
		return value;
	}

	@:noCompletion private function get_strength():Float
	{
		return __strength;
	}

	@:noCompletion private function set_strength(value:Float):Float
	{
		value = BitmapFilter.__limit(value, 255);
		if (value != __strength)
		{
			__strength = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_type():String
	{
		return __type;
	}

	@:noCompletion private function set_type(value:String):String
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter type must be non-null.", 2007);
		}

		value = value == "inner" || value == "outer" ? value : "full";
		if (value != __type)
		{
			__type = value;
			__updateSize();
		}
		return value;
	}
}
#else
typedef GradientBevelFilter = flash.filters.GradientBevelFilter;
#end

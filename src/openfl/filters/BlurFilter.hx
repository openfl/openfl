package openfl.filters;

#if !flash
import openfl.display.BitmapData;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/**
	The BlurFilter class lets you apply a blur visual effect to display
	objects. A blur effect softens the details of an image. You can produce
	blurs that range from a softly unfocused look to a Gaussian blur, a hazy
	appearance like viewing an image through semi-opaque glass. When the
	`quality` property of this filter is set to low, the result is a
	softly unfocused look. When the `quality` property is set to
	high, it approximates a Gaussian blur filter. You can apply the filter to
	any display object (that is, objects that inherit from the DisplayObject
	class), such as MovieClip, SimpleButton, TextField, and Video objects, as
	well as to BitmapData objects.

	To create a new filter, use the constructor `new
	BlurFilter()`. The use of filters depends on the object to which you
	apply the filter:


	* To apply filters to movie clips, text fields, buttons, and video, use
	the `filters` property(inherited from DisplayObject). Setting
	the `filters` property of an object does not modify the object,
	and you can remove the filter by clearing the `filters`
	property.
	* To apply filters to BitmapData objects, use the
	`BitmapData.applyFilter()` method. Calling
	`applyFilter()` on a BitmapData object takes the source
	BitmapData object and the filter object and generates a filtered image as a
	result.


	If you apply a filter to a display object, the
	`cacheAsBitmap` property of the display object is set to
	`true`. If you remove all filters, the original value of
	`cacheAsBitmap` is restored.

	This filter supports Stage scaling. However, it does not support general
	scaling, rotation, and skewing. If the object itself is scaled
	(`scaleX` and `scaleY` are not set to 100%), the
	filter effect is not scaled. It is scaled only when the user zooms in on
	the Stage.

	A filter is not applied if the resulting image exceeds the maximum
	dimensions. In AIR 1.5 and Flash Player 10, the maximum is 8,191 pixels in
	width or height, and the total number of pixels cannot exceed 16,777,215
	pixels.(So, if an image is 8,191 pixels wide, it can only be 2,048 pixels
	high.) In Flash Player 9 and earlier and AIR 1.1 and earlier, the
	limitation is 2,880 pixels in height and 2,880 pixels in width. If, for
	example, you zoom in on a large movie clip with a filter applied, the
	filter is turned off if the resulting image exceeds the maximum
	dimensions.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.geom.Point)
@:access(openfl.geom.Rectangle)
@:final class BlurFilter extends BitmapFilter
{
	@:noCompletion private static var __blurShader:BoxBlurShader = new BoxBlurShader();

	/**
		The amount of horizontal blur. Valid values are from 0 to 255(floating
		point). The default value is 4. Values that are a power of 2 (such as 2,
		4, 8, 16 and 32) are optimized to render more quickly than other values.
	**/
	public var blurX(get, set):Float;

	/**
		The amount of vertical blur. Valid values are from 0 to 255(floating
		point). The default value is 4. Values that are a power of 2 (such as 2,
		4, 8, 16 and 32) are optimized to render more quickly than other values.
	**/
	public var blurY(get, set):Float;

	/**
		The number of times to perform the blur. The default value is
		`BitmapFilterQuality.LOW`, which is equivalent to applying the
		filter once. The value `BitmapFilterQuality.MEDIUM` applies the
		filter twice; the value `BitmapFilterQuality.HIGH` applies it
		three times and approximates a Gaussian blur. Filters with lower values
		are rendered more quickly.

		For most applications, a `quality` value of low, medium, or
		high is sufficient. Although you can use additional numeric values up to
		15 to increase the number of times the blur is applied, higher values are
		rendered more slowly. Instead of increasing the value of
		`quality`, you can often get a similar effect, and with faster
		rendering, by simply increasing the values of the `blurX` and
		`blurY` properties.

		You can use the following BitmapFilterQuality constants to specify
		values of the `quality` property:

		* `BitmapFilterQuality.LOW`
		* `BitmapFilterQuality.MEDIUM`
		* `BitmapFilterQuality.HIGH`
	**/
	public var quality(get, set):Int;

	@:noCompletion private var __blurX:Float;
	@:noCompletion private var __blurY:Float;
	@:noCompletion private var __horizontalPasses:Int;
	@:noCompletion private var __quality:Int;
	@:noCompletion private var __verticalPasses:Int;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(BlurFilter.prototype, {
			"blurX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_blurX (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blurX (v); }")
			},
			"blurY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_blurY (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_blurY (v); }")
			},
			"quality": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_quality (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_quality (v); }")
			},
		});
	}
	#end

	/**
		Initializes the filter with the specified parameters. The default values
		create a soft, unfocused image.

		@param blurX   The amount to blur horizontally. Valid values are from 0 to
					   255.0(floating-point value).
		@param blurY   The amount to blur vertically. Valid values are from 0 to
					   255.0(floating-point value).
		@param quality The number of times to apply the filter. You can specify
					   the quality using the BitmapFilterQuality constants:


					  * `openfl.filters.BitmapFilterQuality.LOW`

					  * `openfl.filters.BitmapFilterQuality.MEDIUM`

					  * `openfl.filters.BitmapFilterQuality.HIGH`


					   High quality approximates a Gaussian blur. For most
					   applications, these three values are sufficient. Although
					   you can use additional numeric values up to 15 to achieve
					   different effects, be aware that higher values are rendered
					   more slowly.
	**/
	public function new(blurX:Float = 4, blurY:Float = 4, quality:Int = 1)
	{
		super();

		__blurX = BitmapFilter.__limitBlur(blurX);
		__blurY = BitmapFilter.__limitBlur(blurY);
		__quality = BitmapFilter.__limitQuality(quality);

		__updateSize();

		__needSecondBitmapData = true;
		__preserveObject = false;
		__renderDirty = true;
	}

	public override function clone():BitmapFilter
	{
		return new BlurFilter(__blurX, __blurY, __quality);
	}

	@:noCompletion private override function __applyFilter(bitmapData:BitmapData, sourceBitmapData:BitmapData, sourceRect:Rectangle, destPoint:Point):BitmapData
	{
		// As in Flash, a quality of 0 is no blur at all
		if (__quality < 1) return sourceBitmapData;

		#if lime
		BoxBlur.draw(bitmapData.image, sourceBitmapData.image, __scaleBlur(__blurX), __scaleBlur(__blurY), __quality, false);
		return bitmapData;
		#else
		return sourceBitmapData;
		#end
	}

	// Draws this in BitmapData.applyFilter(), at a place in the target. Flash writes the rect and all that its pixels reach.
	@:noCompletion private function __applyTo(target:BitmapData, source:BitmapData, x:Int, y:Int, width:Int, height:Int, destX:Int, destY:Int):Void
	{
		#if lime
		var reachX = BoxBlur.getReach(__blurX, __quality);
		var reachY = BoxBlur.getReach(__blurY, __quality);
		var left = Std.int(Math.max(destX - reachX, 0));
		var top = Std.int(Math.max(destY - reachY, 0));
		width = Std.int(Math.min(destX + width + reachX, target.width)) - left;
		height = Std.int(Math.min(destY + height + reachY, target.height)) - top;
		if (width <= 0 || height <= 0) return;

		// where that is in the source
		x += left - destX;
		y += top - destY;

		// Where all of the target is written it does not get fainter at its edges, and no blur is larger than half of it.
		// Flash does so not with a blur in one pass that is larger than all of it.
		if (width == target.width && height == target.height && (__quality > 1 || (__blurX <= width && __blurY <= height)))
		{
			var blurX = Math.min(__blurX, width / 2);
			var blurY = Math.min(__blurY, height / 2);

			if (x == 0 && y == 0 && source.width == width && source.height == height && (target.transparent || !source.transparent))
			{
				BoxBlur.draw(target.image, source.image, blurX, blurY, __quality, true);
				return;
			}

			var part = __copyPart(source, x, y, width, height);
			if (part == null) return;
			BoxBlur.draw(part.image, part.image, blurX, blurY, __quality, true);
			target.copyPixels(part, part.rect, new Point());
			return;
		}

		// what lies around the rect counts too
		var marginX = BoxBlur.getMargin(__blurX, __quality);
		var marginY = BoxBlur.getMargin(__blurY, __quality);
		var part = __copyPart(source, x - marginX, y - marginY, width + marginX * 2, height + marginY * 2);
		if (part == null) return;
		BoxBlur.draw(part.image, part.image, __blurX, __blurY, __quality, false);
		target.copyPixels(part, new Rectangle(marginX, marginY, width, height), new Point(left, top));
		#end
	}

	// A part of a bitmap, which is transparent where the bitmap ends
	@:noCompletion private static function __copyPart(source:BitmapData, x:Int, y:Int, width:Int, height:Int):BitmapData
	{
		var part = new BitmapData(width, height, true, 0);
		if (!part.__isValid) return null;
		// only what lies in the source: Lime before 8.4 puts the pixels of a rect that starts outside in the wrong place
		var inside = new Rectangle(x, y, width, height).intersection(source.rect);
		part.copyPixels(source, inside, new Point(inside.x - x, inside.y - y));
		return part;
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		#if !macro
		__blurShader.setBlur(pass < __horizontalPasses, __scaleBlur(pass < __horizontalPasses ? __blurX : __blurY));
		#end

		return __blurShader;
	}

	@:noCompletion private function __updateSize():Void
	{
		__leftExtension = __rightExtension = BoxBlurShader.getReach(__blurX, __quality);
		__topExtension = __bottomExtension = BoxBlurShader.getReach(__blurY, __quality);

		__horizontalPasses = BoxBlurShader.getNumPasses(__blurX, __quality);
		__verticalPasses = BoxBlurShader.getNumPasses(__blurY, __quality);
		__numShaderPasses = __horizontalPasses + __verticalPasses;
	}

	// Get & Set Methods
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
			__renderDirty = true;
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
			__renderDirty = true;
			__updateSize();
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
		if (value != __quality) __renderDirty = true;
		__quality = value;
		__updateSize();
		return __quality;
	}
}
#else
typedef BlurFilter = flash.filters.BlurFilter;
#end

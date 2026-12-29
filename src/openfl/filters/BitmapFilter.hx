package openfl.filters;

#if !flash
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/**
	The BitmapFilter class is the base class for all image filter effects.

	The BevelFilter, BlurFilter, ColorMatrixFilter, ConvolutionFilter,
	DisplacementMapFilter, DropShadowFilter, GlowFilter, GradientBevelFilter,
	and GradientGlowFilter classes all extend the BitmapFilter class. You can
	apply these filter effects to any display object.

	You can neither directly instantiate nor extend BitmapFilter.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class BitmapFilter
{
	@:noCompletion private var __bottomExtension:Int;
	// Whether __applyFilter() draws the object too. If not, the object is drawn over the result.
	@:noCompletion private var __drawsObject:Bool;
	// The part of what a filter gets that is of the object or of BitmapData.applyFilter()'s source, or null if all of it is
	@:noCompletion private var __filledRect:Rectangle;
	@:noCompletion private var __leftExtension:Int;
	@:noCompletion private var __needSecondBitmapData:Bool;
	@:noCompletion private var __numShaderPasses:Int;
	// How many pixels of what a filter gets are one pixel of the stage
	@:noCompletion private var __pixelRatio:Float;
	@:noCompletion private var __preserveObject:Bool;
	@:noCompletion private var __renderDirty:Bool;
	@:noCompletion private var __rightExtension:Int;
	@:noCompletion private var __shaderBlendMode:BlendMode;
	@:noCompletion private var __smooth:Bool;
	@:noCompletion private var __topExtension:Int;

	public function new()
	{
		__bottomExtension = 0;
		__drawsObject = false;
		__leftExtension = 0;
		__needSecondBitmapData = true;
		__numShaderPasses = 0;
		__pixelRatio = 1;
		__preserveObject = false;
		__rightExtension = 0;
		__shaderBlendMode = NORMAL;
		__topExtension = 0;
		__smooth = true;
	}

	/**
		Returns a BitmapFilter object that is an exact copy of the original
		BitmapFilter object.

		@return A BitmapFilter object.
	**/
	public function clone():BitmapFilter
	{
		return new BitmapFilter();
	}

	// Flash keeps the values of its filters within limits. A blur that is not a number stays so.
	@:noCompletion private static inline function __limitBlur(value:Float):Float
	{
		return value < 0 ? 0 : value > 255 ? 255 : value;
	}

	// A blur for a stage that is shown larger. In Flash it is how far the blur reaches past each pixel that grows then, so
	// that a blur of 1 is still none, and it is limited as it always is.
	@:noCompletion private inline function __scaleBlur(blur:Float):Float
	{
		return __pixelRatio == 1 ? blur : __limitBlur((blur - 1) * __pixelRatio + 1);
	}

	@:noCompletion private static inline function __limit(value:Float, most:Float):Float
	{
		return value > 0 ? (value > most ? most : value) : 0;
	}

	@:noCompletion private static inline function __limitQuality(value:Int):Int
	{
		return value < 0 ? 0 : value > 15 ? 15 : value;
	}

	@:noCompletion private function __applyFilter(bitmapData:BitmapData, sourceBitmapData:BitmapData, sourceRect:Rectangle, destPoint:Point):BitmapData
	{
		return sourceBitmapData;
	}

	// Where a filter draws: the left, top, right and bottom of what it gets with the room it needs around that
	@:noCompletion private function __getFilledBounds():Array<Float>
	{
		return [
			__filledRect.x - __leftExtension,
			__filledRect.y - __topExtension,
			__filledRect.right + __rightExtension,
			__filledRect.bottom + __bottomExtension
		];
	}

	@:noCompletion private function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		// return renderer.__defaultShader;
		return null;
	}
}
#else
typedef BitmapFilter = flash.filters.BitmapFilter;
#end

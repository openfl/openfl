package openfl.filters;

#if !flash
import openfl.display.BitmapData;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
import openfl.geom.Point;
import openfl.geom.Rectangle;
#if lime
import lime.math.RGBA;
#if (js && html5)
import lime._internal.graphics.ImageCanvasUtil;
#end
#end

/**
	The ConvolutionFilter class applies a matrix convolution filter effect. A
	convolution combines pixels in the input image with neighboring pixels to
	produce an image. A wide variety of image effects can be achieved through
	convolutions, including blurring, edge detection, sharpening, embossing,
	and beveling. You can apply the filter to any display object (that is,
	objects that inherit from the DisplayObject class), such as MovieClip,
	SimpleButton, TextField, and Video objects, as well as to BitmapData
	objects.

	To create a convolution filter, use the syntax `new ConvolutionFilter()`.
	The use of filters depends on the object to which you apply the filter:

	* To apply filters to movie clips, text fields, buttons, and video, use
	the `filters` property (inherited from DisplayObject). Setting the
	`filters` property of an object does not modify the object, and you can
	remove the filter by clearing the `filters` property.
	* To apply filters to BitmapData objects, use the
	`BitmapData.applyFilter()` method. Calling `applyFilter()` on a BitmapData
	object takes the source BitmapData object and the filter object and
	generates a filtered image as a result.

	If you apply a filter to a display object, the value of the
	`cacheAsBitmap` property of the object is set to `true`. If you clear all
	filters, the original value of `cacheAsBitmap` is restored.

	A filter is not applied if the resulting image exceeds the maximum
	dimensions. In AIR 1.5 and Flash Player 10, the maximum is 8,191 pixels in
	width or height, and the total number of pixels cannot exceed 16,777,215
	pixels. (So, if an image is 8,191 pixels wide, it can only be 2,048 pixels
	high.) In Flash Player 9 and earlier and AIR 1.1 and earlier, the
	limitation is 2,880 pixels in height and 2,880 pixels in width. For
	example, if you zoom in on a large movie clip with a filter applied, the
	filter is turned off if the resulting image exceeds maximum dimensions.

	@see `openfl.display.DisplayObject.filters`
	@see `openfl.display.BitmapData.applyFilter`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ConvolutionFilter extends BitmapFilter
{
	@:noCompletion private static var __convolutionShader:ConvolutionShader = new ConvolutionShader();
	@:noCompletion private static var __largeConvolutionShader:LargeConvolutionShader;

	/**
		The alpha transparency value of the substitute color. Valid values are
		0 to 1.0. The default is 0. For example, .25 sets a transparency value
		of 25%.
	**/
	public var alpha(get, set):Float;

	/**
		The amount of bias to add to the result of the matrix transformation.
		The bias increases the color value of each channel, so that dark
		colors appear brighter. The default value is 0.
	**/
	public var bias(get, set):Float;

	/**
		Indicates whether the image should be clamped. For pixels off the
		source image, a value of `true` indicates that the input image is
		extended along each of its borders as necessary by duplicating the
		color values at each respective edge of the input image. A value of
		`false` indicates that another color should be used, as specified in
		the `color` and `alpha` properties. The default is `true`.
	**/
	public var clamp(get, set):Bool;

	/**
		The hexadecimal color to substitute for pixels that are off the source
		image. It is an RGB value with no alpha component. The default is 0.
	**/
	public var color(get, set):Int;

	/**
		The divisor used during matrix transformation. The default value is 1.
		A divisor that is the sum of all the matrix values smooths out the
		overall color intensity of the result. A value of 0 is ignored and the
		default is used instead.
	**/
	public var divisor(get, set):Float;

	/**
		An array of values used for matrix transformation. Only the
		first `matrixX * matrixY` items are kept, and missing ones are 0.
		A matrix convolution is based on an _n_ x _m_ matrix, which describes
		how a given pixel value in the input image is combined with its
		neighboring pixel values to produce a resulting pixel value. Each
		result pixel is determined by applying the matrix to the corresponding
		source pixel and its neighboring pixels.

		For a 3 x 3 matrix convolution, the following formula is used for each
		independent color channel:

		```
		dst (x, y) = ((src (x-1, y-1) * a0 + src(x, y-1) * a1....
					   src(x, y+1) * a7 + src (x+1,y+1) * a8) / divisor) + bias
		```

		Certain filter specifications perform faster when run by a processor
		that offers SSE (Streaming SIMD Extensions). The following are
		criteria for faster convolution operations:

		* The filter must be a 3x3 filter.
		* All the filter terms must be integers between -127 and +127.
		* The sum of all the filter terms must not have an absolute value
		greater than 127.
		* If any filter term is negative, the divisor must be between 2.00001
		and 256.
		* If all filter terms are positive, the divisor must be between 1.1
		and 256.
		* The bias must be an integer.

		**Note:** If you create a ConvolutionFilter instance using the
		constructor without parameters, the order you assign values to matrix
		properties affects the behavior of the filter. In the following case,
		the matrix array is assigned while the `matrixX` and `matrixY`
		properties are still set to `0` (the default value):

		```haxe
		public var myfilter = new ConvolutionFilter();
		myfilter.matrix = [0, 0, 0, 0, 1, 0, 0, 0, 0];
		myfilter.matrixX = 3;
		myfilter.matrixY = 3;
		```

		In the following case, the matrix array is assigned while the
		`matrixX` and `matrixY` properties are set to `3`:

		```haxe
		public var myfilter = new ConvolutionFilter();
		myfilter.matrixX = 3;
		myfilter.matrixY = 3;
		myfilter.matrix = [0, 0, 0, 0, 1, 0, 0, 0, 0];
		```

		@throws TypeError The Array is null when being set
	**/
	public var matrix(get, set):Array<Float>;

	/**
		The _x_ dimension of the matrix (the number of columns in the matrix),
		from 0 to 15. The default value is 0.
	**/
	public var matrixX(get, set):Int;

	/**
		The _y_ dimension of the matrix (the number of rows in the matrix),
		from 0 to 15. The default value is 0.
	**/
	public var matrixY(get, set):Int;

	/**
		Indicates if the alpha channel is preserved without the filter effect
		or if the convolution filter is applied to the alpha channel as well
		as the color channels. A value of `false` indicates that the
		convolution applies to all channels, including the alpha channel. A
		value of `true` indicates that the convolution applies only to the
		color channels. The default value is `true`.
	**/
	public var preserveAlpha(get, set):Bool;

	@:noCompletion private var __alpha:Float;
	@:noCompletion private var __bias:Float;
	@:noCompletion private var __clamp:Bool;
	@:noCompletion private var __color:Int;
	@:noCompletion private var __divisor:Float;
	@:noCompletion private var __matrix:Array<Float>;
	@:noCompletion private var __matrixBitmapData:BitmapData;
	@:noCompletion private var __matrixX:Int;
	@:noCompletion private var __matrixY:Int;
	@:noCompletion private var __preserveAlpha:Bool;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(ConvolutionFilter.prototype, {
			"alpha": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_alpha (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_alpha (v); }")
			},
			"bias": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_bias (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_bias (v); }")
			},
			"clamp": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_clamp (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_clamp (v); }")
			},
			"color": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_color (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_color (v); }")
			},
			"divisor": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_divisor (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_divisor (v); }")
			},
			"matrix": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_matrix (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_matrix (v); }")
			},
			"matrixX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_matrixX (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_matrixX (v); }")
			},
			"matrixY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_matrixY (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_matrixY (v); }")
			},
			"preserveAlpha": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_preserveAlpha (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_preserveAlpha (v); }")
			}
		});
	}
	#end

	/**
		Initializes a ConvolutionFilter instance with the specified
		parameters.

		@param matrixX       The _x_ dimension of the matrix (the number of
							 columns in the matrix). The default value is 0.
		@param matrixY       The _y_ dimension of the matrix (the number of
							 rows in the matrix). The default value is 0.
		@param divisor       The divisor used during matrix transformation.
							 The default value is 1. A divisor that is the sum
							 of all the matrix values evens out the overall
							 color intensity of the result. A value of 0 is
							 ignored and the default is used instead.
		@param bias          The bias to add to the result of the matrix
							 transformation. The default value is 0.
		@param preserveAlpha A value of `false` indicates that the alpha value
							 is not preserved and that the convolution applies
							 to all channels, including the alpha channel. A
							 value of `true` indicates that the convolution
							 applies only to the color channels. The default
							 value is `true`.
		@param clamp         For pixels that are off the source image, a value
							 of `true` indicates that the input image is
							 extended along each of its borders as necessary
							 by duplicating the color values at the given edge
							 of the input image. A value of `false` indicates
							 that another color should be used, as specified
							 in the `color` and `alpha` properties. The
							 default is `true`.
		@param color         The hexadecimal color to substitute for pixels
							 that are off the source image.
		@param alpha         The alpha of the substitute color.
	**/
	public function new(matrixX:Int = 0, matrixY:Int = 0, matrix:Array<Float> = null, divisor:Float = 1.0, bias:Float = 0.0, preserveAlpha:Bool = true,
			clamp:Bool = true, color:Int = 0, alpha:Float = 0.0)
	{
		super();

		__matrixX = __limitSize(matrixX);
		__matrixY = __limitSize(matrixY);
		__matrix = __resize(matrix);
		__divisor = divisor;
		__bias = bias;
		__preserveAlpha = preserveAlpha;
		__clamp = clamp;
		__color = color & 0xFFFFFF;
		__alpha = BitmapFilter.__limit(alpha, 1);

		__numShaderPasses = 1;
		__updateSize();
	}

	public override function clone():BitmapFilter
	{
		return new ConvolutionFilter(__matrixX, __matrixY, __matrix, __divisor, __bias, __preserveAlpha, __clamp, __color, __alpha);
	}

	@:noCompletion private override function __applyFilter(bitmapData:BitmapData, sourceBitmapData:BitmapData, sourceRect:Rectangle, destPoint:Point):BitmapData
	{
		#if lime
		// a matrix without columns or rows changes nothing
		var isEmpty = __matrixX * __matrixY == 0;
		var sourceImage = sourceBitmapData.image;
		var image = bitmapData.image;

		#if (js && html5)
		ImageCanvasUtil.convertToData(sourceImage);
		ImageCanvasUtil.convertToData(image);
		#end

		var width = sourceImage.width;
		var height = sourceImage.height;
		var pixels = new Array<Int>();
		var pixel:RGBA = 0;

		for (y in 0...height)
		{
			for (x in 0...width)
			{
				pixel.readUInt8(sourceImage.data, (y * width + x) * 4, sourceImage.buffer.format, sourceImage.buffer.premultiplied);
				pixels.push(pixel);
			}
		}

		// the edges are those of the source, not those of what was put around it
		var firstX = __filledRect == null ? 0 : Std.int(__filledRect.x);
		var firstY = __filledRect == null ? 0 : Std.int(__filledRect.y);
		var lastX = __filledRect == null ? width - 1 : Std.int(__filledRect.right) - 1;
		var lastY = __filledRect == null ? height - 1 : Std.int(__filledRect.bottom) - 1;

		var outside = RGBA.create((__color >> 16) & 0xFF, (__color >> 8) & 0xFF, __color & 0xFF, Std.int(__alpha * 0xFF));
		var divisor = __divisor == 0 ? 1 : __divisor;
		var left = __matrixX >> 1;
		var top = __matrixY >> 1;

		for (y in 0...height)
		{
			for (x in 0...width)
			{
				var red = 0.0;
				var green = 0.0;
				var blue = 0.0;
				var alpha = 0.0;

				for (row in 0...__matrixY)
				{
					for (column in 0...__matrixX)
					{
						var factor = __matrix[row * __matrixX + column];
						if (factor == 0) continue;

						var atX = x + column - left;
						var atY = y + row - top;

						if (__clamp)
						{
							atX = atX < firstX ? firstX : atX > lastX ? lastX : atX;
							atY = atY < firstY ? firstY : atY > lastY ? lastY : atY;
						}

						pixel = atX < firstX || atY < firstY || atX > lastX || atY > lastY ? outside : pixels[atY * width + atX];
						red += pixel.r * factor;
						green += pixel.g * factor;
						blue += pixel.b * factor;
						alpha += pixel.a * factor;
					}
				}

				pixel = pixels[y * width + x];

				if (x < firstX - left || y < firstY - top || x > lastX + left || y > lastY + top)
				{
					pixel = 0;
				}
				else if (!isEmpty)
				{
					pixel = RGBA.create(__toByte(red / divisor + __bias), __toByte(green / divisor + __bias), __toByte(blue / divisor + __bias),
						__preserveAlpha ? pixel.a : __toByte(alpha / divisor + __bias));
				}

				pixel.writeUInt8(image.data, (y * width + x) * 4, image.buffer.format, image.buffer.premultiplied);
			}
		}

		image.dirty = true;
		image.version++;
		return bitmapData;
		#else
		return sourceBitmapData;
		#end
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		#if !macro
		var divisor = __divisor == 0 ? 1 : __divisor;
		var area = [__filledRect.x, __filledRect.y, __filledRect.right, __filledRect.bottom];
		var bounds = __getFilledBounds();
		var outside = [((__color >> 16) & 0xFF) / 0xFF, ((__color >> 8) & 0xFF) / 0xFF, (__color & 0xFF) / 0xFF, __alpha];

		if (__matrixX > 3 || __matrixY > 3)
		{
			if (__largeConvolutionShader == null) __largeConvolutionShader = new LargeConvolutionShader();

			var most = __getMost();
			__largeConvolutionShader.matrix.input = __getMatrixBitmapData(most);
			__largeConvolutionShader.uArea.value = area;
			__largeConvolutionShader.uBounds.value = bounds;
			__largeConvolutionShader.uSize.value = [__matrixX, __matrixY];
			__largeConvolutionShader.uFactor.value = [most / divisor];
			__largeConvolutionShader.uBias.value = [__bias / 0xFF];
			__largeConvolutionShader.uPreserveAlpha.value = [__preserveAlpha];
			__largeConvolutionShader.uClamp.value = [__clamp];
			__largeConvolutionShader.uColor.value = outside;
			return __largeConvolutionShader;
		}

		// A smaller matrix has its middle in the middle of one with 3 columns and 3 rows, and an empty one changes nothing
		var isEmpty = __matrixX * __matrixY == 0;
		var matrix = [0.0, 0.0, 0.0, 0.0, isEmpty ? 1.0 : 0.0, 0.0, 0.0, 0.0, 0.0];

		for (row in 0...__matrixY)
		{
			for (column in 0...__matrixX)
			{
				matrix[(row + 1 - (__matrixY >> 1)) * 3 + column + 1 - (__matrixX >> 1)] = __matrix[row * __matrixX + column];
			}
		}

		__convolutionShader.uArea.value = area;
		__convolutionShader.uBounds.value = bounds;
		__convolutionShader.uConvoMatrix.value = matrix;
		__convolutionShader.uDivisor.value = [isEmpty ? 1 : divisor];
		__convolutionShader.uBias.value = [isEmpty ? 0 : __bias / 0xFF];
		__convolutionShader.uPreserveAlpha.value = [__preserveAlpha];
		__convolutionShader.uClamp.value = [__clamp];
		__convolutionShader.uColor.value = outside;
		#end

		return __convolutionShader;
	}

	// Each pixel is a part of the highest value: red says whether it is below 0, green and blue are its 16 bits
	@:noCompletion private function __getMatrixBitmapData(most:Float):BitmapData
	{
		if (__matrixBitmapData == null) __matrixBitmapData = new BitmapData(16, 16, true, 0xFF000000);

		for (row in 0...__matrixY)
		{
			for (column in 0...__matrixX)
			{
				var value = __matrix[row * __matrixX + column];
				var part = most == 0 ? 0 : Math.round(Math.abs(value) / most * 0xFFFF);
				__matrixBitmapData.setPixel32(column, row, 0xFF000000 | (value < 0 ? 0xFF0000 : 0) | part);
			}
		}

		return __matrixBitmapData;
	}

	@:noCompletion private function __getMost():Float
	{
		var most = 0.0;

		for (value in __matrix)
		{
			if (Math.abs(value) > most) most = Math.abs(value);
		}

		return most;
	}

	@:noCompletion private static inline function __limitSize(value:Int):Int
	{
		return value < 0 ? 0 : value > 15 ? 15 : value;
	}

	@:noCompletion private function __updateSize():Void
	{
		__leftExtension = __rightExtension = __matrixX >> 1;
		__topExtension = __bottomExtension = __matrixY >> 1;

		// as in Flash, values that are left over stay
		while (__matrix.length < __matrixX * __matrixY)
		{
			__matrix.push(0);
		}
	}

	@:noCompletion private function __resize(matrix:Array<Float>):Array<Float>
	{
		return [
			for (i in 0...__matrixX * __matrixY) matrix != null && i < matrix.length ? matrix[i] : 0
		];
	}

	@:noCompletion private static inline function __toByte(value:Float):Int
	{
		return value > 0 ? (value > 0xFF ? 0xFF : Std.int(value)) : 0;
	}

	// Get & Set Methods
	@:noCompletion private function get_alpha():Float
	{
		return __alpha;
	}

	@:noCompletion private function set_alpha(value:Float):Float
	{
		value = BitmapFilter.__limit(value, 1);
		if (value != __alpha)
		{
			__alpha = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_bias():Float
	{
		return __bias;
	}

	@:noCompletion private function set_bias(value:Float):Float
	{
		if (value != __bias)
		{
			__bias = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_clamp():Bool
	{
		return __clamp;
	}

	@:noCompletion private function set_clamp(value:Bool):Bool
	{
		if (value != __clamp)
		{
			__clamp = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_color():Int
	{
		return __color;
	}

	@:noCompletion private function set_color(value:Int):Int
	{
		value = value & 0xFFFFFF;
		if (value != __color)
		{
			__color = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_divisor():Float
	{
		return __divisor;
	}

	@:noCompletion private function set_divisor(value:Float):Float
	{
		if (value != __divisor)
		{
			__divisor = value;
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_matrix():Array<Float>
	{
		return __matrix.copy();
	}

	@:noCompletion private function set_matrix(value:Array<Float>):Array<Float>
	{
		__matrix = __resize(value != null ? value : [0, 0, 0, 0, 1, 0, 0, 0, 0]);
		__renderDirty = true;
		return value;
	}

	@:noCompletion private function get_matrixX():Int
	{
		return __matrixX;
	}

	@:noCompletion private function set_matrixX(value:Int):Int
	{
		value = __limitSize(value);
		if (value != __matrixX)
		{
			__matrixX = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_matrixY():Int
	{
		return __matrixY;
	}

	@:noCompletion private function set_matrixY(value:Int):Int
	{
		value = __limitSize(value);
		if (value != __matrixY)
		{
			__matrixY = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_preserveAlpha():Bool
	{
		return __preserveAlpha;
	}

	@:noCompletion private function set_preserveAlpha(value:Bool):Bool
	{
		if (value != __preserveAlpha)
		{
			__preserveAlpha = value;
			__renderDirty = true;
		}
		return value;
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private class ConvolutionShader extends BitmapFilterShader
{
	@:glFragmentSource("varying vec2 vBlurCoords[9];

		uniform sampler2D openfl_Texture;
		uniform vec2 openfl_TextureSize;

		uniform vec4 uArea;
		uniform vec4 uBounds;
		uniform float uBias;
		uniform bool uClamp;
		uniform vec4 uColor;
		uniform mat3 uConvoMatrix;
		uniform float uDivisor;
		uniform bool uPreserveAlpha;

		vec4 getColor(vec2 position)
		{
			vec2 pixel = position * openfl_TextureSize;
			if (uClamp) pixel = clamp(pixel, uArea.xy + 0.5, uArea.zw - 0.5);
			else if (pixel.x < uArea.x || pixel.y < uArea.y || pixel.x > uArea.z || pixel.y > uArea.w) return uColor;

			vec4 color = texture2D(openfl_Texture, pixel / openfl_TextureSize);
			// less than half a step of 8 bits is a trace of the next pixel, which some drivers mix in
			if (color.a > 0.002) color.rgb /= color.a;
			return color;
		}

		void main(void) {

			vec4 sum = vec4(0.0);

			sum += getColor(vBlurCoords[0]) * uConvoMatrix[0][0];
			sum += getColor(vBlurCoords[1]) * uConvoMatrix[0][1];
			sum += getColor(vBlurCoords[2]) * uConvoMatrix[0][2];
			sum += getColor(vBlurCoords[3]) * uConvoMatrix[1][0];
			sum += getColor(vBlurCoords[4]) * uConvoMatrix[1][1];
			sum += getColor(vBlurCoords[5]) * uConvoMatrix[1][2];
			sum += getColor(vBlurCoords[6]) * uConvoMatrix[2][0];
			sum += getColor(vBlurCoords[7]) * uConvoMatrix[2][1];
			sum += getColor(vBlurCoords[8]) * uConvoMatrix[2][2];

			sum /= uDivisor;
			sum += uBias;

			if (uPreserveAlpha) sum.a = texture2D(openfl_Texture, vBlurCoords[4]).a;

			sum = clamp(sum, 0.0, 1.0);
			vec2 place = vBlurCoords[4] * openfl_TextureSize;
			bool isInside = place.x > uBounds.x && place.y > uBounds.y && place.x < uBounds.z && place.y < uBounds.w;
			gl_FragColor = isInside ? vec4(sum.rgb * sum.a, sum.a) : vec4(0.0);

		}")
	@:glVertexSource("attribute vec4 openfl_Position;
		attribute vec2 openfl_TextureCoord;

		varying vec2 vBlurCoords[9];

		uniform mat4 openfl_Matrix;
		uniform vec2 openfl_TextureSize;

		void main(void) {

			vec2 r = vec2 (1.0, 1.0) / openfl_TextureSize;
			vec2 t = openfl_TextureCoord;

			vBlurCoords[0] = t + r * vec2 (-1.0, -1.0);
			vBlurCoords[1] = t + r * vec2 (0.0, -1.0);
			vBlurCoords[2] = t + r * vec2 (1.0, -1.0);

			vBlurCoords[3] = t + r * vec2 (-1.0, 0.0);
			vBlurCoords[4] = t;
			vBlurCoords[5] = t + r * vec2 (1.0, 0.0);

			vBlurCoords[6] = t + r * vec2 (-1.0, 1.0);
			vBlurCoords[7] = t + r * vec2 (0.0, 1.0);
			vBlurCoords[8] = t + r * vec2 (1.0, 1.0);

			gl_Position = openfl_Matrix * openfl_Position;

		}")
	public function new()
	{
		super();
	}
}

/**
	For a matrix with more than 3 columns or 3 rows. The matrix is in an image.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private class LargeConvolutionShader extends BitmapFilterShader
{
	@:glFragmentHeader("uniform sampler2D matrix;
		uniform vec4 uArea;
		uniform vec4 uBounds;
		uniform vec2 uSize;
		uniform float uFactor;
		uniform float uBias;
		uniform bool uClamp;
		uniform vec4 uColor;
		uniform bool uPreserveAlpha;

		vec4 getColor(vec2 position)
		{
			vec2 pixel = position * openfl_TextureSize;
			if (uClamp) pixel = clamp(pixel, uArea.xy + 0.5, uArea.zw - 0.5);
			else if (pixel.x < uArea.x || pixel.y < uArea.y || pixel.x > uArea.z || pixel.y > uArea.w) return uColor;

			vec4 color = texture2D(openfl_Texture, pixel / openfl_TextureSize);
			// less than half a step of 8 bits is a trace of the next pixel, which some drivers mix in
			if (color.a > 0.002) color.rgb /= color.a;
			return color;
		}")
	@:glFragmentSource("#pragma header

		void main(void) {

			vec4 sum = vec4(0.0);
			vec2 middle = floor(uSize / 2.0);

			for (int row = 0; row < 15; row++)
			{
				if (float(row) >= uSize.y) break;

				for (int column = 0; column < 15; column++)
				{
					if (float(column) >= uSize.x) break;

					vec2 place = vec2(float(column), float(row));
					vec4 value = texture2D(matrix, (place + 0.5) / 16.0);
					float factor = (value.g * 256.0 + value.b) / 257.0;
					if (value.r > 0.5) factor = -factor;
					sum += getColor(openfl_TextureCoordv + (place - middle) / openfl_TextureSize) * factor;
				}
			}

			sum *= uFactor;
			sum += uBias;

			if (uPreserveAlpha) sum.a = texture2D(openfl_Texture, openfl_TextureCoordv).a;

			sum = clamp(sum, 0.0, 1.0);
			vec2 place = openfl_TextureCoordv * openfl_TextureSize;
			bool isInside = place.x > uBounds.x && place.y > uBounds.y && place.x < uBounds.z && place.y < uBounds.w;
			gl_FragColor = isInside ? vec4(sum.rgb * sum.a, sum.a) : vec4(0.0);

		}")
	public function new()
	{
		super();
	}
}
#else
typedef ConvolutionFilter = flash.filters.ConvolutionFilter;
#end

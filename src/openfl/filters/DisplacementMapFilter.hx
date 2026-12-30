package openfl.filters;

#if !flash
import openfl.display.BitmapDataChannel;
import openfl.geom.Rectangle;
import openfl.geom.Point;
import openfl.display.BitmapData;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
#if lime
import lime._internal.graphics.ImageCanvasUtil;
#end

/**
	The DisplacementMapFilter class uses the pixel values from the specified
	BitmapData object (called the _displacement map image_) to perform a
	displacement of an object. You can use this filter to apply a warped or
	mottled effect to any object that inherits from the DisplayObject class,
	such as MovieClip, SimpleButton, TextField, and Video objects, as well as
	to BitmapData objects.

	The use of filters depends on the object to which you apply the filter:

	* To apply filters to a display object, use the `filters` property of the
	display object. Setting the `filters` property of an object does not
	modify the object, and you can remove the filter by clearing the `filters`
	property.
	* To apply filters to BitmapData objects, use the
	`BitmapData.applyFilter()` method. Calling `applyFilter()` on a BitmapData
	object takes the source BitmapData object and the filter object and
	generates a filtered image.

	If you apply a filter to a display object, the value of the
	`cacheAsBitmap` property of the display object is set to `true`. If you
	clear all filters, the original value of `cacheAsBitmap` is restored.

	The filter uses the following formula:

	```
	dstPixel[x, y] = srcPixel[x + ((componentX(x, y) - 128) * scaleX) / 256, y + ((componentY(x, y) - 128) * scaleY) / 256)
	```

	where `componentX(x, y)` gets the `componentX` property color value from
	the `mapBitmap` property at `(x - mapPoint.x ,y - mapPoint.y)`.

	The map image used by the filter is scaled to match the Stage scaling. It
	is not scaled when the object itself is scaled.

	This filter supports Stage scaling. However, general scaling, rotation,
	and skewing are not supported. If the object itself is scaled (if the
	`scaleX` and `scaleY` properties are set to a value other than 1.0), the
	filter effect is not scaled. It is scaled only when the user zooms in on
	the Stage.

	@see `openfl.display.DisplayObject.filters`
	@see `openfl.display.BitmapData.applyFilter`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.geom.Point)
@:access(openfl.geom.Rectangle)
@:final class DisplacementMapFilter extends BitmapFilter
{
	// More would make bitmaps that are larger than textures can be
	@:noCompletion private static inline var MAX_ROOM:Int = 2048;
	@:noCompletion private static var __displacementMapShader:DisplacementMapShader = new DisplacementMapShader();

	/**
		Specifies the alpha transparency value to use for out-of-bounds
		displacements. It is specified as a normalized value from 0.0 to 1.0.
		For example, .25 sets a transparency value of 25%. The default value
		is 0. Use this property if the `mode` property is set to
		`DisplacementMapFilterMode.COLOR`.
	**/
	public var alpha(get, set):Float;

	/**
		Specifies what color to use for out-of-bounds displacements. The valid
		range of displacements is 0.0 to 1.0. Values are in hexadecimal
		format. The default value for `color` is 0. Use this property if the
		`mode` property is set to `DisplacementMapFilterMode.COLOR`.
	**/
	public var color(get, set):Int;

	/**
		Describes which color channel to use in the map image to displace the
		_x_ result. Possible values are BitmapDataChannel constants:
		* `BitmapDataChannel.ALPHA`
		* `BitmapDataChannel.BLUE`
		* `BitmapDataChannel.GREEN`
		* `BitmapDataChannel.RED`
	**/
	public var componentX(get, set):Int;

	/**
		Describes which color channel to use in the map image to displace the
		_y_ result. Possible values are BitmapDataChannel constants:
		* `BitmapDataChannel.ALPHA`
		* `BitmapDataChannel.BLUE`
		* `BitmapDataChannel.GREEN`
		* `BitmapDataChannel.RED`
	**/
	public var componentY(get, set):Int;

	/**
		A BitmapData object containing the displacement map data.

		@throws TypeError The BitmapData is null when being set
	**/
	public var mapBitmap(get, set):BitmapData;

	/**
		A value that contains the offset of the upper-left corner of the
		target display object from the upper-left corner of the map image.

		@throws TypeError The Point is null when being set
	**/
	public var mapPoint(get, set):Point;

	/**
		The mode for the filter. Possible values are DisplacementMapFilterMode
		constants:
		* `DisplacementMapFilterMode.WRAP` — Wraps the displacement value to
		the other side of the source image.
		* `DisplacementMapFilterMode.CLAMP` — Clamps the displacement value
		to the edge of the source image.
		* `DisplacementMapFilterMode.IGNORE` — If the displacement value is
		out of range, ignores the displacement and uses the source pixel.
		* `DisplacementMapFilterMode.COLOR` — If the displacement value is
		outside the image, substitutes the values in the `color` and `alpha`
		properties.

		@throws ArgumentError The mode string is not one of the valid types
		@throws TypeError     The String is null when being set
	**/
	public var mode(get, set):DisplacementMapFilterMode;

	/**
		The multiplier to use to scale the _x_ displacement result from the
		map calculation.
	**/
	public var scaleX(get, set):Float;

	/**
		The multiplier to use to scale the _y_ displacement result from the
		map calculation.
	**/
	public var scaleY(get, set):Float;

	@:noCompletion private var __alpha:Float;
	@:noCompletion private var __color:Int;
	@:noCompletion private var __componentX:Int;
	@:noCompletion private var __componentY:Int;
	// How far the values of each channel of the map are from 128 at most, or -1 if that is not known yet
	@:noCompletion private var __distances:Array<Int>;
	@:noCompletion private var __distancesVersion:Int;
	@:noCompletion private var __mapBitmap:BitmapData;
	@:noCompletion private var __mapPoint:Point;
	@:noCompletion private var __mode:DisplacementMapFilterMode;
	@:noCompletion private var __scaleX:Float;
	@:noCompletion private var __scaleY:Float;

	/**
		Initializes a DisplacementMapFilter instance with the specified
		parameters.

		@param mapBitmap  A BitmapData object containing the displacement map
						  data.
		@param mapPoint   A value that contains the offset of the upper-left
						  corner of the target display object from the
						  upper-left corner of the map image.
		@param componentX Describes which color channel to use in the map
						  image to displace the _x_ result. Possible values
						  are the BitmapDataChannel constants.
		@param componentY Describes which color channel to use in the map
						  image to displace the _y_ result. Possible values
						  are the BitmapDataChannel constants.
		@param scaleX     The multiplier to use to scale the _x_ displacement
						  result from the map calculation.
		@param scaleY     The multiplier to use to scale the _y_ displacement
						  result from the map calculation.
		@param mode       The mode of the filter. Possible values are the
						  DisplacementMapFilterMode constants.
		@param color      Specifies the color to use for out-of-bounds
						  displacements. The valid range of displacements is
						  0.0 to 1.0. Use this parameter if `mode` is set to
						  `DisplacementMapFilterMode.COLOR`.
		@param alpha      Specifies what alpha value to use for out-of-bounds
						  displacements. It is specified as a normalized value
						  from 0.0 to 1.0. For example, .25 sets a
						  transparency value of 25%. Use this parameter if
						  `mode` is set to `DisplacementMapFilterMode.COLOR`.
	**/
	public function new(mapBitmap:BitmapData = null, mapPoint:Point = null, componentX:Int = 0, componentY:Int = 0, scaleX:Float = 0.0, scaleY:Float = 0.0,
			mode:DisplacementMapFilterMode = WRAP, color:Int = 0, alpha:Float = 0.0)
	{
		super();

		__mapBitmap = mapBitmap;
		__mapPoint = (mapPoint != null) ? __truncate(mapPoint) : new Point();
		__componentX = componentX;
		__componentY = componentY;
		__scaleX = __limitScale(scaleX);
		__scaleY = __limitScale(scaleY);
		__mode = mode;
		__distancesVersion = -1;
		__color = color & 0xFFFFFF;
		__alpha = BitmapFilter.__limit(alpha, 1);

		__needSecondBitmapData = true;
		__preserveObject = false;
		__renderDirty = true;

		__updateSize();
	}

	public override function clone():BitmapFilter
	{
		var filter = new DisplacementMapFilter(null, __mapPoint.clone(), __componentX, __componentY, __scaleX, __scaleY, __mode, __color, __alpha);
		// so that it need not look at each pixel of the map again
		filter.__distances = __distances;
		filter.__distancesVersion = __distancesVersion;
		filter.__mapBitmap = __mapBitmap;
		filter.__updateSize();
		return filter;
	}

	@:noCompletion private override function __applyFilter(bitmapData:BitmapData, sourceBitmapData:BitmapData, sourceRect:Rectangle, destPoint:Point):BitmapData
	{
		if (__mapBitmap == null || !__mapBitmap.readable) return sourceBitmapData;

		var area = __filledRect != null ? __filledRect : sourceBitmapData.rect;
		var extensionX = __leftExtension;
		var extensionY = __topExtension;
		var x = Std.int(area.x);
		var y = Std.int(area.y);
		var width = Std.int(area.width);
		var height = Std.int(area.height);

		__move(bitmapData, sourceBitmapData, x, y, width, height, -extensionX, -extensionY, width + extensionX, height + extensionY, x, y);
		return bitmapData;
	}

	// BitmapData.applyFilter(): the whole of the source can come into the rectangle
	@:noCompletion private function __applyTo(bitmapData:BitmapData, sourceBitmapData:BitmapData, x:Int, y:Int, width:Int, height:Int, destX:Int,
			destY:Int):Void
	{
		var left = x;
		var top = y;
		var right = x + width;
		var bottom = y + height;
		var toX = destX - x;
		var toY = destY - y;

		if (__mapBitmap != null && __mapBitmap.readable)
		{
			var reachX = __getReach(__componentX, __scaleX);
			var reachY = __getReach(__componentY, __scaleY);
			left -= reachX;
			top -= reachY;
			right += reachX;
			bottom += reachY;
		}

		if (__mode != COLOR)
		{
			// Flash adds the part that is left of the rectangle and above it twice
			left = Std.int(Math.max(left, 0));
			top = Std.int(Math.max(top, 0));
			toX += left - x;
			toY += top - y;
			right = Std.int(Math.min(right, sourceBitmapData.width));
			bottom = Std.int(Math.min(bottom, sourceBitmapData.height));
		}

		__move(bitmapData, sourceBitmapData, 0, 0, sourceBitmapData.width, sourceBitmapData.height, left, top, right, bottom, toX, toY);
	}

	// How many pixels this map moves a pixel at most
	@:noCompletion private function __getReach(component:Int, scale:Float):Int
	{
		if (__mapBitmap == null || scale == 0) return 0;

		var most = 0;

		#if lime
		var image = __mapBitmap.image;
		// a map that is only on the graphics card
		if (image == null) return Std.int(Math.abs(scale) / 2);

		var offset = DisplacementMapRenderer.getOffset(image, component);
		if (offset < 0) return 0;

		if (__distancesVersion != image.version)
		{
			__distancesVersion = image.version;
			__distances = [-1, -1, -1, -1];
		}

		most = __distances[offset];
		if (most >= 0) return Std.int(most * Math.abs(scale) / 256);
		most = 0;

		#if (js && html5)
		ImageCanvasUtil.convertToData(image);
		#end

		for (y in 0...image.height)
		{
			for (x in 0...image.width)
			{
				var distance = DisplacementMapRenderer.getValue(image, x, y, offset) - 128;
				if (distance < 0) distance = -distance;
				if (distance > most) most = distance;
			}
		}

		__distances[offset] = most;
		#end

		return Std.int(most * Math.abs(scale) / 256);
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		#if !macro
		__displacementMapShader.mapTexture.input = __mapBitmap;
		__displacementMapShader.uMapPoint.value = __mapPoint != null ? [__mapPoint.x, __mapPoint.y] : [0, 0];
		__displacementMapShader.uMapSize.value = [__mapBitmap.width, __mapBitmap.height];
		__displacementMapShader.uPixelRatio.value = [__pixelRatio];
		__displacementMapShader.uScale.value = [__scaleX * __pixelRatio * 0xFF / 0x100, __scaleY * __pixelRatio * 0xFF / 0x100];
		__displacementMapShader.uComponentX.value = __getSelection(__componentX);
		__displacementMapShader.uComponentY.value = __getSelection(__componentY);
		__displacementMapShader.uMode.value = [__mode == CLAMP ? 1 : __mode == IGNORE ? 2 : __mode == COLOR ? 3 : 0];
		__displacementMapShader.uColor.value = [
			((__color >> 16) & 0xFF) / 0xFF * __alpha,
			((__color >> 8) & 0xFF) / 0xFF * __alpha,
			(__color & 0xFF) / 0xFF * __alpha,
			__alpha
		];
		__displacementMapShader.uArea.value = [__filledRect.x, __filledRect.y, __filledRect.right, __filledRect.bottom];
		__displacementMapShader.uBounds.value = __getFilledBounds();
		#end

		return __displacementMapShader;
	}

	@:noCompletion private static function __getSelection(component:Int):Array<Float>
	{
		return switch (component)
		{
			case BitmapDataChannel.RED: [1, 0, 0, 0];
			case BitmapDataChannel.GREEN: [0, 1, 0, 0];
			case BitmapDataChannel.BLUE: [0, 0, 1, 0];
			case BitmapDataChannel.ALPHA: [0, 0, 0, 1];
			default: [0, 0, 0, 0];
		}
	}

	// Draws a part of the source, whose places count from x and y
	@:noCompletion private function __move(target:BitmapData, source:BitmapData, x:Int, y:Int, width:Int, height:Int, left:Int, top:Int, right:Int,
			bottom:Int, toX:Int, toY:Int):Void
	{
		#if lime
		#if (js && html5)
		ImageCanvasUtil.convertToData(target.image);
		ImageCanvasUtil.convertToData(source.image);
		if (__mapBitmap != null && __mapBitmap.readable) ImageCanvasUtil.convertToData(__mapBitmap.image);
		#end

		var renderer = new DisplacementMapRenderer(source.image, x, y, width, height, __mode, __color, Std.int(__alpha * 0xFF));
		renderer.draw(target.image, __mapBitmap != null && __mapBitmap.readable ? __mapBitmap.image : null, __mapPoint != null ? Std.int(__mapPoint.x) : 0, __mapPoint != null ? Std.int(__mapPoint.y) : 0,
			__componentX, __componentY, __scaleX * __pixelRatio, __scaleY * __pixelRatio, left, top, right, bottom, toX, toY, __pixelRatio);
		#end
	}

	@:noCompletion private static function __limitScale(value:Float):Float
	{
		return value > 0xFFFF ? 0xFFFF : value < -0xFFFF ? -0xFFFF : value;
	}

	// The map is always at a whole pixel
	@:noCompletion private static function __truncate(point:Point):Point
	{
		return new Point(Std.int(point.x), Std.int(point.y));
	}

	// Outside of the object there is something with the mode "color" only
	@:noCompletion private function __updateSize():Void
	{
		__numShaderPasses = __mapBitmap == null ? 0 : 1;
		__leftExtension = __rightExtension = __mode == COLOR ? __getRoom(__componentX, __scaleX) : 0;
		__topExtension = __bottomExtension = __mode == COLOR ? __getRoom(__componentY, __scaleY) : 0;
	}

	@:noCompletion private function __getRoom(component:Int, scale:Float):Int
	{
		var reach = __getReach(component, scale);
		return reach < MAX_ROOM ? reach : MAX_ROOM;
	}

	// Get & Set Methods
	@:noCompletion private function get_alpha():Float
	{
		return __alpha;
	}

	@:noCompletion private function set_alpha(value:Float):Float
	{
		value = BitmapFilter.__limit(value, 1);
		if (value != __alpha) __renderDirty = true;
		return __alpha = value;
	}

	@:noCompletion private function get_componentX():Int
	{
		return __componentX;
	}

	@:noCompletion private function set_componentX(value:Int):Int
	{
		if (value != __componentX)
		{
			__componentX = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_componentY():Int
	{
		return __componentY;
	}

	@:noCompletion private function set_componentY(value:Int):Int
	{
		if (value != __componentY)
		{
			__componentY = value;
			__updateSize();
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
		if (value != __color) __renderDirty = true;
		return __color = value;
	}

	@:noCompletion private function get_scaleX():Float
	{
		return __scaleX;
	}

	@:noCompletion private function set_scaleX(value:Float):Float
	{
		value = __limitScale(value);
		if (value != __scaleX)
		{
			__scaleX = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_scaleY():Float
	{
		return __scaleY;
	}

	@:noCompletion private function set_scaleY(value:Float):Float
	{
		value = __limitScale(value);
		if (value != __scaleY)
		{
			__scaleY = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_mapBitmap():BitmapData
	{
		return __mapBitmap;
	}

	@:noCompletion private function set_mapBitmap(value:BitmapData):BitmapData
	{
		if (value != __mapBitmap)
		{
			__mapBitmap = value;
			__distancesVersion = -1;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}

	@:noCompletion private function get_mapPoint():Point
	{
		return __mapPoint;
	}

	@:noCompletion private function set_mapPoint(value:Point):Point
	{
		__mapPoint = value != null ? __truncate(value) : null;
		__renderDirty = true;
		return value;
	}

	@:noCompletion private function get_mode():String
	{
		return __mode;
	}

	@:noCompletion private function set_mode(value:String):String
	{
		if (value != __mode)
		{
			__mode = value;
			__updateSize();
			__renderDirty = true;
		}
		return value;
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
private class DisplacementMapShader extends BitmapFilterShader
{
	@:glFragmentHeader("uniform sampler2D mapTexture;

		uniform vec4 uArea;
		uniform vec4 uBounds;
		uniform vec4 uColor;
		uniform vec4 uComponentX;
		uniform vec4 uComponentY;
		uniform vec2 uMapPoint;
		uniform vec2 uMapSize;
		uniform float uMode;
		uniform float uPixelRatio;
		uniform vec2 uScale;

		// The color of a whole pixel, that may lie outside of the object
		vec4 getColor(vec2 pixel)
		{
			vec2 size = uArea.zw - uArea.xy;
			bool isOutside = pixel.x < 0.0 || pixel.y < 0.0 || pixel.x >= size.x || pixel.y >= size.y;

			if (isOutside)
			{
				if (uMode > 0.5) pixel = clamp(pixel, vec2(0.0), size - 1.0);
				else pixel = mod(pixel, size);
			}

			// no return before this one: macOS without a graphics card went on after it for some of the pixels
			vec4 color = texture2D(openfl_Texture, (uArea.xy + pixel + 0.5) / openfl_TextureSize);
			return isOutside && uMode > 2.5 ? uColor : color;
		}")
	@:glFragmentSource("#pragma header

		void main(void) {

			vec2 size = uArea.zw - uArea.xy;
			vec2 place = floor(openfl_TextureCoordv * openfl_TextureSize) - uArea.xy;
			vec2 mapPlace = (floor((place + 0.5) / uPixelRatio) - uMapPoint + 0.5) / uMapSize;
			vec2 move = vec2(0.0);

			if (mapPlace.x > 0.0 && mapPlace.y > 0.0 && mapPlace.x < 1.0 && mapPlace.y < 1.0)
			{
				vec4 color = texture2D(mapTexture, mapPlace);
				if (color.a > 0.002) color.rgb /= color.a;
				if (uComponentX != vec4(0.0)) move.x = (dot(color, uComponentX) - 128.0 / 255.0) * uScale.x;
				if (uComponentY != vec4(0.0)) move.y = (dot(color, uComponentY) - 128.0 / 255.0) * uScale.y;
			}

			// a color of the map is not quite a whole number here
			vec2 moved = place + move + 0.0005;
			vec2 pixel = floor(moved);
			vec2 part = moved - pixel;

			if (uMode > 1.5 && uMode < 2.5)
			{
				if (pixel.x < 0.0 || pixel.x >= size.x) pixel.x = place.x;
				if (pixel.y < 0.0 || pixel.y >= size.y) pixel.y = place.y;
			}

			vec4 upper = mix(getColor(pixel), getColor(pixel + vec2(1.0, 0.0)), part.x);
			vec4 lower = mix(getColor(pixel + vec2(0.0, 1.0)), getColor(pixel + vec2(1.0, 1.0)), part.x);
			vec2 middle = place + uArea.xy + 0.5;
			bool isInside = middle.x > uBounds.x && middle.y > uBounds.y && middle.x < uBounds.z && middle.y < uBounds.w;
			gl_FragColor = isInside ? mix(upper, lower, part.y) : vec4(0.0);

		}")
	public function new()
	{
		super();
	}
}
#else
typedef DisplacementMapFilter = flash.filters.DisplacementMapFilter;
#end

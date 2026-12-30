package openfl.display;

#if !flash
import openfl.display._internal.CairoGraphics;
import openfl.display._internal.CanvasGraphics;
import openfl.display._internal.Context3DBuffer;
import openfl.display._internal.Context3DShaderRunner;
import openfl.display._internal.DrawCommandBuffer;
import openfl.display._internal.DrawCommandReader;
import openfl.display._internal.ShaderBuffer;
import openfl.display3D.IndexBuffer3D;
import openfl.display3D.VertexBuffer3D;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.utils._internal.Float32Array;
import openfl.utils._internal.UInt16Array;
import openfl.utils.ObjectPool;
import openfl.Vector;
#if lime
import lime.graphics.cairo.Cairo;
#end
#if (js && html5)
import js.html.CanvasElement;
import js.html.CanvasRenderingContext2D;
#end

/**
	The Graphics class contains a set of methods that you can use to create a
	vector shape. Display objects that support drawing include Sprite and Shape
	objects. Each of these classes includes a `graphics` property
	that is a Graphics object. The following are among those helper functions
	provided for ease of use: `drawRect()`,
	`drawRoundRect()`, `drawCircle()`, and
	`drawEllipse()`.

	You cannot create a Graphics object directly from Haxe code. If
	you call `new Graphics()`, an exception is thrown.

	The Graphics class is final; it cannot be subclassed.

	@see [Basics of the drawing API](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/basics-of-the-drawing-api.html)
	@see [Drawing lines and curves](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-lines-and-curves.html)
	@see [Drawing shapes using built-in methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-shapes-using-built-in-methods.html)
	@see [Creating gradient lines and fills](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/creating-gradient-lines-and-fills.html)
	@see [Using the Math class with drawing methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/using-the-math-class-with-drawing-methods.html)
	@see [Understanding the Graphics class](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/understanding-the-graphics-class.html)
	@see [Advanced use of the drawing API](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/advanced-use-of-the-drawing-api/)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.GraphicsPath)
@:access(openfl.display.IGraphicsData)
@:access(openfl.display.IGraphicsFill)
@:access(openfl.display.Shader)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@:final class Graphics
{
	@:noCompletion private static var maxTextureHeight:Null<Int> = null;
	@:noCompletion private static var maxTextureWidth:Null<Int> = null;

	@:noCompletion private var __bounds:Rectangle;
	@:noCompletion private var __commands:DrawCommandBuffer;
	// The same shape with opaque fills and lines, while a blendShader needs it
	@:noCompletion private var __coverage:Shape;
	@:noCompletion private var __dirty(default, set):Bool = true;
	@:noCompletion private var __hitTestRects:Array<Float>;
	@:noCompletion private var __hitTestRectsLength:Int = -1;
	@:noCompletion private var __hitTestRectsX:Float;
	@:noCompletion private var __hitTestRectsY:Float;
	@:noCompletion private var __hardwareDirty:Bool;
	@:noCompletion private var __height:Int;
	// Whether the hardware renderer can draw the commands, null while that is not known
	@:noCompletion private var __isCompatible:Null<Bool> = null;
	// Whether the hardware renderer has drawn the commands themselves, and not `__bitmap`, which there may be as
	// well for `draw()` on a BitmapData that is not in hardware
	@:noCompletion private var __isDrawnAsMask:Bool;
	@:noCompletion private var __joinedFills:Int = 0;
	@:noCompletion private var __isDrawnInHardware:Bool = false;
	// see GraphicsTint: less than 0 while it is not known
	@:noCompletion private var __layers:Int = -1;
	@:noCompletion private var __hasMixedColors:Bool;
	@:noCompletion private var __logicalBounds:Rectangle;
	// The same without the width of the lines, for getRect()
	@:noCompletion private var __logicalRect:Rectangle;
	@:noCompletion private static var __withoutLines:Bool = false;
	@:noCompletion private var __logicalStrokePadding:Float;
	@:noCompletion private var __managed:Bool;
	@:noCompletion private var __isBitmapUpright:Bool = false;
	@:noCompletion private var __positionX:Float;
	@:noCompletion private var __positionY:Float;
	@:noCompletion private var __quadBuffer:Context3DBuffer;
	// Set by a renderer that draws the content as a plane in 3D while it rasterizes it; whether the
	// bitmap was rasterized so
	@:noCompletion private var __renderIn3D:Bool;
	@:noCompletion private var __bitmapIn3D:Bool;
	// Where in the pixels of `__bitmap` the shape starts, which may be between two of them
	@:noCompletion private var __bitmapX:Float;
	@:noCompletion private var __bitmapY:Float;
	@:noCompletion private var __renderScale3D:Matrix;
	@:noCompletion private var __renderTransform:Matrix;
	@:noCompletion private var __shaderBufferPool:ObjectPool<ShaderBuffer>;
	@:noCompletion private var __softwareDirty:Bool;
	// __bounds with the room that lines need beyond it at the size on the screen
	@:noCompletion private var __renderBounds:Rectangle;
	// All of these bounds, while only a part of them is drawn, which is __renderBounds then
	@:noCompletion private var __wholeBounds:Rectangle;
	@:noCompletion private var __shownBounds:Rectangle;
	// What the shape is drawn on, in its pixels, or null where all of the shape is to be drawn
	@:noCompletion private var __shownOn:Rectangle;
	@:noCompletion private var __strokePadding:Float;
	// how far the widest line reaches from its middle, 0 without one, and the scale modes of all, a bit for each
	@:noCompletion private var __strokeReach:Float;
	// From the pixels of the shape's bitmap to those of the screen
	@:noCompletion private var __screenTransform:Matrix;
	// Where the shape's axes point to on the screen, as far as the width of its lines depends on it
	@:noCompletion private var __strokeAxes:Matrix;
	// With a skewed shape, the pen that lines are drawn with in its bitmap to be round on the screen, or null
	@:noCompletion private var __strokePen:Matrix;
	@:noCompletion private var __strokeScaleModes:Int;
	@:noCompletion private var __pixelRatio:Float;
	// For a program that enlarges what it shows by the scale of the window: how many pixels of the screen lines count as
	// one, for hairlines and lines that are not scaled. 0 means the scale of the window.
	@:keep @:noCompletion private static var __linePixelRatio:Float = 0;
	// the alpha and the colors that `__bitmap` is drawn with, null for its own
	@:noCompletion private var __tint:ColorTransform;
	@:noCompletion private var __transformDirty:Bool;
	@:noCompletion private var __triangleIndexBuffer:IndexBuffer3D;
	@:noCompletion private var __triangleIndexBufferCount:Int;
	@:noCompletion private var __triangleIndexBufferData:UInt16Array;
	@:noCompletion private var __usedShaderBuffers:List<ShaderBuffer>;
	@:noCompletion private var __vertexBuffer:VertexBuffer3D;
	@:noCompletion private var __vertexBufferCount:Int;
	@:noCompletion private var __vertexBufferCountUVT:Int;
	@:noCompletion private var __vertexBufferData:Float32Array;
	@:noCompletion private var __vertexBufferDataUVT:Float32Array;
	@:noCompletion private var __vertexBufferUVT:VertexBuffer3D;
	@:noCompletion private var __maskCommands:DrawCommandBuffer;
	@:noCompletion private var __visible:Bool;
	// private var __cachedTexture:RenderTexture;
	@:noCompletion private var __owner:DisplayObject;
	@:noCompletion private var __width:Int;
	@:noCompletion private var __worldTransform:Matrix;
	#if (js && html5)
	@:noCompletion private var __canvas:CanvasElement;
	@:noCompletion private var __context:#if lime CanvasRenderingContext2D #else Dynamic #end;
	#else
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __cairo:#if lime Cairo #else Dynamic #end;
	#end
	@:noCompletion private var __bitmap:BitmapData;
	@:noCompletion private var __bitmapScaleX:Float;
	@:noCompletion private var __bitmapScaleY:Float;

	@:noCompletion private function new(owner:DisplayObject)
	{
		__owner = owner;

		__commands = new DrawCommandBuffer();
		__strokePadding = 0;
		__strokeReach = 0;
		__strokeScaleModes = 0;
		__strokeAxes = new Matrix();
		__logicalStrokePadding = 0;
		__positionX = 0;
		__positionY = 0;
		__width = 0;
		__height = 0;

		__bitmapScaleX = 1;
		__bitmapScaleY = 1;
		__bitmapX = 0;
		__bitmapY = 0;

		#if (js && html5)
		moveTo(0, 0);
		#end
	}

	/**
		Fills a drawing area with a bitmap image. The bitmap can be repeated or
		tiled to fill the area. The fill remains in effect until you call the
		`beginFill()`, `beginBitmapFill()`,
		`beginGradientFill()`, or `beginShaderFill()`
		method. Calling the `clear()` method clears the fill.

		The application renders the fill whenever three or more points are
		drawn, or when the `endFill()` method is called.

		@param bitmap A transparent or opaque bitmap image that contains the bits
					  to be displayed.
		@param matrix A matrix object (of the openfl.geom.Matrix class), which you
					  can use to define transformations on the bitmap. For
					  example, you can use the following matrix to rotate a bitmap
					  by 45 degrees(pi/4 radians):

					  ```haxe
					  matrix = new openfl.geom.Matrix();
					  matrix.rotate(Math.PI / 4);
					  ```

		@param repeat If `true`, the bitmap image repeats in a tiled
					  pattern. If `false`, the bitmap image does not
					  repeat, and the edges of the bitmap are used for any fill
					  area that extends beyond the bitmap.

					  For example, consider the following bitmap (a 20 x
					  20-pixel checkerboard pattern):

					  ![20 by 20 pixel checkerboard](/images/movieClip_beginBitmapFill_repeat_1.jpg)

					  When `repeat` is set to `true`(as
					  in the following example), the bitmap fill repeats the
					  bitmap:

					  ![60 by 60 pixel checkerboard](/images/movieClip_beginBitmapFill_repeat_2.jpg)

					  When `repeat` is set to `false`,
					  the bitmap fill uses the edge pixels for the fill area
					  outside the bitmap:

					  ![60 by 60 pixel image with no repeating](/images/movieClip_beginBitmapFill_repeat_3.jpg)
		@param smooth If `false`, upscaled bitmap images are rendered
					  by using a nearest-neighbor algorithm and look pixelated. If
					  `true`, upscaled bitmap images are rendered by
					  using a bilinear algorithm. Rendering by using the nearest
					  neighbor algorithm is faster.
	**/
	public function beginBitmapFill(bitmap:BitmapData, matrix:Matrix = null, repeat:Bool = true, smooth:Bool = false):Void
	{
		__commands.beginBitmapFill(bitmap, __copyMatrix(matrix), repeat, smooth);

		__visible = true;
	}

	/**
		Specifies a simple one-color fill that subsequent calls to other Graphics
		methods (such as `lineTo()` or `drawCircle()`) use
		when drawing. The fill remains in effect until you call the
		`beginFill()`, `beginBitmapFill()`,
		`beginGradientFill()`, or `beginShaderFill()`
		method. Calling the `clear()` method clears the fill.

		The application renders the fill whenever three or more points are
		drawn, or when the `endFill()` method is called.

		@param color The color of the fill (0xRRGGBB).
		@param alpha The alpha value of the fill (0.0 to 1.0).
	**/
	public function beginFill(color:Int = 0, alpha:Float = 1):Void
	{
		__commands.beginFill(color & 0xFFFFFF, alpha);

		if (alpha > 0) __visible = true;
	}

	/**
		Specifies a gradient fill used by subsequent calls to other Graphics
		methods (such as `lineTo()` or `drawCircle()`) for
		the object. The fill remains in effect until you call the
		`beginFill()`, `beginBitmapFill()`,
		`beginGradientFill()`, or `beginShaderFill()`
		method. Calling the `clear()` method clears the fill.

		The application renders the fill whenever three or more points are
		drawn, or when the `endFill()` method is called.

		@param	type	A value from the GradientType class that specifies which gradient type to use:
		`GradientType.LINEAR` or `GradientType.RADIAL`.

		@param	colors	An array of RGB hexadecimal color values used in the gradient; for example, red is 0xFF0000,
		blue is 0x0000FF, and so on. You can specify up to 15 colors. For each color, specify a corresponding value
		in the `alphas` and `ratios` parameters.

		@param	alphas	An array of alpha values for the corresponding colors in the `colors` array; valid values
		are 0 to 1. If the value is less than 0, the default is 0. If the value is greater than 1, the default is 1.

		@param	ratios	An array of color distribution ratios; valid values are 0-255. This value defines the
		percentage of the width where the color is sampled at 100%. The value 0 represents the left position in the
		gradient box, and 255 represents the right position in the gradient box.

		**Note:** This value represents positions in the gradient box, not the coordinate space of the final gradient,
		which can be wider or thinner than the gradient box. Specify a value for each value in the `colors` parameter.

		For example, for a linear gradient that includes two colors, blue and green, the following example illustrates
		the placement of the colors in the gradient based on different values in the ratios array:

		| ratios | Gradient |
		| --- | --- |
		| `[0, 127]` | ![linear gradient blue to green with ratios 0 and 127](/images/gradient-ratios-1.jpg) |
		| `[0, 255]` | ![linear gradient blue to green with ratios 0 and 255](/images/gradient-ratios-2.jpg) |
		| `[127, 255]` | ![linear gradient blue to green with ratios 127 and 255](/images/gradient-ratios-3.jpg) |

		The values in the array must increase sequentially; for example, `[0, 63, 127, 190, 255]`.

		@param	matrix	A transformation matrix as defined by the openfl.geom.Matrix class. The openfl.geom.Matrix
		class includes a `createGradientBox()` method, which lets you conveniently set up the matrix for use with the
		`beginGradientFill()` method.

		@param	spreadMethod	A value from the SpreadMethod class that specifies which spread method to use, either:
		`SpreadMethod.PAD`, `SpreadMethod.REFLECT`, or `SpreadMethod.REPEAT`.

		For example, consider a simple linear gradient between two colors:

		```as3
		import flash.geom.*
		import flash.display.*
		var fillType:String = GradientType.LINEAR;
		var colors:Array = [0xFF0000, 0x0000FF];
		var alphas:Array = [1, 1];
		var ratios:Array = [0x00, 0xFF];
		var matr:Matrix = new Matrix();
		matr.createGradientBox(20, 20, 0, 0, 0);
		var spreadMethod:String = SpreadMethod.PAD;
		this.graphics.beginGradientFill(fillType, colors, alphas, ratios, matr, spreadMethod);
		this.graphics.drawRect(0,0,100,100);
		```

		This example uses `SpreadMethod.PAD` for the spread method, and the gradient fill looks like the following:

		![linear gradient with SpreadMethod.PAD](/images/beginGradientFill_spread_pad.jpg)

		If you use SpreadMethod.REFLECT for the spread method, the gradient fill looks like the following:

		![linear gradient with SpreadMethod.REFLECT](/images/beginGradientFill_spread_reflect.jpg)

		If you use SpreadMethod.REPEAT for the spread method, the gradient fill looks like the following:

		![linear gradient with SpreadMethod.REPEAT](/images/beginGradientFill_spread_repeat.jpg)

		@param	interpolationMethod	A value from the InterpolationMethod class that specifies which value to use:
		`InterpolationMethod.LINEAR_RGB` or `InterpolationMethod.RGB`

		For example, consider a simple linear gradient between two colors (with the `spreadMethod` parameter set to
		`SpreadMethod.REFLECT`). The different interpolation methods affect the appearance as follows:

		| | |
		| --- | --- |
		| ![linear gradient with InterpolationMethod.LINEAR_RGB](/images/beginGradientFill_interp_linearrgb.jpg)<br>`InterpolationMethod.LINEAR_RGB` | ![linear gradient with InterpolationMethod.RGB](/images/beginGradientFill_interp_rgb.jpg)<br>`InterpolationMethod.RGB` |

		@param	focalPointRatio	A number that controls the location of the focal point of the gradient. 0 means that
		the focal point is in the center. 1 means that the focal point is at one border of the gradient circle. -1
		means that the focal point is at the other border of the gradient circle. A value less than -1 or greater
		than 1 is rounded to -1 or 1. For example, the following example shows a `focalPointRatio` set to 0.75:

		![radial gradient with focalPointRatio set to 0.75](/images/radial_sketch.jpg)

		@throws ArgumentError If the `type` parameter is not valid.

		@see [Creating gradient lines and fills](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/creating-gradient-lines-and-fills.html)
	**/
	public function beginGradientFill(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix = null,
			spreadMethod:SpreadMethod = SpreadMethod.PAD, interpolationMethod:InterpolationMethod = InterpolationMethod.RGB, focalPointRatio:Float = 0):Void
	{
		if (colors == null || colors.length == 0) return;

		if (alphas == null)
		{
			alphas = [];

			for (i in 0...colors.length)
			{
				alphas.push(1);
			}
		}

		if (ratios == null)
		{
			ratios = [];

			for (i in 0...colors.length)
			{
				ratios.push(Math.ceil((i / (colors.length - 1)) * 255));
			}
		}

		if (alphas.length < colors.length || ratios.length < colors.length) return;

		__commands.beginGradientFill(type, colors, alphas, ratios, __copyMatrix(matrix), spreadMethod, interpolationMethod, focalPointRatio);

		for (alpha in alphas)
		{
			if (alpha > 0)
			{
				__visible = true;
				break;
			}
		}
	}

	/**
		Specifies a shader fill used by subsequent calls to other Graphics
		methods (such as `lineTo()` or `drawCircle()`) for the object. The
		fill remains in effect until you call the `beginFill()`,
		`beginBitmapFill()`, `beginGradientFill()`, or `beginShaderFill()`
		method. Calling the `clear()` method clears the fill.
		The application renders the fill whenever three or more points are
		drawn, or when the `endFill()` method is called.

		Shader fills are not supported under GPU rendering; filled areas will
		be colored cyan.

		@param shader The shader to use for the fill. This Shader instance is
					  not required to specify an image input. However, if an
					  image input is specified in the shader, the input must
					  be provided manually. To specify the input, set the
					  `input` property of the corresponding ShaderInput
					  property of the `Shader.data` property.
					  When you pass a Shader instance as an argument the
					  shader is copied internally. The drawing fill operation
					  uses that internal copy, not a reference to the original
					  shader. Any changes made to the shader, such as changing
					  a parameter value, input, or bytecode, are not applied
					  to the copied shader that's used for the fill.
		@param matrix A matrix object (of the openfl.geom.Matrix class), which
					  you can use to define transformations on the shader. For
					  example, you can use the following matrix to rotate a
					  shader by 45 degrees (pi/4 radians):

					  ```haxe
					  matrix = new openfl.geom.Matrix();
					  matrix.rotate(Math.PI / 4);
					  ```

					  The coordinates received in the shader are based on the
					  matrix that is specified for the `matrix` parameter. For
					  a default (`null`) matrix, the coordinates in the shader
					  are local pixel coordinates which can be used to sample
					  an input. A matrix that has no inverse is left out.
					  The matrix is also left out for `drawTriangles()` with
					  `uvtData`.
		@throws ArgumentError When the shader output type is not compatible
							  with this operation (the shader must specify a
							  `pixel3` or `pixel4` output).
		@throws ArgumentError When the shader specifies an image input that
							  isn't provided.
		@throws ArgumentError When a ByteArray or Vector<Float> instance is
							  used as an input and the `width` and `height`
							  properties aren't specified for the ShaderInput,
							  or the specified values don't match the amount
							  of data in the input object. See the
							  `ShaderInput.input` property for more
							  information.
	**/
	public function beginShaderFill(shader:Shader, matrix:Matrix = null):Void
	{
		if (shader != null)
		{
			#if lime
			if (__shaderBufferPool == null)
			{
				__shaderBufferPool = new ObjectPool<ShaderBuffer>(function() return new ShaderBuffer());
				__usedShaderBuffers = new List<ShaderBuffer>();
			}

			var shaderBuffer = __shaderBufferPool.get();
			__usedShaderBuffers.add(shaderBuffer);
			shaderBuffer.update(shader);

			var fillMatrix = __copyMatrix(matrix);

			// Without an inverse there is no way back to the shader's coordinates
			if (fillMatrix != null && fillMatrix.a * fillMatrix.d - fillMatrix.b * fillMatrix.c == 0) fillMatrix = null;

			__commands.beginShaderFill(shaderBuffer, fillMatrix);

			__visible = true;
			#end
		}
	}

	/**
		Clears the graphics that were drawn to this Graphics object, and resets
		fill and line style settings.

	**/
	public function clear():Void
	{
		#if lime
		if (__usedShaderBuffers != null)
		{
			for (shaderBuffer in __usedShaderBuffers)
			{
				__shaderBufferPool.release(shaderBuffer);
			}

			__usedShaderBuffers.clear();
		}
		#end

		__commands.clear();
		__strokePadding = 0;
		__strokeReach = 0;
		__strokeScaleModes = 0;
		__logicalStrokePadding = 0;
		__logicalBounds = null;
		__logicalRect = null;

		if (__bounds != null)
		{
			__dirty = true;
			__transformDirty = true;
			__bounds = null;
		}

		__visible = false;
		__joinedFills = 0;
		__positionX = 0;
		__positionY = 0;

		#if (js && html5)
		moveTo(0, 0);
		#end
	}

	/**
		Copies all of drawing commands from the source Graphics object into
		the calling Graphics object.

		@param sourceGraphics The Graphics object from which to copy the
							  drawing commands.
	**/
	public function copyFrom(sourceGraphics:Graphics):Void
	{
		if (sourceGraphics == null)
		{
			clear();
			return;
		}

		__bounds = sourceGraphics.__bounds != null ? sourceGraphics.__bounds.clone() : null;
		__logicalBounds = sourceGraphics.__logicalBounds != null ? sourceGraphics.__logicalBounds.clone() : null;
		__logicalRect = sourceGraphics.__logicalRect != null ? sourceGraphics.__logicalRect.clone() : null;
		__commands = sourceGraphics.__commands.copy();
		__dirty = true;
		__strokePadding = sourceGraphics.__strokePadding;
		__strokeReach = sourceGraphics.__strokeReach;
		__strokeScaleModes = sourceGraphics.__strokeScaleModes;
		__logicalStrokePadding = sourceGraphics.__logicalStrokePadding;
		__positionX = sourceGraphics.__positionX;
		__positionY = sourceGraphics.__positionY;
		__transformDirty = true;
		__visible = sourceGraphics.__visible;
		__joinedFills = sourceGraphics.__joinedFills;
	}

	/**
		Draws a cubic Bezier curve from the current drawing position to the specified
		anchor point. Cubic Bezier curves consist of two anchor points and two control
		points. The curve interpolates the two anchor points and curves toward the two
		control points.

		![cubic bezier](/images/cubic_bezier.png)

		The four points you use to draw a cubic Bezier curve with the `cubicCurveTo()`
		method are as follows:

		* The current drawing position is the first anchor point.
		* The `anchorX` and `anchorY` parameters specify the second anchor point.
		* The `controlX1` and `controlY1` parameters specify the first control point.
		* The `controlX2` and `controlY2` parameters specify the second control point.

		If you call the `cubicCurveTo()` method before calling the `moveTo()` method, your
		curve starts at position (0, 0).

		If the `cubicCurveTo()` method succeeds, the OpenFL runtime sets the current
		drawing position to (`anchorX`, `anchorY`). If the `cubicCurveTo()` method fails,
		the current drawing position remains unchanged.

		If your movie clip contains content created with the Flash drawing tools, the
		results of calls to the `cubicCurveTo()` method are drawn underneath that content.

		@param	controlX1	Specifies the horizontal position of the first control point
		relative to the registration point of the parent display object.
		@param	controlY1	Specifies the vertical position of the first control point
		relative to the registration point of the parent display object.
		@param	controlX2	Specifies the horizontal position of the second control point
		relative to the registration point of the parent display object.
		@param	controlY2	Specifies the vertical position of the second control point
		relative to the registration point of the parent display object.
		@param	anchorX	Specifies the horizontal position of the anchor point relative to
		the registration point of the parent display object.
		@param	anchorY	Specifies the vertical position of the anchor point relative to
		the registration point of the parent display object.

		@see [Drawing lines and curves](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-lines-and-curves.html)
	**/
	public function cubicCurveTo(controlX1:Float, controlY1:Float, controlX2:Float, controlY2:Float, anchorX:Float, anchorY:Float):Void
	{
		if (Math.isNaN(controlX1)) controlX1 = 0;
		if (Math.isNaN(controlY1)) controlY1 = 0;
		if (Math.isNaN(controlX2)) controlX2 = 0;
		if (Math.isNaN(controlY2)) controlY2 = 0;
		if (Math.isNaN(anchorX)) anchorX = 0;
		if (Math.isNaN(anchorY)) anchorY = 0;

		var xs = __findExtrema(__positionX, controlX1, controlX2, anchorX);
		var ys = __findExtrema(__positionY, controlY1, controlY2, anchorY);

		__inflateBounds(xs.min - __strokePadding, ys.min - __strokePadding);
		__inflateBounds(xs.max + __strokePadding, ys.max + __strokePadding);
		__inflateLogicalBounds(xs.min, ys.min, xs.max, ys.max);

		__positionX = anchorX;
		__positionY = anchorY;

		__commands.cubicCurveTo(controlX1, controlY1, controlX2, controlY2, anchorX, anchorY);

		__dirty = true;
	}

	/**
		Draws a quadratic curve using the current line style from the current drawing
		position to(anchorX, anchorY) and using the control point that
		(`controlX`, `controlY`) specifies. The current
		drawing position is then set to(`anchorX`,
		`anchorY`). If the movie clip in which you are drawing contains
		content created with the Flash drawing tools, calls to the
		`curveTo()` method are drawn underneath this content. If you
		call the `curveTo()` method before any calls to the
		`moveTo()` method, the default of the current drawing position
		is(0, 0). If any of the parameters are missing, this method fails and the
		current drawing position is not changed.

		The curve drawn is a quadratic Bezier curve. Quadratic Bezier curves
		consist of two anchor points and one control point. The curve interpolates
		the two anchor points and curves toward the control point.

		![quadratic bezier](quad_bezier.png)

		@param controlX A number that specifies the horizontal position of the
						control point relative to the registration point of the
						parent display object.
		@param controlY A number that specifies the vertical position of the
						control point relative to the registration point of the
						parent display object.
		@param anchorX  A number that specifies the horizontal position of the
						next anchor point relative to the registration point of
						the parent display object.
		@param anchorY  A number that specifies the vertical position of the next
						anchor point relative to the registration point of the
						parent display object.

		@see [Drawing lines and curves](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-lines-and-curves.html)
	**/
	public function curveTo(controlX:Float, controlY:Float, anchorX:Float, anchorY:Float):Void
	{
		if (Math.isNaN(controlX)) controlX = 0;
		if (Math.isNaN(controlY)) controlY = 0;
		if (Math.isNaN(anchorX)) anchorX = 0;
		if (Math.isNaN(anchorY)) anchorY = 0;

		__inflateBounds(__positionX - __strokePadding, __positionY - __strokePadding);
		__inflateBounds(__positionX + __strokePadding, __positionY + __strokePadding);
		__inflateLogicalBounds(__positionX, __positionY, __positionX, __positionY);

		var ix:Float;
		var iy:Float;

		if ((controlX < anchorX && controlX > __positionX) || (controlX > anchorX && controlX < __positionX))
		{
			ix = anchorX;
		}
		else
		{
			var tx = ((__positionX - controlX) / (__positionX - 2 * controlX + anchorX));
			ix = __calculateBezierQuadPoint(tx, __positionX, controlX, anchorX);
		}

		if ((controlY < anchorY && controlY > __positionY) || (controlY > anchorY && controlY < __positionY))
		{
			iy = anchorY;
		}
		else
		{
			var ty = ((__positionY - controlY) / (__positionY - (2 * controlY) + anchorY));
			iy = __calculateBezierQuadPoint(ty, __positionY, controlY, anchorY);
		}

		__inflateBounds(ix - __strokePadding, iy - __strokePadding);
		__inflateBounds(ix + __strokePadding, iy + __strokePadding);
		__inflateLogicalBounds(ix, iy, ix, iy);

		__positionX = anchorX;
		__positionY = anchorY;

		__inflateBounds(__positionX - __strokePadding, __positionY - __strokePadding);
		__inflateBounds(__positionX + __strokePadding, __positionY + __strokePadding);
		__inflateLogicalBounds(__positionX, __positionY, __positionX, __positionY);

		__commands.curveTo(controlX, controlY, anchorX, anchorY);

		__dirty = true;
	}

	/**

		@see [Drawing shapes using built-in methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-shapes-using-built-in-methods.html)
	**/
	public function drawCircle(x:Float, y:Float, radius:Float):Void
	{
		if (radius < 0) radius = -radius;
		// It is the edge that counts as 0
		if (Math.isNaN(x)) x = radius;
		if (Math.isNaN(y)) y = radius;

		if (radius == 0)
		{
			__addPoint(x, y);
			return;
		}

		__inflateBounds(x - radius - __strokePadding, y - radius - __strokePadding);
		__inflateBounds(x + radius + __strokePadding, y + radius + __strokePadding);
		__inflateLogicalBounds(x - radius, y - radius, x + radius, y + radius);

		__commands.drawCircle(x, y, radius);

		__dirty = true;
	}

	/**
		Draws an ellipse. Set the line style, fill, or both before you call the
		`drawEllipse()` method, by calling the
		`lineStyle()`, `lineGradientStyle()`,
		`beginFill()`, `beginGradientFill()`, or
		`beginBitmapFill()` method.

		@param x      The _x_ location of the top-left of the bounding-box of
					  the ellipse relative to the registration point of the parent
					  display object (in pixels).
		@param y      The _y_ location of the top left of the bounding-box of
					  the ellipse relative to the registration point of the parent
					  display object (in pixels).
		@param width  The width of the ellipse (in pixels).
		@param height The height of the ellipse (in pixels).

		@see [Drawing shapes using built-in methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-shapes-using-built-in-methods.html)
	**/
	public function drawEllipse(x:Float, y:Float, width:Float, height:Float):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		if (width < 0)
		{
			x += width;
			width = -width;
		}

		if (height < 0)
		{
			y += height;
			height = -height;
		}

		if (width == 0 && height == 0)
		{
			__addPoint(x, y);
			return;
		}

		__inflateBounds(x - __strokePadding, y - __strokePadding);
		__inflateBounds(x + width + __strokePadding, y + height + __strokePadding);
		__inflateLogicalBounds(x, y, x + width, y + height);

		__commands.drawEllipse(x, y, width, height);

		__dirty = true;
	}

	/**
		Submits a series of IGraphicsData instances for drawing. This method
		accepts a Vector containing objects including paths, fills, and strokes
		that implement the IGraphicsData interface. A Vector of IGraphicsData
		instances can refer to a part of a shape, or a complex fully defined set
		of data for rendering a complete shape.

		 Graphics paths can contain other graphics paths. If the
		`graphicsData` Vector includes a path, that path and all its
		sub-paths are rendered during this operation.

	**/
	public function drawGraphicsData(graphicsData:Vector<IGraphicsData>):Void
	{
		var fill:GraphicsSolidFill;
		var bitmapFill:GraphicsBitmapFill;
		var gradientFill:GraphicsGradientFill;
		var shaderFill:GraphicsShaderFill;
		var stroke:GraphicsStroke;
		var path:GraphicsPath;
		var trianglePath:GraphicsTrianglePath;
		var quadPath:GraphicsQuadPath;

		for (graphics in graphicsData)
		{
			switch (graphics.__graphicsDataType)
			{
				case SOLID:
					fill = cast graphics;
					beginFill(fill.color, fill.alpha);

				case BITMAP:
					bitmapFill = cast graphics;
					beginBitmapFill(bitmapFill.bitmapData, bitmapFill.matrix, bitmapFill.repeat, bitmapFill.smooth);

				case GRADIENT:
					gradientFill = cast graphics;
					beginGradientFill(gradientFill.type, gradientFill.colors, gradientFill.alphas, gradientFill.ratios, gradientFill.matrix,
						gradientFill.spreadMethod, gradientFill.interpolationMethod, gradientFill.focalPointRatio);

				case SHADER:
					shaderFill = cast graphics;
					beginShaderFill(shaderFill.shader, shaderFill.matrix);

				case STROKE:
					stroke = cast graphics;

					if (stroke.fill != null)
					{
						var thickness:Null<Float> = stroke.thickness;

						if (Math.isNaN(thickness))
						{
							thickness = null;
						}

						switch (stroke.fill.__graphicsFillType)
						{
							case SOLID_FILL:
								fill = cast stroke.fill;
								lineStyle(thickness, fill.color, fill.alpha, stroke.pixelHinting, stroke.scaleMode, stroke.caps, stroke.joints,
									stroke.miterLimit);

							case BITMAP_FILL:
								bitmapFill = cast stroke.fill;
								lineStyle(thickness, 0, 1, stroke.pixelHinting, stroke.scaleMode, stroke.caps, stroke.joints, stroke.miterLimit);
								lineBitmapStyle(bitmapFill.bitmapData, bitmapFill.matrix, bitmapFill.repeat, bitmapFill.smooth);

							case GRADIENT_FILL:
								gradientFill = cast stroke.fill;
								lineStyle(thickness, 0, 1, stroke.pixelHinting, stroke.scaleMode, stroke.caps, stroke.joints, stroke.miterLimit);
								lineGradientStyle(gradientFill.type, gradientFill.colors, gradientFill.alphas, gradientFill.ratios, gradientFill.matrix,
									gradientFill.spreadMethod, gradientFill.interpolationMethod, gradientFill.focalPointRatio);

							case SHADER_FILL:
								shaderFill = cast stroke.fill;
								lineStyle(thickness, 0, 1, stroke.pixelHinting, stroke.scaleMode, stroke.caps, stroke.joints, stroke.miterLimit);
								lineShaderStyle(shaderFill.shader, shaderFill.matrix);

							default:
						}
					}
					else
					{
						lineStyle();
					}

				case PATH:
					path = cast graphics;
					drawPath(path.commands, path.data, path.winding);

				case TRIANGLE_PATH:
					trianglePath = cast graphics;
					drawTriangles(trianglePath.vertices, trianglePath.indices, trianglePath.uvtData, trianglePath.culling);

				case END:
					endFill();

				case QUAD_PATH:
					quadPath = cast graphics;
					drawQuads(quadPath.rects, quadPath.indices, quadPath.transforms);
			}
		}
	}

	/**
		Submits a series of commands for drawing. The `drawPath()`
		method uses vector arrays to consolidate individual `moveTo()`,
		`lineTo()`, and `curveTo()` drawing commands into a
		single call. The `drawPath()` method parameters combine drawing
		commands with x- and y-coordinate value pairs and a drawing direction. The
		drawing commands are values from the GraphicsPathCommand class. The x- and
		y-coordinate value pairs are Numbers in an array where each pair defines a
		coordinate location. The drawing direction is a value from the
		GraphicsPathWinding class.

		Generally, drawings render faster with `drawPath()` than
		with a series of individual `lineTo()` and
		`curveTo()` methods.

		The `drawPath()` method uses a uses a floating computation
		so rotation and scaling of shapes is more accurate and gives better
		results. However, curves submitted using the `drawPath()`
		method can have small sub-pixel alignment errors when used in conjunction
		with the `lineTo()` and `curveTo()` methods.

		The `drawPath()` method also uses slightly different rules
		for filling and drawing lines. They are:

		* When a fill is applied to rendering a path:
			* A sub-path of less than 3 points is not rendered.(But note that the
			stroke rendering will still occur, consistent with the rules for strokes
			below.)
			* A sub-path that isn't closed (the end point is not equal to the
			begin point) is implicitly closed.
		* When a stroke is applied to rendering a path:
			* The sub-paths can be composed of any number of points.
			* The sub-path is never implicitly closed.

		@param	commands	A Vector of integers representing drawing commands. The set
		of accepted values is defined by the constants in the GraphicsPathCommand class.
		@param	data	A Vector of Number instances where each pair of numbers is treated
		as a coordinate location (an x, y pair). The x- and y-coordinate value pairs are
		not Point objects; the data vector is a series of numbers where each group of two
		numbers represents a coordinate location.
		@param	winding	Specifies the winding rule using a value defined in the
		GraphicsPathWinding class.

		@see [Drawing paths](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/advanced-use-of-the-drawing-api/drawing-paths.html)
	**/
	public function drawPath(commands:Vector<Int>, data:Vector<Float>, winding:GraphicsPathWinding = GraphicsPathWinding.EVEN_ODD):Void
	{
		if (commands == null || data == null) return;

		var dataIndex = 0;

		if (winding == GraphicsPathWinding.NON_ZERO) __commands.windingNonZero();

		for (command in commands)
		{
			switch (command)
			{
				case GraphicsPathCommand.MOVE_TO:
					moveTo(data[dataIndex], data[dataIndex + 1]);
					dataIndex += 2;

				case GraphicsPathCommand.LINE_TO:
					lineTo(data[dataIndex], data[dataIndex + 1]);
					dataIndex += 2;

				case GraphicsPathCommand.WIDE_MOVE_TO:
					moveTo(data[dataIndex + 2], data[dataIndex + 3]);
					dataIndex += 4;

				case GraphicsPathCommand.WIDE_LINE_TO:
					lineTo(data[dataIndex + 2], data[dataIndex + 3]);
					dataIndex += 4;

				case GraphicsPathCommand.CURVE_TO:
					curveTo(data[dataIndex], data[dataIndex + 1], data[dataIndex + 2], data[dataIndex + 3]);
					dataIndex += 4;

				case GraphicsPathCommand.CUBIC_CURVE_TO:
					cubicCurveTo(data[dataIndex], data[dataIndex + 1], data[dataIndex + 2], data[dataIndex + 3], data[dataIndex + 4], data[dataIndex + 5]);
					dataIndex += 6;

				default:
			}
		}

		// TODO: Reset to EVEN_ODD after current path is filled?
		// if (winding == GraphicsPathWinding.NON_ZERO) __commands.windingEvenOdd ();
	}

	/**
		Renders a set of quadrilaterals. This is similar to calling `drawRect`
		repeatedly, but each rectangle can use a transform value to rotate, scale
		or skew the result.

		Any type of fill can be used, but if the fill has a transform matrix
		that transform matrix is ignored.

		The optional `indices` parameter allows the use of either repeated
		rectangle geometry, or allows the use of a subset of a broader rectangle
		data Vector, such as Tileset `rectData`.

		@param rects A Vector containing rectangle coordinates in
					 [ x0, y0, width0, height0, x1, y1 ... ] format.
		@param indices A Vector containing optional index values to reference
					   the data contained in `rects`. Each index is a rectangle
					   index in the Vector, not an array index. If this parameter
					   is ommitted, each index from `rects` will be used in order.
		@param transforms A Vector containing optional transform data to adjust
						  _x_, _y_, _a_, _b_, _c_ or _d_ value for the resulting
						  quadrilateral. A `transforms` Vector that is double the
						  size of the draw count (the length of `indices`, or if
						  omitted, the rectangle count in `rects`) will be treated
						  as [ x, y, ... ] pairs. A `transforms` Vector that is
						  four times the size of the draw count will be used as
						  matrix [ a, b, c, d, ... ] values. A `transforms` object
						  which is six times the draw count in size will use full
						  matrix [ a, b, c, d, tx, ty, ... ] values per draw.
	**/
	public function drawQuads(rects:Vector<Float>, indices:Vector<Int> = null, transforms:Vector<Float> = null):Void
	{
		if (rects == null) return;

		var hasIndices = (indices != null);
		var transformABCD = false, transformXY = false;

		var length = hasIndices ? indices.length : Math.floor(rects.length / 4);
		if (length == 0) return;

		if (transforms != null)
		{
			if (transforms.length >= length * 6)
			{
				transformABCD = true;
				transformXY = true;
			}
			else if (transforms.length >= length * 4)
			{
				transformABCD = true;
			}
			else if (transforms.length >= length * 2)
			{
				transformXY = true;
			}
		}

		var tileRect = Rectangle.__pool.get();
		var tileTransform = Matrix.__pool.get();

		var minX = Math.POSITIVE_INFINITY;
		var minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY;
		var maxY = Math.NEGATIVE_INFINITY;

		var ri:Int;
		var ti:Int;

		for (i in 0...length)
		{
			ri = (hasIndices ? (indices[i] * 4) : i * 4);
			if (ri < 0) continue;
			tileRect.setTo(0, 0, rects[ri + 2], rects[ri + 3]);

			if (tileRect.width <= 0 || tileRect.height <= 0)
			{
				continue;
			}

			if (transformABCD && transformXY)
			{
				ti = i * 6;
				tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], transforms[ti + 4], transforms[ti + 5]);
			}
			else if (transformABCD)
			{
				ti = i * 4;
				tileTransform.setTo(transforms[ti], transforms[ti + 1], transforms[ti + 2], transforms[ti + 3], tileRect.x, tileRect.y);
			}
			else if (transformXY)
			{
				ti = i * 2;
				tileTransform.tx = transforms[ti];
				tileTransform.ty = transforms[ti + 1];
			}
			else
			{
				tileTransform.tx = rects[ri];
				tileTransform.ty = rects[ri + 1];
			}

			tileRect.__transform(tileRect, tileTransform);

			if (minX > tileRect.x) minX = tileRect.x;
			if (minY > tileRect.y) minY = tileRect.y;
			if (maxX < tileRect.right) maxX = tileRect.right;
			if (maxY < tileRect.bottom) maxY = tileRect.bottom;
		}

		__inflateBounds(minX, minY);
		__inflateBounds(maxX, maxY);
		__inflateLogicalBounds(minX, minY, maxX, maxY, false);

		__commands.drawQuads(rects, indices, transforms);

		__dirty = true;
		__visible = true;

		Rectangle.__pool.release(tileRect);
		Matrix.__pool.release(tileTransform);
	}

	/**
		Draws a rectangle. Set the line style, fill, or both before you call the
		`drawRect()` method, by calling the `lineStyle()`,
		`lineGradientStyle()`, `beginFill()`,
		`beginGradientFill()`, or `beginBitmapFill()`
		method.

		@param x      A number indicating the horizontal position relative to the
					  registration point of the parent display object (in pixels).
		@param y      A number indicating the vertical position relative to the
					  registration point of the parent display object (in pixels).
		@param width  The width of the rectangle (in pixels).
		@param height The height of the rectangle (in pixels).
		@throws ArgumentError If the `width` or `height`
							  parameters are not a number
							  (`Number.NaN`).

		@see [Drawing shapes using built-in methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-shapes-using-built-in-methods.html)
	**/
	public function drawRect(x:Float, y:Float, width:Float, height:Float):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		if (width == 0 && height == 0)
		{
			__addPoint(x, y);
			return;
		}

		var xSign = width < 0 ? -1 : 1;
		var ySign = height < 0 ? -1 : 1;

		__inflateBounds(x - __strokePadding * xSign, y - __strokePadding * ySign);
		__inflateBounds(x + width + __strokePadding * xSign, y + height + __strokePadding * ySign);
		__inflateLogicalBounds(x, y, x + width, y + height);

		__commands.drawRect(x, y, width, height);

		__dirty = true;
	}

	/**
		Draws a rounded rectangle. Set the line style, fill, or both before you
		call the `drawRoundRect()` method, by calling the
		`lineStyle()`, `lineGradientStyle()`,
		`beginFill()`, `beginGradientFill()`, or
		`beginBitmapFill()` method.

		@param x             A number indicating the horizontal position relative
							 to the registration point of the parent display
							 object (in pixels).
		@param y             A number indicating the vertical position relative to
							 the registration point of the parent display object
							 (in pixels).
		@param width         The width of the round rectangle (in pixels).
		@param height        The height of the round rectangle (in pixels).
		@param ellipseWidth  The width of the ellipse used to draw the rounded
							 corners (in pixels).
		@param ellipseHeight The height of the ellipse used to draw the rounded
							 corners (in pixels). Optional; if no value is
							 specified, the default value matches that provided
							 for the `ellipseWidth` parameter.
		@throws ArgumentError If the `width`, `height`,
							  `ellipseWidth` or
							  `ellipseHeight` parameters are not a
							  number (`Number.NaN`).

		@see [Drawing shapes using built-in methods](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-shapes-using-built-in-methods.html)
	**/
	public function drawRoundRect(x:Float, y:Float, width:Float, height:Float, ellipseWidth:Float, ellipseHeight:Null<Float> = null):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		if (width == 0 && height == 0)
		{
			__addPoint(x, y);
			return;
		}

		var xSign = width < 0 ? -1 : 1;
		var ySign = height < 0 ? -1 : 1;

		__inflateBounds(x - __strokePadding * xSign, y - __strokePadding * ySign);
		__inflateBounds(x + width + __strokePadding * xSign, y + height + __strokePadding * ySign);
		__inflateLogicalBounds(x, y, x + width, y + height);

		__commands.drawRoundRect(x, y, width, height, ellipseWidth, ellipseHeight);

		__dirty = true;
	}

	/**
		Undocumented method
	**/
	public function drawRoundRectComplex(x:Float, y:Float, width:Float, height:Float, topLeftRadius:Float, topRightRadius:Float, bottomLeftRadius:Float,
			bottomRightRadius:Float):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		if (width == 0 && height == 0)
		{
			__addPoint(x, y);
			return;
		}

		var xw = x + width;
		var yh = y + height;
		// where the two corners of a side are longer than the side, each gets half of it
		if (topLeftRadius + topRightRadius > width) topLeftRadius = topRightRadius = width / 2;
		if (bottomLeftRadius + bottomRightRadius > width) bottomLeftRadius = bottomRightRadius = width / 2;
		if (topLeftRadius + bottomLeftRadius > height) topLeftRadius = bottomLeftRadius = height / 2;
		if (topRightRadius + bottomRightRadius > height) topRightRadius = bottomRightRadius = height / 2;

		var anchor = (1 - Math.sin(45 * (Math.PI / 180)));
		var control = (1 - Math.tan(22.5 * (Math.PI / 180)));

		var a = bottomRightRadius * anchor;
		var s = bottomRightRadius * control;
		moveTo(xw, yh - bottomRightRadius);
		curveTo(xw, yh - s, xw - a, yh - a);
		curveTo(xw - s, yh, xw - bottomRightRadius, yh);

		a = bottomLeftRadius * anchor;
		s = bottomLeftRadius * control;
		lineTo(x + bottomLeftRadius, yh);
		curveTo(x + s, yh, x + a, yh - a);
		curveTo(x, yh - s, x, yh - bottomLeftRadius);

		a = topLeftRadius * anchor;
		s = topLeftRadius * control;
		lineTo(x, y + topLeftRadius);
		curveTo(x, y + s, x + a, y + a);
		curveTo(x + s, y, x + topLeftRadius, y);

		a = topRightRadius * anchor;
		s = topRightRadius * control;
		lineTo(xw - topRightRadius, y);
		curveTo(xw - s, y, xw - a, y + a);
		curveTo(xw, y + s, xw, y + topRightRadius);
		lineTo(xw, yh - bottomRightRadius);

		__dirty = true;
	}

	/**
		Renders a set of triangles, typically to distort bitmaps and give them a
		three-dimensional appearance. The `drawTriangles()` method maps
		either the current fill, or a bitmap fill, to the triangle faces using a
		set of (u,v) coordinates.

		 Any type of fill can be used, but if the fill has a transform matrix
		that transform matrix is ignored.

		 A `uvtData` parameter improves texture mapping when a
		bitmap fill is used.

		@param culling Specifies whether to render triangles that face in a
					   specified direction. This parameter prevents the rendering
					   of triangles that cannot be seen in the current view. This
					   parameter can be set to any value defined by the
					   TriangleCulling class.

		@see [About using drawTriangles()](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/advanced-use-of-the-drawing-api/about-using-drawtriangles.html)
	**/
	public function drawTriangles(vertices:Vector<Float>, indices:Vector<Int> = null, uvtData:Vector<Float> = null,
			culling:TriangleCulling = TriangleCulling.NONE):Void
	{
		if (vertices == null || vertices.length == 0) return;

		var vertLength = Std.int(vertices.length / 2);

		if (indices == null)
		{
			// TODO: Allow null indices

			if (vertLength % 3 != 0)
			{
				throw new ArgumentError("Not enough vertices to close a triangle.");
			}

			indices = new Vector<Int>();

			for (i in 0...vertLength)
			{
				indices.push(i);
			}
		}

		if (culling == null)
		{
			culling = NONE;
		}

		var x:Float;
		var y:Float;
		var minX = Math.POSITIVE_INFINITY;
		var minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY;
		var maxY = Math.NEGATIVE_INFINITY;

		for (i in 0...vertLength)
		{
			x = vertices[i * 2];
			y = vertices[i * 2 + 1];

			if (minX > x) minX = x;
			if (minY > y) minY = y;
			if (maxX < x) maxX = x;
			if (maxY < y) maxY = y;
		}

		__inflateBounds(minX - __strokePadding, minY - __strokePadding);
		__inflateBounds(maxX + __strokePadding, maxY + __strokePadding);
		__inflateLogicalBounds(minX, minY, maxX, maxY);

		__commands.drawTriangles(vertices != null ? vertices.copy() : null, indices != null ? indices.copy() : null, uvtData != null ? uvtData.copy() : null,
			culling);

		__dirty = true;
		__visible = true;
	}

	/**
		Applies a fill to the lines and curves that were added since the last call
		to the `beginFill()`, `beginGradientFill()`, or
		`beginBitmapFill()` method. Flash uses the fill that was
		specified in the previous call to the `beginFill()`,
		`beginGradientFill()`, or `beginBitmapFill()`
		method. If the current drawing position does not equal the previous
		position specified in a `moveTo()` method and a fill is
		defined, the path is closed with a line and then filled.

	**/
	public function endFill():Void
	{
		__commands.endFill();
	}

	/**
		Specifies a bitmap to use for the line stroke when drawing lines.

		The bitmap line style is used for subsequent calls to Graphics methods
		such as the `lineTo()` method or the `drawCircle()`
		method. The line style remains in effect until you call the
		`lineStyle()` or `lineGradientStyle()` methods, or
		the `lineBitmapStyle()` method again with different parameters.


		You can call the `lineBitmapStyle()` method in the middle of
		drawing a path to specify different styles for different line segments
		within a path.

		Call the `lineStyle()` method before you call the
		`lineBitmapStyle()` method to enable a stroke, or else the
		value of the line style is `undefined`.

		Calls to the `clear()` method set the line style back to
		`undefined`.

		@param bitmap The bitmap to use for the line stroke.
		@param matrix An optional transformation matrix as defined by the
					  openfl.geom.Matrix class. The matrix can be used to scale or
					  otherwise manipulate the bitmap before applying it to the
					  line style.
		@param repeat Whether to repeat the bitmap in a tiled fashion.
		@param smooth Whether smoothing should be applied to the bitmap.
	**/
	public function lineBitmapStyle(bitmap:BitmapData, matrix:Matrix = null, repeat:Bool = true, smooth:Bool = false):Void
	{
		__commands.lineBitmapStyle(bitmap, __copyMatrix(matrix), repeat, smooth);
	}

	/**
		Specifies a gradient to use for the stroke when drawing lines.

		The gradient line style is used for subsequent calls to Graphics
		methods such as the `lineTo()` methods or the
		`drawCircle()` method. The line style remains in effect until
		you call the `lineStyle()` or `lineBitmapStyle()`
		methods, or the `lineGradientStyle()` method again with
		different parameters.

		You can call the `lineGradientStyle()` method in the middle
		of drawing a path to specify different styles for different line segments
		within a path.

		Call the `lineStyle()` method before you call the
		`lineGradientStyle()` method to enable a stroke, or else the
		value of the line style is `undefined`.

		Calls to the `clear()` method set the line style back to
		`undefined`.

		@param	type	A value from the GradientType class that specifies which gradient type to use:
		`GradientType.LINEAR` or `GradientType.RADIAL`.

		@param	colors	An array of RGB hex color values to be used in the gradient (for example, red is 0xFF0000,
		blue is 0x0000FF, and so on).

		@param	alphas	An array of alpha values for the corresponding colors in the `colors` array; valid values
		are 0 to 1. If the value is less than 0, the default is 0. If the value is greater than 1, the default is 1.

		@param	ratios	An array of color distribution ratios; valid values are from 0 to 255. This value defines the
		percentage of the width where the color is sampled at 100%. The value 0 represents the left position in the
		gradient box, and 255 represents the right position in the gradient box. This value represents positions in
		the gradient box, not the coordinate space of the final gradient, which can be wider or thinner than the
		gradient box. Specify a value for each value in the `colors` parameter.

		For example, for a linear gradient that includes two colors, blue and green, the following figure illustrates
		the placement of the colors in the gradient based on different values in the `ratios` array:

		| ratios | Gradient |
		| --- | --- |
		| `[0, 127]` | ![linear gradient blue to green with ratios 0 and 127](/images/gradient-ratios-1.jpg) |
		| `[0, 255]` | ![linear gradient blue to green with ratios 0 and 255](/images/gradient-ratios-2.jpg) |
		| `[127, 255]` | ![linear gradient blue to green with ratios 127 and 255](/images/gradient-ratios-3.jpg) |

		The values in the array must increase sequentially; for example, `[0, 63, 127, 190, 255]`.

		@param	matrix	A transformation matrix as defined by the openfl.geom.Matrix class. The openfl.geom.Matrix
		class includes a `createGradientBox()` method, which lets you conveniently set up the matrix for use with the
		`lineGradientStyle()` method.

		@param	spreadMethod	A value from the SpreadMethod class that specifies which spread method to use:

		| | | |
		| --- | --- | --- |
		| ![linear gradient with SpreadMethod.PAD](/images/beginGradientFill_spread_pad.jpg)<br>`SpreadMethod.PAD` | ![linear gradient with SpreadMethod.REFLECT](/images/beginGradientFill_spread_reflect.jpg)<br>`SpreadMethod.REFLECT` | ![linear gradient with SpreadMethod.REPEAT](/images/beginGradientFill_spread_repeat.jpg)<br>`SpreadMethod.REPEAT` |

		@param	interpolationMethod	A value from the InterpolationMethod class that specifies which value to use. For
		example, consider a simple linear gradient between two colors (with the `spreadMethod` parameter set to
		`SpreadMethod.REFLECT`). The different interpolation methods affect the appearance as follows:

		| | |
		| --- | --- |
		| ![linear gradient with InterpolationMethod.LINEAR_RGB](/images/beginGradientFill_interp_linearrgb.jpg)<br>`InterpolationMethod.LINEAR_RGB` | ![linear gradient with InterpolationMethod.RGB](/images/beginGradientFill_interp_rgb.jpg)<br>`InterpolationMethod.RGB` |

		@param	focalPointRatio	A number that controls the location of the focal point of the gradient. The value 0
		means the focal point is in the center. The value 1 means the focal point is at one border of the gradient
		circle. The value -1 means that the focal point is at the other border of the gradient circle. Values less
		than -1 or greater than 1 are rounded to -1 or 1. The following image shows a gradient with a
		`focalPointRatio` of -0.75:

		![radial gradient with focalPointRatio set to 0.75](/images/radial_sketch.jpg)

		@see [Creating gradient lines and fills](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/creating-gradient-lines-and-fills.html)
	**/
	public function lineGradientStyle(type:GradientType, colors:Array<Int>, alphas:Array<Float>, ratios:Array<Int>, matrix:Matrix = null,
			spreadMethod:SpreadMethod = SpreadMethod.PAD, interpolationMethod:InterpolationMethod = InterpolationMethod.RGB, focalPointRatio:Float = 0):Void
	{
		if (alphas == null)
		{
			alphas = [];

			for (i in 0...colors.length)
			{
				alphas.push(1);
			}
		}

		if (ratios == null)
		{
			ratios = [];

			for (i in 0...colors.length)
			{
				ratios.push(Math.ceil((i / (colors.length - 1)) * 255));
			}
		}
		__commands.lineGradientStyle(type, colors, alphas, ratios, __copyMatrix(matrix), spreadMethod, interpolationMethod, focalPointRatio);
	}

	/**
		Specifies a shader to draw lines with.

		The shader is used for the lines of the calls that follow, such as
		`lineTo()` or `drawCircle()`, until you call `lineStyle()`,
		`lineGradientStyle()` or `lineBitmapStyle()`, or
		`lineShaderStyle()` again with other parameters. You can call it in the
		middle of a path, to draw some of its segments in another style.

		Call `lineStyle()` before `lineShaderStyle()`, as the thickness, caps
		and joints of the line are the ones it set. Without it there is no line.
		A call to `clear()` takes the line style away.

		The shader is copied when you call this method. Changes you make to it
		afterward, to a parameter or an input for example, do not change the
		lines. Call this method again to draw with the changed shader.

		**OpenFL target support:** The shader runs where OpenGL or WebGL draws
		the display list. It runs again when the shape has to be drawn anew, so
		a shape that changes its size in every frame costs more with it. The
		software renderers do not run shaders: they draw the line with the
		shader's first input as its bitmap, or in the color of `lineStyle()` if
		it has none.

		@param shader The shader to draw the line with. It needs no input, but
					  each input it does have must be given with the `input`
					  property of the ShaderInput in its `data`.
		@param matrix A matrix that changes where the shader is drawn. The
					  coordinates the shader gets are the inverse of this matrix
					  times the shape's own coordinates. By default (`null`),
					  they are the shape's coordinates.
		@throws ArgumentError When an input of the shader is not given, or the
							  shader has no program.
		@throws ArgumentError When an input is a ByteArray or a Vector and the
							  `width` and `height` of its ShaderInput are not
							  set, or do not match its amount of data.
	**/
	public function lineShaderStyle(shader:Shader, matrix:Matrix = null):Void
	{
		if (shader == null)
		{
			throw new TypeError("Error #2007: Parameter shader must be non-null.", 2007);
		}

		if (!Context3DShaderRunner.hasProgram(shader))
		{
			throw new ArgumentError("Error #2171: The Shader object contains no byte code to execute.", 2171);
		}

		var copy = Context3DShaderRunner.copy(shader);
		Context3DShaderRunner.checkInputs(copy);
		__commands.lineShaderStyle(copy, matrix);
	}

	/**
		Specifies a line style used for subsequent calls to Graphics methods such
		as the `lineTo()` method or the `drawCircle()`
		method. The line style remains in effect until you call the
		`lineGradientStyle()` method, the
		`lineBitmapStyle()` method, or the `lineStyle()`
		method with different parameters.

		You can call the `lineStyle()` method in the middle of
		drawing a path to specify different styles for different line segments
		within the path.

		**Note:** Calls to the `clear()` method set the line
		style back to `undefined`.

		**Note:** Flash Lite 4 supports only the first three parameters
		(`thickness`, `color`, and `alpha`).

		@param thickness    An integer that indicates the thickness of the line in
							points; valid values are 0-255. If a number is not
							specified, or if the parameter is undefined, a line is
							not drawn. If a value of less than 0 is passed, the
							default is 0. The value 0 indicates hairline
							thickness; the maximum thickness is 255. If a value
							greater than 255 is passed, the default is 255.
		@param color        A hexadecimal color value of the line; for example,
							red is 0xFF0000, blue is 0x0000FF, and so on. If a
							value is not indicated, the default is 0x000000
							(black). Optional.
		@param alpha        A number that indicates the alpha value of the color
							of the line; valid values are 0 to 1. If a value is
							not indicated, the default is 1 (solid). If the value
							is less than 0, the default is 0. If the value is
							greater than 1, the default is 1.
		@param pixelHinting (Not supported in Flash Lite 4) A Boolean value that
							specifies whether to hint strokes to full pixels. This
							affects both the position of anchors of a curve and
							the line stroke size itself. With
							`pixelHinting` set to `true`,
							line widths are adjusted to full pixel widths. With
							`pixelHinting` set to `false`,
							disjoints can appear for curves and straight lines.
							For example, the following illustrations show how
							Flash Player or Adobe AIR renders two rounded
							rectangles that are identical, except that the
							`pixelHinting` parameter used in the
							`lineStyle()` method is set differently
							(the images are scaled by 200%, to emphasize the
							difference):

							![pixelHinting false and pixelHinting true](/images/lineStyle_pixelHinting.jpg)

							If a value is not supplied, the line does not use
							pixel hinting.
		@param scaleMode   (Not supported in Flash Lite 4) A value from the
							LineScaleMode class that specifies which scale mode to
							use:

							 *  `LineScaleMode.NORMAL` - Always
							scale the line thickness when the object is scaled
							(the default).
							 *  `LineScaleMode.NONE` - Never scale
							the line thickness.
							 *  `LineScaleMode.VERTICAL` - Do not
							scale the line thickness if the object is scaled
							vertically _only_. For example, consider the
							following circles, drawn with a one-pixel line, and
							each with the `scaleMode` parameter set to
							`LineScaleMode.VERTICAL`. The circle on the
							left is scaled vertically only, and the circle on the
							right is scaled both vertically and horizontally:

							![A circle scaled vertically, and a circle scaled both vertically and horizontally.](/images/LineScaleMode_VERTICAL.jpg)

							 *  `LineScaleMode.HORIZONTAL` - Do not
							scale the line thickness if the object is scaled
							horizontally _only_. For example, consider the
							following circles, drawn with a one-pixel line, and
							each with the `scaleMode` parameter set to
							`LineScaleMode.HORIZONTAL`. The circle on
							the left is scaled horizontally only, and the circle
							on the right is scaled both vertically and
							horizontally:

							![A circle scaled horizontally, and a circle scaled both vertically and horizontally.](/images/LineScaleMode_HORIZONTAL.jpg)

		@param caps        (Not supported in Flash Lite 4) A value from the
							CapsStyle class that specifies the type of caps at the
							end of lines. Valid values are:
							`CapsStyle.NONE`,
							`CapsStyle.ROUND`, and
							`CapsStyle.SQUARE`. If a value is not
							indicated, Flash uses round caps.

							For example, the following illustrations show the
							different `capsStyle` settings. For each
							setting, the illustration shows a blue line with a
							thickness of 30 (for which the `capsStyle`
							applies), and a superimposed black line with a
							thickness of 1 (for which no `capsStyle`
							applies):

							![NONE, ROUND, and SQUARE](/images/linecap.jpg)

		@param joints      (Not supported in Flash Lite 4) A value from the
							JointStyle class that specifies the type of joint
							appearance used at angles. Valid values are:
							`JointStyle.BEVEL`,
							`JointStyle.MITER`, and
							`JointStyle.ROUND`. If a value is not
							indicated, Flash uses round joints.

							For example, the following illustrations show the
							different `joints` settings. For each
							setting, the illustration shows an angled blue line
							with a thickness of 30 (for which the
							`jointStyle` applies), and a superimposed
							angled black line with a thickness of 1 (for which no
							`jointStyle` applies):

							![MITER, ROUND, and BEVEL](/images/linejoin.jpg)

							**Note:** For `joints` set to
							`JointStyle.MITER`, you can use the
							`miterLimit` parameter to limit the length
							of the miter.
		@param miterLimit  (Not supported in Flash Lite 4) A number that
							indicates the limit at which a miter is cut off. Valid
							values range from 1 to 255 (and values outside that
							range are rounded to 1 or 255). This value is only
							used if the `jointStyle` is set to
							`"miter"`. The `miterLimit`
							value represents the length that a miter can extend
							beyond the point at which the lines meet to form a
							joint. The value expresses a factor of the line
							`thickness`. For example, with a
							`miterLimit` factor of 2.5 and a
							`thickness` of 10 pixels, the miter is cut
							off at 25 pixels.

							For example, consider the following angled lines,
							each drawn with a `thickness` of 20, but
							with `miterLimit` set to 1, 2, and 4.
							Superimposed are black reference lines showing the
							meeting points of the joints:

							![lines with miterLimit set to 1, 2, and 4](/images/miterLimit.jpg)

							Notice that a given `miterLimit` value
							has a specific maximum angle for which the miter is
							cut off. The following table lists some examples:

							| miterLimit value: | Angles smaller than this are cut off: |
							| --- | --- |
							| 1.414 | 90 degrees |
							| 2 | 60 degrees |
							| 4 | 30 degrees |
							| 8 | 15 degrees |

	**/
	public function lineStyle(thickness:Null<Float> = null, color:Int = 0, alpha:Float = 1, pixelHinting:Bool = false,
			scaleMode:LineScaleMode = LineScaleMode.NORMAL, caps:CapsStyle = null, joints:JointStyle = null, miterLimit:Float = 3):Void
	{
		// In Flash, NaN stands for no line
		if (thickness != null && Math.isNaN(thickness))
		{
			thickness = null;
		}

		if (caps == null)
		{
			caps = CapsStyle.ROUND;
		}

		if (joints == null)
		{
			joints = JointStyle.ROUND;
		}

		if (thickness != null)
		{
			if (joints == JointStyle.MITER)
			{
				if (thickness > __strokePadding) __strokePadding = Math.ceil(thickness);
			}
			else
			{
				if (thickness / 2 > __strokePadding) __strokePadding = Math.ceil(thickness / 2);
			}

			// The thinnest line is still a pixel wide
			if (__strokePadding < 1) __strokePadding = 1;

			var reach = joints == JointStyle.MITER ? thickness : thickness / 2;
			if (reach > __strokeReach) __strokeReach = reach;
			__strokeScaleModes |= switch (scaleMode)
			{
				case NONE: 2;
				case HORIZONTAL: 4;
				case VERTICAL: 8;
				default: 1;
			}

			// Flash's bounds take half the thickness rounded to a whole pixel, half to even, whatever the joints
			var rounded = Math.fround(thickness);
			if (rounded - thickness == 0.5 && rounded % 2 != 0) rounded--;
			__logicalStrokePadding = rounded > 0 ? Math.min(rounded, 255) / 2 : 0;
		}
		else
		{
			__logicalStrokePadding = 0;
		}

		__commands.lineStyle(thickness, color, alpha, pixelHinting, scaleMode, caps, joints, miterLimit);

		if (thickness != null) __visible = true;
	}

	/**
		Draws a line using the current line style from the current drawing
		position to(`x`, `y`); the current drawing position
		is then set to(`x`, `y`). If the display object in
		which you are drawing contains content that was created with the Flash
		drawing tools, calls to the `lineTo()` method are drawn
		underneath the content. If you call `lineTo()` before any calls
		to the `moveTo()` method, the default position for the current
		drawing is(_0, 0_). If any of the parameters are missing, this
		method fails and the current drawing position is not changed.

		@param x A number that indicates the horizontal position relative to the
				 registration point of the parent display object (in pixels).
		@param y A number that indicates the vertical position relative to the
				 registration point of the parent display object (in pixels).

		@see [Drawing lines and curves](https://books.openfl.org/openfl-developers-guide/using-the-drawing-api/drawing-lines-and-curves.html)
	**/
	public function lineTo(x:Float, y:Float):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		if (!Math.isFinite(x) || !Math.isFinite(y))
		{
			return;
		}

		// TODO: Should we consider the origin instead, instead of inflating in all directions?

		__inflateBounds(__positionX - __strokePadding, __positionY - __strokePadding);
		__inflateBounds(__positionX + __strokePadding, __positionY + __strokePadding);
		__inflateLogicalBounds(__positionX, __positionY, __positionX, __positionY);

		__positionX = x;
		__positionY = y;

		__inflateBounds(__positionX - __strokePadding, __positionY - __strokePadding);
		__inflateBounds(__positionX + __strokePadding * 2, __positionY + __strokePadding);
		__inflateLogicalBounds(__positionX, __positionY, __positionX, __positionY);

		__commands.lineTo(x, y);

		__dirty = true;
	}

	/**
		Moves the current drawing position to(`x`, `y`). If
		any of the parameters are missing, this method fails and the current
		drawing position is not changed.

		@param x A number that indicates the horizontal position relative to the
				 registration point of the parent display object (in pixels).
		@param y A number that indicates the vertical position relative to the
				 registration point of the parent display object (in pixels).
	**/
	public function moveTo(x:Float, y:Float):Void
	{
		if (Math.isNaN(x)) x = 0;
		if (Math.isNaN(y)) y = 0;

		__positionX = x;
		__positionY = y;

		__commands.moveTo(x, y);
	}

	@SuppressWarnings("checkstyle:FieldDocComment")
	@:dox(hide) @:noCompletion public function overrideBlendMode(blendMode:BlendMode):Void
	{
		if (blendMode == null) blendMode = NORMAL;
		__commands.overrideBlendMode(blendMode);
	}

	/**
		Queries a Sprite or Shape object (and optionally, its children) for its vector
		graphics content. The result is a Vector of IGraphicsData objects. Transformations
		are applied to the display object before the query, so the returned paths are all
		in the same coordinate space. Coordinates in the result data set are relative to
		the stage, not the display object being sampled.

		The result includes the following types of objects, with the specified limitations:

		* GraphicsSolidFill
		* GraphicsGradientFill
			* All properties of the gradient fill are returned by `readGraphicsData()`.
			* The matrix returned is close to, but not exactly the same as, the input
			matrix.
		* GraphicsEndFill
		* GraphicsBitmapFill
			* The matrix returned is close to, but not exactly the same as, the input
			matrix.
			* `repeat` is always `true`.
			* `smooth` is always `false`.
		* GraphicsStroke
			* `thickness` is supported.
			* `fill` supports GraphicsSolidFill, GraphicsGradientFill, and GraphicsBitmapFill
			as described previously
			* All other properties have default values.
		* GraphicsPath
			* The only supported commands are `MOVE_TO`, `CURVE_TO`, and `LINE_TO`.

		The following visual elements and transformations can't be represented and are not
		included in the result:

		* Masks
		* Text, with one exception: Static text that is defined with anti-alias type
		"anti-alias for animation" is rendered as vector shapes so it is included in the
		result.
		* Shader fills
		* Blend modes
		* 9-slice scaling
		* Triangles (created with the `drawTriangles()` method)
		* Opaque background
		* `scrollRect` settings
		* 2.5D transformations
		* Non-visible objects (objects whose `visible` property is `false`)

		@param	recurse	whether the runtime should also query display object children of
		the current display object. A recursive query can take more time and memory to
		execute. The results are returned in a single flattened result set, not separated
		by display object.
		@returns	A Vector of IGraphicsData objects representing the vector graphics
		content of the related display object
	**/
	public function readGraphicsData(recurse:Bool = true):Vector<IGraphicsData>
	{
		var graphicsData = new Vector<IGraphicsData>();
		__owner.__readGraphicsData(graphicsData, recurse);
		return graphicsData;
	}

	@:noCompletion
	private #if !js inline #end function __calculateBezierCubicPoint(t:Float, p1:Float, p2:Float, p3:Float, p4:Float):Float
	{
		var iT = 1 - t;
		return p1 * (iT * iT * iT) + 3 * p2 * t * (iT * iT) + 3 * p3 * iT * (t * t) + p4 * (t * t * t);
	}

	@:noCompletion
	private #if !js inline #end function __calculateBezierQuadPoint(t:Float, p1:Float, p2:Float, p3:Float):Float
	{
		var iT = 1 - t;
		return iT * iT * p1 + 2 * iT * t * p2 + t * t * p3;
	}

	// The texture is freed at once: the collector does not know how large it is, and may leave it for long
	@:noCompletion private function __disposeBitmap():Void
	{
		if (__bitmap == null) return;

		if (__bitmap.__texture != null) __bitmap.__texture.dispose();
		if (__bitmap.__vertexBuffer != null) __bitmap.__vertexBuffer.dispose();
		if (__bitmap.__indexBuffer != null) __bitmap.__indexBuffer.dispose();
		__bitmap = null;
	}

	@:noCompletion private function __cleanup():Void
	{
		#if (js && html5)
		if (__bounds != null && __canvas != null)
		{
			__dirty = true;
			__transformDirty = true;
		}
		#else
		if (__bounds != null)
		{
			__dirty = true;
			__transformDirty = true;
		}
		#end

		__disposeBitmap();

		#if (js && html5)
		if (__canvas != null)
		{
			__canvas.width = 0;
			__canvas.height = 0;
			__canvas = null;
		}

		if (__context != null)
		{
			__context.clearRect(0, 0, 0, 0);
			__context = null;
		}
		#else
		__cairo = null;
		#end
	}

	// What Flash reports: __bounds also holds the padding a stroke needs to render whole
	@:noCompletion private function __getLogicalBounds():Rectangle
	{
		if (__withoutLines && __logicalRect != null) return __logicalRect;
		return __logicalBounds != null ? __logicalBounds : __bounds;
	}

	@:noCompletion private function __getBounds(rect:Rectangle, matrix:Matrix):Void
	{
		var logical = __getLogicalBounds();
		if (logical == null) return;

		var bounds = Rectangle.__pool.get();
		logical.__transform(bounds, matrix);
		rect.__expand(bounds.x, bounds.y, bounds.width, bounds.height);
		Rectangle.__pool.release(bounds);
	}

	@:noCompletion private function __getRenderBounds(rect:Rectangle, matrix:Matrix):Void
	{
		if (__bounds == null) return;

		var bounds = Rectangle.__pool.get();
		__bounds.__transform(bounds, matrix);
		rect.__expand(bounds.x, bounds.y, bounds.width, bounds.height);
		Rectangle.__pool.release(bounds);
	}

	@:noCompletion private function __hitTest(x:Float, y:Float, shapeFlag:Bool, matrix:Matrix):Bool
	{
		if (__bounds == null) return false;

		var px = matrix.__transformInverseX(x, y);
		var py = matrix.__transformInverseY(x, y);

		// As in Flash, the left edge is out and the right one in, the top one in and the bottom one out
		if (px > __bounds.x && px <= __bounds.right && py >= __bounds.y && py < __bounds.bottom)
		{
			if (shapeFlag)
			{
				var hit = __hitTestFilledRects(px, py);
				if (hit >= 0) return hit == 1;

				if (__renderTransform == null)
				{
					__renderTransform = new Matrix();
				}

				if (__worldTransform == null)
				{
					__worldTransform = new Matrix();
				}

				#if (js && html5)
				return CanvasGraphics.hitTest(this, px, py);
				#elseif (lime_cffi)
				return CairoGraphics.hitTest(this, px, py);
				#end
			}

			return true;
		}

		return false;
	}

	/**
		Hit tests graphics made of rectangles in solid fills, as a mask or a hit area often is, without
		replaying their commands: 1 for a hit, 0 for a miss, -1 for graphics that are not made so.
		The rectangles are kept until the commands change.
	**/
	@:noCompletion private function __hitTestFilledRects(x:Float, y:Float):Int
	{
		if (__owner.__scale9Grid != null) return -1;

		if (__hitTestRectsLength != __commands.length || __hitTestRectsX != __bounds.x || __hitTestRectsY != __bounds.y)
		{
			__hitTestRects = __getFilledRects();
			__hitTestRectsLength = __commands.length;
		}

		var rects = __hitTestRects;
		if (rects == null) return -1;

		x = __toHitTestGrid(x - __hitTestRectsX);
		y = __toHitTestGrid(y - __hitTestRectsY);

		var inside = false;
		var i = 0;
		var length = rects.length;
		var left:Float, top:Float, right:Float, bottom:Float;

		while (i < length)
		{
			left = rects[i];

			if (left != left)
			{
				// The end of a fill
				if (inside) return 1;
			}
			else
			{
				top = rects[i + 1];
				right = rects[i + 2];
				bottom = rects[i + 3];

				if (x >= left && x <= right && y >= top && y <= bottom)
				{
					// A point on an edge is in the fill, even that of an empty rectangle, and elsewhere a rectangle over another makes a hole
					if (x == left || x == right || y == top || y == bottom) return 1;
					inside = !inside;
				}
			}

			i += 4;
		}

		return inside ? 1 : 0;
	}

	// The rectangles of each fill, four values each, with NaN after a fill, or null if the graphics have anything else
	@:noCompletion private function __getFilledRects():Array<Float>
	{
		var rects:Array<Float> = [];
		var filling = false;
		var simple = true;
		var originX = __bounds.x;
		var originY = __bounds.y;
		var data = new DrawCommandReader(__commands);

		__hitTestRectsX = originX;
		__hitTestRectsY = originY;

		for (type in __commands.types)
		{
			switch (type)
			{
				case BEGIN_FILL, END_FILL:
					data.skip(type);

					if (rects.length > 0 && rects[rects.length - 4] == rects[rects.length - 4])
					{
						rects.push(Math.NaN);
						rects.push(0);
						rects.push(0);
						rects.push(0);
					}

					filling = (type == BEGIN_FILL);

				case DRAW_RECT:
					var c = data.readDrawRect();
					var left = __toHitTestGrid(c.x - originX);
					var top = __toHitTestGrid(c.y - originY);
					var right = __toHitTestGrid(c.x + c.width - originX);
					var bottom = __toHitTestGrid(c.y + c.height - originY);

					if (left != left || top != top || right != right || bottom != bottom)
					{
						simple = false;
					}
					else if (filling)
					{
						rects.push(left < right ? left : right);
						rects.push(top < bottom ? top : bottom);
						rects.push(left < right ? right : left);
						rects.push(top < bottom ? bottom : top);
					}

				case MOVE_TO, WINDING_EVEN_ODD:
					data.skip(type);

				default:
					data.skip(type);
					simple = false;
			}

			if (!simple) break;
		}

		data.destroy();

		return simple ? rects : null;
	}

	// The grid of 1/256 that Cairo places its paths on, a value halfway between two steps going to the even one as it does there
	@:noCompletion private static inline function __toHitTestGrid(value:Float):Float
	{
		value *= 256;
		var rounded = Math.ffloor(value + 0.5);
		return (rounded - value == 0.5 && rounded % 2 != 0) ? rounded - 1 : rounded;
	}

	@:noCompletion private function __findExtrema(p1:Float, p2:Float, p3:Float, p4:Float):{min:Float, max:Float}
	{
		var solutions:Array<Float> = [];
		if (!(((p2 < p4 && p2 > p1) || (p2 > p4 && p2 < p1)) && ((p3 < p4 && p3 > p1) || (p3 > p4 && p3 < p1))))
		{
			// The derivative of a cubic Bézier curve is a quadratic Bézier curve.
			// f(t) = a * t * t + b * t + c = 0
			var a = -p1 + 3 * p2 + p4 - 3 * p3;
			var b = 2 * p1 - 4 * p2 + 2 * p3;
			var c = p2 - p1;
			// d is a discriminant
			var d = b * b - 4 * a * c;
			if (a == 0)
			{
				var t = -c / b;
				if (t > 0 && t < 1)
				{
					solutions.push(__calculateBezierCubicPoint(t, p1, p2, p3, p4));
				}
			}
			else if (d >= 0)
			{
				var t1 = (-b + Math.sqrt(d)) / (2 * a);
				var t2 = (-b - Math.sqrt(d)) / (2 * a);
				if (t1 > 0 && t1 < 1)
				{
					solutions.push(__calculateBezierCubicPoint(t1, p1, p2, p3, p4));
				}
				if (t2 > 0 && t2 < 1)
				{
					solutions.push(__calculateBezierCubicPoint(t2, p1, p2, p3, p4));
				}
			}
		}
		var min = p1;
		var max = p1;
		solutions.push(p4);
		for (val in solutions)
		{
			if (val < min)
			{
				min = val;
			}
			if (val > max)
			{
				max = val;
			}
		}
		return {min: min, max: max};
	}

	@:noCompletion private function __inflateLogicalBounds(minX:Float, minY:Float, maxX:Float, maxY:Float, stroked:Bool = true):Void
	{
		var padding = stroked ? __logicalStrokePadding : 0;
		// a size that is NaN counts for nothing, as in __inflateBounds()
		var left = maxX < minX ? maxX : minX;
		var top = maxY < minY ? maxY : minY;
		var right = maxX > minX ? maxX : minX;
		var bottom = maxY > minY ? maxY : minY;

		if (__logicalBounds == null)
		{
			__logicalBounds = new Rectangle(left - padding, top - padding, 0, 0);
			__logicalRect = new Rectangle(left, top, 0, 0);
		}

		__inflateToPoint(__logicalBounds, left - padding, top - padding);
		__inflateToPoint(__logicalBounds, right + padding, bottom + padding);
		__inflateToPoint(__logicalRect, left, top);
		__inflateToPoint(__logicalRect, right, bottom);
	}

	@:noCompletion private static function __inflateToPoint(rect:Rectangle, x:Float, y:Float):Void
	{
		if (x < rect.x)
		{
			rect.width += rect.x - x;
			rect.x = x;
		}

		if (y < rect.y)
		{
			rect.height += rect.y - y;
			rect.y = y;
		}

		if (x > rect.x + rect.width)
		{
			rect.width = x - rect.x;
		}

		if (y > rect.y + rect.height)
		{
			rect.height = y - rect.y;
		}
	}

	// A shape without a size draws nothing, but the bounds go to where it is
	@:noCompletion private function __addPoint(x:Float, y:Float):Void
	{
		__inflateLogicalBounds(x, y, x, y);
	}

	@:noCompletion private function __inflateBounds(x:Float, y:Float):Void
	{
		if (__bounds == null)
		{
			__bounds = new Rectangle(x, y, 0, 0);
			__transformDirty = true;
			return;
		}

		if (x < __bounds.x)
		{
			__bounds.width += __bounds.x - x;
			__bounds.x = x;
			__transformDirty = true;
		}

		if (y < __bounds.y)
		{
			__bounds.height += __bounds.y - y;
			__bounds.y = y;
			__transformDirty = true;
		}

		if (x > __bounds.x + __bounds.width)
		{
			__bounds.width = x - __bounds.x;
		}

		if (y > __bounds.y + __bounds.height)
		{
			__bounds.height = y - __bounds.y;
		}
	}

	@:noCompletion private function __readGraphicsData(graphicsData:Vector<IGraphicsData>):Void
	{
		var data = new DrawCommandReader(__commands);
		var path:GraphicsPath = null;
		var stroke:GraphicsStroke = null;

		for (type in __commands.types)
		{
			switch (type)
			{
				case CUBIC_CURVE_TO, CURVE_TO, LINE_TO, MOVE_TO, DRAW_CIRCLE, DRAW_ELLIPSE, DRAW_RECT, DRAW_ROUND_RECT:
					if (path == null)
					{
						path = new GraphicsPath();
					}

				default:
					if (path != null)
					{
						graphicsData.push(path);
						path = null;
					}
			}

			switch (type)
			{
				case CUBIC_CURVE_TO:
					var c = data.readCubicCurveTo();
					path.cubicCurveTo(c.controlX1, c.controlY1, c.controlX2, c.controlY2, c.anchorX, c.anchorY);

				case CURVE_TO:
					var c = data.readCurveTo();
					path.curveTo(c.controlX, c.controlY, c.anchorX, c.anchorY);

				case LINE_TO:
					var c = data.readLineTo();
					path.lineTo(c.x, c.y);

				case MOVE_TO:
					var c = data.readMoveTo();
					path.moveTo(c.x, c.y);

				case DRAW_CIRCLE:
					var c = data.readDrawCircle();
					path.__drawCircle(c.x, c.y, c.radius);

				case DRAW_ELLIPSE:
					var c = data.readDrawEllipse();
					path.__drawEllipse(c.x, c.y, c.width, c.height);

				case DRAW_RECT:
					var c = data.readDrawRect();
					path.__drawRect(c.x, c.y, c.width, c.height);

				case DRAW_ROUND_RECT:
					var c = data.readDrawRoundRect();
					path.__drawRoundRect(c.x, c.y, c.width, c.height, c.ellipseWidth, c.ellipseHeight != null ? c.ellipseHeight : c.ellipseWidth);

				case LINE_GRADIENT_STYLE:
					// TODO

					var c = data.readLineGradientStyle();
				// stroke = new GraphicsStroke (c.thickness, c.pixelHinting, c.scaleMode, c.caps, c.joints, c.miterLimit);
				// stroke.fill = new GraphicsGradientFill (c.type, c.colors, c.alphas, c.ratios, c.matrix.clone(), c.spreadMethod, c.interpolationMethod, c.focalPointRatio);
				// graphicsData.push (stroke);

				case LINE_BITMAP_STYLE:
					// TODO

					var c = data.readLineBitmapStyle();
					path = null;
				// stroke = new GraphicsStroke (c.thickness, c.pixelHinting, c.scaleMode, c.caps, c.joints, c.miterLimit);
				// stroke.fill = new GraphicsBitmapFill (c.bitmap, c.matrix.clone(), c.repeat, c.smooth);
				// graphicsData.push (stroke);

				case LINE_SHADER_STYLE:
					var c = data.readLineShaderStyle();

					// it changes the line of the last lineStyle(), and is nothing without one
					if (stroke != null)
					{
						stroke = new GraphicsStroke(stroke.thickness, stroke.pixelHinting, stroke.scaleMode, stroke.caps, stroke.joints, stroke.miterLimit);
						stroke.fill = new GraphicsShaderFill(c.shader, c.matrix != null ? c.matrix.clone() : null);
						graphicsData.push(stroke);
					}

				case LINE_STYLE:
					var c = data.readLineStyle();
					stroke = new GraphicsStroke(c.thickness, c.pixelHinting, c.scaleMode, c.caps, c.joints, c.miterLimit);
					stroke.fill = new GraphicsSolidFill(c.color, c.alpha);
					graphicsData.push(stroke);

				case END_FILL:
					data.readEndFill();
					graphicsData.push(new GraphicsEndFill());

				case BEGIN_BITMAP_FILL:
					var c = data.readBeginBitmapFill();
					graphicsData.push(new GraphicsBitmapFill(c.bitmap, c.matrix != null ? c.matrix.clone() : null, c.repeat, c.smooth));

				case BEGIN_FILL:
					var c = data.readBeginFill();
					graphicsData.push(new GraphicsSolidFill(c.color, c.alpha));

				case BEGIN_GRADIENT_FILL:
					var c = data.readBeginGradientFill();
					graphicsData.push(new GraphicsGradientFill(c.type, c.colors.copy(), c.alphas.copy(), c.ratios.copy(),
						c.matrix != null ? c.matrix.clone() : null, c.spreadMethod, c.interpolationMethod, c.focalPointRatio));

				default:
					data.skip(type);
			}
		}

		if (path != null)
		{
			graphicsData.push(path);
		}
	}

	// Where a program's `draw()` puts what is at `place`. As in Flash the translation of its matrix and the place within what
	// is drawn go to quarters of a pixel each, and text to whole pixels.
	@:noCompletion private static function __getPlaceInDraw(place:Float, translation:Float, isText:Bool):Float
	{
		var quarters = translation * 4;
		quarters = quarters < 0 ? Math.fceil(quarters - 0.001) : Math.ffloor(quarters + 0.001);

		if (!isText) return (quarters + Math.fround((place - translation) * 4)) / 4;

		// from the middle between two pixels to the even one
		var whole = Math.fround(quarters / 4);
		if (whole * 4 - quarters == 2 && whole % 2 != 0) whole--;
		return whole + Math.fround(place - translation);
	}

	@:noCompletion private function __update(displayMatrix:Matrix, pixelRatio:Float, inDraw:Bool = false):Void
	{
		if (__bounds == null || __bounds.width <= 0 || __bounds.height <= 0)
		{
			if (__width >= 1 || __height >= 1) __dirty = true;
			__width = 0;
			__height = 0;
			return;
		}

		var parentTransform = __owner.__renderTransform;
		if (parentTransform == null) return;

		var in3D = __renderIn3D && __owner.__renderTransform3D != null;

		if (in3D != __bitmapIn3D)
		{
			__bitmapIn3D = in3D;
			__dirty = true;
		}

		// A turn or a mirrored scale leaves the size as it is, but switches the scale9Grid on and off
		if (__owner.__worldScale9Grid != null && __isBitmapUpright != __owner.__isUpright())
		{
			__isBitmapUpright = !__isBitmapUpright;
			__dirty = true;
		}

		if (in3D)
		{
			// Drawn in 3D, the content is rasterized in its own space, at the scale the projection shows it,
			// and drawn as a plane
			if (__renderScale3D == null) __renderScale3D = new Matrix();
			__owner.__getRenderScale3D(__bounds, displayMatrix, __renderScale3D);
			parentTransform = __renderScale3D;
			displayMatrix = null;
		}

		var scaleX = pixelRatio, scaleY = pixelRatio;

		#if (openfl_force_hw_graphics || force_hw_graphics)
		var calculateScale = true;
		#else
		var calculateScale = __owner.__worldScale9Grid == null;
		#end
		if (calculateScale)
		{
			if (parentTransform.b == 0)
			{
				scaleX = Math.abs(parentTransform.a);
			}
			else
			{
				scaleX = Math.sqrt(parentTransform.a * parentTransform.a + parentTransform.b * parentTransform.b);
			}

			if (parentTransform.c == 0)
			{
				scaleY = Math.abs(parentTransform.d);
			}
			else
			{
				scaleY = Math.sqrt(parentTransform.c * parentTransform.c + parentTransform.d * parentTransform.d);
			}

			if (displayMatrix != null)
			{
				if (displayMatrix.b == 0)
				{
					scaleX *= displayMatrix.a;
				}
				else
				{
					scaleX *= Math.sqrt(displayMatrix.a * displayMatrix.a + displayMatrix.b * displayMatrix.b);
				}

				if (displayMatrix.c == 0)
				{
					scaleY *= displayMatrix.d;
				}
				else
				{
					scaleY *= Math.sqrt(displayMatrix.c * displayMatrix.c + displayMatrix.d * displayMatrix.d);
				}
			}
		}
		#if (!openfl_legacy_scale9grid && !openfl_force_hw_graphics && !force_hw_graphics)
		else // has scale9Grid
		{
			// same as __bitmapScaleX and __bitmapScaleY, but they may not have
			// been updated by CairoGraphics and CanvasGraphics yet.
			scaleX = Math.abs(__owner.scaleX) * pixelRatio;
			scaleY = Math.abs(__owner.scaleY) * pixelRatio;
		}
		#end

		#if openfl_disable_graphics_upscaling
		if (__owner.__worldScale9Grid == null)
		{
			if (scaleX > 1) scaleX = 1;
			if (scaleY > 1) scaleY = 1;
		}
		#end

		__pixelRatio = __linePixelRatio > 0 ? __linePixelRatio : pixelRatio;
		__updateStrokeAxes(parentTransform, displayMatrix);
		if (__shownBounds != null) __renderBounds = __wholeBounds;
		__updateRenderBounds(Math.abs(scaleX), Math.abs(scaleY));
		__updateShownBounds(parentTransform, displayMatrix, Math.abs(scaleX), Math.abs(scaleY));

		var width = Math.abs(__renderBounds.width * scaleX);
		var height = Math.abs(__renderBounds.height * scaleY);

		// Flash does not show what is thinner than about an eighth of a pixel
		if (width < 0.125 || height < 0.125)
		{
			if (__width >= 1 || __height >= 1) __dirty = true;
			__width = 0;
			__height = 0;
			return;
		}

		// with room for the two pixels that are added below
		if (maxTextureWidth != null && width > maxTextureWidth - 2)
		{
			width = maxTextureWidth - 2;
			scaleX = width / __renderBounds.width;
		}

		if (maxTextureHeight != null && height > maxTextureHeight - 2)
		{
			height = maxTextureHeight - 2;
			scaleY = height / __renderBounds.height;
		}

		var inverseA:Float;
		var inverseD:Float;

		if (__renderTransform == null)
		{
			__renderTransform = new Matrix();
		}

		if (__worldTransform == null)
		{
			__worldTransform = new Matrix();
		}

		if (__owner.__worldScale9Grid != null)
		{
			__renderTransform.a = pixelRatio;
			__renderTransform.d = pixelRatio;
			inverseA = 1 / pixelRatio;
			inverseD = 1 / pixelRatio;
		}
		else
		{
			__renderTransform.a = width / __renderBounds.width;
			__renderTransform.d = height / __renderBounds.height;
			inverseA = (1 / __renderTransform.a);
			inverseD = (1 / __renderTransform.d);
		}

		// Inlined & simplified `__worldTransform.concat (parentTransform)` below:
		__worldTransform.a = inverseA * parentTransform.a;
		__worldTransform.b = inverseA * parentTransform.b;
		__worldTransform.c = inverseD * parentTransform.c;
		__worldTransform.d = inverseD * parentTransform.d;

		var x = __renderBounds.x;
		var y = __renderBounds.y;
		var tx = x * parentTransform.a + y * parentTransform.c + parentTransform.tx;
		var ty = x * parentTransform.b + y * parentTransform.d + parentTransform.ty;

		#if openfl_disable_graphics_pixel_snapping
		__worldTransform.tx = tx;
		__worldTransform.ty = ty;
		#else
		// round the world position for crisp graphics rendering
		if (displayMatrix != null && displayMatrix.a * displayMatrix.d - displayMatrix.b * displayMatrix.c != 0)
		{
			var screenX = displayMatrix.__transformX(tx, ty);
			var screenY = displayMatrix.__transformY(tx, ty);

			if (inDraw)
			{
				var isText = __owner.__drawableType == TEXT_FIELD;
				var placeX = displayMatrix.__transformX(parentTransform.tx, parentTransform.ty);
				var placeY = displayMatrix.__transformY(parentTransform.tx, parentTransform.ty);
				screenX += __getPlaceInDraw(placeX, displayMatrix.tx, isText) - placeX;
				screenY += __getPlaceInDraw(placeY, displayMatrix.ty, isText) - placeY;
				tx = displayMatrix.__transformInverseX(screenX, screenY);
				ty = displayMatrix.__transformInverseY(screenX, screenY);
			}

			// to the nearest pixel of what is drawn into, which may have more of them than the stage or fewer
			screenX = Math.fround(screenX);
			screenY = Math.fround(screenY);
			__worldTransform.tx = displayMatrix.__transformInverseX(screenX, screenY);
			__worldTransform.ty = displayMatrix.__transformInverseY(screenX, screenY);
		}
		else if (pixelRatio > 1.0)
		{
			// on HiDPI screens, we can round to the nearest device pixel
			// instead of the nearest stage pixel because device pixels have
			// more precision.
			// rendering will still be crisp, and animations will be smoother.
			var nativePixelSize = 1 / pixelRatio;
			__worldTransform.tx = Math.fround(tx / nativePixelSize) * nativePixelSize;
			__worldTransform.ty = Math.fround(ty / nativePixelSize) * nativePixelSize;
		}
		else
		{
			__worldTransform.tx = Math.fround(tx);
			__worldTransform.ty = Math.fround(ty);
		}

		// Offset the rendering with the subpixel offset removed by Math.round above
		__renderTransform.tx = __worldTransform.__transformInverseX(tx, ty);
		__renderTransform.ty = __worldTransform.__transformInverseY(tx, ty);

		// That may be less than 0, so without a pixel more the left and the top edge would be cut
		if (__owner.__worldScale9Grid == null)
		{
			__renderTransform.tx += 1;
			__renderTransform.ty += 1;
			__worldTransform.tx -= __worldTransform.a + __worldTransform.c;
			__worldTransform.ty -= __worldTransform.b + __worldTransform.d;
			width += 1;
			height += 1;
		}
		#end

		// Calculate the size to contain the graphics and an extra subpixel
		// We used to add tx and ty from __renderTransform instead of 1.0
		// but it improves performance if we keep the size consistent when the
		// extra pixel isn't needed
		var newWidth = Math.ceil(width + 1.0);
		var newHeight = Math.ceil(height + 1.0);

		// Mark dirty if render size changed
		if (newWidth != __width || newHeight != __height)
		{
			#if !openfl_disable_graphics_upscaling
			__dirty = true;
			#end
		}

		__width = newWidth;
		__height = newHeight;

		var offsetX = __renderTransform.tx - __bitmapX;
		var offsetY = __renderTransform.ty - __bitmapY;

		// Only a shape that has moved by a part of a pixel since its bitmap was drawn
		if (!__softwareDirty && (Math.abs(offsetX) > 0.01 || Math.abs(offsetY) > 0.01))
		{
			if (Math.abs(__renderTransform.tx - Math.fround(__renderTransform.tx)) <= 0.01
				&& Math.abs(__renderTransform.ty - Math.fround(__renderTransform.ty)) <= 0.01)
			{
				// on whole pixels now, where its edges are to be sharp
				__softwareDirty = true;
			}
			else if (inDraw && __strokeReach == 0)
			{
				// To draw it again for each place would be slow. Its lines stay on whole pixels, but the edges of fills can go
				// between them.
				__worldTransform.tx += offsetX * __worldTransform.a + offsetY * __worldTransform.c;
				__worldTransform.ty += offsetX * __worldTransform.b + offsetY * __worldTransform.d;
				__renderTransform.tx = __bitmapX;
				__renderTransform.ty = __bitmapY;
			}
		}

		if (__softwareDirty)
		{
			__bitmapX = __renderTransform.tx;
			__bitmapY = __renderTransform.ty;
		}

		if (__screenTransform == null) __screenTransform = new Matrix();
		__screenTransform.copyFrom(__worldTransform);
		if (displayMatrix != null) __screenTransform.concat(displayMatrix);
	}

	@:noCompletion private function __updateStrokeAxes(parentTransform:Matrix, displayMatrix:Matrix):Void
	{
		if (__strokeScaleModes == 0) return;

		var transform = Matrix.__pool.get();
		transform.copyFrom(parentTransform);
		if (displayMatrix != null) transform.concat(displayMatrix);

		var lengthX = Math.sqrt(transform.a * transform.a + transform.b * transform.b);
		var lengthY = Math.sqrt(transform.c * transform.c + transform.d * transform.d);
		var hasAxes = lengthX > 0 && lengthY > 0 && Math.isFinite(lengthX) && Math.isFinite(lengthY) && __owner.__worldScale9Grid == null;
		var a = hasAxes ? transform.a / lengthX : 1;
		var b = hasAxes ? transform.b / lengthX : 0;
		var c = hasAxes ? transform.c / lengthY : 0;
		var d = hasAxes ? transform.d / lengthY : 1;
		Matrix.__pool.release(transform);

		var axes = __strokeAxes;
		var skew = a * c + b * d;
		var isTurned = Math.abs(a - axes.a) > 0.001 || Math.abs(b - axes.b) > 0.001 || Math.abs(c - axes.c) > 0.001 || Math.abs(d - axes.d) > 0.001;

		// How a shape is turned matters only to the lines that are scaled in one direction
		if (!isTurned || (__strokeScaleModes & 12 == 0 && Math.abs(skew - axes.a * axes.c - axes.b * axes.d) <= 0.001)) return;

		axes.setTo(a, b, c, d, 0, 0);
		__dirty = true;

		if (Math.abs(skew) <= 0.001)
		{
			__strokePen = null;
		}
		else
		{
			// The bitmap of a shape is drawn without its skew. So that a line has the same width in all directions on the
			// screen all the same, as in Flash, its pen is skewed the other way. Where nearly nothing is left of the shape,
			// the pen would be too large for the bitmap.
			skew = Math.max(-0.99, Math.min(0.99, skew));
			var sine = Math.sqrt(1 - skew * skew);
			__strokePen = new Matrix(1, 0, -skew / sine, 1 / sine);
		}
	}

	// The room of a line in __bounds is that of its thickness, but it may be wider on the screen
	@:noCompletion private function __updateRenderBounds(scaleX:Float, scaleY:Float):Void
	{
		var left = 0.0;
		var top = 0.0;

		if (__strokeScaleModes != 0 && scaleX > 0 && scaleY > 0 && __owner.__worldScale9Grid == null)
		{
			var width = 0.0;
			if (__strokeScaleModes & 1 != 0) width = Math.max(width, __getLineWidth(__strokeReach * 2, NORMAL, scaleX, scaleY));
			if (__strokeScaleModes & 2 != 0) width = Math.max(width, __getLineWidth(__strokeReach * 2, NONE, scaleX, scaleY));
			if (__strokeScaleModes & 4 != 0) width = Math.max(width, __getLineWidth(__strokeReach * 2, HORIZONTAL, scaleX, scaleY));
			if (__strokeScaleModes & 8 != 0) width = Math.max(width, __getLineWidth(__strokeReach * 2, VERTICAL, scaleX, scaleY));

			// a pen that is round on the screen is as much wider both ways in the bitmap of a skewed shape
			if (__strokePen != null) width *= __strokePen.d;

			// StrokeSnapping moves a line by up to half a pixel
			left = Math.max(0, (width + 1) / 2 / scaleX - __strokePadding);
			top = Math.max(0, (width + 1) / 2 / scaleY - __strokePadding);
		}

		if (left == 0 && top == 0)
		{
			if (__renderBounds != null && __renderBounds != __bounds) __dirty = true;
			__renderBounds = __bounds;
			return;
		}

		var x = __bounds.x - left;
		var y = __bounds.y - top;
		var width = __bounds.width + left * 2;
		var height = __bounds.height + top * 2;

		if (__renderBounds == null || __renderBounds == __bounds)
		{
			__renderBounds = new Rectangle();
		}

		if (__renderBounds.x != x || __renderBounds.y != y || __renderBounds.width != width || __renderBounds.height != height)
		{
			// the shape's bitmap starts at the corner of these bounds
			__renderBounds.setTo(x, y, width, height);
			__dirty = true;
		}
	}

	// A program may enlarge a shape until it is many times as large as the stage. Then only what is near the stage is
	// drawn, as a bitmap of all of it would be larger than a texture may be, and take long in each frame. It is cut in steps
	// of 256 pixels, so that a shape that moves is not drawn again each time.
	@:noCompletion private function __updateShownBounds(transform:Matrix, displayMatrix:Matrix, scaleX:Float, scaleY:Float):Void
	{
		var before = __shownBounds;
		var width = __renderBounds.width * scaleX;
		var height = __renderBounds.height * scaleY;

		if (__shownOn == null
			|| __renderIn3D
			|| __owner.__worldScale9Grid != null
			|| width * height <= 4 * __shownOn.width * __shownOn.height)
		{
			__shownBounds = null;
			if (before != null) __dirty = true;
			return;
		}

		var matrix = Matrix.__pool.get();
		matrix.copyFrom(transform);
		if (displayMatrix != null) matrix.concat(displayMatrix);

		var shown = Rectangle.__pool.get();

		if (matrix.a * matrix.d - matrix.b * matrix.c == 0)
		{
			shown.copyFrom(__renderBounds);
		}
		else
		{
			matrix.invert();
			__shownOn.__transform(shown, matrix);
		}

		Matrix.__pool.release(matrix);

		var step = 256;
		var left = Math.max(0, Math.ffloor((shown.x - __renderBounds.x) * scaleX / step) * step);
		var top = Math.max(0, Math.ffloor((shown.y - __renderBounds.y) * scaleY / step) * step);
		// nothing of it may be on the stage
		var right = Math.max(left, Math.min(width, Math.fceil((shown.right - __renderBounds.x) * scaleX / step) * step));
		var bottom = Math.max(top, Math.min(height, Math.fceil((shown.bottom - __renderBounds.y) * scaleY / step) * step));

		Rectangle.__pool.release(shown);

		var x = __renderBounds.x + left / scaleX;
		var y = __renderBounds.y + top / scaleY;
		var shownWidth = (right - left) / scaleX;
		var shownHeight = (bottom - top) / scaleY;

		__wholeBounds = __renderBounds;
		if (__shownBounds == null) __shownBounds = new Rectangle();

		if (before == null
			|| __shownBounds.x != x
			|| __shownBounds.y != y
			|| __shownBounds.width != shownWidth
			|| __shownBounds.height != shownHeight)
		{
			__shownBounds.setTo(x, y, shownWidth, shownHeight);
			__dirty = true;
		}

		__renderBounds = __shownBounds;
	}

	// A copy, as the program may go on with the matrix. What is not a number in it counts as 0, as in Flash: with it,
	// Cairo and a browser would stop to draw, also what comes after the fill
	@:noCompletion private static function __copyMatrix(matrix:Matrix):Matrix
	{
		if (matrix == null) return null;

		inline function toFinite(value:Float):Float return Math.isFinite(value) ? value : 0;

		return new Matrix(toFinite(matrix.a), toFinite(matrix.b), toFinite(matrix.c), toFinite(matrix.d), toFinite(matrix.tx), toFinite(matrix.ty));
	}

	// How many pixels wide a line is on the screen. As in Flash, that is the same in all directions when the shape is
	// stretched or skewed, and never less than one.
	@:noCompletion private function __getLineWidth(thickness:Float, scaleMode:LineScaleMode, scaleX:Float, scaleY:Float):Float
	{
		// Flash looks at what comes out of the point (1, 1), also where that is less than 0
		var axes = __strokeAxes;
		var scale = switch (scaleMode)
		{
			case NONE: __pixelRatio;
			case HORIZONTAL: axes.b * scaleX + axes.d * scaleY;
			case VERTICAL: axes.a * scaleX + axes.c * scaleY;
			default: scaleX == scaleY && __strokePen == null ? scaleX : Math.sqrt((scaleX * scaleX + scaleY * scaleY) / 2
				+ (axes.a * axes.c + axes.b * axes.d) * scaleX * scaleY);
		}

		return Math.max(thickness * scale, __pixelRatio);
	}

	// Get & Set Methods
	/**
		Tells that the first fills do not overlap, like those of a shape in a SWF. A pixel on an edge between two of
		them is covered by both together then, so that nothing of what is behind shows between them.
	**/
	@:keep @:noCompletion private function __joinFills(count:Int):Void
	{
		__joinedFills = count;
		__dirty = true;
	}

	// What was drawn of a shape as a mask is not what is seen of it otherwise
	@:noCompletion private function __setDrawnAsMask(value:Bool):Void
	{
		if (__isDrawnAsMask == value) return;

		__isDrawnAsMask = value;
		__softwareDirty = true;
		__hardwareDirty = true;
		// the commands of the mask may be fit for the hardware where its own are not
		__isCompatible = null;

		if (!value) __maskCommands = null;
	}

	@:noCompletion private function set___dirty(value:Bool):Bool
	{
		if (value && __owner != null)
		{
			@:privateAccess __owner.__setRenderDirty();
		}

		if (value)
		{
			__softwareDirty = true;
			__hardwareDirty = true;
			__hitTestRectsLength = -1;
			__coverage = null;
			__isCompatible = null;
			__maskCommands = null;
			__layers = -1;
		}

		return __dirty = value;
	}
}
#else
typedef Graphics = flash.display.Graphics;
#end

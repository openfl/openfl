package openfl.display;

#if !flash
import openfl.display._internal.CacheBitmapMask;
import openfl.display._internal.CanvasBitmap;
import openfl.display._internal.CanvasBitmapData;
import openfl.display._internal.CanvasDisplayObject;
import openfl.display._internal.CanvasDisplayObjectContainer;
import openfl.display._internal.CanvasSimpleButton;
import openfl.display._internal.CanvasTextField;
import openfl.display._internal.CanvasTilemap;
import openfl.display._internal.CanvasVideo;
import openfl.display._internal.Plane3D;
import openfl.display._internal.SoftwareBlendMode;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
import lime.graphics.Canvas2DRenderContext;
#end

/**
	**BETA**

	The CanvasRenderer API exposes support for HTML5 canvas render instructions within the
	`RenderEvent.RENDER_CANVAS` event
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.display.IBitmapDrawable)
@:access(openfl.display.Stage)
@:access(openfl.display.Stage3D)
@:access(openfl.geom.Matrix)
@:allow(openfl.display._internal)
@:allow(openfl.display)
@:allow(openfl.text)
class CanvasRenderer extends DisplayObjectRenderer
{
	/**
		The current HTML5 canvas render context
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public var context:#if lime Canvas2DRenderContext #else Dynamic #end;

	@:noCompletion private var __isDOM:Bool;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __plane3DCanvas:Dynamic;
	@:noCompletion private var __tempMatrix:Matrix;

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function new(context:#if lime Canvas2DRenderContext #else Dynamic #end)
	{
		super();

		this.context = context;

		__tempMatrix = new Matrix();

		#if lime
		__type = CANVAS;
		#end
	}

	/**
		Set whether smoothing should be enabled on a canvas context
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function applySmoothing(context:#if lime Canvas2DRenderContext #else Dynamic #end, value:Bool):Void
	{
		context.imageSmoothingEnabled = value;
	}

	/**
		Set the matrix value for the current render context, or (optionally) another canvas
		context
	**/
	@SuppressWarnings("checkstyle:Dynamic")
	public function setTransform(transform:Matrix, context:#if lime Canvas2DRenderContext #else Dynamic #end = null):Void
	{
		__setTransform(transform, context, NEVER);
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __setTransform(transform:Matrix, context:#if lime Canvas2DRenderContext #else Dynamic #end, pixelSnapping:PixelSnapping):Void
	{
		if (context == null)
		{
			context = this.context;
		}
		else if (this.context == context && __worldTransform != null)
		{
			__tempMatrix.copyFrom(transform);
			__tempMatrix.concat(__worldTransform);
			__snapToPixels(__tempMatrix, pixelSnapping);
			transform = __tempMatrix;
		}

		if (__roundPixels)
		{
			context.setTransform(transform.a, transform.b, transform.c, transform.d, Std.int(transform.tx), Std.int(transform.ty));
		}
		else
		{
			context.setTransform(transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty);
		}
	}

	@:noCompletion private override function __clear():Void
	{
		if (__stage != null)
		{
			var cacheBlendMode = __blendMode;
			__blendMode = null;
			__setBlendMode(NORMAL);

			context.setTransform(1, 0, 0, 1, 0, 0);
			context.globalAlpha = 1;

			if (!__stage.__transparent && __stage.__clearBeforeRender)
			{
				context.fillStyle = __stage.__colorString;
				context.fillRect(0, 0, __stage.stageWidth * __stage.window.scale, __stage.stageHeight * __stage.window.scale);
			}
			else if (__stage.__transparent && __stage.__clearBeforeRender)
			{
				context.clearRect(0, 0, __stage.stageWidth * __stage.window.scale, __stage.stageHeight * __stage.window.scale);
			}

			__setBlendMode(cacheBlendMode);
		}
	}

	@:noCompletion private override function __popMask():Void
	{
		context.restore();
	}

	@:noCompletion private override function __popMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void
	{
		if (CacheBitmapMask.isClip(object))
		{
			__popMask();
		}

		if (handleScrollRect && object.__hasClippingScrollRect())
		{
			__popMaskRect();
		}
	}

	@:noCompletion private override function __popMaskRect():Void
	{
		context.restore();
	}

	@:noCompletion private override function __pushMask(mask:DisplayObject):Void
	{
		context.save();

		__clipToMask(mask);
	}

	@:noCompletion private function __clipToMask(mask:DisplayObject):Void
	{
		// A clipping layer in the range of another one is clipped by it as well
		if (mask.__hasClippingLayer && mask.__mask != null) __clipToMask(mask.__mask);

		setTransform(mask.__renderTransform, context);

		context.beginPath();
		__renderDrawableMask(mask);
		context.closePath();

		// The path stays where it is. Browsers do not clip at all while the scale is 0, and such a mask hides everything.
		context.setTransform(1, 0, 0, 1, 0, 0);
		context.clip();
	}

	@:noCompletion private override function __pushMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void
	{
		if (handleScrollRect && object.__hasClippingScrollRect())
		{
			if (object.__renderTransform3D != null)
			{
				// A 2D object inside a 3D one clips in its plane, as AIR 32 draws it
				context.save();
				__rectPath3D(object, object.__scrollRect);
				context.clip();
			}
			else
			{
				__pushMaskRect(object.__scrollRect, object.__renderTransform);
			}
		}

		if (CacheBitmapMask.isClip(object))
		{
			__pushMask(object.__mask);
			if (__stage != null) __setMaskClean(object.__mask);
		}
	}

	@:noCompletion private override function __pushMaskRect(rect:Rectangle, transform:Matrix):Void
	{
		context.save();

		setTransform(transform, context);

		context.beginPath();
		context.rect(rect.x, rect.y, rect.width, rect.height);
		context.clip();
	}

	// Fills the rectangle `rect` of `object`'s space, which is drawn in 3D, with `color`, in perspective
	@:noCompletion private function __fillRect3D(object:DisplayObject, rect:Rectangle, color:Int):Void
	{
		#if (js && html5)
		context.save();
		__rectPath3D(object, rect);
		context.fillStyle = "#" + StringTools.hex(color & 0xFFFFFF, 6);
		context.fill();
		context.restore();
		#end
	}

	// The path of the rectangle `rect` of `object`'s space, which is drawn in 3D, where it is drawn: the
	// triangles of its part in front of the near plane, as one path, so that their shared edges leave no
	// seam. The transform is left as the identity.
	@:noCompletion private function __rectPath3D(object:DisplayObject, rect:Rectangle):Void
	{
		#if (js && html5)
		var transform = Matrix.__pool.get();
		transform.translate(rect.x, rect.y);
		var count = Plane3D.build(object, transform, __worldTransform, rect.width, rect.height);
		Matrix.__pool.release(transform);

		context.setTransform(1, 0, 0, 1, 0, 0);
		context.beginPath();

		var triangles = Plane3D.triangles;

		for (i in 0...count)
		{
			var j = i * 12;
			context.moveTo(triangles[j + 2], triangles[j + 3]);
			context.lineTo(triangles[j + 6], triangles[j + 7]);
			context.lineTo(triangles[j + 10], triangles[j + 11]);
			context.closePath();
		}
		#end
	}

	@:noCompletion private override function __render(object:IBitmapDrawable):Void
	{
		__renderDrawable(object);
	}

	@:noCompletion private function __renderDrawable(object:IBitmapDrawable):Void
	{
		if (object == null) return;

		__renderWithBlendMode(object);
	}

	@:noCompletion private override function __renderBlended(displayObject:DisplayObject):Bool
	{
		return SoftwareBlendMode.render(displayObject, this);
	}

	@:noCompletion private override function __renderDrawableObject(object:IBitmapDrawable):Void
	{
		switch (object.__drawableType)
		{
			case BITMAP_DATA:
				CanvasBitmapData.renderDrawable(cast object, this);
			case STAGE, SPRITE:
				CanvasDisplayObjectContainer.renderDrawable(cast object, this);
			case BITMAP:
				CanvasBitmap.renderDrawable(cast object, this);
			case SHAPE:
				CanvasDisplayObject.renderDrawable(cast object, this);
			case SIMPLE_BUTTON:
				CanvasSimpleButton.renderDrawable(cast object, this);
			case TEXT_FIELD:
				CanvasTextField.renderDrawable(cast object, this);
			case VIDEO:
				CanvasVideo.renderDrawable(cast object, this);
			case TILEMAP:
				CanvasTilemap.renderDrawable(cast object, this);
			default:
		}
	}

	// Draws `image`, a `width` x `height` canvas or image whose pixels `transform` takes to the space of
	// `object`, which is drawn in 3D, as a plane in perspective, as Flash draws a 3D object: in triangles,
	// each with the affine map of its corners (Plane3D)
	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __renderImage3D(object:DisplayObject, image:Dynamic, width:Float, height:Float, transform:Matrix, alpha:Float,
			smooth:Bool):Void
	{
		#if (js && html5)
		var count = Plane3D.build(object, transform, __worldTransform, width, height);
		if (count == 0) return;

		var bounds = Plane3D.bounds;
		var triangles = Plane3D.triangles;

		// The triangles are drawn on a canvas as large as what they cover, added up ("lighter"), so that
		// the coverage of their shared edges adds to one and they leave no seam; it is then drawn as one
		// image
		var left = Math.floor(bounds[0]) - 1;
		var top = Math.floor(bounds[1]) - 1;
		var canvasWidth = Math.ceil(bounds[2]) + 1 - left;
		var canvasHeight = Math.ceil(bounds[3]) + 1 - top;

		if (__plane3DCanvas == null)
		{
			__plane3DCanvas = js.Browser.document.createCanvasElement();
		}

		var canvas:js.html.CanvasElement = __plane3DCanvas;
		if (canvas.width < canvasWidth) canvas.width = canvasWidth;
		if (canvas.height < canvasHeight) canvas.height = canvasHeight;

		var planeContext = canvas.getContext2d();
		planeContext.setTransform(1, 0, 0, 1, 0, 0);
		planeContext.clearRect(0, 0, canvasWidth, canvasHeight);
		planeContext.globalCompositeOperation = "lighter";
		planeContext.imageSmoothingEnabled = smooth;

		for (i in 0...count)
		{
			var j = i * 12;
			var u0 = triangles[j], v0 = triangles[j + 1], x0 = triangles[j + 2] - left, y0 = triangles[j + 3] - top;
			var du1 = triangles[j + 4] - u0, dv1 = triangles[j + 5] - v0;
			var dx1 = triangles[j + 6] - left - x0, dy1 = triangles[j + 7] - top - y0;
			var du2 = triangles[j + 8] - u0, dv2 = triangles[j + 9] - v0;
			var dx2 = triangles[j + 10] - left - x0, dy2 = triangles[j + 11] - top - y0;

			// A triangle of no area in the image (a canvas draws nothing with a flat transform)
			var det = du1 * dv2 - du2 * dv1;
			if (Math.abs(det) < 1e-9) continue;

			planeContext.save();

			// The path is in the canvas's space, so the triangles share their corners exactly
			planeContext.beginPath();
			planeContext.moveTo(x0, y0);
			planeContext.lineTo(x0 + dx1, y0 + dy1);
			planeContext.lineTo(x0 + dx2, y0 + dy2);
			planeContext.closePath();
			planeContext.clip();

			// The affine map of the triangle's corners, from the image to the canvas
			var a = (dx1 * dv2 - dx2 * dv1) / det;
			var b = (dy1 * dv2 - dy2 * dv1) / det;
			var c = (dx2 * du1 - dx1 * du2) / det;
			var d = (dy2 * du1 - dy1 * du2) / det;
			planeContext.setTransform(a, b, c, d, x0 - a * u0 - c * v0, y0 - b * u0 - d * v0);
			planeContext.drawImage(image, 0, 0);

			planeContext.restore();
		}

		context.save();
		context.setTransform(1, 0, 0, 1, 0, 0);
		context.globalAlpha = alpha;
		context.drawImage(canvas, 0, 0, canvasWidth, canvasHeight, left, top, canvasWidth, canvasHeight);
		context.restore();
		#end
	}

	@:noCompletion private function __renderDrawableMask(object:IBitmapDrawable):Void
	{
		if (object == null) return;

		switch (object.__drawableType)
		{
			case BITMAP_DATA:
				CanvasBitmapData.renderDrawableMask(cast object, this);
			case STAGE, SPRITE:
				CanvasDisplayObjectContainer.renderDrawableMask(cast object, this);
			case BITMAP:
				CanvasBitmap.renderDrawableMask(cast object, this);
			case SHAPE:
				CanvasDisplayObject.renderDrawableMask(cast object, this);
			case SIMPLE_BUTTON:
				CanvasSimpleButton.renderDrawableMask(cast object, this);
			case TEXT_FIELD:
				CanvasTextField.renderDrawableMask(cast object, this);
			case VIDEO:
				CanvasVideo.renderDrawableMask(cast object, this);
			case TILEMAP:
				CanvasTilemap.renderDrawableMask(cast object, this);
			default:
		}
	}

	@:noCompletion private override function __setBlendMode(value:BlendMode):Void
	{
		if (value == null || value == NORMAL) value = __containerBlendMode;
		if (value == null) value = NORMAL;
		if (__blendMode == value) return;

		__blendMode = value;
		__setBlendModeContext(context, value);

		// A tile, as objects are left out before. This draws nothing over what is opaque.
		if (value == ERASE && __isOpaque()) context.globalCompositeOperation = "destination-over";
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __setBlendModeContext(context:#if lime Canvas2DRenderContext #else Dynamic #end, value:BlendMode):Void
	{
		switch (value)
		{
			case ADD:
				context.globalCompositeOperation = "lighter";

			case DARKEN:
				context.globalCompositeOperation = "darken";

			case DIFFERENCE:
				context.globalCompositeOperation = "difference";

			case ERASE:
				context.globalCompositeOperation = "destination-out";

			case HARDLIGHT:
				context.globalCompositeOperation = "hard-light";

			case LIGHTEN:
				context.globalCompositeOperation = "lighten";

			case MULTIPLY:
				context.globalCompositeOperation = "multiply";

			case OVERLAY:
				context.globalCompositeOperation = "overlay";

			case SCREEN:
				context.globalCompositeOperation = "screen";

			// Objects with ALPHA, INVERT or SUBTRACT are drawn by SoftwareBlendMode
			default:
				context.globalCompositeOperation = "source-over";
		}
	}
}
#else
typedef CanvasRenderer = Dynamic;
#end

package openfl.display;

#if !flash
import openfl.display._internal.CacheBitmapMask;
import openfl.display._internal.Context3DGraphics;
import openfl.display._internal.GraphicsTint;
import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.Tilemap;
import openfl.events.EventDispatcher;
import openfl.events.RenderEvent;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Matrix3D;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
#if lime
import lime._internal.graphics.ImageCanvasUtil; // TODO
import lime.graphics.cairo.Cairo;
import lime.graphics.RenderContext;
import lime.graphics.RenderContextType;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display._internal.Context3DGraphics)
@:access(lime.graphics.ImageBuffer)
@:access(openfl.display.Bitmap)
@:access(openfl.display.BitmapData)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.IBitmapDrawable)
@:access(openfl.display.Stage)
@:access(openfl.display.Graphics)
@:access(openfl.display.Tilemap)
@:access(openfl.display3D.Context3D)
@:access(openfl.events.RenderEvent)
@:access(openfl.filters.BitmapFilter)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@:access(openfl.geom.Transform)
@:access(openfl.text.TextField)
@:allow(openfl.display._internal)
@:allow(openfl.display)
@:allow(openfl.text)
class DisplayObjectRenderer extends EventDispatcher
{
	@:noCompletion private var __allowSmoothing:Bool;
	@:noCompletion private var __blendMode:BlendMode;
	@:noCompletion private var __cleared:Bool;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __context:#if lime RenderContext #else Dynamic #end;
	// Whether this draws an object that is blended as a whole, where nothing is behind the first of its parts
	@:noCompletion private var __isGroup:Bool;
	@:noCompletion private var __cacheBitmapScaledMatrix:Matrix;
	@:noCompletion private var __cacheBitmapsAtDrawScale:Bool;
	// The blend mode of the container that is drawn, where only one of the objects in it draws anything
	@:noCompletion private var __containerBlendMode:BlendMode;
	// What BitmapData.draw() was called with
	@:noCompletion private var __drawnSource:IBitmapDrawable;
	// Whether this draws the source of `draw()` into a BitmapData
	@:noCompletion private var __inDraw:Bool;
	@:noCompletion private var __pixelRatio:Float;
	@:noCompletion private var __roundPixels:Bool;
	@:noCompletion private var __stage:Stage;
	@:noCompletion private var __tempColorTransform:ColorTransform;
	@:noCompletion private var __transparent:Bool;
	@SuppressWarnings("checkstyle:Dynamic") @:noCompletion private var __type:#if lime RenderContextType #else Dynamic #end;
	@:noCompletion private var __worldAlpha:Float;
	@:noCompletion private var __worldColorTransform:ColorTransform;
	@:noCompletion private var __worldTransform:Matrix;

	@:noCompletion private function new()
	{
		super();

		__allowSmoothing = true;
		__cacheBitmapsAtDrawScale = false;
		__inDraw = false;
		__pixelRatio = 1;
		__tempColorTransform = new ColorTransform();
		__worldAlpha = 1;
		__blendMode = NORMAL;
		__isGroup = false;
	}

	@:noCompletion private function __clear():Void {}

	// As in Flash, the opaqueBackground of an object fills the box of its content, or its scrollRect, in its own space.
	// Gives that box where it is drawn: `transform` takes a square of 1 there. Without a turn it has whole pixels.
	@:noCompletion private function __getBackgroundTransform(object:DisplayObject, transform:Matrix):Bool
	{
		var rect = Rectangle.__pool.get();

		if (object.__scrollRect != null)
		{
			rect.copyFrom(object.__scrollRect);
		}
		else
		{
			object.__getBounds(rect, Matrix.__identity);
		}

		var isDrawn = rect.width > 0 && rect.height > 0;

		if (isDrawn)
		{
			var matrix = Matrix.__pool.get();
			matrix.copyFrom(object.__renderTransform);
			if (__worldTransform != null) matrix.concat(__worldTransform);

			// Turned into a bitmap of its own and back, a matrix has small errors
			if (Math.abs(matrix.b) < 1e-6 && Math.abs(matrix.c) < 1e-6)
			{
				var left = Math.min(rect.x * matrix.a, rect.right * matrix.a) + matrix.tx;
				var right = Math.max(rect.x * matrix.a, rect.right * matrix.a) + matrix.tx;
				var top = Math.min(rect.y * matrix.d, rect.bottom * matrix.d) + matrix.ty;
				var bottom = Math.max(rect.y * matrix.d, rect.bottom * matrix.d) + matrix.ty;
				left = Math.floor(left + 0.001);
				top = Math.floor(top + 0.001);
				transform.setTo(Math.ceil(right - 0.001) - left, 0, 0, Math.ceil(bottom - 0.001) - top, left, top);
			}
			else
			{
				transform.setTo(rect.width, 0, 0, rect.height, rect.x, rect.y);
				transform.concat(matrix);
			}

			Matrix.__pool.release(matrix);
		}

		Rectangle.__pool.release(rect);
		return isDrawn;
	}

	@:noCompletion private function __getAlpha(value:Float):Float
	{
		return value * __worldAlpha;
	}

	// Without the color transform of an object that is drawn into a bitmap, which its bitmap is drawn with
	@:noCompletion private function __getColorTransform(value:ColorTransform):ColorTransform
	{
		if (__worldColorTransform != null && !__worldColorTransform.__isDefault(true))
		{
			__tempColorTransform.__copyFrom(value);
			__tempColorTransform.__combineInverse(__worldColorTransform);
			return __tempColorTransform;
		}
		else
		{
			return value;
		}
	}

	@:noCompletion private function __popMask():Void {}

	@:noCompletion private function __popMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void {}

	@:noCompletion private function __popMaskRect():Void {}

	@:noCompletion private function __pushMask(mask:DisplayObject):Void {}

	// Nothing draws the parts of a mask by themselves, and an object tells of a change only when it was clean
	@:noCompletion private function __setMaskClean(object:DisplayObject):Void
	{
		var isChanged = object.__renderDirty;

		if (object.__drawableType == BITMAP)
		{
			// else it says in each frame that its image is a new one
			var bitmap:Bitmap = cast object;
			if (bitmap.__bitmapData != null
				&& bitmap.__bitmapData.image != null
				&& bitmap.__imageVersion != bitmap.__bitmapData.image.version)
			{
				bitmap.__imageVersion = bitmap.__bitmapData.image.version;
				isChanged = true;
			}
		}

		if (isChanged)
		{
			object.__renderDirty = false;
			// its own bitmap was not drawn with the changes
			object.__cacheBitmap = null;
			object.__cacheBitmapData = null;
			object.__cacheBitmapData2 = null;
			object.__cacheBitmapData3 = null;
			object.__cacheBitmapRenderer = null;
		}

		if (object.__children != null)
		{
			for (child in object.__children)
			{
				__setMaskClean(child);
			}
		}
		else if (object.__drawableType == SIMPLE_BUTTON)
		{
			var state = (cast object : SimpleButton).__currentState;
			if (state != null) __setMaskClean(state);
		}
	}

	@:noCompletion private function __pushMaskObject(object:DisplayObject, handleScrollRect:Bool = true):Void {}

	@:noCompletion private function __pushMaskRect(rect:Rectangle, transform:Matrix):Void {}

	@:noCompletion private function __render(object:IBitmapDrawable):Void {}

	// Draws an object with the class for its kind
	@:noCompletion private function __renderDrawableObject(object:IBitmapDrawable):Void {}

	// Draws an object whose blend mode takes more than one pass. Returns false if this one does not.
	@:noCompletion private function __renderBlended(displayObject:DisplayObject):Bool
	{
		return false;
	}

	@:noCompletion private function __renderWithBlendMode(object:IBitmapDrawable):Void
	{
		if (DisplayObject.__hasBlendModes && object.__drawableType != BITMAP_DATA)
		{
			var displayObject:DisplayObject = cast object;
			var blendMode = displayObject.__worldBlendMode;

			if (blendMode != null && blendMode != NORMAL)
			{
				if (__renderBlended(displayObject)) return;

				var containerBlendMode = __containerBlendMode;
				__containerBlendMode = blendMode;
				__renderDrawableObject(object);
				__containerBlendMode = containerBlendMode;
				return;
			}
		}

		__renderDrawableObject(object);
	}

	@:noCompletion private function __renderEvent(displayObject:DisplayObject):Void
	{
		var renderer = this;
		#if lime
		if (displayObject.__customRenderEvent != null && displayObject.__renderable)
		{
			displayObject.__customRenderEvent.allowSmoothing = renderer.__allowSmoothing;
			displayObject.__customRenderEvent.objectMatrix.copyFrom(displayObject.__renderTransform);
			displayObject.__customRenderEvent.objectColorTransform.__copyFrom(displayObject.__worldColorTransform);
			displayObject.__customRenderEvent.renderer = renderer;

			switch (renderer.__type)
			{
				case OPENGL:
					if (!renderer.__cleared) renderer.__clear();

					var renderer:OpenGLRenderer = cast renderer;
					renderer.setShader(displayObject.__worldShader);
					renderer.__context3D.__flushGL();

					displayObject.__customRenderEvent.type = RenderEvent.RENDER_OPENGL;

				case CAIRO:
					displayObject.__customRenderEvent.type = RenderEvent.RENDER_CAIRO;

				case DOM:
					if (displayObject.stage != null && displayObject.__worldVisible)
					{
						displayObject.__customRenderEvent.type = RenderEvent.RENDER_DOM;
					}
					else
					{
						displayObject.__customRenderEvent.type = RenderEvent.CLEAR_DOM;
					}

				case CANVAS:
					displayObject.__customRenderEvent.type = RenderEvent.RENDER_CANVAS;

				default:
					return;
			}

			renderer.__setBlendMode(displayObject.__worldBlendMode);
			renderer.__pushMaskObject(displayObject);

			displayObject.dispatchEvent(displayObject.__customRenderEvent);

			renderer.__popMaskObject(displayObject);

			if (renderer.__type == OPENGL)
			{
				var renderer:OpenGLRenderer = cast renderer;
				renderer.setViewport();
			}
		}
		#end
	}

	@:noCompletion private function __resize(width:Int, height:Int):Void {}

	@:noCompletion private function __setBlendMode(value:BlendMode):Void {}

	@:noCompletion private function __shouldCacheHardware(displayObject:DisplayObject, value:Null<Bool>):Null<Bool>
	{
		if (displayObject == null) return null;

		switch (displayObject.__drawableType)
		{
			case SPRITE, STAGE:
				if (value == true) return true;
				value = __shouldCacheHardware_DisplayObject(displayObject, value);
				if (value == true) return true;

				if (displayObject.__children != null)
				{
					for (child in displayObject.__children)
					{
						value = __shouldCacheHardware_DisplayObject(child, value);
						if (value == true) return true;
					}
				}

				return value;

			case TEXT_FIELD:
				// Its text is drawn in software in any case, but filters are much faster with shaders
				return value == true || displayObject.__filters != null;

			case TILEMAP:
				return true;

			default:
				return __shouldCacheHardware_DisplayObject(displayObject, value);
		}
	}

	@:noCompletion private function __shouldCacheHardware_DisplayObject(displayObject:DisplayObject, value:Null<Bool>):Null<Bool>
	{
		if (value == true || displayObject.__filters != null) return true;

		if (value == false || (displayObject.__graphics != null && !Context3DGraphics.isCompatible(displayObject.__graphics)))
		{
			return false;
		}

		return null;
	}

	// The part of the bitmap with the object, without the room that its filters need
	@:noCompletion private static function __getFilterArea(displayObject:DisplayObject, filterWidth:Int, filterHeight:Int, pixelRatio:Float):Rectangle
	{
		var area = new Rectangle(0, 0, filterWidth, filterHeight);

		for (filter in displayObject.__filters)
		{
			area.x += filter.__leftExtension * pixelRatio;
			area.y += filter.__topExtension * pixelRatio;
			area.width -= (filter.__leftExtension + filter.__rightExtension) * pixelRatio;
			area.height -= (filter.__topExtension + filter.__bottomExtension) * pixelRatio;
		}

		// The bitmap has one more pixel than the object. For a drawing Flash has it too, but not for a bitmap
		if (displayObject.__drawableType == BITMAP)
		{
			area.width -= pixelRatio;
			area.height -= pixelRatio;
		}

		area.setTo(Math.fround(area.x), Math.fround(area.y), Math.fround(area.width), Math.fround(area.height));
		return area;
	}

	@:noCompletion private static function __extendFilterArea(area:Rectangle, filter:BitmapFilter, pixelRatio:Float):Void
	{
		area.x -= Math.fround(filter.__leftExtension * pixelRatio);
		area.y -= Math.fround(filter.__topExtension * pixelRatio);
		area.width += Math.fround((filter.__leftExtension + filter.__rightExtension) * pixelRatio);
		area.height += Math.fround((filter.__topExtension + filter.__bottomExtension) * pixelRatio);
	}

	// The cache bitmap of an object drawn in 3D is drawn with the object's 3D transform: a pixel of the
	// bitmap is (pixel / pixelRatio + offset) / scale in the object's space
	@:noCompletion private function __updateCacheBitmap3D(displayObject:DisplayObject, offsetX:Float, offsetY:Float, pixelRatio:Float):Void
	{
		var bitmap = displayObject.__cacheBitmap;
		if (bitmap.__renderTransform3D == null) bitmap.__renderTransform3D = new Matrix3D();

		var scale = displayObject.__cacheBitmapScale3D;
		var transform = bitmap.__renderTransform3D;
		transform.identity();
		var rawData = transform.rawData;
		rawData[0] = 1 / (pixelRatio * scale.a);
		rawData[5] = 1 / (pixelRatio * scale.d);
		rawData[12] = offsetX / scale.a;
		rawData[13] = offsetY / scale.d;
		transform.append(displayObject.__renderTransform3D);

		bitmap.__renderProjection = displayObject.__renderProjection;
		bitmap.__renderProjectionBase = displayObject.__renderProjectionBase;
	}

	@:noCompletion private function __snapToPixels(matrix:Matrix, pixelSnapping:PixelSnapping):Void
	{
		if (pixelSnapping == ALWAYS
			|| (pixelSnapping == AUTO
				&& matrix.b == 0
				&& matrix.c == 0
				&& (matrix.a < 1.001 && matrix.a > 0.999)
				&& (matrix.d < 1.001 && matrix.d > 0.999)))
		{
			matrix.tx = Math.round(matrix.tx);
			matrix.ty = Math.round(matrix.ty);
		}
	}

	/**
		The matrix a cache bitmap is made with. As in Flash, `BitmapData.draw()` makes it at the scale of
		the matrix it is given, beyond the pixel ratio that the cache bitmap already gets, and filters keep
		their size. A stage scale mode does scale filters, so there the cache bitmap is made at the size it
		has on the stage, and scaled with it.
	**/
	@:noCompletion private function __getCacheBitmapMatrix(displayObject:DisplayObject):Matrix
	{
		var renderTransform = displayObject.__renderTransform;
		if (!__cacheBitmapsAtDrawScale || __worldTransform == null) return renderTransform;

		#if (openfl_disable_hdpi || openfl_disable_hdpi_cacheasbitmap)
		var pixelRatio = 1.0;
		#else
		var pixelRatio = __pixelRatio > 0 ? __pixelRatio : 1.0;
		#end

		var a = __worldTransform.a / pixelRatio;
		var b = __worldTransform.b / pixelRatio;
		var c = __worldTransform.c / pixelRatio;
		var d = __worldTransform.d / pixelRatio;

		// inside of another cache bitmap this comes from a matrix and its inverse, which leaves rounding errors
		if (Math.abs(a - 1) < 1e-6 && Math.abs(b) < 1e-6 && Math.abs(c) < 1e-6 && Math.abs(d - 1) < 1e-6) return renderTransform;

		if (__cacheBitmapScaledMatrix == null) __cacheBitmapScaledMatrix = new Matrix();
		__cacheBitmapScaledMatrix.setTo(renderTransform.a * a + renderTransform.b * c, renderTransform.a * b + renderTransform.b * d,
			renderTransform.c * a + renderTransform.d * c, renderTransform.c * b + renderTransform.d * d, 0, 0);
		return __cacheBitmapScaledMatrix;
	}

	// Draws the object in its own colors from here on. Its color transform is undone for that, which a multiplier of 0 does
	// not allow: the object and its children are updated without it then. Returns what __leaveOwnColors() needs.
	@:noCompletion private function __enterOwnColors(displayObject:DisplayObject):ColorTransform
	{
		var worldColorTransform:ColorTransform = null;

		if (!displayObject.__worldColorTransform.__isInvertible())
		{
			worldColorTransform = ColorTransform.__pool.get();
			worldColorTransform.__copyFrom(displayObject.__worldColorTransform);
			displayObject.__worldColorTransform.__identity();
			displayObject.__worldColorTransform.alphaMultiplier = worldColorTransform.alphaMultiplier;
			BitmapData.__updateChildren(displayObject);
		}

		__worldColorTransform.__copyFrom(displayObject.__worldColorTransform);
		__worldColorTransform.__invert();
		return worldColorTransform;
	}

	@:noCompletion private function __leaveOwnColors(displayObject:DisplayObject, worldColorTransform:ColorTransform):Void
	{
		if (worldColorTransform == null) return;

		displayObject.__worldColorTransform.__copyFrom(worldColorTransform);
		ColorTransform.__pool.release(worldColorTransform);
		BitmapData.__updateChildren(displayObject);
	}

	// Whether an object with a blend mode draws more than once at the same place, or may do so. It is drawn into a bitmap
	// of its own then, which is blended as a whole.
	@:noCompletion private function __isBlendedAsWhole(displayObject:DisplayObject):Bool
	{
		if (displayObject.cacheAsBitmap) return false;

		var hasChildren = __hasChildren(displayObject);
		if (!hasChildren && __type != OPENGL && displayObject.opaqueBackground == null) return false;

		var isColored = __isColoredAsWhole(displayObject)
			&& (Math.abs(__getAlpha(displayObject.__worldAlpha) - 1) > 0.0001
				|| !__getColorTransform(displayObject.__worldColorTransform).__isDefault(true));

		return __countDrawings(displayObject, 0, isColored) > 1;
	}

	// Whether this draws the window, and nothing is to be seen through it. Blend modes that change the alpha of what is
	// behind an object have no effect there.
	@:noCompletion private function __isOpaque():Bool
	{
		return __stage != null && __stage.__renderer == this && !__stage.__transparent;
	}

	// Whether the alpha and the color transform of an object with a blend mode change its finished bitmap, and not each fill.
	// What BitmapData.draw() is given for the object itself changes each fill.
	@:noCompletion private function __isColoredAsWhole(displayObject:DisplayObject):Bool
	{
		return !displayObject.cacheAsBitmap && displayObject != __drawnSource && __hasChildren(displayObject);
	}

	// Sets `area` to the pixels of the render target that the object may change, none of which are outside `area` as it is
	@:noCompletion private function __getDrawnArea(displayObject:DisplayObject, area:Rectangle):Void
	{
		if (displayObject.__renderTransform3D != null || displayObject.__has3DDescendant()) return;

		var bounds = Rectangle.__pool.get();
		var matrix = Matrix.__pool.get();
		matrix.copyFrom(displayObject.__renderTransform);
		matrix.concat(__worldTransform);
		displayObject.__getFilterBounds(bounds, matrix);

		// Where it is drawn may be rounded to the next pixel, and its edges are smoothed
		var x = Math.max(area.x, Math.ffloor(bounds.x) - 1);
		var y = Math.max(area.y, Math.ffloor(bounds.y) - 1);
		var right = Math.min(area.right, Math.fceil(bounds.right) + 1);
		var bottom = Math.min(area.bottom, Math.fceil(bounds.bottom) + 1);
		area.setTo(x, y, right - x, bottom - y);

		Matrix.__pool.release(matrix);
		Rectangle.__pool.release(bounds);
	}

	@:noCompletion private static function __hasChildren(displayObject:DisplayObject):Bool
	{
		return (displayObject.__children != null && displayObject.__children.length > 0) || displayObject.__drawableType == SIMPLE_BUTTON;
	}

	@:noCompletion private function __countDrawings(displayObject:DisplayObject, count:Int, isColored:Bool):Int
	{
		if (displayObject.cacheAsBitmap) return count + 1;
		if (displayObject.opaqueBackground != null) count++;

		var graphics = displayObject.__graphics;
		if (graphics != null && graphics.__visible)
		{
			count++;
			if ((isColored || (__type == OPENGL && Context3DGraphics.isDrawnInHardware(graphics))) && GraphicsTint.getLayers(graphics) > 1) count++;
		}

		switch (displayObject.__drawableType)
		{
			case BITMAP, TEXT_FIELD, TILEMAP, VIDEO:
				count++;

			case SIMPLE_BUTTON:
				var state = (cast displayObject : SimpleButton).__currentState;
				if (state != null) count = __countChildDrawings(state, count, isColored);

			default:
				if (displayObject.__children != null)
				{
					for (child in displayObject.__children)
					{
						if (count > 1) break;
						count = __countChildDrawings(child, count, isColored);
					}
				}
		}

		return count;
	}

	@:noCompletion private function __countChildDrawings(child:DisplayObject, count:Int, isColored:Bool):Int
	{
		if (!child.__renderable || !child.__hasWorldAlpha()) return count;

		// It blends with what is in the bitmap only
		if (child.__worldBlendMode != null && child.__worldBlendMode != NORMAL) return 2;

		return __countDrawings(child, count, isColored);
	}

	// To be called before a shape is drawn in software. Returns whether its picture has its alpha and its color
	// transform then, so that it is drawn without them.
	@:noCompletion private function __updateTint(shape:DisplayObject):Bool
	{
		return GraphicsTint.update(shape.__graphics, __getColorTransform(shape.__worldColorTransform), __getAlpha(shape.__worldAlpha),
			__type != OPENGL);
	}

	@:noCompletion private function __updateCacheBitmap(displayObject:DisplayObject, force:Bool):Bool
	{
		if (displayObject == null) return false;
		var renderer = this;

		// A mask is not drawn where it is in the display list. Its bitmap would be empty then, but the object with the mask
		// may need it: it is updated where its alpha is used.
		if (displayObject.__isMask)
		{
			if (displayObject.__cacheBitmap != null) displayObject.__cacheBitmap.__renderable = false;
			return false;
		}

		#if lime
		// A hardware cache belongs to the context it was drawn with. Drop it
		// after a context loss, so that it is drawn again with the new one.
		if (renderer.__type == OPENGL
			&& displayObject.__cacheBitmapRenderer != null
			&& displayObject.__cacheBitmapRenderer.__type == OPENGL)
		{
			var cacheRenderer:OpenGLRenderer = cast displayObject.__cacheBitmapRenderer;
			var currentRenderer:OpenGLRenderer = cast renderer;

			if (cacheRenderer.__context3D != currentRenderer.__context3D)
			{
				displayObject.__cacheBitmap = null;
				displayObject.__cacheBitmapData = null;
				displayObject.__cacheBitmapData2 = null;
				displayObject.__cacheBitmapData3 = null;
				displayObject.__cacheBitmapRenderer = null;
			}
		}
		#end

		switch (displayObject.__drawableType)
		{
			case BITMAP:
				var bitmap:Bitmap = cast displayObject;
				// TODO: Handle filters without an intermediate draw
				if (bitmap.__bitmapData == null
					|| (bitmap.__filters == null #if lime && renderer.__type == OPENGL
							&& !CacheBitmapMask.hasAlpha(bitmap, renderer) #end && bitmap.__cacheBitmap == null)) return false;
				force = (bitmap.__bitmapData.image != null && bitmap.__bitmapData.image.version != bitmap.__imageVersion);

			case TEXT_FIELD:
				var textField:TextField = cast displayObject;
				if (textField.__filters == null #if lime && renderer.__type == OPENGL
					&& !CacheBitmapMask.hasAlpha(textField, renderer) #end && textField.__cacheBitmap == null
					&& !textField.__domRender) return false;
				if (force) textField.__renderDirty = true;
				force = force || textField.__dirty;

			case TILEMAP:
				var tilemap:Tilemap = cast displayObject;
				if (tilemap.__filters == null #if lime && renderer.__type == OPENGL
					&& !CacheBitmapMask.hasAlpha(tilemap, renderer) #end && tilemap.__cacheBitmap == null) return false;

			default:
		}

		#if lime
		if (displayObject.__isCacheBitmapRender) return false;
		var isMaskChanged = CacheBitmapMask.begin(displayObject, renderer);
		#if openfl_disable_cacheasbitmap
		return false;
		#end

		#if !(openfl_legacy_scale9grid && openfl_force_gl_cacheasbitmap_for_scale9grid)
		// Nothing is cached and nothing needs to be, as for most objects
		if (renderer.__type == OPENGL && displayObject.__cacheBitmap == null && !displayObject.cacheAsBitmap) return false;
		#end

		var colorTransform = ColorTransform.__pool.get();
		colorTransform.__copyFrom(displayObject.__worldColorTransform);
		if (renderer.__worldColorTransform != null) colorTransform.__combineInverse(renderer.__worldColorTransform);
		var updated = false;

		// With an offset, or a multiplier of more than 1, the alpha of a bitmap that is colored here can't be left for
		// when it is drawn
		var worldAlpha = displayObject.__worldAlpha;
		var alpha = renderer.__getAlpha(worldAlpha);

		if (displayObject.__filters != null && alpha > 1 && colorTransform.__isDefault(true))
		{
			// As in Flash, a picture with filters is not made more opaque by an alpha of more than 1 alone
			worldAlpha /= alpha;
			alpha = 1;
		}

		var hasAlphaTransform = colorTransform.alphaOffset != 0 || alpha > 1.0001;
		colorTransform.alphaMultiplier = hasAlphaTransform ? alpha : 1;

		// The renderers that draw 3D with affine transforms only draw a tilemap in 3D through its cache bitmap
		var in3D = displayObject.__renderTransform3D != null && renderer.__type != DOM;
		var tilemapIn3D = in3D && renderer.__type != OPENGL && displayObject.__drawableType == TILEMAP;

		// AIR 32 draws an object cached as a bitmap with 3D objects inside it, and no filters, as if it were
		// not cached: they are drawn in 3D, not in its plane or cut to its flat bounds. A stage with no 3D
		// object pays nothing more.
		var cacheAsBitmap = displayObject.cacheAsBitmap;
		var stage = displayObject.stage;

		if (cacheAsBitmap
			&& displayObject.__filters == null
			&& (stage == null || (stage.__transform3DObjects != null && stage.__transform3DObjects.length > 0))
			&& displayObject.__has3DDescendant())
		{
			cacheAsBitmap = false;
		}

		#if lime
		// As in AIR 32, a child with a blendShader blends with all that is behind the cached object too, which
		// is then drawn as if it were not cached
		if (cacheAsBitmap
			&& DisplayObject.__hasBlendModes
			&& displayObject.__filters == null
			&& renderer.__type == OPENGL
			&& displayObject.__hasBlendShaderDescendant())
		{
			cacheAsBitmap = false;
		}
		#end

		if (cacheAsBitmap
			|| tilemapIn3D
			|| (renderer.__type != OPENGL
				&& !colorTransform.__isDefault(false)
				&& (renderer.__type == DOM || !GraphicsTint.isSupported(displayObject)) #if (openfl_legacy_scale9grid && openfl_force_gl_cacheasbitmap_for_scale9grid)
					|| (renderer.__type == OPENGL && displayObject.scale9Grid != null) #end))
		{
			var rect:Rectangle = null;

			var needRender = (isMaskChanged
				|| displayObject.__cacheBitmap == null
				|| (displayObject.__renderDirty
					&& (force
						|| displayObject.__cacheBitmap != null
						|| (displayObject.__children != null && displayObject.__children.length > 0)))
				|| displayObject.opaqueBackground != displayObject.__cacheBitmapBackground);

			// What was drawn in hardware is in a texture only, so draw() on a BitmapData draws it again in software, and
			// the stage goes back to its own the next time
			if (renderer.__type == OPENGL)
			{
				if (displayObject.__isCacheBitmapForDraw) needRender = true;
				displayObject.__isCacheBitmapForDraw = false;
			}
			else if (displayObject.__cacheBitmapRenderer != null && displayObject.__cacheBitmapRenderer.__type == OPENGL)
			{
				needRender = true;
				displayObject.__isCacheBitmapForDraw = true;
			}

			var hasFilters = #if !openfl_disable_filters displayObject.__filters != null #else false #end;

			// As in Flash, the filters see the object in its own colors, and the color transform changes theirs as well.
			// In hardware the bitmap is drawn with it, and any other bitmap has the color transform in it.
			if (!needRender
				&& !(hasFilters && displayObject.__cacheBitmapRenderer != null && displayObject.__cacheBitmapRenderer.__type == OPENGL)
				&& !displayObject.__cacheBitmapColorTransform.__equals(colorTransform, false))
			{
				needRender = true;
			}

			var softwareDirty = needRender || (displayObject.__graphics != null && displayObject.__graphics.__softwareDirty);
			var hardwareDirty = needRender || (displayObject.__graphics != null && displayObject.__graphics.__hardwareDirty);

			var renderType = renderer.__type;

			if (softwareDirty || hardwareDirty)
			{
				#if !openfl_force_gl_cacheasbitmap
				if (renderType == OPENGL)
				{
					if (#if !openfl_disable_gl_cacheasbitmap __shouldCacheHardware(displayObject, null) == false #else true #end)
					{
						#if (js && html5)
						renderType = CANVAS;
						#else
						renderType = CAIRO;
						#end
					}
				}
				#end

				if (softwareDirty && (renderType == CANVAS || renderType == CAIRO)) needRender = true;
				if (hardwareDirty && renderType == OPENGL) needRender = true;
			}

			var updateTransform = (needRender || !displayObject.__cacheBitmap.__worldTransform.equals(displayObject.__worldTransform));
			if (!hasFilters)
			{
				// Only filter passes use these, so they go once the filters are removed
				displayObject.__disposeFilterBitmapData();
			}

			#if !openfl_enable_cacheasbitmap
			if (renderer.__type == DOM && !hasFilters)
			{
				return false;
			}
			#end

			var hasShaderFilter = false;
			if (hasFilters)
			{
				var affineChanged:Bool = !needRender && updateTransform
					&& __affineChanged(displayObject.__cacheBitmap.__worldTransform, displayObject.__worldTransform);

				for (filter in displayObject.__filters)
				{
					if (__isShaderFilter(filter))
					{
						hasShaderFilter = true;
						if (affineChanged) needRender = true;
					}
					if (filter.__renderDirty) needRender = true;
				}
			}

			if (displayObject.__cacheBitmapMatrix == null)
			{
				displayObject.__cacheBitmapMatrix = new Matrix();
			}

			var bitmapMatrix = (displayObject.__cacheAsBitmapMatrix != null ? displayObject.__cacheAsBitmapMatrix : __getCacheBitmapMatrix(displayObject));

			// Drawn in 3D, the object is rendered in its own space, at the scale the projection shows it, and
			// the bitmap is drawn as a plane, as Flash draws a 3D object with filters: they apply in its plane
			if (in3D)
			{
				if (displayObject.__cacheBitmapScale3D == null) displayObject.__cacheBitmapScale3D = new Matrix();
				var local = Rectangle.__pool.get();
				displayObject.__getFilterBounds(local, Matrix.__identity);
				displayObject.__getRenderScale3D(local, null, displayObject.__cacheBitmapScale3D);
				Rectangle.__pool.release(local);
				bitmapMatrix = displayObject.__cacheBitmapScale3D;
				updateTransform = true;
			}

			if (!needRender
				&& (bitmapMatrix.a != displayObject.__cacheBitmapMatrix.a
					|| bitmapMatrix.b != displayObject.__cacheBitmapMatrix.b
					|| bitmapMatrix.c != displayObject.__cacheBitmapMatrix.c
					|| bitmapMatrix.d != displayObject.__cacheBitmapMatrix.d))
			{
				needRender = true;
			}

			if (!needRender
				&& renderer.__type != OPENGL
				&& displayObject.__cacheBitmapData != null
				&& displayObject.__cacheBitmapData.image != null
				&& displayObject.__cacheBitmapData.image.version < displayObject.__cacheBitmapData.__textureVersion)
			{
				needRender = true;
			}

			// A scrollRect of this object or of a parent moves it without a change of its __worldTransform, also when
			// it is removed
			if (!needRender
				&& (displayObject.__scrollRect != null
					|| displayObject.__cacheBitmapPlace == null
					|| !displayObject.__cacheBitmapPlace.equals(displayObject.__renderTransform)))
			{
				updateTransform = true;
			}

			displayObject.__cacheBitmapMatrix.copyFrom(bitmapMatrix);
			displayObject.__cacheBitmapMatrix.tx = 0;
			displayObject.__cacheBitmapMatrix.ty = 0;

			// TODO: Handle dimensions better if object has a scrollRect?

			var bitmapWidth = 0, bitmapHeight = 0;
			var filterWidth = 0, filterHeight = 0;
			var areaWidth = 0, areaHeight = 0;
			var offsetX = 0., offsetY = 0.;

			#if (openfl_disable_hdpi || openfl_disable_hdpi_cacheasbitmap)
			var pixelRatio = 1;
			#else
			var pixelRatio = __pixelRatio;
			#end

			// How many pixels of the bitmap are one of a filter: BitmapData.draw() makes it with the pixels that it draws
			var filterRatio = (__cacheBitmapsAtDrawScale && !in3D && displayObject.__cacheAsBitmapMatrix == null) ? 1 : pixelRatio;

			if (!needRender && displayObject.__cacheBitmapPixelRatio != pixelRatio) needRender = true;
			displayObject.__cacheBitmapPixelRatio = pixelRatio;

			if (updateTransform || needRender)
			{
				rect = Rectangle.__pool.get();

				displayObject.__getFilterBounds(rect, displayObject.__cacheBitmapMatrix);

				filterWidth = rect.width > 0 ? Math.ceil((rect.width + 1) * pixelRatio) : 0;
				filterHeight = rect.height > 0 ? Math.ceil((rect.height + 1) * pixelRatio) : 0;

				offsetX = Math.floor(rect.x);
				offsetY = Math.floor(rect.y);
				areaWidth = Math.ceil((rect.right - offsetX) * pixelRatio);
				areaHeight = Math.ceil((rect.bottom - offsetY) * pixelRatio);

				// A shader is given the size of the whole texture, which has to be the size of what is drawn then
				if (hasShaderFilter
					&& displayObject.__cacheBitmapData != null
					&& (filterWidth != displayObject.__cacheBitmapData.width || filterHeight != displayObject.__cacheBitmapData.height))
				{
					displayObject.__disposeCacheBitmapData();
					needRender = true;
				}

				if (displayObject.__cacheBitmapData != null)
				{
					if (filterWidth > displayObject.__cacheBitmapData.width || filterHeight > displayObject.__cacheBitmapData.height)
					{
						bitmapWidth = Math.ceil(Math.max(filterWidth * 1.25, displayObject.__cacheBitmapData.width));
						bitmapHeight = Math.ceil(Math.max(filterHeight * 1.25, displayObject.__cacheBitmapData.height));
						needRender = true;
					}
					else
					{
						bitmapWidth = displayObject.__cacheBitmapData.width;
						bitmapHeight = displayObject.__cacheBitmapData.height;
					}
				}
				else
				{
					bitmapWidth = filterWidth;
					bitmapHeight = filterHeight;
				}
			}

			if (needRender)
			{
				updateTransform = true;
				displayObject.__cacheBitmapBackground = displayObject.opaqueBackground;

				if (filterWidth >= 0.5 && filterHeight >= 0.5)
				{
					var allowFramebuffer = (renderType == OPENGL);

					if (displayObject.__cacheBitmapData == null
						|| bitmapWidth > displayObject.__cacheBitmapData.width
						|| bitmapHeight > displayObject.__cacheBitmapData.height)
					{
						if (displayObject.__cacheBitmapData != null) displayObject.__cacheBitmapData.__disposeWithTexture();
						displayObject.__cacheBitmapData = new BitmapData(bitmapWidth, bitmapHeight, true, 0);

						if (displayObject.__cacheBitmap == null) displayObject.__cacheBitmap = new Bitmap();
						displayObject.__cacheBitmap.__bitmapData = displayObject.__cacheBitmapData;
						displayObject.__cacheBitmapRenderer = null;
					}
					else
					{
						#if lime
						// The texture is newer than the image if it was drawn in hardware until now. The image is drawn next,
						// and is uploaded only if it is newer then.
						var image = displayObject.__cacheBitmapData.image;
						if (!allowFramebuffer && image != null && image.version < displayObject.__cacheBitmapData.__textureVersion)
						{
							image.version = displayObject.__cacheBitmapData.__textureVersion;
						}
						#end

						displayObject.__cacheBitmapData.__fillRect(displayObject.__cacheBitmapData.rect, 0, allowFramebuffer);
					}
				}
				else
				{
					ColorTransform.__pool.release(colorTransform);
					if (updateTransform || needRender)
					{
						Rectangle.__pool.release(rect);
					}

					if (renderer.__type == DOM && displayObject.__cacheBitmap != null)
					{
						// Its element is on the page still
						var domRenderer:DOMRenderer = cast renderer;
						domRenderer.__renderDrawableClear(displayObject.__cacheBitmap);
					}

					displayObject.__cacheBitmap = null;
					displayObject.__disposeCacheBitmapData();
					displayObject.__cacheBitmapRenderer = null;

					return true;
				}
			}
			else
			{
				var currentCacheBitmapData = displayObject.__cacheBitmap.bitmapData;

				if (currentCacheBitmapData == displayObject.__cacheBitmapData2)
				{
					var previousMainBitmapData = displayObject.__cacheBitmapData;
					displayObject.__cacheBitmapData = currentCacheBitmapData;
					displayObject.__cacheBitmapData2 = previousMainBitmapData;
				}
				else if (currentCacheBitmapData == displayObject.__cacheBitmapData3)
				{
					var previousMainBitmapData = displayObject.__cacheBitmapData;
					displayObject.__cacheBitmapData = currentCacheBitmapData;
					displayObject.__cacheBitmapData3 = previousMainBitmapData;
				}
				else
				{
					displayObject.__cacheBitmapData = currentCacheBitmapData;
				}
			}

			if (updateTransform || needRender)
			{
				displayObject.__cacheBitmap.__worldTransform.copyFrom(displayObject.__worldTransform);
				if (displayObject.__cacheBitmapPlace == null) displayObject.__cacheBitmapPlace = new Matrix();
				displayObject.__cacheBitmapPlace.copyFrom(displayObject.__renderTransform);

				if (bitmapMatrix == displayObject.__renderTransform)
				{
					displayObject.__cacheBitmap.__renderTransform.identity();
					displayObject.__cacheBitmap.__renderTransform.scale(1 / pixelRatio, 1 / pixelRatio);
					displayObject.__cacheBitmap.__renderTransform.tx = displayObject.__renderTransform.tx + offsetX;
					displayObject.__cacheBitmap.__renderTransform.ty = displayObject.__renderTransform.ty + offsetY;
				}
				else
				{
					// from the cache's pixels back through the matrix it was made with, then to the object's place
					var inverse = Matrix.__pool.get();
					inverse.copyFrom(displayObject.__cacheBitmapMatrix);
					inverse.invert();
					displayObject.__cacheBitmap.__renderTransform.identity();
					displayObject.__cacheBitmap.__renderTransform.scale(1 / pixelRatio, 1 / pixelRatio);
					displayObject.__cacheBitmap.__renderTransform.translate(offsetX, offsetY);
					displayObject.__cacheBitmap.__renderTransform.concat(inverse);
					displayObject.__cacheBitmap.__renderTransform.concat(displayObject.__renderTransform);
					Matrix.__pool.release(inverse);
				}
			}

			if (in3D)
			{
				__updateCacheBitmap3D(displayObject, offsetX, offsetY, pixelRatio);
			}
			else
			{
				displayObject.__cacheBitmap.__renderTransform3D = null;
			}

			displayObject.__cacheBitmap.smoothing = renderer.__allowSmoothing;
			displayObject.__cacheBitmap.__renderable = displayObject.__renderable;
			displayObject.__cacheBitmap.__worldAlpha = hasAlphaTransform ? 1 / renderer.__worldAlpha : worldAlpha;
			displayObject.__cacheBitmap.__worldBlendMode = displayObject.__worldBlendMode;
			displayObject.__cacheBitmap.__worldShader = displayObject.__worldShader;
			// displayObject.__cacheBitmap.__scrollRect = displayObject.__scrollRect;
			// displayObject.__cacheBitmap.filters = displayObject.filters;

			// the cache bitmap should not take ownership of the mask, so take
			// advantage of the fact that clipping layers can be shared
			if (displayObject.__cacheBitmap.clippingLayer != displayObject.__mask)
			{
				displayObject.__cacheBitmap.clippingLayer = displayObject.__mask;
				if (displayObject.__mask != null) displayObject.__mask.__maskTarget = displayObject;
			}

			if (needRender)
			{
				#if lime
				if (displayObject.__cacheBitmapRenderer == null || renderType != displayObject.__cacheBitmapRenderer.__type)
				{
					if (renderType == OPENGL)
					{
						displayObject.__cacheBitmapRenderer = new OpenGLRenderer(cast(renderer, OpenGLRenderer).__context3D, displayObject.__cacheBitmapData);
					}
					else
					{
						if (displayObject.__cacheBitmapData.image == null)
						{
							if (displayObject.__cacheBitmapData != null) displayObject.__cacheBitmapData.__disposeWithTexture();
							displayObject.__cacheBitmapData = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
							displayObject.__cacheBitmap.__bitmapData = displayObject.__cacheBitmapData;
						}

						#if (js && html5)
						ImageCanvasUtil.convertToCanvas(displayObject.__cacheBitmapData.image);
						displayObject.__cacheBitmapRenderer = new CanvasRenderer(displayObject.__cacheBitmapData.image.buffer.__srcContext);
						#else
						displayObject.__cacheBitmapRenderer = new CairoRenderer(new Cairo(displayObject.__cacheBitmapData.getSurface()));
						#end
					}

					displayObject.__cacheBitmapRenderer.__worldTransform = new Matrix();
					displayObject.__cacheBitmapRenderer.__worldColorTransform = new ColorTransform();
				}
				#else
				return false;
				#end

				if (displayObject.__cacheBitmapColorTransform == null) displayObject.__cacheBitmapColorTransform = new ColorTransform();

				displayObject.__cacheBitmapRenderer.__stage = displayObject.stage;
				displayObject.__cacheBitmapRenderer.__cacheBitmapsAtDrawScale = renderer.__cacheBitmapsAtDrawScale;

				displayObject.__cacheBitmapRenderer.__allowSmoothing = renderer.__allowSmoothing;
				displayObject.__cacheBitmapRenderer.__setBlendMode(NORMAL);
				displayObject.__cacheBitmapRenderer.__worldAlpha = 1 / displayObject.__worldAlpha;

				// Without filters the object is drawn in its colors, or it would show the difference where fills overlap, unless
				// this renderer can't
				var isInOwnColors = hasFilters
					|| (displayObject.__cacheBitmapRenderer.__type != OPENGL && !GraphicsTint.isSupported(displayObject));

				var worldColorTransform:ColorTransform = null;
				if (isInOwnColors) worldColorTransform = displayObject.__cacheBitmapRenderer.__enterOwnColors(displayObject);

				if (in3D)
				{
					BitmapData.__updateTransformsInOwnSpace(displayObject);
				}

				displayObject.__cacheBitmapRenderer.__worldTransform.copyFrom(displayObject.__renderTransform);
				displayObject.__cacheBitmapRenderer.__worldTransform.invert();
				if (displayObject.__drawableType == TEXT_FIELD)
				{
					// the render transform of a text field includes the offset of its text bounds (set by SWF
					// text), which the cache bounds include as content: the inverse must not cancel it
					var textField:TextField = cast displayObject;
					displayObject.__cacheBitmapRenderer.__worldTransform.translate(textField.__offsetX, textField.__offsetY);
				}
				displayObject.__cacheBitmapRenderer.__worldTransform.concat(displayObject.__cacheBitmapMatrix);
				displayObject.__cacheBitmapRenderer.__worldTransform.tx -= offsetX;
				displayObject.__cacheBitmapRenderer.__worldTransform.ty -= offsetY;
				displayObject.__cacheBitmapRenderer.__worldTransform.scale(pixelRatio, pixelRatio);

				displayObject.__cacheBitmapRenderer.__pixelRatio = pixelRatio;

				if (!isInOwnColors)
				{
					// also without what this renderer leaves out
					if (renderer.__worldColorTransform != null)
					{
						displayObject.__cacheBitmapRenderer.__worldColorTransform.__copyFrom(renderer.__worldColorTransform);
					}
					else
					{
						displayObject.__cacheBitmapRenderer.__worldColorTransform.__identity();
					}

					// drawn with all of the color transform
					if (hasAlphaTransform) displayObject.__cacheBitmapRenderer.__worldAlpha = renderer.__worldAlpha;
				}

				displayObject.__isCacheBitmapRender = true;

				// The bitmap is blended with what is behind it, and nothing is behind the object in it
				var worldBlendMode = displayObject.__worldBlendMode;
				displayObject.__worldBlendMode = NORMAL;

				if (displayObject.__cacheBitmapRenderer.__type == OPENGL)
				{
					var parentRenderer:OpenGLRenderer = cast renderer;
					var childRenderer:OpenGLRenderer = cast displayObject.__cacheBitmapRenderer;

					var context = childRenderer.__context3D;

					var cacheRTT = context.__state.renderToTexture;
					var cacheRTTDepthStencil = context.__state.renderToTextureDepthStencil;
					var cacheRTTAntiAlias = context.__state.renderToTextureAntiAlias;
					var cacheRTTSurfaceSelector = context.__state.renderToTextureSurfaceSelector;

					// var cacheFramebuffer = context.__contextState.__currentGLFramebuffer;

					var cacheBlendMode = parentRenderer.__blendMode;
					parentRenderer.__suspendClipAndMask();
					childRenderer.__copyShader(parentRenderer);
					// childRenderer.__copyState (parentRenderer);

					displayObject.__cacheBitmapData.__setUVRect(context, 0, 0, filterWidth, filterHeight);
					childRenderer.__setRenderTarget(displayObject.__cacheBitmapData);
					if (displayObject.__cacheBitmapData.image != null)
						displayObject.__cacheBitmapData.__textureVersion = displayObject.__cacheBitmapData.image.version
						+ 1;

					displayObject.__cacheBitmapData.__drawGL(displayObject, childRenderer);
					CacheBitmapMask.apply(displayObject, childRenderer);

					if (hasFilters)
					{
						var needSecondBitmapData = true;
						var needCopyOfOriginal = false;

						for (filter in displayObject.__filters)
						{
							// if (filter.__needSecondBitmapData) {
							// 	needSecondBitmapData = true;
							// }
							if (filter.__preserveObject)
							{
								needCopyOfOriginal = true;
							}
						}

						var bitmap = displayObject.__cacheBitmapData;
						var bitmap2:BitmapData = null;
						var bitmap3:BitmapData = null;

						// if (needSecondBitmapData) {
						if (displayObject.__cacheBitmapData2 == null
							|| bitmapWidth > displayObject.__cacheBitmapData2.width
							|| bitmapHeight > displayObject.__cacheBitmapData2.height)
						{
							if (displayObject.__cacheBitmapData2 != null) displayObject.__cacheBitmapData2.__disposeWithTexture();
							displayObject.__cacheBitmapData2 = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
						}
						else
						{
							displayObject.__cacheBitmapData2.fillRect(displayObject.__cacheBitmapData2.rect, 0);
							if (displayObject.__cacheBitmapData2.image != null)
							{
								displayObject.__cacheBitmapData2.__textureVersion = displayObject.__cacheBitmapData2.image.version + 1;
							}
						}
						displayObject.__cacheBitmapData2.__setUVRect(context, 0, 0, filterWidth, filterHeight);
						bitmap2 = displayObject.__cacheBitmapData2;
						// } else {
						// 	bitmap2 = bitmapData;
						// }

						if (needCopyOfOriginal)
						{
							if (displayObject.__cacheBitmapData3 == null
								|| bitmapWidth > displayObject.__cacheBitmapData3.width
								|| bitmapHeight > displayObject.__cacheBitmapData3.height)
							{
								if (displayObject.__cacheBitmapData3 != null) displayObject.__cacheBitmapData3.__disposeWithTexture();
								displayObject.__cacheBitmapData3 = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
							}
							else
							{
								displayObject.__cacheBitmapData3.fillRect(displayObject.__cacheBitmapData3.rect, 0);
								if (displayObject.__cacheBitmapData3.image != null)
								{
									displayObject.__cacheBitmapData3.__textureVersion = displayObject.__cacheBitmapData3.image.version + 1;
								}
							}
							displayObject.__cacheBitmapData3.__setUVRect(context, 0, 0, filterWidth, filterHeight);
							bitmap3 = displayObject.__cacheBitmapData3;
						}
						else
						{
							if (displayObject.__cacheBitmapData3 != null) displayObject.__cacheBitmapData3.__disposeWithTexture();
							displayObject.__cacheBitmapData3 = null;
						}

						childRenderer.__setBlendMode(NORMAL);
						childRenderer.__worldAlpha = 1;
						childRenderer.__worldTransform.identity();
						childRenderer.__worldColorTransform.__identity();

						var shaderArea:Array<Float> = null;

						if (hasShaderFilter)
						{
							shaderArea = [0, 0, areaWidth, areaHeight];

							for (filter in displayObject.__filters)
							{
								shaderArea[0] += filter.__leftExtension * pixelRatio;
								shaderArea[1] += filter.__topExtension * pixelRatio;
							}

							childRenderer.__filterArea = shaderArea;
						}

						// var sourceRect = bitmap.rect;
						// if (__tempPoint == null) __tempPoint = new Point ();
						// var destPoint = __tempPoint;
						var shader:Shader;
						var cacheBitmap:BitmapData;
						var area = __getFilterArea(displayObject, filterWidth, filterHeight, pixelRatio);

						for (filter in displayObject.__filters)
						{
							filter.__filledRect = area;
							filter.__pixelRatio = filterRatio;

							if (filter.__preserveObject)
							{
								childRenderer.__setRenderTarget(bitmap3);
								childRenderer.__renderFilterPass(bitmap, childRenderer.__defaultDisplayShader, filter.__smooth);
							}

							for (i in 0...filter.__numShaderPasses)
							{
								shader = filter.__initShader(childRenderer, i, filter.__preserveObject ? bitmap3 : null);
								childRenderer.__setBlendMode(filter.__shaderBlendMode);
								childRenderer.__setRenderTarget(bitmap2);
								childRenderer.__renderFilterPass(bitmap, shader, filter.__smooth);

								cacheBitmap = bitmap;
								bitmap = bitmap2;
								bitmap2 = cacheBitmap;
							}

							filter.__filledRect = null;
							filter.__pixelRatio = 1;
							__extendFilterArea(area, filter, pixelRatio);
							filter.__renderDirty = false;

							if (shaderArea != null)
							{
								// What this one adds at the left and the top belongs to the picture of the next
								shaderArea[0] -= filter.__leftExtension * pixelRatio;
								shaderArea[1] -= filter.__topExtension * pixelRatio;
							}
						}

						if (displayObject.__cacheBitmapData != bitmap)
						{
							cacheBitmap = displayObject.__cacheBitmapData;
							displayObject.__cacheBitmapData = bitmap;
							displayObject.__cacheBitmapData2 = cacheBitmap;
						}

						displayObject.__cacheBitmap.__bitmapData = displayObject.__cacheBitmapData;
					}

					// The cache renderer has set the blend factors of the context they share, so they are set again,
					// also when the blend mode is the same as before
					parentRenderer.__blendMode = null;
					parentRenderer.__setBlendMode(cacheBlendMode != null ? cacheBlendMode : NORMAL);
					parentRenderer.__copyShader(childRenderer);

					if (cacheRTT != null)
					{
						context.setRenderToTexture(cacheRTT, cacheRTTDepthStencil, cacheRTTAntiAlias, cacheRTTSurfaceSelector);
					}
					else
					{
						context.setRenderToBackBuffer();
					}

					// context.__bindGLFramebuffer (cacheFramebuffer);

					// parentRenderer.__restoreState (childRenderer);
					parentRenderer.__resumeClipAndMask(childRenderer);
					parentRenderer.setViewport();

					displayObject.__cacheBitmapColorTransform.__copyFrom(colorTransform);
				}
				else
				{
					#if (js && html5)
					displayObject.__cacheBitmapData.__drawCanvas(displayObject, cast displayObject.__cacheBitmapRenderer);
					#else
					displayObject.__cacheBitmapData.__drawCairo(displayObject, cast displayObject.__cacheBitmapRenderer);
					#end
					CacheBitmapMask.apply(displayObject, displayObject.__cacheBitmapRenderer);

					if (hasFilters)
					{
						var needSecondBitmapData = false;
						var needCopyOfOriginal = false;

						for (filter in displayObject.__filters)
						{
							if (filter.__needSecondBitmapData)
							{
								needSecondBitmapData = true;
							}
							if (filter.__preserveObject && !filter.__drawsObject)
							{
								needCopyOfOriginal = true;
							}
						}

						var bitmap = displayObject.__cacheBitmapData;
						var bitmap2:BitmapData = null;
						var bitmap3:BitmapData = null;

						if (needSecondBitmapData)
						{
							if (displayObject.__cacheBitmapData2 == null
								|| displayObject.__cacheBitmapData2.image == null
								|| bitmapWidth > displayObject.__cacheBitmapData2.width
								|| bitmapHeight > displayObject.__cacheBitmapData2.height)
							{
								if (displayObject.__cacheBitmapData2 != null) displayObject.__cacheBitmapData2.__disposeWithTexture();
								displayObject.__cacheBitmapData2 = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
							}
							else
							{
								displayObject.__cacheBitmapData2.fillRect(displayObject.__cacheBitmapData2.rect, 0);
							}
							bitmap2 = displayObject.__cacheBitmapData2;
						}
						else
						{
							if (displayObject.__cacheBitmapData2 != null) displayObject.__cacheBitmapData2.__disposeWithTexture();
							displayObject.__cacheBitmapData2 = null;
							bitmap2 = bitmap;
						}

						if (needCopyOfOriginal)
						{
							if (displayObject.__cacheBitmapData3 == null
								|| displayObject.__cacheBitmapData3.image == null
								|| bitmapWidth > displayObject.__cacheBitmapData3.width
								|| bitmapHeight > displayObject.__cacheBitmapData3.height)
							{
								if (displayObject.__cacheBitmapData3 != null) displayObject.__cacheBitmapData3.__disposeWithTexture();
								displayObject.__cacheBitmapData3 = new BitmapData(bitmapWidth, bitmapHeight, true, 0);
							}
							else
							{
								displayObject.__cacheBitmapData3.fillRect(displayObject.__cacheBitmapData3.rect, 0);
							}
							bitmap3 = displayObject.__cacheBitmapData3;
						}
						else
						{
							if (displayObject.__cacheBitmapData3 != null) displayObject.__cacheBitmapData3.__disposeWithTexture();
							displayObject.__cacheBitmapData3 = null;
						}

						if (displayObject.__tempPoint == null) displayObject.__tempPoint = new Point();
						var destPoint = displayObject.__tempPoint;
						var cacheBitmap:BitmapData;
						var lastBitmap:BitmapData;
						var area = __getFilterArea(displayObject, filterWidth, filterHeight, pixelRatio);

						for (filter in displayObject.__filters)
						{
							if (filter.__preserveObject && !filter.__drawsObject)
							{
								bitmap3.copyPixels(bitmap, bitmap.rect, destPoint);
							}

							filter.__filledRect = area;
							filter.__pixelRatio = filterRatio;
							lastBitmap = filter.__applyFilter(bitmap2, bitmap, bitmap.rect, destPoint);
							filter.__filledRect = null;
							filter.__pixelRatio = 1;
							__extendFilterArea(area, filter, pixelRatio);

							if (filter.__preserveObject && !filter.__drawsObject)
							{
								// the color transform applies to all of it, filters included, and is applied below
								lastBitmap.draw(bitmap3);
							}
							filter.__renderDirty = false;

							if (needSecondBitmapData && lastBitmap == bitmap2)
							{
								cacheBitmap = bitmap;
								bitmap = bitmap2;
								bitmap2 = cacheBitmap;
							}
						}

						if (displayObject.__cacheBitmapData != bitmap)
						{
							// TODO: Fix issue with swapping __cacheBitmap.__bitmapData
							// __cacheBitmapData.copyPixels (bitmap, bitmap.rect, destPoint);

							// Adding __cacheBitmapRenderer = null; makes this work
							cacheBitmap = displayObject.__cacheBitmapData;
							displayObject.__cacheBitmapData = bitmap;
							displayObject.__cacheBitmapData2 = cacheBitmap;
							displayObject.__cacheBitmap.__bitmapData = displayObject.__cacheBitmapData;
							displayObject.__cacheBitmapRenderer = null;
						}

						displayObject.__cacheBitmap.__imageVersion = displayObject.__cacheBitmapData.__textureVersion;
					}

					displayObject.__cacheBitmapColorTransform.__copyFrom(colorTransform);

					if (isInOwnColors && !colorTransform.__isDefault(false))
					{
						displayObject.__cacheBitmapData.colorTransform(displayObject.__cacheBitmapData.rect, displayObject.__cacheBitmapColorTransform);
					}
				}

				displayObject.__isCacheBitmapRender = false;
				displayObject.__worldBlendMode = worldBlendMode;
				if (isInOwnColors) __leaveOwnColors(displayObject, worldColorTransform);

				if (in3D)
				{
					// Back to the transforms it is drawn with
					displayObject.__update(false, true);
				}
			}

			if (hasFilters && displayObject.__cacheBitmapRenderer != null && displayObject.__cacheBitmapRenderer.__type == OPENGL)
			{
				displayObject.__cacheBitmap.__worldAlpha = worldAlpha;
				displayObject.__cacheBitmap.__worldColorTransform.__copyFrom(displayObject.__worldColorTransform);
			}
			else
			{
				displayObject.__cacheBitmap.__worldColorTransform.__identity();

				if (renderer.__type == OPENGL && renderer.__worldColorTransform != null)
				{
					// What this renderer leaves out was left out already
					displayObject.__cacheBitmap.__worldColorTransform.__copyFrom(renderer.__worldColorTransform);
					displayObject.__cacheBitmap.__worldColorTransform.__invert();
				}
			}

			if (updateTransform || needRender)
			{
				Rectangle.__pool.release(rect);
			}

			updated = updateTransform;
		}
		else if (displayObject.__cacheBitmap != null)
		{
			if (renderer.__type == DOM)
			{
				var domRenderer:DOMRenderer = cast renderer;
				domRenderer.__renderDrawableClear(displayObject.__cacheBitmap);
			}

			displayObject.__cacheBitmap = null;
			displayObject.__disposeCacheBitmapData();
			displayObject.__cacheBitmapColorTransform = null;
			displayObject.__cacheBitmapRenderer = null;

			updated = true;
		}

		ColorTransform.__pool.release(colorTransform);

		if (updated && displayObject.__drawableType == TEXT_FIELD)
		{
			var textField:TextField = cast displayObject;
			if (textField.__cacheBitmap != null)
			{
				// The bitmap has the offset of the text in it, and so has the place of the text field, scaled and
				// rotated with it
				var renderTransform = textField.__renderTransform;
				textField.__cacheBitmap.__renderTransform.tx -= textField.__offsetX * renderTransform.a + textField.__offsetY * renderTransform.c;
				textField.__cacheBitmap.__renderTransform.ty -= textField.__offsetX * renderTransform.b + textField.__offsetY * renderTransform.d;
			}
		}

		CacheBitmapMask.end(displayObject, renderer);

		return updated;
		#else
		return false;
		#end
	}

	@:noCompletion private inline function __affineChanged(a:Matrix, b:Matrix, eps = 1e-4):Bool
	{
		return (Math.abs(a.a - b.a) > eps) || (Math.abs(a.b - b.b) > eps) || (Math.abs(a.c - b.c) > eps) || (Math.abs(a.d - b.d) > eps);
	}

	#if (haxe_ver >= 4.2)
	@:noCompletion private inline function __isShaderFilter(f:Dynamic):Bool
		return Std.isOfType(f, ShaderFilter);
	#else
	@:noCompletion private inline function __isShaderFilter(f:Dynamic):Bool
		return Std.is(f, ShaderFilter);
	#end
}
#else
typedef DisplayObjectRenderer = Dynamic;
#end

package openfl.display._internal;

#if !flash
import openfl.display.CanvasRenderer;
import openfl.display.DisplayObject;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
import lime.math.ARGB;
#end

@:access(openfl.display.DisplayObject)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class CanvasDisplayObject
{
	public static inline function render(displayObject:DisplayObject, renderer:CanvasRenderer):Void
	{
		#if (js && html5)
		if (displayObject.opaqueBackground == null && displayObject.__graphics == null) return;
		if (!displayObject.__renderable || !displayObject.__hasWorldAlpha()) return;

		if (displayObject.opaqueBackground != null)
		{
			renderer.__setBlendMode(NORMAL);
			renderer.__pushMaskObject(displayObject);

			var context = renderer.context;

			if (displayObject.__renderTransform3D != null)
			{
				// In 3D, as AIR 32 draws it: the box of the content, in its plane
				var rect = Rectangle.__pool.get();
				displayObject.__getBounds(rect, Matrix.__identity);
				renderer.__fillRect3D(displayObject, rect, displayObject.opaqueBackground);
				Rectangle.__pool.release(rect);
			}
			else
			{
				#if lime
				var transform = Matrix.__pool.get();

				if (renderer.__getBackgroundTransform(displayObject, transform))
				{
					var color:ARGB = (displayObject.opaqueBackground : ARGB);
					context.setTransform(transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty);
					context.globalAlpha = 1;
					context.fillStyle = 'rgb(${color.r},${color.g},${color.b})';
					context.fillRect(0, 0, 1, 1);
				}

				Matrix.__pool.release(transform);
				#end
			}

			renderer.__popMaskObject(displayObject);
		}

		if (displayObject.__graphics != null)
		{
			CanvasShape.render(displayObject, renderer);
		}
		#end
	}

	public static function renderDrawable(displayObject:DisplayObject, renderer:CanvasRenderer):Void
	{
		if (displayObject.mask == null || (displayObject.mask.width > 0 && displayObject.mask.height > 0))
		{
			renderer.__updateCacheBitmap(displayObject, /*!__worldColorTransform.__isDefault ()*/ false);

			if (displayObject.__cacheBitmap != null && !displayObject.__isCacheBitmapRender)
			{
				CanvasBitmap.render(displayObject.__cacheBitmap, renderer);
			}
			else
			{
				CanvasDisplayObject.render(displayObject, renderer);
			}
		}

		renderer.__renderEvent(displayObject);
	}

	public static function renderDrawableMask(displayObject:DisplayObject, renderer:CanvasRenderer):Void
	{
		if (displayObject.__graphics != null)
		{
			CanvasGraphics.renderMask(displayObject.__graphics, renderer);
		}
	}
}
#end

package openfl.display._internal;

#if !flash
import openfl.display.Bitmap;
import openfl.display.CanvasRenderer;
import openfl.display.PixelSnapping;
import openfl.geom.Matrix;
#if lime
import lime._internal.graphics.ImageCanvasUtil; // TODO

#end
@:access(openfl.display.Bitmap)
@:access(openfl.display.BitmapData)
@:access(openfl.geom.Matrix)
@SuppressWarnings("checkstyle:FieldDocComment")
class CanvasBitmap
{
	// `pixelSnapping` is left out for what `cacheAsBitmap` and filters keep
	public static inline function render(bitmap:Bitmap, renderer:CanvasRenderer, pixelSnapping:PixelSnapping = null):Void
	{
		#if (js && html5 && lime)
		if (!bitmap.__renderable) return;

		var alpha = renderer.__getAlpha(bitmap.__worldAlpha);

		if (alpha > 0 && bitmap.__bitmapData != null && bitmap.__bitmapData.__isValid && bitmap.__bitmapData.readable)
		{
			var context = renderer.context;

			// In 2D the scrollRect is the part of the image drawn; in 3D it clips
			var in3D = bitmap.__renderTransform3D != null;
			renderer.__setBlendMode(bitmap.__worldBlendMode);
			renderer.__pushMaskObject(bitmap, in3D);

			ImageCanvasUtil.convertToCanvas(bitmap.__bitmapData.image);

			if (in3D)
			{
				renderer.__renderImage3D(bitmap, bitmap.__bitmapData.image.src, bitmap.__bitmapData.image.width, bitmap.__bitmapData.image.height,
					Matrix.__identity, alpha, renderer.__allowSmoothing && bitmap.smoothing);
			}
			else
			{
				context.globalAlpha = alpha;
				var scrollRect = bitmap.__scrollRect;

				renderer.__setTransform(bitmap.__renderTransform, context, pixelSnapping);

				if (!renderer.__allowSmoothing || !bitmap.smoothing)
				{
					context.imageSmoothingEnabled = false;
				}

				if (scrollRect == null)
				{
					context.drawImage(bitmap.__bitmapData.image.src, 0, 0, bitmap.__bitmapData.image.width, bitmap.__bitmapData.image.height);
				}
				else
				{
					context.drawImage(bitmap.__bitmapData.image.src, scrollRect.x, scrollRect.y, scrollRect.width, scrollRect.height, scrollRect.x,
						scrollRect.y, scrollRect.width, scrollRect.height);
				}

				if (!renderer.__allowSmoothing || !bitmap.smoothing)
				{
					context.imageSmoothingEnabled = true;
				}
			}

			renderer.__popMaskObject(bitmap, in3D);
		}
		#end
	}

	public static function renderDrawable(bitmap:Bitmap, renderer:CanvasRenderer):Void
	{
		renderer.__updateCacheBitmap(bitmap, /*!__worldColorTransform.__isDefault ()*/ false);

		if (bitmap.__bitmapData != null && bitmap.__bitmapData.image != null)
		{
			bitmap.__imageVersion = bitmap.__bitmapData.image.version;
		}

		if (bitmap.__cacheBitmap != null && !bitmap.__isCacheBitmapRender)
		{
			CanvasBitmap.render(bitmap.__cacheBitmap, renderer);
		}
		else
		{
			CanvasDisplayObject.render(bitmap, renderer);
			CanvasBitmap.render(bitmap, renderer, bitmap.pixelSnapping);
		}

		renderer.__renderEvent(bitmap);
	}

	public static function renderDrawableMask(bitmap:Bitmap, renderer:CanvasRenderer):Void
	{
		if (bitmap.__bitmapData != null) renderer.context.rect(0, 0, bitmap.__bitmapData.width, bitmap.__bitmapData.height);
	}
}
#end

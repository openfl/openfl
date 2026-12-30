package openfl.display._internal;

#if !flash
import openfl.display._internal.CanvasGraphics;
import openfl.display.DisplayObject;
import openfl.display.DOMRenderer;
import openfl.geom.Matrix;

@:access(openfl.display.DisplayObject)
@:access(openfl.display.Graphics)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class DOMShape
{
	public static function clear(shape:DisplayObject, renderer:DOMRenderer):Void
	{
		#if (js && html5)
		if (shape.__canvas != null)
		{
			renderer.element.removeChild(shape.__canvas);
			shape.__canvas = null;
			shape.__style = null;
		}
		#end
	}

	public static inline function render(shape:DisplayObject, renderer:DOMRenderer):Void
	{
		#if (js && html5)
		var graphics = shape.__graphics;

		if (shape.stage != null && shape.__worldVisible && shape.__renderable && graphics != null)
		{
			// Drawn in 3D, the content is rasterized in its own space and drawn as a plane
			var in3D = shape.__renderTransform3D != null;
			graphics.__renderIn3D = in3D;
			// its canvas is the one on the page, which BitmapData.draw() may have left in other colors
			GraphicsTint.clear(graphics);
			CanvasGraphics.render(graphics, renderer.__canvasRenderer);
			graphics.__renderIn3D = false;

			if (graphics.__softwareDirty || shape.__worldAlphaChanged || (shape.__canvas != graphics.__canvas))
			{
				if (graphics.__canvas != null)
				{
					if (shape.__canvas != graphics.__canvas)
					{
						if (shape.__canvas != null)
						{
							renderer.element.removeChild(shape.__canvas);
						}

						shape.__canvas = graphics.__canvas;
						shape.__context = graphics.__context;

						renderer.__initializeElement(shape, shape.__canvas);
					}
				}
				else
				{
					clear(shape, renderer);
				}
			}

			if (shape.__canvas != null)
			{
				renderer.__pushMaskObject(shape);

				var cacheTransform = shape.__renderTransform;
				shape.__renderTransform = graphics.__worldTransform;

				if (graphics.__transformDirty)
				{
					graphics.__transformDirty = false;
					shape.__renderTransformChanged = true;
				}

				if (in3D)
				{
					// The canvas is in the shape's space at the scale it was rasterized at; its clip is the
					// clip of the shape's space, which its flat transform takes to the stage's
					var transform = Matrix.__pool.get();
					transform.copyFrom(graphics.__worldTransform);
					transform.scale(1 / graphics.__renderScale3D.a, 1 / graphics.__renderScale3D.d);
					var clipTransform = Matrix.__pool.get();
					clipTransform.copyFrom(transform);
					clipTransform.concat(cacheTransform);
					shape.__renderTransform = clipTransform;
					renderer.__updateClip(shape);
					shape.__renderTransform = cacheTransform;
					renderer.__applyStyle(shape, true, true, true, transform);
					Matrix.__pool.release(clipTransform);
					Matrix.__pool.release(transform);
				}
				else
				{
					renderer.__updateClip(shape);
					renderer.__applyStyle(shape, true, true, true);
				}

				shape.__renderTransform = cacheTransform;

				renderer.__popMaskObject(shape);
			}
		}
		else
		{
			clear(shape, renderer);
		}
		#end
	}
}
#end

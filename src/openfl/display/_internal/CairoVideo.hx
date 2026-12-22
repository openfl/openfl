package openfl.display._internal;

#if !flash
import openfl.display.CairoRenderer;
import openfl.geom.Matrix;
import openfl.media.Video;
#if lime
import lime.graphics.cairo.CairoFilter;
import lime.graphics.cairo.CairoPattern;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
@:access(openfl.geom.Matrix)
@:access(openfl.media.Video)
@SuppressWarnings("checkstyle:FieldDocComment")
class CairoVideo
{
	public static function render(video:Video, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		if (!video.__renderable) return;

		var alpha = renderer.__getAlpha(video.__worldAlpha);
		var bitmapData = video.__getBitmapData();
		if (alpha <= 0 || bitmapData == null) return;

		var cairo = renderer.cairo;
		var surface = bitmapData.getSurface();
		var smooth = renderer.__allowSmoothing && video.smoothing;

		// The picture fills the size of the Video object, whatever its own is
		var matrix = Matrix.__pool.get();
		matrix.setTo(video.__width / bitmapData.width, 0, 0, video.__height / bitmapData.height, 0, 0);

		renderer.__setBlendMode(video.__worldBlendMode);
		renderer.__pushMaskObject(video);

		if (video.__renderTransform3D != null)
		{
			renderer.__renderSurface3D(video, surface, bitmapData.width, bitmapData.height, matrix, alpha, smooth);
		}
		else
		{
			matrix.concat(video.__renderTransform);
			renderer.applyMatrix(matrix, cairo);

			var pattern = CairoPattern.createForSurface(surface);
			pattern.filter = smooth ? CairoFilter.GOOD : CairoFilter.NEAREST;
			cairo.source = pattern;

			if (alpha == 1)
			{
				cairo.paint();
			}
			else
			{
				cairo.paintWithAlpha(alpha);
			}
		}

		renderer.__popMaskObject(video);
		renderer.__setBlendMode(NORMAL);
		Matrix.__pool.release(matrix);
		#end
	}

	public static function renderDrawable(video:Video, renderer:CairoRenderer):Void
	{
		render(video, renderer);
		renderer.__renderEvent(video);
	}

	public static function renderDrawableMask(video:Video, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		renderer.cairo.rectangle(0, 0, video.__width, video.__height);
		#end
	}
}
#end

package openfl.display._internal;

#if !flash
#if lime
import lime.graphics.cairo.CairoExtend;
import lime.graphics.cairo.CairoFilter;
import lime.graphics.cairo.CairoPattern;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.BitmapData)
class CairoBitmapData
{
	public static inline function renderDrawable(bitmapData:BitmapData, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		// a bitmap that is not readable may still give a surface to draw it from
		if (!bitmapData.readable && bitmapData.getSurface() == null) return;

		var cairo = renderer.cairo;

		renderer.__setBlendMode(NORMAL);

		renderer.applyMatrix(bitmapData.__renderTransform, cairo);

		var surface = bitmapData.getSurface();

		if (surface != null)
		{
			var pattern = CairoPattern.createForSurface(surface);

			if (!renderer.__allowSmoothing || cairo.antialias == NONE)
			{
				pattern.filter = CairoFilter.NEAREST;
			}
			else
			{
				pattern.filter = CairoFilter.GOOD;
			}

			// a smooth pattern would fade out at its edges
			pattern.extend = CairoExtend.PAD;

			cairo.source = pattern;

			cairo.save();
			cairo.newPath();
			cairo.rectangle(0, 0, bitmapData.width, bitmapData.height);
			cairo.clip();
			cairo.paint();
			cairo.restore();
		}
		#end
	}

	public static inline function renderDrawableMask(tilemap:Tilemap, renderer:CairoRenderer):Void {}
}
#end

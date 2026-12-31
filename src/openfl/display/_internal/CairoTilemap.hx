package openfl.display._internal;

#if !flash
import openfl.display._internal.TileTints.TileTint;
import openfl.display.BitmapData;
import openfl.display.BlendMode;
import openfl.display.CairoRenderer;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.display.Tileset.TileData;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if lime
import lime.graphics.cairo.CairoFilter;
import lime.graphics.cairo.CairoPattern;
import lime.graphics.cairo.CairoSurface;
import lime.math.Matrix3;
#end

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.graphics.ImageBuffer)
@:access(openfl.display.BitmapData)
@:access(openfl.display.Tile)
@:access(openfl.display.TileContainer)
@:access(openfl.display.Tilemap)
@:access(openfl.display.Tileset)
@:access(openfl.geom.ColorTransform)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@SuppressWarnings("checkstyle:FieldDocComment")
class CairoTilemap
{
	public static function render(tilemap:Tilemap, renderer:CairoRenderer):Void
	{
		if (!tilemap.__renderable || tilemap.__group.__tiles.length == 0) return;

		var alpha = renderer.__getAlpha(tilemap.__worldAlpha);
		if (alpha <= 0) return;

		renderer.__setBlendMode(tilemap.__worldBlendMode);
		renderer.__pushMaskObject(tilemap);

		var rect = Rectangle.__pool.get();
		rect.setTo(0, 0, tilemap.__width, tilemap.__height);
		renderer.__pushMaskRect(rect, tilemap.__renderTransform);

		renderTileContainer(tilemap.__group, renderer, tilemap.__renderTransform, tilemap.__tileset, (renderer.__allowSmoothing && tilemap.smoothing),
			tilemap.tileAlphaEnabled, alpha, tilemap.tileColorTransformEnabled, null,
			tilemap.tileBlendModeEnabled, tilemap.__worldBlendMode, null, null, null, rect,
			#if lime new Matrix3() #else null #end);

		renderer.__popMaskRect();
		renderer.__popMaskObject(tilemap);

		Rectangle.__pool.release(rect);
	}

	@SuppressWarnings("checkstyle:Dynamic")
	private static function renderTileContainer(group:TileContainer, renderer:CairoRenderer, parentTransform:Matrix, defaultTileset:Tileset, smooth:Bool,
			alphaEnabled:Bool, worldAlpha:Float, colorTransformEnabled:Bool, defaultColorTransform:ColorTransform,
			blendModeEnabled:Bool, defaultBlendMode:BlendMode, cacheBitmapData:BitmapData,
			surface:#if lime CairoSurface #else Dynamic #end, pattern:#if lime CairoPattern #else Dynamic #end, rect:Rectangle,
			matrix:#if lime Matrix3 #else Dynamic #end):Void
	{
		#if lime
		var cairo = renderer.cairo;

		var tileTransform = Matrix.__pool.get();

		var tiles = group.__tiles;

		var tileset:Tileset;
		var alpha:Float;
		var visible:Bool;
		var tileColorTransform:ColorTransform;
		var colorTransform:ColorTransform = null;
		var combinedColorTransform:ColorTransform = null;
		var tint:TileTint;
		var sourceX:Float;
		var sourceY:Float;
		var blendMode:BlendMode = null;
		var id:Int;
		var tileData:TileData;
		var tileRect:Rectangle;
		var bitmapData:BitmapData;

		for (tile in tiles)
		{
			tileTransform.setTo(1, 0, 0, 1, -tile.originX, -tile.originY);
			tileTransform.concat(tile.matrix);
			tileTransform.concat(parentTransform);

			tileset = tile.tileset != null ? tile.tileset : defaultTileset;

			alpha = tile.alpha * worldAlpha;
			visible = tile.visible;
			if (!visible || alpha <= 0) continue;

			// this is about the tiles: the Tilemap keeps its own
			if (!alphaEnabled) alpha = worldAlpha;

			if (colorTransformEnabled)
			{
				colorTransform = defaultColorTransform;
				tileColorTransform = tile.colorTransform;

				if (tileColorTransform != null && !tileColorTransform.__isDefault(false))
				{
					if (defaultColorTransform == null)
					{
						colorTransform = tileColorTransform;
					}
					else
					{
						// One for each container, as it is the default of the containers in this one
						if (combinedColorTransform == null) combinedColorTransform = ColorTransform.__pool.get();
						TileTints.combine(combinedColorTransform, defaultColorTransform, tileColorTransform);
						colorTransform = combinedColorTransform;
					}
				}
			}

			if (blendModeEnabled)
			{
				blendMode = (tile.__blendMode != null) ? tile.__blendMode : defaultBlendMode;
			}

			if (tile.__length > 0)
			{
				renderTileContainer(cast tile, renderer, tileTransform, tileset, smooth, alphaEnabled, alpha, colorTransformEnabled, colorTransform,
					blendModeEnabled, blendMode, cacheBitmapData,
					surface, pattern, rect, matrix);
			}
			else
			{
				if (tileset == null) continue;

				id = tile.id;

				if (id == -1)
				{
					tileRect = tile.__rect;
					if (tileRect == null || tileRect.width <= 0 || tileRect.height <= 0) continue;
				}
				else
				{
					tileData = tileset.__data[id];
					if (tileData == null) continue;

					rect.setTo(tileData.x, tileData.y, tileData.width, tileData.height);
					tileRect = rect;
				}

				bitmapData = tileset.__bitmapData;
				if (bitmapData == null || bitmapData.image == null) continue;

				sourceX = tileRect.x;
				sourceY = tileRect.y;

				if (colorTransform != null)
				{
					alpha = TileTints.getAlpha(colorTransform, alpha);
					if (alpha <= 0) continue;

					tint = TileTints.get(bitmapData, tileRect, colorTransform, alpha);
					if (alpha > 1) alpha = 1;

					if (tint != null)
					{
						bitmapData = tint.bitmapData;
						sourceX -= tint.x;
						sourceY -= tint.y;
					}
				}

				if (bitmapData != cacheBitmapData)
				{
					surface = bitmapData.getSurface();
					pattern = CairoPattern.createForSurface(surface);
					pattern.filter = smooth ? CairoFilter.GOOD : CairoFilter.NEAREST;

					cairo.source = pattern;
					cacheBitmapData = bitmapData;
				}

				if (blendModeEnabled)
				{
					renderer.__setBlendMode(blendMode);
				}

				renderer.applyMatrix(tileTransform, cairo);

				matrix.tx = sourceX;
				matrix.ty = sourceY;
				pattern.matrix = matrix;
				cairo.source = pattern;

				cairo.save();

				cairo.newPath();
				cairo.rectangle(0, 0, tileRect.width, tileRect.height);
				cairo.clip();

				if (alpha == 1)
				{
					cairo.paint();
				}
				else
				{
					cairo.paintWithAlpha(alpha);
				}

				cairo.restore();
			}
		}

		if (combinedColorTransform != null) ColorTransform.__pool.release(combinedColorTransform);
		Matrix.__pool.release(tileTransform);
		#end
	}

	public static inline function renderDrawable(tilemap:Tilemap, renderer:CairoRenderer):Void
	{
		#if lime_cairo
		renderer.__updateCacheBitmap(tilemap, /*!__worldColorTransform.__isDefault ()*/ false);

		if (tilemap.__cacheBitmap != null && !tilemap.__isCacheBitmapRender)
		{
			CairoBitmap.render(tilemap.__cacheBitmap, renderer);
		}
		else
		{
			CairoDisplayObject.render(tilemap, renderer);
			CairoTilemap.render(tilemap, renderer);
		}

		renderer.__renderEvent(tilemap);
		#end
	}

	public static inline function renderDrawableMask(tilemap:Tilemap, renderer:CairoRenderer):Void {}
}
#end

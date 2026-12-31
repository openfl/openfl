package scenes;

import openfl.geom.ColorTransform;
#if flash
import openfl.display.Bitmap;
#else
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
#end

/**
	Color transforms of the tiles of a Tilemap. Flash has none, so AIR draws bitmaps instead that look as the tiles have to.
**/
class TileColorTransforms extends Cells
{
	public function new()
	{
		super(3, 2);

		var transforms = [
			new ColorTransform(0.5, 1, 1, 1, 100, 0, 0, 0),
			new ColorTransform(1, 1, 0, 0.6, 0, 0, 120, 0),
			new ColorTransform(-1, -1, -1, 1, 255, 255, 255, 0),
			new ColorTransform(1, 0.4, 0.4, 1),
			new ColorTransform(0, 0, 0, 1, 0x40, 0x80, 0xC0, 0),
			new ColorTransform(1, 1, 1, 0.3)
		];

		#if !flash
		var tileset = new Tileset(Photo.create(48, 56));
		tileset.addRect(tileset.bitmapData.rect);
		var tilemap = new Tilemap(Scenes.WIDTH, Scenes.HEIGHT, tileset, false);
		addChild(tilemap);
		#end

		for (i in 0...transforms.length)
		{
			var x = 10 + (i % 3) * 66;
			var y = 10 + Std.int(i / 3) * 74;
			#if flash
			var bitmap = new Bitmap(Photo.create(48, 56));
			bitmap.x = x;
			bitmap.y = y;
			bitmap.transform.colorTransform = transforms[i];
			addChild(bitmap);
			#else
			var tile = new Tile(0, x, y);
			tile.colorTransform = transforms[i];
			tilemap.addTile(tile);
			#end
		}
	}
}

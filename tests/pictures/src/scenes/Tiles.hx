package scenes;

import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
#if flash
import openfl.display.Bitmap;
import openfl.display.PixelSnapping;
import openfl.geom.Point;
#else
import openfl.display.Tile;
import openfl.display.Tilemap;
import openfl.display.Tileset;
#end

/**
	A Tilemap, which Flash doesn't have: AIR draws bitmaps instead that look as the tiles have to.
**/
class Tiles extends Cells
{
	public function new()
	{
		super(1, 1);

		photo = Photo.create(48, 24);
		#if !flash
		var tileset = new Tileset(photo);
		tileset.addRect(new Rectangle(0, 0, 24, 24));
		tileset.addRect(new Rectangle(24, 0, 24, 24));
		tilemap = new Tilemap(Scenes.WIDTH, Scenes.HEIGHT, tileset, false);
		addChild(tilemap);
		#end

		for (i in 0...6)
		{
			addTile(i % 2, new Matrix(1, 0, 0, 1, 10 + i * 30, 8));
		}
		addTile(0, new Matrix(2, 0, 0, 1.5, 10, 45));
		addTile(1, new Matrix(0.8, 0.6, -0.6, 0.8, 90, 42));
		addTile(1, new Matrix(-1, 0, 0, 1, 144, 45));
		addTile(0, new Matrix(1, 0, 0.5, 1, 155, 45));
		for (i in 0...4)
		{
			addTile(0, new Matrix(1.5, 0, 0, 1.5, 10 + i * 16, 95 + i * 6), 0.25 * (i + 1));
		}
	}

	private var photo:BitmapData;
	#if !flash
	private var tilemap:Tilemap;
	#end

	private function addTile(id:Int, matrix:Matrix, alpha:Float = 1):Void
	{
		#if flash
		var bitmapData = new BitmapData(24, 24, true, 0);
		bitmapData.copyPixels(photo, new Rectangle(id * 24, 0, 24, 24), new Point());
		var bitmap = new Bitmap(bitmapData, PixelSnapping.NEVER, false);
		bitmap.transform.matrix = matrix;
		bitmap.alpha = alpha;
		addChild(bitmap);
		#else
		var tile = new Tile(id);
		tile.matrix = matrix;
		tile.alpha = alpha;
		tilemap.addTile(tile);
		#end
	}
}

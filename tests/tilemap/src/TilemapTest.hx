package;

import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.display.Tileset;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

class TilemapTest extends Test
{
	public function test_numTiles()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.numTiles;

		Assert.notNull(exists);
	}

	public function test_smoothing()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.smoothing;

		Assert.isTrue(exists);
	}

	public function test_tileset()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.tileset;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap;

		Assert.notNull(exists);
	}

	public function test_addTile()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.addTile;

		Assert.notNull(exists);
	}

	public function test_addTileAt()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.addTileAt;

		Assert.notNull(exists);
	}

	public function test_addTiles()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.addTiles;

		Assert.notNull(exists);
	}

	public function test_contains()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.contains;

		Assert.notNull(exists);
	}

	public function test_getTileAt()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.getTileAt;

		Assert.notNull(exists);
	}

	public function test_getTileIndex()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.getTileIndex;

		Assert.notNull(exists);
	}

	public function test_removeTile()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.removeTile;

		Assert.notNull(exists);
	}

	public function test_removeTileAt()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.removeTileAt;

		Assert.notNull(exists);
	}

	public function test_removeTiles()
	{
		// TODO: Confirm functionality

		var tilemap = new Tilemap(1, 1);
		var exists = tilemap.removeTiles;

		Assert.notNull(exists);
	}

	private function ids(tilemap:Tilemap):Array<Int>
	{
		return [for (i in 0...tilemap.numTiles) tilemap.getTileAt(i).id];
	}

	public function test_setTiles_replacesAllTiles()
	{
		var tilemap = new Tilemap(1, 1);
		tilemap.addTiles([new Tile(0), new Tile(1), new Tile(2), new Tile(3)]);
		var old = tilemap.getTileAt(1);

		var container = new TileContainer();
		container.addTiles([new Tile(4), new Tile(5)]);

		tilemap.setTiles(container);
		Assert.same([4, 5], ids(tilemap));
		Assert.isNull(old.parent);
		Assert.equals(container.getTileAt(0), tilemap.getTileAt(0));
	}

	public function test_setTiles_againAfterAChangeOfTheContainer()
	{
		var tilemap = new Tilemap(1, 1);
		var container = new TileContainer();
		container.addTiles([new Tile(0), new Tile(1), new Tile(2)]);

		tilemap.setTiles(container);
		Assert.same([0, 1, 2], ids(tilemap));

		container.addTile(new Tile(3));
		tilemap.setTiles(container);
		Assert.same([0, 1, 2, 3], ids(tilemap));

		container.removeTileAt(1);
		tilemap.setTiles(container);
		Assert.same([0, 2, 3], ids(tilemap));
	}

	public function test_setTiles_ofTwoTilemapsWithOneContainer()
	{
		var level = new Tilemap(1, 1);
		var map = new Tilemap(1, 1);
		var container = new TileContainer();
		container.addTiles([new Tile(0), new Tile(1), new Tile(2)]);

		for (i in 0...2)
		{
			level.setTiles(container);
			map.setTiles(container);
			Assert.same([0, 1, 2], ids(level));
			Assert.same([0, 1, 2], ids(map));
			Assert.equals(3, container.numTiles);
		}

		level.removeTiles();
		Assert.equals(0, level.numTiles);
		Assert.same([0, 1, 2], ids(map));
	}

	public function test_addTile_ofTheTilesOfAnother()
	{
		var tilemap = new Tilemap(1, 1);
		tilemap.addTiles([new Tile(0), new Tile(1), new Tile(2), new Tile(3)]);
		var other = new Tilemap(1, 1);
		var tiles = tilemap.getTiles();

		for (i in 0...tiles.numTiles) other.addTile(tiles.getTileAt(i));
		Assert.same([0, 1, 2, 3], ids(other));

		for (i in 0...tilemap.numTiles) other.addTile(tilemap.getTileAt(i));
		Assert.same([0, 1, 2, 3, 0, 1, 2, 3], ids(other));
		Assert.same([0, 1, 2, 3], ids(tilemap));
	}

	#if (lime_cffi || (js && html5))
	// The alpha of the red tile that the Tilemap draws in Cairo or Canvas
	private function drawAlpha(tileAlphaEnabled:Bool, tileAlpha:Float, inContainer:Bool):Int
	{
		var tilemap = new Tilemap(4, 4, new Tileset(new BitmapData(4, 4, true, 0xFFFF0000), [new Rectangle(0, 0, 4, 4)]));
		tilemap.alpha = 0.5;
		tilemap.tileAlphaEnabled = tileAlphaEnabled;

		var tile = new Tile();
		tile.alpha = tileAlpha;

		if (inContainer)
		{
			var container = new TileContainer();
			container.addTile(tile);
			tilemap.addTile(container);
		}
		else
		{
			tilemap.addTile(tile);
		}

		var sprite = new Sprite();
		sprite.addChild(tilemap);
		var bitmapData = new BitmapData(4, 4, true, 0);
		bitmapData.draw(sprite);
		return bitmapData.getPixel32(1, 1) >>> 24;
	}

	public function test_alphaOfTheTilemap()
	{
		for (inContainer in [false, true])
		{
			Assert.floatEquals(128, drawAlpha(true, 1, inContainer), 1);
			Assert.floatEquals(64, drawAlpha(true, 0.5, inContainer), 1);
			// this is about the alpha of the tiles alone
			Assert.floatEquals(128, drawAlpha(false, 1, inContainer), 1);
			Assert.floatEquals(128, drawAlpha(false, 0.5, inContainer), 1);
		}
	}
	#end

	#if !flash
	@:access(openfl.display.DisplayObject)
	public function test_size_isDrawnAgain()
	{
		var tilemap = new Tilemap(10, 20);
		tilemap.__renderDirty = false;
		tilemap.width = 10;
		tilemap.height = 20;
		Assert.isFalse(tilemap.__renderDirty);

		tilemap.width = 11;
		Assert.isTrue(tilemap.__renderDirty);

		tilemap.__renderDirty = false;
		tilemap.height = 21;
		Assert.isTrue(tilemap.__renderDirty);
	}
	#end
}

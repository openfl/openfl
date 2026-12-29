package;

import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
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
}

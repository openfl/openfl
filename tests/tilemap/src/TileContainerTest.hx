package;

import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import utest.Assert;
import utest.Test;

class TileContainerTest extends Test
{
	private function ids(container:TileContainer):Array<Int>
	{
		return [for (i in 0...container.numTiles) container.getTileAt(i).id];
	}

	// Takes out the first tile until none is left, and gives up after more tries than there are tiles
	private function empty(container:TileContainer):Int
	{
		var tries = 0;
		while (container.numTiles > 0 && tries < 10)
		{
			container.removeTileAt(0);
			tries++;
		}
		return tries;
	}

	public function test_addTile_takesTheTileFromItsParent()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		var tile = new Tile(1);

		first.addTile(new Tile(0));
		first.addTile(tile);
		first.addTile(new Tile(2));
		second.addTile(new Tile(3));

		Assert.equals(tile, second.addTile(tile));
		Assert.same([0, 2], ids(first));
		Assert.same([3, 1], ids(second));
		Assert.equals(second, tile.parent);
		Assert.isFalse(first.contains(tile));

		Assert.equals(2, empty(first));
		Assert.equals(second, tile.parent);
	}

	public function test_addTileAt_takesTheTileFromItsParent()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		var tile = new Tile(1);

		first.addTile(tile);
		second.addTiles([new Tile(3), new Tile(4)]);

		Assert.equals(tile, second.addTileAt(tile, 1));
		Assert.same([], ids(first));
		Assert.same([3, 1, 4], ids(second));
		Assert.equals(second, tile.parent);
	}

	public function test_addTile_ofTheSameContainerMovesTheTileToTheFront()
	{
		var container = new TileContainer();
		container.addTiles([new Tile(0), new Tile(1), new Tile(2)]);

		container.addTile(container.getTileAt(0));
		Assert.same([1, 2, 0], ids(container));

		container.addTileAt(container.getTileAt(2), 0);
		Assert.same([0, 1, 2], ids(container));
	}

	public function test_addTile_takesTheTileFromATilemap()
	{
		var tilemap = new Tilemap(1, 1);
		var container = new TileContainer();
		var tile = tilemap.addTile(new Tile());

		container.addTile(tile);
		Assert.equals(0, tilemap.numTiles);
		Assert.equals(1, container.numTiles);
	}

	public function test_removeTiles_leavesTheParentOfATileThatWentElsewhere()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		var tile = new Tile(1);

		first.addTile(tile);
		second.addTile(tile);
		first.removeTiles();
		Assert.equals(second, tile.parent);

		second.removeTiles();
		Assert.isNull(tile.parent);
	}

	public function test_removeTile()
	{
		var container = new TileContainer();
		var tile = container.addTile(new Tile(1));
		var stranger = new TileContainer().addTile(new Tile(2));

		Assert.equals(stranger, container.removeTile(stranger));
		Assert.equals(1, container.numTiles);
		Assert.notNull(stranger.parent);

		Assert.equals(tile, container.removeTile(tile));
		Assert.equals(0, container.numTiles);
		Assert.isNull(tile.parent);
		Assert.isNull(container.removeTile(null));
	}

	public function test_setTiles_leavesAContainerThatCanBeEmptied()
	{
		var tilemap = new Tilemap(1, 1);
		var container = new TileContainer();
		container.addTiles([new Tile(0), new Tile(1), new Tile(2)]);

		tilemap.setTiles(container);
		var tile = tilemap.getTileAt(0);
		var parent = tile.parent;

		Assert.isTrue(empty(container) <= 3);
		Assert.equals(0, container.numTiles);
		Assert.equals(3, tilemap.numTiles);
		Assert.equals(parent, tile.parent);

		tilemap.setTiles(container);
		Assert.equals(0, tilemap.numTiles);
		Assert.isNull(tile.parent);
	}
}

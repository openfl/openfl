package;

import openfl.display.BlendMode;
import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.geom.ColorTransform;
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

	// A program may go through a container by the index of its tiles while it adds them to another one
	public function test_addTile_leavesTheTileInItsOldContainer()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		first.addTiles([new Tile(0), new Tile(1), new Tile(2), new Tile(3)]);

		for (i in 0...first.numTiles)
		{
			Assert.equals(first.getTileAt(i), second.addTile(first.getTileAt(i)));
		}

		Assert.same([0, 1, 2, 3], ids(first));
		Assert.same([0, 1, 2, 3], ids(second));
		Assert.equals(second, first.getTileAt(0).parent);

		// both can be emptied, in any order
		Assert.equals(4, empty(first));
		Assert.equals(second, second.getTileAt(0).parent);
		Assert.equals(4, empty(second));
	}

	public function test_addTileAt_leavesTheTileInItsOldContainer()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		first.addTiles([new Tile(0), new Tile(1), new Tile(2)]);
		second.addTile(new Tile(3));

		for (i in 0...first.numTiles)
		{
			second.addTileAt(first.getTileAt(i), i);
		}

		Assert.same([0, 1, 2], ids(first));
		Assert.same([0, 1, 2, 3], ids(second));
		Assert.equals(second, first.getTileAt(0).parent);
	}

	public function test_addTile_backInItsOldContainerIsThereOnce()
	{
		var first = new TileContainer();
		var second = new TileContainer();
		first.addTiles([new Tile(0), new Tile(1)]);
		var tile = first.getTileAt(0);

		second.addTile(tile);
		first.addTile(tile);
		Assert.same([1, 0], ids(first));
		Assert.equals(first, tile.parent);

		second.addTile(tile);
		first.addTileAt(tile, 0);
		Assert.same([0, 1], ids(first));
		Assert.same([0], ids(second));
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

	public function test_addTile_leavesTheTileInItsTilemap()
	{
		var tilemap = new Tilemap(1, 1);
		var container = new TileContainer();
		var tile = tilemap.addTile(new Tile());

		container.addTile(tile);
		Assert.equals(1, tilemap.numTiles);
		Assert.equals(1, container.numTiles);

		tilemap.removeTile(tile);
		Assert.equals(0, tilemap.numTiles);
		Assert.equals(container, tile.parent);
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

	public function test_clone()
	{
		var container = new TileContainer(1, 2, 3, 4, 90, 5, 6);
		container.alpha = 0.5;
		container.blendMode = ADD;
		container.colorTransform = new ColorTransform(0.25);
		container.tileset = new Tileset(null);

		var inner = new TileContainer(7);
		inner.addTile(new Tile(8));
		container.addTile(inner);

		var clone = container.clone();
		Assert.equals(container.matrix.toString(), clone.matrix.toString());
		Assert.notEquals(container.matrix, clone.matrix);
		Assert.equals(5.0, clone.originX);
		Assert.equals(6.0, clone.originY);
		Assert.equals(0.5, clone.alpha);
		Assert.equals(BlendMode.ADD, clone.blendMode);
		Assert.equals(0.25, clone.colorTransform.redMultiplier);
		Assert.notEquals(container.colorTransform, clone.colorTransform);
		Assert.equals(container.tileset, clone.tileset);
		Assert.isNull(clone.parent);

		Assert.equals(1, clone.numTiles);
		var innerClone:TileContainer = cast clone.getTileAt(0);
		Assert.notEquals(inner, innerClone);
		Assert.equals(7.0, innerClone.x);
		Assert.same([8], ids(innerClone));
	}

	// A program may keep a hidden one to make others from, each with data of its own
	public function test_clone_isVisibleAndHasNoData()
	{
		for (tile in [new Tile(1), new TileContainer()])
		{
			tile.visible = false;
			tile.data = "data";
			Assert.isTrue(tile.clone().visible);
			Assert.isNull(tile.clone().data);
		}
	}

	// The copy goes by the tileset of the Tilemap that it is added to
	public function test_getTiles_hasNoTileset()
	{
		var tilemap = new Tilemap(10, 10, new Tileset(null));
		tilemap.addTile(new Tile(1));

		var tiles = tilemap.getTiles();
		Assert.same([1], ids(tiles));
		Assert.isNull(tiles.tileset);
	}

	// It would have no end when it is drawn
	public function test_addTile_intoItself()
	{
		var outer = new TileContainer();
		var middle = new TileContainer();
		var inner = new TileContainer();
		outer.addTile(middle);
		middle.addTile(inner);

		for (container in [outer, middle, inner])
		{
			Assert.equals(container, inner.addTile(container));
			Assert.equals(container, inner.addTileAt(container, 0));
		}

		// nothing has moved
		Assert.equals(0, inner.numTiles);
		Assert.isNull(outer.parent);
		Assert.equals(outer, middle.parent);
		Assert.equals(middle, inner.parent);

		outer.addTile(inner);
		Assert.equals(outer, inner.parent);
	}

	public function test_swapTilesAt()
	{
		var container = new TileContainer();
		for (id in 0...3) container.addTile(new Tile(id));

		container.swapTilesAt(0, 2);
		Assert.same([2, 1, 0], ids(container));

		// there is no tile to swap with
		container.swapTilesAt(0, 3);
		container.swapTilesAt(3, 0);
		container.swapTilesAt(-1, 0);
		container.swapTilesAt(0, -1);
		Assert.same([2, 1, 0], ids(container));
	}
}

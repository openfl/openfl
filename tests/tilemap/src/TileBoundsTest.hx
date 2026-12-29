package;

import openfl.display.BitmapData;
import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Test;

/**
	The box of a tile is where the tile is drawn.
**/
class TileBoundsTest extends Test
{
	private var tilemap:Tilemap;

	public function setup():Void
	{
		tilemap = new Tilemap(100, 100, new Tileset(new BitmapData(32, 32), [new Rectangle(0, 0, 10, 10), new Rectangle(10, 0, 20, 5)]));
	}

	private function check(expected:Array<Float>, bounds:Rectangle, ?pos:haxe.PosInfos):Void
	{
		Assert.same(expected, [bounds.x, bounds.y, bounds.width, bounds.height], null, null, 0.0001, pos);
	}

	public function test_origin()
	{
		var container = new TileContainer();
		tilemap.addTile(container);
		var tile = container.addTile(new Tile(0, 0, 0, 1, 1, 0, 5, 5));
		check([-5, -5, 10, 10], tile.getBounds(container));
		check([-5, -5, 10, 10], container.getBounds(container));

		tile.x = 20;
		tile.y = 30;
		tile.scaleX = 2;
		check([10, 25, 20, 10], tile.getBounds(container));
		Assert.equals(20.0, tile.width);

		tile.scaleX = 1;
		tile.rotation = 90;
		tile.originY = 0;
		check([10, 25, 10, 10], tile.getBounds(container));
	}

	public function test_originOfContainer()
	{
		var outer = new TileContainer();
		var inner = new TileContainer(10, 10, 2, 2, 0, 3, 4);
		tilemap.addTile(outer);
		outer.addTile(inner);
		var tile = inner.addTile(new Tile(0, 1, 1));

		check([1, 1, 10, 10], tile.getBounds(inner));
		check([6, 4, 20, 20], tile.getBounds(outer));
		check([6, 4, 20, 20], inner.getBounds(outer));
	}

	public function test_hitTestTile_withOrigin()
	{
		var first = tilemap.addTile(new Tile(0, 0, 0, 1, 1, 0, 10, 0));
		var second = tilemap.addTile(new Tile(0, 5, 0));
		Assert.isFalse(first.hitTestTile(second));
		Assert.isFalse(second.hitTestTile(first));

		second.x = -1;
		Assert.isTrue(first.hitTestTile(second));
		Assert.isTrue(second.hitTestTile(first));
	}

	public function test_rectangleOfTheTile()
	{
		var tile = tilemap.addTile(new Tile(-1, 2, 3));
		tile.rect = new Rectangle(4, 4, 6, 8);
		Assert.equals(6.0, tile.width);
		Assert.equals(8.0, tile.height);
		check([2, 3, 6, 8], tile.getBounds(tile.parent));

		tile.width = 12;
		Assert.equals(2.0, tile.scaleX);

		// it counts for the id -1 only, as in drawing
		tile.id = 1;
		Assert.equals(5.0, tile.height);
	}

	public function test_unknownIdInTilesetOfTheTile()
	{
		var tile = tilemap.addTile(new Tile(7));
		check([0, 0, 0, 0], tile.getBounds(tile));

		tile.tileset = tilemap.tileset;
		check([0, 0, 0, 0], tile.getBounds(tile));
		Assert.equals(0.0, tile.width);
	}

	public function test_emptyContainerBesideATile()
	{
		var container = new TileContainer();
		tilemap.addTile(container);
		container.addTile(new Tile(0, 20, 30));
		container.addTile(new TileContainer());

		check([20, 30, 10, 10], container.getBounds(container));
		Assert.equals(10.0, container.width);
		Assert.equals(10.0, container.height);

		container.width = 20;
		container.height = 30;
		Assert.equals(2.0, container.scaleX);
		Assert.equals(3.0, container.scaleY);
	}
}

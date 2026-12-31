package;

#if !flash
import openfl.display.BitmapData;
import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.geom.ColorTransform;
import openfl.geom.Rectangle;
#end
import utest.Assert;
import utest.Test;

// Color transforms of tiles in software, which draw() on a readable BitmapData uses
@:access(openfl.display.BitmapData)
@:access(openfl.display._internal.TileTints)
class TileColorTransformTest extends Test
{
	#if !flash
	private static inline var SIZE:Int = 8;

	private var atlas:BitmapData;
	private var tilemap:Tilemap;
	private var tileset:Tileset;

	public function setup():Void
	{
		// Two tiles side by side
		atlas = new BitmapData(SIZE * 2, SIZE, true, 0xFF804020);
		atlas.fillRect(new Rectangle(SIZE, 0, SIZE, SIZE), 0xFF2060A0);
		tileset = new Tileset(atlas, [new Rectangle(0, 0, SIZE, SIZE), new Rectangle(SIZE, 0, SIZE, SIZE)]);
		tilemap = new Tilemap(SIZE * 4, SIZE, tileset);
	}

	private function addTile(container:TileContainer, id:Int, column:Int, colorTransform:ColorTransform):Tile
	{
		var tile = new Tile(id, column * SIZE);
		tile.colorTransform = colorTransform;
		if (container != null) container.addTile(tile);
		else
			tilemap.addTile(tile);
		return tile;
	}

	// Checks the corners and the middle of what is drawn in a column
	private function check(expected:Int, column:Int, ?pos:haxe.PosInfos):Void
	{
		var picture = new BitmapData(SIZE * 4, SIZE, true, 0);
		picture.draw(tilemap);

		for (point in [[0, 0], [SIZE - 1, 0], [0, SIZE - 1], [SIZE - 1, SIZE - 1], [4, 4]])
		{
			var color = picture.getPixel32(column * SIZE + point[0], point[1]);
			var isNear = true;

			for (shift in [24, 16, 8, 0])
			{
				if (Math.abs(((color >>> shift) & 0xFF) - ((expected >>> shift) & 0xFF)) > 3) isNear = false;
			}

			Assert.isTrue(isNear, "0x" + StringTools.hex(color, 8) + " at " + point + " instead of 0x" + StringTools.hex(expected, 8), pos);
		}
	}

	private function countCopies():Int
	{
		return atlas.__tileTints == null ? 0 : Lambda.count(atlas.__tileTints.copies) + Lambda.count(atlas.__tileTints.oldCopies);
	}

	public function test_tile()
	{
		addTile(null, 0, 0, new ColorTransform(0.5, 1, 1, 1, 0, 100, 0, 0));
		addTile(null, 1, 1, new ColorTransform(0, 0, 0, 1, 0x11, 0x22, 0x33, 0));
		addTile(null, 0, 2, null);
		addTile(null, 1, 3, new ColorTransform());

		check(0xFF40A420, 0);
		check(0xFF112233, 1);
		check(0xFF804020, 2);
		check(0xFF2060A0, 3);
	}

	public function test_alpha()
	{
		addTile(null, 0, 0, new ColorTransform(1, 1, 1, 0.5)).alpha = 0.5;
		addTile(null, 0, 1, new ColorTransform(1, 1, 1, 0));
		addTile(null, 0, 2, new ColorTransform(1, 1, 1, 2)).alpha = 0.5;
		check(0x40804020, 0);
		check(0x00000000, 1);
		check(0xFF804020, 2);
		Assert.equals(0, countCopies());

		// the offset is added after the multiplier, and before the alpha of the tile
		addTile(null, 0, 3, new ColorTransform(1, 1, 1, 0.5, 0, 0, 0, 64)).alpha = 0.5;
		check(0x60804020, 3);
		Assert.equals(1, countCopies());
	}

	public function test_group()
	{
		var group = new TileContainer();
		group.colorTransform = new ColorTransform(0.5, 1, 1, 0.5, 0, 0, 40, 0);
		addTile(group, 0, 0, new ColorTransform(1, 0.5, 1, 1, 60, 0, 10, 0));
		addTile(group, 0, 1, null);

		var inner = new TileContainer();
		inner.colorTransform = new ColorTransform(1, 0, 1, 1, 0, 0x50, 0, 0);
		addTile(inner, 0, 2, new ColorTransform(0, 1, 1, 1, 0, 0x10, 0, 0));
		group.addTile(inner);
		tilemap.addTile(group);
		check(0x807C2052, 0);
		check(0x80404048, 1);
		check(0x80006048, 2);

		// one after a group in the same container has nothing of it
		addTile(group, 0, 3, null);
		check(0x80404048, 3);
		group.removeTileAt(3);
		addTile(null, 0, 3, null);
		check(0xFF804020, 3);

		group.colorTransform = null;
		check(0xFFBC202A, 0);
		check(0xFF804020, 1);
		check(0xFF006020, 2);
	}

	public function test_tilemap()
	{
		// what the tilemap has is not used twice
		addTile(null, 0, 0, new ColorTransform(1, 0.5, 1, 1));
		addTile(null, 0, 1, null);
		tilemap.transform.colorTransform = new ColorTransform(0.5, 1, 1, 0.5);
		var parent = new openfl.display.Sprite();
		parent.addChild(tilemap);

		var picture = new BitmapData(SIZE * 4, SIZE, true, 0);
		picture.draw(parent);
		var colors = [picture.getPixel32(4, 4), picture.getPixel32(SIZE + 4, 4)];
		var expected = [0x80402020, 0x80404020];

		for (i in 0...2)
		{
			for (shift in [24, 16, 8, 0])
			{
				Assert.floatEquals((expected[i] >>> shift) & 0xFF, (colors[i] >>> shift) & 0xFF, 3);
			}
		}
	}

	public function test_changedTransform()
	{
		var tile = addTile(null, 0, 0, new ColorTransform(0, 1, 1));
		check(0xFF004020, 0);

		tile.colorTransform = new ColorTransform(1, 0, 1);
		check(0xFF800020, 0);

		tile.colorTransform.greenOffset = 0x70;
		check(0xFF807020, 0);

		tile.colorTransform = null;
		check(0xFF804020, 0);

		tile.colorTransform = new ColorTransform(0, 1, 1);
		check(0xFF004020, 0);
		Assert.equals(3, countCopies());
	}

	public function test_changedTileset()
	{
		addTile(null, 0, 0, new ColorTransform(0, 1, 1));
		check(0xFF004020, 0);

		atlas.fillRect(atlas.rect, 0xFF306090);
		check(0xFF006090, 0);
		Assert.equals(1, countCopies());

		atlas.setPixel32(4, 4, 0xFFFFFFFF);
		var picture = new BitmapData(SIZE, SIZE, true, 0);
		picture.draw(tilemap);
		Assert.equals(0x00FFFF, picture.getPixel(4, 4));

		tileset.bitmapData = new BitmapData(SIZE * 2, SIZE, false, 0x102030);
		check(0xFF002030, 0);

		atlas.dispose();
		Assert.equals(0, countCopies());
	}

	public function test_changedTile()
	{
		var tile = addTile(null, 0, 0, new ColorTransform(1, 1, 0));
		check(0xFF804000, 0);
		tile.id = 1;
		check(0xFF206000, 0);

		// a rect of its own, that reaches past the bitmap
		tile.id = -1;
		tile.rect = new Rectangle(-SIZE, 0, SIZE * 2, SIZE);
		check(0x00000000, 0);
		check(0xFF804000, 1);
		tile.rect = new Rectangle(SIZE * 5, 0, SIZE, SIZE);
		check(0x00000000, 0);
	}

	public function test_tileColorTransformEnabled()
	{
		addTile(null, 0, 0, new ColorTransform(0, 1, 1, 0.5));
		tilemap.tileColorTransformEnabled = false;
		check(0xFF804020, 0);

		tilemap.tileColorTransformEnabled = true;
		tilemap.tileAlphaEnabled = false;
		check(0x80004020, 0);
	}

	public function test_copiesAreShared()
	{
		for (i in 0...4) addTile(null, 0, i, new ColorTransform(0.5, 1, 1, 0.25 * (i + 1)));
		for (i in 0...4) check((0x40 * (i + 1) - 1) << 24 | 0x404020, i);
		Assert.equals(1, countCopies());
	}

	public function test_copiesAreLimited()
	{
		// each copy has a million pixels, and 4 fit
		atlas = new BitmapData(1024, 1024, false, 0x804020);
		tileset.bitmapData = atlas;
		var tile = addTile(null, -1, 0, null);
		tile.rect = atlas.rect;

		for (i in 0...20)
		{
			tile.colorTransform = new ColorTransform(0, 1, 1, 1, i);
			check(0xFF004020 | i << 16, 0);
		}

		Assert.isTrue(countCopies() <= 8);
	}
	#else
	public function test_none()
	{
		// Tilemap draws without color transforms in Flash
		Assert.pass();
	}
	#end
}

package;

#if !flash
import openfl.display.BitmapData;
import openfl.display.OpenGLRenderer;
import openfl.display.Tile;
import openfl.display.TileContainer;
import openfl.display.Tilemap;
import openfl.display.Tileset;
import openfl.display._internal.Context3DBuffer;
import openfl.display._internal.Context3DTilemap;
import openfl.display3D.VertexBuffer3D;
import openfl.geom.ColorTransform;
import openfl.geom.Rectangle;
import openfl.utils._internal.ArrayBufferView;
import openfl.utils._internal.Float32Array;
#end
import utest.Assert;
import utest.Test;

/**
	What Context3DTilemap writes for each tile. It is read before it goes to OpenGL, so that no context is needed.
**/
#if !flash
@:access(openfl.display.Tilemap)
@:access(openfl.display._internal.Context3DTilemap)
#end
class Context3DTilemapTest extends Test
{
	#if !flash
	private var tilemap:Tilemap;

	public function setup():Void
	{
		tilemap = new Tilemap(100, 100, new Tileset(new BitmapData(10, 10, false, 0xFFFFFF), [new Rectangle(0, 0, 10, 10)]));
	}

	// The alpha, multipliers and offsets of each tile
	private function build():Array<Array<Float>>
	{
		var size = 4 + (tilemap.tileAlphaEnabled ? 1 : 0) + (tilemap.tileColorTransformEnabled ? 8 : 0);
		var buffer = new Context3DBuffer(null, QUADS, 1, size);
		buffer.vertexBuffer = Type.createEmptyInstance(VertexBufferStub);
		buffer.vertexCount = 0x7FFFFFF;

		tilemap.__buffer = buffer;
		tilemap.__update(false, true);
		Context3DTilemap.context = null;
		Context3DTilemap.buildBuffer(tilemap, Type.createEmptyInstance(OpenGLRenderer));

		var count = Std.int(Context3DTilemap.vertexDataPosition / (size * 4));
		return [
			for (i in 0...count) [for (j in 4...size) Math.round(buffer.vertexBufferData[(i * 4 + 3) * size + j] * 1000) / 1000]
		];
	}

	private function addTile(container:TileContainer, colorTransform:ColorTransform, alpha:Float = 1):Tile
	{
		var tile = new Tile();
		tile.colorTransform = colorTransform;
		tile.alpha = alpha;
		if (container != null) container.addTile(tile);
		else
			tilemap.addTile(tile);
		return tile;
	}

	public function test_colorTransformOfTiles()
	{
		addTile(null, new ColorTransform(0.5, 1, 1, 1, 10));
		addTile(null, null);

		Assert.same([[1.0, 0.5, 1, 1, 1, 10, 0, 0, 0], [1.0, 1, 1, 1, 1, 0, 0, 0, 0]], build());
	}

	public function test_colorTransformDoesNotAddUpInAContainer()
	{
		var container = new TileContainer();
		container.colorTransform = new ColorTransform(0.5, 1, 1, 1, 0, 0, 5);
		tilemap.addTile(container);
		addTile(container, new ColorTransform(1, 0.5, 1, 1, 0, 10));
		addTile(container, new ColorTransform(1, 1, 0.5));
		addTile(container, null);
		addTile(null, null);

		Assert.same([
			[1.0, 0.5, 0.5, 1, 1, 0, 10, 5, 0],
			[1.0, 0.5, 1, 0.5, 1, 0, 0, 5, 0],
			[1.0, 0.5, 1, 1, 1, 0, 0, 5, 0],
			[1.0, 1, 1, 1, 1, 0, 0, 0, 0]
		], build());
	}

	public function test_colorTransformOfContainersInContainers()
	{
		var outer = new TileContainer();
		var inner = new TileContainer();
		outer.colorTransform = new ColorTransform(0.5);
		inner.colorTransform = new ColorTransform(1, 0.5);
		tilemap.addTile(outer);
		outer.addTile(inner);
		addTile(inner, new ColorTransform(1, 1, 0.5));
		addTile(inner, null);
		addTile(outer, null);

		Assert.same([
			[1.0, 0.5, 0.5, 0.5, 1, 0, 0, 0, 0],
			[1.0, 0.5, 0.5, 1, 1, 0, 0, 0, 0],
			[1.0, 0.5, 1, 1, 1, 0, 0, 0, 0]
		], build());
	}

	private function alphas():Array<Float>
	{
		return [for (values in build()) values[0]];
	}

	public function test_alphaMultiplier()
	{
		addTile(null, new ColorTransform(1, 1, 1, 0.5));
		addTile(null, new ColorTransform(1, 1, 1, 0.5), 0.5);
		addTile(null, null, 0.5);
		Assert.same([0.5, 0.25, 0.5], alphas());

		// that of the tilemap is in its alpha already
		tilemap.transform.colorTransform = new ColorTransform(1, 1, 1, 0.5);
		Assert.same([0.25, 0.125, 0.25], alphas());
	}

	public function test_alphaMultiplierOfAContainer()
	{
		var container = new TileContainer();
		container.colorTransform = new ColorTransform(1, 1, 1, 0.5);
		tilemap.addTile(container);
		addTile(container, null);
		addTile(container, new ColorTransform(1, 1, 1, 0.5));
		addTile(null, null);

		Assert.same([0.5, 0.25, 1], alphas());
	}

	public function test_alphaMultiplierAboveOne()
	{
		// the shader would make the color brighter with it
		addTile(null, new ColorTransform(1, 1, 1, 2));
		addTile(null, new ColorTransform(1, 1, 1, 2), 0.25);
		addTile(null, new ColorTransform(1, 1, 1, 2), 0.75);

		Assert.same([1, 0.5, 1], alphas());
	}

	public function test_alphaMultiplierOfZeroSkipsTheTile()
	{
		addTile(null, new ColorTransform(1, 1, 1, 0));
		addTile(null, new ColorTransform(1, 1, 1, 0.1));

		Assert.same([0.1], alphas());
	}

	// The shader adds the offset before it takes the alpha, so these are drawn as in 9.6
	public function test_alphaMultiplierBesideAnAlphaOffset()
	{
		addTile(null, new ColorTransform(0, 0, 0, 0, 255, 0, 0, 255));
		addTile(null, new ColorTransform(1, 1, 1, 0.5, 0, 0, 0, 127), 0.5);
		addTile(null, new ColorTransform(1, 1, 1, 0.5, 0, 0, 0, -51));
		addTile(null, new ColorTransform(1, 1, 1, 0.5, 10, 0, 0, 0));
		Assert.same([1, 0.5, 1, 0.5], alphas());

		// the alphaMultiplier goes to the shader too
		Assert.same([1.0, 0, 0, 0, 0, 255, 0, 0, 255], build()[0]);

		var container = new TileContainer();
		container.colorTransform = new ColorTransform(1, 1, 1, 0, 0, 0, 0, 255);
		tilemap.removeTiles();
		tilemap.addTile(container);
		addTile(container, null);
		Assert.same([1], alphas());
	}

	public function test_alphaMultiplierNeedsColorTransformAndAlpha()
	{
		addTile(null, new ColorTransform(1, 1, 1, 0.5));

		tilemap.tileColorTransformEnabled = false;
		Assert.same([1], alphas());

		tilemap.tileColorTransformEnabled = true;
		tilemap.tileAlphaEnabled = false;
		Assert.same([[1.0, 1, 1, 0.5, 0, 0, 0, 0]], build());
	}
	#else
	@Ignored
	public function test_colorTransform() {}
	#end
}

#if !flash
private class VertexBufferStub extends VertexBuffer3D
{
	public override function uploadFromTypedArray(data:ArrayBufferView, byteLength:Int = -1):Void {}
}
#end

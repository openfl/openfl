package;

import openfl.display.BitmapData;
import openfl.display.ShaderInput;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Test;

class ShaderInputTest extends Test
{
	public function test_channels()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput.channels;

		Assert.notNull(exists);
	}

	#if !flash
	public function test_fill()
	{
		// A fill draws a bitmap, and nothing for the numbers that a ShaderJob takes
		var bitmapData = new BitmapData(1, 1);
		Assert.isTrue(getFillInput(bitmapData) == bitmapData);
		Assert.isNull(getFillInput(openfl.Vector.ofArray([1.0, 0, 0, 1])));
	}

	private static function getFillInput(input:Dynamic):BitmapData
	{
		var shader = new openfl.display.GraphicsShader();
		shader.data.bitmap.input = input;
		var graphics = new openfl.display.Shape().graphics;
		graphics.beginShaderFill(shader);
		return @:privateAccess graphics.__usedShaderBuffers.first().inputs[0];
	}

	public function test_trianglesHaveTheColorOfTheirOwner()
	{
		if (TestDrawing.skip()) return;

		// Triangles that a shader fills are tinted and transparent as other fills are
		for (kind in ["triangles", "quads", "rectangle", "circle"])
		{
			var shader = new openfl.display.GraphicsShader();
			// As large as the shape: the canvas of a browser does not repeat the edge of a bitmap
			shader.data.bitmap.input = new BitmapData(20, 20, true, 0xFFFFFFFF);
			var shape = new openfl.display.Shape();
			shape.graphics.beginShaderFill(shader);
			switch (kind)
			{
				case "triangles": shape.graphics.drawTriangles(openfl.Vector.ofArray([0.0, 0, 20, 0, 0, 20]));
				case "quads": shape.graphics.drawQuads(openfl.Vector.ofArray([0.0, 0, 20, 20]));
				case "circle": shape.graphics.drawCircle(10, 10, 10);
				default: shape.graphics.drawRect(0, 0, 20, 20);
			}
			shape.transform.colorTransform = new openfl.geom.ColorTransform(1, 0, 0, 0.5);
			var container = new openfl.display.Sprite();
			container.addChild(shape);
			Assert.equals("80ff0000", StringTools.hex(TestDrawing.draw(container, 20, 20).getPixel32(5, 5), 8).toLowerCase(), kind);
		}
	}

	public function test_updateGL()
	{
		if (openfl.Lib.current.stage == null || openfl.Lib.current.stage.context3D == null)
		{
			Assert.pass();
			return;
		}

		// An input without a bitmap leaves its texture empty
		var context = openfl.Lib.current.stage.context3D;
		var textures = @:privateAccess context.__state.textures;
		var shaderInput = new ShaderInput<Dynamic>();
		shaderInput.input = new BitmapData(1, 1);
		@:privateAccess shaderInput.__updateGL(context, 3);
		Assert.notNull(textures[3]);
		shaderInput.input = null;
		@:privateAccess shaderInput.__updateGL(context, 3);
		Assert.isNull(textures[3]);
		shaderInput.input = new BitmapData(1, 1);
		@:privateAccess shaderInput.__updateGL(context, 3);
		shaderInput.input = new ByteArray();
		@:privateAccess shaderInput.__updateGL(context, 3);
		Assert.isNull(textures[3]);
	}
	#end

	public function test_height()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput.height;

		Assert.notNull(exists);
	}

	public function test_index()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput.index;

		Assert.notNull(exists);
	}

	public function test_input()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput.input;

		Assert.isNull(exists);
	}

	public function test_width()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput.width;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var shaderInput = new ShaderInput<BitmapData>();
		var exists = shaderInput;

		Assert.notNull(exists);
	}
}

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

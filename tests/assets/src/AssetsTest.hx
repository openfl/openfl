package;

import openfl.display.BitmapData;
import openfl.utils.Assets;
import utest.Assert;
import utest.Test;

class AssetsTest extends Test
{
	// public function test_cachedBitmapData() {}
	// public function test_id() {}
	// public function test_library() {}
	// public function test_path() {}
	// public function test_type() {}
	// public function test_getBitmapData() {}
	// public function test_getBytes() {}
	// public function test_getFont() {}
	// public function test_getMovieClip() {}
	// public function test_getSound() {}
	// public function test_getText() {}
	public function testEmbedBitmap()
	{
		var bitmapData = new MacroPreloadTest(0, 0);
		Assert.equals(1, bitmapData.width);
		Assert.equals(1, bitmapData.height);
	}

	#if (flash || !tools)
	@Ignored
	#end
	public function test_hardwareBitmapDataStaysCached()
	{
		#if (!flash && tools)
		Assert.isFalse(@:privateAccess Assets.isValidBitmapData(null));

		var disposed = new BitmapData(4, 4);
		disposed.dispose();
		Assert.isFalse(@:privateAccess Assets.isValidBitmapData(disposed));

		var context = openfl.Lib.current.stage != null ? openfl.Lib.current.stage.context3D : null;
		if (context == null) return;

		// a BitmapData that is only on the GPU has no image, and is no less valid
		var texture = context.createRectangleTexture(4, 4, BGRA, true);
		var bitmapData = BitmapData.fromTexture(texture);
		Assets.cache.setBitmapData("hardware", bitmapData);
		Assert.isTrue(Assets.getBitmapData("hardware") == bitmapData);
		Assets.cache.removeBitmapData("hardware");
		bitmapData.dispose();
		#end
	}
}

@:bitmap("assets/1x1.png") class MacroPreloadTest extends BitmapData {}

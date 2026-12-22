package;

#if (!flash || air)
import openfl.html.HTMLWindowCreateOptions;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class HTMLWindowCreateOptionsTest extends Test
{
	#if (!flash || air)
	public function test_new_()
	{
		var options = new HTMLWindowCreateOptions();

		Assert.isFalse(options.fullscreen);
		Assert.isTrue(Math.isNaN(options.height));
		Assert.isFalse(options.locationBarVisible);
		Assert.isFalse(options.menuBarVisible);
		Assert.isFalse(options.resizable);
		Assert.isTrue(options.scrollBarsVisible);
		Assert.isFalse(options.statusBarVisible);
		Assert.isFalse(options.toolBarVisible);
		Assert.isTrue(Math.isNaN(options.width));
		Assert.isTrue(Math.isNaN(options.x));
		Assert.isTrue(Math.isNaN(options.y));
	}
	#end
}

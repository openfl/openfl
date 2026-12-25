package;

#if !flash
import openfl.display.Preloader;
import openfl.Lib;
#end
import utest.Assert;
import utest.Test;

class PreloaderTest extends Test
{
	#if flash
	@Ignored
	#end
	public function test_new_()
	{
		// TODO: Confirm functionality

		#if !flash
		var preloader = new Preloader();
		var exists = preloader;

		Assert.notNull(exists);
		#end
	}

	#if !flash
	@:access(lime.ui.Window)
	public function test_backgroundColor()
	{
		var stage = Lib.current.stage;
		if (stage == null || stage.window == null)
		{
			Assert.pass();
			return;
		}

		var window = stage.window;
		var context = window.context;
		var background = context != null && context.attributes != null ? context.attributes.background : null;
		Assert.equals(background != null ? background : 0, new DefaultPreloader().getBackgroundColor());

		// A window that the system did not open has none
		window.context = null;
		var color = -1;
		try
		{
			color = new DefaultPreloader().getBackgroundColor();
		}
		catch (e:Dynamic) {}
		window.context = context;
		Assert.equals(0, color);
	}
	#end
}

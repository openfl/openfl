package;

import openfl.Lib;
import utest.Assert;
import utest.Test;

class WindowTest extends Test
{
	#if !(transparent_window && lime >= "8.4.0")
	@Ignored
	#end
	public function test_transparentInTheProject()
	{
		// project.xml has <window borderless="true" transparent="true"/>. Whether pixels can be seen through depends on
		// the system, so it is not looked at.
		#if (transparent_window && lime >= "8.4.0")
		var window = Lib.application.window;
		Assert.isTrue(@:privateAccess window.__attributes.transparent);
		// Lib.current.stage has no color then, as with background="null"
		Assert.isTrue(@:privateAccess Lib.current.stage.__transparent);
		#if sys
		Assert.isTrue(Lib.current.stage.nativeWindow.transparent);
		Assert.equals(openfl.display.NativeWindowSystemChrome.NONE, Lib.current.stage.nativeWindow.systemChrome);
		#end
		#end
	}
}

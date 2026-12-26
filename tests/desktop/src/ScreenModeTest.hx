package;

#if (sys || air)
import openfl.display.Screen;
import openfl.display.ScreenMode;
import utest.Assert;
import utest.Test;

class ScreenModeTest extends Test
{
	public function test_colorDepth():Void
	{
		// Without an application there may be none
		if (Screen.screens.length == 0)
		{
			Assert.pass();
			return;
		}

		var screen = Screen.mainScreen;
		var mode:ScreenMode = screen.mode;
		Assert.equals(32, mode.colorDepth);
		Assert.equals(screen.colorDepth, mode.colorDepth);
		Assert.isTrue(mode.width > 0 && mode.height > 0);

		var modes = screen.modes;
		Assert.isTrue(modes.length > 0);
		#if (flash || lime >= "8.4.0")
		var show = function(mode:ScreenMode) return mode.width + "x" + mode.height + " " + mode.refreshRate + " Hz " + mode.colorDepth + " bits";
		Assert.equals(1, modes.filter(function(other) return other.width == mode.width && other.height == mode.height && other.refreshRate == mode.refreshRate
			&& other.colorDepth == mode.colorDepth).length, show(mode) + " in " + modes.map(show).join(", "));
		#end
	}
}
#end

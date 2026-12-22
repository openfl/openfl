package;

import openfl.Lib;
import openfl.display.Stage;
#if (!flash && lime)
import openfl.display.Window;
#end

/**
	A stage for tests that run without an application, and so without a window.
**/
#if (!flash && lime)
@:access(lime.ui.Window)
@:access(openfl.display.Window)
@:access(openfl.ui.Mouse)
#end
class TestStage
{
	private static var stage:Stage;

	public static function get():Stage
	{
		#if flash
		return Lib.current.stage;
		#else
		if (stage == null)
		{
			var window:Window = Type.createEmptyInstance(Window);
			window.__scale = 2;
			window.__width = 400;
			window.__height = 300;
			stage = new Stage(window);
			window.stage = stage;
		}

		return stage;
		#end
	}
}

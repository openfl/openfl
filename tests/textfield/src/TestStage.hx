package;

#if (!flash && lime)
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.Lib;
#if (js && html5)
import lime._internal.backend.html5.HTML5Window as WindowBackend;
#else
import lime._internal.backend.native.NativeWindow as WindowBackend;
#end

/**
	A stage whose window is not opened
**/
@:access(lime.ui.Window)
@:access(openfl.display.Stage)
@:access(openfl.display.Window)
class TestStage
{
	public static function create():Stage
	{
		var window:Window = Type.createEmptyInstance(Window);
		window.__backend = Type.createEmptyInstance(SilentWindow);
		window.__scale = 1;
		window.__width = 400;
		window.__height = 300;
		window.onTextInput = new lime.app.Event<String->Void>();
		window.onKeyDown = new lime.app.Event<KeyCode->KeyModifier->Void>();
		var stage = new Stage(window);
		window.stage = stage;
		return stage;
	}

	public static function dispose(stage:Stage):Void
	{
		// A stage takes it when no other has, and the tests of an application's stage look for one there
		if (Lib.current.parent == stage) stage.removeChild(Lib.current);
	}
}

private class SilentWindow extends WindowBackend
{
	public override function setTextInputEnabled(value:Bool):Bool
	{
		return value;
	}

	public override function setTextInputRect(value:lime.math.Rectangle):lime.math.Rectangle
	{
		return value;
	}
}
#end

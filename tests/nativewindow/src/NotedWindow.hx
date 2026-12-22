package;

#if (!flash && lime >= "8.4.0")
import lime.ui.Window as LimeWindow;
import lime.ui.WindowFlashMode;
import openfl.display.NativeWindow;
import openfl.display.Window;

/**
	Stands in for the window of a NativeWindow object, and notes what it is asked for. The order of windows, or how they ask for
	attention, cannot be read back from the system, and not every desktop has them.
**/
@:access(lime.ui.Window)
@:access(openfl.display.NativeWindow)
class NotedWindow extends Window
{
	public static var log:Array<String> = [];

	public var name:String;
	public var refuses:Bool;

	private var nativeWindow:NativeWindow;
	private var window:Window;

	public static function replace(nativeWindow:NativeWindow, name:String):NotedWindow
	{
		var window:NotedWindow = Type.createEmptyInstance(NotedWindow);
		window.name = name;
		window.refuses = false;
		window.nativeWindow = nativeWindow;
		window.window = nativeWindow.__window;
		window.stage = window.window.stage;
		window.__alwaysOnTop = false;
		window.__hidden = false;
		window.__minimized = false;
		window.__scale = 1;
		window.__x = 0;
		window.__y = 0;
		nativeWindow.__window = window;
		return window;
	}

	public function putBack():Void
	{
		nativeWindow.__window = window;
	}

	public static function check(expected:Array<String>, ?pos:haxe.PosInfos):Void
	{
		utest.Assert.equals(expected.join(", "), log.join(", "), null, pos);
		log = [];
	}

	private function note(text:String):Bool
	{
		log.push(name + " " + text);
		return !refuses;
	}

	public override function flash(mode:WindowFlashMode = BRIEFLY):Bool
	{
		return note(mode == UNTIL_FOCUSED ? "flashes until focused" : mode == BRIEFLY ? "flashes briefly" : "does not flash");
	}

	public override function focus():Void
	{
		note("focus");
	}

	public override function orderAbove(window:LimeWindow):Bool
	{
		return note("above " + cast(window, NotedWindow).name);
	}

	public override function orderBelow(window:LimeWindow):Bool
	{
		return note("below " + cast(window, NotedWindow).name);
	}

	public override function orderToBack():Bool
	{
		return note("to back");
	}

	private override function set_alwaysOnTop(value:Bool):Bool
	{
		note(value ? "on top" : "not on top");
		return __alwaysOnTop = value;
	}

	private override function set_dropTarget(value:Bool):Bool
	{
		note(value ? "takes drops" : "takes no drops");
		return value;
	}

	private override function set_visible(value:Bool):Bool
	{
		__hidden = !value;
		return value;
	}
}
#end

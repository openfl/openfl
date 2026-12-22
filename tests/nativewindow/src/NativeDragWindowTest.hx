package;

#if (!flash && lime >= "8.4.0")
import lime.app.Application;
import lime.app.Future;
import lime.ui.DropAction;
import lime.ui.Window as LimeWindow;
import openfl.Lib;
import openfl.desktop.Clipboard;
import openfl.desktop.NativeDragManager;
import openfl.display.NativeWindow;
import openfl.display.NativeWindowInitOptions;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.NativeDragEvent;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What drags do with the windows and the main loop of an application that runs. The system's part is played by the test.
**/
@:access(lime.app.Application)
@:access(openfl.desktop.NativeDragManager)
@:access(openfl.display.NativeWindow)
class NativeDragWindowTest extends Test
{
	private var isListening:Bool;

	public function setup():Void
	{
		isListening = NativeDragManager.__listening;
	}

	public function teardown():Void
	{
		NativeDragManager.__listening = isListening;
	}

	private function create():NativeWindow
	{
		return new NativeWindow(new NativeWindowInitOptions());
	}

	public function test_windowsTakeDropsOnceAnObjectListens():Void
	{
		// Nothing listened as the application began
		Assert.isFalse(Lib.application.window.dropTarget);
		NativeDragManager.__listening = false;
		var before = create();
		Assert.isFalse(before.stage.window.dropTarget);
		new Sprite().addEventListener(NativeDragEvent.NATIVE_DRAG_DROP, function(_) {});
		var after = create();
		// Without a desktop, as with SDL's dummy driver, no window can
		Assert.equals(before.stage.window.dropTarget, after.stage.window.dropTarget);
		if (Sys.systemName() == "Windows" && Sys.getEnv("SDL_VIDEODRIVER") != "dummy") Assert.isTrue(after.stage.window.dropTarget);

		var windows = Application.current.__windows;
		var noted = NotedWindow.replace(before, "it");
		var plain:PlainWindow = Type.createEmptyInstance(PlainWindow);
		plain.isAsked = false;
		Application.current.__windows = [plain, noted];
		NotedWindow.log = [];
		new Sprite().addEventListener(NativeDragEvent.NATIVE_DRAG_DROP, function(_) {});
		Application.current.__windows = windows;
		NotedWindow.check(["it takes drops"]);
		// A window without a stage has no use for them
		Assert.isFalse(plain.isAsked);

		noted.putBack();
		before.close();
		after.close();
	}

	@:timeout(5000)
	public function test_doDragOutsideOfAMouseEvent(async:Async):Void
	{
		var startDrag = NativeDragManager.__startDrag;
		var from:Array<Stage> = [];
		NativeDragManager.__startDrag = function(stage, _, _, _, _)
		{
			from.push(stage);
			return Future.withValue(DropAction.NONE);
		};

		// The next frame begins it, and from the main window, as the object is on no stage
		var initiator = new Sprite();
		initiator.addEventListener(NativeDragEvent.NATIVE_DRAG_COMPLETE, function(_):Void
		{
			// Once the manager is done with it
			haxe.Timer.delay(function():Void
			{
				NativeDragManager.__startDrag = startDrag;
				Assert.equals(1, from.length);
				Assert.equals(Lib.application.window.stage, from[0]);
				Assert.isFalse(NativeDragManager.isDragging);
				Assert.isFalse(Application.current.onUpdate.has(NativeDragManager.__onUpdate));
				async.done();
			}, 50);
		});
		NativeDragManager.doDrag(initiator, new Clipboard());
		Assert.equals(0, from.length);
		Assert.isTrue(NativeDragManager.isDragging);
	}
}

private class PlainWindow extends LimeWindow
{
	public var isAsked:Bool;

	private override function set_dropTarget(value:Bool):Bool
	{
		isAsked = true;
		return value;
	}
}
#end

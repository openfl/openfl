package;

#if (!flash && sys && lime)
import lime._internal.backend.native.NativeWindow as WindowBackend;
import lime.app.Application;
import lime.app.IModule;
import openfl.desktop.NativeApplication;
import openfl.display.NativeWindow;
import openfl.display.NativeWindowInitOptions;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.events.Event;
import utest.Assert;
import utest.Test;

/**
	How windows close, with windows that are not the system's: Lime's `close()` is what the system calls when the user closes a
	window, and OpenFL's is what a program calls.
**/
@:access(lime.ui.Window)
@:access(lime._internal.backend.native.NativeWindow)
@:access(openfl.desktop.NativeApplication)
@:access(openfl.display.NativeWindow)
@:access(openfl.display.NativeWindowInitOptions)
@:access(openfl.display.Stage)
class NativeWindowCloseTest extends Test
{
	private var activeWindow:NativeWindow;
	private var application:NotedApplication;
	private var log:Array<String>;
	private var onClosing:Event->Void;

	public function setup():Void
	{
		activeWindow = NativeApplication.nativeApplication.__activeWindow;
		application = Type.createEmptyInstance(NotedApplication);
		application.removed = [];
		log = [];
		onClosing = null;
	}

	public function teardown():Void
	{
		NativeApplication.nativeApplication.__activeWindow = activeWindow;
	}

	private function open(name:String, owner:NativeWindow = null):NativeWindow
	{
		var window:Window = Type.createEmptyInstance(Window);
		window.__attributes = {};
		window.__width = 400;
		window.__height = 300;
		window.__scale = 1;
		window.onActivate = new lime.app.Event<Void->Void>();
		window.onClose = new lime.app.Event<Void->Void>();
		window.onDeactivate = new lime.app.Event<Void->Void>();
		window.onFocusIn = new lime.app.Event<Void->Void>();
		window.onFocusOut = new lime.app.Event<Void->Void>();
		window.onMaximize = new lime.app.Event<Void->Void>();
		window.onMinimize = new lime.app.Event<Void->Void>();
		window.onMouseDown = new lime.app.Event<Float->Float->lime.ui.MouseButton->Void>();
		window.onMouseUp = new lime.app.Event<Float->Float->Int->Void>();
		window.onMove = new lime.app.Event<Float->Float->Void>();
		window.onResize = new lime.app.Event<Int->Int->Void>();
		window.onRestore = new lime.app.Event<Void->Void>();
		var backend:WindowBackend = Type.createEmptyInstance(WindowBackend);
		backend.closing = false;
		backend.parent = window;
		window.__backend = backend;
		window.application = application;
		window.stage = Type.createEmptyInstance(Stage);

		var options = new NativeWindowInitOptions();
		options.__window = window;
		options.owner = owner;
		var nativeWindow = new NativeWindow(options);
		if (owner != null) owner.__ownedWindows.push(nativeWindow);
		nativeWindow.addEventListener(Event.CLOSING, function(event)
		{
			log.push(name + " closing");
			if (onClosing != null) onClosing(event);
		});
		nativeWindow.addEventListener(Event.CLOSE, function(_) log.push(name + " close"));
		return nativeWindow;
	}

	private function check(expected:String, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, log.join(", "), null, pos);
		log = [];
	}

	public function test_closedByTheUser():Void
	{
		var window = open("a");
		onClosing = function(event) event.preventDefault();
		for (i in 0...3)
		{
			window.__window.close();
			check("a closing");
			Assert.isFalse(window.closed);
			Assert.equals(0, application.removed.length);
		}
		onClosing = null;
		window.__window.close();
		check("a closing, a close");
		Assert.isTrue(window.closed);
	}

	public function test_closedByTheProgram():Void
	{
		var window = open("a");
		window.close();
		check("a close");
		Assert.isTrue(window.closed);
		window.close();
		check("");
	}

	/**
		A program saves something first, and closes the window itself.
	**/
	public function test_closedInAListener():Void
	{
		for (prevents in [true, false])
		{
			var window = open("a");
			onClosing = function(event)
			{
				if (prevents) event.preventDefault();
				window.close();
			}
			window.__window.close();
			check("a closing, a close");
			Assert.isTrue(window.closed);
			Assert.equals(-1, NativeApplication.nativeApplication.openedWindows.indexOf(window));
			Assert.equals(1, application.removed.length);
			application.removed = [];
		}
	}

	public function test_ownerClosedInAListener():Void
	{
		var owner = open("owner");
		var window = open("a", owner);
		onClosing = function(event)
		{
			event.preventDefault();
			owner.close();
		}
		window.__window.close();
		check("a closing, owner close, a close");
		Assert.isTrue(owner.closed);
		Assert.isTrue(window.closed);
	}

	/**
		Lime's own event can refuse what the program asks for, and the user is asked as before after that.
	**/
	public function test_refusedByLime():Void
	{
		var window = open("a");
		var refuse = function() window.__window.onClose.cancel();
		window.__window.onClose.add(refuse, false, 100);
		window.close();
		check("");
		Assert.isFalse(window.closed);
		window.__window.onClose.remove(refuse);

		onClosing = function(event) event.preventDefault();
		window.__window.close();
		check("a closing");
		Assert.isFalse(window.closed);
		window.close();
		check("a close");
		Assert.isTrue(window.closed);
	}

	public function test_activeWindow():Void
	{
		var nativeApplication = NativeApplication.nativeApplication;
		var first = open("first");
		var second = open("second");
		first.__window.onFocusIn.dispatch();
		Assert.equals(first, nativeApplication.activeWindow);

		// another one that closes changes nothing
		second.close();
		Assert.equals(first, nativeApplication.activeWindow);

		first.close();
		Assert.isNull(nativeApplication.activeWindow);
		// from the menu of a tray icon, with no window that has the focus
		Assert.isFalse(nativeApplication.copy());
		Assert.isFalse(nativeApplication.cut());
		Assert.isFalse(nativeApplication.paste());
		Assert.isFalse(nativeApplication.clear());
		Assert.isFalse(nativeApplication.selectAll());
	}
}

private class NotedApplication extends Application
{
	public var removed:Array<IModule>;

	public override function removeModule(module:IModule):Void
	{
		removed.push(module);
	}
}
#end

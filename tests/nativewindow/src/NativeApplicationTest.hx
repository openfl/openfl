package;

import openfl.desktop.NativeApplication;
import openfl.desktop.SystemIdleMode;
import openfl.display.NativeWindow;
import openfl.display.NativeWindowInitOptions;
import openfl.events.Event;
import utest.Assert;
import utest.Test;

/**
	What NativeApplication does with the windows and the main loop of an application that runs.
**/
#if !flash
@:access(openfl.desktop.NativeApplication)
#end
class NativeApplicationTest extends Test
{
	private var application:NativeApplication = NativeApplication.nativeApplication;

	@:timeout(5000)
	public function test_activate(async:utest.Async):Void
	{
		// AIR 32 gives no error for any of these
		application.activate();
		application.activate(null);
		var window = new NativeWindow(new NativeWindowInitOptions());
		window.close();
		application.activate(window);
		// at once, AIR still names the closed window as the active one
		haxe.Timer.delay(function():Void
		{
			Assert.notEquals(window, application.activeWindow);
			async.done();
		}, 300);
	}

	#if !flash
	public function test_activateShowsTheWindow():Void
	{
		var window = new NativeWindow(new NativeWindowInitOptions());
		Assert.isFalse(window.visible);
		application.activate(window);
		Assert.isTrue(window.visible);
		window.close();
	}
	#end

	#if (!flash && lime >= "8.4.0")
	public function test_activateWithoutAWindow():Void
	{
		var first = new NativeWindow(new NativeWindowInitOptions());
		var second = new NativeWindow(new NativeWindowInitOptions());
		var windows = [NotedWindow.replace(first, "first"), NotedWindow.replace(second, "second")];
		var activeWindow = application.__activeWindow;
		var openedWindows = application.__openedWindows;
		application.__openedWindows = [];
		NotedWindow.log = [];
		application.__activeWindow = null;
		application.activate();
		NotedWindow.check([]);

		application.__openedWindows.push(first);
		application.__openedWindows.push(second);
		application.activate();
		NotedWindow.check(["first focus"]);
		application.__activeWindow = second;
		application.activate();
		NotedWindow.check(["second focus"]);

		application.__activeWindow = activeWindow;
		application.__openedWindows = openedWindows;
		for (window in windows) window.putBack();
		first.close();
		second.close();
	}

	public function test_systemIdleMode():Void
	{
		application.systemIdleMode = SystemIdleMode.KEEP_AWAKE;
		Assert.isFalse(lime.system.System.allowScreenTimeout);
		application.systemIdleMode = SystemIdleMode.NORMAL;
		Assert.isTrue(lime.system.System.allowScreenTimeout);
	}

	@:timeout(10000)
	public function test_userPresent(async:utest.Async):Void
	{
		// The main loop asks for the user's idle time. Here the user counts as idle, and as back at once, since nobody is
		// away for a day
		application.__userIsIdle = true;
		application.idleThreshold = 86400;

		var present:Event->Void = null;
		present = function(event:Event):Void
		{
			application.removeEventListener(Event.USER_PRESENT, present);
			application.idleThreshold = 300;
			Assert.equals("userPresent", event.type);
			Assert.equals(application, event.target);
			Assert.isFalse(application.__userIsIdle);
			async.done();
		};
		application.addEventListener(Event.USER_PRESENT, present);
		Assert.isTrue(application.__watchingUserSince >= 0);
	}
	#end
}

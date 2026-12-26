package;

import openfl.display.NativeWindowSystemChrome;
import openfl.Lib;
import openfl.display.NativeMenu;
import openfl.display.NativeWindow;
import openfl.display.NativeWindowInitOptions;
import openfl.display.NativeWindowResize;
import openfl.display.NativeWindowType;
import openfl.desktop.NativeApplication;
import openfl.desktop.NotificationType;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.events.Event;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import utest.Assert;
import utest.Async;
import utest.Test;

class NativeWindowTest extends Test
{
	public function test_new():Void
	{
		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		Assert.isFalse(nativeWindow.active);
		Assert.isFalse(nativeWindow.alwaysInFront);
		Assert.isFalse(nativeWindow.closed);
		Assert.isTrue(nativeWindow.maximizable);
		Assert.isTrue(nativeWindow.minimizable);
		Assert.isTrue(nativeWindow.resizable);
		Assert.isNull(nativeWindow.owner);
		Assert.notNull(nativeWindow.stage);
		Assert.equals(NativeWindowSystemChrome.STANDARD, nativeWindow.systemChrome);
		Assert.equals("", nativeWindow.title);
		Assert.isFalse(nativeWindow.transparent);
		Assert.equals(NativeWindowType.NORMAL, nativeWindow.type);
		Assert.isFalse(nativeWindow.visible);
	}

	@:timeout(2000)
	public function test_activate(async:Async):Void
	{
		#if !flash
		if (Sys.getEnv("SDL_VIDEODRIVER") == "dummy")
		{
			// activation doesn't seem to work when using the dummy video driver
			// which we need sometimes when running tests on the CI server
			Assert.pass("Skipping NativeWindow activate() test");
			async.done();
			return;
		}
		#end
		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		var dispatchedActivate = false;
		nativeWindow.addEventListener(Event.ACTIVATE, function(event:Event):Void
		{
			dispatchedActivate = true;
		});
		var dispatchedDeactivate = false;
		nativeWindow.addEventListener(Event.DEACTIVATE, function(event:Event):Void
		{
			dispatchedDeactivate = true;
		});
		Assert.isFalse(nativeWindow.active);
		nativeWindow.activate();
		Lib.setTimeout(function():Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.isTrue(nativeWindow.visible);
			#if !flash
			var openedWindows = openfl.desktop.NativeApplication.nativeApplication.openedWindows;
			if (openedWindows.filter(function(openedWindow) return openedWindow.active).length == 0)
			{
				// Windows leaves the focus with another application while the user is, or was until lately, working in
				// it, and only flashes the button in the task bar: SetForegroundWindow() is refused then. All that can
				// be tested is that OpenFL does not say otherwise, and what it does once the window gets the focus.
				Assert.isFalse(nativeWindow.active);
				// Another window may also have taken the focus from it again since
				Assert.equals(dispatchedDeactivate, dispatchedActivate);
				nativeWindow.stage.window.onFocusIn.dispatch();
			}
			#end
			Assert.isTrue(nativeWindow.active);
			Assert.isTrue(dispatchedActivate);
			nativeWindow.close();
			async.done();
		}, 1000);
	}

	@:timeout(5000)
	public function test_close(async:Async):Void
	{
		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		var dispatchedClosing = false;
		nativeWindow.addEventListener(Event.CLOSING, function(event:Event):Void
		{
			dispatchedClosing = true;
		});
		var dispatchedClose = false;
		nativeWindow.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			dispatchedClose = true;
		});
		nativeWindow.activate();
		Assert.isFalse(nativeWindow.closed);
		Assert.isFalse(dispatchedClosing);
		Assert.isFalse(dispatchedClose);
		nativeWindow.close();
		Lib.setTimeout(function():Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.isTrue(nativeWindow.closed);
			// Event.CLOSING is not dispatched when calling close()
			Assert.isFalse(dispatchedClosing);
			Assert.isTrue(dispatchedClose);
			async.done();
		}, 250);
	}

	#if !flash
	@:timeout(5000)
	public function test_closing(async:Async)
	{
		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		var cancelClosing = true;
		var dispatchedClosing = false;
		nativeWindow.addEventListener(Event.CLOSING, function(event:Event):Void
		{
			dispatchedClosing = true;
			if (cancelClosing)
			{
				event.preventDefault();
			}
		});
		var dispatchedClose = false;
		nativeWindow.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			dispatchedClose = true;
		});
		nativeWindow.activate();
		Assert.isFalse(nativeWindow.closed);
		Assert.isFalse(dispatchedClosing);
		Assert.isFalse(dispatchedClose);
		// normally, closing a window programmatically doesn't dispatch
		// Event.CLOSING. the event is intended to be dispatched if the user
		// closes it interactively. however, by bypassing NativeWindow.close(),
		// and using Lime's version of close(), it's like simulating the user
		// closing the window interactively.
		@:privateAccess nativeWindow.__window.close();
		Lib.setTimeout(function():Void
		{
			if (async.timedOut)
			{
				return;
			}
			Assert.isFalse(nativeWindow.closed);
			Assert.isTrue(dispatchedClosing);
			Assert.isFalse(dispatchedClose);
			cancelClosing = false;
			dispatchedClosing = false;
			@:privateAccess nativeWindow.__window.close();
			Lib.setTimeout(function():Void
			{
				if (async.timedOut)
				{
					return;
				}
				Assert.isTrue(nativeWindow.closed);
				Assert.isTrue(dispatchedClosing);
				Assert.isTrue(dispatchedClose);
				async.done();
			}, 250);
		}, 250);
	}
	#end

	// Older versions of Haxe leave out the reading of a property whose value nobody takes
	private static function read(value:Dynamic):Void {}

	private function raises(id:Int, message:String, call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail("Nothing was thrown, instead of: " + message);
		}
		catch (error:Error)
		{
			Assert.equals(id, error.errorID);
			Assert.equals(message, error.message);
		}
	}

	private function create(owner:NativeWindow = null):NativeWindow
	{
		var options = new NativeWindowInitOptions();
		options.owner = owner;
		var nativeWindow = new NativeWindow(options);
		nativeWindow.bounds = new Rectangle(20, 20, 200, 100);
		return nativeWindow;
	}

	// AIR 32 gives the values below, on a desktop that is shown

	public function test_supports():Void
	{
		#if (flash || ((lime >= "8.4.0") && windows))
		Assert.isTrue(NativeWindow.supportsNotification);
		Assert.isTrue(NativeWindow.supportsTransparency);
		#elseif (lime < "8.4.0")
		Assert.isFalse(NativeWindow.supportsNotification);
		Assert.isFalse(NativeWindow.supportsTransparency);
		#else
		Assert.isTrue(NativeWindow.supportsNotification);
		#end
	}

	public function test_systemSizes():Void
	{
		var nativeWindow = create();
		Assert.isTrue(NativeWindow.systemMinSize.equals(nativeWindow.minSize));
		Assert.isTrue(NativeWindow.systemMaxSize.equals(nativeWindow.maxSize));
		Assert.isTrue(NativeWindow.systemMaxSize.x > NativeWindow.systemMinSize.x);
		Assert.isFalse(NativeWindow.systemMinSize == NativeWindow.systemMinSize);
		Assert.isFalse(NativeWindow.systemMaxSize == NativeWindow.systemMaxSize);
		nativeWindow.close();
	}

	public function test_initOptions():Void
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var options = new NativeWindowInitOptions();
		Assert.equals("auto", Std.string(options.renderMode));
		Assert.equals(NativeWindowSystemChrome.STANDARD, options.systemChrome);
		Assert.equals(NativeWindowType.NORMAL, options.type);

		for (renderMode in ["cpu", "direct", "gpu", "auto"])
		{
			options.renderMode = cast renderMode;
			Assert.equals(renderMode, Std.string(options.renderMode));
		}

		#if flash
		var message = "Error #2004: One of the parameters is invalid.";
		raises(2004, message, function() options.renderMode = cast "xx");
		raises(2004, message, function() options.renderMode = null);
		raises(2004, message, function() options.systemChrome = cast "xx");
		raises(2004, message, function() options.systemChrome = null);
		raises(2004, message, function() options.type = cast "xx");
		raises(2004, message, function() options.type = null);
		#end
		Assert.equals("auto", Std.string(options.renderMode));
		Assert.equals(NativeWindowSystemChrome.STANDARD, options.systemChrome);
		Assert.equals(NativeWindowType.NORMAL, options.type);
	}

	#if !flash
	public function test_initOptions_any():Void
	{
		// OpenFL has never thrown an error for a value, and makes the window that it makes without it
		var options = new NativeWindowInitOptions();
		for (value in [null, "xx"])
		{
			var systemChrome:NativeWindowSystemChrome = value;
			var type:NativeWindowType = value;
			options.renderMode = value;
			options.systemChrome = systemChrome;
			options.type = type;
			Assert.equals(value, options.renderMode);
			Assert.equals(systemChrome, options.systemChrome);
			Assert.equals(type, options.type);
			var nativeWindow = new NativeWindow(options);
			Assert.isFalse(nativeWindow.closed);
			Assert.isFalse(nativeWindow.transparent);
			Assert.equals(systemChrome, nativeWindow.systemChrome);
			if (value == null) Assert.equals(NativeWindowType.NORMAL, nativeWindow.type);
			nativeWindow.width = 200;
			nativeWindow.activate();
			nativeWindow.close();
		}
	}

	public function test_new_withOptionsThatDoNotGoTogether_openfl():Void
	{
		// Neither has it for these. A window with system chrome is not transparent
		var options = new NativeWindowInitOptions();
		options.transparent = true;
		var nativeWindow = new NativeWindow(options);
		Assert.isFalse(nativeWindow.transparent);
		#if (lime >= "8.4.0")
		Assert.isFalse(@:privateAccess nativeWindow.__window.__attributes.transparent);
		#end
		Assert.equals(NativeWindowSystemChrome.STANDARD, nativeWindow.systemChrome);
		nativeWindow.close();

		options.type = NativeWindowType.LIGHTWEIGHT;
		nativeWindow = new NativeWindow(options);
		Assert.isFalse(nativeWindow.transparent);
		Assert.equals(NativeWindowType.LIGHTWEIGHT, nativeWindow.type);
		Assert.equals(NativeWindowSystemChrome.STANDARD, nativeWindow.systemChrome);
		nativeWindow.close();
	}
	#end

	public function test_new_withOptionsThatDoNotGoTogether():Void
	{
		var options = new NativeWindowInitOptions();
		#if flash
		options.transparent = true;
		raises(0, 'Illegal window settings.  Transparent windows are only supported when systemChrome is set to "none".',
			function() new NativeWindow(options));

		options.transparent = false;
		options.type = NativeWindowType.LIGHTWEIGHT;
		raises(0, 'Illegal window settings.  Lightweight windows are only supported when systemChrome is set to "none".',
			function() new NativeWindow(options));
		#end

		options.type = NativeWindowType.LIGHTWEIGHT;
		options.transparent = true;
		options.systemChrome = NativeWindowSystemChrome.NONE;
		var nativeWindow = new NativeWindow(options);
		Assert.isTrue(nativeWindow.transparent);
		#if (!flash && lime >= "8.4.0")
		Assert.isTrue(@:privateAccess nativeWindow.__window.__attributes.transparent);
		#end
		Assert.equals(NativeWindowType.LIGHTWEIGHT, nativeWindow.type);
		nativeWindow.close();

		options.type = NativeWindowType.UTILITY;
		options.transparent = false;
		nativeWindow = new NativeWindow(options);
		Assert.isFalse(nativeWindow.transparent);
		Assert.equals(NativeWindowType.UTILITY, nativeWindow.type);
		nativeWindow.close();
	}

	public function test_alwaysInFront():Void
	{
		var owner = create();
		var owned = create(owner);
		var ownedByOwned = create(owned);
		Assert.isFalse(owned.alwaysInFront);

		// A window is in front of the others with its owner, whatever its own setting is
		owned.alwaysInFront = true;
		Assert.isFalse(owner.alwaysInFront);
		Assert.isFalse(owned.alwaysInFront);
		Assert.isFalse(ownedByOwned.alwaysInFront);

		owner.alwaysInFront = true;
		Assert.isTrue(owned.alwaysInFront);
		owned.alwaysInFront = false;
		Assert.isTrue(owned.alwaysInFront);
		var late = create(owner);
		Assert.isTrue(late.alwaysInFront);
		#if (!flash && lime >= "8.4.0")
		for (nativeWindow in [owner, owned, ownedByOwned, late])
		{
			Assert.isTrue(nativeWindow.stage.window.alwaysOnTop);
		}
		#end

		owner.alwaysInFront = false;
		Assert.isFalse(owned.alwaysInFront);
		Assert.isFalse(late.alwaysInFront);
		#if (!flash && lime >= "8.4.0")
		for (nativeWindow in [owner, owned, ownedByOwned, late])
		{
			Assert.isFalse(nativeWindow.stage.window.alwaysOnTop);
		}
		#end
		owner.close();
	}

	#if (flash || lime >= "8.4.0")
	public function test_order():Void
	{
		var a = create();
		var b = create();
		var owned = create(a);
		var hidden = create();

		// Nothing is ordered that is not seen
		Assert.isFalse(hidden.orderToFront());
		Assert.isFalse(hidden.orderToBack());
		Assert.isFalse(hidden.orderInFrontOf(null));
		Assert.isFalse(hidden.orderInBackOf(null));

		a.visible = b.visible = owned.visible = true;

		if (#if flash !a.orderInFrontOf(b) || !a.orderToFront() #else !a.stage.window.orderAbove(b.stage.window) #end)
		{
			// AIR refuses this too on a desktop that is not shown, and Lime on a system without it
			Assert.pass("Skipping the order of windows");
			a.close();
			b.close();
			hidden.close();
			return;
		}

		Assert.isTrue(a.orderInFrontOf(b));
		Assert.isTrue(a.orderToFront());
		checkOrder([b, a, owned]);
		Assert.isTrue(b.orderToFront());
		checkOrder([a, owned, b]);
		Assert.isTrue(b.orderToBack());
		checkOrder([b, a, owned]);
		Assert.isTrue(b.orderInFrontOf(a));
		checkOrder([a, b, owned]);
		Assert.isTrue(b.orderInBackOf(a));
		checkOrder([b, a, owned]);
		Assert.isTrue(a.orderInBackOf(b));
		checkOrder([a, owned, b]);
		Assert.isTrue(a.orderInFrontOf(b));
		checkOrder([b, a, owned]);

		// A window is in front of its owner, and only other windows can be ordered against it
		Assert.isTrue(owned.orderInFrontOf(a));
		Assert.isFalse(owned.orderInBackOf(a));
		Assert.isFalse(a.orderInFrontOf(owned));
		checkOrder([b, a, owned]);
		Assert.isTrue(owned.orderToBack());
		checkOrder([a, owned, b]);

		Assert.isFalse(a.orderInFrontOf(a));
		Assert.isTrue(a.orderInBackOf(a));
		Assert.isFalse(hidden.orderInFrontOf(a));
		Assert.isFalse(hidden.orderInBackOf(a));
		Assert.isFalse(a.orderInFrontOf(hidden));
		Assert.isFalse(a.orderInBackOf(hidden));
		Assert.isFalse(hidden.visible);
		raises(1009, "Error #1009: Cannot access a property or method of a null object reference.", function() a.orderInFrontOf(null));
		raises(1009, "Error #1009: Cannot access a property or method of a null object reference.", function() a.orderInBackOf(null));
		checkOrder([a, owned, b]);

		a.alwaysInFront = true;
		Assert.isTrue(b.orderInFrontOf(a));
		Assert.isTrue(a.orderInBackOf(b));
		a.close();
		b.close();
		hidden.close();
	}

	#if !flash
	// The order the application's windows are in, for those that are named
	private function order(windows:Array<NotedWindow>):String
	{
		var names = [];
		for (nativeWindow in @:privateAccess NativeWindow.__order)
		{
			for (window in windows)
			{
				if (@:privateAccess nativeWindow.__window == window) names.push(window.name);
			}
		}
		return names.join(" ");
	}

	public function test_order_isAskedOfTheSystem():Void
	{
		var a = create();
		var b = create();
		var owned = create(a);
		var deep = create(owned);
		var other = create(b);
		var application = NativeApplication.nativeApplication;
		var activeWindow = application.activeWindow;
		var windows = [
			NotedWindow.replace(a, "a"),
			NotedWindow.replace(b, "b"),
			NotedWindow.replace(owned, "owned"),
			NotedWindow.replace(deep, "deep"),
			NotedWindow.replace(other, "other")
		];
		NotedWindow.log = [];

		// Where a window goes, those it owns go too, and theirs
		Assert.isTrue(a.orderInFrontOf(b));
		NotedWindow.check(["a above b", "owned above a", "deep above owned"]);
		Assert.equals("b a owned deep other", order(windows));
		Assert.isTrue(a.orderInBackOf(b));
		NotedWindow.check(["a below b", "owned above a", "deep above owned"]);
		Assert.equals("a owned deep b other", order(windows));
		Assert.isTrue(b.orderToBack());
		NotedWindow.check(["b to back", "other above b"]);
		Assert.equals("b other a owned deep", order(windows));

		// Whoever owns the other's owner must stay behind it, and any other window need not
		Assert.isFalse(a.orderInFrontOf(deep));
		Assert.isFalse(deep.orderInBackOf(a));
		NotedWindow.check([]);
		Assert.isTrue(b.orderInFrontOf(deep));
		NotedWindow.check(["b above deep", "other above b"]);
		Assert.isTrue(b.orderInBackOf(a));
		NotedWindow.check(["b below a", "other above b"]);

		// An active application's window goes in front of its others, wherever other applications' windows are
		@:privateAccess application.__activeWindow = b;
		Assert.isTrue(other.orderToFront());
		NotedWindow.check(["other above deep"]);
		Assert.isTrue(deep.orderToFront());
		NotedWindow.check(["deep above other"]);
		Assert.isTrue(deep.orderToFront());
		NotedWindow.check(["deep above other"]);

		// Those that are always in front are in front of all others, and are ordered among themselves
		other.alwaysInFront = true;
		NotedWindow.check([]);
		b.alwaysInFront = true;
		NotedWindow.check(["b on top", "other on top"]);
		b.alwaysInFront = true;
		NotedWindow.check([]);
		other.orderToFront();
		NotedWindow.check(["other above b"]);
		a.orderToFront();
		NotedWindow.check(["a above deep", "owned above a", "deep above owned"]);
		b.alwaysInFront = false;
		NotedWindow.check(["b not on top", "other not on top"]);

		// The active window goes in front of the windows of other applications as well, as does any window while there
		// is none
		Assert.isTrue(b.orderToFront());
		NotedWindow.check(["b on top", "b not on top", "other above b"]);
		@:privateAccess application.__activeWindow = null;
		Assert.isTrue(a.orderToFront());
		NotedWindow.check(["a on top", "a not on top", "owned above a", "deep above owned"]);
		Assert.equals("b other a owned deep", order(windows));

		// Windows that are not seen are left alone
		@:privateAccess application.__activeWindow = a;
		owned.visible = deep.visible = false;
		Assert.isTrue(b.orderToFront());
		NotedWindow.check(["b above a", "other above b"]);
		Assert.isTrue(a.orderToBack());
		NotedWindow.check(["a to back"]);
		@:privateAccess windows[0].__minimized = true;
		Assert.isFalse(a.orderToFront());
		Assert.isFalse(a.orderToBack());
		Assert.isFalse(a.orderInFrontOf(b));
		Assert.isFalse(b.orderInFrontOf(a));
		Assert.isFalse(a.orderInBackOf(b));
		Assert.isFalse(b.orderInBackOf(a));
		NotedWindow.check([]);
		@:privateAccess windows[0].__minimized = false;

		// A window that is shown is in front of the others, and one that is seen already stays where it is
		var before = order(windows);
		a.visible = true;
		b.visible = true;
		Assert.equals(before, order(windows));
		a.visible = false;
		Assert.equals(before, order(windows));
		a.visible = true;
		Assert.equals(StringTools.trim(StringTools.replace(" " + before, " a ", " ")) + " a", order(windows));
		NotedWindow.check([]);

		// What the system refuses changes nothing
		before = order(windows);
		windows[0].refuses = true;
		@:privateAccess application.__activeWindow = b;
		Assert.isFalse(a.orderInFrontOf(b));
		Assert.isFalse(a.orderInBackOf(b));
		Assert.isFalse(a.orderToBack());
		Assert.isFalse(a.orderToFront());
		NotedWindow.check(["a above b", "a below b", "a to back", "a above other"]);
		Assert.equals(before, order(windows));

		@:privateAccess application.__activeWindow = activeWindow;
		for (window in windows) window.putBack();
		a.close();
		b.close();
	}
	#end

	private function checkOrder(expected:Array<NativeWindow>, ?pos:haxe.PosInfos):Void
	{
		#if flash
		Assert.pass("AIR does not say in which order windows are");
		#else
		var order = @:privateAccess NativeWindow.__order.filter(function(nativeWindow) return expected.indexOf(nativeWindow) > -1);
		Assert.equals([for (i in 0...expected.length) i].join(","), [for (nativeWindow in expected) order.indexOf(nativeWindow)].join(","), null, pos);
		#end
	}
	#end

	public function test_startResize():Void
	{
		var nativeWindow = create();
		Assert.isTrue(nativeWindow.startResize(NativeWindowResize.NONE) == #if (flash || lime >= "8.4.0") true #else false #end);

		#if (flash || lime >= "8.4.0")
		raises(2004, "Error #2004: One of the parameters is invalid.", function() nativeWindow.startResize(cast "xx"));
		#end
		nativeWindow.close();
	}

	public function test_notifyUser():Void
	{
		var nativeWindow = create();
		nativeWindow.notifyUser(NotificationType.INFORMATIONAL);
		nativeWindow.notifyUser(NotificationType.CRITICAL);
		raises(2007, "Error #2007: Parameter value must be non-null.", function() nativeWindow.notifyUser(null));
		#if (!flash && lime >= "8.4.0")
		var window = NotedWindow.replace(nativeWindow, "it");
		NotedWindow.log = [];
		nativeWindow.notifyUser(NotificationType.INFORMATIONAL);
		nativeWindow.notifyUser(NotificationType.CRITICAL);
		NotedWindow.check(["it flashes briefly", "it flashes until focused"]);
		window.putBack();
		#end
		nativeWindow.close();
	}

	public function test_globalToScreen():Void
	{
		var options = new NativeWindowInitOptions();
		options.systemChrome = NativeWindowSystemChrome.NONE;
		var nativeWindow = new NativeWindow(options);
		nativeWindow.x = 50;
		nativeWindow.y = 60;
		var point = new Point(10, 20);
		var result = nativeWindow.globalToScreen(point);
		Assert.isFalse(result == point);
		Assert.equals("60,80", result.x + "," + result.y);
		Assert.equals("10,20", point.x + "," + point.y);
		Assert.isNull(nativeWindow.globalToScreen(null));

		#if (!flash && lime >= "8.4.0")
		// On a display with two pixels to a point, the stage is drawn twice as large, and the desktop still has points
		var window = NotedWindow.replace(nativeWindow, "it");
		@:privateAccess
		{
			window.__scale = 2;
			window.__x = 50;
			window.__y = 60;
			var matrix = nativeWindow.stage.__displayMatrix;
			nativeWindow.stage.__displayMatrix = new Matrix(2, 0, 0, 2, 0, 0);
			result = nativeWindow.globalToScreen(point);
			nativeWindow.stage.__displayMatrix = matrix;
		}
		Assert.equals("60,80", result.x + "," + result.y);
		window.putBack();
		#end
		nativeWindow.close();
	}

	@:timeout(5000)
	public function test_closedWindow(async:Async):Void
	{
		var nativeWindow = create();
		var closed = 0;
		nativeWindow.addEventListener(Event.CLOSE, function(event:Event):Void
		{
			closed++;
		});
		nativeWindow.close();
		Lib.setTimeout(function():Void
		{
			if (async.timedOut) return;

			Assert.isTrue(nativeWindow.closed);
			// These do nothing, and say nothing
			nativeWindow.close();
			Assert.equals(1, closed);
			Assert.isFalse(nativeWindow.orderToFront());
			Assert.isFalse(nativeWindow.orderToBack());
			Assert.isFalse(nativeWindow.alwaysInFront);
			nativeWindow.notifyUser(NotificationType.CRITICAL);
			#if !flash
			nativeWindow.alwaysInFront = true;
			#end
			var other = create();
			other.visible = true;
			Assert.isFalse(nativeWindow.orderInFrontOf(other));
			Assert.isFalse(nativeWindow.orderInBackOf(other));
			Assert.isFalse(other.orderInFrontOf(nativeWindow));
			Assert.isFalse(other.orderInBackOf(nativeWindow));
			other.close();

			var message = "Error #3200: Cannot perform operation on closed window.";
			raises(3200, message, function() nativeWindow.minimize());
			raises(3200, message, function() nativeWindow.startResize());
			raises(3200, message, function() nativeWindow.startMove());
			raises(3200, message, function() read(nativeWindow.type));
			try
			{
				nativeWindow.minimize();
			}
			catch (error:Error)
			{
				Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (error, IllegalOperationError));
			}
			async.done();
		}, 250);
	}

	public function test_supportsMenu():Void
	{
		#if (flash || lime < "8.4.0")
		Assert.equals(#if flash true #else false #end, NativeWindow.supportsMenu);
		#else
		// AIR 32 gives true on Windows, where Lime has menu bars too
		Assert.equals(lime.ui.Window.supportsMenu, NativeWindow.supportsMenu);
		#if windows
		Assert.isTrue(NativeWindow.supportsMenu);
		#end
		#end
	}

	public function test_menu():Void
	{
		// AIR 32 gives these values
		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		Assert.isNull(nativeWindow.menu);

		var menu = new NativeMenu();
		menu.addSubmenu(new NativeMenu(), "File");
		nativeWindow.menu = menu;
		Assert.equals(menu, nativeWindow.menu);
		Assert.isNull(menu.parent);

		// One menu may be the menu of two windows
		var other = new NativeWindow(new NativeWindowInitOptions());
		other.menu = menu;
		Assert.equals(menu, nativeWindow.menu);
		Assert.equals(menu, other.menu);
		other.close();

		nativeWindow.menu = null;
		Assert.isNull(nativeWindow.menu);

		// A closed window keeps its menu, and can be given another
		nativeWindow.menu = menu;
		nativeWindow.close();
		Assert.equals(menu, nativeWindow.menu);
		menu = new NativeMenu();
		nativeWindow.menu = menu;
		Assert.equals(menu, nativeWindow.menu);
	}

	#if (!flash && lime >= "8.4.0")
	private function labels(nativeWindow:NativeWindow):String
	{
		var menu = nativeWindow.stage.window.menu;
		return menu != null ? [for (item in menu.items) item.label].join(",") : null;
	}

	public function test_menuBarOfTheWindow():Void
	{
		if (!NativeWindow.supportsMenu)
		{
			Assert.pass("Skipping the menu bar of a window");
			return;
		}

		var nativeWindow = new NativeWindow(new NativeWindowInitOptions());
		var other = new NativeWindow(new NativeWindowInitOptions());
		Assert.isNull(labels(nativeWindow));

		var menu = new NativeMenu();
		menu.addSubmenu(new NativeMenu(), "File");
		nativeWindow.menu = menu;
		other.menu = menu;
		Assert.equals("File", labels(nativeWindow));
		Assert.equals("File", labels(other));

		// A change is shown at once, in both
		var edit = menu.addSubmenu(new NativeMenu(), "Edit");
		edit.label = "Edit 2";
		Assert.equals("File,Edit 2", labels(nativeWindow));
		Assert.equals("File,Edit 2", labels(other));

		// Neither a menu that was replaced nor that of a closed window is brought up to date
		var second = new NativeMenu();
		second.addSubmenu(new NativeMenu(), "Second");
		nativeWindow.menu = second;
		Assert.equals("Second", labels(nativeWindow));
		Assert.equals(1, @:privateAccess menu.__views.length);
		other.close();
		Assert.equals(0, @:privateAccess menu.__views.length);
		other.menu = second;
		Assert.equals(1, @:privateAccess second.__views.length);

		nativeWindow.menu = null;
		Assert.isNull(labels(nativeWindow));
		Assert.equals(0, @:privateAccess second.__views.length);
		nativeWindow.close();
	}

	public function test_noMenuBarWithoutSystemChrome():Void
	{
		var options = new NativeWindowInitOptions();
		options.systemChrome = NativeWindowSystemChrome.NONE;
		var nativeWindow = new NativeWindow(options);
		var menu = new NativeMenu();
		menu.addSubmenu(new NativeMenu(), "File");
		nativeWindow.menu = menu;
		Assert.equals(menu, nativeWindow.menu);
		Assert.isNull(labels(nativeWindow));
		nativeWindow.close();
	}
	#end
}

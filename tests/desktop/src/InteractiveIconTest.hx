package;

import openfl.desktop.Icon;
import openfl.desktop.InteractiveIcon;
import openfl.desktop.NativeApplication;
import openfl.desktop.NativeWindowIcon;
import openfl.desktop.SystemTrayIcon;
import openfl.display.BitmapData;
import openfl.display.NativeMenu;
import openfl.errors.Error;
import utest.Assert;
import utest.Test;
#if (!flash && lime >= "8.4.0")
import lime.ui.DockIcon as LimeDockIcon;
import lime.ui.MouseButton;
import lime.ui.TrayIcon;
import openfl.desktop.DockIcon;
import openfl.desktop.NotificationType;
import openfl.display.NativeMenuItem;
import openfl.events.EventType;
import openfl.events.MouseEvent;
import openfl.events.ScreenMouseEvent;
#end

/**
	The expected values are those of AIR 32 on Windows.
**/
#if !flash
#if (lime >= "8.4.0")
@:access(lime.ui.TrayIcon)
@:access(openfl.desktop.DockIcon)
#end
@:access(openfl.desktop.InteractiveIcon)
@:access(openfl.desktop.SystemTrayIcon)
@:access(openfl.events.MouseEvent)
#end
class InteractiveIconTest extends Test
{
	private function icon():InteractiveIcon
	{
		return NativeApplication.nativeApplication.icon;
	}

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

	// The systems that have neither kind of icon, and Lime older than 8.4
	private function skip():Bool
	{
		if (icon() != null) return false;
		Assert.isFalse(NativeApplication.supportsDockIcon);
		Assert.isFalse(NativeApplication.supportsSystemTrayIcon);
		return true;
	}

	public function test_icon()
	{
		if (skip()) return;

		Assert.isTrue(NativeApplication.supportsDockIcon != NativeApplication.supportsSystemTrayIcon);
		Assert.isTrue(icon() == icon());
		#if windows
		Assert.isTrue(NativeApplication.supportsSystemTrayIcon);
		#end
		Assert.equals(NativeApplication.supportsSystemTrayIcon, #if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (icon(), SystemTrayIcon));
		Assert.equals(0, icon().width);
		Assert.equals(0, icon().height);
		Assert.equals(0, icon().bitmaps.length);
	}

	public function test_Icon_bitmaps()
	{
		for (icon in ([new Icon(), new NativeWindowIcon()] : Array<Icon>))
		{
			Assert.isNull(icon.bitmaps);
		}

		var icon = new Icon();
		var bitmaps = [new BitmapData(3, 4)];
		icon.bitmaps = bitmaps;
		Assert.isTrue(icon.bitmaps == bitmaps);
		icon.bitmaps = null;
		Assert.isNull(icon.bitmaps);
	}

	public function test_NativeWindowIcon()
	{
		// AIR 32 ends when a program reads the width or the height of one
		var icon = new NativeWindowIcon();
		Assert.isTrue((icon is InteractiveIcon));
		Assert.isNull(icon.bitmaps);
		#if !flash
		Assert.equals(0, icon.width);
		Assert.equals(0, icon.height);
		#end
	}

	public function test_bitmaps_areCopied()
	{
		if (skip()) return;

		var bitmaps = [new BitmapData(16, 16, false, 0x123456), new BitmapData(32, 32)];
		icon().bitmaps = bitmaps;
		Assert.equals(2, icon().bitmaps.length);
		Assert.isFalse(icon().bitmaps[0] == bitmaps[0]);
		Assert.isFalse(icon().bitmaps[0] == icon().bitmaps[0]);
		Assert.equals(0x123456, icon().bitmaps[0].getPixel(0, 0));

		bitmaps.push(bitmaps[0]);
		icon().bitmaps.push(bitmaps[0]);
		Assert.equals(2, icon().bitmaps.length);

		icon().bitmaps = [];
		Assert.equals(0, icon().bitmaps.length);
		Assert.equals(0, icon().width);
		Assert.equals(0, icon().height);
	}

	public function test_bitmaps_theClosestIsShown()
	{
		if (skip()) return;

		if (!NativeApplication.supportsSystemTrayIcon)
		{
			Assert.pass("AIR gave these sizes for a tray icon");
			return;
		}

		for (sizes in [
			"48x20 32x32 16x16 > 16x16",
			"32x32 > 32x32",
			"20x20 12x12 > 20x20",
			"12x12 20x20 > 12x12",
			"8x8 32x32 > 8x8",
			"32x32 8x8 > 8x8",
			"24x8 17x17 > 17x17",
			"16x64 20x20 > 20x20",
			"20x20 16x64 > 20x20",
			"20x20 64x16 > 20x20",
			"20x20 18x40 > 20x20",
			"15x15 16x90 90x16 > 15x15",
			"8x8 4x4 > 8x8",
			"24x24 128x128 48x48 > 24x24"
		])
		{
			var parts = sizes.split(" > ");
			icon().bitmaps = [
				for (size in parts[0].split(" ")) new BitmapData(Std.parseInt(size.split("x")[0]), Std.parseInt(size.split("x")[1]), true, 0xFF00FF00)
			];
			Assert.equals(sizes, parts[0] + " > " + icon().width + "x" + icon().height);
		}

		icon().bitmaps = [];
	}

	public function test_bitmaps_thatAreNone()
	{
		if (skip()) return;

		icon().bitmaps = [new BitmapData(16, 16)];
		var disposed = new BitmapData(16, 16);
		disposed.dispose();
		// HashLink lets no String into an array of BitmapData
		var wrongs:Array<Dynamic> = [null, #if !hl "a", #end disposed];

		#if flash
		raises(2007, "Error #2007: Parameter bitmaps must be non-null.", function() icon().bitmaps = null);

		for (wrong in wrongs)
		{
			raises(2005, "Error #2005: Parameter 0 is of the incorrect type. Should be type BitmapData.", function() icon().bitmaps = [wrong]);
		}

		Assert.equals(1, icon().bitmaps.length);
		Assert.equals(16, icon().width);
		#else
		// OpenFL keeps what it is given, as it always has, and shows an icon if there is one in it
		icon().bitmaps = null;
		Assert.isNull(icon().bitmaps);
		Assert.equals(0, icon().width);

		for (wrong in wrongs)
		{
			icon().bitmaps = [wrong];
			Assert.equals(1, icon().bitmaps.length);
			Assert.isTrue(icon().bitmaps[0] == wrong);
			Assert.equals(0, icon().width);
			Assert.equals(0, icon().height);
			icon().bitmaps = [wrong, new BitmapData(20, 20), wrong];
			Assert.equals(3, icon().bitmaps.length);
			Assert.equals(20, icon().width);
			Assert.equals(20, icon().height);
		}
		#end
		icon().bitmaps = [];
	}

	public function test_tooltip()
	{
		if (skip()) return;

		if (!NativeApplication.supportsSystemTrayIcon)
		{
			Assert.pass("Only a tray icon has a tooltip");
			return;
		}

		var icon:SystemTrayIcon = cast icon();
		Assert.equals(63, SystemTrayIcon.MAX_TIP_LENGTH);
		Assert.isNull(icon.tooltip);
		icon.tooltip = "tip";
		Assert.equals("tip", icon.tooltip);
		var long = StringTools.lpad("", "x", 100);
		icon.tooltip = long;
		Assert.equals(long, icon.tooltip);
		icon.tooltip = null;
		Assert.isNull(icon.tooltip);
	}

	public function test_menu()
	{
		if (skip()) return;

		var icon:Dynamic = icon();
		Assert.isNull(icon.menu);
		var menu = new NativeMenu();
		setMenu(menu);
		Assert.isTrue(getMenu() == menu);
		Assert.isNull(menu.parent);
		setMenu(null);
		Assert.isNull(getMenu());
	}

	private function getMenu():NativeMenu
	{
		if (NativeApplication.supportsSystemTrayIcon) return cast(icon(), SystemTrayIcon).menu;
		return cast(icon(), openfl.desktop.DockIcon).menu;
	}

	private function setMenu(menu:NativeMenu):Void
	{
		if (NativeApplication.supportsSystemTrayIcon) cast(icon(), SystemTrayIcon).menu = menu;
		else cast(icon(), openfl.desktop.DockIcon).menu = menu;
	}

	#if (!flash && lime >= "8.4.0")
	private function skipTrayIcon():Bool
	{
		if (NativeApplication.supportsSystemTrayIcon) return false;
		Assert.pass("Skipping the tray icon");
		return true;
	}

	public function test_trayIcon_isThereWithABitmap()
	{
		if (skipTrayIcon()) return;

		var icon:SystemTrayIcon = cast icon();
		Assert.isNull(icon.__trayIcon);
		icon.tooltip = StringTools.lpad("", "x", 64);
		icon.menu = new NativeMenu();
		icon.menu.addItem(new NativeMenuItem("One"));
		Assert.isNull(icon.__trayIcon);

		icon.bitmaps = [new BitmapData(16, 17, false, 0x112233)];
		var trayIcon = icon.__trayIcon;
		Assert.isTrue(TrayIcon.__trayIcons.indexOf(trayIcon) > -1);
		Assert.equals(17, trayIcon.icon.height);
		Assert.equals(0x112233, trayIcon.icon.getPixel(0, 0) >> 8);
		Assert.equals(63, trayIcon.tooltip.length);
		Assert.equals("One", trayIcon.menu.items[0].label);

		icon.bitmaps = [new BitmapData(16, 18)];
		Assert.isTrue(icon.__trayIcon == trayIcon);
		Assert.equals(18, trayIcon.icon.height);

		// A change of the menu is shown at once
		icon.menu.addItem(new NativeMenuItem("Two"));
		Assert.equals(2, trayIcon.menu.items.length);
		var menu = icon.menu;
		icon.menu = new NativeMenu();
		Assert.equals(0, trayIcon.menu.items.length);
		Assert.equals(0, @:privateAccess menu.__views.length);
		Assert.equals(1, @:privateAccess icon.menu.__views.length);

		icon.tooltip = null;
		Assert.isNull(trayIcon.tooltip);
		icon.tooltip = "tip";
		Assert.equals("tip", trayIcon.tooltip);
		icon.menu = null;
		Assert.isNull(trayIcon.menu);

		icon.bitmaps = [];
		Assert.isNull(icon.__trayIcon);
		Assert.equals(-1, TrayIcon.__trayIcons.indexOf(trayIcon));
		icon.bitmaps = [];
		Assert.isNull(icon.__trayIcon);
		icon.tooltip = null;
	}

	public function test_dockIcon()
	{
		// Only macOS shows it, but Lime keeps what it is given everywhere
		var icon = new DockIcon();
		var first = new NativeMenu();
		first.addItem(new NativeMenuItem("One"));
		icon.menu = first;
		Assert.isTrue(icon.menu == first);
		Assert.equals("One", LimeDockIcon.menu.items[0].label);
		icon.menu = new NativeMenu();
		Assert.equals(0, LimeDockIcon.menu.items.length);
		Assert.equals(0, @:privateAccess first.__views.length);
		Assert.equals(1, @:privateAccess icon.menu.__views.length);
		icon.menu = null;
		Assert.isNull(LimeDockIcon.menu);

		icon.bitmaps = [new BitmapData(16, 17), new BitmapData(128, 130)];
		Assert.equals(130, LimeDockIcon.icon.height);
		icon.bitmaps = [];
		Assert.isNull(LimeDockIcon.icon);

		if (Sys.systemName() != "Mac")
		{
			icon.bounce();
			icon.bounce(NotificationType.CRITICAL);
		}
	}

	public function test_trayIcon_events()
	{
		if (skipTrayIcon()) return;

		var icon:SystemTrayIcon = cast icon();
		var log = [];
		var types:Array<EventType<ScreenMouseEvent>> = [
			ScreenMouseEvent.CLICK, ScreenMouseEvent.MOUSE_DOWN, ScreenMouseEvent.MOUSE_UP, ScreenMouseEvent.RIGHT_CLICK, ScreenMouseEvent.RIGHT_MOUSE_DOWN,
			ScreenMouseEvent.RIGHT_MOUSE_UP
		];
		var icon_on = function(event:ScreenMouseEvent):Void
		{
			log.push([
				event.type,
				Std.string(event.screenX),
				Std.string(event.screenY),
				event.buttonDown ? "down" : "up",
				event.ctrlKey ? "ctrl" : "",
				event.altKey ? "alt" : "",
				event.shiftKey ? "shift" : "",
				event.commandKey ? "command" : "",
				event.controlKey ? "control" : ""
			].join(" "));
			Assert.isTrue(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.isTrue(event.target == icon);
		}
		for (type in types)
		{
			icon.addEventListener(type, icon_on);
		}

		icon.bitmaps = [new BitmapData(16, 16)];
		var trayIcon = icon.__trayIcon;
		trayIcon.onMouseDown.dispatch(1, 2, MouseButton.LEFT);
		trayIcon.onMouseUp.dispatch(3, 4, MouseButton.LEFT);
		trayIcon.onClick.dispatch(5, 6);
		MouseEvent.__ctrlKey = true;
		trayIcon.onMouseDown.dispatch(1, 2, MouseButton.RIGHT);
		MouseEvent.__ctrlKey = false;
		MouseEvent.__altKey = true;
		trayIcon.onMouseUp.dispatch(3, 4, MouseButton.RIGHT);
		MouseEvent.__altKey = false;
		MouseEvent.__shiftKey = true;
		trayIcon.onRightClick.dispatch(5, 6);
		MouseEvent.__shiftKey = false;
		MouseEvent.__commandKey = true;
		trayIcon.onClick.dispatch(0, 0);
		MouseEvent.__commandKey = false;
		MouseEvent.__controlKey = true;
		trayIcon.onClick.dispatch(0, 0);
		MouseEvent.__controlKey = false;

		// The middle button has no events
		trayIcon.onMouseDown.dispatch(1, 2, MouseButton.MIDDLE);
		trayIcon.onMouseUp.dispatch(1, 2, MouseButton.MIDDLE);

		Assert.equals([
			"mouseDown 1 2 down     ",
			"mouseUp 3 4 up     ",
			"click 5 6 up     ",
			"rightMouseDown 1 2 up ctrl    ",
			"rightMouseUp 3 4 up  alt   ",
			"rightClick 5 6 up   shift  ",
			"click 0 0 up    command ",
			"click 0 0 up     control"
		].join("\n"), log.join("\n"));

		for (type in types)
		{
			icon.removeEventListener(type, icon_on);
		}
		icon.bitmaps = [];
	}
	#end
}

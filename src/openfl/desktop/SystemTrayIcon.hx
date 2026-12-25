package openfl.desktop;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.display.NativeMenu;
#if (lime >= "8.4.0")
import lime.ui.MouseButton;
import lime.ui.TrayIcon;
import openfl.display._internal.NativeMenuView;
import openfl.events.MouseEvent;
import openfl.events.ScreenMouseEvent;
#end

/**
	The SystemTrayIcon class represents the Windows® taskbar notification area
	(system tray)-style icon.

	_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0 or
	later. On Linux, a click on the icon shows its menu, and none of the events
	are dispatched.

	_Adobe AIR profile support:_ This feature is supported on desktop operating systems,
	but it is not supported on mobile devices or AIR for TV devices. See
	[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
	for more information regarding API support across multiple profiles.

	Not all desktop operating systems have system tray icons. Check
	`NativeApplication.supportsSystemTrayIcon` to determine whether system tray
	icons are supported on the current system.

	An instance of the SystemTrayIcon class cannot be created. Get the object
	representing the system tray icon from the `icon` property of the "global"
	NativeApplication object.

	When system tray icons are supported, the icon will be of type
	SystemTrayIcon. Otherwise, the type of `icon` will be another subclass of
	InteractiveIcon, typically DockIcon.

	Important: Attempting to call a SystemTrayIcon class method on the
	`NativeApplication.icon` object on an operating system for which OpenFL does
	not support system tray icons will generate a run-time exception.

	@event click          Dispatched when the user releases the main mouse button
						  over the icon it was pressed on.
	@event mouseDown      Dispatched when the user presses the main mouse button
						  over the icon.
	@event mouseUp        Dispatched when the user releases the main mouse button
						  over the icon.
	@event rightClick     Dispatched when the user releases the right mouse button
						  over the icon it was pressed on. The menu is shown after
						  it.
	@event rightMouseDown Dispatched when the user presses the right mouse button
						  over the icon.
	@event rightMouseUp   Dispatched when the user releases the right mouse button
						  over the icon.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.events.MouseEvent)
class SystemTrayIcon extends InteractiveIcon
{
	/**
		The permitted length of the system tray icon tooltip.
	**/
	public static #if haxe4 final #else var #end MAX_TIP_LENGTH:Int = 63;

	#if (lime >= "8.4.0")
	@:noCompletion private var __menuView:NativeMenuView;
	@:noCompletion private var __trayIcon:TrayIcon;
	#end

	@:noCompletion public function new()
	{
		super();
	}

	/**
		The system tray icon menu.
	**/
	public var menu(default, set):NativeMenu;

	@:noCompletion private function set_menu(value:NativeMenu):NativeMenu
	{
		menu = value;

		#if (lime >= "8.4.0")
		var previousView = __menuView;
		__menuView = value != null ? new NativeMenuView(value, true) : null;
		if (__trayIcon != null) __trayIcon.menu = value != null ? __menuView.menu : null;
		if (previousView != null) previousView.dispose();
		#end

		return value;
	}

	/**
		The tooltip that pops up for the system tray icon. If the string is
		longer than `SystemTrayIcon.MAX_TIP_LENGTH`, the tip will be truncated.
	**/
	public var tooltip(default, set):String;

	@:noCompletion private function set_tooltip(value:String):String
	{
		tooltip = value;
		#if (lime >= "8.4.0")
		if (__trayIcon != null) __trayIcon.tooltip = __getTip();
		#end
		return value;
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __dispatch(type:String, x:Int, y:Int, buttonDown:Bool):Void
	{
		dispatchEvent(new ScreenMouseEvent(type, true, false, x, y, MouseEvent.__ctrlKey, MouseEvent.__altKey, MouseEvent.__shiftKey, buttonDown,
			MouseEvent.__commandKey, MouseEvent.__controlKey));
	}

	@:noCompletion private function __getTip():String
	{
		return tooltip != null ? tooltip.substr(0, MAX_TIP_LENGTH) : null;
	}

	@:noCompletion private override function __updateBitmap():Void
	{
		if (__bitmap == null)
		{
			// Without a bitmap there is no icon, while Lime would show that of the application
			if (__trayIcon != null) __trayIcon.close();
			__trayIcon = null;
		}
		else if (__trayIcon != null)
		{
			__trayIcon.icon = __bitmap.image;
		}
		else
		{
			__trayIcon = new TrayIcon(__bitmap.image, __getTip());
			__trayIcon.onClick.add(trayIcon_onClick);
			__trayIcon.onMouseDown.add(trayIcon_onMouseDown);
			__trayIcon.onMouseUp.add(trayIcon_onMouseUp);
			__trayIcon.onRightClick.add(trayIcon_onRightClick);
			if (__menuView != null) __trayIcon.menu = __menuView.menu;
		}
	}

	@:noCompletion private function trayIcon_onClick(x:Int, y:Int):Void
	{
		__dispatch(ScreenMouseEvent.CLICK, x, y, false);
	}

	@:noCompletion private function trayIcon_onMouseDown(x:Int, y:Int, button:MouseButton):Void
	{
		if (button == LEFT) __dispatch(ScreenMouseEvent.MOUSE_DOWN, x, y, true);
		else if (button == RIGHT) __dispatch(ScreenMouseEvent.RIGHT_MOUSE_DOWN, x, y, false);
	}

	@:noCompletion private function trayIcon_onMouseUp(x:Int, y:Int, button:MouseButton):Void
	{
		if (button == LEFT) __dispatch(ScreenMouseEvent.MOUSE_UP, x, y, false);
		else if (button == RIGHT) __dispatch(ScreenMouseEvent.RIGHT_MOUSE_UP, x, y, false);
	}

	@:noCompletion private function trayIcon_onRightClick(x:Int, y:Int):Void
	{
		__dispatch(ScreenMouseEvent.RIGHT_CLICK, x, y, false);
	}
	#end
}
#else
#if air
typedef SystemTrayIcon = flash.desktop.SystemTrayIcon;
#end
#end

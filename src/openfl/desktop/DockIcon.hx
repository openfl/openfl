package openfl.desktop;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.display.NativeMenu;
import openfl.errors.IllegalOperationError;
#if (lime >= "8.4.0")
import lime.ui.DockIcon as LimeDockIcon;
import openfl.display._internal.NativeMenuView;
#end

/**
	The DockIcon class represents the macOS-style dock icon.

	You can test for support at run time using the
	`NativeApplication.supportsDockIcon` property.

	_OpenFL target support:_ Except when targeting AIR, this needs Lime 8.4.0 or
	later.

	_Adobe AIR profile support:_ This feature is supported on all desktop
	operating systems, but it is not supported on mobile devices or AIR for TV
	devices. See
	[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
	for more information regarding API support across multiple profiles.

	You can use the DockIcon class to change the appearance of the standard
	icon; for example, to animate the icon or add informational graphics. You
	can also add items to the dock icon menu. The menu items that you add are
	displayed above the standard menu items.

	An instance of the DockIcon class cannot be created. Get the object
	representing the operating system dock icon from `NativeApplication.icon`.

	Not all operating systems have dock icons. Check
	`NativeApplication.supportsDockIcon` to determine whether dock icons are
	supported on the current system. If dock icons are supported, the
	`NativeApplication.icon` property is of type DockIcon. Otherwise, the type
	of `NativeApplication.icon` is another subclass of InteractiveIcon,
	typically SystemTrayIcon.

	Important: Attempting to call a DockIcon class method on the
	`NativeApplication.icon` object on an operating system for which OpenFL does
	not support dock icons generates a run-time exception.
**/
class DockIcon extends InteractiveIcon
{
	#if (lime >= "8.4.0")
	@:noCompletion private var __menuView:NativeMenuView;
	#end

	@:noCompletion public function new()
	{
		super();
	}

	/**
		The system-supplied menu of this dock icon.

		Any items in the menu are displayed above the standard items. The
		standard items cannot be modified or removed.
	**/
	public var menu(default, set):NativeMenu;

	@:noCompletion private function set_menu(value:NativeMenu):NativeMenu
	{
		menu = value;

		#if (lime >= "8.4.0")
		var previousView = __menuView;
		__menuView = value != null ? new NativeMenuView(value, true) : null;
		LimeDockIcon.menu = value != null ? __menuView.menu : null;
		if (previousView != null) previousView.dispose();
		#end

		return value;
	}

	/**
		Notifies the user that an event has occurred that may require attention.

		Calling this method bounces the dock icon if, and only if, the
		application is in the background. If the `priority` is
		`NotificationType.INFORMATIONAL` then the icon bounces once. If the
		priority is `NotificationType.CRITICAL` then the icon bounces until the
		application is brought to the foreground.
	**/
	public function bounce(priority:NotificationType = INFORMATIONAL):Void
	{
		#if (lime >= "8.4.0")
		LimeDockIcon.bounce(priority == CRITICAL);
		#else
		throw new IllegalOperationError("Not supported");
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private override function __getSize():Float
	{
		return 128;
	}

	@:noCompletion private override function __updateBitmap():Void
	{
		LimeDockIcon.icon = __bitmap != null ? __bitmap.image : null;
	}
	#end
}
#else
#if air
typedef DockIcon = flash.desktop.DockIcon;
#end
#end

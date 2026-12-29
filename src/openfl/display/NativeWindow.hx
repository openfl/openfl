package openfl.display;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
import openfl.Lib;
import openfl.desktop.NativeApplication;
import openfl.desktop.NotificationType;
import openfl.display.Stage;
import openfl.display.Window;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.NativeWindowBoundsEvent;
import openfl.events.NativeWindowDisplayStateEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
#if (lime >= "8.4.0")
import lime.ui.WindowEdge;
import lime.ui.WindowFlashMode;
import openfl.display._internal.NativeMenuView;
#end

/**
	The NativeWindow class provides an interface for creating and controlling
	native desktop windows.

	You can test for support at run time on desktop devices using the
	`NativeWindow.isSupported` property.

	_OpenFL target support:_ This feature is supported on all desktop operating
	systems, but is not supported on mobile operating systems, including iOS and
	Android.

	_Adobe AIR profile support:_ This feature is supported on all desktop
	operating systems, but is not supported on mobile devices or AIR for TV
	devices. See
	[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
	for more information regarding API support across multiple profiles.

	A reference to the NativeWindow instance is returned by the window
	constructor. A reference to a NativeWindow instance can also be accessed
	using the `stage.nativeWindow `property of any display object on that
	window's stage:

	```haxe
	var window:NativeWindow = displayObject.stage.nativeWindow;
	```

	The properties of a NativeWindow instance can only be accessed by
	application content. If non-application content attempts to access the
	NativeWindow object, a security error will be thrown.

	Content can be added to a window using the DisplayObjectContainer methods of
	the Stage object such as `addChild()`.

	The following operations on NativeWindow objects are asynchronous:
	`close()`, `maximize()`, `minimize()`, `restore()`, and bounds changes. An
	application can detect when these operations have completed by listening for
	the appropriate events.

	If the `NativeApplication.autoExit` property is `true`, which is the
	default, the application will close when its last window is closed (and all
	close event handlers have returned). If `autoExit` is false, then
	`NativeApplication.nativeApplication.exit()` must be called to terminate the
	application.

	NativeWindow objects will not be garbage collected after the window
	constructor has been called and before `close()` has been called. It is the
	responsibility of the application to close its own windows.

	On non-AIR targets, a window renders with OpenGL or with software (Cairo) as
	its `renderMode` sets. By default, it renders as the main application window
	does. With Lime before 8.4.0, whose windows do not share OpenGL objects,
	additional windows always render with software.
**/
@:access(openfl.desktop.NativeApplication)
@:access(openfl.display.NativeWindowInitOptions)
@:access(openfl.display.Stage)
@:access(openfl.events.Event)
@:access(lime.ui.Window)
class NativeWindow extends EventDispatcher
{
	@:noCompletion private static var ERROR_CLOSED = "Error #3200: Cannot perform operation on closed window.";

	/**
		Indicates whether native windows are supported on the client system.
	**/
	public static var isSupported(get, never):Bool;

	@:noCompletion private static function get_isSupported():Bool
	{
		#if (!sys || !desktop)
		return false;
		#else
		return true;
		#end
	}

	/**
		Indicates whether OpenFL supports native window menus on the current
		computer system.

		When `NativeWindow.supportsMenu` is `true`, a native menu will be
		displayed for a window when a NativeMenu object is assigned to the
		window `menu` property (unless the window `systemChrome` property is
		`NativeWindowSystemChrome.NONE`). Be sure to use the
		`NativeWindow.supportsMenu` property to determine whether the operating
		system supports native window menus. Using other means (such as
		`Capabilities.os`) to determine support can lead to programming errors
		(if some possible target operating systems are not considered).

		Note: Assigning a menu to a window when `NativeWindow.supportsMenu` is
		`false` or when the window `systemChrome` property is
		`NativeWindowSystemChrome.NONE` is allowed, but does nothing.
	**/
	public static var supportsMenu(get, never):Bool;

	@:noCompletion private static function get_supportsMenu():Bool
	{
		#if (lime >= "8.4.0")
		return lime.ui.Window.supportsMenu;
		#else
		return false;
		#end
	}

	/**
		Indicates whether OpenFL can ask for the user's attention through a
		window, with the NativeWindow `notifyUser()` method.

		_OpenFL target support:_ This needs Lime 8.4.0 or later.
	**/
	public static var supportsNotification(get, never):Bool;

	@:noCompletion private static function get_supportsNotification():Bool
	{
		#if (lime >= "8.4.0")
		return isSupported;
		#else
		return false;
		#end
	}

	/**
		Indicates whether OpenFL supports native windows with transparent pixels.

		When `NativeWindow.supportsTransparency` is `true`, transparency in
		pixels of a native window will be honored, if the window transparent
		property is set to `true`. Opacity of all pixels will be set to `1` if
		`NativeWindow.supportsTransparency` is `fals`e, regardless of the value
		of the window transparent property. Fully transparent pixels will render
		as black when `NativeWindow.supportsTransparency` is `false`. Be sure to
		use the `NativeWindow.supportsTransparency` property to determine
		whether the operating system supports transparency. Using other means
		(such as `Capabilities.os`) to determine support can lead to programmin
		 errors (if some possible target operating systems are not considered).

		Note: The value of this property might change while an application is
		running, based on user preferences set for the operating system.

		_OpenFL target support:_ This needs Lime 8.4.0 or later, and is `false`
		on Linux, where it depends on the window manager. A window that asks for
		transparency gets it there too, where the window manager allows it.
	**/
	public static var supportsTransparency(get, never):Bool;

	@:noCompletion private static function get_supportsTransparency():Bool
	{
		#if ((lime >= "8.4.0") && (windows || mac))
		return isSupported;
		#else
		return false;
		#end
	}

	/**
		The largest size a window can have, as a new Point object each time. A
		new window has it as its `maxSize`.
	**/
	public static var systemMaxSize(get, never):Point;

	@:noCompletion private static function get_systemMaxSize():Point
	{
		// What a Lime window without a maximum size has
		return new Point(0x7FFFFFFF, 0x7FFFFFFF);
	}

	/**
		The smallest size a window can have, as a new Point object each time. A
		new window has it as its `minSize`.

		_OpenFL target support:_ Except when targeting AIR, this is 0 by 0, as
		the size of a window is that of its content. The system may keep a window
		with system chrome larger than that.
	**/
	public static var systemMinSize(get, never):Point;

	@:noCompletion private static function get_systemMinSize():Point
	{
		return new Point(0, 0);
	}

	// The open windows from the last to the front one, which Lime can't tell
	@:noCompletion private static var __order:Array<NativeWindow> = [];

	@:noCompletion private var __initOptions:NativeWindowInitOptions;
	@:noCompletion private var __window:Window;
	#if (lime < "8.1.0")
	@:noCompletion private var __opened:Bool = false;
	@:noCompletion private var __pendingWidth:Int = 400;
	@:noCompletion private var __pendingHeight:Int = 228;
	#end
	@:noCompletion private var __type:NativeWindowType = NORMAL;
	@:noCompletion private var __closed:Bool = false;
	@:noCompletion private var __previousX:Int;
	@:noCompletion private var __previousY:Int;
	@:noCompletion private var __previousWidth:Int;
	@:noCompletion private var __previousHeight:Int;
	@:noCompletion private var __previousDisplayState:NativeWindowDisplayState;
	@:noCompletion private var __active:Bool = false;
	@:noCompletion private var __alwaysInFront:Bool = false;
	@:noCompletion private var __ownedWindows:Vector<NativeWindow> = new Vector();
	@:noCompletion private var __skipClosingEvent:Bool = false;
	// While the listeners of closing run, and whether one of them called close()
	@:noCompletion private var __isClosing:Bool = false;
	@:noCompletion private var __closeRequested:Bool = false;
	@:noCompletion private var __mouseButtonDown:Bool = false;
	@:noCompletion private var __moveInProgress:Bool = false;
	@:noCompletion private var __moveStartWindowX:Int = 0;
	@:noCompletion private var __moveStartWindowY:Int = 0;
	@:noCompletion private var __lastMouseDownX:Float = 0;
	@:noCompletion private var __lastMouseDownY:Float = 0;
	@:noCompletion private var __moveGrabOffsetX:Float = 0;
	@:noCompletion private var __moveGrabOffsetY:Float = 0;
	@:noCompletion private var __dragOffsetX:Float = 0;
	@:noCompletion private var __dragOffsetY:Float = 0;

	/**
		Creates a new NativeWindow instance and a corresponding operating system
		window.

		The settings defined in the `initOptions` parameter cannot be changed
		after the window is created. AIR throws an error for a transparent
		window with system chrome, and here such a window is not transparent.
		Settings that are valid but not available on the current system will not
		throw an exception. The window capabilities specific to the current
		operating system can be detected, if desired, using the static
		`NativeWindow` members such as `systemMaxSize`.

		The default window size is determined by the operating system, and
		windows are created in an invisible state. To prevent changes to the
		window from being visible, do not change the window `visible` property
		to `true` or call `activate()` until the window changes are finished.

		Note: On non-AIR targets, a `renderMode` of `"cpu"` renders the window
		with software, `"direct"` or `"gpu"` with OpenGL, and `"auto"` as the
		main application window renders.
	**/
	public function new(initOptions:NativeWindowInitOptions)
	{
		super();

		__initOptions = initOptions;
		if (initOptions.type != null) __type = initOptions.type;
		if (__initOptions.__window != null)
		{
			__window = __initOptions.__window;
			#if (lime < "8.1.0")
			__opened = true;
			__pendingWidth = __window.width;
			__pendingHeight = __window.height;
			#end
			NativeApplication.nativeApplication.__activeWindow = this;
		}
		else
		{
			var app = Lib.application;
			__window = app.createWindow({
				allowHighDPI: app.window.__attributes.allowHighDPI,
				alwaysOnTop: false,
				title: "",
				resizable: __initOptions.resizable,
				hidden: #if (lime < "8.1.0") false #else true #end,
				minimized: false,
				maximized: false,
				fullscreen: false,
				frameRate: app.window.stage.frameRate,
				borderless: __initOptions.systemChrome == NONE,
				#if (lime >= "8.4.0")
				transparent: __initOptions.transparent && __initOptions.systemChrome == NONE,
				#end
				context:
				{
					hardware: __usesHardware(app)
				},
				width: #if (lime < "8.1.0") 0 #else 400 #end,
				height: #if (lime < "8.1.0") 0 #else 228 #end
			});
			if (__initOptions.owner != null)
			{
				__initOptions.owner.__ownedWindows.push(this);
				__updateAlwaysInFront();
			}
		}
		__previousX = __window.x;
		__previousY = __window.y;
		#if (lime < "8.1.0")
		__previousWidth = __pendingWidth;
		__previousHeight = __pendingHeight;
		#else
		__previousWidth = __window.width;
		__previousHeight = __window.height;
		#end
		__previousDisplayState = NORMAL;
		__window.stage.nativeWindow = this;

		NativeApplication.nativeApplication.__openedWindows.push(this);
		__order.push(this);
		__window.onActivate.add(window_onActivate);
		__window.onDeactivate.add(window_onDeactivate);
		__window.onFocusIn.add(window_onFocusIn);
		__window.onFocusOut.add(window_onFocusOut);
		__window.onMove.add(window_onMove);
		__window.onResize.add(window_onResize);
		__window.onMinimize.add(window_onMinimize);
		__window.onMaximize.add(window_onMaximize);
		__window.onRestore.add(window_onRestore);
		__window.onClose.add(window_onClose);
		__window.onMouseDown.add(window_onMouseDown, 0x7FFFFFFF);
		__window.onMouseUp.add(window_onMouseUp);
	}

	/**
		Specifies whether this window will always be in front of other windows
		(including those of other applications).

		A window that has an owner is always in front while its owner is, and
		setting its own property changes nothing.

		Notes:

		- Windows that are always in front are ordered among themselves as other
		windows are.
		- _OpenFL target support:_ Except when targeting AIR, Lime 8.4.0 or later
		is needed for this to have an effect.
	**/
	public var alwaysInFront(get, set):Bool;

	@:noCompletion private function get_alwaysInFront():Bool
	{
		return __initOptions.owner != null ? __initOptions.owner.alwaysInFront : __alwaysInFront;
	}

	@:noCompletion private function set_alwaysInFront(value:Bool):Bool
	{
		__alwaysInFront = value;
		__updateAlwaysInFront();
		return value;
	}

	/**
		 Reports the window `type` setting used to create this window.

		The values returned by `NativeWindow.type` will be one of the constants
		defined in the `NativeWindowType` class.

		The `type` setting cannot be changed after a window is created.
	**/
	public var type(get, never):NativeWindowType;

	@:noCompletion private function get_type():NativeWindowType
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __type;
	}

	/**
		The Stage object for this window. The Stage object is the root object in
		the display list architecture used in OpenFL.

		The stage is the root of the display list for the window. Add visual
		display objects to a window by adding them to the stage or to another
		object already in the display list of this stage. The stage dimensions
		are those of the window client area when the window uses system chrome.
		The stage dimensions are equal to the dimensions of the window if
		system chrome is not used.
	**/
	public var stage(get, never):Stage;

	@:noCompletion private function get_stage():Stage
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.stage;
	}

	/**
		The horizontal axis coordinate of this window's top left corner relative
		to the origin of the operating system desktop.

		On systems with more than one monitor, `x` can be negative. If you save
		the value, perhaps to reposition a window at its previous location, you
		should always verify that the window is placed in a usable location when
		the position is restored. Changes in screen resolution or monitor
		arrangement can can result in a window being placed off screen. Use the
		`Screen` class to obtain information about the desktop geometry.

		Changing the `x` property of a window is equivalent to changing the
		location through the `bounds` property.

		On Linux, setting the `x` property is an asynchronous operation.

		To detect the completion of the position change, listen for the `move`
		event, which is dispatched on all platforms.

		Pixel values are rounded to the nearest integer when the x-coordinate
		of a window is changed.
	**/
	public var x(get, set):Float;

	@:noCompletion private function get_x():Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.x;
	}

	@:noCompletion private function set_x(value:Float):Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.x = Std.int(value);
	}

	/**
		The vertical axis coordinate of this window's top left corner relative
		to the upper left corner of the operating system's desktop.

		On systems with more than one monitor, `y` can be negative. If you save
		the value, perhaps to reposition a window at its previous location, you
		should always verify that the window is placed in a usable location when
		the position is restored. Changes in screen resolution or monitor
		arrangement can can result in a window being placed off screen. Use the
		`Screen` class to obtain information about the desktop geometry.

		Changing the `y` property of a window is equivalent to changing the
		location through the `bounds` property.

		On Linux, setting the `y` property is an asynchronous operation.

		To detect the completion of the position change, listen for the `move`
		event, which is dispatched on all platforms.

		Pixel values are rounded to the nearest integer when the y-coordinate of
		a window is changed.
	**/
	public var y(get, set):Float;

	@:noCompletion private function get_y():Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.y;
	}

	@:noCompletion private function set_y(value:Float):Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.y = Std.int(value);
	}

	/**
		The width of this window in pixels.

		The dimensions reported for a native window include any system window
		chrome that is displayed. The width of the usable display area inside a
		window is available from the `Stage.stageWidth` property.

		Changing the `width` property of a window is equivalent to changing the
		width through the `bounds` property.

		If the width specified is less than the minimum or greater than the
		maximum allowed width, then the window width is set to the closest
		legal size. The factors that determine the minimum and maximum width are the following:

		- The `minSize.x` and `maxSize.x` properties of the NativeWindow object
		- The minimum and maximum operating system limits, which are the values
		of `NativeWindow.systemMinSize.x` and `NativeWindow.systemMaxSize.x`.
		- The maximum width of a window in Adobe AIR, which is 4095 pixels (2880
		pixels in AIR 1.5 and earlier).

		On Linux, setting the `width` property is an asynchronous operation.

		To detect the completion of the width change, listen for the `resize`
		event, which is dispatched on all platforms.

		Pixel values are rounded to the nearest integer when the width of a window is changed.
	**/
	public var width(get, set):Float;

	@:noCompletion private function get_width():Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		if (!__opened)
		{
			return __pendingWidth;
		}
		#end
		return __window.width;
	}

	@:noCompletion private function set_width(value:Float):Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		if (!__opened)
		{
			return __pendingWidth = Std.int(value);
		}
		#end
		return __window.width = Std.int(value);
	}

	/**
		The height of this window in pixels.

		The dimensions of a window include any system window chrome that is
		displayed. The height of the usable display area inside a window is
		available from the `Stage.stageHeight` property.

		Changing the `height` property of a window is equivalent to changing the
		height through the `bounds` property.

		If the height specified is less than the minimum or greater than the
		maximum allowed height, then the window height is set to the closest
		legal size. The factors that determine the minimum and maximum height
		are the following:

		- The `minSize.y` and `maxSize.y` properties of the NativeWindow object
		- The minimum and maximum operating system limits, which are the values
		of `NativeWindow.systemMinSize.y` and `NativeWindow.systemMaxSize.y`.
		- The maximum height of a window in Adobe AIR, which is 4095 pixels
		(2880 pixels in AIR 1.5 and earlier).

		On Linux, setting the `height` property is an asynchronous operation.

		To detect the completion of the height change, listen for the `resize`
		event, which is dispatched on all platforms.

		Pixel values are rounded to the nearest integer when the height of a
		window is changed.
	**/
	public var height(get, set):Float;

	@:noCompletion private function get_height():Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		if (!__opened)
		{
			return __pendingHeight;
		}
		#end
		return __window.height;
	}

	@:noCompletion private function set_height(value:Float):Float
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		if (!__opened)
		{
			return __pendingHeight = Std.int(value);
		}
		#end
		return __window.height = Std.int(value);
	}

	/**
		The size and location of this window.

		The dimensions of a window include any system chrome. The dimensions of
		a window's stage are equal to the dimensions of the window, minus the
		size of any system chrome. Changing the width and height of the window
		will change the stage's `stageWidth` and `stageHeight`. The reverse also
		applies; changing the stage dimensions will change the window size.

		A `resize` event is dispatched whenever the width or height of this
		window changes. Likewise, a `move` event is dispatched whenever the
		origin (x,y) of this window changes. On Mac OS and Windows, setting the
		`bounds` property directly will not dispatch a `moving` or `resizing`
		event. However, on Linux the NativeWindow does dispatch a `moving` and
		`resizing` events when you set the `bounds` property.

		Setting the `bounds` property of a window is equivalent to setting its
		`x`, `y`, `width`, and `height` properties. Likewise, setting any of the
		individual dimensions is equivalent to setting the `bounds` property.
		When you set all the dimensions at the same time by using the `bounds`
		property, fewer events are dispatched.

		The order in which the individual dimensions are set is not guaranteed.
		On Linux window managers that do not allow windows to extend off the
		desktop area, a change to an individual property may be blocked even
		though the net affect of applying all the property changes would have
		resulted in a legal window.

		If the width or height specified is less than the minimum or greater
		than the maximum allowed width or height, then the window width or
		height is set to the closest legal size. The factors that determine the
		minimum and maximum width and height are the following:

		- The `minSize` and `maxSize` properties of the NativeWindow object
		- The minimum and maximum operating system limits, which are the values
		of `NativeWindow.systemMinSize` and `NativeWindow.systemMaxSize`.
		- The maximum width and height of a window in Adobe AIR, which are each
		4095 pixels. (In AIR 1.5 and earlier, the maximum width and height of a
		window is 2880 pixels each.)
		- The minimum width and height required by any displayed system chrome.

		Pixel values are rounded to the nearest integer when the position or
		dimensions of a window are changed.
	**/
	public var bounds(get, set):Rectangle;

	@:noCompletion private function get_bounds():Rectangle
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return new Rectangle(__window.x, __window.y, __window.width, __window.height);
	}

	@:noCompletion private function set_bounds(value:Rectangle):Rectangle
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		__window.move(Std.int(value.x), Std.int(value.y));
		__window.resize(Std.int(value.width), Std.int(value.height));
		return new Rectangle(__window.x, __window.y, __window.width, __window.height);
	}

	/**
		The window title.

		The title will appear in the system chrome for the window, if displayed,
		as well as in other system-dependent locations (such as the task bar).
	**/
	public var title(get, set):String;

	@:noCompletion private function get_title():String
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.title;
	}

	@:noCompletion private function set_title(value:String):String
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __window.title = value;
	}

	/**
		The native menu for this window, or `null` for none.

		When `NativeWindow.supportsMenu` is `true`, assigning a `NativeMenu`
		displays it as the window menu (unless `systemChrome` is `NONE`).
		Assigning a menu when `supportsMenu` is `false` is allowed, but does
		nothing.

		The items of the menu should have submenus. A change of the menu is
		displayed at once.

		The menu bar is added to the window, whose stage keeps its size. In
		Adobe AIR, the window keeps its size, and the stage becomes smaller.
	**/
	public var menu(get, set):NativeMenu;

	@:noCompletion private var __menu:NativeMenu;
	#if (lime >= "8.4.0")
	@:noCompletion private var __menuView:NativeMenuView;
	#end

	@:noCompletion private function get_menu():NativeMenu
	{
		return __menu;
	}

	@:noCompletion private function set_menu(value:NativeMenu):NativeMenu
	{
		__menu = value;

		#if (lime >= "8.4.0")
		if (!__closed)
		{
			var previousView = __menuView;
			var isShown = value != null && supportsMenu && systemChrome != NONE;
			__menuView = isShown ? new NativeMenuView(value, true) : null;
			__window.menu = isShown ? __menuView.menu : null;
			if (previousView != null) previousView.dispose();
		}
		#end

		return value;
	}

	/**
		Specifies whether this window is visible.

		An invisible window is not displayed on the desktop, but all window
		properties and methods are valid.

		By default, `visible` is set to false. To display a window, set
		`visible` to `true` or call `NativeWindow.activate()`.

		If this window has an owner, the visible state of that owning window
		determines whether this window is displayed. If the owning window is not
		displayed, then any owned windows are not displayed, even if their
		`visible` properties are `true`.

		Note: On Mac OS X, setting `visible` to `false` on a minimized window
		will not remove the window icon from the dock. If a user subsequently
		clicks the dock icon, the window will return to the visible state and be
		displayed on the desktop.
	**/
	public var visible(get, set):Bool;

	@:noCompletion private function get_visible():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		return __opened;
		#else
		// visible may be null instead of false in some versions of Lime
		return __window.visible == true;
		#end
	}

	@:noCompletion private function set_visible(value:Bool):Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		#if (lime < "8.1.0")
		if (!__opened)
		{
			__opened = true;
			__previousWidth = __pendingWidth;
			__previousHeight = __pendingHeight;
			__window.width = __pendingWidth;
			__window.height = __pendingHeight;
		}
		if (!value)
		{
			throw new IllegalOperationError("Setting NativeWindow visible to false is not supported at this time");
		}
		return __opened;
		#else
		// A window that is shown comes in front of the others
		if (value && !__window.visible) __moveToFrontOfOrder();
		return __window.visible = value;
		#end
	}

	/**
		Reports the system chrome setting used to create this window.

		The values returned by `NativeWindow.systemChrome` will be one of the
		constants defined in the NativeWindowSystemChrome class.

		The system chrome setting cannot be changed after a window is created.
	**/
	public var systemChrome(get, never):NativeWindowSystemChrome;

	@:noCompletion private function get_systemChrome():NativeWindowSystemChrome
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.systemChrome;
	}

	/**
		The display state of this window.
	**/
	public var displayState(get, never):NativeWindowDisplayState;

	@:noCompletion private function get_displayState():NativeWindowDisplayState
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		if (__window.minimized)
		{
			return MINIMIZED;
		}
		else if (__window.maximized)
		{
			return MAXIMIZED;
		}
		return NORMAL;
	}

	/**
		Indicates whether this window is the active application window.

		Use the `activate()` method to make a window active.
	**/
	public var active(get, never):Bool;

	@:noCompletion private function get_active():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __active;
	}

	/**
		Indicates whether this window has been closed.

		Accessing the following properties on a closed window will throw an
		illegal operation error:

		- `title`
		- `bounds`
		- `x`, `y`, `width`, `height`
		- `displayState`
		- `visible`

		Likewise, calling the following methods on a closed window will also
		throw an illegal operation error:

		- `minimize()`
		- `maximize()`
		- `restore()`
		- `startResize()`
		- `startMove()`
	**/
	public var closed(get, never):Bool;

	@:noCompletion private function get_closed():Bool
	{
		return __closed;
	}

	/**
		Reports the maximizable setting used to create this window.

		The `maximizable` setting cannot be changed after a window is created.

		**Note:** Some Linux window managers allow windows to be maximized by
		the user even when the `maximizable` property is set to `false`.
	**/
	public var maximizable(get, never):Bool;

	@:noCompletion private function get_maximizable():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.maximizable;
	}

	/**
		Reports the minimizable setting used to create this window.

		The `minimizable` setting cannot be changed after a window is created.

		**Note:** Some Linux window managers allow windows to be minimizable by
		the user even when the `minimizable` property is set to `false`.
	**/
	public var minimizable(get, never):Bool;

	@:noCompletion private function get_minimizable():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.minimizable;
	}

	/**
		The NativeWindow object that owns this window.

		Window ownership is established when a window is created and cannot be
		changed. To create a window that has an owner, set the owning
		NativeWindow object as the `owner` property of the
		NativeWindowInitOptions object used to create the owned window.

		**Note:** On Linux, some window managers do not display owned windows in
		front of the owning window when the owner is in fullscreen mode.
	**/
	public var owner(get, never):NativeWindow;

	@:noCompletion private function get_owner():NativeWindow
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.owner;
	}

	@:noCompletion private function __usesHardware(app:openfl.display.Application):Bool
	{
		#if (lime >= "8.4.0")
		switch (__initOptions.renderMode)
		{
			case "cpu":
				return false;
			case "direct", "gpu":
				return true;
			default:
				// As in AIR, a window renders as the main window does. Lime says that a context is not
				// hardware where OpenGL itself runs in software, and OpenFL draws with it there too
				var main = app.window;
				return main != null && main.stage != null && main.stage.context3D != null;
		}
		#else
		// Older Lime windows share no OpenGL objects, which OpenFL needs
		return false;
		#end
	}

	/**
		Reports the window `renderMode` setting used to create this window.

		The value returned by `NativeWindow.renderMode` will be one of the
		constants defined in the NativeWindowRenderMode class.

		The `renderMode` setting cannot be changed after a window is created.
	**/
	public var renderMode(get, never):String;

	@:noCompletion private function get_renderMode():String
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.renderMode;
	}

	/**
		Reports the resizable setting used to create this window.

		The `resizable` setting cannot be changed after a window is created.
	**/
	public var resizable(get, never):Bool;

	@:noCompletion private function get_resizable():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.resizable;
	}

	/**
		Reports the transparency setting used to create this window.

		The `transparent` property cannot be changed after a window is created
		 Transparency affects both the visual appearance and the mouse behavior
		 of the window. On Windows and Mac OS X, the window will not capture
		 mouse events when the `alpha` value of the pixel is below a certain
		 threshold, which varies between about `.06` and `.01` depending on th
		  operating system. On Linux, the window will capture mouse events above
		  completely transparent areas and therefore will prevent users from
		  accessing other windows and items on the desktop.

		**Note:** Window transparency cannot always be supported. If the user's
		operating system configuration is such that transparency is not
		available, the window will be created without transparency. Areas that
		would have been transparent are composited against black. Use the
		`NativeWindow.supportsTransparency` property to determine whether window
		transparency is supported.
	**/
	public var transparent(get, never):Bool;

	@:noCompletion private function get_transparent():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return __initOptions.transparent && __initOptions.systemChrome == NONE;
	}

	#if (lime >= "8.1.0")
	/**
		The minimum size for this window.

		The size limit is specified as the coordinates of a Point object. The
		point `x` property corresponds to the window width, the `y` property to
		the window height.

		Setting `minSize`, will change the window bounds if the current bounds
		are smaller than the new minimum size.

		The `minSize` restriction is enforced for window resizing operations
		invoked both through Haxe code and through the operating system.

		Note: The width and height of any displayed system chrome may make it
		impossible to set a window as small as the specified minimum size.

		@see `NativeWindow.maxSize`
		@see `NativeWindow.width`
		@see `NativeWindow.height`
	**/
	public var minSize(get, set):Point;

	@:noCompletion private function get_minSize():Point
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return new Point(__window.minWidth, __window.minHeight);
	}

	@:noCompletion private function set_minSize(value:Point):Point
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		__window.setMinSize(Std.int(value.x), Std.int(value.y));
		return value;
	}
	#end

	#if (lime >= "8.1.0")
	/**
		The maximum size for this window.

		The size limit is specified as the coordinates of a Point object. The
		point `x` property corresponds to the window width, the `y` property to
		the window height.

		The `maxSize` restriction is enforced for window resizing operation
		invoked both through Haxe code and through the operating system.

		Setting `maxSize` will change the window bounds if the current bounds
		are larger than the new maximum size.

		If the width or height specified is greater than the maximum allowed
		width or height, then the window width is set to the closest legal size.
		The factors that determine the minimum and maximum width and height are
		the following:

		- The maximum operating system limit, which is the value
		`NativeWindow.systemMaxSize`.
		- The maximum width and height of a window in Adobe AIR, which is 4095
		pixels for each. (In AIR 1.5 and earlier, the maximum width and height
		of a window is 2880 pixels each.)

		Note: On some operating systems, such as Mac OS X, maximizing a window
		will only enlarge the window to the `maxSize` value even if the
		maximized window will be smaller than the operating system screen. The
		window will still be in the maximized display state.

		@see `NativeWindow.maxSize`
		@see `NativeWindow.width`
		@see `NativeWindow.height`
	**/
	public var maxSize(get, set):Point;

	@:noCompletion private function get_maxSize():Point
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		return new Point(__window.maxWidth, __window.maxHeight);
	}

	@:noCompletion private function set_maxSize(value:Point):Point
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		__window.setMaxSize(Std.int(value.x), Std.int(value.y));
		return value;
	}
	#end

	/**
		Activates this window.

		Activating a window will:

		- Make the window visible
		- Bring the window to the front
		- Give the window keyboard and mouse focus

		On Linux, `activate()` is an asynchronous operation.

		The NativeWindow object dispatches an `activate` event on all platforms.
	**/
	public function activate():Void
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		visible = true;
		__window.focus();
	}

	/**
		Closes this window.

		A `close` event is dispatched as soon as the close operation is
		complete. A `closing` event will not be dispatched. If cancellation of
		the close operation should be allowed, manually dispatch a `closing`
		event and check whether any registered listeners cancel the default
		behavior before calling the `close()` method.

		When a window is closed, any windows that it owns are also closed. The
		owned windows do not dispatch `closing` events.

		If display object instances that are currently in the window are not
		referenced elsewhere they will be garbage collected and destroyed,
		except on the initial application window created by AIR. To allow
		display objects on the initial window to be garbage collected, remove
		them from the window stage.

		After being closed, the NativeWindow object is still a valid reference,
		but accessing most properties and methods will throw an illegal
		operation error.

		Closed windows cannot be reopened. If the window is already closed, no
		action is taken and no events are dispatched.

		Note: to hide a window without closing it, set the window's `visible`
		property to `false`.
	**/
	public function close():Void
	{
		if (__closed)
		{
			return;
		}
		if (__isClosing)
		{
			// Lime closes a window once at a time, and goes on with it after the listener
			__closeRequested = true;
			return;
		}
		__skipClosingEvent = true;
		__window.close();
		// Another listener of Lime's event may have kept it open, and the user can still ask for it to be closed
		__skipClosingEvent = false;
	}

	/**
		Converts a point of this window's stage to a point of the desktop.

		@param globalPoint A point in the coordinates of the stage, which are the
						   global coordinates of its display objects.
		@return The same point in the coordinates of the desktop, as the bounds of
				a window and those of a Screen object are, or `null` for `null`.
	**/
	public function globalToScreen(globalPoint:Point):Point
	{
		if (globalPoint == null) return null;

		var stage = __window.stage;
		var point = stage.__displayMatrix.transformPoint(globalPoint);
		point.setTo(point.x / __window.scale + __window.x, point.y / __window.scale + __window.y);
		return point;
	}

	/**
		Minimizes this window.

		Calling `minimize()` dispatches a `displayStateChange` event, and, if
		applicable, a `move` and a `resize` event. Whereas system chrome will
		dispatch a `displayStateChanging` event that can be canceled when a
		minimize command is initiated by a user, calling `minimize()` directly
		does not. Your minimize logic may manually implement this behavior, if
		desired.

		The `minimize()` method executes asynchronously. To detect th
		completion of the state change, listen for the `displayStateChange`
		event, which is dispatched on all platforms. If the window is already
		minimized, no action is taken and no events are dispatched.

		Any windows owned by this window are hidden when it is minimized. The
		owned windows do not dispatch `displayStateChanging` or
		`displayStateChange` events.

		**Notes:**

		- On Windows, minimizing an invisible window (`visible == false`), will
		make the window visible.
		- Some Linux window managers do not allow utility windows to be
		minimized.
	**/
	public function minimize():Void
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		__window.minimized = true;
	}

	/**
		Maximizes this window.

		Calling `maximize()` method dispatches a `displayStateChange` event,
		and, if applicable, a `move` and a `resize` event. Whereas system chrome
		will dispatch a `displayStateChanging` event that can be canceled when a
		maximize command is initiated by a user, your maximize logic must
		manually implement this behavior, if desired.

		The `maximize()` method executes asynchronously. To detect the
		completion of the state change, listen for the `displayStateChange`
		event. If the window is already maximized, no action is taken and no
		events are dispatched.

		**OS behavior notes:**

		- On operating systems, such as Mac OS X, in which maximizing a window
		does not also prevent resizing, calling `maximize()` will zoom the
		window to fill the screen, but will not prevent subsequent resizing of
		the window. Resizing a zoomed window will also restore the display
		state.
		- On some operating systems, such as Mac OS X, as well as on some Linux
		window managers, maximizing a window will not expand the window beyond
		the width and height specified in the `maxSize` property. On others, the
		window will expand to fill the screen even if the screen is larger than
		the `maxSize`.
		- Some Linux window managers do not allow utility windows to be
		maximized.
	**/
	public function maximize():Void
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		__window.maximized = true;
	}

	/**
		Restores this window from either a minimized or a maximized state.

		Calling `restore()` dispatches a `displayStateChange` event, and, if
		applicable, a `move` and a `resize` event. Whereas system chrome will
		dispatch a `displayStateChanging` event that can be canceled when a
		restore command is initiated by a user, your restore logic must manually
		implement this behavior, if desired.

		If the window is already in the `NativeWindowDisplayState.NORMAL` state,
		no action is taken and no events are dispatched.

		To detect the completion of the state change, listen for the
		`displayStateChange` event, which is dispatched on all platforms.
	**/
	public function restore():Void
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		if (__window.maximized)
		{
			__window.maximized = false;
		}
		if (__window.minimized)
		{
			__window.minimized = false;
		}
	}

	/**
		Asks for the user's attention: on Windows and Linux the button of the
		window in the task bar flashes, on macOS the dock icon bounces.

		For `NotificationType.INFORMATIONAL` this is brief, while for
		`NotificationType.CRITICAL` it goes on until the user activates the
		window. It does nothing for a window that is active.

		_OpenFL target support:_ This needs Lime 8.4.0 or later, see
		`NativeWindow.supportsNotification`.

		@param type The urgency, one of the constants of the NotificationType
					class.
		@throws TypeError The type is `null` (#2007).
	**/
	public function notifyUser(type:NotificationType):Void
	{
		if (type == null) throw new TypeError("Error #2007: Parameter value must be non-null.", 2007);

		#if (lime >= "8.4.0")
		__window.flash(type == CRITICAL ? WindowFlashMode.UNTIL_FOCUSED : WindowFlashMode.BRIEFLY);
		#end
	}

	/**
		Sends this window directly behind another one, without activating it. The
		windows it owns stay in front of it.

		_OpenFL target support:_ This needs Lime 8.4.0 or later.

		@param window A window of this application.
		@return `true` if the window was sent there, `false` if one of the two is
				hidden, minimized or closed, or if this window is owned by the
				other one, which it must be in front of.
		@throws TypeError The window is `null` (#1009).
	**/
	public function orderInBackOf(window:NativeWindow):Bool
	{
		if (!__canOrder()) return false;
		if (window == null) throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		if (window == this) return true;
		if (!window.__canOrder() || __isOwnedBy(window)) return false;

		#if (lime >= "8.4.0")
		if (!__window.orderBelow(window.__window)) return false;
		__moveInOrder(window, 0);
		__orderOwnedWindows();
		#end
		return true;
	}

	/**
		Brings this window directly in front of another one, without activating
		it. The windows it owns stay in front of it.

		_OpenFL target support:_ This needs Lime 8.4.0 or later.

		@param window A window of this application.
		@return `true` if the window was brought there, `false` if one of the two
				is hidden, minimized, closed or the same, or if this window owns
				the other one, which must be in front of it.
		@throws TypeError The window is `null` (#1009).
	**/
	public function orderInFrontOf(window:NativeWindow):Bool
	{
		if (!__canOrder()) return false;
		if (window == null) throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		if (window == this || !window.__canOrder() || window.__isOwnedBy(this)) return false;

		#if (lime >= "8.4.0")
		if (!__window.orderAbove(window.__window)) return false;
		__moveInOrder(window, 1);
		__orderOwnedWindows();
		#end
		return true;
	}

	/**
		Sends this window behind any other visible windows, without activating
		another one. The windows it owns stay in front of it, and its owner goes
		behind it.

		_OpenFL target support:_ This needs Lime 8.4.0 or later.

		@return `true` if the window was sent there, `false` if it is hidden,
				minimized or closed.
	**/
	public function orderToBack():Bool
	{
		if (!__canOrder()) return false;

		#if (lime >= "8.4.0")
		// The owner must be behind this window, and there is nothing behind the last one
		if (__initOptions.owner != null) return __initOptions.owner.orderToBack();
		if (!__window.orderToBack()) return false;
		__order.remove(this);
		__order.unshift(this);
		__orderOwnedWindows();
		#end
		return true;
	}

	/**
		Brings this window in front of any other visible windows, without
		activating it. The windows it owns stay in front of it.

		_OpenFL target support:_ This needs Lime 8.4.0 or later.

		@return `true` if the window was brought there, `false` if it is hidden,
				minimized or closed.
	**/
	public function orderToFront():Bool
	{
		if (!__canOrder()) return false;

		#if (lime >= "8.4.0")
		var activeWindow = NativeApplication.nativeApplication.activeWindow;
		var front:NativeWindow = null;

		if (activeWindow != null && activeWindow != this)
		{
			for (window in __order)
			{
				if (window != this && window.alwaysInFront == alwaysInFront && window.__canOrder()) front = window;
			}
		}

		if (front != null)
		{
			if (!__window.orderAbove(front.__window)) return false;
		}
		else
		{
			// Becoming one of the windows that are, or are not, always in front puts a window before all of them, those of
			// other applications too. It activates the window as well on Windows, which the active window must not notice.
			var alwaysOnTop = __window.alwaysOnTop;
			__window.alwaysOnTop = !alwaysOnTop;
			__window.alwaysOnTop = alwaysOnTop;
		}

		__moveToFrontOfOrder();
		__orderOwnedWindows();
		#end
		return true;
	}

	public function startMove():Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		if (__moveInProgress)
		{
			return false;
		}
		if (!__mouseButtonDown)
		{
			return false;
		}

		__moveInProgress = true;

		__moveStartWindowX = __window.x;
		__moveStartWindowY = __window.y;

		__window.onMouseMove.add(__onStartMoveMouseMove);

		return true;
	}

	/**
		Starts a resize of this window by the user, from an edge or a corner. It
		goes on until the button of the pointing device is released, so call it
		from a listener of a `mouseDown` event.

		This is for windows without system chrome, which have no border to resize
		them by. It works for a window that is not `resizable` too.

		_OpenFL target support:_ This needs Lime 8.4.0 or later. Except when
		targeting AIR, no `resizing` events are dispatched, and on Windows and
		macOS the method returns once the button is released.

		@param edgeOrCorner Where to resize the window from, one of the constants
							of the NativeWindowResize class.
		@return `true` if the resize started. Except when targeting AIR, this is
				`false` while the button is not down.
		@throws ArgumentError The edge or corner is unknown (#2004).
	**/
	public function startResize(edgeOrCorner:NativeWindowResize = BOTTOM_RIGHT):Bool
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}

		#if (lime >= "8.4.0")
		var edge = switch (edgeOrCorner)
		{
			case BOTTOM: WindowEdge.BOTTOM;
			case BOTTOM_LEFT: WindowEdge.BOTTOM_LEFT;
			case BOTTOM_RIGHT: WindowEdge.BOTTOM_RIGHT;
			case LEFT: WindowEdge.LEFT;
			case RIGHT: WindowEdge.RIGHT;
			case TOP: WindowEdge.TOP;
			case TOP_LEFT: WindowEdge.TOP_LEFT;
			case TOP_RIGHT: WindowEdge.TOP_RIGHT;
			case NONE: return true;
			default: throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		return __window.startResize(edge);
		#else
		return false;
		#end
	}

	/**
		Returns a list of the NativeWindow objects that are owned by this
		window.

		You cannot change ownership of NativeWindows by adding or removing
		objects from the returned vector. Window ownership cannot be changed
		after a window is created.
	**/
	public function listOwnedWindows():Vector<NativeWindow>
	{
		if (__closed)
		{
			throw new IllegalOperationError(ERROR_CLOSED, 3200);
		}
		// don't allow the original value to be edited externally
		return __ownedWindows.copy();
	}

	@:noCompletion private function __canOrder():Bool
	{
		#if (lime >= "8.4.0")
		return !__closed && __window.visible && !__window.minimized;
		#else
		return false;
		#end
	}

	@:noCompletion private function __isOwnedBy(window:NativeWindow):Bool
	{
		var owner = __initOptions.owner;

		while (owner != null && owner != window)
		{
			owner = owner.__initOptions.owner;
		}

		return owner != null;
	}

	#if (lime >= "8.4.0")
	// Lime's windows have no owner, which the system would keep behind the windows it owns
	@:noCompletion private function __orderOwnedWindows():Void
	{
		for (window in __ownedWindows)
		{
			if (window.__canOrder())
			{
				window.__window.orderAbove(__window);
				window.__moveInOrder(this, 1);
				window.__orderOwnedWindows();
			}
		}
	}
	#end

	@:noCompletion private function __moveInOrder(window:NativeWindow, offset:Int):Void
	{
		__order.remove(this);
		__order.insert(__order.indexOf(window) + offset, this);
	}

	@:noCompletion private function __moveToFrontOfOrder():Void
	{
		__order.remove(this);
		__order.push(this);
	}

	@:noCompletion private function __updateAlwaysInFront():Void
	{
		#if (lime >= "8.4.0")
		if (__window.alwaysOnTop != alwaysInFront) __window.alwaysOnTop = alwaysInFront;
		#end

		for (window in __ownedWindows)
		{
			window.__updateAlwaysInFront();
		}
	}

	@:noCompletion private function window_onActivate():Void
	{
		if (!__active)
		{
			window_onFocusIn();
		}
	}

	@:noCompletion private function window_onDeactivate():Void
	{
		if (__active)
		{
			__mouseButtonDown = false;
			__stopStartMove();
			window_onFocusOut();
		}
	}

	@:noCompletion private function window_onFocusIn():Void
	{
		if (__active)
		{
			return;
		}

		__active = true;
		NativeApplication.nativeApplication.__activeWindow = this;
		__moveToFrontOfOrder();
		#if (lime >= "8.4.0")
		__orderOwnedWindows();
		#end

		#if openfl_pool_events
		var activateEvent = Event.__pool.get();
		activateEvent.type = Event.ACTIVATE;
		#else
		var activateEvent = new Event(Event.ACTIVATE);
		#end

		dispatchEvent(activateEvent);

		#if openfl_pool_events
		Event.__pool.release(activateEvent);
		#end

		// TODO: dispatch only when the previously focused window was from
		// a different application

		#if openfl_pool_events
		var activateEvent = Event.__pool.get();
		activateEvent.type = Event.ACTIVATE;
		#else
		var activateEvent = new Event(Event.ACTIVATE);
		#end

		NativeApplication.nativeApplication.dispatchEvent(activateEvent);

		#if openfl_pool_events
		Event.__pool.release(activateEvent);
		#end
	}

	@:noCompletion private function window_onFocusOut():Void
	{
		if (!__active)
		{
			return;
		}

		__active = false;

		__mouseButtonDown = false;
		__stopStartMove();

		if (NativeApplication.nativeApplication.__activeWindow == this)
		{
			NativeApplication.nativeApplication.__activeWindow = null;
			// TODO: dispatch only when the next focused window isn't a part of
			// this application

			#if openfl_pool_events
			var deactivateEvent = Event.__pool.get();
			deactivateEvent.type = Event.DEACTIVATE;
			#else
			var deactivateEvent = new Event(Event.DEACTIVATE);
			#end

			NativeApplication.nativeApplication.dispatchEvent(deactivateEvent);

			#if openfl_pool_events
			Event.__pool.release(deactivateEvent);
			#end
		}

		#if openfl_pool_events
		var deactivateEvent = Event.__pool.get();
		deactivateEvent.type = Event.DEACTIVATE;
		#else
		var deactivateEvent = new Event(Event.DEACTIVATE);
		#end

		dispatchEvent(deactivateEvent);

		#if openfl_pool_events
		Event.__pool.release(deactivateEvent);
		#end
	}

	@:noCompletion private function window_onMove(x:Float, y:Float):Void
	{
		var beforeBounds = new Rectangle(__previousX, __previousY, __window.width, __window.height);
		var afterBounds = new Rectangle(__window.x, __window.y, __window.width, __window.height);
		__previousX = __window.x;
		__previousY = __window.y;
		dispatchEvent(new NativeWindowBoundsEvent(NativeWindowBoundsEvent.MOVE, false, false, beforeBounds, afterBounds));
	}

	@:noCompletion private function window_onResize(width:Float, height:Float):Void
	{
		var beforeBounds = new Rectangle(__window.x, __window.y, __previousWidth, __previousHeight);
		var afterBounds = new Rectangle(__window.x, __window.y, __window.width, __window.height);
		__previousWidth = __window.width;
		__previousHeight = __window.height;
		dispatchEvent(new NativeWindowBoundsEvent(NativeWindowBoundsEvent.RESIZE, false, false, beforeBounds, afterBounds));
	}

	@:noCompletion private function window_onMinimize():Void
	{
		var beforeDisplayState = __previousDisplayState;
		var afterDisplayState = NativeWindowDisplayState.MINIMIZED;
		__previousDisplayState = afterDisplayState;
		dispatchEvent(new NativeWindowDisplayStateEvent(NativeWindowDisplayStateEvent.DISPLAY_STATE_CHANGE, false, false, beforeDisplayState,
			afterDisplayState));
	}

	@:noCompletion private function window_onMaximize():Void
	{
		var beforeDisplayState = __previousDisplayState;
		var afterDisplayState = NativeWindowDisplayState.MAXIMIZED;
		__previousDisplayState = afterDisplayState;
		dispatchEvent(new NativeWindowDisplayStateEvent(NativeWindowDisplayStateEvent.DISPLAY_STATE_CHANGE, false, false, beforeDisplayState,
			afterDisplayState));
	}

	@:noCompletion private function window_onRestore():Void
	{
		var beforeDisplayState = __previousDisplayState;
		var afterDisplayState = NativeWindowDisplayState.NORMAL;
		__previousDisplayState = afterDisplayState;
		dispatchEvent(new NativeWindowDisplayStateEvent(NativeWindowDisplayStateEvent.DISPLAY_STATE_CHANGE, false, false, beforeDisplayState,
			afterDisplayState));
	}

	@:noCompletion private function window_onClose():Void
	{
		if (!__skipClosingEvent)
		{
			#if openfl_pool_events
			var closingEvent = Event.__pool.get();
			closingEvent.type = Event.CLOSING;
			closingEvent.cancelable = true;
			#else
			var closingEvent = new Event(Event.CLOSING, false, true);
			#end

			__isClosing = true;
			__closeRequested = false;
			var result = dispatchEvent(closingEvent);
			__isClosing = false;

			#if openfl_pool_events
			Event.__pool.release(closingEvent);
			#end

			if (!result && !__closeRequested)
			{
				__window.onClose.cancel();
				return;
			}
		}

		// all child windows are closed when their owner is closed
		// the child windows do not dispatch Event.CLOSING
		while (__ownedWindows.length > 0)
		{
			var childWindow = __ownedWindows.pop();
			childWindow.close();
		}
		__closed = true;
		#if (lime >= "8.4.0")
		if (__menuView != null)
		{
			__menuView.dispose();
			__menuView = null;
		}
		#end
		__window.onFocusIn.remove(window_onFocusIn);
		__window.onFocusOut.remove(window_onFocusOut);
		__window.onResize.remove(window_onResize);
		__window.onMouseDown.remove(window_onMouseDown);
		__window.onMouseUp.remove(window_onMouseUp);
		__stopStartMove();
		if (__initOptions.owner != null)
		{
			var index = __initOptions.owner.__ownedWindows.indexOf(this);
			if (index != -1)
			{
				__initOptions.owner.__ownedWindows.removeAt(index);
			}
		}
		var index = NativeApplication.nativeApplication.__openedWindows.indexOf(this);
		if (index != -1)
		{
			NativeApplication.nativeApplication.__openedWindows.splice(index, 1);
		}
		__order.remove(this);
		// The system takes the focus from it only after this, when nothing listens any more
		__active = false;
		if (NativeApplication.nativeApplication.__activeWindow == this) NativeApplication.nativeApplication.__activeWindow = null;

		#if openfl_pool_events
		var closeEvent = Event.__pool.get();
		closeEvent.type = Event.CLOSE;
		#else
		var closeEvent = new Event(Event.CLOSE);
		#end

		dispatchEvent(closeEvent);

		#if openfl_pool_events
		Event.__pool.release(closeEvent);
		#end
	}

	@:noCompletion private function window_onMouseDown(x:Float, y:Float, button:Int):Void
	{
		if (button == 0)
		{
			__mouseButtonDown = true;
			__lastMouseDownX = x;
			__lastMouseDownY = y;

			// This is the grab point inside the window
			__dragOffsetX = x;
			__dragOffsetY = y;
		}
	}

	@:noCompletion private function window_onMouseUp(x:Float, y:Float, button:Int):Void
	{
		if (button == 0)
		{
			__mouseButtonDown = false;
			__stopStartMove();
			__lastMouseDownX = x;
			__lastMouseDownY = y;
		}
	}

	@:noCompletion private function __onStartMoveMouseMove(x:Float, y:Float):Void
	{
		if (!__moveInProgress || __closed || !__mouseButtonDown)
		{
			__stopStartMove();
			return;
		}

		// Mouse in global screen space
		var globalMouseX = __window.x + x;
		var globalMouseY = __window.y + y;

		var targetX = Std.int(globalMouseX - __dragOffsetX);
		var targetY = Std.int(globalMouseY - __dragOffsetY);

		if (targetX == __window.x && targetY == __window.y) return;

		var beforeBounds = new Rectangle(__window.x, __window.y, __window.width, __window.height);
		var afterBounds = new Rectangle(targetX, targetY, __window.width, __window.height);

		var movingEvent = new NativeWindowBoundsEvent(NativeWindowBoundsEvent.MOVING, false, true, beforeBounds, afterBounds);

		if (!dispatchEvent(movingEvent))
		{
			__stopStartMove();
			return;
		}

		__window.move(targetX, targetY);
	}

	@:noCompletion private function __stopStartMove():Void
	{
		if (!__moveInProgress)
		{
			return;
		}

		__moveInProgress = false;
		__window.onMouseMove.remove(__onStartMoveMouseMove);
	}
}
#else
#if air
typedef NativeWindow = flash.display.NativeWindow;
#end
#end

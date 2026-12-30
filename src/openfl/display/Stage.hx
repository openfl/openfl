package openfl.display;

#if !flash
import haxe.CallStack;
import haxe.ds.ArraySort;
import openfl.utils._internal.Log;
import openfl.utils._internal.GestureRecognizer;
import openfl.utils._internal.TouchData;
import openfl.accessibility.AccessibilityImplementation;
import openfl.accessibility.AccessibilityProperties;
import openfl.display3D.Context3D;
import openfl.display.Application as OpenFLApplication;
#if (!flash_doc_gen || air_doc_gen)
import openfl.desktop.NativeDragManager;
#end
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.EventPhase;
import openfl.events.EventType;
import openfl.events.FocusEvent;
import openfl.events.FullScreenEvent;
import openfl.events.GestureEvent;
import openfl.events.GesturePhase;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.events.SoftKeyboardEvent;
import openfl.events.SoftKeyboardTrigger;
import openfl.events.StageOrientationEvent;
import openfl.events.StageVideoAvailabilityEvent;
import openfl.events.TextEvent;
import openfl.events.TouchEvent;
import openfl.events.TransformGestureEvent;
import openfl.events.UncaughtErrorEvents;
import openfl.events.VsyncStateChangeAvailabilityEvent;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.geom.Transform;
import openfl.media._internal.StageVideoLayer;
import openfl.media.StageVideo;
import openfl.media.StageVideoAvailability;
import openfl.media.StageVideoAvailabilityReason;
import openfl.system.Capabilities;
import openfl.system.IME;
import openfl.text.TextField;
import openfl.text.TextSnapshot;
import openfl.ui.GameInput;
import openfl.ui.Keyboard;
import openfl.ui.Mouse;
import openfl.ui.MouseCursor;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;
#if lime
import lime.app.Application;
import lime.app.IModule;
import lime.graphics.RenderContext;
import lime.graphics.RenderContextType;
import lime.ui.Touch;
import lime.ui.Gamepad;
import lime.ui.GamepadAxis;
import lime.ui.GamepadButton;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import lime.ui.MouseCursor as LimeMouseCursor;
import lime.ui.MouseWheelMode;
import lime.ui.Window;
#if (lime >= "8.3.0")
import lime.system.Orientation;
#end
#if (lime >= "8.4.0")
import lime.media.VideoSource;
import lime.ui.DragData;
#end
#end
#if hxtelemetry
import openfl.profiler.Telemetry;
#end
#if gl_stats
import openfl.display._internal.stats.Context3DStats;
#end
#if (js && html5)
import js.html.Element;
import js.Browser;
#elseif js
typedef Element = Dynamic;
#end

/**
	The Stage class represents the main drawing area.

	For SWF content running in the browser (in Flash<sup>®</sup> Player),
	the Stage represents the entire area where Flash content is shown. For
	content running in AIR on desktop operating systems, each NativeWindow
	object has a corresponding Stage object.

	The Stage object is not globally accessible. You need to access it
	through the `stage` property of a DisplayObject instance.

	The Stage class has several ancestor classes — DisplayObjectContainer,
	InteractiveObject, DisplayObject, and EventDispatcher — from which it
	inherits properties and methods. Many of these properties and methods are
	either inapplicable to Stage objects, or require security checks when
	called on a Stage object. The properties and methods that require security
	checks are documented as part of the Stage class.

	In addition, the following inherited properties are inapplicable to
	Stage objects. If you try to set them, an IllegalOperationError is thrown.
	These properties may always be read, but since they cannot be set, they
	will always contain default values.


	* `accessibilityProperties`
	* `alpha`
	* `blendMode`
	* `cacheAsBitmap`
	* `contextMenu`
	* `filters`
	* `focusRect`
	* `loaderInfo`
	* `mask`
	* `mouseEnabled`
	* `name`
	* `opaqueBackground`
	* `rotation`
	* `scale9Grid`
	* `scaleX`
	* `scaleY`
	* `scrollRect`
	* `tabEnabled`
	* `tabIndex`
	* `transform`
	* `visible`
	* `x`
	* `y`


	Some events that you might expect to be a part of the Stage class, such
	as `enterFrame`, `exitFrame`,
	`frameConstructed`, and `render`, cannot be Stage
	events because a reference to the Stage object cannot be guaranteed to
	exist in every situation where these events are used. Because these events
	cannot be dispatched by the Stage object, they are instead dispatched by
	every DisplayObject instance, which means that you can add an event
	listener to any DisplayObject instance to listen for these events. These
	events, which are part of the DisplayObject class, are called broadcast
	events to differentiate them from events that target a specific
	DisplayObject instance. Two other broadcast events, `activate`
	and `deactivate`, belong to DisplayObject's superclass,
	EventDispatcher. The `activate` and `deactivate`
	events behave similarly to the DisplayObject broadcast events, except that
	these two events are dispatched not only by all DisplayObject instances,
	but also by all EventDispatcher instances and instances of other
	EventDispatcher subclasses. For more information on broadcast events, see
	the DisplayObject class.

	@event fullScreen             Dispatched when the Stage object enters, or
								  leaves, full-screen mode. A change in
								  full-screen mode can be initiated through
								  Haxe code, or the user invoking a keyboard
								  shortcut, or if the current focus leaves the
								  full-screen window.
	@event mouseLeave             Dispatched by the Stage object when the
								  pointer moves out of the stage area. If the
								  mouse button is pressed, the event is not
								  dispatched.
	@event orientationChange      Dispatched by the Stage object when the stage
								  orientation changes.

								  Orientation changes can occur when the
								  user rotates the device, opens a slide-out
								  keyboard, or when the
								  `setAspectRatio()` is called.

								  **Note:** If the
								  `autoOrients` property is
								  `false`, then the stage
								  orientation does not change when a device is
								  rotated. Thus, StageOrientationEvents are
								  only dispatched for device rotation when
								  `autoOrients` is
								  `true`.
	@event orientationChanging    Dispatched by the Stage object when the stage
								  orientation begins changing.

								  **Important:** orientationChanging
								  events are not dispatched on Android
								  devices.

								  **Note:** If the
								  `autoOrients` property is
								  `false`, then the stage
								  orientation does not change when a device is
								  rotated. Thus, StageOrientationEvents are
								  only dispatched for device rotation when
								  `autoOrients` is
								  `true`.
	@event resize                 Dispatched when the `scaleMode`
								  property of the Stage object is set to
								  `StageScaleMode.NO_SCALE` and the
								  SWF file is resized.
	@event stageVideoAvailability Dispatched by the Stage object when the state
								  of the stageVideos property changes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.desktop.NativeDragManager)
@:access(openfl.display3D.Context3D)
@:access(openfl.display.DisplayObjectRenderer)
@:access(openfl.display.LoaderInfo)
@:access(openfl.display.SimpleButton)
@:access(openfl.display.Sprite)
@:access(openfl.display.Stage3D)
@:access(openfl.events.Event)
@:access(openfl.events.StageVideoAvailabilityEvent)
@:access(openfl.events.UncaughtErrorEvents)
@:access(openfl.media.StageVideo)
@:access(openfl.system.IME)
@:access(openfl.text.TextField)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
@:access(openfl.ui.GameInput)
@:access(openfl.ui.Keyboard)
@:access(openfl.ui.Mouse)
@:access(lime.ui.Window)
class Stage extends DisplayObjectContainer #if lime implements IModule #end
{
	/**
		Whether the application supports changes in the stage orientation (and
		device rotation).

		@see `Stage.orientation`
		@see `Stage.deviceOrientation`
		@see `Stage.autoOrients`
		@see `Stage.setOrientation`
		@see `Stage.supportedOrientations`
	**/
	public static var supportsOrientationChange(get, never):Bool;

	/**
		Specifies whether the stage automatically changes orientation when the
		device orientation changes.

		The initial value of this property is derived from the `autoOrients`
		element of the application descriptor and defaults to `false`. When
		changing the property to `false`, the behavior is not guaranteed. On
		some devices, the stage remains in the current orientation. On others,
		the stage orientation changes to a device-defined "standard"
		orientation, after which, no further stage orientation changes occur.

		_OpenFL target support:_ May be set when targeting Adobe AIR only.
		Always returns `false` on all other targets. Orientation may be
		restricted at build-time only in a project.xml file using
		`<app orientation="landscape"/>` or `<app orientation="portrait"/>`.

		_Adobe AIR profile support:_ This feature is supported on mobile
		devices, but it is not supported on desktop operating systems or AIR for
		TV devices. You can test for support at run time using the
		`Stage.supportsOrientationChange` property. See
		[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
		for more information regarding API support across multiple profiles.

		@see `Stage.supportsOrientationChange`
		@see `Stage.orientation`
	**/
	public var autoOrients(get, set):Bool;

	/**
		A value from the StageAlign class that specifies the alignment of the
		stage in Flash Player or the browser. The following are valid values:

		The `align` property is only available to an object that is
		in the same security sandbox as the Stage owner (the main SWF file). To
		avoid this, the Stage owner can grant permission to the domain of the
		calling object by calling the `Security.allowDomain()` method
		or the `Security.alowInsecureDomain()` method. For more
		information, see the "Security" chapter in the _OpenFL
		Developer's Guide_.

		The default value is `StageAlign.TOP_LEFT`. With the
		`openfl_flash_strict` define, it is an empty string, like in Flash
		Player and AIR, which centers the stage.
	**/
	public var align:StageAlign;

	/**
		Specifies whether this stage allows the use of the full screen mode
	**/
	public var allowsFullScreen(default, null):Bool;

	/**
		Specifies whether this stage allows the use of the full screen with text input mode
	**/
	public var allowsFullScreenInteractive(default, null):Bool;

	/**
		The associated Lime Application instance.
	**/
	public var application(default, null):Application;

	// @:noCompletion @:dox(hide) @:require(flash15) public var browserZoomFactor (default, null):Float;

	/**
		The window background color.
	**/
	public var color(get, set):Null<Int>;

	/**
		Says whether the colors of the stage are corrected for the main
		monitor's ICC color profile: the values of the ColorCorrection class
		are `"default"`, to do as the host does, `"on"` and `"off"`.

		_OpenFL target support:_ OpenFL does not correct colors, as
		`Stage.colorCorrectionSupport` says, so the property only holds its
		value.

		@default "default"
		@throws ArgumentError It is set to another value (#2008).
		@throws TypeError It is set to `null` (#2007).
	**/
	public var colorCorrection(get, set):ColorCorrection;

	/**
		Says whether the host can correct the colors of the stage, and whether
		it does so by default, as one of the values of the
		ColorCorrectionSupport class.

		_OpenFL target support:_ OpenFL does not correct colors, so this is
		always `"unsupported"`.
	**/
	public var colorCorrectionSupport(get, never):ColorCorrectionSupport;

	/**
		The browser zoom factor, which Starling multiplies into its content
		scale. OpenFL renders at the window's own scale, so this is always 1,
		as in AIR.
	**/
	public var browserZoomFactor(get, never):Float;

	/**
		Specifies the effective pixel scaling factor of the stage. This
		value is 1 on standard screens and HiDPI (Retina display)
		screens. When the stage is rendered on HiDPI screens the pixel
		resolution is doubled; even if the stage scaling mode is set to
		`StageScaleMode.NO_SCALE`. `Stage.stageWidth` and `Stage.stageHeight`
		continue to be reported in classic pixel units.
	**/
	public var contentsScaleFactor(get, never):Float;

	/**
		**BETA**

		The current Context3D the default display renderer.

		This property is supported only when using hardware rendering.
	**/
	public var context3D(default, null):Context3D;

	/**
		The physical orientation of the device.

		On devices with slide-out keyboards, the state of the keyboard has a
		higher priority in determining the device orientation than the rotation
		detected by the accelerometer. Thus on a portrait-aspect device with a
		side-mounted keyboard, the `deviceOrientation` property will report
		`ROTATED_LEFT` when the keyboard is open no matter how the user is
		holding the device.

		Use the constants defined in the StageOrientation class when setting or
		comparing values for this property.

		_OpenFL target support:_ This feature is supported on iOS and Android
		mobile devices, but it is not supported on desktop operating systems.
		You can test for support at run time using the
		`Stage.supportsOrientationChange` property.

		_AIR profile support:_ This feature is supported on mobile devices, but
		it is not supported on desktop operating systems or AIR for TV devices.
		You can test for support at run time using the
		`Stage.supportsOrientationChange` property. See
		[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
		for more information regarding API support across multiple profiles.
	**/
	public var deviceOrientation(get, never):StageOrientation;

	/**
		The name of what the stage is drawn with, where the runtime tells it.

		_OpenFL target support:_ This is always `null`, as in AIR on Windows.
		`Context3D.driverInfo` has the name of the graphics driver.
	**/
	public var displayContextInfo(get, never):String;

	/**
		A value from the StageDisplayState class that specifies which display
		state to use. The following are valid values:

		* `StageDisplayState.FULL_SCREEN` Sets the OpenFL application to expand
		the stage over the user's entire screen, with keyboard input disabled.
		* `StageDisplayState.FULL_SCREEN_INTERACTIVE` Sets the OpenFL
		application to expand the stage over the user's entire screen, with
		keyboard input allowed. (Not available for content running in Adobe
		Flash Player.)
		* `StageDisplayState.NORMAL` Sets the OpenFL application back to
		the standard stage display mode.


		The scaling behavior of the movie in full-screen mode is determined by
		the `scaleMode` setting (set using the
		`Stage.scaleMode` property or the SWF file's `embed`
		tag settings in the HTML file). If the `scaleMode` property is
		set to `noScale` while the application transitions to
		full-screen mode, the Stage `width` and `height`
		properties are updated, and the Stage dispatches a `resize`
		event. If any other scale mode is set, the stage and its contents are
		scaled to fill the new screen dimensions. The Stage object retains its
		original `width` and `height` values and does not
		dispatch a `resize` event.

		The following restrictions apply to SWF files that play within an HTML
		page (not those using the stand-alone Flash Player or not running in the
		AIR runtime):


		* To enable full-screen mode, add the `allowFullScreen`
		parameter to the `object` and `embed` tags in the
		HTML page that includes the SWF file, with `allowFullScreen`
		set to `"true"`, as shown in the following example:
		* Full-screen mode is initiated in response to a mouse click or key
		press by the user; the movie cannot change `Stage.displayState`
		without user input. Flash runtimes restrict keyboard input in full-screen
		mode. Acceptable keys include keyboard shortcuts that terminate
		full-screen mode and non-printing keys such as arrows, space, Shift, and
		Tab keys. Keyboard shortcuts that terminate full-screen mode are: Escape
		(Windows, Linux, and Mac), Control+W(Windows), Command+W(Mac), and
		Alt+F4.

		A Flash runtime dialog box appears over the movie when users enter
		full-screen mode to inform the users they are in full-screen mode and that
		they can press the Escape key to end full-screen mode.

		* Starting with Flash Player 9.0.115.0, full-screen works the same in
		windowless mode as it does in window mode. If you set the Window Mode
		(`wmode` in the HTML) to Opaque Windowless
		(`opaque`) or Transparent Windowless
		(`transparent`), full-screen can be initiated, but the
		full-screen window will always be opaque.

		These restrictions are _not_ present for SWF content running in
		the stand-alone Flash Player or in AIR. AIR supports an interactive
		full-screen mode which allows keyboard input.

		For AIR content running in full-screen mode, the system screen saver
		and power saving options are disabled while video content is playing and
		until either the video stops or full-screen mode is exited.

		On Linux, setting `displayState` to
		`StageDisplayState.FULL_SCREEN` or
		`StageDisplayState.FULL_SCREEN_INTERACTIVE` is an asynchronous
		operation.

		@throws SecurityError Calling the `displayState` property of a
							  Stage object throws an exception for any caller that
							  is not in the same security sandbox as the Stage
							  owner (the main SWF file). To avoid this, the Stage
							  owner can grant permission to the domain of the
							  caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
							  Trying to set the `displayState` property
							  while the settings dialog is displayed, without a
							  user response, or if the `param` or
							  `embed` HTML tag's
							  `allowFullScreen` attribute is not set to
							  `true` throws a security error.
	**/
	public var displayState(get, set):StageDisplayState;

	#if commonjs
	/**
		The parent HTML element where this Stage is embedded.
	**/
	public var element:Element;
	#end

	/**
		The interactive object with keyboard focus; or `null` if focus
		is not set or if the focused object belongs to a security sandbox to which
		the calling object does not have access.

		@throws Error Throws an error if focus cannot be set to the target.
	**/
	public var focus(get, set):InteractiveObject;

	/**
		Gets and sets the frame rate of the stage. The frame rate is defined as
		frames per second. By default the rate is set to the frame rate of the
		first SWF file loaded. Valid range for the frame rate is from 0.01 to 1000
		frames per second.

		**Note:** An application might not be able to follow high frame rate
		settings, either because the target platform is not fast enough or the
		player is synchronized to the vertical blank timing of the display device
		(usually 60 Hz on LCD devices). In some cases, a target platform might
		also choose to lower the maximum frame rate if it anticipates high CPU
		usage.

		For content running in Adobe AIR, setting the `frameRate`
		property of one Stage object changes the frame rate for all Stage objects
		(used by different NativeWindow objects).

		@throws SecurityError Calling the `frameRate` property of a
							  Stage object throws an exception for any caller that
							  is not in the same security sandbox as the Stage
							  owner (the main SWF file). To avoid this, the Stage
							  owner can grant permission to the domain of the
							  caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var frameRate(get, set):Float;

	/**
		Returns the height of the monitor that will be used when going to full
		screen size, if that state is entered immediately. If the user has
		multiple monitors, the monitor that's used is the monitor that most of
		the stage is on at the time.
		**Note**: If the user has the opportunity to move the browser from one
		monitor to another between retrieving the value and going to full
		screen size, the value could be incorrect. If you retrieve the value
		in an event handler that sets `Stage.displayState` to
		`StageDisplayState.FULL_SCREEN`, the value will be correct.

		This is the pixel height of the monitor and is the same as the stage
		height would be if `Stage.align` is set to `StageAlign.TOP_LEFT` and
		`Stage.scaleMode` is set to `StageScaleMode.NO_SCALE`.
	**/
	public var fullScreenHeight(get, never):UInt;

	/**
		Sets OpenFL to scale a specific region of the stage to
		full-screen mode. If available, the OpenFL scales in hardware,
		which uses the graphics and video card on a user's computer, and
		generally displays content more quickly than software scaling.
		When this property is set to a valid rectangle and the `displayState`
		property is set to full-screen mode, OpenFL scales the
		specified area. The actual Stage size in pixels within Haxe
		does not change. OpenFL enforces a minimum limit for the
		size of the rectangle to accommodate the standard "Press Esc to exit
		full-screen mode" message. This limit is usually around 260 by 30
		pixels but can vary on platform and OpenFL version.

		This property can only be set when the OpenFL is not in
		full-screen mode. To use this property correctly, set this property
		first, then set the `displayState` property to full-screen mode, as
		shown in the code examples.

		To enable scaling, set the `fullScreenSourceRect` property to a
		rectangle object:

		```haxe
		// valid, will enable hardware scaling
		stage.fullScreenSourceRect = new Rectangle(0,0,320,240);
		```

		To disable scaling, set `fullScreenSourceRect=null`.

		```haxe
		stage.fullScreenSourceRect = null;
		```

		The end user also can select within Flash Player Display Settings to
		turn off hardware scaling, which is enabled by default. For more
		information, see <a href="http://www.adobe.com/go/display_settings"
		scope="external">www.adobe.com/go/display_settings</a>.
	**/
	public var fullScreenSourceRect(get, set):Rectangle;

	/**
		Returns the width of the monitor that will be used when going to full
		screen size, if that state is entered immediately. If the user has
		multiple monitors, the monitor that's used is the monitor that most of
		the stage is on at the time.
		**Note**: If the user has the opportunity to move the browser from one
		monitor to another between retrieving the value and going to full
		screen size, the value could be incorrect. If you retrieve the value
		in an event handler that sets `Stage.displayState` to
		`StageDisplayState.FULL_SCREEN`, the value will be correct.

		This is the pixel width of the monitor and is the same as the stage
		width would be if `Stage.align` is set to `StageAlign.TOP_LEFT` and
		`Stage.scaleMode` is set to `StageScaleMode.NO_SCALE`.
	**/
	public var fullScreenWidth(get, never):UInt;

	/**
		Set to `true` to enable mouse locking. Enabling mouse locking turns off
		the cursor and allows the mouse to be moved without limits. The mouse
		position reported by `mouseX`, `mouseY` and the `stageX` and `stageY`
		properties of mouse events stays the same while the mouse is locked.
		Use the `movementX` and `movementY` properties of
		`MouseEvent.MOUSE_MOVE` events to read the movement of the mouse.

		In Flash Player, mouse locking is only allowed in
		`StageDisplayState.FULL_SCREEN_INTERACTIVE` mode. OpenFL does not have
		this restriction on native platforms. On HTML5, mouse locking is not
		currently supported, and this property stays `false`.
	**/
	public var mouseLock(get, set):Bool;

	/**
		The current orientation of the stage. This property is set to one of
		four values, defined as constants in the StageOrientation class:

		| StageOrientation constant        | Stage orientation                                         |
		| -------------------------------- | --------------------------------------------------------- |
		| `StageOrientation.DEFAULT`       | The screen is in the default orientation (right-side up). |
		| `StageOrientation.ROTATED_RIGHT` | The screen is rotated right.                              |
		| `StageOrientation.ROTATED_LEFT`  | The screen is rotated left.                               |
		| `StageOrientation.UPSIDE_DOWN`   | The screen is rotated upside down.                        |
		| `StageOrientation.UNKNOWN`       | The application has not yet determined the initial orientation of the screen. You can add an event listener for the `orientationChange` event |

		To set the stage orientation, use the `setOrientation()` method.
	**/
	public var orientation(get, never):StageOrientation;

	/**
		A value from the StageQuality class that specifies which rendering quality
		is used. The following are valid values:

		* `StageQuality.LOW` - Low rendering quality. Graphics are
		not anti-aliased, and bitmaps are not smoothed, but runtimes still use
		mip-mapping.
		* `StageQuality.MEDIUM` - Medium rendering quality.
		Graphics are anti-aliased using a 2 x 2 pixel grid, bitmap smoothing is
		dependent on the `Bitmap.smoothing` setting. Runtimes use
		mip-mapping. This setting is suitable for movies that do not contain
		text.
		* `StageQuality.HIGH` - High rendering quality. Graphics
		are anti-aliased using a 4 x 4 pixel grid, and bitmap smoothing is
		dependent on the `Bitmap.smoothing` setting. Runtimes use
		mip-mapping. This is the default rendering quality setting that Flash
		Player uses.
		* `StageQuality.BEST` - Very high rendering quality.
		Graphics are anti-aliased using a 4 x 4 pixel grid. If
		`Bitmap.smoothing` is `true` the runtime uses a high
		quality downscale algorithm that produces fewer artifacts (however, using
		`StageQuality.BEST` with `Bitmap.smoothing` set to
		`true` slows performance significantly and is not a recommended
		setting).


		Higher quality settings produce better rendering of scaled bitmaps.
		However, higher quality settings are computationally more expensive. In
		particular, when rendering scaled video, using higher quality settings can
		reduce the frame rate.

		In the desktop profile of Adobe AIR, `quality` can be set to
		`StageQuality.BEST` or `StageQuality.HIGH`(and the
		default value is `StageQuality.HIGH`). Attempting to set it to
		another value has no effect (and the property remains unchanged). In the
		moble profile of AIR, all four quality settings are available. The default
		value on mobile devices is `StageQuality.MEDIUM`.

		For content running in Adobe AIR, setting the `quality`
		property of one Stage object changes the rendering quality for all Stage
		objects (used by different NativeWindow objects).
		**_Note:_** The operating system draws the device fonts, which are
		therefore unaffected by the `quality` property.

		@throws SecurityError Calling the `quality` property of a Stage
							  object throws an exception for any caller that is
							  not in the same security sandbox as the Stage owner
							 (the main SWF file). To avoid this, the Stage owner
							  can grant permission to the domain of the caller by
							  calling the `Security.allowDomain()`
							  method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var quality(get, set):StageQuality;

	/**
		A value from the StageScaleMode class that specifies which scale mode to
		use. The following are valid values:

		* `StageScaleMode.EXACT_FIT` - The entire application is
		visible in the specified area without trying to preserve the original
		aspect ratio. Distortion can occur, and the application may appear
		stretched or compressed.
		* `StageScaleMode.SHOW_ALL` - The entire application is
		visible in the specified area without distortion while maintaining the
		original aspect ratio of the application. Borders can appear on two sides
		of the application.
		* `StageScaleMode.NO_BORDER` - The entire application fills
		the specified area, without distortion but possibly with some cropping,
		while maintaining the original aspect ratio of the application.
		* `StageScaleMode.NO_SCALE` - The entire application is
		fixed, so that it remains unchanged even as the size of the player window
		changes. Cropping might occur if the player window is smaller than the
		content.

		The default value is `StageScaleMode.NO_SCALE`. With the
		`openfl_flash_strict` define, it is `StageScaleMode.SHOW_ALL`, like in
		Flash Player and AIR.

		@throws SecurityError Calling the `scaleMode` property of a
							  Stage object throws an exception for any caller that
							  is not in the same security sandbox as the Stage
							  owner (the main SWF file). To avoid this, the Stage
							  owner can grant permission to the domain of the
							  caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var scaleMode(get, set):StageScaleMode;

	/**
		Specifies whether to show or hide the default items in the Flash
		runtime context menu.
		If the `showDefaultContextMenu` property is set to `true` (the
		default), all context menu items appear. If the
		`showDefaultContextMenu` property is set to `false`, only the Settings
		and About... menu items appear.

		@throws SecurityError Calling the `showDefaultContextMenu` property of
							  a Stage object throws an exception for any
							  caller that is not in the same security sandbox
							  as the Stage owner (the main SWF file). To avoid
							  this, the Stage owner can grant permission to
							  the domain of the caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method. For
							  more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var showDefaultContextMenu:Bool;

	/**
		The area of the stage that is currently covered by the software
		keyboard.
		The area has a size of zero (0,0,0,0) when the soft keyboard is not
		visible.

		When the keyboard opens, the `softKeyboardRect` is set at the time the
		softKeyboardActivate event is dispatched. If the keyboard changes size
		while open, the runtime updates the `softKeyboardRect` property and
		dispatches an additional softKeyboardActivate event.

		**Note:** On Android, the area covered by the keyboard is estimated
		when the operating system does not provide the information necessary
		to determine the exact area. This problem occurs in fullscreen mode
		and also when the keyboard opens in response to an InteractiveObject
		receiving focus or invoking the `requestSoftKeyboard()` method.
	**/
	public var softKeyboardRect:Rectangle;

	/**
		A list of Stage3D objects available for displaying 3-dimensional content.

		You can use only a limited number of Stage3D objects at a time. The number of
		available Stage3D objects depends on the platform and on the available hardware.

		A Stage3D object draws in front of a StageVideo object and behind the OpenFL
		display list.
	**/
	public var stage3Ds(default, null):Vector<Stage3D>;

	/**
		Specifies whether or not objects display a glowing border when they have
		focus.

		@throws SecurityError Calling the `stageFocusRect` property of
							  a Stage object throws an exception for any caller
							  that is not in the same security sandbox as the
							  Stage owner (the main SWF file). To avoid this, the
							  Stage owner can grant permission to the domain of
							  the caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var stageFocusRect:Bool;

	/**
		The current height, in pixels, of the Stage.

		If the value of the `Stage.scaleMode` property is set to
		`StageScaleMode.NO_SCALE` when the user resizes the window, the
		Stage content maintains its size while the `stageHeight`
		property changes to reflect the new height size of the screen area
		occupied by the SWF file.(In the other scale modes, the
		`stageHeight` property always reflects the original height of
		the SWF file.) You can add an event listener for the `resize`
		event and then use the `stageHeight` property of the Stage
		class to determine the actual pixel dimension of the resized Flash runtime
		window. The event listener allows you to control how the screen content
		adjusts when the user resizes the window.

		Air for TV devices have slightly different behavior than desktop
		devices when you set the `stageHeight` property. If the
		`Stage.scaleMode` property is set to
		`StageScaleMode.NO_SCALE` and you set the
		`stageHeight` property, the stage height does not change until
		the next frame of the SWF.

		**Note:** In an HTML page hosting the SWF file, both the
		`object` and `embed` tags' `height`
		attributes must be set to a percentage (such as `100%`), not
		pixels. If the settings are generated by JavaScript code, the
		`height` parameter of the `AC_FL_RunContent() `
		method must be set to a percentage, too. This percentage is applied to the
		`stageHeight` value.

		@throws SecurityError Calling the `stageHeight` property of a
							  Stage object throws an exception for any caller that
							  is not in the same security sandbox as the Stage
							  owner (the main SWF file). To avoid this, the Stage
							  owner can grant permission to the domain of the
							  caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var stageHeight(default, null):Int;

	/**
		The StageVideo objects that can show videos, behind everything else on the
		stage. There are eight of them, or none on a target that shows no video.
		The `stageVideoAvailability` event says which.

		They are drawn in the order of the list, the first one at the back, unless
		their `StageVideo.depth` says otherwise. The Stage3D objects are in front of
		them, and the display list is in front of those.
	**/
	public var stageVideos(get, never):Vector<StageVideo>;

	/**
		Specifies the current width, in pixels, of the Stage.

		If the value of the `Stage.scaleMode` property is set to
		`StageScaleMode.NO_SCALE` when the user resizes the window, the
		Stage content maintains its defined size while the `stageWidth`
		property changes to reflect the new width size of the screen area occupied
		by the SWF file.(In the other scale modes, the `stageWidth`
		property always reflects the original width of the SWF file.) You can add
		an event listener for the `resize` event and then use the
		`stageWidth` property of the Stage class to determine the
		actual pixel dimension of the resized Flash runtime window. The event
		listener allows you to control how the screen content adjusts when the
		user resizes the window.

		Air for TV devices have slightly different behavior than desktop
		devices when you set the `stageWidth` property. If the
		`Stage.scaleMode` property is set to
		`StageScaleMode.NO_SCALE` and you set the
		`stageWidth` property, the stage width does not change until
		the next frame of the SWF.

		**Note:** In an HTML page hosting the SWF file, both the
		`object` and `embed` tags' `width`
		attributes must be set to a percentage (such as `100%`), not
		pixels. If the settings are generated by JavaScript code, the
		`width` parameter of the `AC_FL_RunContent() `
		method must be set to a percentage, too. This percentage is applied to the
		`stageWidth` value.

		@throws SecurityError Calling the `stageWidth` property of a
							  Stage object throws an exception for any caller that
							  is not in the same security sandbox as the Stage
							  owner (the main SWF file). To avoid this, the Stage
							  owner can grant permission to the domain of the
							  caller by calling the
							  `Security.allowDomain()` method or the
							  `Security.allowInsecureDomain()` method.
							  For more information, see the "Security" chapter in
							  the _OpenFL Developer's Guide_.
	**/
	public var stageWidth(default, null):Int;

	/**
		The orientations supported by the current device.

		You can use the orientation strings included in this list as parameters
		for the `setOrientation()` method. Setting an unsupported orientation
		fails without error.

		The possible orientations include:

		| StageOrientation constant        | Stage orientation                                         |
		| -------------------------------- | --------------------------------------------------------- |
		| `StageOrientation.DEFAULT`       | The screen is in the default orientation (right-side up). |
		| `StageOrientation.ROTATED_RIGHT` | The screen is rotated right.                              |
		| `StageOrientation.ROTATED_LEFT`  | The screen is rotated left.                               |
		| `StageOrientation.UPSIDE_DOWN`   | The screen is rotated upside down.                        |

		_OpenFL target support:_ Returns orientation values when targeting Adobe
		AIR only. On all other targets, returns an empty vector.

		_Adobe AIR profile support:_ This feature is supported on mobile
		devices, but it is not supported on desktop operating systems or AIR for
		TV devices. You can test for support at run time using the
		`Stage.supportsOrientationChange` property. See
		[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
		for more information regarding API support across multiple profiles.

		@see `Stage.setOrientation()`
		@see `Stage.orientation`
	**/
	public var supportedOrientations(get, never):Vector<StageOrientation>;

	/**
		Whether rendering waits for the vertical sync of the display. When it is
		off, a frame is shown as soon as it is rendered, which can tear.

		In AIR, setting the property has no effect before the stage has dispatched
		a `VsyncStateChangeAvailabilityEvent` whose `available` is `true`.
		OpenFL doesn't need the event, but dispatches it too, after the first
		frame that finds a listener for it.

		_OpenFL target support:_ Native targets that render with OpenGL, on Lime
		8.4 or newer. The setting is that of the application, so all of its
		windows share it, and it starts with that of `<window vsync="true" />` in
		_project.xml_. Elsewhere, setting the property has no effect. A browser
		always waits for the display, so it is `true` on HTML5.
	**/
	public var vsyncEnabled(get, set):Bool;

	/**
		The associated Lime Window instance for this Stage.
	**/
	public var window(default, null):Window;

	#if (sys && (!flash_doc_gen || air_doc_gen))
	/**

	**/
	public var nativeWindow(default, null):openfl.display.NativeWindow;
	#end

	/**
		Indicates whether the content is in a web page whose `wmode` parameter
		asked Flash Player for GPU compositing, and got it.

		_OpenFL target support:_ OpenFL has no `wmode`, so this is always
		`false`, as in AIR. It says nothing about how OpenFL renders: see
		`context3D` for that.
	**/
	public var wmodeGPU(get, never):Bool;

	@:noCompletion private var __broadcastReceivers:Array<DisplayObject>;
	@:noCompletion private var __cacheFocus:InteractiveObject;
	@:noCompletion private var __clearBeforeRender:Bool;
	@:noCompletion private var __color:Int;
	@:noCompletion private var __colorCorrection:ColorCorrection;
	@:noCompletion private var __colorSplit:Array<Float>;
	@:noCompletion private var __colorString:String;
	@:noCompletion private var __contentsScaleFactor:Float;
	@:noCompletion private var __currentTabOrderIndex:Int;
	#if (commonjs && !nodejs)
	@:noCompletion private var __cursor:LimeMouseCursor;
	#end
	@:noCompletion private var __deltaTime:Int;
	@:noCompletion private var __dirty:Bool;
	@:noCompletion private var __contextMenuDisplayed:Bool;
	@:noCompletion private var __displayMatrix:Matrix;
	@:noCompletion private var __displayRect:Rectangle;
	@:noCompletion private var __displayState:StageDisplayState;
	@:noCompletion private var __dragBounds:Rectangle;
	@:noCompletion private var __dragObject:Sprite;
	@:noCompletion private var __dragOffsetX:Float;
	@:noCompletion private var __dragOffsetY:Float;
	@:noCompletion private var __focus:InteractiveObject;
	@:noCompletion private var __focusTrigger:SoftKeyboardTrigger;
	@:noCompletion private var __forceRender:Bool;
	@:noCompletion private var __fullscreen:Bool;
	@:noCompletion private var __fullScreenSourceRect:Rectangle;
	@:noCompletion private var __invalidated:Bool;
	@:noCompletion private var __lastClickCount:Int;
	@:noCompletion private var __lastClickTime:Int;
	@:noCompletion private var __lastClickX:Float;
	@:noCompletion private var __lastClickY:Float;
	@:noCompletion private var __mouseDownByTouch:Bool;
	@:noCompletion private var __lastClickTarget:InteractiveObject;
	@:noCompletion private var __logicalWidth:Int;
	@:noCompletion private var __logicalHeight:Int;
	@:noCompletion private var __macKeyboard:Bool;
	@:noCompletion private var __mouseDownLeft:InteractiveObject;
	@:noCompletion private var __mouseDownMiddle:InteractiveObject;
	@:noCompletion private var __mouseDownRight:InteractiveObject;
	@:noCompletion private var __mouseMovementX:Float;
	@:noCompletion private var __mouseMovementY:Float;
	@:noCompletion private var __mouseOverTarget:InteractiveObject;
	@:noCompletion private var __mouseX:Float;
	@:noCompletion private var __mouseY:Float;
	@:noCompletion private var __untransformedMouseX:Float;
	@:noCompletion private var __untransformedMouseY:Float;
	@:noCompletion private var __pendingMouseEvent:Bool;
	@:noCompletion private var __pendingMouseX:Int;
	@:noCompletion private var __pendingMouseY:Int;
	@:noCompletion private var __quality:StageQuality;
	@:noCompletion private var __renderer:DisplayObjectRenderer;
	@:noCompletion private var __rendering:Bool;
	// The object that the stage turned text input on for. A TextField does that by itself
	@:noCompletion private var __softKeyboardObject:InteractiveObject;
	// The object that was told of the keyboard on the screen, while that is shown
	@:noCompletion private var __softKeyboardTarget:InteractiveObject;
	@:noCompletion private static var __contextStage:Stage;
	@:noCompletion private var __rollOutStack:Array<DisplayObject>;
	@:noCompletion private var __scaleMode:StageScaleMode;
	@:noCompletion private var __stack:Array<DisplayObject>;
	@:noCompletion private var __stageVideoLayer:StageVideoLayer;
	@:noCompletion private var __stageVideoListenerAdded:Bool = false;
	@:noCompletion private var __stageVideos:Vector<StageVideo>;
	@:noCompletion private var __touchData:Map<Int, TouchData>;
	@:noCompletion private var __transform3DObjects:Array<DisplayObject>;
	@:noCompletion private var __transparent:Bool;
	@:noCompletion private var __uncaughtErrorEvents:UncaughtErrorEvents;
	@:noCompletion private var __wasDirty:Bool;
	@:noCompletion private var __vsyncAvailabilityDispatched:Bool = false;
	@:noCompletion private var __vsyncListenerAdded:Bool = false;
	@:noCompletion private var __wasFullscreen:Bool;
	#if lime
	@:noCompletion private var __gestures:GestureRecognizer;
	// What the pan, zoom and rotation being made began on
	@:noCompletion private var __gestureTarget:InteractiveObject;
	@:noCompletion private var __primaryTouch:Touch;
	#if (js && html5)
	// Whether the next mouse event is the one Lime makes of the touch before it, which mapTouchToMouse turned off
	@:noCompletion private var __skipMouseEvent:Bool = false;
	#end
	#end
	private var __oldStageOrientation:StageOrientation = UNKNOWN;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		#if haxe4
		// when using Haxe 4, this value doesn't seem to get initialized,
		// so it is undefined, which breaks ObjectMap. this line changes it
		// from undefined to 0, but won't mess with numeric value > 0.
		untyped #if haxe4 js.Syntax.code #else __js__ #end ("$global.$haxeUID |= 0;");
		#end

		untyped Object.defineProperties(Stage.prototype, {
			"color": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_color (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_color (v); }")
			},
			"colorCorrection": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_colorCorrection (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_colorCorrection (v); }")
			},
			"colorCorrectionSupport": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_colorCorrectionSupport (); }")
			},
			"displayContextInfo": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_displayContextInfo (); }")
			},
			"wmodeGPU": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_wmodeGPU (); }")
			},
			"browserZoomFactor": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_browserZoomFactor (); }")
			},
			"contentsScaleFactor": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_contentsScaleFactor (); }")
			},
			"displayState": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_displayState (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_displayState (v); }")
			},
			"focus": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_focus (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_focus (v); }")
			},
			"frameRate": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_frameRate (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_frameRate (v); }")
			},
			"fullScreenHeight": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fullScreenHeight (); }")
			},
			"fullScreenWidth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fullScreenWidth (); }")
			},
			"quality": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_quality (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_quality (v); }")
			},
			"stageVideos": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_stageVideos (); }")
			},
			"scaleMode": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_scaleMode (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_scaleMode (v); }")
			},
			"vsyncEnabled": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_vsyncEnabled (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_vsyncEnabled (v); }")
			},
		});
	}
	#end

	public function new(#if commonjs width:Dynamic = 0, height:Dynamic = 0, color:Null<Int> = null, documentClass:Class<Dynamic> = null,
		windowAttributes:Dynamic = null #else window:Window, color:Null<Int> = null #end)
	{
		#if hxtelemetry
		Telemetry.__initialize();
		#end

		super();

		__drawableType = STAGE;
		this.name = null;

		__color = 0xFFFFFFFF;
		__colorCorrection = DEFAULT;
		__colorSplit = [0xFF, 0xFF, 0xFF];
		__colorString = "#FFFFFF";
		__contentsScaleFactor = 1;
		__currentTabOrderIndex = 0;
		__deltaTime = 0;
		__displayState = NORMAL;
		__mouseMovementX = 0;
		__mouseMovementY = 0;
		__mouseX = 0;
		__mouseY = 0;
		__untransformedMouseX = 0;
		__untransformedMouseY = 0;
		__lastClickCount = 0;
		__lastClickTime = 0;
		__lastClickX = 0;
		__lastClickY = 0;
		__mouseDownByTouch = false;
		__logicalWidth = 0;
		__logicalHeight = 0;
		__displayMatrix = new Matrix();
		__displayRect = new Rectangle();
		__renderDirty = true;

		stage3Ds = new Vector();
		for (i in 0...#if mobile 2 #else 4 #end)
		{
			stage3Ds.push(new Stage3D(this));
		}

		this.stage = this;
		__root = this;

		#if openfl_flash_strict
		align = "";
		#else
		align = StageAlign.TOP_LEFT;
		#end
		allowsFullScreen = true;
		allowsFullScreenInteractive = true;
		__quality = StageQuality.HIGH;
		#if openfl_flash_strict
		__scaleMode = StageScaleMode.SHOW_ALL;
		#else
		__scaleMode = StageScaleMode.NO_SCALE;
		#end
		showDefaultContextMenu = true;
		softKeyboardRect = new Rectangle();
		stageFocusRect = true;

		#if (mac || ios || tvos)
		__macKeyboard = true;
		#elseif (js && html5)
		__macKeyboard = untyped #if haxe4 js.Syntax.code #else __js__ #end ("/AppleWebKit/.test (navigator.userAgent) && /Mobile\\/\\w+/.test (navigator.userAgent) || /Mac/.test (navigator.platform)");
		#end

		__clearBeforeRender = true;
		__forceRender = false;
		__stack = [];
		__rollOutStack = [];
		__touchData = new Map<Int, TouchData>();

		if (Lib.current.__loaderInfo == null)
		{
			Lib.current.__loaderInfo = LoaderInfo.create(null);
			Lib.current.__loaderInfo.content = Lib.current;
		}

		// TODO: Do not rely on Lib.current
		__uncaughtErrorEvents = Lib.current.__loaderInfo.uncaughtErrorEvents;

		#if commonjs
		if (windowAttributes == null) windowAttributes = {};
		var app:OpenFLApplication = null;

		if (!Math.isNaN(width))
		{
			var resizable = (width == 0 && width == 0);

			#if (js && html5)
			if (windowAttributes.element != null)
			{
				element = windowAttributes.element;
			}
			else
			{
				element = Browser.document.createElement("div");
			}

			if (resizable)
			{
				element.style.width = "100%";
				element.style.height = "100%";
			}
			#else
			element = null;
			#end

			windowAttributes.width = width;
			windowAttributes.height = height;
			windowAttributes.element = element;
			windowAttributes.resizable = resizable;

			windowAttributes.stage = this;

			if (!Reflect.hasField(windowAttributes, "context")) windowAttributes.context = {};
			var contextAttributes = windowAttributes.context;
			if (Reflect.hasField(windowAttributes, "renderer"))
			{
				var type = Std.string(windowAttributes.renderer);
				if (type == "webgl1")
				{
					contextAttributes.type = RenderContextType.WEBGL;
					contextAttributes.version = "1";
				}
				else if (type == "webgl2")
				{
					contextAttributes.type = RenderContextType.WEBGL;
					contextAttributes.version = "2";
				}
				else
				{
					Reflect.setField(contextAttributes, "type", windowAttributes.renderer);
				}
			}
			if (!Reflect.hasField(contextAttributes, "stencil")) contextAttributes.stencil = true;
			if (!Reflect.hasField(contextAttributes, "depth")) contextAttributes.depth = true;
			if (!Reflect.hasField(contextAttributes, "background")) contextAttributes.background = null;

			app = new OpenFLApplication();
			window = app.createWindow(windowAttributes);

			this.color = color;
		}
		else
		{
			this.window = cast width;
			this.color = height;
		}
		#else
		this.application = window.application;
		this.window = window;
		this.color = color;
		#end

		__contentsScaleFactor = window.scale;
		__wasFullscreen = window.fullscreen;

		__resize();

		if (Lib.current.stage == null)
		{
			stage.__addChild(Lib.current);
		}

		#if commonjs
		if (documentClass != null)
		{
			DisplayObject.__initStage = this;
			var sprite:Sprite = cast Type.createInstance(documentClass, []);
			// __addChild (sprite); // done by init stage
			sprite.dispatchEvent(new Event(Event.ADDED_TO_STAGE, false, false));
		}

		if (app != null)
		{
			// the window has added the stage to the application already
			app.exec();
		}

		Lib.current.__loaderInfo.dispatchEvent(new openfl.events.Event(openfl.events.Event.INIT));
		Lib.current.__loaderInfo.dispatchEvent(new openfl.events.Event(openfl.events.Event.COMPLETE));
		#end
	}

	@SuppressWarnings("checkstyle:Dynamic")
	public override function addEventListener<T>(type:EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);

		// What is known already is said once more, at the end of the frame
		if (type == StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY) __stageVideoListenerAdded = true;

		// AIR says it once, after the first frame. That may be before there is a document class here
		if (type == VsyncStateChangeAvailabilityEvent.VSYNC_STATE_CHANGE_AVAILABILITY
			&& !__vsyncAvailabilityDispatched) __vsyncListenerAdded = true;
	}

	/**
		Gives the focus to an object, saying from which direction it comes. An
		object with parts of its own that can have the focus, such as a component,
		can choose its first or last part by the `direction` property of the
		`focusIn` event.

		Setting the `focus` property gives the focus from the direction
		`FocusDirection.NONE`.

		@param objectToFocus The object to focus, or `null` to clear the focus.
		@param direction     The direction, one of the constants of the
							 FocusDirection class.
		@throws ArgumentError The direction is unknown (#2004).
	**/
	public function assignFocus(objectToFocus:InteractiveObject, direction:FocusDirection):Void
	{
		switch (direction)
		{
			case BOTTOM, NONE, TOP:
				__setFocus(objectToFocus, direction, CONTENT_TRIGGERED);
			default:
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}
	}

	/**
		Calling the `invalidate()` method signals Flash runtimes to
		alert display objects on the next opportunity it has to render the display
		list (for example, when the playhead advances to a new frame). After you
		call the `invalidate()` method, when the display list is next
		rendered, the Flash runtime sends a `render` event to each
		display object that has registered to listen for the `render`
		event. You must call the `invalidate()` method each time you
		want the Flash runtime to send `render` events.

		The `render` event gives you an opportunity to make changes
		to the display list immediately before it is actually rendered. This lets
		you defer updates to the display list until the latest opportunity. This
		can increase performance by eliminating unnecessary screen updates.

		The `render` event is dispatched only to display objects
		that are in the same security domain as the code that calls the
		`stage.invalidate()` method, or to display objects from a
		security domain that has been granted permission via the
		`Security.allowDomain()` method.

	**/
	public override function invalidate():Void
	{
		__invalidated = true;

		// TODO: Should this not mark as dirty?
		__renderDirty = true;
	}

	/**
		Determines whether the `focus` property would return `null` because the
		object with the focus is in another security sandbox.

		@return `false`: OpenFL has one security sandbox.
	**/
	public function isFocusInaccessible():Bool
	{
		return false;
	}

	public override function localToGlobal(pos:Point):Point
	{
		return pos.clone();
	}

	/**
		Turns the stage so that it is wider than high, or higher than wide,
		whichever way the device is held.

		_OpenFL target support:_ Except when targeting AIR on a mobile device, the
		stage is not turned. The orientation may be restricted at build-time in a
		project.xml file, using `<app orientation="landscape"/>` or
		`<app orientation="portrait"/>`.

		@param newAspectRatio The new aspect ratio, one of the constants of the
							  StageAspectRatio class.
		@throws ArgumentError The aspect ratio is unknown (#2004).

		@see `Stage.supportsOrientationChange`
	**/
	public function setAspectRatio(newAspectRatio:StageAspectRatio):Void
	{
		switch (newAspectRatio)
		{
			case ANY, LANDSCAPE, PORTRAIT:
			default:
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}
	}

	/**
		Sets the stage to the specified orientation.

		Set the `newOrientation` parameter to one of the following four values
		defined as constants in the StageOrientation class:

		| StageOrientation constant        | Stage orientation                                         |
		| -------------------------------- | --------------------------------------------------------- |
		| `StageOrientation.DEFAULT`       | The screen is in the default orientation (right-side up). |
		| `StageOrientation.ROTATED_RIGHT` | The screen is rotated right.                              |
		| `StageOrientation.ROTATED_LEFT`  | The screen is rotated left.                               |
		| `StageOrientation.UPSIDE_DOWN`   | The screen is rotated upside down.                        |

		Do not set the parameter to `StageOrientation.UNKNOWN` or any string
		value other than those listed in the table.

		Check the list provided by the `supportedOrientations` property to
		determine which orientations are supported by the current device.

		Setting the orientation is an asynchronous operation. It is not
		guaranteed to be complete immediately after you call the
		`setOrientation()` method. Add an event listener for the
		`orientationChange` event to determine when the orientation change is
		complete.

		**Note:** The `setOrientation()` method does not cause an
		`orientationChanging` event to be dispatched.

		_OpenFL target support:_ May be called when targeting Adobe AIR only.
		Calls to this method are always ignored on all other targets. Orientation
		may be restricted at build-time only in a project.xml file using
		`<app orientation="landscape"/>` or `<app orientation="portrait"/>`.

		_Adobe AIR profile support:_ This feature is supported on mobile
		devices, but it is not supported on desktop operating systems or AIR for
		TV devices. You can test for support at run time using the
		`Stage.supportsOrientationChange` property. See
		[AIR Profile Support](http://help.adobe.com/en_US/air/build/WS144092a96ffef7cc16ddeea2126bb46b82f-8000.html)
		for more information regarding API support across multiple profiles.

		@see `Stage.supportedOrientations`
		@see `Stage.orientation`
	**/
	public function setOrientation(newOrientation:StageOrientation):Void {}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __broadcastsOffStage():Bool
	{
		#if lime
		if (window != null && window.application != null)
		{
			for (window in window.application.windows)
			{
				#if lime_skip_invisible_windows
				if (!window.visible) continue;
				#end
				if (window.context == null) continue;
				return window == this.window;
			}
		}
		#end
		return true;
	}

	@:noCompletion private function __broadcastEvent(event:Event):Void
	{
		var dispatchers = DisplayObject.__broadcastEvents.get(event.type);

		if (dispatchers != null && dispatchers.length > 0)
		{
			// Objects may stop or start listening meanwhile. The event goes to those that listen now, and still do when
			// it is their turn. The array is used again the next time, unless an error in a listener left it here.
			var receivers = __broadcastReceivers != null ? __broadcastReceivers : [];
			__broadcastReceivers = null;

			for (dispatcher in dispatchers)
			{
				receivers.push(dispatcher);
			}

			for (dispatcher in receivers)
			{
				// Each gets it as an event of its own
				event.target = null;
				event.__isCanceled = false;
				event.__isCanceledNow = false;

				// An object on no stage gets the event once, from the first stage
				if (dispatcher.stage == this || (dispatcher.stage == null && __broadcastsOffStage()))
				{
					if (__uncaughtErrorEvents.__enabled)
					{
						try
						{
							dispatcher.__dispatch(event);
						}
						catch (e:Dynamic)
						{
							__handleError(e);
						}
					}
					else
					{
						dispatcher.__dispatch(event);
					}
				}
			}

			#if haxe4
			receivers.resize(0);
			#else
			receivers.splice(0, receivers.length);
			#end
			__broadcastReceivers = receivers;
		}
	}

	@:noCompletion private function __createRenderer():Void
	{
		#if lime
		var windowWidth = Std.int(window.width * window.scale);
		var windowHeight = Std.int(window.height * window.scale);

		switch (window.context.type)
		{
			case OPENGL, OPENGLES, WEBGL:
				#if (!disable_cffi && (!html5 || !canvas))
				context3D = new Context3D(this);
				#if openfl_dpi_aware
				context3D.configureBackBuffer(windowWidth, windowHeight, 0, true, true, true);
				#else
				var unscaledWindowWidth = Std.int(window.width);
				var unscaledWindowHeight = Std.int(window.height);
				context3D.configureBackBuffer(unscaledWindowWidth, unscaledWindowHeight, 0, true, true, true);
				#end
				context3D.present();
				__renderer = new OpenGLRenderer(context3D);
				#end

			case CANVAS:
				#if (js && html5)
				__renderer = new CanvasRenderer(window.context.canvas2D);
				#end

			case DOM:
				#if (js && html5)
				__renderer = new DOMRenderer(window.context.dom);
				#end

			case CAIRO:
				#if lime_cairo
				__renderer = new CairoRenderer(window.context.cairo);
				#end

			default:
		}

		if (__renderer != null)
		{
			__renderer.__allowSmoothing = (quality != LOW);
			#if (js && html5 && dom && !openfl_disable_hdpi)
			__renderer.__pixelRatio = Browser.window.devicePixelRatio;
			#else
			__renderer.__pixelRatio = #if openfl_disable_hdpi 1 #else window.scale #end;
			#end
			__renderer.__worldTransform = __displayMatrix;
			__renderer.__stage = this;

			__renderer.__resize(windowWidth, windowHeight);
		}
		#end
	}

	@:noCompletion private function __dispatchStageVideoAvailability():Void
	{
		var isAvailable = __showsVideos();
		var event = new StageVideoAvailabilityEvent(StageVideoAvailabilityEvent.STAGE_VIDEO_AVAILABILITY, false, false,
			isAvailable ? StageVideoAvailability.AVAILABLE : StageVideoAvailability.UNAVAILABLE);
		event.driver = context3D != null ? context3D.driverInfo : "software";
		event.reason = isAvailable ? StageVideoAvailabilityReason.NO_ERROR : StageVideoAvailabilityReason.UNAVAILABLE;
		__dispatchEvent(event);
	}

	@SuppressWarnings(["checkstyle:Dynamic", "checkstyle:LeftCurly"])
	@:noCompletion private override function __dispatchEvent(event:Event):Bool
	{
		var result:Bool;
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				result = super.__dispatchEvent(event);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
				result = false;
			}
		}
		else
		{
			result = super.__dispatchEvent(event);
		}
		return result;
	}

	// Returns whether a menu was displayed
	@:noCompletion private function __dispatchContextMenu(target:InteractiveObject, stack:Array<DisplayObject>, targetPoint:Point):Bool
	{
		var event = MouseEvent.__create(MouseEvent.CONTEXT_MENU, 2, 0, __mouseX, __mouseY, target.__globalToLocal(targetPoint, new Point()), target);
		event.cancelable = true;
		// In Flash the button is still down. Lime asks for menus to open once it is up: on some
		// platforms, a menu that opens before takes the release, and the next press is lost.
		event.buttonDown = true;

		__contextMenuDisplayed = false;
		__dispatchStack(event, stack);

		// An item may close the window
		if (event.__updateAfterEventFlag && window != null)
		{
			__renderAfterEvent();
		}

		return __contextMenuDisplayed;
	}

	@:noCompletion private function __dispatchPendingMouseEvent():Void
	{
		if (__pendingMouseEvent)
		{
			__onMouse(MouseEvent.MOUSE_MOVE, __pendingMouseX, __pendingMouseY, 0);
			__pendingMouseEvent = false;
		}
		else if (__mouseOverTarget != null)
		{
			// what has changed since the last frame. a full __hitTest() follows
			// after each frame in __updateMouseOver()
			if (__mouseOverTarget.__transformDirty || __mouseOverTarget.stage == null || !__mouseOverTarget.visible || !__mouseOverTarget.mouseEnabled)
			{
				__onMouse(null, __untransformedMouseX, __untransformedMouseY, 0);
			}
			else
			{
				var current:DisplayObjectContainer = __mouseOverTarget.parent;
				while (current != null)
				{
					// parents get mostly similar checks to __mouseOverTarget,
					// but switch to mouseChildren instead of mouseEnabled.
					if (current.__transformDirty || current.stage == null || !current.visible || !current.mouseChildren)
					{
						__onMouse(null, __untransformedMouseX, __untransformedMouseY, 0);
						break;
					}
					current = current.parent;
				}
			}
		}
	}

	@SuppressWarnings(["checkstyle:Dynamic", "checkstyle:LeftCurly"])
	@:noCompletion private function __dispatchStack(event:Event, stack:Array<DisplayObject>):Void
	{
		// TODO: Prevent repetition
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				var target:DisplayObject;
				var length = stack.length;

				if (length == 0)
				{
					event.eventPhase = EventPhase.AT_TARGET;
					target = cast event.target;
					target.__dispatch(event);
				}
				else
				{
					event.eventPhase = EventPhase.CAPTURING_PHASE;
					event.target = stack[stack.length - 1];

					if (event.target == this)
					{
						// special case: even when the stage is the target, it
						// dispatches for both CAPTURING_PHASE and AT_TARGET.
						target = cast event.target;
						target.__dispatch(event);
					}
					else
					{
						for (i in 0...length - 1)
						{
							stack[i].__dispatch(event);

							if (event.__isCanceled)
							{
								return;
							}
						}
					}

					event.eventPhase = EventPhase.AT_TARGET;
					target = cast event.target;
					target.__dispatch(event);

					if (event.__isCanceled)
					{
						return;
					}

					if (event.bubbles)
					{
						event.eventPhase = EventPhase.BUBBLING_PHASE;
						var i = length - 2;

						while (i >= 0)
						{
							stack[i].__dispatch(event);

							if (event.__isCanceled)
							{
								return;
							}

							i--;
						}
					}
				}
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			var target:DisplayObject;
			var length = stack.length;

			if (length == 0)
			{
				event.eventPhase = EventPhase.AT_TARGET;
				target = cast event.target;
				target.__dispatch(event);
			}
			else
			{
				event.eventPhase = EventPhase.CAPTURING_PHASE;
				event.target = stack[stack.length - 1];

				for (i in 0...length - 1)
				{
					stack[i].__dispatch(event);

					if (event.__isCanceled)
					{
						return;
					}
				}

				event.eventPhase = EventPhase.AT_TARGET;
				target = cast event.target;
				target.__dispatch(event);

				if (event.__isCanceled)
				{
					return;
				}

				if (event.bubbles)
				{
					event.eventPhase = EventPhase.BUBBLING_PHASE;
					var i = length - 2;

					while (i >= 0)
					{
						stack[i].__dispatch(event);

						if (event.__isCanceled)
						{
							return;
						}

						i--;
					}
				}
			}
		}
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __dispatchTarget(target:EventDispatcher, event:Event):Bool
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				return target.__dispatchEvent(event);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
				return false;
			}
		}
		else
		{
			return target.__dispatchEvent(event);
		}
	}

	@:noCompletion private function __drag(mouse:Point):Void
	{
		__dragTo(__dragObject, mouse, __dragOffsetX, __dragOffsetY, __dragBounds);
	}

	@:noCompletion private function __dragTo(object:Sprite, point:Point, offsetX:Float, offsetY:Float, bounds:Rectangle):Void
	{
		var parent = object.parent;
		if (parent != null)
		{
			parent.__getWorldTransform().__transformInversePoint(point);
		}

		var x = point.x + offsetX;
		var y = point.y + offsetY;

		if (bounds != null)
		{
			if (x < bounds.x)
			{
				x = bounds.x;
			}
			else if (x > bounds.right)
			{
				x = bounds.right;
			}

			if (y < bounds.y)
			{
				y = bounds.y;
			}
			else if (y > bounds.bottom)
			{
				y = bounds.bottom;
			}
		}

		object.x = x;
		object.y = y;
	}

	@:noCompletion private function __getDropTarget(object:Sprite, stageX:Float, stageY:Float, overTarget:InteractiveObject):DisplayObject
	{
		var dropTarget:DisplayObject = null;

		if (object.contains(overTarget))
		{
			// What is dragged does not cover what is below it
			var visible = object.__visible;
			object.__visible = false;

			var stack:Array<DisplayObject> = [];

			if (__hitTest(stageX, stageY, true, stack, true, this) && stack.length > 0)
			{
				dropTarget = stack[stack.length - 1];
			}

			object.__visible = visible;
		}
		else if (overTarget != this)
		{
			dropTarget = overTarget;
		}

		return dropTarget;
	}

	@:noCompletion private function __normalizeDragBounds(bounds:Rectangle):Rectangle
	{
		if (bounds == null) return null;

		var result = new Rectangle();
		var right = bounds.right;
		var bottom = bounds.bottom;
		result.x = right < bounds.x ? right : bounds.x;
		result.y = bottom < bounds.y ? bottom : bounds.y;
		result.width = Math.abs(bounds.width);
		result.height = Math.abs(bounds.height);
		return result;
	}

	/**
		With a `tabIndex` on any object only those that have one take part, in the order of
		it. Without, all do, in the order of their places.
	**/
	@:noCompletion private function __getTabOrder():Array<InteractiveObject>
	{
		var stack = new Array<InteractiveObject>();
		__tabTest(stack);

		var indexed = [for (object in stack) if (object.tabIndex > -1) object];

		if (indexed.length > 0)
		{
			ArraySort.sort(indexed, function(a, b) return a.tabIndex - b.tabIndex);
			return indexed;
		}

		if (stack.length < 2) return stack;

		var places = [for (object in stack) {object: object, place: __getTabPlace(object)}];
		ArraySort.sort(places, function(a, b) return a.place < b.place ? -1 : (a.place > b.place ? 1 : 0));
		return [for (entry in places) entry.object];
	}

	/**
		A row counts as six columns, as in Flash. What draws nothing has no place, and comes last.
	**/
	@:noCompletion private function __getTabPlace(object:InteractiveObject):Float
	{
		var bounds = object.getBounds(this);
		return bounds.width == 0 && bounds.height == 0 ? Math.POSITIVE_INFINITY : bounds.x + 6 * bounds.y;
	}

	/**
		Where to go from an object that takes no part itself. The result is outside of the order
		when nothing follows.
	**/
	@:noCompletion private function __getTabIndexNear(object:InteractiveObject, order:Array<InteractiveObject>, backwards:Bool):Int
	{
		if (order[0].tabIndex > -1) return backwards ? order.length - 1 : 0;

		var place = __getTabPlace(object);
		var index = 0;
		while (index < order.length && (backwards ? __getTabPlace(order[index]) < place : __getTabPlace(order[index]) <= place)) index++;
		return backwards ? index - 1 : index;
	}

	@:noCompletion private override function __getInteractive(stack:Array<DisplayObject>):Bool
	{
		if (stack != null)
		{
			stack.push(this);
		}

		return true;
	}

	@:noCompletion private override function __globalToLocal(global:Point, local:Point):Point
	{
		if (global != local)
		{
			local.copyFrom(global);
		}

		return local;
	}

	@SuppressWarnings("checkstyle:Dynamic")
	@:noCompletion private function __handleError(e:Dynamic):Void
	{
		if (!Lib.current.__loaderInfo.__dispatchUncaughtError(e))
		{
			Log.println(CallStack.toString(CallStack.exceptionStack()));
			Log.println(Std.string(e));

			#if (cpp && !cppia)
			untyped __cpp__("throw e");
			#elseif neko
			neko.Lib.rethrow(e);
			#elseif js
			try
			{
				#if (haxe >= "4.1.0")
				var exc = e;
				#else
				var exc = @:privateAccess haxe.CallStack.lastException;
				#end
				if (exc != null && Reflect.hasField(exc, "stack") && exc.stack != null && exc.stack != "")
				{
					untyped #if haxe4 js.Syntax.code #else __js__ #end ("console.log")(exc.stack);
					e.stack = exc.stack;
				}
				else
				{
					var msg = CallStack.toString(CallStack.callStack());
					untyped #if haxe4 js.Syntax.code #else __js__ #end ("console.log")(msg);
				}
			}
			catch (e2:Dynamic) {}
			untyped #if haxe4 js.Syntax.code #else __js__ #end ("throw e");
			#elseif cs
			throw e;
			// cs.Lib.rethrow (e);
			#elseif hl
			hl.Api.rethrow(e);
			#else
			throw e;
			#end
		}
	}

	@:noCompletion private function __isClickedByEnter(object:InteractiveObject):Bool
	{
		if (object == null || !object.mouseEnabled || !object.visible) return false;

		if ((object is SimpleButton))
		{
			return object.focusRect == null ? stageFocusRect : object.focusRect;
		}

		// With a focusRect of its own a Sprite is clicked, even when that is false
		return (object is Sprite) && cast(object, Sprite).buttonMode && (object.focusRect != null || stageFocusRect);
	}

	@:noCompletion private function __dispatchKeyClick(object:InteractiveObject):Void
	{
		var stack = new Array<DisplayObject>();
		object.__getInteractive(stack);
		stack.reverse();

		var localPoint = Point.__pool.get();
		var targetPoint = Point.__pool.get();
		targetPoint.x = __mouseX;
		targetPoint.y = __mouseY;

		#if openfl_pool_events
		var event = MouseEvent.__pool.get();
		event.type = MouseEvent.CLICK;
		event.stageX = __mouseX;
		event.stageY = __mouseY;
		var local = object.__globalToLocal(targetPoint, localPoint);
		event.localX = local.x;
		event.localY = local.y;
		event.target = object;
		event.clickCount = 0;
		#else
		var event = MouseEvent.__create(MouseEvent.CLICK, 0, 0, __mouseX, __mouseY, object.__globalToLocal(targetPoint, localPoint), object);
		#end

		__dispatchStack(event, stack);

		if (event.__updateAfterEventFlag)
		{
			__renderAfterEvent();
		}

		#if openfl_pool_events
		MouseEvent.__pool.release(event);
		#end

		Point.__pool.release(targetPoint);
		Point.__pool.release(localPoint);
	}

	#if lime
	@:noCompletion private function __onKey(type:String, keyCode:KeyCode, modifier:KeyModifier):Void
	{
		__dispatchPendingMouseEvent();

		MouseEvent.__altKey = modifier.altKey;
		MouseEvent.__commandKey = modifier.metaKey;
		MouseEvent.__controlKey = modifier.ctrlKey;
		MouseEvent.__ctrlKey = __macKeyboard ? (modifier.ctrlKey || modifier.metaKey) : modifier.ctrlKey;
		MouseEvent.__shiftKey = modifier.shiftKey;
		Keyboard.capsLock = modifier.capsLock;
		Keyboard.numLock = modifier.numLock;

		var stack = new Array<DisplayObject>();

		if (__focus == null)
		{
			__getInteractive(stack);
		}
		else
		{
			__focus.__getInteractive(stack);
		}

		if (stack.length > 0)
		{
			var keyLocation = Keyboard.__getKeyLocation(keyCode);
			var keyCode = Keyboard.__convertKeyCode(keyCode);
			var charCode = Keyboard.__getCharCode(keyCode, modifier.shiftKey, modifier.capsLock);

			if (type == KeyboardEvent.KEY_UP && keyCode == Keyboard.SPACE && (__focus is Sprite))
			{
				var sprite = cast(__focus, Sprite);
				if (sprite.buttonMode && sprite.focusRect == true)
				{
					__dispatchKeyClick(sprite);
				}
			}

			// Flash Player events are not cancelable, should we make only some events (like APP_CONTROL_BACK) cancelable?

			var event = new KeyboardEvent(type, true, true, charCode, keyCode, keyLocation,
				__macKeyboard ? (modifier.ctrlKey || modifier.metaKey) : modifier.ctrlKey, modifier.altKey, modifier.shiftKey, modifier.ctrlKey,
				modifier.metaKey);

			stack.reverse();
			__dispatchStack(event, stack);

			if (event.__preventDefault)
			{
				if (type == KeyboardEvent.KEY_DOWN)
				{
					window.onKeyDown.cancel();
				}
				else
				{
					window.onKeyUp.cancel();
				}
			}
			else
			{
				if (type == KeyboardEvent.KEY_DOWN && (__focus is TextField))
				{
					cast(__focus, TextField).__onStageKeyDown(keyCode, modifier);
				}

				if (type == KeyboardEvent.KEY_DOWN
					&& (keyCode == Keyboard.ENTER || keyCode == Keyboard.NUMPAD_ENTER)
					&& !event.__isCanceledNow
					&& __isClickedByEnter(__focus))
				{
					__dispatchKeyClick(__focus);
				}

				if (type == KeyboardEvent.KEY_DOWN && keyCode == Keyboard.TAB)
				{
					var tabStack = __getTabOrder();
					var nextIndex = -1;
					var nextObject:InteractiveObject = null;
					var nextOffset = modifier.shiftKey ? -1 : 1;

					if (tabStack.length > 1)
					{
						if (focus != null)
						{
							var index = tabStack.indexOf(focus);
							nextIndex = index > -1 ? index + nextOffset : __getTabIndexNear(focus, tabStack, modifier.shiftKey);
						}
						else
						{
							nextIndex = __currentTabOrderIndex;
						}
					}
					else if (tabStack.length == 1)
					{
						nextObject = tabStack[0];

						if (focus == nextObject) nextObject = null;
					}

					var cancelTab = nextIndex >= 0 && nextIndex < tabStack.length;
					if (tabStack.length == 1 || tabStack.length == 0 && focus != null)
					{
						nextIndex = 0;
					}
					else if (tabStack.length > 1)
					{
						if (nextIndex < 0) nextIndex += tabStack.length;

						nextIndex %= tabStack.length;
						nextObject = tabStack[nextIndex];

						if (nextObject == focus)
						{
							nextIndex += nextOffset;

							if (nextIndex < 0) nextIndex += tabStack.length;

							nextIndex %= tabStack.length;
							nextObject = tabStack[nextIndex];
						}
					}

					var focusEvent:FocusEvent = null;

					if (focus != null)
					{
						focusEvent = new FocusEvent(FocusEvent.KEY_FOCUS_CHANGE, true, true, nextObject, modifier.shiftKey, 0);

						stack = [];

						focus.__getInteractive(stack);
						stack.reverse();

						__dispatchStack(focusEvent, stack);

						if (focusEvent.isDefaultPrevented())
						{
							window.onKeyDown.cancel();
						}
					}

					if (focusEvent == null || !focusEvent.isDefaultPrevented())
					{
						__currentTabOrderIndex = nextIndex;
						if (nextObject != null) focus = nextObject;
						if (cancelTab)
						{
							// ensure that the html5 target does not lose focus
							// to the browser every time that tab is pressed
							window.onKeyDown.cancel();
						}

						// TODO: handle border around focus
					}
				}
				else if (type == KeyboardEvent.KEY_DOWN
					&& focus != null
					&& !#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (focus, TextField))
				{
					var ctrlKey = (__macKeyboard ? (modifier.ctrlKey || modifier.metaKey) : modifier.ctrlKey);
					if (ctrlKey && !modifier.altKey && !modifier.shiftKey)
					{
						switch (keyCode)
						{
							case Keyboard.C:
								// flash docs say that bubbles and cancelable
								// are false, but they're actually true
								#if openfl_pool_events
								var copyEvent = Event.__pool.get();
								copyEvent.type = Event.COPY;
								copyEvent.bubbles = true;
								copyEvent.cancelable = true;
								#else
								var copyEvent = new Event(Event.COPY, true, true);
								#end

								focus.dispatchEvent(copyEvent);

								#if openfl_pool_events
								Event.__pool.release(copyEvent);
								#end
							case Keyboard.X:
								#if openfl_pool_events
								var cutEvent = Event.__pool.get();
								cutEvent.type = Event.CUT;
								cutEvent.bubbles = true;
								cutEvent.cancelable = true;
								#else
								var cutEvent = new Event(Event.CUT, true, true);
								#end

								focus.dispatchEvent(cutEvent);

								#if openfl_pool_events
								Event.__pool.release(cutEvent);
								#end
							case Keyboard.V:
								#if openfl_pool_events
								var pasteEvent = Event.__pool.get();
								pasteEvent.type = Event.PASTE;
								pasteEvent.bubbles = true;
								pasteEvent.cancelable = true;
								#else
								var pasteEvent = new Event(Event.PASTE, true, true);
								#end

								focus.dispatchEvent(pasteEvent);

								#if openfl_pool_events
								Event.__pool.release(pasteEvent);
								#end
							case Keyboard.A:
								#if openfl_pool_events
								var selectAllEvent = Event.__pool.get();
								selectAllEvent.type = Event.SELECT_ALL;
								selectAllEvent.bubbles = true;
								selectAllEvent.cancelable = true;
								#else
								var selectAllEvent = new Event(Event.SELECT_ALL, true, true);
								#end

								focus.dispatchEvent(selectAllEvent);

								#if openfl_pool_events
								Event.__pool.release(selectAllEvent);
								#end
						}
					}
				}

				// TODO: handle arrow keys changing the focus
			}

			if (event.__updateAfterEventFlag)
			{
				__renderAfterEvent();
			}
		}
	}
	#end

	#if lime
	@:noCompletion private function __onLimeCreateWindow(window:Window):Void
	{
		if (this.window != window) return;

		window.onActivate.add(__onLimeWindowActivate.bind(window));
		window.onClose.add(__onLimeWindowClose.bind(window), false, -9000);
		window.onDeactivate.add(__onLimeWindowDeactivate.bind(window));
		#if ((lime >= "8.4.0") && (!flash_doc_gen || air_doc_gen))
		window.onDragEnter.add(__onLimeDragEnter.bind(window));
		window.onDragLeave.add(__onLimeDragLeave.bind(window));
		window.onDragOver.add(__onLimeDragOver.bind(window));
		window.onDrop.add(__onLimeDrop.bind(window));
		if (NativeDragManager.__listening) window.dropTarget = true;
		#end
		window.onDropFile.add(__onLimeWindowDropFile.bind(window));
		window.onEnter.add(__onLimeWindowEnter.bind(window));
		window.onExpose.add(__onLimeWindowExpose.bind(window));
		window.onFocusIn.add(__onLimeWindowFocusIn.bind(window));
		window.onFocusOut.add(__onLimeWindowFocusOut.bind(window));
		window.onFullscreen.add(__onLimeWindowFullscreen.bind(window));
		window.onKeyDown.add(__onLimeKeyDown.bind(window));
		window.onKeyUp.add(__onLimeKeyUp.bind(window));
		window.onLeave.add(__onLimeWindowLeave.bind(window));
		window.onMinimize.add(__onLimeWindowMinimize.bind(window));
		window.onMouseDown.add(__onLimeMouseDown.bind(window));
		window.onMouseMove.add(__onLimeMouseMove.bind(window));
		window.onMouseMoveRelative.add(__onLimeMouseMoveRelative.bind(window));
		window.onMouseUp.add(__onLimeMouseUp.bind(window));
		window.onMouseWheel.add(__onLimeMouseWheel.bind(window));
		window.onMove.add(__onLimeWindowMove.bind(window));
		window.onRender.add(__onLimeRender);
		window.onRenderContextLost.add(__onLimeRenderContextLost);
		window.onRenderContextRestored.add(__onLimeRenderContextRestored);
		window.onResize.add(__onLimeWindowResize.bind(window));
		window.onRestore.add(__onLimeWindowRestore.bind(window));
		#if (lime >= "8.4.0")
		window.onScreenKeyboardHide.add(__onLimeScreenKeyboardHide.bind(window));
		window.onScreenKeyboardShow.add(__onLimeScreenKeyboardShow.bind(window));
		#end
		window.onTextEdit.add(__onLimeTextEdit.bind(window));
		window.onTextInput.add(__onLimeTextInput.bind(window));

		__onLimeWindowCreate(window);
	}

	#if ((lime >= "8.4.0") && (!flash_doc_gen || air_doc_gen))
	@:noCompletion private function __onLimeDragEnter(window:Window, data:DragData, x:Float, y:Float):Void
	{
		if (this.window != window) return;

		NativeDragManager.__onDragEnter(this, data, Std.int(x * window.scale), Std.int(y * window.scale));
	}

	@:noCompletion private function __onLimeDragLeave(window:Window):Void
	{
		if (this.window != window) return;

		NativeDragManager.__onDragLeave(this);
	}

	@:noCompletion private function __onLimeDragOver(window:Window, x:Float, y:Float):Void
	{
		if (this.window != window) return;

		NativeDragManager.__onDragOver(this, Std.int(x * window.scale), Std.int(y * window.scale));
	}

	@:noCompletion private function __onLimeDrop(window:Window, data:DragData, x:Float, y:Float):Void
	{
		if (this.window != window) return;

		NativeDragManager.__onDrop(this, data);
	}
	#end

	@:noCompletion private function __onLimeGamepadAxisMove(gamepad:Gamepad, axis:GamepadAxis, value:Float):Void
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				GameInput.__onGamepadAxisMove(gamepad, axis, value);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			GameInput.__onGamepadAxisMove(gamepad, axis, value);
		}
	}

	@:noCompletion private function __onLimeGamepadButtonDown(gamepad:Gamepad, button:GamepadButton):Void
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				GameInput.__onGamepadButtonDown(gamepad, button);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			GameInput.__onGamepadButtonDown(gamepad, button);
		}
	}

	@:noCompletion private function __onLimeGamepadButtonUp(gamepad:Gamepad, button:GamepadButton):Void
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				GameInput.__onGamepadButtonUp(gamepad, button);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			GameInput.__onGamepadButtonUp(gamepad, button);
		}
	}

	@:noCompletion private function __onLimeGamepadConnect(gamepad:Gamepad):Void
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				GameInput.__onGamepadConnect(gamepad);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			GameInput.__onGamepadConnect(gamepad);
		}

		gamepad.onAxisMove.add(__onLimeGamepadAxisMove.bind(gamepad));
		gamepad.onButtonDown.add(__onLimeGamepadButtonDown.bind(gamepad));
		gamepad.onButtonUp.add(__onLimeGamepadButtonUp.bind(gamepad));
		gamepad.onDisconnect.add(__onLimeGamepadDisconnect.bind(gamepad));
	}

	@:noCompletion private function __onLimeGamepadDisconnect(gamepad:Gamepad):Void
	{
		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				GameInput.__onGamepadDisconnect(gamepad);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			GameInput.__onGamepadDisconnect(gamepad);
		}
	}

	@:noCompletion private function __onLimeKeyDown(window:Window, keyCode:KeyCode, modifier:KeyModifier):Void
	{
		if (this.window == null || this.window != window) return;

		__onKey(KeyboardEvent.KEY_DOWN, keyCode, modifier);
	}

	@:noCompletion private function __onLimeKeyUp(window:Window, keyCode:KeyCode, modifier:KeyModifier):Void
	{
		if (this.window == null || this.window != window) return;

		__onKey(KeyboardEvent.KEY_UP, keyCode, modifier);
	}

	@:noCompletion private function __onLimeModuleExit(code:Int):Void
	{
		if (window != null)
		{
			var event:Event = null;

			#if openfl_pool_events
			event = Event.__pool.get();
			event.type = Event.DEACTIVATE;
			#else
			event = new Event(Event.DEACTIVATE);
			#end

			__broadcastEvent(event);

			#if openfl_pool_events
			Event.__pool.release(event);
			#end
		}
	}

	#if (js && html5)
	@:noCompletion private function __hasContextMenu(target:InteractiveObject):Bool
	{
		while (target != null)
		{
			if (target.contextMenu != null) return true;
			target = target.parent;
		}

		return false;
	}
	#end

	@:noCompletion private function __onLimeMouseDown(window:Window, x:Float, y:Float, button:Int):Void
	{
		if (this.window == null || this.window != window) return;

		#if (js && html5)
		if (__skipMouseEvent)
		{
			__skipMouseEvent = false;
			return;
		}
		#end

		__dispatchPendingMouseEvent();

		var type = switch (button)
		{
			case 1: MouseEvent.MIDDLE_MOUSE_DOWN;
			case 2: MouseEvent.RIGHT_MOUSE_DOWN;
			default: MouseEvent.MOUSE_DOWN;
		}

		__onMouse(type, Std.int(x * window.scale), Std.int(y * window.scale), button);

		var hidesDefaultContextMenu = !showDefaultContextMenu;
		#if (js && html5)
		// Some browsers show their menu when the button is pressed, before the menu of the object
		if (__hasContextMenu(__mouseDownRight)) hidesDefaultContextMenu = true;
		#end

		if (hidesDefaultContextMenu && button == 2)
		{
			window.onMouseDown.cancel();
		}
	}

	@:noCompletion private function __onLimeMouseMove(window:Window, x:Float, y:Float):Void
	{
		if (this.window == null || this.window != window) return;

		#if (js && html5)
		if (__skipMouseEvent)
		{
			__skipMouseEvent = false;
			return;
		}
		#end

		// Lime dispatches onMouseMoveRelative right after onMouseMove, so the
		// move event stays pending until its movement has been added. With
		// openfl_always_dispatch_mouse_events, __onLimeMouseMoveRelative
		// dispatches it immediately. Some moves (such as touch emulation on
		// HTML5) have no relative event, so flush those before the next one.
		#if openfl_always_dispatch_mouse_events
		if (__pendingMouseEvent)
		{
			__dispatchPendingMouseEvent();
		}
		#end
		__pendingMouseEvent = true;
		__pendingMouseX = Std.int(x * window.scale);
		__pendingMouseY = Std.int(y * window.scale);
	}

	@:noCompletion private function __onLimeMouseMoveRelative(window:Window, x:Float, y:Float):Void
	{
		if (this.window == null || this.window != window) return;

		var scaledX = x * window.scale;
		var scaledY = y * window.scale;
		__mouseMovementX += __displayMatrix.__transformInverseX(scaledX, scaledY) - __displayMatrix.__transformInverseX(0, 0);
		__mouseMovementY += __displayMatrix.__transformInverseY(scaledX, scaledY) - __displayMatrix.__transformInverseY(0, 0);

		#if openfl_always_dispatch_mouse_events
		if (__pendingMouseEvent)
		{
			__dispatchPendingMouseEvent();
		}
		#end
	}

	@:noCompletion private function __onLimeMouseUp(window:Window, x:Float, y:Float, button:Int):Void
	{
		if (this.window == null || this.window != window) return;

		#if (js && html5)
		if (__skipMouseEvent)
		{
			__skipMouseEvent = false;
			return;
		}
		#end

		__dispatchPendingMouseEvent();

		var type = switch (button)
		{
			case 1: MouseEvent.MIDDLE_MOUSE_UP;
			case 2: MouseEvent.RIGHT_MOUSE_UP;
			default: MouseEvent.MOUSE_UP;
		}

		__onMouse(type, Std.int(x * window.scale), Std.int(y * window.scale), button);

		if (!showDefaultContextMenu && button == 2)
		{
			window.onMouseUp.cancel();
		}
	}

	@:noCompletion private function __onLimeMouseWheel(window:Window, deltaX:Float, deltaY:Float, deltaMode:MouseWheelMode):Void
	{
		if (this.window == null || this.window != window) return;

		__dispatchPendingMouseEvent();

		if (deltaMode == PIXELS)
		{
			__onMouseWheel(deltaX * window.scale, deltaY * window.scale, deltaMode);
		}
		else
		{
			__onMouseWheel(deltaX, deltaY, deltaMode);
		}
	}

	#if (lime >= "8.3.0")
	@:noCompletion private function __onLimeDisplayOrientationChange(display:Int, orientation:Orientation):Void
	{
		var newStageOrientation:StageOrientation;
		switch (orientation)
		{
			case PORTRAIT:
				newStageOrientation = DEFAULT;
			case PORTRAIT_FLIPPED:
				newStageOrientation = UPSIDE_DOWN;
			case LANDSCAPE:
				newStageOrientation = ROTATED_LEFT;
			case LANDSCAPE_FLIPPED:
				newStageOrientation = ROTATED_RIGHT;
			default:
				newStageOrientation = UNKNOWN;
		}
		var oldStageOrientation = __oldStageOrientation;
		__oldStageOrientation = newStageOrientation;
		dispatchEvent(new StageOrientationEvent(StageOrientationEvent.ORIENTATION_CHANGE, true, false, oldStageOrientation, newStageOrientation));
	}
	#end

	@:noCompletion private function __renderAfterEvent():Void
	{
		var contextStage = __contextStage;
		#if (cpp || hl || neko)
		// TODO: should Lime have a public API to force rendering?
		window.__backend.render();
		#end
		__contextStage = context3D != null ? this : null;
		var cancelled = __render(window.context);
		#if (cpp || hl || neko)
		if (!cancelled)
		{
			window.__backend.contextFlip();
		}
		#end
		__endContext(contextStage);
	}

	// Each window has its own OpenGL context, and OpenFL tracks which one is current, or
	// null when it cannot know, so that a Context3D used outside of its own window's
	// render makes its context current first
	@:noCompletion private function __makeContextCurrent():Void
	{
		#if (cpp || hl || neko)
		if (window != null && window.__backend.handle != null)
		{
			window.__backend.render();
		}
		#end
		__contextStage = this;
	}

	// Makes this stage's context current, returning the stage whose context was current,
	// to make current again once done
	@:noCompletion private function __beginContext():Stage
	{
		var contextStage = __contextStage;
		if (contextStage != this) __makeContextCurrent();
		return contextStage;
	}

	@:noCompletion private static function __endContext(contextStage:Stage):Void
	{
		if (contextStage != null && contextStage != __contextStage)
		{
			contextStage.__makeContextCurrent();
		}
	}

	@:noCompletion private function __render(context:RenderContext):Bool
	{
		var cancelled = false;

		var event:Event = null;

		if (__transform3DObjects != null)
		{
			// A 3D matrix changed through its own methods marks its object dirty here
			for (displayObject in __transform3DObjects)
			{
				displayObject.__syncTransform3D();
			}
		}

		var shouldRender = #if !openfl_disable_display_render (__renderer != null #if !openfl_always_render && (__renderDirty || __forceRender) #end) #else false #end;

		if (__invalidated && shouldRender)
		{
			__invalidated = false;

			#if openfl_pool_events
			event = Event.__pool.get();
			event.type = Event.RENDER;
			#else
			event = new Event(Event.RENDER);
			#end

			__broadcastEvent(event);

			#if openfl_pool_events
			Event.__pool.release(event);
			#end
		}

		#if hxtelemetry
		var stack = Telemetry.__unwindStack();
		Telemetry.__startTiming(TelemetryCommandName.RENDER);
		#end

		#if (openfl_enable_experimental_update_queue && !dom)
		__updateQueue(false, true);
		#else
		__update(false, true);
		#end

		#if lime
		// Code run for this frame may have used another window's context
		if (context3D != null && __contextStage != this)
		{
			__makeContextCurrent();
		}

		if (__renderer != null)
		{
			if (__stageVideoLayer != null) __stageVideoLayer.__update(false, true);

			if (context3D != null)
			{
				#if openfl_stage3d_skip_idle
				// The Stage3Ds and the display list share one back buffer, so compositing a Stage3D means redrawing the
				// videos under it and the display list too. Skip all of it when nothing has changed.
				#if !openfl_disable_display_render
				var shouldComposite = shouldRender;
				#else
				var shouldComposite = true;
				#end

				for (stage3D in stage3Ds)
				{
					if (stage3D.__consumeChanges()) shouldComposite = true;
				}

				if (shouldComposite)
				{
					if (__stageVideoLayer != null && !__stageVideoLayer.isEmpty) __renderer.__render(__stageVideoLayer);

					for (stage3D in stage3Ds)
					{
						context3D.__renderStage3D(stage3D);
					}
				}

				#if !openfl_disable_display_render
				if (shouldComposite || context3D.__present) shouldRender = true;
				#end
				#else
				if (__stageVideoLayer != null && !__stageVideoLayer.isEmpty)
				{
					#if !openfl_disable_display_render
					// The Stage3D objects are drawn each time, over the videos
					for (stage3D in stage3Ds)
					{
						if (stage3D.context3D != null) shouldRender = true;
					}
					#end

					if (shouldRender) __renderer.__render(__stageVideoLayer);
				}

				for (stage3D in stage3Ds)
				{
					context3D.__renderStage3D(stage3D);
				}

				#if !openfl_disable_display_render
				if (context3D.__present) shouldRender = true;
				#end
				#end
			}

			if (shouldRender)
			{
				if (__renderer.__type == CAIRO)
				{
					#if lime_cairo
					cast(__renderer, CairoRenderer).cairo = context.cairo;
					#end
				}

				if (context3D == null)
				{
					__renderer.__clear();
					if (__stageVideoLayer != null) __renderer.__render(__stageVideoLayer);
				}

				__renderer.__render(this);
			}
			else if (context3D == null)
			{
				cancelled = true;
			}

			if (context3D != null)
			{
				if (!context3D.__present)
				{
					cancelled = true;
				}
				else
				{
					if (!__renderer.__cleared)
					{
						__renderer.__clear();
					}

					context3D.__present = false;
					context3D.__cleared = false;
				}
			}

			__renderer.__cleared = false;
		}
		#end

		#if hxtelemetry
		Telemetry.__endTiming(TelemetryCommandName.RENDER);
		Telemetry.__rewindStack(stack);
		#end

		#if HXCPP_TRACY
		cpp.vm.tracy.TracyProfiler.frameMark();
		#end

		#if (hl && hl_profile)
		hl.Profile.event(0);
		#end

		return cancelled;
	}

	@:noCompletion private function __onLimeRender(context:RenderContext):Void
	{
		if (__rendering) return;
		__rendering = true;
		// Lime made this window's context current to render it
		__contextStage = context3D != null ? this : null;

		#if hxtelemetry
		Telemetry.__advanceFrame();
		#end

		#if gl_stats
		Context3DStats.resetDrawCalls();
		#end

		var event:Event = null;

		#if openfl_pool_events
		event = Event.__pool.get();
		event.type = Event.ENTER_FRAME;

		__broadcastEvent(event);

		Event.__pool.release(event);
		event = Event.__pool.get();
		event.type = Event.FRAME_CONSTRUCTED;

		__broadcastEvent(event);

		Event.__pool.release(event);
		event = Event.__pool.get();
		event.type = Event.EXIT_FRAME;

		__broadcastEvent(event);

		Event.__pool.release(event);
		#else
		__broadcastEvent(new Event(Event.ENTER_FRAME));
		__broadcastEvent(new Event(Event.FRAME_CONSTRUCTED));
		__broadcastEvent(new Event(Event.EXIT_FRAME));
		#end

		__updateMouseOver();

		if (__stageVideoListenerAdded)
		{
			__stageVideoListenerAdded = false;
			__dispatchStageVideoAvailability();
		}

		if (__vsyncListenerAdded)
		{
			__vsyncListenerAdded = false;
			__vsyncAvailabilityDispatched = true;
			__dispatchEvent(new VsyncStateChangeAvailabilityEvent(VsyncStateChangeAvailabilityEvent.VSYNC_STATE_CHANGE_AVAILABILITY, false, false,
				__canChangeVsync()));
		}

		__renderable = true;
		__enterFrame(__deltaTime);
		if (__stageVideoLayer != null) __stageVideoLayer.__enterFrame(__deltaTime);
		__deltaTime = 0;

		var cancelled = __render(context);
		if (cancelled)
		{
			window.onRender.cancel();
		}

		// Lime makes the next window's context current, or the main window's
		__contextStage = null;
		__rendering = false;
	}

	@:noCompletion private function __onLimeRenderContextLost():Void
	{
		__renderer = null;
		context3D = null;

		for (stage3D in stage3Ds)
		{
			stage3D.__lostContext();
		}
	}

	@:noCompletion private function __onLimeRenderContextRestored(context:RenderContext):Void
	{
		__createRenderer();

		for (stage3D in stage3Ds)
		{
			stage3D.__restoreContext();
		}
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __onLimeScreenKeyboardHide(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		var target = __softKeyboardTarget;
		// The user closed the keyboard, unless the focus went elsewhere before
		var trigger = target == __focus ? SoftKeyboardTrigger.USER_TRIGGERED : __focusTrigger;

		__softKeyboardTarget = null;
		softKeyboardRect.setEmpty();

		if (__softKeyboardObject != null)
		{
			// So that it can be raised again
			__softKeyboardObject = null;
			__setTextInput(false);
		}

		if (target != null) __dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE, false, target, trigger);
	}

	@:noCompletion private function __onLimeScreenKeyboardShow(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		// From the window's points to its pixels, and from those to the stage
		var rect = window.screenKeyboardRect;
		var scale = window.scale;
		var topLeft = new Point(rect.x * scale, rect.y * scale);
		var bottomRight = new Point(rect.right * scale, rect.bottom * scale);
		__displayMatrix.__transformInversePoint(topLeft);
		__displayMatrix.__transformInversePoint(bottomRight);
		softKeyboardRect.setTo(topLeft.x, topLeft.y, bottomRight.x - topLeft.x, bottomRight.y - topLeft.y);

		if (__softKeyboardTarget == null)
		{
			var target:InteractiveObject = __focus != null ? __focus : this;

			// A TextField has asked for the keyboard already, so that this comes too late to prevent it
			if (__softKeyboardObject == null)
			{
				__dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, false, target, __focusTrigger);
			}

			__softKeyboardTarget = target;
		}

		__dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATE, false, __softKeyboardTarget, __focusTrigger);
	}
	#end

	@:noCompletion private function __onLimeTextEdit(window:Window, text:String, start:Int, length:Int):Void
	{
		if (this.window == null || this.window != window) return;

		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				IME.__updateComposition(this, text, start, length);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			IME.__updateComposition(this, text, start, length);
		}
	}

	@:noCompletion private function __onLimeTextInput(window:Window, text:String):Void
	{
		if (this.window == null || this.window != window) return;

		if (__uncaughtErrorEvents.__enabled)
		{
			try
			{
				IME.__commitComposition(this, text);
			}
			catch (e:Dynamic)
			{
				__handleError(e);
			}
		}
		else
		{
			IME.__commitComposition(this, text);
		}

		var stack = new Array<DisplayObject>();

		if (__focus == null)
		{
			__getInteractive(stack);
		}
		else
		{
			__focus.__getInteractive(stack);
		}

		var event = new TextEvent(TextEvent.TEXT_INPUT, true, true, text);
		if (stack.length > 0)
		{
			stack.reverse();
			__dispatchStack(event, stack);
		}
		else
		{
			__dispatchEvent(event);
		}

		if (event.isDefaultPrevented())
		{
			window.onTextInput.cancel();
		}
	}

	@:noCompletion private function __onLimeTouchCancel(touch:Touch):Void
	{
		// TODO: Should we handle this differently?
		var isPrimaryTouchPoint = __primaryTouch == touch;
		if (isPrimaryTouchPoint)
		{
			__primaryTouch = null;
		}

		__onTouchInput(TouchEvent.TOUCH_END, touch, isPrimaryTouchPoint, true, #if (lime >= "8.4.0") Touch.onCancel.timestamp #else Lib.getTimer() #end);
	}

	@:noCompletion private function __onLimeTouchMove(touch:Touch):Void
	{
		__onTouchInput(TouchEvent.TOUCH_MOVE, touch, __primaryTouch == touch, false, #if (lime >= "8.4.0") Touch.onMove.timestamp #else Lib.getTimer() #end);
	}

	@:noCompletion private function __onLimeTouchEnd(touch:Touch):Void
	{
		var isPrimaryTouchPoint = __primaryTouch == touch;
		if (isPrimaryTouchPoint)
		{
			__primaryTouch = null;
		}

		__onTouchInput(TouchEvent.TOUCH_END, touch, isPrimaryTouchPoint, false, #if (lime >= "8.4.0") Touch.onEnd.timestamp #else Lib.getTimer() #end);
	}

	@:noCompletion private function __onLimeTouchStart(touch:Touch):Void
	{
		if (__primaryTouch == null)
		{
			__primaryTouch = touch;
		}

		__onTouchInput(TouchEvent.TOUCH_BEGIN, touch, __primaryTouch == touch, false, #if (lime >= "8.4.0") Touch.onStart.timestamp #else Lib.getTimer() #end);
	}

	@:noCompletion private function __onLimeUpdate(deltaTime:Int):Void
	{
		__deltaTime = deltaTime;

		#if (js && html5)
		__skipMouseEvent = false;
		#end

		__dispatchPendingMouseEvent();

		if (__gestures != null)
		{
			if (Multitouch.inputMode == MultitouchInputMode.GESTURE)
			{
				__gestures.update(Lib.getTimer());
			}
			else
			{
				__gestures.clear();
			}
		}
	}

	@:noCompletion private function __onLimeWindowActivate(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		// __broadcastEvent (new Event (Event.ACTIVATE));
	}

	@:noCompletion private function __onLimeWindowClose(window:Window):Void
	{
		if (this.window == window)
		{
			this.window = null;
		}

		if (IME.__stage == this) IME.__endComposition("", false);

		if (__contextStage == this)
		{
			__contextStage = null;
		}

		__primaryTouch = null;
		if (__gestures != null) __gestures.clear();

		var event:Event = null;

		#if openfl_pool_events
		event = Event.__pool.get();
		event.type = Event.DEACTIVATE;
		#else
		event = new Event(Event.DEACTIVATE);
		#end

		__broadcastEvent(event);

		#if openfl_pool_events
		Event.__pool.release(event);
		#end
	}

	@:noCompletion private function __onLimeWindowCreate(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		if (window.context != null)
		{
			__createRenderer();
		}

		#if (lime >= "8.3.0")
		if (window.display != null)
		{
			// StageOrientationEvent references both the old and new
			// orientations, so save the initial orientation for the first time
			// that the event is dispatched
			switch (window.display.orientation)
			{
				case PORTRAIT:
					__oldStageOrientation = DEFAULT;
				case PORTRAIT_FLIPPED:
					__oldStageOrientation = UPSIDE_DOWN;
				case LANDSCAPE:
					__oldStageOrientation = ROTATED_LEFT;
				case LANDSCAPE_FLIPPED:
					__oldStageOrientation = ROTATED_RIGHT;
				default:
					__oldStageOrientation = UNKNOWN;
			}
		}
		#end
	}

	@:noCompletion private function __onLimeWindowDeactivate(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		// __primaryTouch = null;
		// __broadcastEvent (new Event (Event.DEACTIVATE));
	}

	@:noCompletion private function __onLimeWindowDropFile(window:Window, file:String):Void {}

	@:noCompletion private function __onLimeWindowEnter(window:Window):Void
	{
		// if (this.window == null || this.window != window) return;
	}

	@:noCompletion private function __onLimeWindowExpose(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		__renderDirty = true;
	}

	@:noCompletion private function __onLimeWindowFocusIn(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		#if !desktop
		// TODO: Is this needed?
		__renderDirty = true;
		#end

		var event:Event = null;

		#if openfl_pool_events
		event = Event.__pool.get();
		event.type = Event.ACTIVATE;
		#else
		event = new Event(Event.ACTIVATE);
		#end

		__broadcastEvent(event);

		#if openfl_pool_events
		Event.__pool.release(event);
		#end

		#if !desktop
		focus = __cacheFocus;
		#end
	}

	@:noCompletion private function __onLimeWindowFocusOut(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		__primaryTouch = null;
		if (__gestures != null) __gestures.clear();

		var event:Event = null;

		#if openfl_pool_events
		event = Event.__pool.get();
		event.type = Event.DEACTIVATE;
		#else
		event = new Event(Event.DEACTIVATE);
		#end

		__broadcastEvent(event);

		#if openfl_pool_events
		Event.__pool.release(event);
		#end

		var currentFocus = focus;
		focus = null;
		__cacheFocus = currentFocus;

		MouseEvent.__altKey = false;
		MouseEvent.__commandKey = false;
		MouseEvent.__ctrlKey = false;
		MouseEvent.__shiftKey = false;
	}

	@:noCompletion private function __onLimeWindowFullscreen(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		__resize();

		if (!__wasFullscreen)
		{
			__wasFullscreen = true;
			if (__displayState == NORMAL) __displayState = FULL_SCREEN_INTERACTIVE;
			__dispatchEvent(new FullScreenEvent(FullScreenEvent.FULL_SCREEN, false, false, true, true));
		}
	}

	@:noCompletion private function __onLimeWindowLeave(window:Window):Void
	{
		if (this.window == null || this.window != window || MouseEvent.__buttonDown) return;

		__dispatchPendingMouseEvent();

		// Nothing is under the mouse now, and Flash has it at -1, -1 for these events
		var stagePoint = Point.__pool.get();
		stagePoint.setTo(-1, -1);
		__setMouseOver(null, [], stagePoint, 0);
		Point.__pool.release(stagePoint);

		var event:Event = null;

		#if openfl_pool_events
		event = Event.__pool.get();
		event.type = Event.MOUSE_LEAVE;
		#else
		event = new Event(Event.MOUSE_LEAVE);
		#end

		__dispatchEvent(event);

		#if openfl_pool_events
		Event.__pool.release(event);
		#end
	}

	@:noCompletion private function __onLimeWindowMinimize(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		// __primaryTouch = null;
		// __broadcastEvent (new Event (Event.DEACTIVATE));
	}

	@:noCompletion private function __onLimeWindowMove(window:Window, x:Float, y:Float):Void
	{
		// if (this.window == null || this.window != window) return;
	}

	@:noCompletion private function __onLimeWindowResize(window:Window, width:Int, height:Int):Void
	{
		if (this.window == null || this.window != window) return;

		__resize();

		#if android
		// workaround for newer behavior
		__forceRender = true;
		Lib.setTimeout(function()
		{
			__forceRender = false;
		}, 500);
		#end

		if (__wasFullscreen && !window.fullscreen)
		{
			__wasFullscreen = false;
			__displayState = NORMAL;
			__dispatchEvent(new FullScreenEvent(FullScreenEvent.FULL_SCREEN, false, false, false, true));
		}
	}

	@:noCompletion private function __onLimeWindowRestore(window:Window):Void
	{
		if (this.window == null || this.window != window) return;

		if (__wasFullscreen && !window.fullscreen)
		{
			__wasFullscreen = false;
			__displayState = NORMAL;
			__dispatchEvent(new FullScreenEvent(FullScreenEvent.FULL_SCREEN, false, false, false, true));
		}
	}
	#else // lime
	@:noCompletion private function __renderAfterEvent():Void {}
	#end

	// What a pointer at x and y is over, the stage first, as a mouse event would find it. point receives the position on
	// the stage
	@:noCompletion private function __getStackUnderPoint(x:Float, y:Float, point:Point):Array<DisplayObject>
	{
		point.setTo(x, y);
		__displayMatrix.__transformInversePoint(point);

		__mouseX = point.x;
		__mouseY = point.y;

		var stack:Array<DisplayObject> = [];
		return __hitTest(point.x, point.y, true, stack, true, this) && stack.length > 0 ? stack : [this];
	}

	@:noCompletion private function __isDoubleClick(target:InteractiveObject, x:Float, y:Float):Bool
	{
		if (!target.doubleClickEnabled)
		{
			// if the current target can't be double-clicked, clear the
			// old value so that it doesn't become a memory leak
			__lastClickTarget = null;
			__lastClickTime = 0;
			return false;
		}

		var currentTime = Lib.getTimer();
		// A finger never comes down on the same pixel again, but a mouse that rests does
		var byTouch = __mouseDownByTouch #if lime || __primaryTouch != null #end;
		var distance = window != null ? Math.max(window.scale, 1) : 1;
		var isNear = byTouch || (Math.abs(x - __lastClickX) <= distance && Math.abs(y - __lastClickY) <= distance);

		if (target == __lastClickTarget && isNear && currentTime - __lastClickTime < 500)
		{
			__lastClickCount++;
		}
		else
		{
			__lastClickCount = 1;
		}

		__lastClickTarget = target;
		__lastClickTime = currentTime;
		__lastClickX = x;
		__lastClickY = y;

		// Those that follow the second one as fast are clicks again
		return __lastClickCount == 2;
	}

	@:noCompletion private function __onMouse(type:String, x:Float, y:Float, button:Int):Void
	{
		if (button > 2) return;

		__untransformedMouseX = x;
		__untransformedMouseY = y;

		var targetPoint = Point.__pool.get();
		targetPoint.setTo(x, y);
		__displayMatrix.__transformInversePoint(targetPoint);

		__mouseX = targetPoint.x;
		__mouseY = targetPoint.y;

		var stack:Array<DisplayObject> = [];
		var target:InteractiveObject = null;

		if (__hitTest(__mouseX, __mouseY, true, stack, true, this) && stack.length > 0)
		{
			target = cast stack[stack.length - 1];
		}
		else
		{
			target = this;
			stack = [this];
		}

		if (target == null) target = this;

		var eventTarget = target;
		var eventStack = stack;
		var clickType:String = null;
		var releasedOutside:InteractiveObject = null;
		var supportsClickCount = false;

		if (type != null)
		{
			switch (type)
			{
				case MouseEvent.MOUSE_DOWN:
					if (focus != null)
					{
						if (focus != target)
						{
							var focusEvent = new FocusEvent(FocusEvent.MOUSE_FOCUS_CHANGE, true, true, target, false, 0);
							focus.dispatchEvent(focusEvent);

							if (!focusEvent.isDefaultPrevented())
							{
								__setFocus(target.__allowMouseFocus() ? target : null, NONE, USER_TRIGGERED);
							}
						}
						else
						{
							// The keyboard comes back when the user closed it and touches the object again
							__requestSoftKeyboard(target, USER_TRIGGERED);
						}
					}
					else
					{
						__setFocus(target.__allowMouseFocus() ? target : null, NONE, USER_TRIGGERED);
					}

					__mouseDownLeft = target;
					__updateButton(target, target);
					#if lime
					__mouseDownByTouch = __primaryTouch != null;
					#end
					if (__lastClickTarget != target)
					{
						// the target has changed since the previous click
						// so we can't double-click the old target anymore
						__lastClickTarget = null;
						__lastClickTime = 0;
					}
					MouseEvent.__buttonDown = true;
					supportsClickCount = true;

				case MouseEvent.MIDDLE_MOUSE_DOWN:
					__mouseDownMiddle = target;
					supportsClickCount = true;

				case MouseEvent.RIGHT_MOUSE_DOWN:
					__mouseDownRight = target;
					supportsClickCount = true;

				case MouseEvent.MOUSE_UP:
					if (__mouseDownLeft != null)
					{
						MouseEvent.__buttonDown = false;

						var pressed = __mouseDownLeft;
						__mouseDownLeft = null;

						__updateButton(pressed, target);
						__updateButton(target, target);

						if (pressed != target) releasedOutside = pressed;

						// Only what tracks the mouse as a menu does is clicked by a press that began elsewhere
						if (pressed == target || __tracksAsMenu(target))
						{
							clickType = __isDoubleClick(target, x, y) ? MouseEvent.DOUBLE_CLICK : MouseEvent.CLICK;
						}
					}
					supportsClickCount = true;

				case MouseEvent.MIDDLE_MOUSE_UP:
					if (__mouseDownMiddle == target)
					{
						clickType = MouseEvent.MIDDLE_CLICK;
					}

					__mouseDownMiddle = null;
					supportsClickCount = true;

				case MouseEvent.RIGHT_MOUSE_UP:
					var mouseDownTarget = __mouseDownRight;
					__mouseDownRight = null;

					if (mouseDownTarget != null && __dispatchContextMenu(target, stack, targetPoint))
					{
						// As in AIR, the menu takes the click, and only the stage hears of the release
						eventTarget = this;
						eventStack = [this];
					}
					else if (mouseDownTarget == target)
					{
						clickType = MouseEvent.RIGHT_CLICK;
					}

					supportsClickCount = true;

				default:
			}
		}

		var localPoint = Point.__pool.get();
		// we're allowing type to be null, so we might not dispatch an event
		// in this section.
		// there are times that we want to see if the mouse over target has
		// changed, to dispatch over/out events, even if the mouse hasn't moved.
		// instead, it's possible for the state of the old mouse over target to
		// change, such as being removed from the stage, being set invisible, or
		// transformed so that it no longer appears under the mouse.
		if (type != null)
		{
			var event:MouseEvent = null;

			var clickCount = #if (lime >= "8.1.0") supportsClickCount && window != null ? window.clickCount : 0 #else 0 #end;
			#if openfl_pool_events
			event = MouseEvent.__pool.get();
			event.type = type;
			event.stageX = __mouseX;
			event.stageY = __mouseY;
			var local = eventTarget.__globalToLocal(targetPoint, localPoint);
			event.localX = local.x;
			event.localY = local.y;
			event.target = eventTarget;
			event.clickCount = clickCount;
			#else
			event = MouseEvent.__create(type, button, clickCount, __mouseX, __mouseY, eventTarget.__globalToLocal(targetPoint, localPoint), eventTarget);
			#end

			if (type == MouseEvent.MOUSE_MOVE)
			{
				event.movementX = __mouseMovementX;
				event.movementY = __mouseMovementY;
				__mouseMovementX = 0;
				__mouseMovementY = 0;
			}

			__dispatchStack(event, eventStack);

			if (event.__updateAfterEventFlag)
			{
				__renderAfterEvent();
			}

			#if openfl_pool_events
			MouseEvent.__pool.release(event);
			#end
		}

		if (releasedOutside != null)
		{
			var releasedStack:Array<DisplayObject> = [];
			releasedOutside.__getInteractive(releasedStack);
			releasedStack.reverse();
			__sendMouseEvent(MouseEvent.RELEASE_OUTSIDE, releasedOutside, releasedStack, null, targetPoint, button);
		}

		if (clickType != null)
		{
			var event:MouseEvent = null;

			#if openfl_pool_events
			event = MouseEvent.__pool.get();
			event.type = clickType;
			event.stageX = __mouseX;
			event.stageY = __mouseY;
			var local = target.__globalToLocal(targetPoint, localPoint);
			event.localX = local.x;
			event.localY = local.y;
			event.target = target;
			event.clickCount = 0;
			#else
			event = MouseEvent.__create(clickType, button, 0, __mouseX, __mouseY, target.__globalToLocal(targetPoint, localPoint), target);
			#end

			__dispatchStack(event, stack);

			if (event.__updateAfterEventFlag)
			{
				__renderAfterEvent();
			}

			#if openfl_pool_events
			MouseEvent.__pool.release(event);
			#end

			if (type == MouseEvent.MOUSE_UP)
			{
				// The time that the listeners took doesn't count
				__lastClickTime = Lib.getTimer();
			}
		}

		if (Mouse.__cursor == MouseCursor.AUTO && !Mouse.__hidden)
		{
			var cursor:MouseCursor = null;

			if (__mouseDownLeft != null)
			{
				cursor = __mouseDownLeft.__getCursor();
			}
			else
			{
				for (target in stack)
				{
					cursor = target.__getCursor();

					if (cursor != null && window != null)
					{
						window.cursor = cursor;
						break;
					}
				}
			}

			if (cursor == null && window != null)
			{
				window.cursor = ARROW;
			}
		}

		__setMouseOver(target, stack, targetPoint, button);

		if (__dragObject != null)
		{
			__drag(targetPoint);
			__dragObject.dropTarget = __getDropTarget(__dragObject, __mouseX, __mouseY, __mouseOverTarget);
		}

		Point.__pool.release(targetPoint);
		Point.__pool.release(localPoint);

		#if ((lime >= "8.4.0") && (!flash_doc_gen || air_doc_gen))
		// A drag that a listener of the event asked for lasts until the button is released, on Windows even within this call
		NativeDragManager.__begin();
		#end
	}

	#if lime
	// Sends the events that follow from `target` being what the mouse is over now. It is null once the mouse has left the
	// window. `stack` holds the target and all that it is in.
	@:noCompletion private function __setMouseOver(target:InteractiveObject, stack:Array<DisplayObject>, stagePoint:Point, button:Int):Void
	{
		var lastTarget = __mouseOverTarget;
		// Flash says nothing either if the same object is in something else now
		if (target == lastTarget) return;

		var rolledOut:Array<DisplayObject> = [for (item in __rollOutStack) if (stack.indexOf(item) == -1) item];
		var rolledOver:Array<DisplayObject> = [for (item in stack) if (item != this && __rollOutStack.indexOf(item) == -1) item];

		__mouseOverTarget = target;
		__rollOutStack = [for (item in stack) if (item != this) item];

		__updateButton(lastTarget, target);
		__updateButton(target, target);

		// The Stage itself gets none of these events, and is related to nothing
		var newObject = target != this ? target : null;
		var lastObject = lastTarget != this ? lastTarget : null;

		if (lastObject != null)
		{
			// One that has been removed is in nothing any more
			var lastStack:Array<DisplayObject> = [];
			lastTarget.__getInteractive(lastStack);
			lastStack.reverse();
			__sendMouseEvent(MouseEvent.MOUSE_OUT, lastTarget, lastStack, newObject, stagePoint, button);
		}

		// These don't bubble. Flash tells the innermost object first
		rolledOut.reverse();
		for (item in rolledOut)
		{
			__sendMouseEvent(MouseEvent.ROLL_OUT, cast item, null, newObject, stagePoint, button);
		}

		rolledOver.reverse();
		for (item in rolledOver)
		{
			__sendMouseEvent(MouseEvent.ROLL_OVER, cast item, null, lastObject, stagePoint, button);
		}

		if (newObject != null)
		{
			__sendMouseEvent(MouseEvent.MOUSE_OVER, target, stack, lastObject, stagePoint, button);
		}
	}

	@:noCompletion private function __sendMouseEvent(type:String, target:InteractiveObject, stack:Array<DisplayObject>, relatedObject:InteractiveObject,
			stagePoint:Point, button:Int):Void
	{
		// Without a stack, only the listeners of the target hear of it
		if (stack == null && !target.hasEventListener(type)) return;

		var localPoint = Point.__pool.get();
		target.__globalToLocal(stagePoint, localPoint);

		#if openfl_pool_events
		var event = MouseEvent.__pool.get();
		event.type = type;
		event.stageX = stagePoint.x;
		event.stageY = stagePoint.y;
		event.localX = localPoint.x;
		event.localY = localPoint.y;
		event.target = target;
		event.clickCount = 0;
		#else
		var event = MouseEvent.__create(type, button, 0, stagePoint.x, stagePoint.y, localPoint, target);
		#end
		event.relatedObject = relatedObject;

		if (stack == null)
		{
			event.bubbles = false;
			__dispatchTarget(target, event);
		}
		else
		{
			__dispatchStack(event, stack);
		}

		if (event.__updateAfterEventFlag)
		{
			__renderAfterEvent();
		}

		#if openfl_pool_events
		MouseEvent.__pool.release(event);
		#end
		Point.__pool.release(localPoint);
	}

	@:noCompletion private function __tracksAsMenu(object:InteractiveObject):Bool
	{
		return ((object is SimpleButton) && cast(object, SimpleButton).trackAsMenu)
			|| ((object is MovieClip) && cast(object, MovieClip).trackAsMenu);
	}

	// Flash changes what a button shows before anybody hears of what the mouse did
	@:noCompletion private function __updateButton(object:InteractiveObject, mouseOverTarget:InteractiveObject):Void
	{
		// One that has been taken off the stage goes on showing the same
		if ((object is SimpleButton) && object.stage != null)
		{
			cast(object, SimpleButton).__updateState(object == mouseOverTarget, __mouseDownLeft);
		}
	}

	// Flash looks after each frame at what is under the mouse, as it may be something else without the mouse having moved
	@:noCompletion private function __updateMouseOver():Void
	{
		if (__mouseOverTarget == null) return;

		var stagePoint = Point.__pool.get();
		stagePoint.setTo(__untransformedMouseX, __untransformedMouseY);
		__displayMatrix.__transformInversePoint(stagePoint);

		var stack:Array<DisplayObject> = [];
		var target:DisplayObject = this;
		if (__hitTest(stagePoint.x, stagePoint.y, true, stack, true, this) && stack.length > 0) target = stack[stack.length - 1];
		Point.__pool.release(stagePoint);

		if (target != __mouseOverTarget) __onMouse(null, __untransformedMouseX, __untransformedMouseY, 0);
	}

	@:noCompletion private function __onMouseWheel(deltaX:Float, deltaY:Float, deltaMode:MouseWheelMode):Void
	{
		var stack:Array<DisplayObject> = [];
		var target:InteractiveObject = null;

		if (__hitTest(__mouseX, __mouseY, true, stack, true, this) && stack.length > 0)
		{
			target = cast stack[stack.length - 1];
		}
		else
		{
			target = this;
			stack = [this];
		}

		if (target == null) target = this;
		var targetPoint = Point.__pool.get();
		// These are on the stage already, whatever its scale
		targetPoint.setTo(__mouseX, __mouseY);
		var delta = Std.int(deltaY);

		var event = MouseEvent.__create(MouseEvent.MOUSE_WHEEL, 0, 0, __mouseX, __mouseY, target.__globalToLocal(targetPoint, targetPoint), target, delta);
		event.cancelable = true;
		// The delta of the event has the unit of the browser, and no fractions. Text scrolls by lines in each case
		event.__wheelDelta = delta;
		switch (deltaMode)
		{
			case PIXELS:
				// A step of the wheel is 100 pixels, or 3 lines
				event.__wheelLines = deltaY * 3 / 100;
			case PAGES:
				event.__wheelPages = deltaY;
			default:
				event.__wheelLines = deltaY;
		}
		__dispatchStack(event, stack);
		if (event.isDefaultPrevented()) window.onMouseWheel.cancel();

		if (event.__updateAfterEventFlag)
		{
			__renderAfterEvent();
		}

		Point.__pool.release(targetPoint);
	}
	#end

	#if lime
	@:noCompletion private function __getStageVideoLayer():StageVideoLayer
	{
		if (__stageVideoLayer == null) __stageVideoLayer = new StageVideoLayer(this);
		return __stageVideoLayer;
	}

	@:noCompletion private function __getTouchStagePoint(touch:Touch, point:Point):Void
	{
		point.setTo(Math.round(touch.x * window.width * window.scale), Math.round(touch.y * window.height * window.scale));
		__displayMatrix.__transformInversePoint(point);
	}

	// What a touch is depends on the input mode: an event, a part of a gesture, or nothing but the mouse Lime makes of it
	@:noCompletion private function __onTouchInput(type:String, touch:Touch, isPrimaryTouchPoint:Bool, isTouchPointCanceled:Bool, timestamp:Float):Void
	{
		if (timestamp < 0) timestamp = Lib.getTimer();

		if (Multitouch.inputMode == MultitouchInputMode.TOUCH_POINT)
		{
			__onTouch(type, touch, isPrimaryTouchPoint, isTouchPointCanceled, timestamp);
		}
		else
		{
			if (type == TouchEvent.TOUCH_END) __releaseTouchData(touch.id);
			if (Multitouch.inputMode == MultitouchInputMode.GESTURE) __onGestureTouch(type, touch, isTouchPointCanceled, timestamp);
		}

		#if (js && html5)
		// Lime dispatches the mouse event of the first touch next. A canceled touch has none.
		if (isPrimaryTouchPoint && !isTouchPointCanceled && !Multitouch.mapTouchToMouse && window != null && touch.device == window.id)
		{
			__skipMouseEvent = true;
		}
		#end
	}

	@:noCompletion private function __onGestureTouch(type:String, touch:Touch, isTouchPointCanceled:Bool, timestamp:Float):Void
	{
		if (__gestures == null) __gestures = new GestureRecognizer(__onGesture);

		var point = Point.__pool.get();
		__getTouchStagePoint(touch, point);

		switch (type)
		{
			case TouchEvent.TOUCH_BEGIN:
				__gestures.pointScale = __getPointScale();
				__gestures.begin(touch.id, point.x, point.y, timestamp);

			case TouchEvent.TOUCH_END:
				__gestures.end(touch.id, point.x, point.y, timestamp, isTouchPointCanceled);

			default:
				__gestures.move(touch.id, point.x, point.y);
		}

		Point.__pool.release(point);
	}

	// How many units of the stage make a point: about 1/160 of an inch on a phone or tablet, and what the system or the
	// browser takes for a pixel elsewhere
	@:noCompletion private function __getPointScale():Float
	{
		var pixels = #if mobile Capabilities.screenDPI / 160 #else window.scale #end;
		return pixels / Math.sqrt(__displayMatrix.a * __displayMatrix.d);
	}

	@:noCompletion private function __onGesture(gesture:Gesture):Void
	{
		var target = __gestureTarget;

		// A gesture stays with the object it began on, whether the fingers or the object move on, and a pan, zoom and
		// rotation of the same fingers have one target
		if (gesture.phase == GesturePhase.ALL || (gesture.phase == GesturePhase.BEGIN && !__gestures.active))
		{
			var hits:Array<DisplayObject> = [];
			target = __hitTest(gesture.x, gesture.y, true, hits, true, this) && hits.length > 0 ? cast hits[hits.length - 1] : this;
			__gestureTarget = target;
		}

		var local = Point.__pool.get();
		local.setTo(gesture.x, gesture.y);
		target.__globalToLocal(local, local);

		var event:GestureEvent;

		if (gesture.type == GestureEvent.GESTURE_TWO_FINGER_TAP)
		{
			event = new GestureEvent(gesture.type, true, false, gesture.phase, local.x, local.y, MouseEvent.__ctrlKey, MouseEvent.__altKey,
				MouseEvent.__shiftKey, MouseEvent.__commandKey, MouseEvent.__controlKey);
		}
		else
		{
			event = new TransformGestureEvent(gesture.type, true, false, gesture.phase, local.x, local.y, gesture.scale, gesture.scale, gesture.rotation,
				gesture.offsetX, gesture.offsetY, MouseEvent.__ctrlKey, MouseEvent.__altKey, MouseEvent.__shiftKey, MouseEvent.__commandKey,
				MouseEvent.__controlKey, gesture.velocity);
		}

		Point.__pool.release(local);

		var stack:Array<DisplayObject> = [];
		target.__getInteractive(stack);
		stack.reverse();
		__dispatchStack(event, stack);

		if (event.__updateAfterEventFlag)
		{
			__renderAfterEvent();
		}

		if (!__gestures.active && gesture.phase != GesturePhase.BEGIN) __gestureTarget = null;
	}

	@:noCompletion private function __releaseTouchData(touchId:Int):Void
	{
		var touchData = __touchData.get(touchId);

		if (touchData != null)
		{
			__touchData.remove(touchId);
			TouchData.__pool.release(touchData);
		}
	}

	// With Lime 8.4 or later, timestamp is when the platform took the input, on the clock of Lib.getTimer()
	@:noCompletion private function __onTouch(type:String, touch:Touch, isPrimaryTouchPoint:Bool, isTouchPointCanceled:Bool, timestamp:Float):Void
	{
		var targetPoint = Point.__pool.get();
		__getTouchStagePoint(touch, targetPoint);

		var touchX = targetPoint.x;
		var touchY = targetPoint.y;

		var stack:Array<DisplayObject> = [];
		var target:InteractiveObject = null;

		if (__hitTest(touchX, touchY, true, stack, true, this) && stack.length > 0)
		{
			target = cast stack[stack.length - 1];
		}
		else
		{
			target = this;
			stack = [this];
		}

		if (target == null) target = this;

		var touchId:Int = touch.id;
		var touchData:TouchData = null;

		if (__touchData.exists(touchId))
		{
			touchData = __touchData.get(touchId);
		}
		else
		{
			touchData = TouchData.__pool.get();
			touchData.reset();
			touchData.touch = touch;
			__touchData.set(touchId, touchData);
		}

		var touchType:String = null;
		var releaseTouchData:Bool = false;

		switch (type)
		{
			case TouchEvent.TOUCH_BEGIN:
				touchData.touchDownTarget = target;

			case TouchEvent.TOUCH_END:
				if (touchData.touchDownTarget == target && !isTouchPointCanceled)
				{
					touchType = TouchEvent.TOUCH_TAP;
				}

				touchData.touchDownTarget = null;
				releaseTouchData = true;

			default:
		}

		var localPoint = Point.__pool.get();
		var touchEvent = TouchEvent.__create(type, null, touchX, touchY, target.__globalToLocal(targetPoint, localPoint), cast target);
		touchEvent.touchPointID = touchId;
		touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
		touchEvent.pressure = touch.pressure;
		touchEvent.isTouchPointCanceled = isTouchPointCanceled;
		touchEvent.timestamp = timestamp;

		__dispatchStack(touchEvent, stack);

		if (touchEvent.__updateAfterEventFlag)
		{
			__renderAfterEvent();
		}

		if (touchType != null)
		{
			touchEvent = TouchEvent.__create(touchType, null, touchX, touchY, target.__globalToLocal(targetPoint, localPoint), cast target);
			touchEvent.touchPointID = touchId;
			touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
			touchEvent.pressure = touch.pressure;
			touchEvent.isTouchPointCanceled = isTouchPointCanceled;
			touchEvent.timestamp = timestamp;

			__dispatchStack(touchEvent, stack);

			if (touchEvent.__updateAfterEventFlag)
			{
				__renderAfterEvent();
			}
		}

		var touchOverTarget = touchData.touchOverTarget;

		if (target != touchOverTarget && touchOverTarget != null)
		{
			touchEvent = TouchEvent.__create(TouchEvent.TOUCH_OUT, null, touchX, touchY, touchOverTarget.__globalToLocal(targetPoint, localPoint),
				cast touchOverTarget);
			touchEvent.touchPointID = touchId;
			touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
			touchEvent.pressure = touch.pressure;
			touchEvent.isTouchPointCanceled = isTouchPointCanceled;
			touchEvent.timestamp = timestamp;

			__dispatchTarget(touchOverTarget, touchEvent);

			if (touchEvent.__updateAfterEventFlag)
			{
				__renderAfterEvent();
			}
		}

		var touchOutStack = touchData.rollOutStack;
		var item:DisplayObject;
		var i = 0;
		while (i < touchOutStack.length)
		{
			item = touchOutStack[i];
			if (stack.indexOf(item) == -1)
			{
				touchOutStack.remove(item);

				touchEvent = TouchEvent.__create(TouchEvent.TOUCH_ROLL_OUT, null, touchX, touchY, touchOverTarget.__globalToLocal(targetPoint, localPoint),
					cast touchOverTarget);
				touchEvent.touchPointID = touchId;
				touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
				touchEvent.bubbles = false;
				touchEvent.pressure = touch.pressure;
				touchEvent.isTouchPointCanceled = isTouchPointCanceled;
				touchEvent.timestamp = timestamp;

				__dispatchTarget(item, touchEvent);

				if (touchEvent.__updateAfterEventFlag)
				{
					__renderAfterEvent();
				}
			}
			else
			{
				i++;
			}
		}

		for (item in stack)
		{
			if (touchOutStack.indexOf(item) == -1)
			{
				if (item.hasEventListener(TouchEvent.TOUCH_ROLL_OVER))
				{
					touchEvent = TouchEvent.__create(TouchEvent.TOUCH_ROLL_OVER, null, touchX, touchY,
						target.__globalToLocal(targetPoint, localPoint), cast item);
					touchEvent.touchPointID = touchId;
					touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
					touchEvent.bubbles = false;
					touchEvent.pressure = touch.pressure;
					touchEvent.isTouchPointCanceled = isTouchPointCanceled;
					touchEvent.timestamp = timestamp;

					__dispatchTarget(item, touchEvent);

					if (touchEvent.__updateAfterEventFlag)
					{
						__renderAfterEvent();
					}
				}

				if (item.hasEventListener(TouchEvent.TOUCH_ROLL_OUT))
				{
					touchOutStack.push(item);
				}
			}
		}

		if (target != touchOverTarget)
		{
			if (target != null)
			{
				touchEvent = TouchEvent.__create(TouchEvent.TOUCH_OVER, null, touchX, touchY, target.__globalToLocal(targetPoint, localPoint), cast target);
				touchEvent.touchPointID = touchId;
				touchEvent.isPrimaryTouchPoint = isPrimaryTouchPoint;
				touchEvent.bubbles = true;
				touchEvent.pressure = touch.pressure;
				touchEvent.isTouchPointCanceled = isTouchPointCanceled;
				touchEvent.timestamp = timestamp;

				__dispatchTarget(target, touchEvent);

				if (touchEvent.__updateAfterEventFlag)
				{
					__renderAfterEvent();
				}
			}

			touchData.touchOverTarget = target;
		}

		if (touchData.dragObject != null)
		{
			var dragObject = touchData.dragObject;
			localPoint.setTo(touchX, touchY);
			__dragTo(dragObject, localPoint, touchData.dragOffsetX, touchData.dragOffsetY, touchData.dragBounds);
			dragObject.dropTarget = __getDropTarget(dragObject, touchX, touchY, target);
		}

		Point.__pool.release(targetPoint);
		Point.__pool.release(localPoint);

		if (releaseTouchData)
		{
			__releaseTouchData(touchId);
		}
	}
	#end

	#if lime
	@:noCompletion private function __registerLimeModule(application:Application):Void
	{
		application.onCreateWindow.add(__onLimeCreateWindow);
		application.onUpdate.add(__onLimeUpdate);
		application.onExit.add(__onLimeModuleExit, false, 0);
		#if (lime >= "8.3.0")
		application.onDisplayOrientationChange.add(__onLimeDisplayOrientationChange);
		#end

		for (gamepad in Gamepad.devices)
		{
			__onLimeGamepadConnect(gamepad);
		}

		Gamepad.onConnect.add(__onLimeGamepadConnect);
		Touch.onStart.add(__onLimeTouchStart);
		Touch.onMove.add(__onLimeTouchMove);
		Touch.onEnd.add(__onLimeTouchEnd);
		Touch.onCancel.add(__onLimeTouchCancel);
	}
	#end

	@:noCompletion private function __applyScaleAndAlign(windowWidth:Float, windowHeight:Float, scaleX:Float, scaleY:Float):Void
	{
		var scaledWidth = __logicalWidth * scaleX;
		var scaledHeight = __logicalHeight * scaleY;

		var visibleWidth = __logicalWidth - Math.round((scaledWidth - windowWidth) / scaleX);
		var visibleHeight = __logicalHeight - Math.round((scaledHeight - windowHeight) / scaleY);
		var visibleX = 0.0;
		var visibleY = 0.0;
		switch (align)
		{
			#if openfljs
			case null, "":
			#else
			case null:
			#end
				// it is undocumented, but it is possible to align the stage in
				// Flash to the center both horizontally and vertically by
				// setting stage.align to an invalid value, such as an empty
				// string ("")
				visibleX = Math.round((__logicalWidth - visibleWidth) / 2);
				visibleY = Math.round((__logicalHeight - visibleHeight) / 2);
			case BOTTOM_RIGHT:
				visibleX = Math.round(__logicalWidth - visibleWidth);
				visibleY = Math.round(__logicalHeight - visibleHeight);
			case BOTTOM:
				visibleX = Math.round((__logicalWidth - visibleWidth) / 2);
				visibleY = Math.round(__logicalHeight - visibleHeight);
			case BOTTOM_LEFT:
				visibleY = Math.round(__logicalHeight - visibleHeight);
			case RIGHT:
				visibleX = Math.round(__logicalWidth - visibleWidth);
				visibleY = Math.round((__logicalHeight - visibleHeight) / 2);
			case LEFT:
				visibleY = Math.round((__logicalHeight - visibleHeight) / 2);
			case TOP_RIGHT:
				visibleX = Math.round(__logicalWidth - visibleWidth);
			case TOP:
				visibleX = Math.round((__logicalWidth - visibleWidth) / 2);
			default: // TOP_LEFT
		}

		__displayMatrix.translate(-visibleX, -visibleY);
		__displayMatrix.scale(scaleX, scaleY);

		__displayRect.setTo(visibleX, visibleY, visibleWidth, visibleHeight);
	}

	@:noCompletion private function __resize():Void
	{
		var cacheWidth = stageWidth;
		var cacheHeight = stageHeight;

		var windowWidth = Std.int(window.width * window.scale);
		var windowHeight = Std.int(window.height * window.scale);

		__contentsScaleFactor = window.scale;

		__displayMatrix.identity();

		// Assuming `fullScreenSourceRect` ignores `stageScaleMode`

		if (fullScreenSourceRect != null && window.fullscreen)
		{
			// Should stageWidth / stageHeight be changed?

			stageWidth = Std.int(fullScreenSourceRect.width);
			stageHeight = Std.int(fullScreenSourceRect.height);

			var displayScaleX = windowWidth / stageWidth;
			var displayScaleY = windowHeight / stageHeight;

			__displayMatrix.translate(-fullScreenSourceRect.x, -fullScreenSourceRect.y);
			__displayMatrix.scale(displayScaleX, displayScaleY);

			__displayRect.setTo(fullScreenSourceRect.left, fullScreenSourceRect.right, fullScreenSourceRect.top, fullScreenSourceRect.bottom);
		}
		else
		{
			if (__logicalWidth == 0 || __logicalHeight == 0 || scaleMode == NO_SCALE || windowWidth == 0 || windowHeight == 0)
			{
				#if openfl_dpi_aware
				stageWidth = windowWidth;
				stageHeight = windowHeight;
				#else
				stageWidth = Math.round(windowWidth / window.scale);
				stageHeight = Math.round(windowHeight / window.scale);

				__displayMatrix.scale(window.scale, window.scale);
				#end

				__displayRect.setTo(0, 0, stageWidth, stageHeight);
			}
			else
			{
				stageWidth = __logicalWidth;
				stageHeight = __logicalHeight;

				switch (scaleMode)
				{
					case EXACT_FIT:
						var displayScaleX = windowWidth / __logicalWidth;
						var displayScaleY = windowHeight / __logicalHeight;

						__displayMatrix.scale(displayScaleX, displayScaleY);
						__displayRect.setTo(0, 0, __logicalWidth, __logicalHeight);

					case NO_BORDER:
						var scaleX = windowWidth / __logicalWidth;
						var scaleY = windowHeight / __logicalHeight;

						var scale = Math.max(scaleX, scaleY);

						__applyScaleAndAlign(windowWidth, windowHeight, scale, scale);

					default: // SHOW_ALL

						var scaleX = windowWidth / __logicalWidth;
						var scaleY = windowHeight / __logicalHeight;
						var scale = Math.min(scaleX, scaleY);

						__applyScaleAndAlign(windowWidth, windowHeight, scale, scale);
				}
			}
		}

		if (context3D != null)
		{
			#if openfl_dpi_aware
			context3D.configureBackBuffer(windowWidth, windowHeight, 0, true, true, true);
			#else
			var unscaledWindowWidth = Std.int(window.width);
			var unscaledWindowHeight = Std.int(window.height);
			context3D.configureBackBuffer(unscaledWindowWidth, unscaledWindowHeight, 0, true, true, true);
			#end
		}

		for (stage3D in stage3Ds)
		{
			stage3D.__resize(windowWidth, windowHeight);
		}

		if (__renderer != null)
		{
			#if (js && html5 && dom && !openfl_disable_hdpi)
			__renderer.__pixelRatio = Browser.window.devicePixelRatio;
			#else
			__renderer.__pixelRatio = #if openfl_disable_hdpi 1 #else window.scale #end;
			#end
			__renderer.__resize(windowWidth, windowHeight);
		}

		__renderDirty = true;

		if (stageWidth != cacheWidth || stageHeight != cacheHeight)
		{
			__setTransformDirty();

			var event:Event = null;

			#if openfl_pool_events
			event = Event.__pool.get();
			event.type = Event.RESIZE;
			#else
			event = new Event(Event.RESIZE);
			#end

			__dispatchEvent(event);

			#if openfl_pool_events
			Event.__pool.release(event);
			#end
		}
	}

	@:noCompletion private function __setLogicalSize(width:Int, height:Int):Void
	{
		__logicalWidth = width;
		__logicalHeight = height;

		__resize();
	}

	@:noCompletion private function __startDrag(sprite:Sprite, lockCenter:Bool, bounds:Rectangle):Void
	{
		__dragBounds = __normalizeDragBounds(bounds);
		__dragObject = sprite;

		if (__dragObject != null)
		{
			if (lockCenter)
			{
				__dragOffsetX = 0;
				__dragOffsetY = 0;
			}
			else
			{
				var mouse = Point.__pool.get();
				mouse.setTo(mouseX, mouseY);
				var parent = __dragObject.parent;

				if (parent != null)
				{
					parent.__getWorldTransform().__transformInversePoint(mouse);
				}

				__dragOffsetX = __dragObject.x - mouse.x;
				__dragOffsetY = __dragObject.y - mouse.y;
				Point.__pool.release(mouse);
			}
		}
	}

	@:noCompletion private function __stopDrag(sprite:Sprite):Void
	{
		__dragBounds = null;
		__dragObject = null;
	}

	@:noCompletion private function __startTouchDrag(sprite:Sprite, touchPointID:Int, lockCenter:Bool, bounds:Rectangle):Void
	{
		#if lime
		var touchData = __touchData.get(touchPointID);
		if (touchData == null || touchData.touch == null) return;

		// A sprite follows one touch point at a time
		__stopAllTouchDrags(sprite);

		touchData.dragObject = sprite;
		touchData.dragBounds = __normalizeDragBounds(bounds);

		if (lockCenter)
		{
			touchData.dragOffsetX = 0;
			touchData.dragOffsetY = 0;
		}
		else
		{
			var point = Point.__pool.get();
			__getTouchStagePoint(touchData.touch, point);

			var parent = sprite.parent;
			if (parent != null)
			{
				parent.__getWorldTransform().__transformInversePoint(point);
			}

			touchData.dragOffsetX = sprite.x - point.x;
			touchData.dragOffsetY = sprite.y - point.y;
			Point.__pool.release(point);
		}
		#end
	}

	@:noCompletion private function __stopAllTouchDrags(sprite:Sprite):Void
	{
		for (touchData in __touchData)
		{
			if (touchData.dragObject == sprite)
			{
				__clearTouchDrag(touchData);
			}
		}
	}

	@:noCompletion private function __stopTouchDrag(sprite:Sprite, touchPointID:Int):Void
	{
		var touchData = __touchData.get(touchPointID);
		if (touchData != null && touchData.dragObject == sprite)
		{
			__clearTouchDrag(touchData);
		}
	}

	@:noCompletion private function __clearTouchDrag(touchData:TouchData):Void
	{
		touchData.dragObject = null;
		touchData.dragBounds = null;
		touchData.dragOffsetX = 0;
		touchData.dragOffsetY = 0;
	}

	@:noCompletion private function __unregisterLimeModule(application:Application):Void
	{
		#if lime
		application.onCreateWindow.remove(__onLimeCreateWindow);
		application.onUpdate.remove(__onLimeUpdate);
		application.onExit.remove(__onLimeModuleExit);
		#if (lime >= "8.3.0")
		application.onDisplayOrientationChange.remove(__onLimeDisplayOrientationChange);
		#end

		Gamepad.onConnect.remove(__onLimeGamepadConnect);
		Touch.onStart.remove(__onLimeTouchStart);
		Touch.onMove.remove(__onLimeTouchMove);
		Touch.onEnd.remove(__onLimeTouchEnd);
		Touch.onCancel.remove(__onLimeTouchCancel);
		#end
	}

	#if (openfl_enable_experimental_update_queue && !dom)
	@:noCompletion private function __updateQueue(transformOnly:Bool, updateChildren:Bool):Void
	{
		var updateFix:Array<DisplayObjectContainer> = [];
		var updateQueue = DisplayObject.updateQueue;
		while (updateQueue.length != 0)
		{
			var displayObject = updateQueue.shift();
			var parentDisplayObject = displayObject.parent;
			if (parentDisplayObject != null && parentDisplayObject.__updateRequired == true && parentDisplayObject != this)
			{
				parentDisplayObject.__update(transformOnly, false);
				parentDisplayObject.__updateRequired = false;
				updateFix.push(parentDisplayObject);
			}

			displayObject.__update(transformOnly, updateChildren);
			displayObject._updateQueueFlag = false;
		}

		for (i in 0...updateFix.length)
		{
			updateFix[i].__updateRequired = true;
		}
	}
	#else
	@:noCompletion private function __showsVideos():Bool
	{
		#if (js && html5)
		return __renderer != null;
		#elseif (lime >= "8.4.0")
		return __renderer != null && VideoSource.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private override function __update(transformOnly:Bool, updateChildren:Bool):Void
	{
		if (transformOnly)
		{
			if (__transformDirty)
			{
				super.__update(true, updateChildren);

				if (updateChildren)
				{
					__transformDirty = false;
					// __dirty = true;
				}
			}
		}
		else
		{
			if (__transformDirty || __renderDirty)
			{
				super.__update(false, updateChildren);

				if (updateChildren)
				{
					if (DisplayObject.__supportDOM)
					{
						__wasDirty = true;
					}

					// __dirty = false;
				}
			}
			/*
				#if dom
			**/
			else if (!__renderDirty && __wasDirty)
			{
				// If we were dirty last time, we need at least one more
				// update in order to clear "changed" properties

				super.__update(false, updateChildren);

				if (updateChildren)
				{
					__wasDirty = false;
				}
			}
			/*
				#end
			**/
		}
	}
	#end

	// Get & Set Methods
	@:noCompletion private override function set_accessibilityImplementation(value:AccessibilityImplementation):AccessibilityImplementation
	{
		throw new IllegalOperationError("Error #2071: The Stage class does not implement this property or method.", 2071);
	}

	@:noCompletion private override function set_accessibilityProperties(value:AccessibilityProperties):AccessibilityProperties
	{
		throw new IllegalOperationError("Error #2071: The Stage class does not implement this property or method.", 2071);
	}

	@:noCompletion private static function get_supportsOrientationChange():Bool
	{
		#if (lime >= "8.3.0")
		#if (ios || android)
		return true;
		#end
		#end
		return false;
	}

	@:noCompletion private function get_autoOrients():Bool
	{
		return false;
	}

	@:noCompletion private function set_autoOrients(value:Bool):Bool
	{
		return false;
	}

	@:noCompletion private function get_color():Null<Int>
	{
		return __color;
	}

	@:noCompletion private function set_color(value:Null<Int>):Null<Int>
	{
		if (value == null)
		{
			__transparent = true;
			value = 0x000000;
		}
		else
		{
			__transparent = false;
		}

		if (__color != value)
		{
			var r = (value & 0xFF0000) >>> 16;
			var g = (value & 0x00FF00) >>> 8;
			var b = (value & 0x0000FF);

			__colorSplit[0] = r / 0xFF;
			__colorSplit[1] = g / 0xFF;
			__colorSplit[2] = b / 0xFF;
			__colorString = "#" + StringTools.hex(value & 0xFFFFFF, 6);
			__renderDirty = true;
			__color = (0xFF << 24) | (value & 0xFFFFFF);
		}

		return value;
	}

	@:noCompletion private function get_colorCorrection():ColorCorrection
	{
		return __colorCorrection;
	}

	@:noCompletion private function set_colorCorrection(value:ColorCorrection):ColorCorrection
	{
		if (value == null) throw new TypeError("Error #2007: Parameter colorCorrection must be non-null.", 2007);
		if (value != DEFAULT && value != ON && value != OFF)
		{
			throw new ArgumentError("Error #2008: Parameter colorCorrection must be one of the accepted values.", 2008);
		}
		return __colorCorrection = value;
	}

	@:noCompletion private function get_colorCorrectionSupport():ColorCorrectionSupport
	{
		return UNSUPPORTED;
	}

	@:noCompletion private function get_displayContextInfo():String
	{
		return null;
	}

	@:noCompletion private function get_wmodeGPU():Bool
	{
		return false;
	}

	@:noCompletion private function get_browserZoomFactor():Float
	{
		return 1;
	}

	@:noCompletion private function get_contentsScaleFactor():Float
	{
		return __contentsScaleFactor;
	}

	@:noCompletion private function get_deviceOrientation():StageOrientation
	{
		#if (lime >= "8.3.0")
		switch (application.deviceOrientation)
		{
			case LANDSCAPE:
				return StageOrientation.ROTATED_LEFT;
			case LANDSCAPE_FLIPPED:
				return StageOrientation.ROTATED_RIGHT;
			case PORTRAIT:
				return StageOrientation.DEFAULT;
			case PORTRAIT_FLIPPED:
				return StageOrientation.UPSIDE_DOWN;
			default:
				return StageOrientation.UNKNOWN;
		}
		#end
		return StageOrientation.UNKNOWN;
	}

	@:noCompletion private function get_displayState():StageDisplayState
	{
		return __displayState;
	}

	@:noCompletion private function set_displayState(value:StageDisplayState):StageDisplayState
	{
		if (window != null)
		{
			switch (value)
			{
				case NORMAL:
					if (window.fullscreen)
					{
						// window.minimized = false;
						window.fullscreen = false;
					}

				default:
					if (!window.fullscreen)
					{
						// window.minimized = false;
						window.fullscreen = true;
					}
			}
		}

		return __displayState = value;
	}

	@:noCompletion private function get_focus():InteractiveObject
	{
		return __focus;
	}

	@:noCompletion private function set_focus(value:InteractiveObject):InteractiveObject
	{
		return __setFocus(value, NONE, CONTENT_TRIGGERED);
	}

	@:noCompletion private function __setFocus(value:InteractiveObject, direction:FocusDirection, trigger:SoftKeyboardTrigger):InteractiveObject
	{
		if (value != __focus || (value == null && __cacheFocus != null))
		{
			var oldFocus = __focus;
			__focus = value;
			__cacheFocus = value;
			__focusTrigger = trigger;

			if (oldFocus != null)
			{
				var event = new FocusEvent(FocusEvent.FOCUS_OUT, true, false, value, false, 0);
				var stack = new Array<DisplayObject>();
				oldFocus.__getInteractive(stack);
				stack.reverse();
				__dispatchStack(event, stack);
			}

			if (value != null)
			{
				var event = new FocusEvent(FocusEvent.FOCUS_IN, true, false, oldFocus, false, 0, direction);
				var stack = new Array<DisplayObject>();
				value.__getInteractive(stack);
				stack.reverse();
				__dispatchStack(event, stack);
			}

			// A listener may have moved the focus on, which took care of the keyboard
			if (__focus == value) __updateSoftKeyboard(trigger);
		}

		return value;
	}

	@:noCompletion private function __dispatchSoftKeyboardEvent(type:String, cancelable:Bool, target:InteractiveObject, trigger:SoftKeyboardTrigger):Bool
	{
		var event = new SoftKeyboardEvent(type, true, cancelable, target, trigger);
		var stack = new Array<DisplayObject>();
		target.__getInteractive(stack);
		stack.reverse();
		__dispatchStack(event, stack);
		return !event.isDefaultPrevented();
	}

	// Raises the keyboard on the screen for the object, focusing it first, as InteractiveObject.requestSoftKeyboard()
	@:noCompletion private function __requestSoftKeyboard(object:InteractiveObject, trigger:SoftKeyboardTrigger):Bool
	{
		if (__focus != object)
		{
			__setFocus(object, NONE, trigger);
		}
		else if (__softKeyboardObject != object)
		{
			__focusTrigger = trigger;
			__updateSoftKeyboard(trigger);
		}

		return __softKeyboardObject == object;
	}

	// Turns text input on or off, which raises or lowers the keyboard on the screen. The system keeps the area, on the
	// stage, clear of the keyboard
	@:noCompletion private function __setTextInput(value:Bool, area:Rectangle = null):Void
	{
		#if lime
		if (window == null) return;
		window.textInputEnabled = value;
		if (area != null) __setTextInputArea(area);
		#end
	}

	// Sets the area, on the stage, that text is entered in, beside which the window of an IME opens
	@:noCompletion private function __setTextInputArea(area:Rectangle):Void
	{
		#if (lime >= "8.0.0")
		if (window == null) return;
		var scale = window.scale;
		var topLeft = __displayMatrix.transformPoint(area.topLeft);
		var bottomRight = __displayMatrix.transformPoint(area.bottomRight);
		window.setTextInputRect(new lime.math.Rectangle(topLeft.x / scale, topLeft.y / scale, (bottomRight.x - topLeft.x) / scale,
			(bottomRight.y - topLeft.y) / scale));
		#end
	}

	@:noCompletion private function __supportsSoftKeyboard():Bool
	{
		#if (lime >= "8.4.0")
		return Window.supportsScreenKeyboard;
		#else
		return false;
		#end
	}

	// Raises or lowers the keyboard on the screen, as the object with the focus needs it
	@:noCompletion private function __updateSoftKeyboard(trigger:SoftKeyboardTrigger):Void
	{
		if (!__supportsSoftKeyboard()) return;

		var object = __focus;
		var lastObject = __softKeyboardObject;
		var isInput = (object is TextField) && cast(object, TextField).type == INPUT;

		__softKeyboardObject = null;

		if (object != null && object.needsSoftKeyboard && !isInput)
		{
			var allowed = __dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATING, true, object, trigger);

			// A listener may have moved the focus on, which took care of the keyboard
			if (__focus != object) return;

			if (allowed)
			{
				var area = object.softKeyboardInputAreaOfInterest;
				__softKeyboardObject = object;
				__setTextInput(true, area != null ? area : object.getBounds(this));
			}
		}

		if (__softKeyboardObject == null && !isInput)
		{
			// A TextField that had the focus has turned it off already
			if (lastObject != null) __setTextInput(false);
		}
		else if (__softKeyboardTarget != null && __softKeyboardTarget != object)
		{
			// The keyboard stays, and is another object's now
			var lastTarget = __softKeyboardTarget;
			__softKeyboardTarget = object;
			__dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_DEACTIVATE, false, lastTarget, trigger);
			if (__softKeyboardTarget == object) __dispatchSoftKeyboardEvent(SoftKeyboardEvent.SOFT_KEYBOARD_ACTIVATE, false, object, trigger);
		}
	}

	@:noCompletion private function get_frameRate():Float
	{
		if (window != null)
		{
			return window.frameRate;
		}

		return 0;
	}

	@:noCompletion private function set_frameRate(value:Float):Float
	{
		if (window != null)
		{
			return window.frameRate = value;
		}

		return value;
	}

	@:noCompletion private function get_fullScreenHeight():UInt
	{
		return Math.ceil(window.display.currentMode.height * window.scale);
	}

	@:noCompletion private function get_fullScreenSourceRect():Rectangle
	{
		return __fullScreenSourceRect == null ? null : __fullScreenSourceRect.clone();
	}

	@:noCompletion private function set_fullScreenSourceRect(value:Rectangle):Rectangle
	{
		if (value == null)
		{
			if (__fullScreenSourceRect != null)
			{
				__fullScreenSourceRect = null;
				__resize();
			}
		}
		else if (!value.equals(__fullScreenSourceRect))
		{
			__fullScreenSourceRect = value.clone();
			__resize();
		}

		return value;
	}

	@:noCompletion private function get_fullScreenWidth():UInt
	{
		return Math.ceil(window.display.currentMode.width * window.scale);
	}

	@:noCompletion private override function set_height(value:Float):Float
	{
		return this.height;
	}

	@:noCompletion private override function get_mouseX():Float
	{
		return __mouseX;
	}

	@:noCompletion private override function get_mouseY():Float
	{
		return __mouseY;
	}

	@:noCompletion private function get_orientation():StageOrientation
	{
		#if (lime >= "8.3.0")
		var display = window.display;
		if (display != null)
		{
			switch (display.orientation)
			{
				case LANDSCAPE:
					return StageOrientation.ROTATED_RIGHT;
				case LANDSCAPE_FLIPPED:
					return StageOrientation.ROTATED_LEFT;
				case PORTRAIT:
					return StageOrientation.DEFAULT;
				case PORTRAIT_FLIPPED:
					return StageOrientation.UPSIDE_DOWN;
				default:
					return StageOrientation.UNKNOWN;
			}
		}
		#end
		return StageOrientation.UNKNOWN;
	}

	@:noCompletion private function get_mouseLock():Bool
	{
		#if lime
		if (window != null)
		{
			return window.mouseLock;
		}
		#end
		return false;
	}

	@:noCompletion private function set_mouseLock(value:Bool):Bool
	{
		#if lime
		if (window != null)
		{
			window.mouseLock = value;
		}
		#end
		return get_mouseLock();
	}

	@:noCompletion private function get_quality():StageQuality
	{
		return __quality;
	}

	@:noCompletion private function set_quality(value:StageQuality):StageQuality
	{
		__quality = value;

		if (__renderer != null)
		{
			__renderer.__allowSmoothing = (quality != LOW);
		}

		return value;
	}

	@:noCompletion private override function set_rotation(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_rotationX(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_rotationY(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_rotationZ(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private function get_scaleMode():StageScaleMode
	{
		return __scaleMode;
	}

	@:noCompletion private function set_scaleMode(value:StageScaleMode):StageScaleMode
	{
		if (value != __scaleMode)
		{
			__scaleMode = value;
			__resize();
		}

		return value;
	}

	@:noCompletion private override function set_scaleX(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_scaleY(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_scaleZ(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private function get_stageVideos():Vector<StageVideo>
	{
		if (!__showsVideos()) return new Vector();

		if (__stageVideos == null)
		{
			__stageVideos = new Vector();
			for (i in 0...8)
			{
				__stageVideos.push(new StageVideo(this, i));
			}
		}
		return __stageVideos;
	}

	@:noCompletion private function get_supportedOrientations():Vector<StageOrientation>
	{
		return new Vector<StageOrientation>();
	}

	@:noCompletion private override function set_contextMenu(value:NativeMenu):NativeMenu
	{
		throw new IllegalOperationError("Error #2071: The Stage class does not implement this property or method.", 2071);
	}

	@:noCompletion private override function get_tabEnabled():Bool
	{
		return false;
	}

	@:noCompletion private override function get_textSnapshot():TextSnapshot
	{
		throw new IllegalOperationError("Error #2071: The Stage class does not implement this property or method.", 2071);
	}

	@:noCompletion private function __canChangeVsync():Bool
	{
		#if ((lime >= "8.4.0") && (!js || !html5))
		// Lime's setting has no effect on a window that is drawn in software
		return window != null && context3D != null;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_vsyncEnabled():Bool
	{
		#if (js && html5)
		return true;
		#elseif (lime >= "8.4.0")
		return window != null && window.vsyncMode != OFF;
		#else
		return false;
		#end
	}

	@:noCompletion private function set_vsyncEnabled(value:Bool):Bool
	{
		#if ((lime >= "8.4.0") && (!js || !html5))
		if (value != get_vsyncEnabled() && __canChangeVsync())
		{
			window.vsyncMode = value ? ON : OFF;
		}
		#end
		return get_vsyncEnabled();
	}

	@:noCompletion private override function set_tabEnabled(value:Bool):Bool
	{
		throw new IllegalOperationError("Error: The Stage class does not implement this property or method.");
	}

	@:noCompletion private override function get_tabIndex():Int
	{
		return -1;
	}

	@:noCompletion private override function set_tabIndex(value:Int):Int
	{
		throw new IllegalOperationError("Error: The Stage class does not implement this property or method.");
	}

	@:noCompletion private override function set_transform(value:Transform):Transform
	{
		return this.transform;
	}

	@:noCompletion private override function set_width(value:Float):Float
	{
		return this.width;
	}

	@:noCompletion private override function set_x(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_y(value:Float):Float
	{
		return 0;
	}

	@:noCompletion private override function set_z(value:Float):Float
	{
		return 0;
	}
}
#else
typedef Stage = flash.display.Stage;
#end

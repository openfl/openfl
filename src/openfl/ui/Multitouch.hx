package openfl.ui;

#if !flash
import openfl.Vector;
import openfl.events.GestureEvent;
import openfl.events.TransformGestureEvent;

/**
	The Multitouch class manages and provides information about the current
	environment's support for handling contact from user input devices,
	including contact that has two or more touch points (such as a user's
	fingers on a touch screen). When a user interacts with a device such as a
	mobile phone or tablet with a touch screen, the user typically touches the
	screen with his or her fingers or a pointing device. While there is a broad
	range of pointing devices, such as a mouse or a stylus, many of these
	devices only have a single point of contact with an application. For
	pointing devices with a single point of contact, user interaction events
	can be handled as a mouse event, or using a basic set of touch events
	(called "touch point" events). However, for pointing devices that have
	several points of contact and perform complex movement, such as the human
	hand, Flash runtimes support an additional set of event handling API called
	gesture events. The API for handling user interaction with these gesture
	events includes the following classes:



	* openfl.events.TouchEvent
	* openfl.events.GestureEvent
	* openfl.events.GesturePhase
	* openfl.events.TransformGestureEvent
	* openfl.events.PressAndTapGestureEvent



	Use the listed classes to write code that handles touch events. Use the
	Multitouch class to determine the current environment's support for touch
	interaction, and to manage the support of touch interaction if the current
	environment supports touch input.

	You cannot create a Multitouch object directly from Haxe code.
	If you call `new Multitouch()`, an exception is thrown.

	**Note:** The Multitouch feature is not supported for SWF files
	embedded in HTML running on Mac OS.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class Multitouch
{
	/**
		Identifies the multi-touch mode for touch and gesture event handling. Use
		this property to manage whether or not events are dispatched as touch
		events with multiple points of contact and specific events for different
		gestures (such as rotation and pan), or only a single point of contact
		(such as tap), or none at all (contact is handled as a mouse event). To
		set this property, use values from the openfl.ui.MultitouchInputMode class.

		| Value | What a touch is |
		| --- | --- |
		| `MultitouchInputMode.TOUCH_POINT` | TouchEvent objects are dispatched. |
		| `MultitouchInputMode.GESTURE` | GestureEvent and TransformGestureEvent objects are dispatched for the gestures that `supportedGestures` names. |
		| `MultitouchInputMode.NONE` | Neither is dispatched. |

		In every mode the first finger acts as the mouse too, unless
		`mapTouchToMouse` is `false`.

		**Note:** The Flash runtimes start with `MultitouchInputMode.GESTURE` on
		a device that has a touch screen.

		@default touchPoint
	**/
	public static var inputMode:MultitouchInputMode;

	/**
		Whether the first finger on the screen acts as the mouse, so that
		MouseEvent objects are dispatched for it.

		_OpenFL target support:_ It can be turned off on HTML5 only. On other
		targets the system or Lime makes mouse events of a touch without saying
		so, and the value stays `true`.

		@default true
	**/
	public static var mapTouchToMouse(get, set):Bool;

	/**
		The maximum number of concurrent touch points supported by the current
		environment.
	**/
	public static var maxTouchPoints(default, null):Int;

	/**
		A Vector array (a typed array of string values) of multi-touch contact
		types supported in the current environment. The array of strings can be
		used as event types to register event listeners. Possible values are
		constants from the GestureEvent, PressAndTapGestureEvent, and
		TransformGestureEvent classes (such as `GESTURE_PAN`).

		If the Flash runtime is in an environment that does not support any
		multi-touch gestures, the value is `null`.

		OpenFL recognizes `gesturePan`, `gestureRotate`, `gestureSwipe`,
		`gestureTwoFingerTap` and `gestureZoom` itself, from the touches of the
		screen, wherever `supportsTouchEvents` is `true`.

		Use this property to test for multi-touch gesture support. Then, use
		event handlers for the available multi-touch gestures. For those gestures
		that are not supported in the current evironment, you'll need to create
		alternative event handling.
	**/
	public static var supportedGestures(get, never):Vector<String>;

	/**
		Indicates whether the current environment supports gesture input, such as
		rotating two fingers around a touch screen. Gesture events are listed in
		the TransformGestureEvent, PressAndTapGestureEvent, and GestureEvent
		classes.

		OpenFL recognizes gestures from the touches of the screen, so the value
		is that of `supportsTouchEvents`.
	**/
	public static var supportsGestureEvents(get, never):Bool;

	/**
		Indicates whether the current environment supports basic touch input, such
		as a single finger tap. Touch events are listed in the TouchEvent class.
	**/
	public static var supportsTouchEvents(get, never):Bool;

	@:noCompletion private static var __mapTouchToMouse:Bool;

	private static function __init__():Void
	{
		maxTouchPoints = 2;
		inputMode = MultitouchInputMode.TOUCH_POINT;
		__mapTouchToMouse = true;

		#if openfljs
		untyped Object.defineProperties(Multitouch, {
			"mapTouchToMouse": {
				get: function()
				{
					return Multitouch.get_mapTouchToMouse();
				},
				set: function(value)
				{
					return Multitouch.set_mapTouchToMouse(value);
				}
			},
			"supportedGestures": {
				get: function()
				{
					return Multitouch.get_supportedGestures();
				}
			},
			"supportsGestureEvents": {
				get: function()
				{
					return Multitouch.get_supportsGestureEvents();
				}
			},
			"supportsTouchEvents": {
				get: function()
				{
					return Multitouch.get_supportsTouchEvents();
				}
			}
		});
		#end
	}

	// Getters & Setters
	@:noCompletion private static function get_mapTouchToMouse():Bool
	{
		return __mapTouchToMouse;
	}

	@:noCompletion private static function set_mapTouchToMouse(value:Bool):Bool
	{
		#if (js && html5)
		__mapTouchToMouse = value;
		#end
		return __mapTouchToMouse;
	}

	@:noCompletion private static function get_supportedGestures():Vector<String>
	{
		if (!supportsGestureEvents) return null;

		return Vector.ofArray(([
			TransformGestureEvent.GESTURE_PAN,
			TransformGestureEvent.GESTURE_ROTATE,
			TransformGestureEvent.GESTURE_SWIPE,
			GestureEvent.GESTURE_TWO_FINGER_TAP,
			TransformGestureEvent.GESTURE_ZOOM
		] : Array<String>));
	}

	@:noCompletion private static function get_supportsGestureEvents():Bool
	{
		// The stage recognizes gestures in the touches that Lime gives it
		return #if lime supportsTouchEvents #else false #end;
	}

	@:noCompletion private static function get_supportsTouchEvents():Bool
	{
		#if (js && html5)
		if (untyped #if haxe4 js.Syntax.code #else __js__ #end ("('ontouchstart' in document.documentElement) || (window.DocumentTouch && document instanceof DocumentTouch)"))
		{
			return true;
		}

		return false;
		#elseif !mac
		return true;
		#else
		return false;
		#end
	}
}
#else
typedef Multitouch = flash.ui.Multitouch;
#end

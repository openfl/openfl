package openfl.events;

#if !flash
import openfl.display.DisplayObject;
import openfl.geom.Point;

/**
	The GestureEvent class lets you handle multi-touch events on devices that
	detect complex user contact with the device, such as pressing two fingers on
	a touch screen at the same time. Listen for such an event on an
	InteractiveObject, after setting `Multitouch.inputMode` to
	`MultitouchInputMode.GESTURE`.

	A gesture that moves, scales or turns something is a TransformGestureEvent
	instead, and a press and tap is a PressAndTapGestureEvent.

	**Note:** As with other touch events, the target of a gesture is the
	deepest visible object of the display list under it, and the event bubbles
	from there to the object's ancestors.

	@see `openfl.ui.Multitouch`
	@see `openfl.events.TouchEvent`
	@see `openfl.events.TransformGestureEvent`
	@see `openfl.events.PressAndTapGestureEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class GestureEvent extends Event
{
	/**
		Defines the value of the `type` property of a `GESTURE_TWO_FINGER_TAP` gesture event
		object. It is dispatched when two fingers have touched the screen for a
		moment.
		This event has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active. |
		| `controlKey` | `true` if the Ctrl or Control key is active. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on the Mac if either the Ctrl key or the Command key is active. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `localX` | The horizontal coordinate at which the event occurred, in the coordinates of the target. |
		| `localY` | The vertical coordinate at which the event occurred, in the coordinates of the target. |
		| `phase` | `GesturePhase.ALL`, since the gesture is a single event. |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
	**/
	public static inline var GESTURE_TWO_FINGER_TAP:EventType<GestureEvent> = "gestureTwoFingerTap";

	/**
		Indicates whether the Alt key is active (`true`) or inactive (`false`).
		Supported for Windows and Linux operating systems only.
	**/
	public var altKey:Bool;

	/**
		Indicates whether the Command key is active (`true`) or inactive
		(`false`). Supported for the Mac OS only.
	**/
	public var commandKey:Bool;

	/**
		Indicates whether the Ctrl or Control key is active (`true`) or inactive
		(`false`).
	**/
	public var controlKey:Bool;

	/**
		On Windows or Linux, indicates whether the Ctrl key is active (`true`)
		or inactive (`false`). On Macintosh, indicates whether either the Ctrl
		key or the Command key is active.
	**/
	public var ctrlKey:Bool;

	/**
		The horizontal coordinate at which the event occurred, in the
		coordinates of the target.
	**/
	public var localX:Float;

	/**
		The vertical coordinate at which the event occurred, in the coordinates
		of the target.
	**/
	public var localY:Float;

	/**
		How far the gesture has come: a value of the GesturePhase class. A
		gesture that takes time has one event for its beginning, any number for
		its progress, and one for its end. A gesture that is a single event,
		such as a two-finger tap, has the value `GesturePhase.ALL`.
	**/
	public var phase:GesturePhase;

	/**
		Indicates whether the Shift key is active (`true`) or inactive
		(`false`).
	**/
	public var shiftKey:Bool;

	/**
		The horizontal coordinate at which the event occurred, in the
		coordinates of the stage. It is worked out from `localX`, `localY` and
		the target, and is 0 before the event has a target.
	**/
	public var stageX(get, never):Float;

	/**
		The vertical coordinate at which the event occurred, in the coordinates
		of the stage. It is worked out from `localX`, `localY` and the target,
		and is 0 before the event has a target.
	**/
	public var stageY(get, never):Float;

	@:noCompletion private var __updateAfterEventFlag:Bool;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(GestureEvent.prototype, {
			"stageX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_stageX (); }")
			},
			"stageY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_stageY (); }")
			}
		});
	}
	#end

	/**
		Creates an Event object that contains information about multi-touch
		events. Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one
						  type of this event:
						  `GestureEvent.GESTURE_TWO_FINGER_TAP`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param phase      A value of the GesturePhase class that says how far
						  the gesture has come.
		@param localX     The horizontal coordinate at which the event occurred,
						  in the coordinates of the target.
		@param localY     The vertical coordinate at which the event occurred,
						  in the coordinates of the target.
		@param ctrlKey    On Windows or Linux, indicates whether the Ctrl key
						  is active. On the Mac, indicates whether either the
						  Ctrl key or the Command key is active.
		@param altKey     Indicates whether the Alt key is active (Windows or
						  Linux only).
		@param shiftKey   Indicates whether the Shift key is active.
		@param commandKey Indicates whether the Command key is active (Mac
						  only).
		@param controlKey Indicates whether the Ctrl or Control key is active.
	**/
	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, phase:GesturePhase = null, localX:Float = 0, localY:Float = 0,
			ctrlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false, commandKey:Bool = false, controlKey:Bool = false)
	{
		super(type, bubbles, cancelable);

		this.phase = phase;
		this.localX = localX;
		this.localY = localY;
		this.ctrlKey = ctrlKey;
		this.altKey = altKey;
		this.shiftKey = shiftKey;
		this.commandKey = commandKey;
		this.controlKey = controlKey;

		__updateAfterEventFlag = false;
	}

	public override function clone():GestureEvent
	{
		var event = new GestureEvent(type, bubbles, cancelable, phase, localX, localY, ctrlKey, altKey, shiftKey, commandKey, controlKey);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("GestureEvent", [
			"type",
			"bubbles",
			"cancelable",
			"phase",
			"localX",
			"localY",
			"stageX",
			"stageY",
			"ctrlKey",
			"altKey",
			"shiftKey",
			"commandKey",
			"controlKey"
		]);
	}

	/**
		Instructs OpenFL to render after processing of this event completes, if
		the display list has been modified.
	**/
	public function updateAfterEvent():Void
	{
		__updateAfterEventFlag = true;
	}

	@:noCompletion private function __localToStage(x:Float, y:Float):Point
	{
		// Asked for each time, as in AIR, where changing localX moves stageX
		if (Math.isNaN(x) || Math.isNaN(y)) return new Point(Math.NaN, Math.NaN);
		return (target is DisplayObject) ? cast(target, DisplayObject).localToGlobal(new Point(x, y)) : new Point();
	}

	// Getters & Setters
	// Kept, since toString() reads the properties by their names
	@:keep @:noCompletion private function get_stageX():Float
	{
		return __localToStage(localX, localY).x;
	}

	@:keep @:noCompletion private function get_stageY():Float
	{
		return __localToStage(localX, localY).y;
	}
}
#else
typedef GestureEvent = flash.events.GestureEvent;
#end

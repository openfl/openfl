package openfl.events;

#if !flash
/**
	The PressAndTapGestureEvent class lets you handle a press and tap: one
	finger rests on the screen while another taps it, such as to open a context
	menu.

	_OpenFL target support:_ OpenFL does not recognize this gesture, as AIR
	does not on mobile devices, so `Multitouch.supportedGestures` does not name
	it.

	@see `openfl.ui.Multitouch`
	@see `openfl.events.GestureEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class PressAndTapGestureEvent extends GestureEvent
{
	/**
		Defines the value of the `type` property of a `GESTURE_PRESS_AND_TAP` gesture event
		object.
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
		| `phase` | A value of the GesturePhase class that says how far the gesture has come. |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
		| `tapLocalX` | The horizontal coordinate of the tap, in the coordinates of the target. |
		| `tapLocalY` | The vertical coordinate of the tap, in the coordinates of the target. |
		| `tapStageX` | The horizontal coordinate of the tap, in the coordinates of the stage. |
		| `tapStageY` | The vertical coordinate of the tap, in the coordinates of the stage. |
	**/
	public static inline var GESTURE_PRESS_AND_TAP:EventType<PressAndTapGestureEvent> = "gesturePressAndTap";

	/**
		The horizontal coordinate of the tap, in the coordinates of the target.
	**/
	public var tapLocalX:Float;

	/**
		The vertical coordinate of the tap, in the coordinates of the target.
	**/
	public var tapLocalY:Float;

	/**
		The horizontal coordinate of the tap, in the coordinates of the stage.
		It is 0 before the event has a target.
	**/
	public var tapStageX(get, never):Float;

	/**
		The vertical coordinate of the tap, in the coordinates of the stage. It
		is 0 before the event has a target.
	**/
	public var tapStageY(get, never):Float;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(PressAndTapGestureEvent.prototype, {
			"tapStageX": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_tapStageX (); }")
			},
			"tapStageY": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_tapStageY (); }")
			}
		});
	}
	#end

	/**
		Creates an Event object that contains information about a press and tap.
		Event objects are passed as parameters to event listeners.

		@param type       The type of the event. There is only one
						  type of this event:
						  `PressAndTapGestureEvent.GESTURE_PRESS_AND_TAP`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param phase      A value of the GesturePhase class that says how far
						  the gesture has come.
		@param localX     The horizontal coordinate at which the event occurred,
						  in the coordinates of the target.
		@param localY     The vertical coordinate at which the event occurred,
						  in the coordinates of the target.
		@param tapLocalX  The horizontal coordinate of the tap, in the
						  coordinates of the target.
		@param tapLocalY  The vertical coordinate of the tap, in the coordinates
						  of the target.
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
			tapLocalX:Float = 0, tapLocalY:Float = 0, ctrlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false, commandKey:Bool = false,
			controlKey:Bool = false)
	{
		super(type, bubbles, cancelable, phase, localX, localY, ctrlKey, altKey, shiftKey, commandKey, controlKey);

		this.tapLocalX = tapLocalX;
		this.tapLocalY = tapLocalY;
	}

	public override function clone():PressAndTapGestureEvent
	{
		var event = new PressAndTapGestureEvent(type, bubbles, cancelable, phase, localX, localY, tapLocalX, tapLocalY, ctrlKey, altKey, shiftKey,
			commandKey, controlKey);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("PressAndTapGestureEvent", [
			"type",
			"bubbles",
			"cancelable",
			"phase",
			"localX",
			"localY",
			"tapLocalX",
			"tapLocalY",
			"ctrlKey",
			"altKey",
			"shiftKey",
			"commandKey",
			"controlKey"
		]);
	}

	// Getters & Setters
	@:noCompletion private function get_tapStageX():Float
	{
		return __localToStage(tapLocalX, tapLocalY).x;
	}

	@:noCompletion private function get_tapStageY():Float
	{
		return __localToStage(tapLocalX, tapLocalY).y;
	}
}
#else
typedef PressAndTapGestureEvent = flash.events.PressAndTapGestureEvent;
#end

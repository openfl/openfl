package openfl.events;

#if !flash
/**
	The TransformGestureEvent class lets you handle gestures that move, scale or
	turn something, such as two fingers moving apart on a touch screen. Listen
	for such an event on an InteractiveObject, after setting
	`Multitouch.inputMode` to `MultitouchInputMode.GESTURE`.

	Every event of a gesture says what changed since the event before it, so an
	object follows the fingers when each event is applied to it:

	```haxe
	Multitouch.inputMode = MultitouchInputMode.GESTURE;

	photo.addEventListener(TransformGestureEvent.GESTURE_PAN, function(event)
	{
		photo.x += event.offsetX;
		photo.y += event.offsetY;
	});
	photo.addEventListener(TransformGestureEvent.GESTURE_ZOOM, function(event)
	{
		photo.scaleX *= event.scaleX;
		photo.scaleY *= event.scaleY;
	});
	photo.addEventListener(TransformGestureEvent.GESTURE_ROTATE, function(event)
	{
		photo.rotation += event.rotation;
	});
	```

	Two fingers may pan, zoom and rotate at once, and then there are events of
	each gesture. A finger that is on the screen alone acts as the mouse too, as
	it does in every input mode.

	_OpenFL target support:_ OpenFL recognizes the gestures from the touches
	of the screen, on every target where `Multitouch.supportsTouchEvents` is
	`true`. Gestures on a trackpad are not reported.

	@see `openfl.ui.Multitouch`
	@see `openfl.events.GestureEvent`
	@see `openfl.events.GesturePhase`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TransformGestureEvent extends GestureEvent
{
	/**
		Defines the value of the `type` property of a `GESTURE_DIRECTIONAL_TAP` gesture event
		object. It is dispatched when an edge of a remote control's touch surface is
		tapped, and only AIR on Apple TV has it.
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
		| `offsetX` | The side that was tapped: -1 for left, 1 for right, otherwise 0. |
		| `offsetY` | The side that was tapped: -1 for up, 1 for down, otherwise 0. |
		| `phase` | `GesturePhase.ALL`, since the gesture is a single event. |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
	**/
	public static inline var GESTURE_DIRECTIONAL_TAP:EventType<TransformGestureEvent> = "gestureDirectionalTap";

	/**
		Defines the value of the `type` property of a `GESTURE_PAN` gesture event
		object. It is dispatched when two fingers move together.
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
		| `offsetX` | How far the fingers moved to the right since the previous event of the gesture. |
		| `offsetY` | How far the fingers moved down since the previous event of the gesture. |
		| `phase` | `GesturePhase.BEGIN`, then `GesturePhase.UPDATE` as the fingers move, and `GesturePhase.END` when one of them is lifted. |
		| `rotation` | 0 |
		| `scaleX` | 1 |
		| `scaleY` | 1 |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
		| `velocity` | How fast the fingers move, in pixels per second. |
	**/
	public static inline var GESTURE_PAN:EventType<TransformGestureEvent> = "gesturePan";

	/**
		Defines the value of the `type` property of a `GESTURE_ROTATE` gesture event
		object. It is dispatched when two fingers turn around each other.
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
		| `offsetX` | 0 |
		| `offsetY` | 0 |
		| `phase` | `GesturePhase.BEGIN`, then `GesturePhase.UPDATE` as the fingers move, and `GesturePhase.END` when one of them is lifted. |
		| `rotation` | How far the fingers turned clockwise since the previous event of the gesture, in degrees. |
		| `scaleX` | 1 |
		| `scaleY` | 1 |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
		| `velocity` | 0 |
	**/
	public static inline var GESTURE_ROTATE:EventType<TransformGestureEvent> = "gestureRotate";

	/**
		Defines the value of the `type` property of a `GESTURE_SWIPE` gesture event
		object. It is dispatched when a finger has moved fast in one direction and
		is lifted.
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
		| `offsetX` | 1 for a swipe to the right, -1 for one to the left, otherwise 0. |
		| `offsetY` | 1 for a swipe down, -1 for one up, otherwise 0. |
		| `phase` | `GesturePhase.ALL`, since the gesture is a single event. |
		| `rotation` | 0 |
		| `scaleX` | 1 |
		| `scaleY` | 1 |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
		| `velocity` | How fast the finger moved, in pixels per second. |
	**/
	public static inline var GESTURE_SWIPE:EventType<TransformGestureEvent> = "gestureSwipe";

	/**
		Defines the value of the `type` property of a `GESTURE_ZOOM` gesture event
		object. It is dispatched when two fingers move apart or together.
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
		| `offsetX` | 0 |
		| `offsetY` | 0 |
		| `phase` | `GesturePhase.BEGIN`, then `GesturePhase.UPDATE` as the fingers move, and `GesturePhase.END` when one of them is lifted. |
		| `rotation` | 0 |
		| `scaleX` | How many times as far apart the fingers are as at the previous event of the gesture. |
		| `scaleY` | The same as `scaleX`. |
		| `shiftKey` | `true` if the Shift key is active. |
		| `stageX` | The horizontal coordinate at which the event occurred, in the coordinates of the stage. |
		| `stageY` | The vertical coordinate at which the event occurred, in the coordinates of the stage. |
		| `target` | The InteractiveObject instance under the gesture where it began. |
		| `velocity` | 0 |
	**/
	public static inline var GESTURE_ZOOM:EventType<TransformGestureEvent> = "gestureZoom";

	/**
		How far the gesture moved to the right since its previous event, in
		pixels of the stage. For a swipe, which is a single event, it is the direction: 1 for
		right, -1 for left, and 0 for a vertical swipe.
	**/
	public var offsetX:Float;

	/**
		How far the gesture moved down since its previous event, in pixels of
		the stage. For a swipe, which is a single event, it is the direction: 1
		for down, -1 for up, and 0 for a horizontal swipe.
	**/
	public var offsetY:Float;

	/**
		How far the gesture turned clockwise since its previous event, in
		degrees.
	**/
	public var rotation:Float;

	/**
		The horizontal scale of the gesture since its previous event. It is 1
		where nothing changed.
	**/
	public var scaleX:Float;

	/**
		The vertical scale of the gesture since its previous event. It is 1
		where nothing changed.
	**/
	public var scaleY:Float;

	/**
		The speed of the gesture, in pixels per second.
	**/
	public var velocity:Float;

	/**
		Creates an Event object that contains information about complex
		multi-touch events. Event objects are passed as parameters to event
		listeners.

		@param type       The type of the event. Possible values are:
						  `TransformGestureEvent.GESTURE_DIRECTIONAL_TAP`,
						  `TransformGestureEvent.GESTURE_PAN`,
						  `TransformGestureEvent.GESTURE_ROTATE`,
						  `TransformGestureEvent.GESTURE_SWIPE` and
						  `TransformGestureEvent.GESTURE_ZOOM`.
		@param bubbles    Determines whether the Event object participates in
						  the bubbling stage of the event flow.
		@param cancelable Determines whether the Event object can be canceled.
		@param phase      A value of the GesturePhase class that says how far
						  the gesture has come.
		@param localX     The horizontal coordinate at which the event occurred,
						  in the coordinates of the target.
		@param localY     The vertical coordinate at which the event occurred,
						  in the coordinates of the target.
		@param scaleX     The horizontal scale since the previous event of the
						  gesture.
		@param scaleY     The vertical scale since the previous event of the
						  gesture.
		@param rotation   The rotation since the previous event of the gesture,
						  in degrees.
		@param offsetX    The horizontal movement since the previous event of
						  the gesture, in pixels.
		@param offsetY    The vertical movement since the previous event of the
						  gesture, in pixels.
		@param ctrlKey    On Windows or Linux, indicates whether the Ctrl key
						  is active. On the Mac, indicates whether either the
						  Ctrl key or the Command key is active.
		@param altKey     Indicates whether the Alt key is active (Windows or
						  Linux only).
		@param shiftKey   Indicates whether the Shift key is active.
		@param commandKey Indicates whether the Command key is active (Mac
						  only).
		@param controlKey Indicates whether the Ctrl or Control key is active.
		@param velocity   The speed of the gesture, in pixels per second.
	**/
	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, phase:GesturePhase = null, localX:Float = 0, localY:Float = 0,
			scaleX:Float = 1.0, scaleY:Float = 1.0, rotation:Float = 0, offsetX:Float = 0, offsetY:Float = 0, ctrlKey:Bool = false, altKey:Bool = false,
			shiftKey:Bool = false, commandKey:Bool = false, controlKey:Bool = false, velocity:Float = 0)
	{
		super(type, bubbles, cancelable, phase, localX, localY, ctrlKey, altKey, shiftKey, commandKey, controlKey);

		this.scaleX = scaleX;
		this.scaleY = scaleY;
		this.rotation = rotation;
		this.offsetX = offsetX;
		this.offsetY = offsetY;
		this.velocity = velocity;
	}

	public override function clone():TransformGestureEvent
	{
		var event = new TransformGestureEvent(type, bubbles, cancelable, phase, localX, localY, scaleX, scaleY, rotation, offsetX, offsetY, ctrlKey, altKey,
			shiftKey, commandKey, controlKey, velocity);
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("TransformGestureEvent", [
			"type",
			"bubbles",
			"cancelable",
			"phase",
			"localX",
			"localY",
			"stageX",
			"stageY",
			"scaleX",
			"scaleY",
			"rotation",
			"offsetX",
			"offsetY",
			"ctrlKey",
			"altKey",
			"shiftKey",
			"commandKey",
			"controlKey",
			"velocity"
		]);
	}
}
#else
typedef TransformGestureEvent = flash.events.TransformGestureEvent;
#end

package openfl.events;

#if !flash
// import openfl.utils.ObjectPool;
import openfl.display.InteractiveObject;
import openfl.errors.TypeError;
import openfl.geom.Point;
import openfl.Lib;
import openfl.utils.ByteArray;

/**
	The TouchEvent class lets you handle events on devices that detect user
	contact with the device (such as a finger on a touch screen). When a user
	interacts with a device such as a mobile phone or tablet with a touch
	screen, the user typically touches the screen with his or her fingers or a
	pointing device. You can develop applications that respond to basic touch
	events (such as a single finger tap) with the TouchEvent class. Create
	event listeners using the event types defined in this class. For user
	interaction with multiple points of contact (such as several fingers moving
	across a touch screen at the same time) use the related GestureEvent,
	PressAndTapGestureEvent, and TransformGestureEvent classes. And, use the
	properties and methods of these classes to construct event handlers that
	respond to the user touching the device.

	Use the Multitouch class to determine the current environment's support
	for touch interaction, and to manage the support of touch interaction if
	the current environment supports it.

	**Note:** When objects are nested on the display list, touch events
	target the deepest possible nested object that is visible in the display
	list. This object is called the target node. To have a target node's
	ancestor (an object containing the target node in the display list) receive
	notification of a touch event, use
	`EventDispatcher.addEventListener()` on the ancestor node with
	the type parameter set to the specific touch event you want to detect.

	@see [Touch, multitouch, and gesture input](https://books.openfl.org/openfl-developers-guide/touch-multitouch-and-gesture-input/)
	@see [Touch event handling](https://books.openfl.org/openfl-developers-guide/touch-multitouch-and-gesture-input/touch-event-handling.html)
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TouchEvent extends Event
{
	/**
		Defines the value of the `type` property of a `PROXIMITY_BEGIN` touch event
		object. It is dispatched when a stylus comes near enough to the
		screen to be detected, before it touches it.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_BEGIN:EventType<TouchEvent> = "proximityBegin";

	/**
		Defines the value of the `type` property of a `PROXIMITY_END` touch event
		object. It is dispatched when a stylus that was near the screen
		is no longer detected.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_END:EventType<TouchEvent> = "proximityEnd";

	/**
		Defines the value of the `type` property of a `PROXIMITY_MOVE` touch event
		object. It is dispatched when a stylus moves above the screen
		without touching it.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_MOVE:EventType<TouchEvent> = "proximityMove";

	/**
		Defines the value of the `type` property of a `PROXIMITY_OUT` touch event
		object. It is dispatched when a stylus above the screen moves
		away from an InteractiveObject.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_OUT:EventType<TouchEvent> = "proximityOut";

	/**
		Defines the value of the `type` property of a `PROXIMITY_OVER` touch event
		object. It is dispatched when a stylus above the screen moves
		over an InteractiveObject.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_OVER:EventType<TouchEvent> = "proximityOver";

	/**
		Defines the value of the `type` property of a `PROXIMITY_ROLL_OUT` touch event
		object. It is dispatched when a stylus above the screen
		moves away from an InteractiveObject and its children.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_ROLL_OUT:EventType<TouchEvent> = "proximityRollOut";

	/**
		Defines the value of the `type` property of a `PROXIMITY_ROLL_OVER` touch event
		object. It is dispatched when a stylus above the screen
		moves over an InteractiveObject or its children from outside them.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `false` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |

		_OpenFL target support:_ Lime reports no touch before it is on the
		screen, so OpenFL does not dispatch this event.
	**/
	public static inline var PROXIMITY_ROLL_OVER:EventType<TouchEvent> = "proximityRollOver";

	/**
		Defines the value of the `type` property of a `TOUCH_BEGIN` touch
		event object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_BEGIN:EventType<TouchEvent> = "touchBegin";

	/**
		Defines the value of the `type` property of a `TOUCH_END` touch event
		object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_END:EventType<TouchEvent> = "touchEnd";

	/**
		Defines the value of the `type` property of a `TOUCH_MOVE` touch event
		object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_MOVE:EventType<TouchEvent> = "touchMove";

	/**
		Defines the value of the `type` property of a `TOUCH_OUT` touch event
		object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_OUT:EventType<TouchEvent> = "touchOut";

	/**
		Defines the value of the `type` property of a `TOUCH_OVER` touch event
		object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_OVER:EventType<TouchEvent> = "touchOver";

	/**
		Defines the value of the `type` property of a `TOUCH_ROLL_OUT` touch
		event object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_ROLL_OUT:EventType<TouchEvent> = "touchRollOut";

	/**
		Defines the value of the `type` property of a `TOUCH_ROLL_OVER` touch
		event object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_ROLL_OVER:EventType<TouchEvent> = "touchRollOver";

	/**
		Defines the value of the `type` property of a `TOUCH_TAP` touch event
		object.
		The dispatched TouchEvent object has the following properties:

		| Property | Value |
		| --- | --- |
		| `altKey` | `true` if the Alt key is active (Windows or Linux). |
		| `bubbles` | `true` |
		| `cancelable` | `false`; there is no default behavior to cancel. |
		| `commandKey` | `true` on the Mac if the Command key is active; `false` if it is inactive. Always `false` on Windows. |
		| `controlKey` | `true` if the Ctrl or Control key is active; `false` if it is inactive. |
		| `ctrlKey` | `true` on Windows or Linux if the Ctrl key is active. `true` on Mac if either the Ctrl key or the Command key is active. Otherwise, `false`. |
		| `currentTarget` | The object that is actively processing the Event object with an event listener. |
		| `eventPhase` | The current phase in the event flow. |
		| `isRelatedObjectInaccessible` | `true` if the relatedObject property is set to `null` because of security sandbox rules. |
		| `localX` | The horizontal coordinate at which the event occurred relative to the containing sprite. |
		| `localY` | The vertical coordinate at which the event occurred relative to the containing sprite. |
		| `pressure` | A value between `0.0` and `1.0` indicating force of the contact with the device. If the device does not support detecting the pressure, the value is `1.0`. |
		| `relatedObject` | A reference to a display list object related to the event. |
		| `shiftKey` | `true` if the Shift key is active; `false` if it is inactive. |
		| `sizeX` | Width of the contact area. |
		| `sizeY` | Height of the contact area. |
		| `stageX` | The horizontal coordinate at which the event occurred in global stage coordinates. |
		| `stageY` | The vertical coordinate at which the event occurred in global stage coordinates. |
		| `target` | The InteractiveObject instance under the touching device. The `target` is not always the object in the display list that registered the event listener. Use the `currentTarget` property to access the object in the display list that is currently processing the event. |
		| `touchPointID` | A unique identification number (as an int) assigned to the touch point. |
	**/
	public static inline var TOUCH_TAP:EventType<TouchEvent> = "touchTap";

	/**
		Indicates whether the Alt key is active (`true`) or inactive
		(`false`). Supported for Windows and Linux operating systems
		only.
	**/
	public var altKey:Bool;

	/**
		Indicates whether the command key is activated (Mac only).

		On a Mac OS, the value of the `commandKey` property is the same value as the
		`ctrlKey` property. This property is always `false` on Windows or Linux.
	**/
	public var commandKey:Bool;

	/**
		Indicates whether the Control key is activated on Mac and whether the Ctrl key is
		activated on Windows or Linux.
	**/
	public var controlKey:Bool;

	/**
		On Windows or Linux, indicates whether the Ctrl key is active
		(`true`) or inactive (`false`). On Macintosh,
		indicates whether either the Control key or the Command key is activated.
	**/
	public var ctrlKey:Bool;

	@SuppressWarnings("checkstyle:FieldDocComment") @:noCompletion @:dox(hide) public var delta:Int;

	/**
		Indicates whether the first point of contact is mapped to mouse events.
	**/
	public var isPrimaryTouchPoint:Bool;

	/**
		Reports that this touch input sequence was canceled by the operating
		system.

		In OpenFL, a canceled touch dispatches `TouchEvent.TOUCH_END` with this
		property set to `true`, and does not dispatch `TouchEvent.TOUCH_TAP`.
	**/
	public var isTouchPointCanceled:Bool;

	/**
		If `true`, the `relatedObject` property is `null` because the related
		object is in a security sandbox that the listener has no access to.
		OpenFL has no such sandboxes, and dispatches every event with `false`.
	**/
	public var isRelatedObjectInaccessible:Bool;

	/**
		The horizontal coordinate at which the event occurred relative to the
		containing sprite.
	**/
	public var localX:Float;

	/**
		The vertical coordinate at which the event occurred relative to the
		containing sprite.
	**/
	public var localY:Float;

	/**
		A value between `0.0` and `1.0` indicating force of
		the contact with the device. If the device does not support detecting the
		pressure, the value is `1.0`.
	**/
	public var pressure:Float;

	/**
		A reference to a display list object that is related to the event. For
		example, when a `touchOut` event occurs,
		`relatedObject` represents the display list object to which the
		pointing device now points. This property applies to the
		`touchOut`, `touchOver`, `touchRollOut`,
		and `touchRollOver` events.

		The value of this property can be `null` in two
		circumstances: if there is no related object, or there is a related
		object, but it is in a security sandbox to which you don't have access.
		Use the `isRelatedObjectInaccessible()` property to determine
		which of these reasons applies.
	**/
	public var relatedObject:InteractiveObject;

	/**
		Indicates whether the Shift key is active (`true`) or inactive
		(`false`).
	**/
	public var shiftKey:Bool;

	/**
		Width of the contact area.
		Only supported on Android(C++ target), in the range of 0-1.
	**/
	public var sizeX:Float;

	/**
		Height of the contact area.
		Only supported on Android(C++ target), in the range of 0-1.
	**/
	public var sizeY:Float;

	/**
		The horizontal coordinate at which the event occurred in global Stage
		coordinates. This property is calculated when the `localX`
		property is set.
	**/
	public var stageX:Float;

	/**
		The vertical coordinate at which the event occurred in global Stage
		coordinates. This property is calculated when the `localY`
		property is set.
	**/
	public var stageY:Float;

	/**
		A unique identification number (as an int) assigned to the touch point.
	**/
	public var touchPointID:Int;

	/**
		Reports the time of the event in relative milliseconds.

		In OpenFL, touch events dispatched by the stage use the same clock as
		`openfl.Lib.getTimer()`.
	**/
	public var timestamp:Float;

	/**
		What touched the device: a value of the TouchEventIntent class.

		_OpenFL target support:_ Lime does not tell a stylus from a finger, so
		the events that the stage dispatches have the value
		`TouchEventIntent.UNKNOWN`.
	**/
	public var touchIntent:TouchEventIntent;

	@:noCompletion private var __samples:Array<Float>;
	@:noCompletion private var __updateAfterEventFlag:Bool;

	// @:noCompletion private static var __pool:ObjectPool<TouchEvent> = new ObjectPool<TouchEvent>(function() return new TouchEvent(null),
	// function(event) event.__init());

	/**
		Creates an Event object that contains information about touch events.
		Event objects are passed as parameters to event listeners.

		@param type                The type of the event. Possible values are:
								   `TouchEvent.TOUCH_BEGIN`,
								   `TouchEvent.TOUCH_END`,
								   `TouchEvent.TOUCH_MOVE`,
								   `TouchEvent.TOUCH_OUT`,
								   `TouchEvent.TOUCH_OVER`,
								   `TouchEvent.TOUCH_ROLL_OUT`,
								   `TouchEvent.TOUCH_ROLL_OVER`, and
								   `TouchEvent.TOUCH_TAP`.
		@param bubbles             Determines whether the Event object
								   participates in the bubbling phase of the event
								   flow.
		@param cancelable          Determines whether the Event object can be
								   canceled.
		@param touchPointID        A unique identification number (as an int)
								   assigned to the touch point.
		@param isPrimaryTouchPoint Indicates whether the first point of contact is
								   mapped to mouse events.
		@param relatedObject       The complementary InteractiveObject instance
								   that is affected by the event. For example,
								   when a `touchOut` event occurs,
								   `relatedObject` represents the
								   display list object to which the pointing
								   device now points.
		@param ctrlKey             On Windows or Linux, indicates whether the Ctrl
								   key is activated. On Mac, indicates whether
								   either the Ctrl key or the Command key is
								   activated.
		@param altKey              Indicates whether the Alt key is activated
								  (Windows or Linux only).
		@param shiftKey            Indicates whether the Shift key is activated.
		@param commandKey          Indicates whether the Command key is
								   activated (Mac only).
		@param controlKey          Indicates whether the Ctrl or Control key is
								   activated.
		@param timestamp           The time of the event, in milliseconds.
		@param touchIntent         What touched the device: a TouchEventIntent
								   value. It is `TouchEventIntent.UNKNOWN` if it
								   is not given.
		@param samples             The samples that `getSamples()` gives, as
								   single-precision floats, three for each
								   sample. They are read from the `position` of
								   the ByteArray to its end.
		@param isTouchPointCanceled Indicates whether the touch was canceled by
								   the device rather than ended by the user.
	**/
	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, touchPointID:Int = 0, isPrimaryTouchPoint:Bool = false,
			localX:Null<Float> = null, localY:Null<Float> = null, sizeX:Null<Float> = null, sizeY:Null<Float> = null, pressure:Null<Float> = null,
			relatedObject:InteractiveObject = null, ctrlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false, commandKey:Bool = false,
			controlKey:Bool = false, timestamp:Null<Float> = null, touchIntent:TouchEventIntent = null, samples:ByteArray = null, isTouchPointCanceled:Bool = false)
	{
		super(type, bubbles, cancelable);

		this.touchPointID = touchPointID;
		this.isPrimaryTouchPoint = isPrimaryTouchPoint;
		this.localX = localX != null ? localX : Math.NaN;
		this.localY = localY != null ? localY : Math.NaN;
		this.sizeX = sizeX != null ? sizeX : Math.NaN;
		this.sizeY = sizeY != null ? sizeY : Math.NaN;
		this.pressure = pressure != null ? pressure : Math.NaN;
		this.relatedObject = relatedObject;
		this.ctrlKey = ctrlKey;
		this.altKey = altKey;
		this.shiftKey = shiftKey;
		this.commandKey = commandKey;
		this.controlKey = controlKey;
		this.timestamp = timestamp != null ? timestamp : Math.NaN;
		this.isTouchPointCanceled = isTouchPointCanceled;
		this.touchIntent = touchIntent != null ? touchIntent : TouchEventIntent.UNKNOWN;

		isRelatedObjectInaccessible = false;
		stageX = Math.NaN;
		stageY = Math.NaN;

		// Flash reads as many as the whole ByteArray holds, and throws an error if its position is not 0
		__samples = samples != null ? [for (i in 0...Std.int(samples.bytesAvailable / 4)) samples.readFloat()] : [];

		__updateAfterEventFlag = false;
	}

	public override function clone():TouchEvent
	{
		var event = new TouchEvent(type, bubbles, cancelable, touchPointID, isPrimaryTouchPoint, localX, localY, sizeX, sizeY, pressure, relatedObject,
			ctrlKey, altKey, shiftKey, commandKey, controlKey, timestamp, touchIntent, null, isTouchPointCanceled);
		event.__samples = __samples;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	/**
		Writes the samples of this event to a ByteArray, as single-precision
		floats. A device that measures a touch more often than it dispatches an
		event for it gives what it measured since the last event as samples, of
		three numbers each: the position, and the pressure.

		_OpenFL target support:_ Lime reports no samples, so the events that
		the stage dispatches have none.

		@param buffer The ByteArray to write to.
		@param append If `true`, the samples are written at the `position` of
					  the buffer. Otherwise the buffer is emptied first.
		@return The number of samples written.
		@throws TypeError The buffer is `null`.
	**/
	public function getSamples(buffer:ByteArray, append:Bool = false):Int
	{
		if (buffer == null) throw new TypeError("Error #2007: Parameter bytes must be non-null.", 2007);

		if (!append)
		{
			buffer.length = 0;
		}

		for (value in __samples)
		{
			buffer.writeFloat(value);
		}

		return Std.int(__samples.length / 3);
	}

	/**
		Tells whether a button of the stylus that touches the device is down.

		_OpenFL target support:_ Lime reports no stylus, so this is always
		`false`.

		@param index The number of the button, from 0.
		@return `true` if the button is down.
	**/
	public function isToolButtonDown(index:Int):Bool
	{
		return false;
	}

	public override function toString():String
	{
		return __formatToString("TouchEvent", [
			"type",
			"bubbles",
			"cancelable",
			"eventPhase",
			"touchPointID",
			"isPrimaryTouchPoint",
			"localX",
			"localY",
			"stageX",
			"stageY",
			"sizeX",
			"sizeY",
			"pressure",
			"relatedObject",
			"ctrlKey",
			"altKey",
			"shiftKey",
			"commandKey",
			"controlKey",
			"timestamp",
			"touchIntent",
			"isTouchPointCanceled"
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

	@:noCompletion private static function __create(type:String, /*event:lime.ui.TouchEvent,*/ touch:Dynamic /*js.html.Touch*/, stageX:Float, stageY:Float,
			local:Point, target:InteractiveObject):TouchEvent
	{
		var evt = new TouchEvent(type, true, false, 0, true, local.x, local.y, 1, 1, 1);
		evt.timestamp = Lib.getTimer();
		evt.stageX = stageX;
		evt.stageY = stageY;
		evt.target = target;

		return evt;
	}

	@:noCompletion private override function __init():Void
	{
		super.__init();
		bubbles = true;
		touchPointID = 0;
		isPrimaryTouchPoint = false;
		localX = Math.NaN;
		localY = Math.NaN;
		sizeX = Math.NaN;
		sizeY = Math.NaN;
		pressure = Math.NaN;
		relatedObject = null;
		ctrlKey = false;
		altKey = false;
		shiftKey = false;
		commandKey = false;
		controlKey = false;
		timestamp = Math.NaN;
		isTouchPointCanceled = false;

		stageX = Math.NaN;
		stageY = Math.NaN;

		__updateAfterEventFlag = false;
	}
}
#else
typedef TouchEvent = flash.events.TouchEvent;
#end

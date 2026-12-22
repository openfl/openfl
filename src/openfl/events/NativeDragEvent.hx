package openfl.events;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.desktop.Clipboard;
import openfl.desktop.NativeDragActions;
import openfl.desktop.NativeDragOptions;
import openfl.display.InteractiveObject;

/**
	Native drag events are dispatched by interactive objects as a drag-and-drop
	operation goes on.

	The object that began the drag, the drag initiator, dispatches
	`nativeDragStart` as the operation begins, `nativeDragUpdate` while it goes
	on, and `nativeDragComplete` as it ends, however it ends.

	The objects under the pointer dispatch `nativeDragEnter` as the drag comes
	over them, `nativeDragOver` while it stays, and `nativeDragExit` as it leaves.
	The object that accepted the drop with `NativeDragManager.acceptDragDrop()`
	dispatches `nativeDragDrop` once the user releases the mouse button over it.

	Enter, over and exit events are dispatched by every object under the pointer,
	each on its own: by the stage, then by what is on it, down to the innermost
	object, and the other way for exit events. As each of these events bubbles as
	well, a listener that is only interested in its own object compares `target`
	with `currentTarget`.

	_OpenFL target support:_ See `openfl.desktop.NativeDragManager`.

	@see `openfl.desktop.NativeDragManager`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NativeDragEvent extends MouseEvent
{
	/**
		`NativeDragEvent.NATIVE_DRAG_COMPLETE` defines the value of the `type`
		property of a `nativeDragComplete` event object, which the drag initiator
		dispatches as the drag ends.

		`dropAction` holds the action the drop took, or `NativeDragActions.NONE`
		where the drag was canceled or refused. `relatedObject` is the object the
		data was dropped on or, without a drop, the last one the pointer was over.
		It is `null` where another application took the data.
	**/
	public static inline var NATIVE_DRAG_COMPLETE:EventType<NativeDragEvent> = "nativeDragComplete";

	/**
		`NativeDragEvent.NATIVE_DRAG_DROP` defines the value of the `type`
		property of a `nativeDragDrop` event object, which the object that
		accepted the drop dispatches as the user releases the mouse button over
		it. Read the data of the drag from `clipboard` in a listener of this
		event.
	**/
	public static inline var NATIVE_DRAG_DROP:EventType<NativeDragEvent> = "nativeDragDrop";

	/**
		`NativeDragEvent.NATIVE_DRAG_ENTER` defines the value of the `type`
		property of a `nativeDragEnter` event object, which an object dispatches
		as a drag comes over it. Call `NativeDragManager.acceptDragDrop()` in a
		listener of this event, or of `nativeDragOver`, to accept the drop.
	**/
	public static inline var NATIVE_DRAG_ENTER:EventType<NativeDragEvent> = "nativeDragEnter";

	/**
		`NativeDragEvent.NATIVE_DRAG_EXIT` defines the value of the `type`
		property of a `nativeDragExit` event object, which an object dispatches as
		a drag leaves it. The objects the dropped-on object is in dispatch it as
		well, once the data has been dropped. Where the drag left the window or
		was canceled, the position on the stage is -1, 0.
	**/
	public static inline var NATIVE_DRAG_EXIT:EventType<NativeDragEvent> = "nativeDragExit";

	/**
		`NativeDragEvent.NATIVE_DRAG_OVER` defines the value of the `type`
		property of a `nativeDragOver` event object, which an object dispatches
		repeatedly while a drag stays over it.
	**/
	public static inline var NATIVE_DRAG_OVER:EventType<NativeDragEvent> = "nativeDragOver";

	/**
		`NativeDragEvent.NATIVE_DRAG_START` defines the value of the `type`
		property of a `nativeDragStart` event object, which the drag initiator
		dispatches as the drag begins.
	**/
	public static inline var NATIVE_DRAG_START:EventType<NativeDragEvent> = "nativeDragStart";

	/**
		`NativeDragEvent.NATIVE_DRAG_UPDATE` defines the value of the `type`
		property of a `nativeDragUpdate` event object, which the drag initiator
		dispatches repeatedly while the drag goes on. `relatedObject` is the
		object under the pointer.
	**/
	public static inline var NATIVE_DRAG_UPDATE:EventType<NativeDragEvent> = "nativeDragUpdate";

	/**
		The NativeDragOptions object that tells which actions the source of the
		drag allows.
	**/
	public var allowedActions:NativeDragOptions;

	/**
		The Clipboard object with the data of the drag.

		For the drag initiator it is the object `NativeDragManager.doDrag()` was
		given. For the objects under the pointer it is another one with the same
		data.
	**/
	public var clipboard:Clipboard;

	/**
		The action of the drop. Set `NativeDragManager.dropAction` to change it;
		changing the property of the event has no effect.
	**/
	public var dropAction:NativeDragActions;

	/**
		Creates an Event object with information about native drag events. Such
		objects are passed as parameters to event listeners.

		@param type           The type of the event.
		@param bubbles        Determines whether the Event object participates in
							  the bubbling phase of the event flow.
		@param cancelable     Determines whether the Event object can be canceled.
		@param localX         The horizontal position of the event in the
							  coordinates of the object that dispatches it.
		@param localY         The vertical position of the event in the
							  coordinates of the object that dispatches it.
		@param relatedObject  The other object the event concerns: the drag
							  initiator for the events of the objects under the
							  pointer, and the object under the pointer for those
							  of the drag initiator.
		@param clipboard      The Clipboard object with the data of the drag.
		@param allowedActions The actions the source of the drag allows.
		@param dropAction     The action of the drop.
		@param controlKey     Whether the Control key is down.
		@param altKey         Whether the Alt key is down.
		@param shiftKey       Whether the Shift key is down.
		@param commandKey     Whether the Command key is down.
	**/
	public function new(type:String, bubbles:Bool = false, cancelable:Bool = true, ?localX:Null<Float>, ?localY:Null<Float>,
			relatedObject:InteractiveObject = null, clipboard:Clipboard = null, allowedActions:NativeDragOptions = null, dropAction:NativeDragActions = null,
			controlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false, commandKey:Bool = false)
	{
		super(type, bubbles, cancelable, localX == null ? Math.NaN : localX, localY == null ? Math.NaN : localY, relatedObject, false, altKey, shiftKey, false,
			0, commandKey, controlKey);

		this.allowedActions = allowedActions;
		this.clipboard = clipboard;
		this.dropAction = dropAction;
	}

	public override function clone():NativeDragEvent
	{
		var event = new NativeDragEvent(type, bubbles, cancelable, localX, localY, relatedObject, clipboard, allowedActions, dropAction, controlKey, altKey,
			shiftKey, commandKey);
		event.buttonDown = buttonDown;
		event.ctrlKey = ctrlKey;
		event.target = target;
		event.currentTarget = currentTarget;
		event.eventPhase = eventPhase;
		return event;
	}

	public override function toString():String
	{
		return __formatToString("NativeDragEvent", [
			"type", "bubbles", "cancelable", "localX", "localY", "stageX", "stageY", "relatedObject", "clipboard", "allowedActions", "dropAction",
			"controlKey", "altKey", "shiftKey", "commandKey"
		]);
	}
}
#else
#if air
typedef NativeDragEvent = flash.events.NativeDragEvent;
#end
#end

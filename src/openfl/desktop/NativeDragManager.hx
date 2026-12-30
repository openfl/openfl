package openfl.desktop;

#if (!flash && (!flash_doc_gen || air_doc_gen))
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.Stage;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.events.EventType;
import openfl.events.MouseEvent;
import openfl.events.NativeDragEvent;
import openfl.geom.Point;
#if lime
import lime.app.Application;
#end
#if (lime >= "8.4.0")
import lime.system.ClipboardFormat;
import lime.ui.DragData;
import lime.ui.DropAction;
import openfl.display.Window;
#end

/**
	The NativeDragManager class coordinates drag-and-drop operations: within the
	application, from it to others, and from others to it.

	**To let the user drag data out of an object**, call `doDrag()` in a listener
	of that object's `mouseDown` or `mouseMove` event, with a new Clipboard object
	that holds the data. The object is the drag initiator, and dispatches the
	`nativeDragStart`, `nativeDragUpdate` and `nativeDragComplete` events.

	**To let the user drop data on an object**, listen to its `nativeDragEnter`
	event, look in the event's `clipboard` for a format the object can use, and
	call `acceptDragDrop()`. Once the user releases the mouse button over the
	object, it dispatches `nativeDragDrop`, and the data can be read from that
	event's `clipboard`. Set `dropAction` to one of the actions the event's
	`allowedActions` allow to tell the source what becomes of its data. Unless it
	is set, it is the first of copy, move and link that is allowed.

	The methods and properties are static, and there are no NativeDragManager
	objects.

	_OpenFL target support:_ Requires Lime 8.4 or newer, and works on Windows,
	macOS, Linux with X11, and HTML5; `isSupported` tells. Other applications see
	the standard formats of the dragged data, as `ClipboardFormats` describes. On
	HTML5, call `doDrag()` in a listener of the `mouseDown` event, as the browser
	starts the drag itself; other applications take text, HTML and URLs from a
	page, and what they drag in can be read once it is dropped.

	Once a listener for one of the events of a drop target is added, the
	application's windows take drops in place of Lime's `Window.onDropFile`, which
	from then on is only dispatched for drops that are accepted.

	@see `openfl.events.NativeDragEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.desktop.Clipboard)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Stage)
@:access(openfl.events.MouseEvent)
class NativeDragManager
{
	/**
		The object that was given to the `doDrag()` call which began the drag, or
		`null` where no drag of this application goes on.
	**/
	public static var dragInitiator(get, never):InteractiveObject;

	/**
		The action of the drop, one of the constants of NativeDragActions.

		Set it in a listener of `nativeDragEnter`, `nativeDragOver` or
		`nativeDragDrop`. An action the source does not allow refuses the drop. It
		cannot be set while no drag is over a window of this application, and is
		`NativeDragActions.NONE` then.
	**/
	public static var dropAction(get, set):NativeDragActions;

	/**
		Whether a drag operation goes on.
	**/
	public static var isDragging(get, never):Bool;

	/**
		Whether drag-and-drop operations are supported.
	**/
	public static var isSupported(get, never):Bool;

	@:noCompletion private static var __dragInitiator:InteractiveObject;
	@:noCompletion private static var __dropAction:NativeDragActions = NONE;

	// The drag that doDrag() asked for
	@:noCompletion private static var __clipboard:Clipboard;

	// Whether it has nothing for another application
	@:noCompletion private static var __isPrivate:Bool = false;
	@:noCompletion private static var __dragImage:BitmapData;
	@:noCompletion private static var __dragOffset:Point;
	@:noCompletion private static var __options:NativeDragOptions;
	@:noCompletion private static var __pending:Bool = false;

	// Whether an object listens to the events of a drop, so that windows take drops
	@:noCompletion private static var __listening:Bool = false;

	// The drag over a window of this application, its own or another's
	@:noCompletion private static var __acceptedBy:InteractiveObject;
	@:noCompletion private static var __droppedOn:InteractiveObject;
	@:noCompletion private static var __overActions:NativeDragOptions;
	@:noCompletion private static var __overClipboard:Clipboard;
	@:noCompletion private static var __overStack:Array<DisplayObject>;
	@:noCompletion private static var __overStage:Stage;
	@:noCompletion private static var __stagePoint:Point = new Point();
	@:noCompletion private static var __under:InteractiveObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(NativeDragManager, {
			"dragInitiator": {get: function() return NativeDragManager.get_dragInitiator()},
			"dropAction": {get: function() return NativeDragManager.get_dropAction(), set: function(value) return NativeDragManager.set_dropAction(value)},
			"isDragging": {get: function() return NativeDragManager.get_isDragging()},
			"isSupported": {get: function() return NativeDragManager.get_isSupported()}
		});
	}
	#end

	@:noCompletion private function new()
	{
		throw new ArgumentError("Error #2012: NativeDragManager$ class cannot be instantiated.", 2012);
	}

	/**
		Accepts a drop on `target`, so that it is `target` that dispatches
		`nativeDragDrop` if the user releases the mouse button now.

		Call it in a listener of `nativeDragEnter` or `nativeDragOver`. It has no
		effect while no drag is over a window of this application. What was
		accepted holds until the drag leaves `target`.

		@param target The object to drop on.
		@throws TypeError `target` is `null`.
	**/
	public static function acceptDragDrop(target:InteractiveObject):Void
	{
		if (target == null)
		{
			throw new TypeError("Error #2007: Parameter target must be non-null.", 2007);
		}

		if (__overStage != null) __acceptedBy = target;
	}

	/**
		Begins a drag-and-drop operation, which lasts until the user releases the
		mouse button.

		Call it in a listener of a `mouseDown` or `mouseMove` event, while the
		button is down. The drag begins after the listener has returned. While
		another drag of this application goes on, the call has no effect.

		@param dragInitiator  The object the drag begins at, which dispatches the
							  events that tell how it goes.
		@param clipboard      A new Clipboard object with the data to drag. The
							  general clipboard cannot be dragged.
		@param dragImage      What follows the pointer during the drag.
		@param offset         Where the top left corner of `dragImage` is as seen
							  from the pointer. Negative values move the image
							  left and up.
		@param allowedActions The actions a drop target may choose from, all of
							  them if `null`.
		@throws ArgumentError `clipboard` is `Clipboard.generalClipboard`.
		@throws TypeError     `clipboard` is `null`.
	**/
	public static function doDrag(dragInitiator:InteractiveObject, clipboard:Clipboard, dragImage:BitmapData = null, offset:Point = null,
			allowedActions:NativeDragOptions = null):Void
	{
		if (clipboard == null)
		{
			throw new TypeError("Error #2007: Parameter clipboard must be non-null.", 2007);
		}

		if (clipboard.__systemClipboard)
		{
			throw new ArgumentError("Error #3208: Attempt to access invalid clipboard.", 3208);
		}

		if (!isSupported || __clipboard != null) return;

		__clipboard = clipboard;
		__dragInitiator = dragInitiator;
		__dragImage = dragImage;
		__dragOffset = offset;
		__options = allowedActions != null ? allowedActions : new NativeDragOptions();
		__pending = true;
		__under = dragInitiator;

		#if (lime >= "8.4.0")
		// The stage begins it once it has dispatched the mouse event. Where doDrag() was called for anything else, the
		// next update does
		if (Application.current != null) Application.current.onUpdate.add(__onUpdate);
		#end
	}

	// Called by objects as a listener for an event of a drop is added
	@:noCompletion private static function __listen():Void
	{
		#if (lime >= "8.4.0")
		__listening = true;

		if (Application.current == null) return;

		for (window in Application.current.windows)
		{
			if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (window, Window)) window.dropTarget = true;
		}
		#end
	}

	#if (lime >= "8.4.0")
	// The system runs the drag before this returns on Windows, and dispatches its events meanwhile
	@:noCompletion private static function __begin():Void
	{
		if (!__pending) return;
		__pending = false;

		var application = Application.current;
		if (application != null) application.onUpdate.remove(__onUpdate);

		var stage = __dragInitiator != null ? __dragInitiator.stage : null;
		if (stage == null && application != null && application.window != null) stage = application.window.stage;
		if (stage != null) __stagePoint.setTo(stage.__mouseX, stage.__mouseY);

		var event = __dispatch(NativeDragEvent.NATIVE_DRAG_START, __dragInitiator, __dragInitiator, NONE);

		if (stage == null || stage.window == null || (event != null && event.isDefaultPrevented()))
		{
			__complete(stage, DropAction.NONE);
			return;
		}

		var x = __dragOffset != null ? -Std.int(__dragOffset.x) : 0;
		var y = __dragOffset != null ? -Std.int(__dragOffset.y) : 0;

		var data = __clipboard.__toDragData();

		// No system starts a drag without data that it knows. The listeners do not see the text, as they get the clipboard
		__isPrivate = data == null && __clipboard.formats.length > 0;
		if (data == null) data = new DragData();
		if (__isPrivate) data.setData(ClipboardFormat.TEXT, "");

		__startDrag(stage, data, x, y, __getDropActions(__options)).onComplete(__complete.bind(stage));
	}

	// Replaced by the tests, as only a user can drag
	@:noCompletion private static dynamic function __startDrag(stage:Stage, data:DragData, x:Int, y:Int, actions:DropAction):lime.app.Future<DropAction>
	{
		return stage.window.doDragDrop(data, __dragImage != null ? __dragImage.image : null, x, y, actions);
	}

	@:noCompletion private static function __onUpdate(deltaTime:Int):Void
	{
		__begin();
	}

	@:noCompletion private static function __complete(stage:Stage, action:DropAction):Void
	{
		// What took the empty text of a private drag has nothing of what was dragged
		if (__isPrivate && __droppedOn == null) action = DropAction.NONE;
		__isPrivate = false;

		// Without a drop here, another application took the data, or nothing did, at what the pointer was last over
		var relatedObject = __droppedOn != null ? __droppedOn : action == DropAction.NONE ? __under : null;
		__dispatch(NativeDragEvent.NATIVE_DRAG_COMPLETE, __dragInitiator, relatedObject, __toNativeDragActions(action));

		__clipboard = null;
		__dragImage = null;
		__dragInitiator = null;
		__dragOffset = null;
		__droppedOn = null;
		__options = null;
		__under = null;

		#if !(js && html5)
		// The system took the release of the button for the drag, but it ends the press for the application too
		if (stage != null && MouseEvent.__buttonDown)
		{
			stage.__onMouse(MouseEvent.MOUSE_UP, stage.__untransformedMouseX, stage.__untransformedMouseY, 0);
		}
		#end
	}

	@:noCompletion private static function __onDragEnter(stage:Stage, data:DragData, x:Float, y:Float):Void
	{
		if (__clipboard != null)
		{
			__overClipboard = __clipboard.__copy();
			__overActions = __options;
		}
		else
		{
			__overClipboard = Clipboard.__fromDragData(data);
			__overActions = new NativeDragOptions();
			__overActions.allowCopy = (data.allowedActions : Int) & (DropAction.COPY : Int) != 0;
			__overActions.allowMove = (data.allowedActions : Int) & (DropAction.MOVE : Int) != 0;
			__overActions.allowLink = (data.allowedActions : Int) & (DropAction.LINK : Int) != 0;
		}

		__acceptedBy = null;
		__dropAction = __getDefaultAction();
		__overStack = [];
		__overStage = stage;
		__onDragOver(stage, x, y);
	}

	@:noCompletion private static function __onDragOver(stage:Stage, x:Float, y:Float):Void
	{
		if (__overStage != stage) return;

		var stack = stage.__getStackUnderPoint(x, y, __stagePoint);
		var previous = __overStack;
		__overStack = stack;

		if (__clipboard != null)
		{
			__under = cast stack[stack.length - 1];
			__dispatch(NativeDragEvent.NATIVE_DRAG_UPDATE, __dragInitiator, __under, NONE);
		}

		__exit(previous, stack);

		// In AIR's order: the drag is only over an object from the next time on
		for (i in 0...stack.length)
		{
			if (previous.indexOf(stack[i]) == -1) __dispatchOver(NativeDragEvent.NATIVE_DRAG_ENTER, stack, i);
		}

		for (i in 0...stack.length)
		{
			if (previous.indexOf(stack[i]) > -1) __dispatchOver(NativeDragEvent.NATIVE_DRAG_OVER, stack, i);
		}

		__updateWindow(stage);

		// What the pointer is over changes during a drag too
		stage.__onMouse(null, x, y, 0);
	}

	@:noCompletion private static function __onDragLeave(stage:Stage):Void
	{
		if (__overStage != stage) return;

		// There is no position outside of the window, but the drag initiator goes on with the last one
		var x = __stagePoint.x;
		var y = __stagePoint.y;
		__stagePoint.setTo(-1, 0);
		__exit(__overStack, []);
		__stagePoint.setTo(x, y);
		__endOver(stage);
	}

	@:noCompletion private static function __onDrop(stage:Stage, data:DragData):Void
	{
		if (__acceptedBy == null)
		{
			__onDragLeave(stage);
			return;
		}

		// Lime lends the data again for the drop, and some of it can only be read now
		if (__clipboard == null) __overClipboard = Clipboard.__fromDragData(data);

		var target = __acceptedBy;
		__droppedOn = target;
		__dispatch(NativeDragEvent.NATIVE_DRAG_DROP, target, __dragInitiator, __dropAction);

		// The source hears of the action once this returns
		__updateWindow(stage);

		var stack = __overStack;
		var i = stack.length;

		while (--i >= 0)
		{
			if (stack[i] != target) __dispatchOver(NativeDragEvent.NATIVE_DRAG_EXIT, stack, i);
		}

		var action = stage.window.dropAction;
		__endOver(stage);
		stage.window.dropAction = action;

		// Only a drag of this application completes here, and tells its initiator of the target
		if (__clipboard == null) __droppedOn = null;
	}

	@:noCompletion private static function __endOver(stage:Stage):Void
	{
		__acceptedBy = null;
		__dropAction = NONE;
		__overActions = null;
		__overClipboard = null;
		__overStack = null;
		__overStage = null;
		stage.window.dropAction = DropAction.NONE;
	}

	// Tells the objects the drag has left, the innermost first
	@:noCompletion private static function __exit(previous:Array<DisplayObject>, stack:Array<DisplayObject>):Void
	{
		var i = previous.length;

		while (--i >= 0)
		{
			if (stack.indexOf(previous[i]) > -1) continue;
			__dispatchOver(NativeDragEvent.NATIVE_DRAG_EXIT, previous, i);

			if (previous[i] == __acceptedBy)
			{
				__acceptedBy = null;
				__dropAction = __getDefaultAction();
			}
		}
	}

	// Lets the window take the drop, or refuse it
	@:noCompletion private static function __updateWindow(stage:Stage):Void
	{
		var action:Int = DropAction.NONE;

		if (__acceptedBy != null)
		{
			action = switch (__dropAction)
			{
				case COPY: DropAction.COPY;
				case MOVE: DropAction.MOVE;
				case LINK: DropAction.LINK;
				default: DropAction.NONE;
			}
		}

		stage.window.dropAction = action & (__getDropActions(__overActions) : Int);
	}

	@:noCompletion private static function __dispatchOver(type:EventType<NativeDragEvent>, stack:Array<DisplayObject>, index:Int):Void
	{
		__dispatch(type, cast stack[index], __dragInitiator, __dropAction);
	}

	@:noCompletion private static function __dispatch(type:EventType<NativeDragEvent>, target:InteractiveObject, relatedObject:InteractiveObject,
			action:NativeDragActions):NativeDragEvent
	{
		if (target == null) return null;

		var own = type == NativeDragEvent.NATIVE_DRAG_START || type == NativeDragEvent.NATIVE_DRAG_UPDATE || type == NativeDragEvent.NATIVE_DRAG_COMPLETE;
		var local = target.globalToLocal(__stagePoint);
		var event = new NativeDragEvent(type, true, true, local.x, local.y, relatedObject, own ? __clipboard : __overClipboard,
			own ? __options : __overActions, action, MouseEvent.__controlKey, MouseEvent.__altKey, MouseEvent.__shiftKey, MouseEvent.__commandKey);
		event.buttonDown = type != NativeDragEvent.NATIVE_DRAG_COMPLETE;
		event.ctrlKey = MouseEvent.__ctrlKey;
		event.stageX = __stagePoint.x;
		event.stageY = __stagePoint.y;
		event.target = target;

		if (target.stage != null)
		{
			var stack:Array<DisplayObject> = [];
			target.__getInteractive(stack);
			stack.reverse();
			target.stage.__dispatchStack(event, stack);
		}
		else
		{
			target.__dispatchWithCapture(event);
		}

		return event;
	}

	@:noCompletion private static function __getDefaultAction():NativeDragActions
	{
		return __overActions.allowCopy ? COPY : __overActions.allowMove ? MOVE : __overActions.allowLink ? LINK : NONE;
	}

	@:noCompletion private static function __getDropActions(options:NativeDragOptions):DropAction
	{
		var actions:Int = DropAction.NONE;
		if (options.allowCopy) actions |= DropAction.COPY;
		if (options.allowMove) actions |= DropAction.MOVE;
		if (options.allowLink) actions |= DropAction.LINK;
		return actions;
	}

	@:noCompletion private static function __toNativeDragActions(action:DropAction):NativeDragActions
	{
		return switch (action)
		{
			case DropAction.COPY: COPY;
			case DropAction.MOVE: MOVE;
			case DropAction.LINK: LINK;
			default: NONE;
		}
	}
	#end

	// Get & Set Methods
	@:noCompletion private static function get_dragInitiator():InteractiveObject
	{
		return __dragInitiator;
	}

	@:noCompletion private static function get_dropAction():NativeDragActions
	{
		return __dropAction;
	}

	@:noCompletion private static function set_dropAction(value:NativeDragActions):NativeDragActions
	{
		if (__overStage != null) __dropAction = value;
		return __dropAction;
	}

	@:noCompletion private static function get_isDragging():Bool
	{
		return __clipboard != null || __overStage != null;
	}

	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return DragData.isSupported;
		#else
		return false;
		#end
	}
}
#else
#if air
typedef NativeDragManager = flash.desktop.NativeDragManager;
#end
#end

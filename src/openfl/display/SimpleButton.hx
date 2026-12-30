package openfl.display;

#if !flash
import openfl.errors.TypeError;
import openfl.events.Event;
import openfl.events.EventPhase;
import openfl.events.MouseEvent;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.media.SoundTransform;
import openfl.ui.MouseCursor;
import openfl.Vector;

/**
	The SimpleButton class lets you control all instances of button symbols in
	a SWF file.

	In Flash Professional, you can give a button an instance name in the
	Property inspector. SimpleButton instance names are displayed in the Movie
	Explorer and in the Insert Target Path dialog box in the Actions panel.
	After you create an instance of a button in Flash Professional, you can use
	the methods and properties of the SimpleButton class to manipulate buttons
	with Haxe.

	In Haxe, you use the `new SimpleButton()` constructor to create a
	SimpleButton instance.

	The SimpleButton class inherits from the InteractiveObject class.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObjectContainer)
@:access(openfl.display.MovieClip)
@:access(openfl.display.Stage)
@:access(openfl.events.Event)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Rectangle)
@:autoBuild(openfl.utils._internal.AssetsMacro.initBinding())
class SimpleButton extends InteractiveObject
{
	/**
		Specifies a display object that is used as the visual object for the
		button "Down" state  - the state that the button is in when the user
		selects the `hitTestState` object.
	**/
	public var downState(get, set):DisplayObject;

	/**
		A Boolean value that specifies whether a button is enabled. When a button
		is disabled (the enabled property is set to `false`), the
		button is visible but cannot be clicked. The default value is
		`true`. This property is useful if you want to disable part of
		your navigation; for example, you might want to disable a button in the
		currently displayed page so that it can't be clicked and the page cannot
		be reloaded.

		**Note:** To prevent mouseClicks on a button, set both the
		`enabled` and `mouseEnabled` properties to
		`false`.
	**/
	public var enabled:Bool;

	/**
		Specifies a display object that is used as the hit testing object for the
		button. For a basic button, set the `hitTestState` property to
		the same display object as the `overState` property. If you do
		not set the `hitTestState` property, the SimpleButton is
		inactive — it does not respond to user input events.
	**/
	public var hitTestState(get, set):DisplayObject;

	/**
		Specifies a display object that is used as the visual object for the
		button over state — the state that the button is in when the pointer is
		positioned over the button.
	**/
	public var overState(get, set):DisplayObject;

	/**
		The SoundTransform object assigned to this button. A SoundTransform object
		includes properties for setting volume, panning, left speaker assignment,
		and right speaker assignment. This SoundTransform object applies to all
		states of the button. This SoundTransform object affects only embedded
		sounds.
	**/
	public var soundTransform(get, set):SoundTransform;

	/**
		Indicates whether other display objects that are SimpleButton or MovieClip
		objects can receive user input release events. The
		`trackAsMenu` property lets you create menus. You can set the
		`trackAsMenu` property on any SimpleButton or MovieClip object.
		If the `trackAsMenu` property does not exist, the default
		behavior is `false`.

		You can change the `trackAsMenu` property at any time; the
		modified button immediately takes on the new behavior.
	**/
	public var trackAsMenu:Bool;

	/**
		Specifies a display object that is used as the visual object for the
		button up state — the state that the button is in when the pointer is
		not positioned over the button.
	**/
	public var upState(get, set):DisplayObject;

	/**
		A Boolean value that, when set to `true`, indicates whether the
		hand cursor is shown when the pointer rolls over a button. If this
		property is set to `false`, the arrow pointer cursor is
		displayed instead. The default is `true`.

		You can change the `useHandCursor` property at any time; the
		modified button immediately uses the new cursor behavior.
	**/
	public var useHandCursor:Bool;

	@:noCompletion private static inline var DOWN:Int = 2;
	@:noCompletion private static inline var OVER:Int = 1;
	@:noCompletion private static inline var UP:Int = 0;

	@:noCompletion private static var __constructor:SimpleButton->Void;

	@:noCompletion private var __currentState(default, set):DisplayObject;
	@:noCompletion private var __downState:DisplayObject;
	@:noCompletion private var __hitTestState:DisplayObject;
	@:noCompletion private var __ignoreEvent:Bool;
	@:noCompletion private var __overState:DisplayObject;
	@:noCompletion private var __previousStates:Vector<DisplayObject>;
	@:noCompletion private var __shownState:Int;
	@:noCompletion private var __soundTransform:SoundTransform;
	@:noCompletion private var __upState:DisplayObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(SimpleButton.prototype, {
			"downState": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_downState (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_downState (v); }")
			},
			"hitTestState": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_hitTestState (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_hitTestState (v); }")
			},
			"overState": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_overState (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_overState (v); }")
			},
			"soundTransform": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_soundTransform (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_soundTransform (v); }")
			},
			"upState": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_upState (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_upState (v); }")
			},
		});
	}
	#end

	/**
		Creates a new SimpleButton instance. Any or all of the display objects
		that represent the various button states can be set as parameters in the
		constructor.

		@param upState      The initial value for the SimpleButton up state.
		@param overState    The initial value for the SimpleButton over state.
		@param downState    The initial value for the SimpleButton down state.
		@param hitTestState The initial value for the SimpleButton hitTest state.
	**/
	public function new(upState:DisplayObject = null, overState:DisplayObject = null, downState:DisplayObject = null, hitTestState:DisplayObject = null)
	{
		super();

		__drawableType = SIMPLE_BUTTON;
		enabled = true;
		trackAsMenu = false;
		useHandCursor = true;

		__upState = (upState != null) ? upState : new DisplayObject();
		__overState = overState;
		__downState = downState;
		this.hitTestState = (hitTestState != null) ? hitTestState : new DisplayObject();

		addEventListener(MouseEvent.MOUSE_DOWN, __this_onMouseDown);
		addEventListener(MouseEvent.MOUSE_OUT, __this_onMouseOut);
		addEventListener(MouseEvent.MOUSE_OVER, __this_onMouseOver);
		addEventListener(MouseEvent.MOUSE_UP, __this_onMouseUp);

		__tabEnabled = true;
		__shownState = UP;
		__currentState = __upState;

		if (__constructor != null)
		{
			var method = __constructor;
			__constructor = null;

			method(this);
		}
	}

	@:noCompletion private override function __dispatchChildren(event:Event):Void
	{
		if (__currentState != null)
		{
			__dispatchToState(__currentState, event);
		}
	}

	@:noCompletion private override function __enterFrame(deltaTime:Int):Void
	{
		// As in Flash, the states that aren't shown play too
		if (__isState(__upState)) __upState.__enterFrame(deltaTime);
		if (__overState != __upState && __isState(__overState)) __overState.__enterFrame(deltaTime);
		if (__downState != __upState && __downState != __overState && __isState(__downState)) __downState.__enterFrame(deltaTime);
		if (__hitTestState != __upState && __hitTestState != __overState && __hitTestState != __downState && __isState(__hitTestState))
		{
			__hitTestState.__enterFrame(deltaTime);
		}
	}

	// One that has been added to a container plays there
	@:noCompletion private inline function __isState(state:DisplayObject):Bool
	{
		return state != null && state.parent == null;
	}

	@:noCompletion private override function __getBounds(rect:Rectangle, matrix:Matrix):Void
	{
		super.__getBounds(rect, matrix);

		if (__currentState == null) return;

		var childWorldTransform = Matrix.__pool.get();

		DisplayObject.__calculateAbsoluteTransform(__currentState.__transform, matrix, childWorldTransform);

		__currentState.__getShownBounds(rect, childWorldTransform);

		Matrix.__pool.release(childWorldTransform);
	}

	@:noCompletion private override function __getFilterBounds(rect:Rectangle, matrix:Matrix):Void
	{
		__getRenderBounds(rect, matrix);

		if (__scrollRect == null && __currentState != null)
		{
			var stateTransform = Matrix.__pool.get();
			var stateRect = Rectangle.__pool.get();

			DisplayObject.__calculateAbsoluteTransform(__currentState.__transform, matrix, stateTransform);
			__currentState.__getFilterBounds(stateRect, stateTransform);
			rect.__expand(stateRect.x, stateRect.y, stateRect.width, stateRect.height);

			Rectangle.__pool.release(stateRect);
			Matrix.__pool.release(stateTransform);
		}

		__addFilterReach(rect);
	}

	@:noCompletion private override function __getRenderBounds(rect:Rectangle, matrix:Matrix):Void
	{
		if (__scrollRect != null)
		{
			super.__getRenderBounds(rect, matrix);
			return;
		}
		else
		{
			super.__getBounds(rect, matrix);
		}

		if (__currentState == null)
		{
			return;
		}

		var childWorldTransform = Matrix.__pool.get();

		DisplayObject.__calculateAbsoluteTransform(__currentState.__transform, matrix, childWorldTransform);

		__currentState.__getRenderBounds(rect, childWorldTransform);

		Matrix.__pool.release(childWorldTransform);
	}

	@:noCompletion private override function __getCursor():MouseCursor
	{
		return (useHandCursor && !__ignoreEvent && enabled) ? BUTTON : null;
	}

	@:noCompletion private override function __hitTest(x:Float, y:Float, shapeFlag:Bool, stack:Array<DisplayObject>, interactiveOnly:Bool,
			hitObject:DisplayObject):Bool
	{
		if (hitObject.__isHiddenFromHitTest() || __isMask) return false;
		if (mask != null && !mask.__hitTestMask(x, y)) return false;
		if (__isClippedAt(x, y)) return false;

		if (interactiveOnly && stack != null)
		{
			if (mouseEnabled && hitTestState != null && hitTestState.__hitTest(x, y, shapeFlag, null, false, hitObject))
			{
				stack.push(hitObject);
				return true;
			}

			stack = null;
		}

		// What the button shows counts for all but the mouse, and covers what is below it
		return __currentState != null && __currentState.__hitTest(x, y, shapeFlag, stack, false, __currentState);
	}

	@:noCompletion private override function __hitTestMask(x:Float, y:Float):Bool
	{
		var hitTest = false;

		if (__currentState != null && __currentState.__hitTestMask(x, y))
		{
			hitTest = true;
		}

		return hitTest;
	}

	@:noCompletion private override function __setStageReference(stage:Stage):Void
	{
		super.__setStageReference(stage);

		// The states that aren't shown are not on the stage, and neither is the one that is only hit
		if (__currentState != null)
		{
			__currentState.__setStageReference(stage);
		}
	}

	@:noCompletion private override function __setTransformDirty():Void
	{
		super.__setTransformDirty();

		if (__currentState != null)
		{
			__currentState.__setTransformDirty();
		}

		if (hitTestState != null && hitTestState != __currentState)
		{
			hitTestState.__setTransformDirty();
		}
	}

	@:noCompletion private override function __update(transformOnly:Bool, updateChildren:Bool):Void
	{
		super.__update(transformOnly, updateChildren);

		if (updateChildren)
		{
			if (__currentState != null)
			{
				__currentState.__update(transformOnly, true);
			}

			if (hitTestState != null && hitTestState != __currentState)
			{
				hitTestState.__update(transformOnly, true);
			}
		}
	}

	@:noCompletion private override function __updateTransforms(overrideTransform:Matrix = null):Void
	{
		super.__updateTransforms(overrideTransform);

		if (__currentState != null)
		{
			__currentState.__updateTransforms();
		}

		if (hitTestState != null && hitTestState != __currentState)
		{
			hitTestState.__updateTransforms();
		}
	}

	// Getters & Setters
	@:noCompletion private function get_downState():DisplayObject
	{
		return __downState;
	}

	@:noCompletion private function set_downState(downState:DisplayObject):DisplayObject
	{
		__downState = downState;
		if (__shownState == DOWN) __currentState = downState;
		return downState;
	}

	@:noCompletion private function get_hitTestState():DisplayObject
	{
		return __hitTestState;
	}

	@:noCompletion private function set_hitTestState(hitTestState:DisplayObject):DisplayObject
	{
		if (__hitTestState != null && __hitTestState != hitTestState)
		{
			if (__hitTestState != downState && __hitTestState != upState && __hitTestState != overState)
			{
				__hitTestState.__renderParent = null;
			}
		}

		if (hitTestState != null)
		{
			hitTestState.__renderParent = this;
			hitTestState.__setRenderDirty();
		}

		return __hitTestState = hitTestState;
	}

	@:noCompletion private function get_overState():DisplayObject
	{
		return __overState;
	}

	@:noCompletion private function set_overState(overState:DisplayObject):DisplayObject
	{
		__overState = overState;
		if (__shownState == OVER) __currentState = __getShownState();
		return overState;
	}

	@:noCompletion private function get_soundTransform():SoundTransform
	{
		if (__soundTransform == null)
		{
			__soundTransform = new SoundTransform();
		}

		return new SoundTransform(__soundTransform.volume, __soundTransform.pan);
	}

	@:noCompletion private function set_soundTransform(value:SoundTransform):SoundTransform
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter sndTransform must be non-null.", 2007);
		}

		__soundTransform = new SoundTransform(value.volume, value.pan);
		return value;
	}

	@:noCompletion private function get_upState():DisplayObject
	{
		return __upState;
	}

	@:noCompletion private function set_upState(upState:DisplayObject):DisplayObject
	{
		__upState = upState;
		if (__shownState == UP || (__shownState == OVER && __overState == null)) __currentState = upState;
		return upState;
	}

	@:noCompletion private function set___currentState(value:DisplayObject):DisplayObject
	{
		#if (js && html5)
		if (DisplayObject.__supportDOM && __previousStates == null)
		{
			__previousStates = new Vector<DisplayObject>();
		}
		#end

		// As in Flash, one that is set again leaves and comes back
		var lastState = __currentState;
		__currentState = null;

		if (lastState != null)
		{
			__dispatchState(lastState, Event.REMOVED, true);

			if (stage != null)
			{
				__dispatchState(lastState, Event.REMOVED_FROM_STAGE, false);
				lastState.__setStageReference(null);
			}

			if (lastState != hitTestState)
			{
				lastState.__renderParent = null;
			}

			#if (js && html5)
			if (DisplayObject.__supportDOM && __previousStates.indexOf(lastState) == -1)
			{
				__previousStates.push(lastState);
			}
			#end

			__setRenderDirty();

			// A listener has made the button show something else
			if (__currentState != null) return __currentState;
		}

		if (value != null)
		{
			if (value.parent != null)
			{
				value.parent.__removeChild(value);
			}
			else
			{
				__releaseState(value);
			}

			#if (js && html5)
			if (DisplayObject.__supportDOM)
			{
				var index = __previousStates.indexOf(value);

				if (index > -1)
				{
					__previousStates.splice(index, 1);
				}
			}
			#end

			__currentState = value;
			value.__renderParent = this;

			var addedToStage = (stage != null && value.stage == null);

			if (addedToStage)
			{
				value.__setStageReference(stage);
			}

			value.__setTransformDirty();
			value.__setRenderDirty();
			__setRenderDirty();

			__dispatchState(value, Event.ADDED, true);

			if (addedToStage)
			{
				__dispatchState(value, Event.ADDED_TO_STAGE, false);

				// What comes to be shown starts from its first frame, even if a script had stopped it
				value.__restartMovieClips();
			}
		}

		return value;
	}

	// Tells a state that it comes or goes
	@:noCompletion private function __dispatchState(state:DisplayObject, type:String, bubbles:Bool):Void
	{
		#if openfl_pool_events
		var event = Event.__pool.get();
		event.type = type;
		event.bubbles = bubbles;
		#else
		var event = new Event(type, bubbles);
		#end

		__dispatchToState(state, event);

		#if openfl_pool_events
		Event.__pool.release(event);
		#end
	}

	// The button hears of it too, and all that it is in. A state has no parent that could pass the event on.
	@:noCompletion private function __dispatchToState(state:DisplayObject, event:Event):Void
	{
		var ancestors:Array<DisplayObject> = [];
		var ancestor:DisplayObject = this;

		while (ancestor != null)
		{
			ancestors.push(ancestor);
			ancestor = ancestor.parent;
		}

		event.target = state;
		event.eventPhase = EventPhase.CAPTURING_PHASE;
		var i = ancestors.length;

		while (--i >= 0 && !event.__isCanceled)
		{
			ancestors[i].__dispatch(event);
		}

		if (!event.__isCanceled)
		{
			event.eventPhase = EventPhase.AT_TARGET;
			state.__dispatch(event);
		}

		if (event.bubbles)
		{
			event.eventPhase = EventPhase.BUBBLING_PHASE;

			for (ancestor in ancestors)
			{
				if (event.__isCanceled) break;
				ancestor.__dispatch(event);
			}
		}
		else
		{
			state.__dispatchChildren(event);
		}
	}

	@:noCompletion private function __getShownState():DisplayObject
	{
		return switch (__shownState)
		{
			case DOWN: __downState;
			case OVER: __overState != null ? __overState : __upState;
			default: __upState;
		}
	}

	// A display object is shown in one place only. If another button shows this one, it leaves that button.
	@:noCompletion private static function __releaseState(object:DisplayObject):Void
	{
		if (object.__renderParent != null && object.__renderParent.__drawableType == SIMPLE_BUTTON)
		{
			var button:SimpleButton = cast object.__renderParent;

			if (button.__currentState == object)
			{
				button.__currentState = null;
				object.__renderParent = null;
			}
		}
	}

	// Shows the state that belongs to where the mouse is and to what it was pressed on, which is null if it isn't pressed.
	// The Stage does this before it tells anybody what the mouse did.
	@:noCompletion private function __updateState(isOver:Bool, pressed:InteractiveObject):Void
	{
		var isFollowed = pressed == null || pressed == this || trackAsMenu;
		var state = UP;

		if (enabled && isFollowed)
		{
			if (isOver)
			{
				state = pressed != null ? DOWN : OVER;
			}
			else if (pressed != null && !trackAsMenu)
			{
				state = OVER;
			}
		}

		__ignoreEvent = isOver && !isFollowed;

		if (state != __shownState)
		{
			__shownState = state;
			__currentState = __getShownState();
		}
	}

	// Event Handlers
	@:noCompletion private function __this_onMouseDown(event:MouseEvent):Void
	{
		__updateState(true, this);
	}

	@:noCompletion private function __this_onMouseOut(event:MouseEvent):Void
	{
		// A button that is taken off the stage under the mouse goes on showing the same
		if (stage != null)
		{
			__updateState(false, stage.__mouseDownLeft);
		}
	}

	@:noCompletion private function __this_onMouseOver(event:MouseEvent):Void
	{
		__updateState(true, stage != null ? stage.__mouseDownLeft : null);
	}

	@:noCompletion private function __this_onMouseUp(event:MouseEvent):Void
	{
		__updateState(true, null);
	}
}
#else
typedef SimpleButton = flash.display.SimpleButton;
typedef SimpleButton2 = flash.display.SimpleButton.SimpleButton2;
#end

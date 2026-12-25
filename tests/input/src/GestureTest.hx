package;

import lime.ui.Touch;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.GestureEvent;
import openfl.events.GesturePhase;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.events.TransformGestureEvent;
import openfl.geom.Matrix;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;
import openfl.utils._internal.TouchData;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// What the stage does with the touches of Lime. These run only where there is a stage, so in an application.
@:access(lime.app.Event)
@:access(openfl.display.DisplayObject)
@:access(openfl.display.Stage)
@:access(openfl.events.MouseEvent)
class GestureTest extends Test
{
	private static var TYPES:Array<String> = [
		GestureEvent.GESTURE_TWO_FINGER_TAP,
		TransformGestureEvent.GESTURE_PAN,
		TransformGestureEvent.GESTURE_ROTATE,
		TransformGestureEvent.GESTURE_SWIPE,
		TransformGestureEvent.GESTURE_ZOOM,
		TouchEvent.TOUCH_BEGIN,
		TouchEvent.TOUCH_END,
		TouchEvent.TOUCH_MOVE,
		TouchEvent.TOUCH_TAP
	];

	private var log:Array<String>;
	private var sprite:Sprite;
	private var stage:Stage;
	private var touches:Map<Int, Touch>;

	public function setup()
	{
		log = [];
		touches = new Map();
		stage = Lib.current == null ? null : Lib.current.stage;
		// Lime has a window also when the system gave it none, whose sizes can be anything then
		if (stage != null && !(isSize(stage.window.width) && isSize(stage.window.height) && isSize(stage.window.scale))) stage = null;
		if (stage == null) return;

		sprite = new Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 200, 200);
		sprite.x = 20;
		sprite.y = 10;
		stage.addChild(sprite);
		for (type in TYPES)
		{
			sprite.addEventListener(type, listener);
		}
		Multitouch.inputMode = MultitouchInputMode.GESTURE;
	}

	public function teardown()
	{
		if (stage == null) return;

		stage.removeChild(sprite);
		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		stage.__onLimeUpdate(0);
	}

	private function listener(event:Dynamic):Void
	{
		log.push(event.type + (event.phase == null ? "" : " " + event.phase));
	}

	private function takeLog():String
	{
		var result = log.join(", ");
		log = [];
		return result;
	}

	private static function isSize(value:Float):Bool
	{
		return value >= 1 && value < 100000;
	}

	private function noStage():Bool
	{
		if (stage != null) return false;
		Assert.pass("There is no stage");
		return true;
	}

	private function touch(kind:String, id:Int, x:Float, y:Float, time:Float):Void
	{
		var point = stage.__displayMatrix.transformPoint(new openfl.geom.Point(x, y));
		var window = stage.window;
		var touchX = point.x / window.scale / window.width;
		var touchY = point.y / window.scale / window.height;
		var touch = touches.get(id);
		if (touch == null)
		{
			touch = new Touch(touchX, touchY, id, 0, 0, 1, window.id);
			touches.set(id, touch);
		}
		touch.x = touchX;
		touch.y = touchY;

		var event = switch (kind)
		{
			case "start": Touch.onStart;
			case "move": Touch.onMove;
			case "end": Touch.onEnd;
			default: Touch.onCancel;
		}
		#if (lime >= "8.4.0")
		event.__dispatchWithTimestamp(Std.int(time), touch);
		#else
		event.dispatch(touch);
		#end
		if (kind == "end" || kind == "cancel") touches.remove(id);
	}

	private function update():Void
	{
		stage.__onLimeUpdate(16);
	}

	private function pan():Void
	{
		touch("start", 1, 60, 50, 1000);
		touch("start", 2, 160, 50, 1000);
		touch("move", 1, 60, 90, 1100);
		touch("move", 2, 160, 90, 1100);
		update();
	}

	public function test_rollOver()
	{
		if (noStage()) return;

		// the first touch comes from nowhere
		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		var events:Array<TouchEvent> = [];
		var listener = function(event:TouchEvent) events.push(event);
		sprite.addEventListener(TouchEvent.TOUCH_ROLL_OVER, listener);
		sprite.addEventListener(TouchEvent.TOUCH_ROLL_OUT, listener);

		touch("start", 1, 60, 50, 1000);
		Assert.equals(1, events.length);
		Assert.equals(TouchEvent.TOUCH_ROLL_OVER, events[0].type);
		Assert.equals(40.0, Math.round(events[0].localX));
		Assert.equals(40.0, Math.round(events[0].localY));
		touch("move", 1, 60, 300, 1100);
		Assert.equals(2, events.length);
		Assert.equals(TouchEvent.TOUCH_ROLL_OUT, events[1].type);
		touch("end", 1, 60, 300, 1200);
		Assert.equals(2, events.length);
	}

	public function test_pan()
	{
		if (noStage()) return;

		var events:Array<TransformGestureEvent> = [];
		var onStage = 0;
		var stageListener = function(event:TransformGestureEvent) onStage++;
		sprite.addEventListener(TransformGestureEvent.GESTURE_PAN, function(event:TransformGestureEvent)
		{
			events.push(event);
			if (events.length == 1)
			{
				Assert.equals(sprite, event.target);
				Assert.equals(90.0, event.localX);
				Assert.equals(80.0, event.localY);
				Assert.equals(110.0, event.stageX);
				Assert.equals(90.0, event.stageY);
				event.updateAfterEvent();
			}
		});
		stage.addEventListener(TransformGestureEvent.GESTURE_PAN, stageListener);

		pan();
		Assert.equals("gesturePan begin", takeLog());
		Assert.equals("begin", (events[0].phase : String));
		Assert.isTrue(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		Assert.equals(0.0, events[0].offsetX);
		Assert.equals(40.0, events[0].offsetY);
		Assert.equals(1.0, events[0].scaleX);
		Assert.equals(1.0, events[0].scaleY);
		Assert.equals(0.0, events[0].rotation);
		Assert.equals(1, onStage);

		// off the sprite, but it began there
		touch("move", 1, 360, 390, 1200);
		touch("move", 2, 460, 390, 1200);
		update();
		Assert.equals("gesturePan update", takeLog());
		Assert.equals(sprite, events[1].target);
		Assert.equals(390.0, events[1].localX);
		Assert.equals(300.0, events[1].offsetX);
		Assert.equals(300.0, events[1].offsetY);

		touch("end", 1, 360, 390, 1300);
		Assert.equals("gesturePan end", takeLog());
		Assert.equals(sprite, events[2].target);
		Assert.isNull(stage.__gestureTarget);
		touch("end", 2, 460, 390, 1300);
		Assert.equals("", takeLog());
		Assert.equals(3, onStage);

		stage.removeEventListener(TransformGestureEvent.GESTURE_PAN, stageListener);
	}

	public function test_zoom_rotate()
	{
		if (noStage()) return;

		var zoom:TransformGestureEvent = null;
		var rotate:TransformGestureEvent = null;
		sprite.addEventListener(TransformGestureEvent.GESTURE_ZOOM, function(event:TransformGestureEvent) if (zoom == null) zoom = event);
		sprite.addEventListener(TransformGestureEvent.GESTURE_ROTATE, function(event:TransformGestureEvent) if (rotate == null) rotate = event);
		touch("start", 1, 70, 100, 1000);
		touch("start", 2, 170, 100, 1000);
		touch("move", 1, 120, 0, 1100);
		// the sprite may leave the place in between, and both still go to it
		sprite.addEventListener(TransformGestureEvent.GESTURE_ZOOM, function(_) sprite.x = 500);
		touch("move", 2, 120, 200, 1100);
		update();
		Assert.equals("gestureZoom begin, gestureRotate begin", takeLog());
		Assert.equals(2.0, zoom.scaleX);
		Assert.equals(2.0, zoom.scaleY);
		Assert.equals(0.0, zoom.rotation);
		Assert.equals(0.0, zoom.velocity);
		Assert.floatEquals(90.0, rotate.rotation);
		Assert.equals(1.0, rotate.scaleX);
		touch("end", 1, 120, 0, 1200);
		Assert.equals("gestureZoom end, gestureRotate end", takeLog());
		touch("end", 2, 120, 200, 1200);
	}

	public function test_swipe()
	{
		if (noStage()) return;

		var swipe:TransformGestureEvent = null;
		sprite.addEventListener(TransformGestureEvent.GESTURE_SWIPE, function(event:TransformGestureEvent) swipe = event);
		// the first finger is the mouse, whose keys the event has
		MouseEvent.__altKey = true;
		MouseEvent.__shiftKey = true;
		touch("start", 1, 60, 50, 1000);
		touch("move", 1, 200, 50, 1050);
		update();
		touch("end", 1, 400, 50, 1100);
		MouseEvent.__altKey = false;
		MouseEvent.__shiftKey = false;
		Assert.equals("gestureSwipe all", takeLog());
		Assert.equals(1.0, swipe.offsetX);
		Assert.equals(0.0, swipe.offsetY);
		Assert.equals(40.0, swipe.localX);
		Assert.isTrue(swipe.altKey);
		Assert.isTrue(swipe.shiftKey);
		Assert.isFalse(swipe.ctrlKey);
		Assert.isFalse(swipe.commandKey);
		Assert.isFalse(swipe.controlKey);
		#if (lime >= "8.4.0")
		// the times are those of the touches
		Assert.floatEquals(3400.0, swipe.velocity);
		#end

		MouseEvent.__commandKey = true;
		MouseEvent.__controlKey = true;
		MouseEvent.__ctrlKey = true;
		touch("start", 1, 60, 50, 1000);
		touch("end", 1, 60, 250, 1100);
		MouseEvent.__commandKey = false;
		MouseEvent.__controlKey = false;
		MouseEvent.__ctrlKey = false;
		Assert.equals(1.0, swipe.offsetY);
		Assert.isFalse(swipe.altKey);
		Assert.isFalse(swipe.shiftKey);
		Assert.isTrue(swipe.ctrlKey);
		Assert.isTrue(swipe.commandKey);
		Assert.isTrue(swipe.controlKey);
	}

	public function test_twoFingerTap()
	{
		if (noStage()) return;

		var tap:GestureEvent = null;
		sprite.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, function(event:GestureEvent) tap = event);
		touch("start", 1, 60, 50, 1000);
		touch("start", 2, 160, 50, 1000);
		update();
		touch("end", 1, 60, 50, 1100);
		touch("end", 2, 160, 50, 1100);
		Assert.equals("gestureTwoFingerTap all", takeLog());
		Assert.isFalse((tap is TransformGestureEvent));
		Assert.equals(90.0, tap.localX);
		Assert.equals(40.0, tap.localY);
		Assert.isTrue(tap.bubbles);
		Assert.isFalse(tap.cancelable);
		Assert.isNull(stage.__gestureTarget);
	}

	public function test_target()
	{
		if (noStage()) return;

		// a Shape gets no events, so the object that holds it does
		var shape = new Shape();
		shape.graphics.beginFill(0x00FF00);
		shape.graphics.drawRect(50, 0, 100, 100);
		sprite.addChild(shape);
		// and an object is only where something is drawn: not in the corner of a circle
		var circle = new Sprite();
		circle.graphics.beginFill(0x0000FF);
		circle.graphics.drawCircle(150, 150, 50);
		sprite.addChild(circle);

		var target:Dynamic = null;
		sprite.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, function(event:GestureEvent) target = event.target);
		var tap = function(x:Float, y:Float)
		{
			target = null;
			touch("start", 1, x - 30, y, 1000);
			touch("start", 2, x + 30, y, 1000);
			touch("end", 1, x - 30, y, 1100);
			touch("end", 2, x + 30, y, 1100);
		};
		tap(100, 60);
		Assert.equals(sprite, target);
		tap(170, 160);
		Assert.equals(circle, target);
		tap(125, 115);
		Assert.equals(sprite, target);
	}

	public function test_updateAfterEvent()
	{
		if (noStage()) return;

		var asks = true;
		sprite.addEventListener(TransformGestureEvent.GESTURE_PAN, function(event:TransformGestureEvent)
		{
			sprite.x += 1;
			if (asks) event.updateAfterEvent();
		});
		pan();
		Assert.isFalse(sprite.__transformDirty);
		asks = false;
		touch("move", 1, 60, 100, 1200);
		touch("move", 2, 160, 100, 1200);
		update();
		Assert.isTrue(sprite.__transformDirty);
		touch("end", 1, 60, 100, 1300);
		touch("end", 2, 160, 100, 1300);
	}

	public function test_scale()
	{
		if (noStage()) return;

		// the distances are those of the screen, so a stage that is shown larger needs less of its own
		var matrix = stage.__displayMatrix;
		stage.__displayMatrix = new Matrix(2 * stage.window.scale, 0, 0, 8 * stage.window.scale);
		touch("start", 1, 20, 20, 1000);
		touch("start", 2, 60, 20, 1000);
		touch("move", 1, 22, 20, 1100);
		touch("move", 2, 62, 20, 1100);
		update();
		Assert.equals("", takeLog());
		touch("move", 1, 22.5, 20, 1100);
		touch("move", 2, 62.5, 20, 1100);
		update();
		Assert.equals("gesturePan begin", takeLog());
		touch("end", 1, 22.5, 20, 1200);
		touch("end", 2, 62.5, 20, 1200);
		stage.__displayMatrix = matrix;
	}

	public function test_touchEvents()
	{
		if (noStage()) return;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		var flags:Array<String> = [];
		for (type in [TouchEvent.TOUCH_BEGIN, TouchEvent.TOUCH_MOVE, TouchEvent.TOUCH_END])
		{
			sprite.addEventListener(type, function(event:TouchEvent)
			{
				flags.push(event.touchPointID + (event.isPrimaryTouchPoint ? " primary" : "") + (event.isTouchPointCanceled ? " canceled" : ""));
			});
		}
		var takeFlags = function():String
		{
			var result = flags.join(", ");
			flags = [];
			return result;
		};
		touch("start", 1, 60, 50, 1000);
		touch("start", 2, 160, 50, 1000);
		Assert.equals("1 primary, 2", takeFlags());
		touch("move", 1, 60, 60, 1100);
		touch("move", 2, 160, 60, 1100);
		Assert.equals("1 primary, 2", takeFlags());
		touch("end", 1, 60, 60, 1200);
		touch("cancel", 2, 160, 60, 1200);
		Assert.equals("1 primary, 2 canceled", takeFlags());
	}

	public function test_stageTarget()
	{
		if (noStage()) return;

		// nothing is there but the stage
		sprite.visible = false;
		var target:Dynamic = null;
		var stageListener = function(event:GestureEvent) target = event.target;
		stage.addEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, stageListener);
		touch("start", 1, 60, 50, 1000);
		touch("start", 2, 160, 50, 1000);
		touch("end", 1, 60, 50, 1100);
		touch("end", 2, 160, 50, 1100);
		stage.removeEventListener(GestureEvent.GESTURE_TWO_FINGER_TAP, stageListener);
		Assert.equals("", takeLog());
		Assert.equals(stage, target);
	}

	public function test_canceled()
	{
		if (noStage()) return;

		pan();
		takeLog();
		touch("cancel", 1, 0, 0, 1200);
		Assert.equals("gesturePan end", takeLog());
		touch("cancel", 2, 0, 0, 1200);
		Assert.equals("", takeLog());
	}

	public function test_inputMode()
	{
		if (noStage()) return;

		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		pan();
		touch("end", 2, 160, 90, 1200);
		touch("end", 1, 60, 90, 1200);
		Assert.equals("touchBegin, touchBegin, touchMove, touchMove, touchEnd, touchTap, touchEnd, touchTap", takeLog());

		Multitouch.inputMode = MultitouchInputMode.NONE;
		pan();
		touch("end", 2, 160, 90, 1200);
		touch("end", 1, 60, 90, 1200);
		Assert.equals("", takeLog());
		// nor is there a gesture that needs no update
		touch("start", 1, 60, 50, 1000);
		touch("start", 2, 160, 50, 1000);
		touch("end", 1, 60, 50, 1100);
		touch("end", 2, 160, 50, 1100);
		Assert.equals("", takeLog());
	}

	public function test_inputMode_changed()
	{
		if (noStage()) return;

		// away from GESTURE, what has begun ends
		pan();
		takeLog();
		Multitouch.inputMode = MultitouchInputMode.NONE;
		update();
		Assert.equals("gesturePan end", takeLog());
		Multitouch.inputMode = MultitouchInputMode.GESTURE;
		touch("move", 1, 60, 190, 1300);
		update();
		touch("end", 1, 60, 190, 1300);
		touch("end", 2, 160, 90, 1300);
		Assert.equals("", takeLog());

		// away from TOUCH_POINT, the touch is forgotten when it ends
		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		touch("start", 1, 60, 50, 1000);
		Assert.isTrue(stage.__touchData.exists(1));
		Multitouch.inputMode = MultitouchInputMode.GESTURE;
		touch("move", 1, 61, 50, 1010);
		Assert.isTrue(stage.__touchData.exists(1));
		touch("end", 1, 60, 50, 1100);
		Assert.isFalse(stage.__touchData.exists(1));
		Assert.equals("touchBegin", takeLog());

		// a touch that began as part of a gesture has nothing to forget
		var kept = TouchData.__pool.activeObjects;
		touch("start", 1, 60, 50, 1000);
		touch("end", 1, 60, 50, 1100);
		Assert.equals(kept, TouchData.__pool.activeObjects);
	}

	public function test_focusOut()
	{
		if (noStage()) return;

		pan();
		takeLog();
		stage.__onLimeWindowFocusOut(stage.window);
		Assert.equals("gesturePan end", takeLog());
		touch("end", 1, 60, 190, 1300);
		touch("end", 2, 160, 90, 1300);
		Assert.equals("", takeLog());
		stage.__onLimeWindowFocusIn(stage.window);

		// or before any touch
		stage.__gestures = null;
		stage.__onLimeWindowFocusOut(stage.window);
		stage.__onLimeWindowFocusIn(stage.window);
		Assert.isNull(stage.__gestures);
	}

	public function test_close()
	{
		if (noStage()) return;

		// the window named here is another one, so that the stage keeps its own
		pan();
		takeLog();
		stage.__onLimeWindowClose(null);
		Assert.equals("gesturePan end", takeLog());
		touch("end", 1, 60, 190, 1300);
		touch("end", 2, 160, 90, 1300);

		stage.__gestures = null;
		stage.__onLimeWindowClose(null);
		Assert.isNull(stage.__gestures);
	}

	#if (js && html5)
	public function test_mapTouchToMouse()
	{
		if (noStage()) return;

		var mouse:Array<String> = [];
		var listener = function(event:MouseEvent) mouse.push(event.type);
		sprite.addEventListener(MouseEvent.MOUSE_DOWN, listener);
		sprite.addEventListener(MouseEvent.MOUSE_UP, listener);
		// as Lime does it: the mouse event of the first finger comes right after the touch event
		var press = function()
		{
			touch("start", 1, 60, 50, 1000);
			stage.window.onMouseDown.dispatch(60, 50, 0);
			touch("start", 2, 160, 50, 1000);
			touch("end", 2, 160, 50, 1000);
			touch("end", 1, 60, 50, 1000);
			stage.window.onMouseUp.dispatch(60, 50, 0);
		};
		press();
		Assert.equals("mouseDown,mouseUp", mouse.join(","));

		Multitouch.mapTouchToMouse = false;
		press();
		Assert.equals("mouseDown,mouseUp", mouse.join(","));

		// a mouse of its own still works
		stage.window.onMouseDown.dispatch(60, 50, 0);
		stage.window.onMouseUp.dispatch(60, 50, 0);
		Assert.equals("mouseDown,mouseUp,mouseDown,mouseUp", mouse.join(","));
		Multitouch.mapTouchToMouse = true;
	}

	// Only the one mouse event that Lime makes of a touch is dropped, not the next one of the mouse itself
	public function test_mapTouchToMouse_own()
	{
		if (noStage()) return;

		Multitouch.inputMode = MultitouchInputMode.NONE;
		Multitouch.mapTouchToMouse = false;
		var mouse:Array<String> = [];
		var listener = function(event:MouseEvent) mouse.push(event.type + " " + event.localX);
		sprite.addEventListener(MouseEvent.MOUSE_DOWN, listener);
		sprite.addEventListener(MouseEvent.MOUSE_MOVE, listener);
		var window = stage.window;
		var down = function(x:Float):String
		{
			mouse = [];
			window.onMouseDown.dispatch(x, 50, 0);
			return mouse.join(",");
		};
		var move = function(x:Float):String
		{
			mouse = [];
			window.onMouseMove.dispatch(x, 50);
			stage.__dispatchPendingMouseEvent();
			return mouse.join(",");
		};

		touch("start", 1, 60, 50, 1000);
		Assert.equals("", down(60));
		Assert.equals("mouseDown 41", down(61));
		touch("move", 1, 62, 50, 1100);
		Assert.equals("", move(62));
		Assert.equals("mouseMove 43", move(63));

		// a second finger has no mouse event
		touch("start", 2, 160, 50, 1200);
		Assert.equals("mouseDown 44", down(64));
		touch("end", 2, 160, 50, 1300);
		Assert.equals("mouseDown 45", down(65));
		// nor has a canceled touch
		touch("cancel", 1, 62, 50, 1400);
		Assert.equals("mouseDown 46", down(66));

		// one that never came is not waited for beyond the frame
		touch("start", 1, 60, 50, 2000);
		update();
		Assert.equals("mouseDown 47", down(67));
		touch("cancel", 1, 60, 50, 2100);

		// the mouse event of a touch in another window goes to that window
		var other = new Touch(0.1, 0.1, 5, 0, 0, 1, window.id + 1);
		Touch.onStart.dispatch(other);
		Assert.equals("mouseDown 48", down(68));
		Touch.onCancel.dispatch(other);

		// a stage whose window is closed still hears of touches
		@:privateAccess stage.window = null;
		Touch.onStart.dispatch(other);
		Touch.onCancel.dispatch(other);
		@:privateAccess stage.window = window;
		Assert.equals("mouseDown 49", down(69));

		window.onMouseUp.dispatch(69, 50, 0);
		Multitouch.mapTouchToMouse = true;
	}
	#end
}

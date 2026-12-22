package;

import lime.ui.Touch;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.GestureEvent;
import openfl.events.GesturePhase;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.events.TransformGestureEvent;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;
import openfl.Lib;
import utest.Assert;
import utest.Test;

// What the stage does with the touches of Lime. These run only where there is a stage, so in an application.
@:access(lime.app.Event)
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
	#end
}

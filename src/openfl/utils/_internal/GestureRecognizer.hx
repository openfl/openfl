package openfl.utils._internal;

import openfl.events.GestureEvent;
import openfl.events.GesturePhase;
import openfl.events.TransformGestureEvent;

/**
	Finds the gestures in the touches of a screen: a pan, zoom and rotation of
	two fingers, a tap of two fingers, and a swipe of one.

	It is told of every touch, and gives what it finds to `onGesture`. Positions
	are those of the stage. Times are in milliseconds.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class GestureRecognizer
{
	// All in points, of which about 160 make an inch, as on Android. A touch that moves less than SLOP is one that
	// rests, since a finger is never quite still. iOS and Android use distances and times about these.
	public static inline var SLOP:Float = 10;
	public static inline var SWIPE_DISTANCE:Float = 50;
	public static inline var SWIPE_TIME:Float = 500;
	public static inline var TAP_TIME:Float = 500;

	/**
		Whether a pan, zoom or rotation has begun and not ended.
	**/
	public var active(get, never):Bool;

	/**
		Whether any touch is known.
	**/
	public var hasTouches(get, never):Bool;

	/**
		How many units of the positions make a point.
	**/
	public var pointScale:Float;

	// The first two touches make the pan, zoom and rotation. Others only rule out a tap and a swipe.
	private var __touches:Array<GestureTouch>;
	private var __onGesture:Gesture->Void;
	private var __canceled:Bool;
	private var __mostTouches:Int;
	private var __startTime:Float;
	private var __still:Bool;

	private var __pan:Bool;
	private var __rotate:Bool;
	private var __zoom:Bool;
	// Where the two fingers were at the last event of each gesture, or when both had touched the screen
	private var __panTime:Float;
	private var __panX:Float;
	private var __panY:Float;
	private var __rotateX:Float;
	private var __rotateY:Float;
	private var __zoomDistance:Float;

	public function new(onGesture:Gesture->Void)
	{
		__onGesture = onGesture;
		__touches = [];
		pointScale = 1;
		__pan = false;
		__rotate = false;
		__zoom = false;
	}

	public function begin(id:Int, x:Float, y:Float, time:Float):Void
	{
		if (__touches.length == 0)
		{
			__canceled = false;
			__mostTouches = 0;
			__startTime = time;
			__still = true;
		}

		__touches.push(new GestureTouch(id, x, y));

		__mostTouches = Std.int(Math.max(__mostTouches, __touches.length));
		if (__touches.length == 2) __beginPair(time);
	}

	public function move(id:Int, x:Float, y:Float):Void
	{
		var touch = __getTouch(id);
		if (touch == null) return;

		touch.x = x;
		touch.y = y;

		if (__length(x - touch.startX, y - touch.startY) >= SLOP * pointScale) __still = false;
	}

	/**
		Finds what the moves since the last call come to. The touches of one
		moment come one at a time, and fingers that move side by side seem to
		move apart and back until all have been told, so this is called once
		they have been.
	**/
	public function update(time:Float):Void
	{
		if (__touches.length < 2) return;

		var a = __touches[0];
		var b = __touches[1];
		var x = (a.x + b.x) / 2;
		var y = (a.y + b.y) / 2;
		var slop = SLOP * pointScale;

		var offsetX = x - __panX;
		var offsetY = y - __panY;
		var offset = __length(offsetX, offsetY);
		if (__pan ? offset > 0 : offset >= slop)
		{
			var gesture = new Gesture(TransformGestureEvent.GESTURE_PAN, __pan ? GesturePhase.UPDATE : GesturePhase.BEGIN, x, y);
			gesture.offsetX = offsetX;
			gesture.offsetY = offsetY;
			gesture.velocity = __getVelocity(offset, time - __panTime);
			__panX = x;
			__panY = y;
			__panTime = time;
			__onGesture(gesture);
			__pan = true;
		}

		var dx = b.x - a.x;
		var dy = b.y - a.y;
		var distance = __length(dx, dy);
		// Two fingers at one place are no distance apart and in no direction, so there is nothing to compare with
		if (distance == 0) return;

		if (__zoomDistance == 0)
		{
			__zoomDistance = distance;
			__rotateX = dx;
			__rotateY = dy;
		}
		else if (__zoom ? distance != __zoomDistance : Math.abs(distance - __zoomDistance) >= slop)
		{
			var gesture = new Gesture(TransformGestureEvent.GESTURE_ZOOM, __zoom ? GesturePhase.UPDATE : GesturePhase.BEGIN, x, y);
			gesture.scale = distance / __zoomDistance;
			__zoomDistance = distance;
			__onGesture(gesture);
			__zoom = true;
			__still = false;
		}

		// The angle between the two directions, clockwise, as y goes down
		var angle = Math.atan2(__rotateX * dy - __rotateY * dx, __rotateX * dx + __rotateY * dy);
		if (__rotate ? angle != 0 : Math.abs(angle) * distance >= slop)
		{
			var gesture = new Gesture(TransformGestureEvent.GESTURE_ROTATE, __rotate ? GesturePhase.UPDATE : GesturePhase.BEGIN, x, y);
			gesture.rotation = angle * 180 / Math.PI;
			__rotateX = dx;
			__rotateY = dy;
			__onGesture(gesture);
			__rotate = true;
			__still = false;
		}
	}

	public function end(id:Int, x:Float, y:Float, time:Float, canceled:Bool = false):Void
	{
		var touch = __getTouch(id);
		if (touch == null) return;

		if (canceled)
		{
			__canceled = true;
		}
		else
		{
			move(id, x, y);
		}

		// A finger alone passes too, but then nothing has begun that could end
		var inPair = __touches.indexOf(touch) < 2;
		var tapX = 0.0;
		var tapY = 0.0;

		if (inPair)
		{
			update(time);
			__endPair();
		}

		__touches.remove(touch);

		if (inPair && __touches.length > 1) __beginPair(time);
		if (__touches.length > 0 || __canceled) return;

		if (__mostTouches == 2 && __still && time - __startTime <= TAP_TIME)
		{
			__onGesture(new Gesture(GestureEvent.GESTURE_TWO_FINGER_TAP, GesturePhase.ALL, __panX, __panY));
		}
		else if (__mostTouches == 1)
		{
			__endSwipe(touch, time - __startTime);
		}
	}

	/**
		Forgets every touch, after ending what has begun.
	**/
	public function clear():Void
	{
		__endPair();
		__touches = [];
	}

	private function __beginPair(time:Float):Void
	{
		var a = __touches[0];
		var b = __touches[1];
		__panX = (a.x + b.x) / 2;
		__panY = (a.y + b.y) / 2;
		__panTime = time;
		__rotateX = b.x - a.x;
		__rotateY = b.y - a.y;
		__zoomDistance = __length(__rotateX, __rotateY);
	}

	private function __endPair():Void
	{
		var a = __touches[0];
		var b = __touches[1];

		if (__pan)
		{
			__pan = false;
			__onGesture(new Gesture(TransformGestureEvent.GESTURE_PAN, GesturePhase.END, (a.x + b.x) / 2, (a.y + b.y) / 2));
		}
		if (__zoom)
		{
			__zoom = false;
			__onGesture(new Gesture(TransformGestureEvent.GESTURE_ZOOM, GesturePhase.END, (a.x + b.x) / 2, (a.y + b.y) / 2));
		}
		if (__rotate)
		{
			__rotate = false;
			__onGesture(new Gesture(TransformGestureEvent.GESTURE_ROTATE, GesturePhase.END, (a.x + b.x) / 2, (a.y + b.y) / 2));
		}
	}

	private function __endSwipe(touch:GestureTouch, time:Float):Void
	{
		var dx = touch.x - touch.startX;
		var dy = touch.y - touch.startY;
		var along = Math.max(Math.abs(dx), Math.abs(dy));
		var across = Math.min(Math.abs(dx), Math.abs(dy));

		// A move that is nearly as far across as along is no swipe in either direction
		if (time > SWIPE_TIME || along < SWIPE_DISTANCE * pointScale || across * 2 > along) return;

		var gesture = new Gesture(TransformGestureEvent.GESTURE_SWIPE, GesturePhase.ALL, touch.startX, touch.startY);
		if (Math.abs(dx) == along)
		{
			gesture.offsetX = dx / along;
		}
		else
		{
			gesture.offsetY = dy / along;
		}
		gesture.velocity = __getVelocity(__length(dx, dy), time);
		__onGesture(gesture);
	}

	private function __getTouch(id:Int):GestureTouch
	{
		for (touch in __touches)
		{
			if (touch.id == id) return touch;
		}

		return null;
	}

	private function __getVelocity(distance:Float, time:Float):Float
	{
		// Two events of one moment give no speed
		return time > 0 ? distance / time * 1000 : 0;
	}

	private function __length(x:Float, y:Float):Float
	{
		return Math.sqrt(x * x + y * y);
	}

	// Getters & Setters
	private function get_active():Bool
	{
		return __pan || __zoom || __rotate;
	}

	private function get_hasTouches():Bool
	{
		return __touches.length > 0;
	}
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class Gesture
{
	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var phase:GesturePhase;
	public var rotation:Float = 0;
	public var scale:Float = 1;
	public var type:String;
	public var velocity:Float = 0;
	public var x:Float;
	public var y:Float;

	public function new(type:String, phase:GesturePhase, x:Float, y:Float)
	{
		this.type = type;
		this.phase = phase;
		this.x = x;
		this.y = y;
	}
}

private class GestureTouch
{
	public var id:Int;
	public var startX:Float;
	public var startY:Float;
	public var x:Float;
	public var y:Float;

	public function new(id:Int, x:Float, y:Float)
	{
		this.id = id;
		this.x = x;
		this.y = y;
		startX = x;
		startY = y;
	}
}

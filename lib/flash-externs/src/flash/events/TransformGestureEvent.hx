package flash.events;

#if flash
import openfl.events.EventType;

@:require(flash10_1) extern class TransformGestureEvent extends GestureEvent
{
	public static var GESTURE_DIRECTIONAL_TAP(default, never):EventType<TransformGestureEvent>;
	public static var GESTURE_PAN(default, never):EventType<TransformGestureEvent>;
	public static var GESTURE_ROTATE(default, never):EventType<TransformGestureEvent>;
	public static var GESTURE_SWIPE(default, never):EventType<TransformGestureEvent>;
	public static var GESTURE_ZOOM(default, never):EventType<TransformGestureEvent>;

	#if (haxe_ver < 4.3)
	public var offsetX:Float;
	public var offsetY:Float;
	public var rotation:Float;
	public var scaleX:Float;
	public var scaleY:Float;
	public var velocity:Float;
	#else
	@:flash.property var offsetX(get, set):Float;
	@:flash.property var offsetY(get, set):Float;
	@:flash.property var rotation(get, set):Float;
	@:flash.property var scaleX(get, set):Float;
	@:flash.property var scaleY(get, set):Float;
	@:flash.property var velocity(get, set):Float;
	#end

	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, phase:GesturePhase = null, localX:Float = 0, localY:Float = 0,
		scaleX:Float = 1.0, scaleY:Float = 1.0, rotation:Float = 0, offsetX:Float = 0, offsetY:Float = 0, ctrlKey:Bool = false, altKey:Bool = false,
		shiftKey:Bool = false #if air, commandKey:Bool = false, controlKey:Bool = false, velocity:Float = 0 #end);
	public override function clone():TransformGestureEvent;

	#if (haxe_ver >= 4.3)
	private function get_offsetX():Float;
	private function get_offsetY():Float;
	private function get_rotation():Float;
	private function get_scaleX():Float;
	private function get_scaleY():Float;
	private function get_velocity():Float;
	private function set_offsetX(value:Float):Float;
	private function set_offsetY(value:Float):Float;
	private function set_rotation(value:Float):Float;
	private function set_scaleX(value:Float):Float;
	private function set_scaleY(value:Float):Float;
	private function set_velocity(value:Float):Float;
	#end
}
#else
typedef TransformGestureEvent = openfl.events.TransformGestureEvent;
#end

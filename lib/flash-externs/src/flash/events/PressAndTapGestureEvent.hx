package flash.events;

#if flash
import openfl.events.EventType;

@:require(flash10_1) extern class PressAndTapGestureEvent extends GestureEvent
{
	public static var GESTURE_PRESS_AND_TAP(default, never):EventType<PressAndTapGestureEvent>;

	#if (haxe_ver < 4.3)
	public var tapLocalX:Float;
	public var tapLocalY:Float;
	public var tapStageX(default, never):Float;
	public var tapStageY(default, never):Float;
	#else
	@:flash.property var tapLocalX(get, set):Float;
	@:flash.property var tapLocalY(get, set):Float;
	@:flash.property var tapStageX(get, never):Float;
	@:flash.property var tapStageY(get, never):Float;
	#end

	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, phase:GesturePhase = null, localX:Float = 0, localY:Float = 0,
		tapLocalX:Float = 0, tapLocalY:Float = 0, ctrlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false
		#if air, commandKey:Bool = false, controlKey:Bool = false #end);
	public override function clone():PressAndTapGestureEvent;

	#if (haxe_ver >= 4.3)
	private function get_tapLocalX():Float;
	private function get_tapLocalY():Float;
	private function get_tapStageX():Float;
	private function get_tapStageY():Float;
	private function set_tapLocalX(value:Float):Float;
	private function set_tapLocalY(value:Float):Float;
	#end
}
#else
typedef PressAndTapGestureEvent = openfl.events.PressAndTapGestureEvent;
#end

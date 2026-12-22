package flash.events;

#if flash
import openfl.events.EventType;

@:require(flash10_1) extern class GestureEvent extends Event
{
	public static var GESTURE_TWO_FINGER_TAP(default, never):EventType<GestureEvent>;

	#if (haxe_ver < 4.3)
	public var altKey:Bool;
	public var ctrlKey:Bool;
	public var localX:Float;
	public var localY:Float;
	public var phase:GesturePhase;
	public var shiftKey:Bool;
	public var stageX(default, never):Float;
	public var stageY(default, never):Float;
	#if air
	public var commandKey:Bool;
	public var controlKey:Bool;
	#end
	#else
	@:flash.property var altKey(get, set):Bool;
	@:flash.property var ctrlKey(get, set):Bool;
	@:flash.property var localX(get, set):Float;
	@:flash.property var localY(get, set):Float;
	@:flash.property var phase(get, set):GesturePhase;
	@:flash.property var shiftKey(get, set):Bool;
	@:flash.property var stageX(get, never):Float;
	@:flash.property var stageY(get, never):Float;
	#if air
	@:flash.property var commandKey(get, set):Bool;
	@:flash.property var controlKey(get, set):Bool;
	#end
	#end

	public function new(type:String, bubbles:Bool = true, cancelable:Bool = false, phase:GesturePhase = null, localX:Float = 0, localY:Float = 0,
		ctrlKey:Bool = false, altKey:Bool = false, shiftKey:Bool = false #if air, commandKey:Bool = false, controlKey:Bool = false #end);
	public override function clone():GestureEvent;
	public function updateAfterEvent():Void;

	#if (haxe_ver >= 4.3)
	private function get_altKey():Bool;
	private function get_ctrlKey():Bool;
	private function get_localX():Float;
	private function get_localY():Float;
	private function get_phase():GesturePhase;
	private function get_shiftKey():Bool;
	private function get_stageX():Float;
	private function get_stageY():Float;
	private function set_altKey(value:Bool):Bool;
	private function set_ctrlKey(value:Bool):Bool;
	private function set_localX(value:Float):Float;
	private function set_localY(value:Float):Float;
	private function set_phase(value:GesturePhase):GesturePhase;
	private function set_shiftKey(value:Bool):Bool;
	#if air
	private function get_commandKey():Bool;
	private function get_controlKey():Bool;
	private function set_commandKey(value:Bool):Bool;
	private function set_controlKey(value:Bool):Bool;
	#end
	#end
}
#else
typedef GestureEvent = openfl.events.GestureEvent;
#end

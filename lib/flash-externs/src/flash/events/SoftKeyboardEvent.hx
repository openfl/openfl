package flash.events;

#if flash
import flash.display.InteractiveObject;
import openfl.events.EventType;

extern class SoftKeyboardEvent extends Event
{
	public static var SOFT_KEYBOARD_ACTIVATE(default, never):EventType<SoftKeyboardEvent>;
	public static var SOFT_KEYBOARD_ACTIVATING(default, never):EventType<SoftKeyboardEvent>;
	public static var SOFT_KEYBOARD_DEACTIVATE(default, never):EventType<SoftKeyboardEvent>;

	#if (haxe_ver < 4.3)
	public var relatedObject:InteractiveObject;
	public var triggerType(default, never):SoftKeyboardTrigger;
	#else
	@:flash.property public var relatedObject(get, set):InteractiveObject;
	@:flash.property public var triggerType(get, never):SoftKeyboardTrigger;
	#end

	public function new(type:String, bubbles:Bool, cancelable:Bool, relatedObjectVal:InteractiveObject, triggerTypeVal:SoftKeyboardTrigger);
	public override function clone():SoftKeyboardEvent;

	#if (haxe_ver >= 4.3)
	private function get_relatedObject():InteractiveObject;
	private function get_triggerType():SoftKeyboardTrigger;
	private function set_relatedObject(value:InteractiveObject):InteractiveObject;
	#end
}
#else
typedef SoftKeyboardEvent = openfl.events.SoftKeyboardEvent;
#end

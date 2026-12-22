package flash.events;

#if flash
import openfl.events.EventType;

extern class StageVideoEvent extends Event
{
	public static var RENDER_STATE(default, never):EventType<StageVideoEvent>;
	public static var RENDER_STATUS_ACCELERATED(default, never):String;
	public static var RENDER_STATUS_SOFTWARE(default, never):String;
	public static var RENDER_STATUS_UNAVAILABLE(default, never):String;

	#if (haxe_ver < 4.3)
	public var codecInfo(default, never):String;
	public var colorSpace(default, never):String;
	public var status(default, never):String;
	#else
	final codecInfo:String;
	@:flash.property var colorSpace(get, never):String;
	@:flash.property var status(get, never):String;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, status:String = null, colorSpace:String = null);
	public override function clone():StageVideoEvent;

	#if (haxe_ver >= 4.3)
	private function get_colorSpace():String;
	private function get_status():String;
	#end
}
#else
typedef StageVideoEvent = openfl.events.StageVideoEvent;
#end

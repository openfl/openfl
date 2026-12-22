package flash.events;

#if flash
import openfl.events.EventType;

extern class VideoEvent extends Event
{
	public static var RENDER_STATE(default, never):EventType<VideoEvent>;
	public static var RENDER_STATUS_ACCELERATED(default, never):String;
	public static var RENDER_STATUS_SOFTWARE(default, never):String;
	public static var RENDER_STATUS_UNAVAILABLE(default, never):String;

	#if (haxe_ver < 4.3)
	public var codecInfo(default, never):String;
	public var status(default, never):String;
	#else
	final codecInfo:String;
	@:flash.property var status(get, never):String;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, status:String = null);
	public override function clone():VideoEvent;

	#if (haxe_ver >= 4.3)
	private function get_status():String;
	#end
}
#else
typedef VideoEvent = openfl.events.VideoEvent;
#end

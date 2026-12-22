package flash.events;

#if flash
import openfl.events.EventType;
import openfl.media.AudioOutputChangeReason;

@:final extern class AudioOutputChangeEvent extends Event
{
	public static var AUDIO_OUTPUT_CHANGE(default, never):EventType<AudioOutputChangeEvent>;

	#if (haxe_ver < 4.3)
	public var reason(default, never):AudioOutputChangeReason;
	#else
	@:flash.property var reason(get, never):AudioOutputChangeReason;
	#end

	public function new(type:String, bubbles:Bool = false, cancelable:Bool = false, reason:AudioOutputChangeReason = null);

	#if (haxe_ver >= 4.3)
	private function get_reason():AudioOutputChangeReason;
	#end
}
#else
typedef AudioOutputChangeEvent = openfl.events.AudioOutputChangeEvent;
#end

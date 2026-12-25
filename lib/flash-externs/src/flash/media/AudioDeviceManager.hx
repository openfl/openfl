package flash.media;

#if flash
@:final extern class AudioDeviceManager extends flash.events.EventDispatcher
{
	#if (haxe_ver < 4.3)
	public var deviceNames(default, never):Array<Dynamic>;
	public var selectedDeviceIndex:Int;
	public static var audioDeviceManager(default, never):AudioDeviceManager;
	public static var isSupported(default, never):Bool;
	#else
	@:flash.property var deviceNames(get, never):Array<Dynamic>;
	@:flash.property var selectedDeviceIndex(get, set):Int;
	@:flash.property static var audioDeviceManager(get, never):AudioDeviceManager;
	@:flash.property static var isSupported(get, never):Bool;
	#end
	public function new();

	#if (haxe_ver >= 4.3)
	private function get_deviceNames():Array<Dynamic>;
	private function get_selectedDeviceIndex():Int;
	private function set_selectedDeviceIndex(value:Int):Int;
	private static function get_audioDeviceManager():AudioDeviceManager;
	private static function get_isSupported():Bool;
	#end
}
#else
typedef AudioDeviceManager = openfl.media.AudioDeviceManager;
#end

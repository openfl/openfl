package flash.media;

#if flash
#if air
import flash.display.BitmapData;
import flash.display.FocusDirection;
import flash.display.Stage;
import flash.events.EventDispatcher;
import flash.geom.Rectangle;

@:final extern class StageWebView extends EventDispatcher
{
	#if (haxe_ver < 4.3)
	public static var isSupported(default, never):Bool;
	public var isHistoryBackEnabled(default, never):Bool;
	public var isHistoryForwardEnabled(default, never):Bool;
	public var location(default, never):String;
	public var mediaPlaybackRequiresUserAction:Bool;
	public var stage:Stage;
	public var title(default, never):String;
	public var viewPort:Rectangle;
	#else
	@:flash.property static var isSupported(get, never):Bool;
	@:flash.property var isHistoryBackEnabled(get, never):Bool;
	@:flash.property var isHistoryForwardEnabled(get, never):Bool;
	@:flash.property var location(get, never):String;
	@:flash.property var mediaPlaybackRequiresUserAction(get, set):Bool;
	@:flash.property var stage(get, set):Stage;
	@:flash.property var title(get, never):String;
	@:flash.property var viewPort(get, set):Rectangle;
	#end

	public function new(useNative:Bool = false, mediaPlaybackRequiresUserAction:Bool = true);
	public function assignFocus(direction:FocusDirection = FocusDirection.NONE):Void;
	public function dispose():Void;
	public function drawViewPortToBitmapData(bitmap:BitmapData):Void;
	public function historyBack():Void;
	public function historyForward():Void;
	public function loadString(text:String, mimeType:String = "text/html"):Void;
	public function loadURL(url:String):Void;
	public function reload():Void;
	public function stop():Void;

	#if (haxe_ver >= 4.3)
	private static function get_isSupported():Bool;
	private function get_isHistoryBackEnabled():Bool;
	private function get_isHistoryForwardEnabled():Bool;
	private function get_location():String;
	private function get_mediaPlaybackRequiresUserAction():Bool;
	private function get_stage():Stage;
	private function get_title():String;
	private function get_viewPort():Rectangle;
	private function set_mediaPlaybackRequiresUserAction(value:Bool):Bool;
	private function set_stage(value:Stage):Stage;
	private function set_viewPort(value:Rectangle):Rectangle;
	#end
}
#end
#else
typedef StageWebView = openfl.media.StageWebView;
#end

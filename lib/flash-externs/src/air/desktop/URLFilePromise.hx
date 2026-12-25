package air.desktop;

#if (flash && air)
import flash.desktop.IFilePromise;
import flash.events.ErrorEvent;
import flash.events.EventDispatcher;
import flash.net.URLRequest;
import flash.utils.IDataInput;

// Lime's own does not fit IFilePromise, whose properties are accessors
extern class URLFilePromise extends EventDispatcher implements IFilePromise
{
	#if (haxe_ver < 4.3)
	var isAsync(default, never):Bool;
	var relativePath:String;
	var request:URLRequest;
	#else
	@:flash.property var isAsync(get, never):Bool;
	@:flash.property var relativePath(get, set):String;
	@:flash.property var request(get, set):URLRequest;
	#end
	function new():Void;
	function close():Void;
	function open():IDataInput;
	function reportError(e:ErrorEvent):Void;

	#if (haxe_ver >= 4.3)
	private function get_isAsync():Bool;
	private function get_relativePath():String;
	private function get_request():URLRequest;
	private function set_relativePath(value:String):String;
	private function set_request(value:URLRequest):URLRequest;
	#end
}
#end

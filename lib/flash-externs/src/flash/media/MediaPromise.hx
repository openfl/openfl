package flash.media;

#if (flash && air)
import flash.desktop.IFilePromise;
import flash.events.ErrorEvent;
import flash.events.EventDispatcher;
import flash.filesystem.File;
import flash.utils.IDataInput;

// Lime's own does not fit IFilePromise, whose properties are accessors
extern class MediaPromise extends EventDispatcher implements IFilePromise
{
	#if (haxe_ver < 4.3)
	var file(default, never):File;
	var isAsync(default, never):Bool;
	var mediaType(default, never):String;
	var relativePath(default, never):String;
	#else
	@:flash.property var file(get, never):File;
	@:flash.property var isAsync(get, never):Bool;
	@:flash.property var mediaType(get, never):String;
	@:flash.property var relativePath(get, never):String;
	#end
	function new():Void;
	function close():Void;
	function open():IDataInput;
	function reportError(e:ErrorEvent):Void;

	#if (haxe_ver >= 4.3)
	private function get_file():File;
	private function get_isAsync():Bool;
	private function get_mediaType():String;
	private function get_relativePath():String;
	#end
}
#end

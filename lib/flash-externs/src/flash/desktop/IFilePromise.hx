package flash.desktop;

#if flash
#if air
import openfl.events.ErrorEvent;
import openfl.utils.IDataInput;

extern interface IFilePromise
{
	#if (haxe_ver < 4.3)
	public var isAsync(default, never):Bool;
	public var relativePath(default, never):String;
	#else
	@:flash.property var isAsync(get, never):Bool;
	@:flash.property var relativePath(get, never):String;
	#end
	public function close():Void;
	public function open():IDataInput;
	public function reportError(e:ErrorEvent):Void;
	#if (haxe_ver >= 4.3)
	private function get_isAsync():Bool;
	private function get_relativePath():String;
	#end
}
#end
#else
typedef IFilePromise = openfl.desktop.IFilePromise;
#end

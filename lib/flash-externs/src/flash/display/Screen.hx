package flash.display;

#if (flash && air)
import flash.events.EventDispatcher;
import flash.geom.Rectangle;

// Lime's own has no screen modes
extern class Screen extends EventDispatcher
{
	#if (haxe_ver < 4.3)
	var bounds(default, never):Rectangle;
	var colorDepth(default, never):Int;
	var mode:ScreenMode;
	var modes(default, never):Array<ScreenMode>;
	var visibleBounds(default, never):Rectangle;
	static var mainScreen(default, never):Screen;
	static var screens(default, never):Array<Screen>;
	#else
	@:flash.property var bounds(get, never):Rectangle;
	@:flash.property var colorDepth(get, never):Int;
	@:flash.property var mode(get, set):ScreenMode;
	@:flash.property var modes(get, never):Array<ScreenMode>;
	@:flash.property var visibleBounds(get, never):Rectangle;
	@:flash.property static var mainScreen(get, never):Screen;
	@:flash.property static var screens(get, never):Array<Screen>;
	#end
	function new():Void;
	static function getScreensForRectangle(rect:Rectangle):Array<Screen>;

	#if (haxe_ver >= 4.3)
	private function get_bounds():Rectangle;
	private function get_colorDepth():Int;
	private function get_mode():ScreenMode;
	private function get_modes():Array<ScreenMode>;
	private function get_visibleBounds():Rectangle;
	private function set_mode(value:ScreenMode):ScreenMode;
	private static function get_mainScreen():Screen;
	private static function get_screens():Array<Screen>;
	#end
}
#end

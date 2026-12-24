package flash.media;

#if flash
@:final extern class Camera extends flash.events.EventDispatcher
{
	#if (haxe_ver < 4.3)
	public var activityLevel(default, never):Float;
	public var bandwidth(default, never):Int;
	public var currentFPS(default, never):Float;
	public var fps(default, never):Float;
	public var height(default, never):Int;
	public var index(default, never):Int;
	public var keyFrameInterval(default, never):Int;
	public var loopback(default, never):Bool;
	public var motionLevel(default, never):Int;
	public var motionTimeout(default, never):Int;
	public var muted(default, never):Bool;
	public var name(default, never):String;
	@:require(flash11_2) public var position(default, never):String;
	public var quality(default, never):Int;
	public var width(default, never):Int;
	@:require(flash10_1) public static var isSupported(default, never):Bool;
	public static var names(default, never):Array<Dynamic>;
	#if air
	public static var permissionStatus(default, never):String;
	#end
	#else
	@:flash.property var activityLevel(get, never):Float;
	@:flash.property var bandwidth(get, never):Int;
	@:flash.property var currentFPS(get, never):Float;
	@:flash.property var fps(get, never):Float;
	@:flash.property var height(get, never):Int;
	@:flash.property var index(get, never):Int;
	@:flash.property var keyFrameInterval(get, never):Int;
	@:flash.property var loopback(get, never):Bool;
	@:flash.property var motionLevel(get, never):Int;
	@:flash.property var motionTimeout(get, never):Int;
	@:flash.property var muted(get, never):Bool;
	@:flash.property var name(get, never):String;
	@:flash.property @:require(flash11_2) var position(get, never):String;
	@:flash.property var quality(get, never):Int;
	@:flash.property var width(get, never):Int;
	@:flash.property @:require(flash10_1) static var isSupported(get, never):Bool;
	@:flash.property static var names(get, never):Array<Dynamic>;
	#if air
	@:flash.property static var permissionStatus(get, never):String;
	#end
	#end

	public function new():Void;
	@:require(flash11_4) public function copyToByteArray(rect:flash.geom.Rectangle, destination:flash.utils.ByteArray):Void;
	@:require(flash11_4) public function copyToVector(rect:flash.geom.Rectangle, destination:flash.Vector<UInt>):Void;
	@:require(flash11_4) public function drawToBitmapData(destination:flash.display.BitmapData):Void;
	public function setCursor(value:Bool):Void;
	public function setKeyFrameInterval(keyFrameInterval:Int):Void;
	public function setLoopback(compress:Bool = false):Void;
	public function setMode(width:Int, height:Int, fps:Float, favorArea:Bool = true):Void;
	public function setMotionLevel(motionLevel:Int, timeout:Int = 2000):Void;
	public function setQuality(bandwidth:Int, quality:Int):Void;
	@:ns("flash.media",internal) @:require(flash10_1) static function _scanHardware():Void;
	public static function getCamera(?name:String):Camera;
	#if air
	public function requestPermission():Void;
	#end

	#if (haxe_ver >= 4.3)
	private function get_activityLevel():Float;
	private function get_bandwidth():Int;
	private function get_currentFPS():Float;
	private function get_fps():Float;
	private function get_height():Int;
	private function get_index():Int;
	private function get_keyFrameInterval():Int;
	private function get_loopback():Bool;
	private function get_motionLevel():Int;
	private function get_motionTimeout():Int;
	private function get_muted():Bool;
	private function get_name():String;
	private function get_position():String;
	private function get_quality():Int;
	private function get_width():Int;
	private static function get_isSupported():Bool;
	private static function get_names():Array<Dynamic>;
	#if air
	private static function get_permissionStatus():String;
	#end
	#end
}
#else
typedef Camera = openfl.media.Camera;
#end

package flash.text.engine;

#if flash
import flash.events.EventDispatcher;

extern class ContentElement
{
	#if (haxe_ver < 4.3)
	public static var GRAPHIC_ELEMENT(default, never):UInt;
	public var elementFormat:ElementFormat;
	public var eventMirror:EventDispatcher;
	public var groupElement(default, never):GroupElement;
	public var rawText(default, never):String;
	// only TextElement has a setter: Haxe cannot declare it there
	public var text:String;
	public var textBlock(default, never):TextBlock;
	public var textBlockBeginIndex(default, never):Int;
	public var textRotation:TextRotation;
	#else
	public static final GRAPHIC_ELEMENT:UInt;
	@:flash.property public var elementFormat(get, set):ElementFormat;
	@:flash.property public var eventMirror(get, set):EventDispatcher;
	@:flash.property public var groupElement(get, never):GroupElement;
	@:flash.property public var rawText(get, never):String;
	// only TextElement has a setter: Haxe cannot declare it there
	@:flash.property public var text(get, set):String;
	@:flash.property public var textBlock(get, never):TextBlock;
	@:flash.property public var textBlockBeginIndex(get, never):Int;
	@:flash.property public var textRotation(get, set):TextRotation;
	#end
	public var userData:Dynamic;
	public function new(?elementFormat:ElementFormat, ?eventMirror:EventDispatcher, ?textRotation:TextRotation):Void;

	#if (haxe_ver >= 4.3)
	private function get_elementFormat():ElementFormat;
	private function get_eventMirror():EventDispatcher;
	private function get_groupElement():GroupElement;
	private function get_rawText():String;
	private function get_text():String;
	private function get_textBlock():TextBlock;
	private function get_textBlockBeginIndex():Int;
	private function get_textRotation():TextRotation;
	private function set_elementFormat(value:ElementFormat):ElementFormat;
	private function set_eventMirror(value:EventDispatcher):EventDispatcher;
	private function set_text(value:String):String;
	private function set_textRotation(value:TextRotation):TextRotation;
	#end
}
#else
typedef ContentElement = openfl.text.engine.ContentElement;
#end

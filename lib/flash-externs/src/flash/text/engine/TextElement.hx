package flash.text.engine;

#if flash
import flash.events.EventDispatcher;

@:final extern class TextElement extends ContentElement
{
	public function new(?text:String, ?elementFormat:ElementFormat, ?eventMirror:EventDispatcher, ?textRotation:TextRotation):Void;
	public function replaceText(beginIndex:Int, endIndex:Int, newText:String):Void;
}
#else
typedef TextElement = openfl.text.engine.TextElement;
#end

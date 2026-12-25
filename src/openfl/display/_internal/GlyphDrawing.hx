package openfl.display._internal;

#if !flash
#if lime
import lime.graphics.cairo.Cairo;
#end
#if (js && html5)
import js.html.CanvasRenderingContext2D;
#end

/**
	Glyphs that a Graphics draws. This class draws nothing: those that draw text extend it,
	so that a program without them has none of what finds and shapes their glyphs.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class GlyphDrawing
{
	public function new() {}

	#if lime_cairo
	/** Draws the glyphs with the origin of the display object at a point. **/
	public function renderCairo(cairo:Cairo, x:Float, y:Float):Void {}
	#end

	#if (js && html5)
	/** Draws the glyphs with the origin of the display object at a point. **/
	public function renderCanvas(context:CanvasRenderingContext2D, x:Float, y:Float):Void {}
	#end
}
#end

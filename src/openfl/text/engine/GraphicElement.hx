package openfl.text.engine;

#if !flash
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.EventDispatcher;

/**
	The GraphicElement class is a graphic in the text of a TextBlock or a GroupElement. It
	is one character of the text, U+FDEF.

	The element keeps `elementWidth` by `elementHeight` pixels free on the line, whatever
	the size of the graphic. The graphic is not clipped to them.

	@see `openfl.text.engine.TextBlock`
	@see `openfl.text.engine.GroupElement`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class GraphicElement extends ContentElement
{
	/**
		The height that the line keeps free for the graphic, in pixels.

		@default 15
	**/
	public var elementHeight(get, set):Float;

	/**
		The width that the line keeps free for the graphic, in pixels.

		@default 15
	**/
	public var elementWidth(get, set):Float;

	/**
		The display object that is shown, or `null` for an empty place in the text.

		The element puts the graphic into a container of its own, which the line then shows.
		So the graphic leaves the parent that it had, and its `x` and `y` move it away from
		its place on the line.

		@default null
	**/
	public var graphic(get, set):DisplayObject;

	// what a line adds as its child and moves to its place
	@:noCompletion private var __container:Sprite;
	@:noCompletion private var __elementHeight:Float;
	@:noCompletion private var __elementWidth:Float;
	@:noCompletion private var __graphic:DisplayObject;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(GraphicElement.prototype, {
			"elementHeight": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_elementHeight (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_elementHeight (v); }")
			},
			"elementWidth": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_elementWidth (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_elementWidth (v); }")
			},
			"graphic": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_graphic (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_graphic (v); }")
			}
		});
	}
	#end

	/**
		Creates a new GraphicElement object.

		@param graphic       The display object that is shown.
		@param elementWidth  The width that the line keeps free, in pixels.
		@param elementHeight The height that the line keeps free, in pixels.
		@param elementFormat The format of the element, which gives the baselines at which
		                     the graphic stands. It is locked from then on.
		@param eventMirror   The object that receives copies of the events of the lines.
		@param textRotation  The rotation of the element: a constant of TextRotation, except
		                     `AUTO`.

		@throws ArgumentError `textRotation` is no accepted constant (#2008).
	**/
	public function new(graphic:DisplayObject = null, elementWidth:Float = 15.0, elementHeight:Float = 15.0, elementFormat:ElementFormat = null,
			eventMirror:EventDispatcher = null, textRotation:TextRotation = ROTATE_0)
	{
		super(elementFormat, eventMirror, textRotation);

		__container = new Sprite();
		__elementWidth = elementWidth;
		__elementHeight = elementHeight;
		this.graphic = graphic;
	}

	@:noCompletion private override function __isFree():Bool
	{
		return __group == null && __block == null;
	}

	@:noCompletion private override function __rawLength():Int
	{
		return ContentElement.__GRAPHIC.length;
	}

	// Getters & Setters
	@:noCompletion private function get_elementHeight():Float
	{
		return __elementHeight;
	}

	@:noCompletion private function set_elementHeight(value:Float):Float
	{
		__elementHeight = value;
		__changed();
		return value;
	}

	@:noCompletion private function get_elementWidth():Float
	{
		return __elementWidth;
	}

	@:noCompletion private function set_elementWidth(value:Float):Float
	{
		__elementWidth = value;
		__changed();
		return value;
	}

	@:noCompletion private function get_graphic():DisplayObject
	{
		return __graphic;
	}

	@:noCompletion private function set_graphic(value:DisplayObject):DisplayObject
	{
		// the program may have moved the old one elsewhere in the meantime
		if (__graphic != null && __graphic.parent == __container) __container.removeChild(__graphic);
		if (value != null) __container.addChild(value);
		return __graphic = value;
	}

	@:noCompletion private override function get_rawText():String
	{
		return ContentElement.__GRAPHIC;
	}

	@:noCompletion private override function get_text():String
	{
		return "";
	}
}
#else
typedef GraphicElement = flash.text.engine.GraphicElement;
#end

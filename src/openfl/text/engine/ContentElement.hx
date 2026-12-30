package openfl.text.engine;

#if !flash
import openfl.errors.ReferenceError;
import openfl.events.EventDispatcher;
import openfl.text.engine._internal.EngineError;

/**
	The ContentElement class is the base class of the elements that make up the content
	of a text block: TextElement for text, GraphicElement for an image, and GroupElement
	for a group of elements. A text block holds its content in its `content` property.

	ContentElement cannot be instantiated: `new ContentElement()` throws an
	ArgumentError. A class of your own that extends it can, but neither a GroupElement
	nor a TextBlock accepts its objects.

	@see `openfl.text.engine.TextBlock.content`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.engine.ElementFormat)
@:access(openfl.text.engine.GroupElement)
@:access(openfl.text.engine.TextBlock)
class ContentElement
{
	/**
		The Unicode character that stands for a graphic element in `rawText`: U+FDEF.
	**/
	public static inline var GRAPHIC_ELEMENT:UInt = 0xFDEF;

	/**
		The format of the text of this element. For a graphic element it gives the
		baselines at which the graphic stands. A GroupElement does not pass its format on
		to its elements.

		An ElementFormat that is assigned to an element is locked from then on: to change
		the format of the element, change a clone and assign that. No line can be created
		from a TextElement or GraphicElement without a format.

		@default null
	**/
	public var elementFormat(get, set):ElementFormat;

	/**
		The object that receives copies of the events that lines dispatch where they show
		this element.

		@default null
	**/
	public var eventMirror(get, set):EventDispatcher;

	/**
		The group that this element is in, or `null`.
	**/
	public var groupElement(get, never):GroupElement;

	/**
		The text of this element as the text block counts it, with the character U+FDEF for
		each graphic element. It is `null` for a text element without text and for a group
		without elements.
	**/
	public var rawText(get, never):String;

	/**
		The text of this element, without the characters that stand for graphic elements.
		For a group it is the text of all of its elements.

		Only TextElement has a text that can be set. OpenFL declares the setter here
		because Haxe cannot add it in the subclass.

		@default null
		@throws ReferenceError It is set on another element than a TextElement (#1074).
	**/
	public var text(get, set):String;

	/**
		The text block that this element belongs to, also through its groups, or `null`.
	**/
	public var textBlock(get, never):TextBlock;

	/**
		The index in the text block of the first character of this element, or -1 if the
		element is in no text block.
	**/
	public var textBlockBeginIndex(get, never):Int;

	/**
		The rotation of the element as a unit. The baseline of the element turns with it, by
		which it differs from `ElementFormat.textRotation`, which turns each glyph. It takes
		the constants of the TextRotation class, except `AUTO`.

		@default TextRotation.ROTATE_0
		@throws ArgumentError The value is `TextRotation.AUTO` or no constant of
		                      TextRotation (#2008).
		@throws TypeError     The value is `null` (#2007).
	**/
	public var textRotation(get, set):TextRotation;

	/**
		Any data that the program wants to keep with the element. OpenFL does not use it.

		@default null
	**/
	public var userData:Dynamic;

	// the character of a graphic element, whose length is not 1 where a String holds bytes
	@:noCompletion private static inline var __GRAPHIC:String = "\uFDEF";

	// set by the text block on the element that is its content, and only there
	@:noCompletion private var __block:TextBlock;
	@:noCompletion private var __elementFormat:ElementFormat;
	@:noCompletion private var __eventMirror:EventDispatcher;
	@:noCompletion private var __group:GroupElement;
	@:noCompletion private var __textRotation:TextRotation;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(ContentElement.prototype, {
			"elementFormat": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_elementFormat (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_elementFormat (v); }")
			},
			"eventMirror": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_eventMirror (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_eventMirror (v); }")
			},
			"groupElement": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_groupElement (); }")
			},
			"rawText": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_rawText (); }")
			},
			"text": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_text (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_text (v); }")
			},
			"textBlock": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textBlock (); }")
			},
			"textBlockBeginIndex": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textBlockBeginIndex (); }")
			},
			"textRotation": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_textRotation (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_textRotation (v); }")
			}
		});
	}
	#end

	/**
		Called by the subclasses. ContentElement itself cannot be instantiated.

		@param elementFormat The format of the element.
		@param eventMirror   The object that receives copies of the events of the lines.
		@param textRotation  The rotation of the element.

		@throws ArgumentError The object is no subclass's (#2012), or `textRotation` is no
		                      accepted constant (#2008).
	**/
	public function new(elementFormat:ElementFormat = null, eventMirror:EventDispatcher = null, textRotation:TextRotation = ROTATE_0)
	{
		if (Type.getClass(this) == ContentElement) throw EngineError.noInstance("ContentElement");

		this.textRotation = textRotation;
		this.elementFormat = elementFormat;
		this.eventMirror = eventMirror;
	}

	/**
		Tells the text block that the text or the look has changed from this element on.
		Nothing of an element without text shows, so that lines stay valid then, also where the
		element had text before.
	**/
	@:noCompletion private function __changed():Void
	{
		var block = textBlock;
		if (block == null) return;
		if (__rawLength() > 0) block.__contentChanged(textBlockBeginIndex);
		else
			block.__textRemoved(textBlockBeginIndex);
	}

	/**
		Whether a group or a text block can take the element: it is of one of the classes
		of this package, and in no group or block yet.
	**/
	@:noCompletion private function __isFree():Bool
	{
		return false;
	}

	/**
		The length of `rawText`, without putting the text together.
	**/
	@:noCompletion private function __rawLength():Int
	{
		return 0;
	}

	// Getters & Setters
	@:noCompletion private function get_elementFormat():ElementFormat
	{
		return __elementFormat;
	}

	@:noCompletion private function set_elementFormat(value:ElementFormat):ElementFormat
	{
		if (value != null) value.__locked = true;
		__elementFormat = value;
		__changed();
		return value;
	}

	@:noCompletion private function get_eventMirror():EventDispatcher
	{
		return __eventMirror;
	}

	@:noCompletion private function set_eventMirror(value:EventDispatcher):EventDispatcher
	{
		return __eventMirror = value;
	}

	@:noCompletion private function get_groupElement():GroupElement
	{
		return __group;
	}

	@:noCompletion private function get_rawText():String
	{
		return null;
	}

	@:noCompletion private function get_text():String
	{
		return null;
	}

	@:noCompletion private function set_text(value:String):String
	{
		throw new ReferenceError("Error #1074: Illegal write to read-only property text on flash.text.engine."
			+ Type.getClassName(Type.getClass(this)).split(".").pop() + ".",
			1074);
	}

	@:noCompletion private function get_textBlock():TextBlock
	{
		var element = this;
		while (element.__group != null) element = element.__group;
		return element.__block;
	}

	@:noCompletion private function get_textBlockBeginIndex():Int
	{
		if (textBlock == null) return -1;

		var index = 0;
		var element = this;
		while (element.__group != null)
		{
			for (sibling in element.__group.__elements)
			{
				if (sibling == element) break;
				index += sibling.__rawLength();
			}
			element = element.__group;
		}
		return index;
	}

	@:noCompletion private function get_textRotation():TextRotation
	{
		return __textRotation;
	}

	@:noCompletion private function set_textRotation(value:TextRotation):TextRotation
	{
		if (value != ROTATE_0 && value != ROTATE_90 && value != ROTATE_180 && value != ROTATE_270) throw EngineError.constant("textRotation", value);
		__textRotation = value;
		__changed();
		return value;
	}
}
#else
typedef ContentElement = flash.text.engine.ContentElement;
#end

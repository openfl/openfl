package openfl.text.engine;

#if !flash
import openfl.events.EventDispatcher;
import openfl.text.engine._internal.EngineError;

/**
	The TextElement class is a string of formatted text. Assign it to the `content`
	property of a TextBlock to create lines from it, or put it into a GroupElement to
	combine it with other text and with graphics.

	@see `openfl.text.engine.TextBlock`
	@see `openfl.text.engine.GroupElement`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.engine.TextBlock)
@:final class TextElement extends ContentElement
{
	@:noCompletion private var __text:String;

	/**
		Creates a new TextElement object.

		@param text          The text of the element.
		@param elementFormat The format of the text. It is locked from then on.
		@param eventMirror   The object that receives copies of the events of the lines.
		@param textRotation  The rotation of the element: a constant of TextRotation, except
		                     `AUTO`.

		@throws ArgumentError `textRotation` is no accepted constant (#2008).
	**/
	public function new(text:String = null, elementFormat:ElementFormat = null, eventMirror:EventDispatcher = null, textRotation:TextRotation = ROTATE_0)
	{
		super(elementFormat, eventMirror, textRotation);
		__text = text;
	}

	/**
		Replaces the characters from `beginIndex` up to, but not including, `endIndex`.

		To insert text, give the same value for both. To delete text, pass `null` or an
		empty string for `newText`.

		All lines of the text block become invalid, unless nothing is replaced with nothing.

		@param beginIndex The index in the text of this element of the first character that is
		                  replaced.
		@param endIndex   The index after the last one that is replaced.
		@param newText    The new text.

		@throws RangeError An index is below 0 or above the length of the text (#2006), unless
		                   nothing is replaced with nothing.
	**/
	public function replaceText(beginIndex:Int, endIndex:Int, newText:String):Void
	{
		var isNothing = beginIndex == endIndex && (newText == null || newText == "");
		if (isNothing && __text != null) return;

		var length = __rawLength();
		if (beginIndex < 0 || beginIndex > length || endIndex < 0 || endIndex > length) throw EngineError.index();
		if (isNothing)
		{
			// an element without a text has an empty one then
			__text = newText;
			return;
		}
		if (newText == null) newText = "";

		var old = __text == null ? "" : __text;
		__text = old.substr(0, beginIndex) + newText + old.substr(endIndex);

		// AIR makes the lines before the element invalid too, as it does for no other change
		var block = textBlock;
		if (block != null) block.__contentChanged(0);
	}

	@:noCompletion private override function __isFree():Bool
	{
		return __group == null && __block == null;
	}

	@:noCompletion private override function __rawLength():Int
	{
		return __text == null ? 0 : __text.length;
	}

	// Getters & Setters
	@:noCompletion private override function get_rawText():String
	{
		return __text;
	}

	@:noCompletion private override function get_text():String
	{
		return __text;
	}

	@:noCompletion private override function set_text(value:String):String
	{
		__text = value;
		var block = textBlock;
		if (block != null)
		{
			// lines stay valid where nothing is left at the place of the text or after it, as when a group loses its last elements
			var begin = textBlockBeginIndex;
			block.__contentChanged(begin < block.content.__rawLength() ? begin : -1);
		}
		return value;
	}
}
#else
typedef TextElement = flash.text.engine.TextElement;
#end

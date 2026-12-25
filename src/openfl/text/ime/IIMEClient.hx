package openfl.text.ime;

#if !flash
import openfl.geom.Rectangle;
import openfl.Vector;

/**
	The interface of an object that edits text and shows in it what a user
	composes with an input method editor (IME). A TextField does without it. A
	component that draws text by itself implements it, and sets the `imeClient`
	property of the `imeStartComposition` event to the object.

	The indices count the characters of the client's text, except in
	`updateComposition()`, which counts from the start of the composition.

	@see `openfl.events.IMEEvent.imeClient`
	@see `openfl.events.IMEEvent.IME_START_COMPOSITION`
**/
interface IIMEClient
{
	/**
		The index at which the text that is being composed ends.
	**/
	public var compositionEndIndex(get, never):Int;

	/**
		The index at which the text that is being composed starts.
	**/
	public var compositionStartIndex(get, never):Int;

	/**
		The index of the end of the selection that moves as it is extended.
	**/
	public var selectionActiveIndex(get, never):Int;

	/**
		The index of the end of the selection that stays as it is extended.
	**/
	public var selectionAnchorIndex(get, never):Int;

	/**
		Whether the lines of the text are vertical.
	**/
	public var verticalTextLayout(get, never):Bool;

	/**
		Called when the composition is over, by the user or by
		`IME.compositionAbandoned()`. The client removes the text it showed for
		it. Text that the user has entered comes in a `textInput` event right
		after this call.

		@param text              The text of the composition as it is entered.
		@param preserveSelection Whether the client leaves the selection where
								 it is.
	**/
	public function confirmComposition(text:String = null, preserveSelection:Bool = false):Void;

	/**
		Returns the area that a range of characters covers, next to which the
		IME shows its window.

		@param startIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one.
		@return The area, in the coordinates of the object that has the focus,
				or `null` if an index is not valid.
	**/
	public function getTextBounds(startIndex:Int, endIndex:Int):Rectangle;

	/**
		Returns the characters of a range.

		@param startIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one.
		@return The characters, or `null` if an index is not valid.
	**/
	public function getTextInRange(startIndex:Int, endIndex:Int):String;

	/**
		Sets the selection.

		@param anchorIndex The index of the end that stays as the selection is
						   extended.
		@param activeIndex The index of the end that moves.
	**/
	public function selectRange(anchorIndex:Int, activeIndex:Int):Void;

	/**
		Called each time the composition changes. The client puts `text` in
		place of what it showed for the composition before.

		On the Flash target, a class that implements this interface declares
		`attributes` as a `flash.Vector`.

		@param text                  All the text of the composition.
		@param attributes            The clauses of the composition.
		@param compositionStartIndex Where the part that is being changed, or the
									 caret of the IME, starts, counted from the
									 start of the composition.
		@param compositionEndIndex   Where that part ends, counted from the start
									 of the composition.
	**/
	public function updateComposition(text:String, attributes:Vector<CompositionAttributeRange>, compositionStartIndex:Int, compositionEndIndex:Int):Void;

	@:noCompletion private function get_compositionEndIndex():Int;
	@:noCompletion private function get_compositionStartIndex():Int;
	@:noCompletion private function get_selectionActiveIndex():Int;
	@:noCompletion private function get_selectionAnchorIndex():Int;
	@:noCompletion private function get_verticalTextLayout():Bool;
}
#else
typedef IIMEClient = flash.text.ime.IIMEClient;
#end

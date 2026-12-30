package openfl.text.engine;

#if !flash
import openfl.Vector;
import openfl.events.EventDispatcher;
import openfl.text.engine._internal.EngineError;

/**
	The GroupElement class groups TextElement, GraphicElement and other GroupElement
	objects, so that a TextBlock can hold them as one content.

	An element can be in one group only, and in a group only once. The formats of the
	elements count, not that of the group.

	@see `openfl.text.engine.TextBlock`
	@see `openfl.text.engine.TextElement`
	@see `openfl.text.engine.GraphicElement`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.text.engine.ContentElement)
@:access(openfl.text.engine.TextBlock)
@:access(openfl.text.engine.TextElement)
@:final class GroupElement extends ContentElement
{
	/**
		The number of elements in the group. Elements inside a nested group count as one, the
		group.
	**/
	public var elementCount(get, never):Int;

	@:noCompletion private var __elements:Array<ContentElement>;
	// AIR tells a group that lost its elements one by one from one that has none
	@:noCompletion private var __isEmptied:Bool = false;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped global.Object.defineProperties(GroupElement.prototype, {
			"elementCount": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_elementCount (); }")
			}
		});
	}
	#end

	/**
		Creates a new GroupElement object.

		@param elements      The elements of the group. The group does not keep the Vector.
		@param elementFormat The format of the group, which its elements do not take over. It
		                     is locked from then on.
		@param eventMirror   The object that receives copies of the events of the lines.
		@param textRotation  The rotation of the group as a unit: a constant of TextRotation,
		                     except `AUTO`.

		@throws ArgumentError An element is `null`, there twice, or already in a group or a
		                      text block (#2004), or `textRotation` is no accepted constant
		                      (#2008).
	**/
	public function new(elements:Vector<ContentElement> = null, elementFormat:ElementFormat = null, eventMirror:EventDispatcher = null,
			textRotation:TextRotation = ROTATE_0)
	{
		super(elementFormat, eventMirror, textRotation);

		__elements = [];
		setElements(elements);
	}

	/**
		Returns the element at an index in the group.

		@param index The index of the element, from 0.

		@throws RangeError There is no element at the index (#2006).
	**/
	public function getElementAt(index:Int):ContentElement
	{
		if (index < 0 || index >= __elements.length) throw EngineError.index();
		return __elements[index];
	}

	/**
		Returns the element that holds a character. For a character inside a nested group it
		is that group.

		@param charIndex The index of the character in the `rawText` of this group.

		@throws RangeError The group has no such character (#2006).
	**/
	public function getElementAtCharIndex(charIndex:Int):ContentElement
	{
		if (charIndex >= 0)
		{
			var end = 0;
			for (element in __elements)
			{
				end += element.__rawLength();
				if (charIndex < end) return element;
			}
		}
		throw EngineError.index();
	}

	/**
		Returns the index of an element in the group, or -1 if it is not directly in it.

		@param element The element to look for.
	**/
	public function getElementIndex(element:ContentElement):Int
	{
		return __elements.indexOf(element);
	}

	/**
		Puts a range of the elements into a new group, which takes their place. The text does
		not change, and lines stay valid. With the same value for both indices it inserts an
		empty group.

		@param beginIndex The index of the first element that is grouped.
		@param endIndex   The index after the last one that is grouped.

		@return The new group. It has no format.

		@throws RangeError An index is out of range, or the first is above the second
		                   (#2006).
	**/
	public function groupElements(beginIndex:Int, endIndex:Int):GroupElement
	{
		__checkRange(beginIndex, endIndex);

		var group = new GroupElement();
		group.__elements = __elements.splice(beginIndex, endIndex - beginIndex);
		for (element in group.__elements) element.__group = group;
		__elements.insert(beginIndex, group);
		group.__group = this;
		return group;
	}

	/**
		Merges a range of text elements into the first of them, which keeps its format and its
		other properties. The others leave the group. With the same value for both indices
		nothing changes.

		@param beginIndex The index of the first element that is merged.
		@param endIndex   The index after the last one that is merged.

		@return The element at `beginIndex`, with the text of all of them.

		@throws ArgumentError An element in the range is no TextElement (#2004).
		@throws RangeError    An index is out of range, or the first is above the second
		                      (#2006).
	**/
	public function mergeTextElements(beginIndex:Int, endIndex:Int):TextElement
	{
		__checkRange(beginIndex, endIndex);

		var first = __textElementAt(beginIndex);
		if (beginIndex == endIndex) return first;

		var text = "";
		for (i in beginIndex...endIndex)
		{
			var part = __textElementAt(i).__text;
			if (part != null) text += part;
		}

		for (element in __elements.splice(beginIndex + 1, endIndex - beginIndex - 1)) element.__group = null;
		first.text = text;
		return first;
	}

	/**
		Replaces the elements from `beginIndex` up to, but not including, `endIndex`.

		To insert elements, give the same value for both. To delete elements, pass `null` for
		`newElements`.

		Lines stay valid up to the replaced elements. Inserted elements only make the lines
		of what follows this group invalid, so that lines can be added for elements that are
		added at the end.

		@param beginIndex  The index of the first element that is replaced.
		@param endIndex    The index after the last one that is replaced.
		@param newElements The elements to insert. The group does not keep the Vector.

		@return The elements that were taken out, or `null` if there is nothing to take out and
		        nothing to insert.

		@throws ArgumentError An element is `null`, there twice, or already in a group or a text
		                      block, those that this call would take out too (#2004).
		@throws RangeError    An index is out of range, or the first is above the second
		                      (#2006).
	**/
	public function replaceElements(beginIndex:Int, endIndex:Int, newElements:Vector<ContentElement>):Vector<ContentElement>
	{
		var count = newElements == null ? 0 : newElements.length;
		if (count == 0 && beginIndex == endIndex) return null;

		if (count > 0) __adopt(newElements);
		if (beginIndex < 0 || endIndex > __elements.length || beginIndex > endIndex)
		{
			for (i in 0...count) newElements[i].__group = null;
			throw EngineError.index();
		}

		// AIR 32 leaves the lines of an insertion valid, but not those of what follows the group,
		// which it looks for where that stood before
		var block = textBlock;
		var next = __next();
		var changed = next == null ? -1 : next.textBlockBeginIndex;
		var wasEmpty = __elements.length == 0;

		var removed = new Vector<ContentElement>();
		for (element in __elements.splice(beginIndex, endIndex - beginIndex))
		{
			element.__group = null;
			removed.push(element);
		}
		for (i in 0...count) __elements.insert(beginIndex + i, newElements[i]);
		__isEmptied = true;

		if (block != null && !(wasEmpty && __rawLength() == 0))
		{
			if (beginIndex < endIndex)
			{
				if (beginIndex < __elements.length) next = __elements[beginIndex];
				changed = next == null ? -1 : next.textBlockBeginIndex;
			}
			block.__contentChanged(changed);
		}
		return removed;
	}

	/**
		Replaces all elements of the group.

		As in AIR 32, an empty Vector leaves the elements as they are. Pass `null` to empty the
		group.

		@param value The new elements. The group does not keep the Vector.

		@throws ArgumentError An element is `null`, there twice, or already in a group or a text
		                      block, those of this group too (#2004).
	**/
	public function setElements(value:Vector<ContentElement>):Void
	{
		if (value != null) __adopt(value);
		if (value == null || value.length > 0)
		{
			for (element in __elements) element.__group = null;
			__elements = [];
			__isEmptied = false;
			if (value != null)
			{
				for (element in value) __elements.push(element);
			}
		}
		__changed();
	}

	/**
		Splits a text element in two. The text does not change, and lines stay valid.

		A new element with the same format takes the text before `splitIndex`. The old one
		keeps the rest and its other properties, and stands after it.

		@param elementIndex The index of the text element in the group.
		@param splitIndex   The index in its text of the first character of the second part.

		@return The second part, which is the element that was split.

		@throws ArgumentError The element is no TextElement (#2004).
		@throws RangeError    `elementIndex` is out of range, or `splitIndex` is no index of a
		                      character of the element (#2006).
	**/
	public function splitTextElement(elementIndex:Int, splitIndex:Int):TextElement
	{
		if (elementIndex < 0 || elementIndex >= __elements.length) throw EngineError.index();

		var element = __textElementAt(elementIndex);
		if (splitIndex < 0 || splitIndex >= element.__rawLength()) throw EngineError.index();

		var first = new TextElement(element.__text.substr(0, splitIndex), element.__elementFormat);
		element.__text = element.__text.substr(splitIndex);
		__elements.insert(elementIndex, first);
		first.__group = this;
		return element;
	}

	/**
		Puts the elements of a nested group in its place. The text does not change, and lines
		stay valid. The nested group leaves this one and is empty afterwards. If it was empty
		before, nothing changes.

		@param groupIndex The index of the nested group in this one.

		@throws ArgumentError The element is no GroupElement (#2004).
		@throws RangeError    `groupIndex` is out of range (#2006).
	**/
	public function ungroupElements(groupIndex:Int):Void
	{
		var element = getElementAt(groupIndex);
		if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end(element, GroupElement)) throw EngineError.invalid();

		var group:GroupElement = cast element;
		if (group.__elements.length == 0) return;

		__elements.splice(groupIndex, 1);
		for (i in 0...group.__elements.length)
		{
			group.__elements[i].__group = this;
			__elements.insert(groupIndex + i, group.__elements[i]);
		}
		group.__group = null;
		group.__elements = [];
	}

	/**
		Makes this the group of all of the elements, or of none and throws.
	**/
	@:noCompletion private function __adopt(elements:Vector<ContentElement>):Void
	{
		var root:ContentElement = this;
		while (root.__group != null) root = root.__group;

		for (i in 0...elements.length)
		{
			var element = elements[i];
			// AIR lets a group into one that is inside it, and then has no end to its text
			if (element == null || element == root || !element.__isFree())
			{
				for (j in 0...i) elements[j].__group = null;
				throw EngineError.invalid();
			}
			element.__group = this;
		}
	}

	@:noCompletion private function __checkRange(beginIndex:Int, endIndex:Int):Void
	{
		if (beginIndex < 0 || beginIndex >= __elements.length || endIndex > __elements.length || beginIndex > endIndex) throw EngineError.index();
	}

	@:noCompletion private override function __isFree():Bool
	{
		return __group == null && __block == null;
	}

	/**
		The element that follows this group in the text block, or `null`.
	**/
	@:noCompletion private function __next():ContentElement
	{
		var group = this;
		while (group.__group != null)
		{
			var siblings = group.__group.__elements;
			var index = siblings.indexOf(group) + 1;
			if (index < siblings.length) return siblings[index];
			group = group.__group;
		}
		return null;
	}

	@:noCompletion private override function __rawLength():Int
	{
		var length = 0;
		for (element in __elements) length += element.__rawLength();
		return length;
	}

	@:noCompletion private function __textElementAt(index:Int):TextElement
	{
		var element = __elements[index];
		if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end(element, TextElement)) throw EngineError.invalid();
		return cast element;
	}

	// Getters & Setters
	@:noCompletion private function get_elementCount():Int
	{
		return __elements.length;
	}

	@:noCompletion private override function get_rawText():String
	{
		if (__elements.length == 0) return __isEmptied ? "" : null;

		var rawText = "";
		for (element in __elements)
		{
			var part = element.rawText;
			if (part != null) rawText += part;
		}
		return rawText;
	}

	@:noCompletion private override function get_text():String
	{
		if (__elements.length == 0) return __isEmptied ? "" : null;

		// as long as there are no characters, the last element decides between an empty text and none, as in Flash
		var text:String = null;
		for (element in __elements)
		{
			var part = element.text;
			if (text == null || text == "") text = part;
			else if (part != null) text += part;
		}
		return text;
	}
}
#else
typedef GroupElement = flash.text.engine.GroupElement;
#end

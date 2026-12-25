package openfl.text;

#if !flash
import openfl.display.DisplayObjectContainer;
import openfl.errors.TypeError;

/**
	The TextSnapshot class gives the static text of a display object container,
	which is the text of its StaticText children. Use it to find, read and
	select such text. The `textSnapshot` property of the container creates it,
	with the text the container has at that time.

	Outside of Flash Player and AIR, static text comes only from libraries that
	create StaticText objects. Those hold their characters, but not where each
	one is or how it looks. `getTextRunInfo()` therefore lists nothing,
	`hitTestTextNearPos()` finds no character, and a selection is kept but not
	drawn.

	@see `openfl.display.DisplayObjectContainer.textSnapshot`
	@see `openfl.text.StaticText`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TextSnapshot
{
	/**
		The number of characters in the snapshot.
	**/
	public var charCount(get, never):Int;

	@:noCompletion private var __selected:Array<Bool>;
	@:noCompletion private var __text:String;
	// The indices at which the text of another StaticText begins
	@:noCompletion private var __textStarts:Array<Int>;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(TextSnapshot.prototype, "charCount", {
			get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_charCount (); }")
		});
	}
	#end

	@:noCompletion private function new(container:DisplayObjectContainer)
	{
		__selected = [];
		__text = "";
		__textStarts = [];

		for (i in 0...container.numChildren)
		{
			var child = container.getChildAt(i);
			if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (child, StaticText)) continue;

			var text = cast(child, StaticText).text;
			if (text == null || text == "") continue;

			if (__text != "") __textStarts.push(__text.length);
			__text += text;
		}

		for (i in 0...__text.length)
		{
			__selected.push(false);
		}
	}

	/**
		Searches for text, and returns where it is first found.

		@param beginIndex    The index of the character to start at.
		@param textToFind    The text to search for.
		@param caseSensitive Whether a letter has to be found in the same case.
		@return The index of the first character of the first match, or -1 if
				there is none.
		@throws TypeError `textToFind` is `null`.
	**/
	public function findText(beginIndex:Int, textToFind:String, caseSensitive:Bool):Int
	{
		if (textToFind == null)
		{
			throw new TypeError("Error #2007: Parameter textToFind must be non-null.", 2007);
		}

		if (textToFind == "") return -1;
		if (beginIndex < 0) beginIndex = 0;

		return caseSensitive ? __text.indexOf(textToFind, beginIndex) : __text.toLowerCase().indexOf(textToFind.toLowerCase(), beginIndex);
	}

	/**
		Indicates whether any character of a range is selected.

		@param beginIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one. If it is
						  not above `beginIndex`, the range has one character.
		@return Whether `setSelected()` selected at least one of the characters.
	**/
	public function getSelected(beginIndex:Int, endIndex:Int):Bool
	{
		beginIndex = __getBegin(beginIndex);

		for (i in beginIndex...__getEnd(beginIndex, endIndex))
		{
			if (__selected[i]) return true;
		}

		return false;
	}

	/**
		Returns the characters that `setSelected()` selected.

		@param includeLineEndings Whether a line break is put where one
								  StaticText object ends and another begins.
		@return The characters, or an empty string if none are selected.
	**/
	public function getSelectedText(includeLineEndings:Bool = false):String
	{
		return __getText(0, __text.length, includeLineEndings, true);
	}

	/**
		Returns the characters of a range.

		@param beginIndex         The index of the first character of the range.
		@param endIndex           The index of the character after the last one.
								  If it is not above `beginIndex`, the range has
								  one character.
		@param includeLineEndings Whether a line break is put where one
								  StaticText object ends and another begins.
		@return The characters, or an empty string if there are none.
	**/
	public function getText(beginIndex:Int, endIndex:Int, includeLineEndings:Bool = false):String
	{
		beginIndex = __getBegin(beginIndex);
		return __getText(beginIndex, __getEnd(beginIndex, endIndex), includeLineEndings, false);
	}

	/**
		Lists how the characters of a range look and where they are.

		@param beginIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one.
		@return An object for each character. Outside of Flash Player and AIR,
				where this is not known, an empty array.
	**/
	public function getTextRunInfo(beginIndex:Int, endIndex:Int):Array<Dynamic>
	{
		return [];
	}

	/**
		Finds the character at a point, or near one.

		@param x           The _x_ coordinate of the point in the container.
		@param y           The _y_ coordinate of the point in the container.
		@param maxDistance How far from the point the character may be.
		@return The index of the character nearest to the point, or -1 if there
				is none. Outside of Flash Player and AIR, where it is not known
				where the characters are, always -1.
	**/
	public function hitTestTextNearPos(x:Float, y:Float, maxDistance:Float = 0):Float
	{
		return -1;
	}

	/**
		Sets the color that selected characters are highlighted with. It has no
		effect outside of Flash Player and AIR, which do not draw the selection.

		@param hexColor The color, such as `0xFFFF00` for yellow.
	**/
	public function setSelectColor(hexColor:UInt = 0xFFFF00):Void {}

	/**
		Selects the characters of a range, or takes them out of the selection.

		@param beginIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one. If it is
						  not above `beginIndex`, the range has one character.
		@param select     Whether the characters are to be selected.
	**/
	public function setSelected(beginIndex:Int, endIndex:Int, select:Bool):Void
	{
		beginIndex = __getBegin(beginIndex);

		for (i in beginIndex...__getEnd(beginIndex, endIndex))
		{
			__selected[i] = select;
		}
	}

	@:noCompletion private inline function __getBegin(beginIndex:Int):Int
	{
		return beginIndex < 0 ? 0 : beginIndex;
	}

	@:noCompletion private function __getEnd(beginIndex:Int, endIndex:Int):Int
	{
		if (endIndex <= beginIndex) endIndex = beginIndex + 1;
		return endIndex > __text.length ? __text.length : endIndex;
	}

	@:noCompletion private function __getText(beginIndex:Int, endIndex:Int, includeLineEndings:Bool, selectedOnly:Bool):String
	{
		var result = "";

		for (i in beginIndex...endIndex)
		{
			if (selectedOnly && !__selected[i]) continue;
			if (includeLineEndings && result != "" && __textStarts.indexOf(i) != -1) result += "\n";
			result += __text.charAt(i);
		}

		return result;
	}

	@:noCompletion private function get_charCount():Int
	{
		return __text.length;
	}
}
#else
typedef TextSnapshot = flash.text.TextSnapshot;
#end

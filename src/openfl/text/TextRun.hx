package openfl.text;

#if !flash
/**
	The TextRun class describes a range of characters of a text field that
	have the same formatting.

	@see `openfl.text.TextField.getTextRuns()`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class TextRun
{
	/**
		The index of the first character of the range.
	**/
	public var beginIndex:Int;

	/**
		The index of the character after the last one of the range.
	**/
	public var endIndex:Int;

	/**
		The formatting of the range. It is a copy: a change to it does not
		change the text field.
	**/
	public var textFormat:TextFormat;

	/**
		Creates a TextRun object.

		@param beginIndex The index of the first character of the range.
		@param endIndex   The index of the character after the last one of the
						  range.
		@param textFormat The formatting of the range.
	**/
	public function new(beginIndex:Int, endIndex:Int, textFormat:TextFormat)
	{
		this.beginIndex = beginIndex;
		this.endIndex = endIndex;
		this.textFormat = textFormat;
	}
}
#else
typedef TextRun = flash.text.TextRun;
#end

package openfl.text;

#if !flash
/**
	The TextInteractionMode class provides the values of the
	`textInteractionMode` property of the TextField class.

	@see `openfl.text.TextField.textInteractionMode`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TextInteractionMode(String) from String to String
{
	/**
		The mode a text field is in at first, in which a user can edit and scroll
		the text.
	**/
	public var NORMAL = "normal";

	/**
		The mode in which a user of a touch screen selects text, and the text
		field does not scroll.
	**/
	public var SELECTION = "selection";
}
#else
typedef TextInteractionMode = flash.text.TextInteractionMode;
#end

package openfl.display;

#if !flash
/**
	The FocusDirection class enumerates values to be used for the `direction`
	parameter of the `assignFocus()` method of a Stage object and for the
	`direction` property of a FocusEvent object.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract FocusDirection(String) from String to String
{
	/**
		Indicates that focus should be given to the object at the end of the
		reading order.
	**/
	public var BOTTOM = "bottom";

	/**
		Indicates that focus object within the interactive object should not
		change.
	**/
	public var NONE = "none";

	/**
		Indicates that focus should be given to the object at the beginning of
		the reading order.
	**/
	public var TOP = "top";
}
#else
#if air
typedef FocusDirection = flash.display.FocusDirection;
#end
#end

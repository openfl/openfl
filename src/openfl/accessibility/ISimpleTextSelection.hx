package openfl.accessibility;

#if !flash
/**
	The ISimpleTextSelection interface can be used to add support for the
	selection of text to an AccessibilityImplementation.
**/
interface ISimpleTextSelection
{
	/**
		The zero-based character index of the active end of the selection: the
		one that moves when the selection is extended.
	**/
	public var selectionActiveIndex(get, never):Int;

	/**
		The zero-based character index of the end of the selection that stays
		where it is when the selection is extended.
	**/
	public var selectionAnchorIndex(get, never):Int;
}
#else
typedef ISimpleTextSelection = flash.accessibility.ISimpleTextSelection;
#end

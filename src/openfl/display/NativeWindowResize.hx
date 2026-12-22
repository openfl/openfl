package openfl.display;

#if (!flash && sys && (!flash_doc_gen || air_doc_gen))
/**
	The NativeWindowResize class defines constants for the `edgeOrCorner`
	parameter of the NativeWindow `startResize()` method.

	@see `openfl.display.NativeWindow.startResize()`
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NativeWindowResize(String) from String to String
{
	/**
		Resizes from the bottom edge.
	**/
	public var BOTTOM = "B";

	/**
		Resizes from the bottom-left corner.
	**/
	public var BOTTOM_LEFT = "BL";

	/**
		Resizes from the bottom-right corner.
	**/
	public var BOTTOM_RIGHT = "BR";

	/**
		Resizes from the left edge.
	**/
	public var LEFT = "L";

	/**
		Does not resize.
	**/
	public var NONE = "";

	/**
		Resizes from the right edge.
	**/
	public var RIGHT = "R";

	/**
		Resizes from the top edge.
	**/
	public var TOP = "T";

	/**
		Resizes from the top-left corner.
	**/
	public var TOP_LEFT = "TL";

	/**
		Resizes from the top-right corner.
	**/
	public var TOP_RIGHT = "TR";
}
#else
#if air
typedef NativeWindowResize = flash.display.NativeWindowResize;
#end
#end

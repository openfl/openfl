package openfl.desktop;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The NativeDragActions class defines string constants for the names of the
	drag-and-drop actions, which tell what becomes of dragged data once it is
	dropped: it is copied, moved or linked to.

	They are the values of `NativeDragManager.dropAction` and of the `dropAction`
	property of the NativeDragEvent objects. The runtime only passes the action
	on: copying, moving or linking the data is up to the objects that take part.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract NativeDragActions(String) from String to String
{
	/**
		The copy action.
	**/
	public var COPY = "copy";

	/**
		The link action.
	**/
	public var LINK = "link";

	/**
		The move action.
	**/
	public var MOVE = "move";

	/**
		No action, as while nothing accepts the drop, or once the drag has been
		canceled.
	**/
	public var NONE = "none";
}
#else
#if air
typedef NativeDragActions = flash.desktop.NativeDragActions;
#end
#end

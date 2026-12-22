package openfl.desktop;

#if (!flash && (!flash_doc_gen || air_doc_gen))
/**
	The NativeDragOptions class specifies which drag-and-drop actions the source
	of a drag operation allows.

	A NativeDragOptions object is given to `NativeDragManager.doDrag()`, and an
	object that accepts the drop reads it from the `allowedActions` property of
	the events it is sent. Every action is allowed unless you change it. A drop
	target must choose one of the allowed actions: a drop with another action is
	refused.

	@see `openfl.desktop.NativeDragManager`
	@see `openfl.events.NativeDragEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class NativeDragOptions
{
	/**
		Whether a drop target may copy the dragged data.
	**/
	public var allowCopy:Bool = true;

	/**
		Whether a drop target may make a link to the dragged data.
	**/
	public var allowLink:Bool = true;

	/**
		Whether a drop target may move the dragged data.
	**/
	public var allowMove:Bool = true;

	/**
		Creates a NativeDragOptions object that allows every action.
	**/
	public function new() {}

	/**
		Returns a string with the properties of the object.
	**/
	public function toString():String
	{
		return '[NativeDragOptions allowCopy=$allowCopy,allowMove=$allowMove,allowLink=$allowLink]';
	}
}
#else
#if air
typedef NativeDragOptions = flash.desktop.NativeDragOptions;
#end
#end

package openfl.ui;

#if !flash
/**
	The ContextMenuBuiltInItems class describes the items that Flash Player adds to
	a context menu by itself. Set a property to `false` to hide an item, or call
	the `hideBuiltInItems()` method of the ContextMenu to hide all of them.

	_OpenFL target support:_ The properties are kept, but OpenFL has none of these
	items, and displays none, as Adobe AIR does.

	@see `openfl.ui.ContextMenu.builtInItems`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class ContextMenuBuiltInItems
{
	/**
		Whether the menu has Forward and Back, for the frames of a SWF file with more than one.
	**/
	public var forwardAndBack:Bool;

	/**
		Whether the menu has Loop.
	**/
	public var loop:Bool;

	/**
		Whether the menu has Play.
	**/
	public var play:Bool;

	/**
		Whether the menu has Print.
	**/
	public var print:Bool;

	/**
		Whether the menu has Quality.
	**/
	public var quality:Bool;

	/**
		Whether the menu has Rewind.
	**/
	public var rewind:Bool;

	/**
		Whether the menu has Save, which Shockmachine has.
	**/
	public var save:Bool;

	/**
		Whether the menu has Zoom In, Zoom Out, 100% and Show All.
	**/
	public var zoom:Bool;

	/**
		Creates a new ContextMenuBuiltInItems object, whose properties are all `true`.
	**/
	public function new()
	{
		forwardAndBack = true;
		loop = true;
		play = true;
		print = true;
		quality = true;
		rewind = true;
		save = true;
		zoom = true;
	}

	/**
		Creates a copy of this object.
	**/
	public function clone():ContextMenuBuiltInItems
	{
		var items = new ContextMenuBuiltInItems();
		items.forwardAndBack = forwardAndBack;
		items.loop = loop;
		items.play = play;
		items.print = print;
		items.quality = quality;
		items.rewind = rewind;
		items.save = save;
		items.zoom = zoom;
		return items;
	}
}
#else
typedef ContextMenuBuiltInItems = flash.ui.ContextMenuBuiltInItems;
#end

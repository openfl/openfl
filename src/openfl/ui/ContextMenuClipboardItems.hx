package openfl.ui;

#if !flash
/**
	The ContextMenuClipboardItems class says which items of the clipboard menu are
	enabled. A ContextMenu displays them when its `clipboardMenu` is `true`.

	A program usually sets them in a listener of the `menuSelect` event of the menu,
	to what can be done with the current selection.

	@see `openfl.ui.ContextMenu.clipboardItems`
	@see `openfl.ui.ContextMenu.clipboardMenu`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class ContextMenuClipboardItems
{
	/**
		Whether Delete is enabled. The default is `false`.
	**/
	public var clear:Bool;

	/**
		Whether Copy is enabled. The default is `false`.
	**/
	public var copy:Bool;

	/**
		Whether Cut is enabled. The default is `false`.
	**/
	public var cut:Bool;

	/**
		Whether Paste is enabled. The default is `false`.
	**/
	public var paste:Bool;

	/**
		Whether Select All is enabled. The default is `true`.
	**/
	public var selectAll:Bool;

	/**
		Creates a new ContextMenuClipboardItems object.
	**/
	public function new()
	{
		clear = false;
		copy = false;
		cut = false;
		paste = false;
		selectAll = true;
	}

	/**
		Creates a copy of this object.
	**/
	public function clone():ContextMenuClipboardItems
	{
		var items = new ContextMenuClipboardItems();
		items.clear = clear;
		items.copy = copy;
		items.cut = cut;
		items.paste = paste;
		items.selectAll = selectAll;
		return items;
	}
}
#else
typedef ContextMenuClipboardItems = flash.ui.ContextMenuClipboardItems;
#end

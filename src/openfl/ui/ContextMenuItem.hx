package openfl.ui;

#if !flash
import openfl.display.NativeMenuItem;

/**
	The ContextMenuItem class represents an item in a context menu. Each
	ContextMenuItem has a caption, which is displayed in the menu, and may have a
	separator above it.

	When the user chooses the item, it dispatches a `menuItemSelect` event, after
	the `select` events that every NativeMenuItem dispatches. The event says
	which object the menu belongs to and which object the user right-clicked.

	There is no limit on the number of items in a menu, and none on their
	captions.

	@event menuItemSelect Dispatched when the user chooses the item.

	@see `openfl.ui.ContextMenu`
	@see `openfl.events.ContextMenuEvent`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.NativeMenuItem)
@:final class ContextMenuItem extends NativeMenuItem
{
	/**
		The text that is displayed for the item. This is the same value as
		`label`.
	**/
	public var caption(get, set):String;

	/**
		Whether a separator line is displayed above the item. The default is
		`false`. Only a ContextMenu displays it.
	**/
	public var separatorBefore(get, set):Bool;

	/**
		Whether the item is displayed. The default is `true`. Only a ContextMenu
		hides its items.
	**/
	public var visible(get, set):Bool;

	@:noCompletion private var __separatorBefore:Bool;
	@:noCompletion private var __visible:Bool;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(ContextMenuItem.prototype, {
			"caption": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_caption (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_caption (v); }")
			},
			"separatorBefore": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_separatorBefore (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_separatorBefore (v); }")
			},
			"visible": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_visible (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_visible (v); }")
			}
		});
	}
	#end

	/**
		Creates a new item.

		@param caption         The text to display.
		@param separatorBefore Whether to display a separator line above the item.
		@param enabled         Whether the item can be chosen.
		@param visible         Whether the item is displayed.
	**/
	public function new(caption:String, separatorBefore:Bool = false, enabled:Bool = true, visible:Bool = true)
	{
		super(caption);

		__separatorBefore = separatorBefore;
		__enabled = enabled;
		__visible = visible;
	}

	/**
		Creates a copy of this item, including a copy of its submenu. The copy is
		in no menu, and has no event listeners and no `data`.
	**/
	public override function clone():ContextMenuItem
	{
		var item = new ContextMenuItem(caption, separatorBefore, enabled, visible);
		__copyTo(item);
		return item;
	}

	// Get & Set Methods
	@:noCompletion private function get_caption():String
	{
		return label;
	}

	@:noCompletion private function set_caption(value:String):String
	{
		return label = value;
	}

	@:noCompletion private function get_separatorBefore():Bool
	{
		return __separatorBefore;
	}

	@:noCompletion private function set_separatorBefore(value:Bool):Bool
	{
		__separatorBefore = value;
		__update();
		return value;
	}

	@:noCompletion private function get_visible():Bool
	{
		return __visible;
	}

	@:noCompletion private function set_visible(value:Bool):Bool
	{
		__visible = value;
		__update();
		return value;
	}
}
#else
typedef ContextMenuItem = flash.ui.ContextMenuItem;
#end

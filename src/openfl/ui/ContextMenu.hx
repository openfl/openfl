package openfl.ui;

#if !flash
import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.net.URLRequest;

/**
	The ContextMenu class provides control over the items displayed in context
	menus.

	Assign a ContextMenu to the `contextMenu` property of an InteractiveObject,
	such as a Sprite, a SimpleButton or a TextField. When the user right-clicks
	the object, or one of its children that has no menu of its own, the menu is
	displayed.

	Add your own items to `customItems` as ContextMenuItem objects, or with the
	methods of NativeMenu, which ContextMenu extends. There is no limit on their
	number or on their captions.

	```haxe
	var item = new ContextMenuItem("Reset");
	item.addEventListener(ContextMenuEvent.MENU_ITEM_SELECT, function(event:ContextMenuEvent):Void
	{
		event.contextMenuOwner.rotation = 0;
	});

	var menu = new ContextMenu();
	menu.customItems.push(item);
	sprite.contextMenu = menu;
	```

	_OpenFL target support:_ See `NativeMenu` for the platforms that show menus.
	There, OpenFL behaves like Adobe AIR, which has no built-in items: the menu
	shows the custom items, and the items of `clipboardMenu` and `link` when they
	are set. Elsewhere, a menu may be created and changed, but is not displayed.

	@event menuSelect Dispatched when the user opens the menu with a right click,
					  before the menu is displayed, and before `preparing` and
					  `displaying`. A listener can change the items.

	@see `openfl.display.InteractiveObject.contextMenu`
	@see `openfl.display.NativeMenu`
	@see `openfl.ui.ContextMenuItem`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.NativeMenuItem)
@:final class ContextMenu extends NativeMenu
{
	/**
		Indicates whether context menus are supported on the current platform.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The settings of the built-in items of Flash Player. They are kept, but
		OpenFL has none of these items, and displays none, as Adobe AIR does.
	**/
	public var builtInItems:ContextMenuBuiltInItems;

	/**
		Which items of the clipboard menu are enabled. They are displayed only
		when `clipboardMenu` is `true`.
	**/
	public var clipboardItems:ContextMenuClipboardItems;

	/**
		Whether the menu also displays Cut, Copy, Paste, Delete and Select All,
		after the other items. The default is `false`.

		When the user chooses one of them, the object whose `contextMenu` this
		is dispatches `Event.CUT`, `Event.COPY`, `Event.PASTE`, `Event.CLEAR` or
		`Event.SELECT_ALL`.
	**/
	public var clipboardMenu:Bool;

	/**
		The items of this menu, usually ContextMenuItem objects.

		This is the array that the menu itself uses, so items may be pushed into
		it and removed from it. `items` has the same items.

		@throws ArgumentError If the value is `null`, or the array contains
							  `null`, the same item twice, or an item of another
							  menu.
		@throws TypeError     If the array contains anything but menu items.
	**/
	public var customItems(get, set):Array<Dynamic>;

	/**
		The address of a link, or `null` for none, which is the default. When it
		is set, the menu also displays Open Link and Copy Link after the other
		items.
	**/
	public var link:URLRequest;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(ContextMenu, "isSupported", {
			get: function()
			{
				return ContextMenu.get_isSupported();
			}
		});
		untyped Object.defineProperties(ContextMenu.prototype, {
			"customItems": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_customItems (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_customItems (v); }")
			}
		});
	}
	#end

	/**
		Creates a ContextMenu object.
	**/
	public function new()
	{
		super();

		builtInItems = new ContextMenuBuiltInItems();
		hideBuiltInItems();
		clipboardItems = new ContextMenuClipboardItems();
		clipboardMenu = false;
	}

	/**
		Creates a copy of this menu, of its items and of `clipboardItems`. The
		built-in items of the copy are hidden.
	**/
	public override function clone():ContextMenu
	{
		var menu = new ContextMenu();
		menu.clipboardItems = clipboardItems != null ? clipboardItems.clone() : null;
		menu.clipboardMenu = clipboardMenu;
		menu.link = link;
		__cloneItemsTo(menu);
		return menu;
	}

	/**
		Sets every property of `builtInItems` to `false`.
	**/
	public function hideBuiltInItems():Void
	{
		if (builtInItems == null) return;

		builtInItems.forwardAndBack = false;
		builtInItems.loop = false;
		builtInItems.play = false;
		builtInItems.print = false;
		builtInItems.quality = false;
		builtInItems.rewind = false;
		builtInItems.save = false;
		builtInItems.zoom = false;
	}

	@:noCompletion private override function __getVisibleItems():Array<NativeMenuItem>
	{
		var visibleItems:Array<NativeMenuItem> = [];

		for (i in 0...__items.length)
		{
			var item:NativeMenuItem = __items[i];
			if (!(item is ContextMenuItem) || (cast item : ContextMenuItem).visible) visibleItems.push(item);
		}

		return visibleItems;
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		return NativeMenu.isSupported;
	}

	@:noCompletion private function get_customItems():Array<Dynamic>
	{
		return __items;
	}

	@:noCompletion private function set_customItems(value:Array<Dynamic>):Array<Dynamic>
	{
		if (value == null)
		{
			throw new ArgumentError("Error #2005: Parameter value is of the incorrect type. Should be type .", 2005);
		}

		// Checks every item first, so that an error leaves the menu as it was
		for (i in 0...value.length)
		{
			NativeMenu.__checkNotNull(value[i], "item");

			if (!(value[i] is NativeMenuItem))
			{
				throw new TypeError("Error #1034: Type Coercion failed: cannot convert \"" + value[i] + "\" to openfl.display.NativeMenuItem.", 1034);
			}

			var item:NativeMenuItem = value[i];

			if (value.indexOf(item) != i || (item.menu != null && item.menu != this))
			{
				throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
			}

			__checkSubmenu(item.submenu);
		}

		for (i in 0...__items.length)
		{
			(__items[i] : NativeMenuItem).__setMenu(null);
		}

		__items = value;

		for (i in 0...value.length)
		{
			(value[i] : NativeMenuItem).__setMenu(this);
		}

		__update();
		return value;
	}

	@:noCompletion private override function set_items(value:Array<NativeMenuItem>):Array<NativeMenuItem>
	{
		customItems = value;
		return value;
	}
}
#else
typedef ContextMenu = flash.ui.ContextMenu;
#end

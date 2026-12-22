package openfl.display;

#if !flash
import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
#if (lime >= "8.4.0")
import openfl.display._internal.NativeMenuView;
import openfl.geom.Point;
#end

/**
	The NativeMenu class contains methods and properties for defining native
	menus.

	A native menu is a menu that is controlled and drawn by the operating
	system rather than by your application. OpenFL supports the following types
	of native menus:

	* Application menus, on macOS: set `NativeApplication.menu` when
	  `NativeApplication.supportsMenu` is `true`.
	* Window menus, on Windows: set `NativeWindow.menu` when
	  `NativeWindow.supportsMenu` is `true`.
	* Context menus: set the `contextMenu` property of an InteractiveObject,
	  which shows the menu when the user right-clicks the object.
	* Pop-up menus: call `display()`, which shows the menu at once.

	Menus contain NativeMenuItem objects, which are commands, separators, or
	submenus. The items of the menu bar of a window or of the application should
	all have submenus.

	A menu object dispatches a `select` event when the user chooses one of its
	items, or an item of one of its submenus, after the item did. The `target` of
	the event is the item.

	```haxe
	var fileMenu = new NativeMenu();

	var openItem = fileMenu.addItem(new NativeMenuItem("Open..."));
	openItem.keyEquivalent = "o";
	openItem.addEventListener(Event.SELECT, function(event:Event):Void
	{
		trace("open");
	});

	var menuBar = new NativeMenu();
	menuBar.addSubmenu(fileMenu, "File");

	if (NativeWindow.supportsMenu)
	{
		stage.nativeWindow.menu = menuBar;
	}
	else if (NativeApplication.supportsMenu)
	{
		NativeApplication.nativeApplication.menu = menuBar;
	}
	```

	_OpenFL target support:_ Menus are shown on Windows, macOS, HTML5, and,
	where GTK 3 is installed and the window is an X11 window, on Linux. This
	requires Lime 8.4.0 or newer. On HTML5, the menus are drawn in the page.
	Elsewhere, menus may be created and changed, and `isSupported` is `false`.

	@event displaying Dispatched by this NativeMenu object immediately before
					  the menu is displayed, after `preparing`. Changes a
					  listener makes to the menu are shown.
	@event preparing  Dispatched by this NativeMenu object when the menu is
					  about to be displayed. On native platforms, a key
					  equivalent that is pressed while the menu is closed
					  selects its item without this event.
	@event select     Dispatched by this NativeMenu object when one of its
					  items, or an item in one of its submenus, is selected.
					  The `target` property is the NativeMenuItem.

	@see `openfl.display.NativeMenuItem`
	@see `openfl.display.InteractiveObject.contextMenu`
	@see `openfl.ui.ContextMenu`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.NativeMenuItem)
@:access(openfl.display.Stage)
@:access(openfl.events.Event)
@:access(openfl.geom.Matrix)
@:access(openfl.geom.Point)
class NativeMenu extends EventDispatcher
{
	/**
		Indicates whether any form of native menu is supported on the current
		platform.

		Window menus are supported when `NativeWindow.supportsMenu` is `true`,
		and an application menu when `NativeApplication.supportsMenu` is
		`true`.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The items in this menu.

		The array is a copy: changing it does not change the menu. Setting this
		property replaces the items of the menu.

		@throws ArgumentError If the array contains `null`, the same item twice,
							  or an item of another menu. The items before it
							  are added.
		@throws TypeError     If the value is `null`.
	**/
	public var items(get, set):Array<NativeMenuItem>;

	/**
		The number of items in this menu.
	**/
	public var numItems(get, never):Int;

	/**
		The menu that this menu is a submenu of, or `null`.
	**/
	public var parent(get, never):NativeMenu;

	// Not Array<NativeMenuItem>, since a ContextMenu shares it as its customItems, and an
	// Array<Dynamic> is another array on some targets
	@:noCompletion private var __items:Array<Dynamic>;
	@:noCompletion private var __parent:NativeMenu;
	#if (lime >= "8.4.0")
	// The places in the menu bars of windows and of the application where this menu is
	@:noCompletion private var __views:Array<NativeMenuView>;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperty(NativeMenu, "isSupported", {
			get: function()
			{
				return NativeMenu.get_isSupported();
			}
		});
		untyped Object.defineProperties(NativeMenu.prototype, {
			"items": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_items (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_items (v); }")
			},
			"numItems": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_numItems (); }")
			},
			"parent": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_parent (); }")
			}
		});
	}
	#end

	/**
		Creates an empty menu.
	**/
	public function new()
	{
		super();

		__items = [];
		#if (lime >= "8.4.0")
		__views = [];
		#end
	}

	/**
		Adds a menu item at the bottom of the menu.

		@param item The item to add. An item can be in one menu only.
		@return The item.
		@throws ArgumentError If `item` is `null`, or is already in a menu, or if
							  its submenu is or contains this menu.
	**/
	public function addItem(item:NativeMenuItem):NativeMenuItem
	{
		return addItemAt(item, numItems);
	}

	/**
		Inserts a menu item at the specified position.

		@param item  The item to insert. An item can be in one menu only.
		@param index The position, from `0` to `numItems`.
		@return The item.
		@throws ArgumentError If `item` is `null`, or is already in a menu, or if
							  its submenu is or contains this menu.
		@throws RangeError    If `index` is out of bounds.
	**/
	public function addItemAt(item:NativeMenuItem, index:Int):NativeMenuItem
	{
		__checkIndex(index, numItems);
		__checkNotNull(item, "item");
		__checkCanAdd(item);

		__items.insert(index, item);
		item.__setMenu(this);
		__update();

		return item;
	}

	/**
		Adds a submenu at the bottom of this menu, as the submenu of a new item.
		If it is a submenu already, it is taken from the item it belongs to.

		@param submenu The menu to add.
		@param label   The label of the new item.
		@return The new item.
		@throws ArgumentError If `submenu` is or contains this menu.
	**/
	public function addSubmenu(submenu:NativeMenu, label:String):NativeMenuItem
	{
		return addSubmenuAt(submenu, numItems, label);
	}

	/**
		Inserts a submenu at the specified position, as the submenu of a new
		item. If it is a submenu already, it is taken from the item it belongs
		to.

		@param submenu The menu to add.
		@param index   The position, from `0` to `numItems`.
		@param label   The label of the new item.
		@return The new item.
		@throws ArgumentError If `submenu` is or contains this menu.
		@throws RangeError    If `index` is out of bounds.
	**/
	public function addSubmenuAt(submenu:NativeMenu, index:Int, label:String):NativeMenuItem
	{
		__checkIndex(index, numItems);
		__checkSubmenu(submenu);

		var item = new NativeMenuItem(label);
		item.submenu = submenu;
		return addItemAt(item, index);
	}

	/**
		Creates a copy of this menu and of all its items and submenus. The copies
		have no event listeners, and the items have no `data`.
	**/
	public function clone():NativeMenu
	{
		var menu = new NativeMenu();
		__cloneItemsTo(menu);
		return menu;
	}

	/**
		Reports whether this menu contains the specified item. Items of submenus
		do not count.

		@throws ArgumentError If `item` is `null`.
	**/
	public function containsItem(item:NativeMenuItem):Bool
	{
		return getItemIndex(item) != -1;
	}

	@:dox(hide) @:noCompletion public function dispatchContextMenuSelect(event:MouseEvent):Dynamic
	{
		dispatchEvent(new ContextMenuEvent(ContextMenuEvent.MENU_SELECT, false, false, cast event.target, cast event.currentTarget));
		return null;
	}

	/**
		Shows this menu at the specified location, as a context menu.

		On native platforms, this method returns when the menu closes, and the
		`select` events of the chosen item are dispatched before it does. On
		HTML5, it returns at once.

		The menu dispatches `preparing` and then `displaying` first. A menu that
		has no items is not shown.

		@param stage  The Stage on which to show the menu.
		@param stageX The horizontal coordinate, in stage coordinates.
		@param stageY The vertical coordinate, in stage coordinates.
		@throws TypeError If `stage` is `null`.
	**/
	public function display(stage:Stage, stageX:Float, stageY:Float):Void
	{
		if (stage == null)
		{
			throw new TypeError("Error #2007: Parameter stage must be non-null.", 2007);
		}

		__display(stage, stageX, stageY, null, null);
	}

	/**
		Gets the item at the specified position.

		@param index The position, from `0` to `numItems - 1`.
		@throws RangeError If `index` is out of bounds.
	**/
	public function getItemAt(index:Int):NativeMenuItem
	{
		__checkIndex(index, numItems - 1);
		return __items[index];
	}

	/**
		Gets the first item in this menu whose `name` is the specified name, or
		`null`. Submenus are not searched.

		@throws ArgumentError If `name` is `null`.
	**/
	public function getItemByName(name:String):NativeMenuItem
	{
		__checkNotNull(name, "name");

		for (i in 0...__items.length)
		{
			var item:NativeMenuItem = __items[i];
			if (item.name == name) return item;
		}

		return null;
	}

	/**
		Gets the position of the specified item, or `-1` if it is not in this
		menu.

		@throws ArgumentError If `item` is `null`.
	**/
	public function getItemIndex(item:NativeMenuItem):Int
	{
		__checkNotNull(item, "item");
		return __items.indexOf(item);
	}

	/**
		Removes all items from the menu.
	**/
	public function removeAllItems():Void
	{
		var removed = __items.copy();
		__items.splice(0, __items.length);

		for (i in 0...removed.length)
		{
			var item:NativeMenuItem = removed[i];
			item.__setMenu(null);
		}

		__update();
	}

	/**
		Removes the specified item from the menu.

		@return The item.
		@throws ArgumentError If `item` is `null`.
		@throws RangeError    If `item` is not in this menu.
	**/
	public function removeItem(item:NativeMenuItem):NativeMenuItem
	{
		return removeItemAt(getItemIndex(item));
	}

	/**
		Removes and returns the item at the specified position.

		@param index The position, from `0` to `numItems - 1`.
		@throws RangeError If `index` is out of bounds.
	**/
	public function removeItemAt(index:Int):NativeMenuItem
	{
		var item = getItemAt(index);

		__items.splice(index, 1);
		item.__setMenu(null);
		__update();

		return item;
	}

	/**
		Moves an item to the specified position. If the item is in no menu, it is
		added to this one.

		@param item  The item to move.
		@param index The position, from `0` to `numItems - 1`.
		@throws ArgumentError If `item` is `null`, or is in another menu.
		@throws RangeError    If `index` is out of bounds.
	**/
	public function setItemIndex(item:NativeMenuItem, index:Int):Void
	{
		__checkIndex(index, numItems - 1);
		__checkNotNull(item, "item");

		if (!__items.remove(item))
		{
			addItemAt(item, index);
			return;
		}

		__items.insert(index, item);
		__update();
	}

	@:noCompletion private static function __checkIndex(index:Int, last:Int):Void
	{
		if (index < 0 || index > last)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}
	}

	@:noCompletion private static function __checkNotNull(value:Dynamic, name:String):Void
	{
		if (value == null)
		{
			throw new ArgumentError("Error #2007: Parameter " + name + " must be non-null.", 2007);
		}
	}

	@:noCompletion private function __checkCanAdd(item:NativeMenuItem):Void
	{
		if (item.menu != null)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		__checkSubmenu(item.submenu);
	}

	// A menu inside itself would never end. AIR does not return from it.
	@:noCompletion private function __checkSubmenu(submenu:NativeMenu):Void
	{
		if (__isInside(submenu))
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}
	}

	@:noCompletion private function __cloneItemsTo(menu:NativeMenu):Void
	{
		for (i in 0...__items.length)
		{
			var item:NativeMenuItem = __items[i];
			menu.addItem(item.clone());
		}
	}

	// Dispatches the events that come before the menu is shown
	@:noCompletion private function __dispatchOpening():Void
	{
		// A listener may change the items, but both events go to the items there were
		var items = __getVisibleItems();

		for (type in [Event.PREPARING, Event.DISPLAYING])
		{
			dispatchEvent(new Event(type));

			for (item in items)
			{
				item.dispatchEvent(new Event(type));
			}
		}
	}

	@:noCompletion private function __dispatchSelect(item:NativeMenuItem):Void
	{
		var event = new Event(Event.SELECT);
		event.target = item;
		// A listener that dispatches it again, now or later, dispatches a copy, as in AIR
		event.__dispatching = true;
		__dispatchEvent(event);
	}

	// Returns whether the menu is shown. The two objects are for the events of a ContextMenuItem.
	@:noCompletion private function __display(stage:Stage, stageX:Float, stageY:Float, mouseTarget:InteractiveObject,
			contextMenuOwner:InteractiveObject):Bool
	{
		__dispatchOpening();

		#if (lime >= "8.4.0")
		if (isSupported && stage.window != null)
		{
			var view = new NativeMenuView(this);
			view.mouseTarget = mouseTarget;
			view.contextMenuOwner = contextMenuOwner;

			var point = new Point(stageX, stageY);
			stage.__displayMatrix.__transformPoint(point);

			return view.popup(stage.window, point.x / stage.window.scale, point.y / stage.window.scale);
		}
		#end

		return false;
	}

	@:noCompletion private function __getVisibleItems():Array<NativeMenuItem>
	{
		return items;
	}

	// Whether this menu is the given one, or is somewhere in its submenus
	@:noCompletion private function __isInside(menu:NativeMenu):Bool
	{
		if (menu == null) return false;
		if (menu == this) return true;

		for (i in 0...menu.__items.length)
		{
			var item:NativeMenuItem = menu.__items[i];
			if (__isInside(item.submenu)) return true;
		}

		return false;
	}

	@:noCompletion private function __releaseSubmenu(submenu:NativeMenu):Void
	{
		submenu.__parent = null;

		for (i in 0...__items.length)
		{
			var item:NativeMenuItem = __items[i];
			if (item.__submenu == submenu) item.__submenu = null;
		}

		__update();
	}

	// Shows a change in the menu bars that this menu is in
	@:noCompletion private function __update():Void
	{
		#if (lime >= "8.4.0")
		for (view in __views.copy())
		{
			view.update();
		}
		#end
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if (lime >= "8.4.0")
		return lime.ui.Menu.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private function get_items():Array<NativeMenuItem>
	{
		return [for (i in 0...__items.length) (__items[i] : NativeMenuItem)];
	}

	@:noCompletion private function set_items(value:Array<NativeMenuItem>):Array<NativeMenuItem>
	{
		if (value == null)
		{
			throw new TypeError("Error #1009: Cannot access a property or method of a null object reference.", 1009);
		}

		removeAllItems();

		for (item in value)
		{
			addItem(item);
		}

		return value;
	}

	@:noCompletion private function get_numItems():Int
	{
		return __items.length;
	}

	@:noCompletion private function get_parent():NativeMenu
	{
		return __parent;
	}
}
#else
typedef NativeMenu = flash.display.NativeMenu;
#end

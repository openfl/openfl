package openfl.display._internal;

#if (!flash && lime >= "8.4.0")
import haxe.ds.ObjectMap;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import lime.ui.Menu as LimeMenu;
import lime.ui.MenuItem as LimeMenuItem;
import lime.ui.Window as LimeWindow;
import openfl.Lib;
import openfl.display.InteractiveObject;
import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.system.System;
import openfl.ui.ContextMenu;
import openfl.ui.ContextMenuClipboardItems;
import openfl.ui.ContextMenuItem;
import openfl.ui.Keyboard;

/**
	A NativeMenu in one of the places it is shown, as the Lime menu that shows it there.

	One NativeMenu may be the menu bar of a window, the context menu of several objects and the submenu
	of an item at once, while a Lime menu that is a submenu cannot be anything else. So each place has
	its own Lime menu, with a view for each submenu in it. What the user chooses in the Lime menu goes
	up through the views, which know how the user got to the item.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime.ui.MenuItem)
@:access(openfl.display.NativeMenu)
@:access(openfl.display.NativeMenuItem)
@SuppressWarnings("checkstyle:FieldDocComment")
class NativeMenuView
{
	private static var namedKeys:Map<String, KeyCode>;

	/**
		The object that has this menu as its `contextMenu`, or `null` when it is shown otherwise.
	**/
	public var contextMenuOwner:InteractiveObject;

	/**
		The Lime menu that shows `source` here.
	**/
	public var menu(default, null):LimeMenu;

	/**
		The object the user right-clicked, or `null`.
	**/
	public var mouseTarget:InteractiveObject;

	/**
		The menu that is shown here.
	**/
	public var source(default, null):NativeMenu;

	private var clipboardGroup:Array<NativeMenuItem>;
	private var commands:ObjectMap<NativeMenuItem, Void->Void>;
	private var isLive:Bool;
	private var linkGroup:Array<NativeMenuItem>;
	private var openingDispatched:Bool;
	private var parent:NativeMenuView;
	private var rows:Array<NativeMenuViewRow>;

	/**
		@param source The menu to show.
		@param isLive Whether changes of the menu are shown at once, as they are in a menu bar. Such a
					  view must be released by `dispose()`. A view that is not live is made to pop
					  the menu up once; it shows the changes made while the menu or a submenu opens.
		@param parent The view of the menu that this one is a submenu of.
	**/
	public function new(source:NativeMenu, isLive:Bool = false, parent:NativeMenuView = null)
	{
		this.source = source;
		this.isLive = isLive;
		this.parent = parent;

		commands = new ObjectMap();
		openingDispatched = false;
		rows = [];

		menu = new LimeMenu();
		menu.onOpen.add(menu_onOpen);

		if (isLive) source.__views.push(this);

		update();
	}

	/**
		Makes a NativeMenu of a Lime menu. This is for the default menu bar of macOS, whose items keep
		doing what the system makes them do.
	**/
	public static function read(menu:LimeMenu):NativeMenu
	{
		var result = new NativeMenu();

		for (limeItem in menu.items)
		{
			var item = new NativeMenuItem(limeItem.label, limeItem.isSeparator);
			item.checked = limeItem.checked;
			item.enabled = limeItem.enabled;
			item.keyEquivalentModifiers = getKeyEquivalentModifiers(limeItem.keyModifier);
			item.keyEquivalent = getKeyEquivalent(limeItem.keyCode);
			item.__mnemonicIndex = limeItem.mnemonicIndex;
			item.__systemAction = limeItem.__systemAction;
			if (limeItem.submenu != null) item.submenu = read(limeItem.submenu);
			result.addItem(item);
		}

		return result;
	}

	/**
		Ends the updates of a live view and of its submenus.
	**/
	public function dispose():Void
	{
		source.__views.remove(this);

		for (row in rows)
		{
			if (row.submenu != null) row.submenu.dispose();
		}
	}

	/**
		Shows the menu as a context menu, once its events were dispatched, and returns whether it had
		anything to show. The position is in the coordinates of the window. If it is not a number, the
		menu is shown at the mouse cursor.
	**/
	public function popup(window:LimeWindow, x:Float, y:Float):Bool
	{
		if (rows.length == 0) return false;

		openingDispatched = true;

		if (Math.isNaN(x) || Math.isNaN(y))
		{
			show(menu, window, null, null);
		}
		else
		{
			show(menu, window, x, y);
		}

		return true;
	}

	/**
		Makes the Lime menu show what `source` holds now.

		The Lime items stay where they still fit, because Lime knows the items of an open menu by their
		objects, and because each change to a menu bar builds the native menu again.
	**/
	public function update():Void
	{
		var contextMenu:ContextMenu = (source is ContextMenu) ? cast source : null;
		var items = source.__getVisibleItems();
		if (contextMenu != null) items = addCommands(contextMenu, items);

		var previousRows = rows;
		var limeItems:Array<LimeMenuItem> = [];
		rows = [];

		for (item in items)
		{
			var row = takeRow(previousRows, item);
			updateRow(row);
			rows.push(row);

			if (contextMenu != null && (item is ContextMenuItem) && (cast item : ContextMenuItem).separatorBefore)
			{
				if (row.separator == null) row.separator = new LimeMenuItem("", true);
				limeItems.push(row.separator);
			}

			limeItems.push(row.limeItem);
		}

		for (row in previousRows)
		{
			if (row.submenu != null) row.submenu.dispose();
		}

		for (limeItem in menu.items)
		{
			if (limeItems.indexOf(limeItem) == -1) menu.remove(limeItem);
		}

		for (i in 0...limeItems.length)
		{
			if (menu.items[i] != limeItems[i]) menu.insert(i, limeItems[i]);
		}
	}

	// The tests replace this, because a native menu waits for the user to close it
	private static dynamic function show(menu:LimeMenu, window:LimeWindow, x:Null<Float>, y:Null<Float>):Void
	{
		menu.popup(window, x, y);
	}

	// Adds the items that a ContextMenu shows by itself, after its own
	private function addCommands(contextMenu:ContextMenu, items:Array<NativeMenuItem>):Array<NativeMenuItem>
	{
		if (contextMenu.link != null)
		{
			if (linkGroup == null)
			{
				linkGroup = [
					new NativeMenuItem("", true),
					createCommand("Open Link", function() Lib.navigateToURL(contextMenu.link)),
					createCommand("Copy Link", function() System.setClipboard(contextMenu.link.url))
				];
			}

			items = addGroup(items, linkGroup);
		}

		if (contextMenu.clipboardMenu)
		{
			if (clipboardGroup == null)
			{
				clipboardGroup = [
					new NativeMenuItem("", true),
					createCommand("Cut", dispatchToOwner.bind(Event.CUT)),
					createCommand("Copy", dispatchToOwner.bind(Event.COPY)),
					createCommand("Paste", dispatchToOwner.bind(Event.PASTE)),
					createCommand("Delete", dispatchToOwner.bind(Event.CLEAR)),
					createCommand("Select All", dispatchToOwner.bind(Event.SELECT_ALL))
				];
			}

			var clipboardItems = contextMenu.clipboardItems != null ? contextMenu.clipboardItems : new ContextMenuClipboardItems();
			clipboardGroup[1].enabled = clipboardItems.cut;
			clipboardGroup[2].enabled = clipboardItems.copy;
			clipboardGroup[3].enabled = clipboardItems.paste;
			clipboardGroup[4].enabled = clipboardItems.clear;
			clipboardGroup[5].enabled = clipboardItems.selectAll;

			items = addGroup(items, clipboardGroup);
		}

		return items;
	}

	// The first item of a group is a separator, which a menu does not start with
	private static function addGroup(items:Array<NativeMenuItem>, group:Array<NativeMenuItem>):Array<NativeMenuItem>
	{
		return items.concat(items.length > 0 ? group : group.slice(1));
	}

	private function createCommand(label:String, run:Void->Void):NativeMenuItem
	{
		var item = new NativeMenuItem(label);
		commands.set(item, run);
		return item;
	}

	private function dispatchToOwner(type:String):Void
	{
		var owner = getRoot().contextMenuOwner;
		if (owner != null) owner.dispatchEvent(new Event(type, false, true));
	}

	private static function getKeyCode(keyEquivalent:String):KeyCode
	{
		if (keyEquivalent == null || keyEquivalent == "") return KeyCode.UNKNOWN;
		if (getNamedKeys().exists(keyEquivalent)) return getNamedKeys().get(keyEquivalent);
		return keyEquivalent.toLowerCase().charCodeAt(0);
	}

	private static function getKeyEquivalent(keyCode:KeyCode):String
	{
		if (keyCode == KeyCode.UNKNOWN) return null;

		var namedKeys = getNamedKeys();

		for (name in namedKeys.keys())
		{
			if (namedKeys.get(name) == keyCode) return name;
		}

		// The code of a key that types a character is that character
		return (keyCode : Int) < 0x40000000 ? String.fromCharCode(keyCode) : null;
	}

	private static function getKeyEquivalentModifiers(keyModifier:KeyModifier):Array<UInt>
	{
		var modifiers:Array<UInt> = [];
		if (keyModifier.metaKey) modifiers.push(Keyboard.COMMAND);
		if (keyModifier.shiftKey) modifiers.push(Keyboard.SHIFT);
		if (keyModifier.ctrlKey) modifiers.push(Keyboard.CONTROL);
		if (keyModifier.altKey) modifiers.push(Keyboard.ALTERNATE);
		return modifiers;
	}

	private static function getKeyModifier(modifiers:Array<UInt>):KeyModifier
	{
		var keyModifier:KeyModifier = KeyModifier.NONE;
		if (modifiers.indexOf(Keyboard.CONTROL) != -1) keyModifier.ctrlKey = true;
		if (modifiers.indexOf(Keyboard.SHIFT) != -1) keyModifier.shiftKey = true;
		if (modifiers.indexOf(Keyboard.ALTERNATE) != -1) keyModifier.altKey = true;
		// As in AIR, the Command key counts only where there is one
		if (modifiers.indexOf(Keyboard.COMMAND) != -1 && NativeMenuItem.__hasCommandKey()) keyModifier.metaKey = true;
		return keyModifier;
	}

	private static function getNamedKeys():Map<String, KeyCode>
	{
		if (namedKeys == null)
		{
			namedKeys = [
				Keyboard.STRING_UPARROW => KeyCode.UP,
				Keyboard.STRING_DOWNARROW => KeyCode.DOWN,
				Keyboard.STRING_LEFTARROW => KeyCode.LEFT,
				Keyboard.STRING_RIGHTARROW => KeyCode.RIGHT,
				Keyboard.STRING_F1 => KeyCode.F1,
				Keyboard.STRING_F2 => KeyCode.F2,
				Keyboard.STRING_F3 => KeyCode.F3,
				Keyboard.STRING_F4 => KeyCode.F4,
				Keyboard.STRING_F5 => KeyCode.F5,
				Keyboard.STRING_F6 => KeyCode.F6,
				Keyboard.STRING_F7 => KeyCode.F7,
				Keyboard.STRING_F8 => KeyCode.F8,
				Keyboard.STRING_F9 => KeyCode.F9,
				Keyboard.STRING_F10 => KeyCode.F10,
				Keyboard.STRING_F11 => KeyCode.F11,
				Keyboard.STRING_F12 => KeyCode.F12,
				Keyboard.STRING_F13 => KeyCode.F13,
				Keyboard.STRING_F14 => KeyCode.F14,
				Keyboard.STRING_F15 => KeyCode.F15,
				Keyboard.STRING_INSERT => KeyCode.INSERT,
				Keyboard.STRING_DELETE => KeyCode.DELETE,
				Keyboard.STRING_HOME => KeyCode.HOME,
				Keyboard.STRING_END => KeyCode.END,
				Keyboard.STRING_PAGEUP => KeyCode.PAGE_UP,
				Keyboard.STRING_PAGEDOWN => KeyCode.PAGE_DOWN
			];
		}

		return namedKeys;
	}

	private function getRoot():NativeMenuView
	{
		return parent != null ? parent.getRoot() : this;
	}

	// The menu of an item that is already open above it would open forever
	private function isShownAbove(menu:NativeMenu):Bool
	{
		return source == menu || (parent != null && parent.isShownAbove(menu));
	}

	private function select(item:NativeMenuItem):Void
	{
		item.dispatchEvent(new Event(Event.SELECT));

		var view = this;

		while (view != null)
		{
			view.source.__dispatchSelect(item);
			view = view.parent;
		}

		if ((item is ContextMenuItem))
		{
			var root = getRoot();
			item.dispatchEvent(new ContextMenuEvent(ContextMenuEvent.MENU_ITEM_SELECT, false, false, root.mouseTarget, root.contextMenuOwner));
		}
		else if (commands.exists(item))
		{
			commands.get(item)();
		}
	}

	private function takeRow(previousRows:Array<NativeMenuViewRow>, item:NativeMenuItem):NativeMenuViewRow
	{
		for (row in previousRows)
		{
			if (row.item == item)
			{
				previousRows.remove(row);
				return row;
			}
		}

		var limeItem = new LimeMenuItem(item.label, item.isSeparator);
		limeItem.__systemAction = item.__systemAction;
		limeItem.onSelect.add(select.bind(item));

		return {
			item: item,
			limeItem: limeItem,
			separator: null,
			submenu: null
		};
	}

	private function updateRow(row:NativeMenuViewRow):Void
	{
		var item = row.item;
		var submenu = isShownAbove(item.submenu) ? null : item.submenu;

		if (row.submenu != null && row.submenu.source != submenu)
		{
			row.submenu.dispose();
			row.submenu = null;
		}

		if (row.submenu != null)
		{
			row.submenu.update();
		}
		else if (submenu != null)
		{
			row.submenu = new NativeMenuView(submenu, isLive, this);
		}

		row.limeItem.label = item.label;
		row.limeItem.checked = item.checked;
		row.limeItem.enabled = item.enabled;
		row.limeItem.keyCode = getKeyCode(item.keyEquivalent);
		row.limeItem.keyModifier = getKeyModifier(item.keyEquivalentModifiers);
		row.limeItem.mnemonicIndex = item.mnemonicIndex;
		row.limeItem.submenu = row.submenu != null ? row.submenu.menu : null;
	}

	// Event Handlers
	private function menu_onOpen():Void
	{
		// NativeMenu.display() dispatched the events of a menu that is popped up, to know whether to show it
		if (openingDispatched) return;

		source.__dispatchOpening();
		update();
	}
}

private typedef NativeMenuViewRow =
{
	item:NativeMenuItem,
	limeItem:LimeMenuItem,
	separator:LimeMenuItem,
	submenu:NativeMenuView
}
#end

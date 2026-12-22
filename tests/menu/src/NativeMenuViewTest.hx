package;

#if (!flash && lime >= "8.4.0")
import haxe.Constraints.Function;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import lime.ui.Menu as LimeMenu;
import lime.ui.MenuItem as LimeMenuItem;
import lime.ui.MouseButton;
import lime.ui.Window as LimeWindow;
import openfl.desktop.Clipboard;
import openfl.desktop.ClipboardFormats;
import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display._internal.NativeMenuView;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.ui.ContextMenu;
import openfl.ui.ContextMenuItem;
import openfl.ui.Keyboard;
import openfl.ui.Mouse;
import utest.Assert;

/**
	What the Lime menus show and what comes back from them. A native menu waits for the user, so the
	tests take the place of `lime.ui.Menu.popup()`, and choose items as Lime does, with
	`onSelect.dispatch()`.

	The items that are shown and the order of the events are those of Adobe AIR 32, where real right
	clicks and choices were made on Windows.
**/
@:access(lime.ui.Menu)
@:access(lime.ui.MenuItem)
@:access(lime.ui.Window)
@:access(openfl.display.NativeMenu)
@:access(openfl.display.Stage)
@:access(openfl.display._internal.NativeMenuView)
@:access(openfl.ui.Mouse)
class NativeMenuViewTest extends MenuTest
{
	private static var MENU_EVENTS:Array<String> = [
		ContextMenuEvent.MENU_SELECT,
		ContextMenuEvent.MENU_ITEM_SELECT,
		Event.PREPARING,
		Event.DISPLAYING,
		Event.SELECT
	];

	private var entries:Array<String>;
	private var onPopup:LimeMenu->Void;
	private var popups:Array<{menu:LimeMenu, window:LimeWindow, x:Null<Float>, y:Null<Float>}>;
	private var root:Sprite;
	private var show:Function;
	private var stage:Stage;
	private var window:LimeWindow;

	public function setup():Void
	{
		entries = [];
		popups = [];
		onPopup = function(_) {};
		stage = TestStage.get();
		root = new Sprite();
		stage.addChild(root);
		window = stage.window;
		// The stage of the tests has no window that could show a cursor
		Mouse.__hidden = true;

		show = NativeMenuView.show;
		NativeMenuView.show = function(menu, window, x, y)
		{
			popups.push({
				menu: menu,
				window: window,
				x: x,
				y: y
			});
			// Lime says that every menu it shows opens
			menu.__dispatchOpen();
			onPopup(menu);
		};
	}

	public function teardown():Void
	{
		NativeMenuView.show = cast show;
		Mouse.__hidden = false;
		stage.showDefaultContextMenu = true;
		stage.window = window;
		window.__backend = null;
		stage.removeChild(root);
	}

	// What a menu shows: "-" for a separator, and the items of a submenu in brackets
	private function shown(menu:LimeMenu):String
	{
		return [
			for (item in menu.items)
				(item.isSeparator ? "-" : item.label) + (item.submenu != null ? "[" + shown(item.submenu) + "]" : "")
		].join(",");
	}

	private function logAll(menu:NativeMenu, name:String):Void
	{
		log(entries, menu, name, MENU_EVENTS);

		for (item in menu.items)
		{
			log(entries, item, item.label, MENU_EVENTS);
			if (item.submenu != null) logAll(item.submenu, item.label + " menu");
		}
	}

	public function test_items():Void
	{
		var menu = menuOf(["a", "b"]);
		menu.addItem(new NativeMenuItem("", true));
		menu.addSubmenu(menuOf(["in"]), "sub");
		menu.addSubmenu(new NativeMenu(), "empty");
		Assert.equals("a,b,-,sub[in],empty[]", shown(new NativeMenuView(menu).menu));
		Assert.equals("", shown(new NativeMenuView(new NativeMenu()).menu));
	}

	public function test_propertiesOfItems():Void
	{
		var menu = menuOf(["a&b", "File"]);
		var item = menu.getItemAt(1);
		item.checked = true;
		item.enabled = false;
		item.mnemonicIndex = 2;
		item.keyEquivalent = "O";
		var limeItems = new NativeMenuView(menu).menu.items;

		// AIR takes the "&" of a label for the mark of a mnemonic, and does not show it
		Assert.equals("a&b", limeItems[0].label);
		Assert.isFalse(limeItems[0].checked);
		Assert.isTrue(limeItems[0].enabled);
		Assert.equals(-1, limeItems[0].mnemonicIndex);
		Assert.equals(KeyCode.UNKNOWN, limeItems[0].keyCode);

		Assert.isTrue(limeItems[1].checked);
		Assert.isFalse(limeItems[1].enabled);
		Assert.equals(2, limeItems[1].mnemonicIndex);
		Assert.equals(KeyCode.O, limeItems[1].keyCode);
	}

	private function limeKey(key:String, modifiers:Array<UInt>):LimeMenuItem
	{
		var item = new NativeMenuItem("item");
		item.keyEquivalent = key;
		if (modifiers != null) item.keyEquivalentModifiers = modifiers;
		var menu = new NativeMenu();
		menu.addItem(item);
		return new NativeMenuView(menu).menu.items[0];
	}

	public function test_keyEquivalents():Void
	{
		var item = limeKey("k", null);
		Assert.equals(KeyCode.K, item.keyCode);
		Assert.equals(#if mac KeyModifier.META #else KeyModifier.CTRL #end, item.keyModifier);

		item = limeKey("K", [Keyboard.ALTERNATE]);
		Assert.equals(KeyCode.K, item.keyCode);
		Assert.equals(KeyModifier.ALT | KeyModifier.SHIFT, item.keyModifier);

		Assert.equals(KeyModifier.CTRL | KeyModifier.ALT, limeKey("k", [Keyboard.CONTROL, Keyboard.ALTERNATE]).keyModifier);
		Assert.equals(KeyModifier.NONE, limeKey("k", []).keyModifier);
		// As in AIR, the Command key is left out where there is none
		Assert.equals(#if mac KeyModifier.META #else KeyModifier.NONE #end, limeKey("k", [Keyboard.COMMAND]).keyModifier);

		Assert.equals(KeyCode.UNKNOWN, limeKey("", null).keyCode);
		Assert.equals(KeyCode.COMMA, limeKey(",", null).keyCode);
		Assert.equals(KeyCode.NUMBER_1, limeKey("1", null).keyCode);
		Assert.equals(KeyCode.D, limeKey("down", null).keyCode);
	}

	public function test_keyEquivalentsOfNamedKeys():Void
	{
		// AIR does nothing with them on Windows
		var keys = [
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

		for (key in keys.keys())
		{
			var item = limeKey(key, []);
			Assert.equals(keys.get(key), item.keyCode);
			Assert.equals(KeyModifier.NONE, item.keyModifier);
		}
	}

	public function test_contextMenuItems():Void
	{
		var items = [
			new ContextMenuItem("a", true),
			new ContextMenuItem("hidden", true, true, false),
			new NativeMenuItem("b"),
			new ContextMenuItem("c", true)
		];
		var menu = new ContextMenu();
		menu.customItems = cast items.copy();
		Assert.equals("-,a,b,-,c", shown(new NativeMenuView(menu).menu));

		// In any other menu, neither counts
		menu.removeAllItems();
		var nativeMenu = new NativeMenu();
		nativeMenu.items = items;
		Assert.equals("a,hidden,b,c", shown(new NativeMenuView(nativeMenu).menu));
	}

	public function test_liveChanges():Void
	{
		var menu = menuOf(["a", "b"]);
		var submenu = menuOf(["in"]);
		var sub = menu.addSubmenu(submenu, "sub");
		var limeMenu = new NativeMenuView(menu, true).menu;
		var limeItems = limeMenu.items;

		menu.getItemAt(0).label = "A";
		menu.getItemAt(0).checked = true;
		menu.getItemAt(1).enabled = false;
		menu.getItemAt(1).keyEquivalent = "x";
		menu.getItemAt(1).keyEquivalentModifiers = [Keyboard.SHIFT];
		sub.mnemonicIndex = 1;
		Assert.equals("A", limeItems[0].label);
		Assert.isTrue(limeItems[0].checked);
		Assert.isFalse(limeItems[1].enabled);
		Assert.equals(KeyCode.X, limeItems[1].keyCode);
		Assert.equals(KeyModifier.SHIFT, limeItems[1].keyModifier);
		Assert.equals(1, limeItems[2].mnemonicIndex);

		// A submenu tells its own places
		submenu.addItem(new NativeMenuItem("in 2"));
		Assert.equals("A,b,sub[in,in 2]", shown(limeMenu));

		menu.addItemAt(new NativeMenuItem("first"), 0);
		menu.setItemIndex(sub, 1);
		Assert.equals("first,sub[in,in 2],A,b", shown(limeMenu));
		// Lime knows an item of an open menu by its object
		Assert.equals(limeItems[2], limeMenu.items[1]);
		Assert.equals(limeItems[0], limeMenu.items[2]);
		Assert.equals(limeItems[1], limeMenu.items[3]);

		sub.submenu = menuOf(["other"]);
		Assert.equals("first,sub[other],A,b", shown(limeMenu));
		sub.submenu = null;
		Assert.equals("first,sub,A,b", shown(limeMenu));

		menu.removeItem(sub);
		menu.removeItemAt(0);
		Assert.equals("A,b", shown(limeMenu));
		menu.removeAllItems();
		Assert.equals("", shown(limeMenu));
	}

	public function test_liveChangesOfContextMenuItems():Void
	{
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		var b = new ContextMenuItem("b");
		menu.customItems = [a, b];
		var limeMenu = new NativeMenuView(menu, true).menu;
		b.separatorBefore = true;
		Assert.equals("a,-,b", shown(limeMenu));
		var separator = limeMenu.items[1];
		a.visible = false;
		Assert.equals("-,b", shown(limeMenu));
		Assert.equals(separator, limeMenu.items[0]);
		a.visible = true;
		b.separatorBefore = false;
		Assert.equals("a,b", shown(limeMenu));
		menu.customItems = [b];
		Assert.equals("b", shown(limeMenu));
	}

	public function test_oneMenuInSeveralPlaces():Void
	{
		var submenu = menuOf(["in"]);
		var menu = new NativeMenu();
		// The only way for a menu to be the submenu of two items is to set it before they are in a menu
		var items = [new NativeMenuItem("one"), new NativeMenuItem("two")];
		for (item in items) item.submenu = submenu;
		menu.items = items;
		var first = new NativeMenuView(menu, true);
		var second = new NativeMenuView(menu, true);
		submenu.getItemAt(0).label = "changed";
		Assert.equals("one[changed],two[changed]", shown(first.menu));
		Assert.equals("one[changed],two[changed]", shown(second.menu));

		// A view that is gone hears no more
		first.dispose();
		submenu.addItem(new NativeMenuItem("new"));
		menu.addItem(new NativeMenuItem("three"));
		Assert.equals("one[changed],two[changed]", shown(first.menu));
		Assert.equals("one[changed,new],two[changed,new],three", shown(second.menu));
		Assert.equals(1, menu.__views.length);
		Assert.equals(2, submenu.__views.length);

		// Nor does that of a submenu that was taken away
		menu.removeItemAt(0);
		Assert.equals(1, submenu.__views.length);
		menu.getItemAt(0).submenu = null;
		Assert.equals(0, submenu.__views.length);
	}

	public function test_viewThatIsNotLive():Void
	{
		var menu = menuOf(["a"]);
		menu.addSubmenu(menuOf(["in"]), "sub");
		var view = new NativeMenuView(menu);
		menu.addItem(new NativeMenuItem("b"));
		Assert.equals("a,sub[in]", shown(view.menu));
		Assert.equals(0, menu.__views.length);
		Assert.equals(0, menu.getItemAt(1).submenu.__views.length);
		view.update();
		Assert.equals("a,sub[in],b", shown(view.menu));
		menu.getItemAt(1).submenu.addItem(new NativeMenuItem("in 2"));
		Assert.equals("a,sub[in],b", shown(view.menu));
		view.update();
		Assert.equals("a,sub[in,in 2],b", shown(view.menu));
	}

	public function test_oneItemTwiceInCustomItems():Void
	{
		// Only a change of the array itself can put it there
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		menu.customItems.push(a);
		menu.customItems.push(a);
		Assert.equals("a,a", shown(new NativeMenuView(menu).menu));
	}

	public function test_menuInsideItselfThroughCustomItems():Void
	{
		// Only a change of the array itself can put it there
		var menu = new ContextMenu();
		var item = new NativeMenuItem("self");
		item.submenu = menu;
		menu.customItems.push(item);
		Assert.equals("self", shown(new NativeMenuView(menu).menu));

		menu.customItems.pop();
		var outer = new NativeMenu();
		outer.addSubmenu(menu, "outer");
		item.submenu = outer;
		menu.customItems.push(item);
		Assert.equals("outer[self]", shown(new NativeMenuView(outer).menu));
	}

	public function test_submenuOpens():Void
	{
		var menu = menuOf(["a"]);
		var submenu = menuOf(["x", "y"]);
		menu.addSubmenu(submenu, "sub");
		logAll(menu, "menu");
		submenu.addEventListener(Event.PREPARING, function(_) submenu.getItemAt(0).label = "X");
		submenu.getItemAt(1).addEventListener(Event.DISPLAYING, function(_)
		{
			if (submenu.numItems == 2) submenu.addSubmenu(menuOf(["deep"]), "new");
		});

		for (isLive in [false, true])
		{
			entries.splice(0, entries.length);
			var limeMenu = new NativeMenuView(menu, isLive).menu;
			Assert.same([], entries);
			limeMenu.items[1].submenu.__dispatchOpen();
			Assert.same([
				"sub menu preparing",
				"x preparing",
				"y preparing",
				"sub menu displaying",
				"x displaying",
				"y displaying"
			], entries);
			Assert.equals("a,sub[X,y,new[deep]]", shown(limeMenu));
			submenu.removeItemAt(2);
			submenu.getItemAt(0).label = "x";
		}
	}

	public function test_menuBarOpens():Void
	{
		// AIR 32 dispatches the events of the menus of a menu bar as each drops down
		var menuBar = new NativeMenu();
		menuBar.addSubmenu(menuOf(["open"]), "file");
		logAll(menuBar, "bar");
		var limeMenu = new NativeMenuView(menuBar, true).menu;
		for (i in 0...2) limeMenu.items[0].submenu.__dispatchOpen();
		Assert.same([
			"file menu preparing",
			"open preparing",
			"file menu displaying",
			"open displaying",
			"file menu preparing",
			"open preparing",
			"file menu displaying",
			"open displaying"
		], entries);
	}

	public function test_select():Void
	{
		var menu = new ContextMenu();
		var submenu = new NativeMenu();
		var item = new ContextMenuItem("item");
		submenu.addItem(item);
		submenu.addItem(new NativeMenuItem("other"));
		menu.addSubmenu(submenu, "sub");
		logAll(menu, "menu");

		var events:Array<Event> = [];
		for (dispatcher in [menu, submenu]) dispatcher.addEventListener(Event.SELECT, function(event) events.push(event));

		// Stopping one event does not stop the next
		item.addEventListener(Event.SELECT, function(event:Event) event.stopImmediatePropagation());

		var limeMenu = new NativeMenuView(menu).menu;
		limeMenu.items[0].submenu.items[0].onSelect.dispatch();
		Assert.same(["item select", "sub menu select", "menu select", "item menuItemSelect"], entries);
		Assert.equals(2, events.length);

		for (event in events)
		{
			Assert.equals(item, event.target);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		}

		// Only a ContextMenuItem has menuItemSelect
		entries.splice(0, entries.length);
		limeMenu.items[0].submenu.items[1].onSelect.dispatch();
		Assert.same(["other select", "sub menu select", "menu select"], entries);
	}

	public function test_selectEventDispatchedAgain():Void
	{
		// An event that is dispatched while it still goes round is copied
		var menu = menuOf(["a"]);
		var other = new Sprite();
		var item = menu.getItemAt(0);
		var again:Event = null;
		other.addEventListener(Event.SELECT, function(event) again = event);
		menu.addEventListener(Event.SELECT, function(event)
		{
			other.dispatchEvent(event);
			Assert.equals(item, event.target);
		});
		new NativeMenuView(menu).menu.items[0].onSelect.dispatch();
		Assert.equals(other, again.target);

		// In AIR 32, so is one that has been round
		var kept:Event = null;
		menu = menuOf(["b"]);
		item = menu.getItemAt(0);
		menu.addEventListener(Event.SELECT, function(event) kept = event);
		new NativeMenuView(menu).menu.items[0].onSelect.dispatch();
		other.dispatchEvent(kept);
		Assert.equals(item, kept.target);
		Assert.equals(other, again.target);
		Assert.notEquals(kept, again);
	}

	public function test_display():Void
	{
		var menu = menuOf(["a", "b"]);
		logAll(menu, "menu");
		menu.addEventListener(Event.DISPLAYING, function(_) menu.getItemAt(0).label = "A");
		onPopup = function(limeMenu)
		{
			entries.push("shows " + shown(limeMenu));
			limeMenu.items[1].onSelect.dispatch();
		};
		menu.display(stage, 20, 30);
		Assert.same([
			"menu preparing",
			"a preparing",
			"b preparing",
			"menu displaying",
			"a displaying",
			"b displaying",
			"shows A,b",
			"b select",
			"menu select"
		], entries);
		Assert.equals(1, popups.length);
		Assert.equals(stage.window, popups[0].window);
	}

	public function test_displayPosition():Void
	{
		var menu = menuOf(["a"]);
		menu.display(stage, 20, 30);
		Assert.equals(20.0, popups[0].x);
		Assert.equals(30.0, popups[0].y);

		// As the scale mode of the stage may have it. The matrix gives pixels, of which the window of
		// the test has two to a point.
		var previousMatrix = stage.__displayMatrix;
		stage.__displayMatrix = new openfl.geom.Matrix(4, 0, 0, 4, 10, 20);
		menu.display(stage, 20, 30);
		stage.__displayMatrix = previousMatrix;
		Assert.equals(45.0, popups[1].x);
		Assert.equals(70.0, popups[1].y);

		// Where the mouse is
		menu.display(stage, Math.NaN, 30);
		menu.display(stage, 20, Math.NaN);
		Assert.isNull(popups[2].x);
		Assert.isNull(popups[2].y);
		Assert.isNull(popups[3].x);
		Assert.isNull(popups[3].y);

		// The matrix of the stage spoils both when one is not a number, so ask the view itself too
		var view = new NativeMenuView(menu);
		view.popup(stage.window, Math.NaN, 30);
		view.popup(stage.window, 20, Math.NaN);
		Assert.isNull(popups[4].x);
		Assert.isNull(popups[4].y);
		Assert.isNull(popups[5].x);
		Assert.isNull(popups[5].y);
	}

	// Closes the window of the stage, as it does itself when the window is closed
	private function closeWindow():Void
	{
		stage.window = null;
		entries.push("closed");
	}

	public function test_windowClosedBeforeTheMenuIsShown():Void
	{
		// The events are dispatched, as for any menu that is not shown, and the click goes on
		var sprite = box(50, "sprite");
		var menu = menuOf(["a"]);
		log(entries, menu, "menu", MENU_EVENTS);
		menu.addEventListener(Event.PREPARING, function(_) closeWindow());
		sprite.contextMenu = menu;
		rightClick(60, 20);
		Assert.same([
			"sprite rightMouseDown",
			"sprite contextMenu",
			"menu menuSelect",
			"menu preparing",
			"closed",
			"menu displaying",
			"sprite rightMouseUp",
			"sprite rightClick"
		], entries);
		Assert.equals(0, popups.length);
	}

	public function test_itemThatClosesTheWindow():Void
	{
		var sprite = box(50, "sprite");
		var menu = menuOf(["Close"]);
		menu.addEventListener(Event.SELECT, function(_) closeWindow());
		// There is nothing left to draw on
		sprite.addEventListener(MouseEvent.CONTEXT_MENU, function(event:MouseEvent) event.updateAfterEvent());
		sprite.contextMenu = menu;
		onPopup = function(limeMenu) limeMenu.items[0].onSelect.dispatch();
		rightClick(60, 20);
		Assert.same(["sprite rightMouseDown", "sprite contextMenu", "closed"], entries);
	}

	public function test_itemThatRemovesTheObject():Void
	{
		var sprite = box(50, "sprite");
		var menu = menuOf(["Delete"]);
		menu.addEventListener(Event.SELECT, function(_) root.removeChild(sprite));
		sprite.contextMenu = menu;
		root.contextMenu = menuOf(["other"]);
		onPopup = function(limeMenu)
		{
			entries.push("shows " + shown(limeMenu));
			limeMenu.items[0].onSelect.dispatch();
		};
		var onStage = function(event:MouseEvent) entries.push((event.target == stage ? "stage " : "other ") + event.type);
		stage.addEventListener(MouseEvent.RIGHT_MOUSE_UP, onStage);
		rightClick(60, 20);
		stage.removeEventListener(MouseEvent.RIGHT_MOUSE_UP, onStage);
		Assert.isNull(sprite.parent);
		Assert.same(["sprite rightMouseDown", "sprite contextMenu", "shows Delete", "stage rightMouseUp"], entries);
	}


	public function test_displayWithNothingToShow():Void
	{
		new NativeMenu().display(stage, 0, 0);
		var menu = new ContextMenu();
		menu.customItems = [new ContextMenuItem("hidden", true, true, false)];
		menu.display(stage, 0, 0);
		Assert.equals(0, popups.length);
	}

	public function test_displayedAgainDispatchesAgain():Void
	{
		var menu = menuOf([]);
		menu.addItem(new NativeMenuItem("a"));
		log(entries, menu, "menu", MENU_EVENTS);
		menu.display(stage, 0, 0);
		menu.display(stage, 0, 0);
		Assert.same(["menu preparing", "menu displaying", "menu preparing", "menu displaying"], entries);
	}

	public function test_clipboardMenu():Void
	{
		var menu = new ContextMenu();
		menu.clipboardMenu = true;
		Assert.equals("Cut,Copy,Paste,Delete,Select All", shown(new NativeMenuView(menu).menu));

		menu.addItem(new ContextMenuItem("a"));
		var limeMenu = new NativeMenuView(menu).menu;
		Assert.equals("a,-,Cut,Copy,Paste,Delete,Select All", shown(limeMenu));
		Assert.same([true, true, false, false, false, false, true], [for (item in limeMenu.items) item.enabled]);

		// Without clipboardItems, as they are at first
		menu.clipboardItems = null;
		limeMenu = new NativeMenuView(menu).menu;
		Assert.same([true, true, false, false, false, false, true], [for (item in limeMenu.items) item.enabled]);

		// Each by itself, in the order of the menu
		var set:Array<Void->Void> = [
			function() menu.clipboardItems.cut = true,
			function() menu.clipboardItems.copy = true,
			function() menu.clipboardItems.paste = true,
			function() menu.clipboardItems.clear = true,
			function() menu.clipboardItems.selectAll = true
		];

		for (i in 0...set.length)
		{
			menu.clipboardItems = new openfl.ui.ContextMenuClipboardItems();
			menu.clipboardItems.selectAll = false;
			set[i]();
			limeMenu = new NativeMenuView(menu).menu;
			Assert.same([for (j in 0...5) i == j], [for (item in limeMenu.items.slice(2)) item.enabled]);
		}
	}

	public function test_clipboardMenuCommands():Void
	{
		var menu = new ContextMenu();
		menu.clipboardMenu = true;
		menu.addEventListener(Event.SELECT, function(event:Event)
		{
			entries.push("select " + (cast event.target : NativeMenuItem).label);
		});
		root.contextMenu = menu;
		log(entries, root, "root", [Event.CUT, Event.COPY, Event.PASTE, Event.CLEAR, Event.SELECT_ALL]);
		root.addEventListener(Event.CUT, function(event:Event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isTrue(event.cancelable);
		});
		onPopup = function(limeMenu)
		{
			for (item in limeMenu.items) item.onSelect.dispatch();
		};
		root.dispatchEvent(new MouseEvent(MouseEvent.CONTEXT_MENU, true, true));
		Assert.same([
			"select Cut",
			"root cut",
			"select Copy",
			"root copy",
			"select Paste",
			"root paste",
			"select Delete",
			"root clear",
			"select Select All",
			"root selectAll"
		], entries);

		// A menu that is just displayed belongs to no object
		entries.splice(0, entries.length);
		onPopup = function(limeMenu) limeMenu.items[0].onSelect.dispatch();
		menu.display(stage, 0, 0);
		Assert.same(["select Cut"], entries);
	}

	public function test_link():Void
	{
		var menu = new ContextMenu();
		menu.link = new URLRequest("http://example.com/");
		var limeMenu = new NativeMenuView(menu).menu;
		// AIR has a separator at the top of a menu with a link
		Assert.equals("Open Link,Copy Link", shown(limeMenu));

		menu.addItem(new ContextMenuItem("a"));
		menu.clipboardMenu = true;
		var view = new NativeMenuView(menu);
		Assert.equals("a,-,Open Link,Copy Link,-,Cut,Copy,Paste,Delete,Select All", shown(view.menu));

		// The items stay the same ones
		var limeItems = view.menu.items;
		view.update();
		Assert.same(limeItems.length, view.menu.items.length);
		for (i in 0...limeItems.length) Assert.isTrue(limeItems[i] == view.menu.items[i]);
	}

	public function test_customItemsPushedAfterwards():Void
	{
		// The array of a ContextMenu tells nobody of a change, which is seen when the menu opens
		var menu = new ContextMenu();
		var menuBar = new NativeMenu();
		menuBar.addSubmenu(menu, "bar");
		var limeMenu = new NativeMenuView(menuBar, true).menu;
		menu.customItems.push(new ContextMenuItem("a"));
		limeMenu.items[0].submenu.__dispatchOpen();
		Assert.equals("bar[a]", shown(limeMenu));
	}

	public function test_read():Void
	{
		// This is for the default menu bar of macOS, so there is nothing in AIR on Windows to compare it with
		var limeMenu = new LimeMenu();
		var item = limeMenu.add(new LimeMenuItem("Quit"));
		item.keyCode = KeyCode.Q;
		item.keyModifier = KeyModifier.META;
		item.mnemonicIndex = 1;
		item.__systemAction = "terminate:";
		limeMenu.addSeparator();
		var submenu = new LimeMenu();
		var full = submenu.add(new LimeMenuItem("Full"));
		full.keyCode = KeyCode.F5;
		full.keyModifier = KeyModifier.CTRL | KeyModifier.ALT | KeyModifier.SHIFT;
		full.enabled = false;
		full.checked = true;
		submenu.add(new LimeMenuItem("Caps")).keyCode = KeyCode.CAPS_LOCK;
		limeMenu.addSubmenu("Window", submenu);

		var menu = NativeMenuView.read(limeMenu);
		Assert.equals("Quit,,Window", labels(menu));
		Assert.isTrue(menu.getItemAt(1).isSeparator);
		Assert.isFalse(menu.getItemAt(0).isSeparator);
		Assert.equals("q", menu.getItemAt(0).keyEquivalent);
		Assert.same([Keyboard.COMMAND], menu.getItemAt(0).keyEquivalentModifiers);
		Assert.equals(1, menu.getItemAt(0).mnemonicIndex);
		Assert.isTrue(menu.getItemAt(0).enabled);
		Assert.isFalse(menu.getItemAt(0).checked);

		var window = menu.getItemAt(2).submenu;
		Assert.equals("Full,Caps", labels(window));
		Assert.equals(Keyboard.STRING_F5, window.getItemAt(0).keyEquivalent);
		Assert.same([Keyboard.SHIFT, Keyboard.CONTROL, Keyboard.ALTERNATE], window.getItemAt(0).keyEquivalentModifiers);
		Assert.isFalse(window.getItemAt(0).enabled);
		Assert.isTrue(window.getItemAt(0).checked);
		// A key that has no name in Keyboard
		Assert.isNull(window.getItemAt(1).keyEquivalent);

		// A separator has no key, and the codes of keys that type no character start here
		Assert.isNull(menu.getItemAt(1).keyEquivalent);
		Assert.isNull(NativeMenuView.getKeyEquivalent(cast 0x40000000));

		// The items do what the system makes them do, in any menu, and so do copies
		Assert.equals("terminate:", new NativeMenuView(menu).menu.items[0].__systemAction);
		Assert.equals("terminate:", new NativeMenuView(menu.clone()).menu.items[0].__systemAction);
		Assert.isNull(new NativeMenuView(menu).menu.items[2].__systemAction);
	}

	private function box(x:Float, name:String):Sprite
	{
		var sprite = new Sprite();
		sprite.graphics.beginFill(0xFF0000);
		sprite.graphics.drawRect(0, 0, 100, 100);
		sprite.x = x;
		root.addChild(sprite);
		log(entries, sprite, name, [
			MouseEvent.CONTEXT_MENU,
			MouseEvent.RIGHT_MOUSE_DOWN,
			MouseEvent.RIGHT_MOUSE_UP,
			MouseEvent.RIGHT_CLICK
		]);
		return sprite;
	}

	// The window of the test has two pixels to a point
	private function mouse(type:String, x:Float, y:Float, button:Int):Void
	{
		stage.__onMouse(type, x * 2, y * 2, button);
	}

	private function rightClick(x:Float, y:Float):Void
	{
		mouse(MouseEvent.RIGHT_MOUSE_DOWN, x, y, 2);
		mouse(MouseEvent.RIGHT_MOUSE_UP, x, y, 2);
	}

	public function test_rightClick():Void
	{
		var sprite = box(50, "sprite");
		var menu = new ContextMenu();
		var item = new ContextMenuItem("item");
		menu.customItems = [item];
		logAll(menu, "menu");
		root.contextMenu = menu;
		var onStage = function(event:MouseEvent)
		{
			if (event.target == stage) entries.push("stage " + event.type);
		};
		stage.addEventListener(MouseEvent.RIGHT_MOUSE_UP, onStage);
		stage.addEventListener(MouseEvent.RIGHT_CLICK, onStage);
		sprite.addEventListener(MouseEvent.CONTEXT_MENU, function(event:MouseEvent)
		{
			Assert.equals(sprite, event.target);
			Assert.isTrue(event.bubbles);
			Assert.isTrue(event.cancelable);
			Assert.isTrue(event.buttonDown);
			Assert.equals(0, event.clickCount);
			Assert.equals(10.0, event.localX);
			Assert.equals(20.0, event.localY);
			Assert.equals(60.0, event.stageX);
			Assert.equals(20.0, event.stageY);
		});
		item.addEventListener(ContextMenuEvent.MENU_ITEM_SELECT, function(event:ContextMenuEvent)
		{
			Assert.equals(item, event.target);
			Assert.equals(sprite, event.mouseTarget);
			Assert.equals(root, event.contextMenuOwner);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		});
		onPopup = function(limeMenu)
		{
			entries.push("shown");
			limeMenu.items[0].onSelect.dispatch();
		};

		rightClick(60, 20);
		stage.removeEventListener(MouseEvent.RIGHT_MOUSE_UP, onStage);
		stage.removeEventListener(MouseEvent.RIGHT_CLICK, onStage);

		Assert.same([
			"sprite rightMouseDown",
			"sprite contextMenu",
			"menu menuSelect",
			"menu preparing",
			"item preparing",
			"menu displaying",
			"item displaying",
			"shown",
			"item select",
			"menu select",
			"item menuItemSelect",
			"stage rightMouseUp"
		], entries);
		Assert.equals(1, popups.length);
		Assert.equals(60.0, popups[0].x);
		Assert.equals(20.0, popups[0].y);
	}

	public function test_rightClickOnItemOfSubmenu():Void
	{
		// AIR 32 gives the objects of the click to an item at any depth
		var sprite = box(50, "sprite");
		var submenu = new NativeMenu();
		var item = new ContextMenuItem("item");
		submenu.addItem(item);
		var menu = new ContextMenu();
		menu.addSubmenu(submenu, "sub");
		root.contextMenu = menu;
		var selected:ContextMenuEvent = null;
		item.addEventListener(ContextMenuEvent.MENU_ITEM_SELECT, function(event) selected = event);
		onPopup = function(limeMenu) limeMenu.items[0].submenu.items[0].onSelect.dispatch();
		rightClick(60, 20);
		Assert.equals(sprite, selected.mouseTarget);
		Assert.equals(root, selected.contextMenuOwner);
	}

	#if sys
	private function countingBackend():TestWindowBackend
	{
		var backend:TestWindowBackend = Type.createEmptyInstance(TestWindowBackend);
		backend.rendered = 0;
		backend.menusBuilt = 0;
		stage.window.__backend = backend;
		return backend;
	}

	public function test_nativeMenuIsBuiltOnlyForChanges():Void
	{
		// Every change of a Lime menu makes the menu bar anew, which closes it if it is open
		var backend = countingBackend();
		var menu = menuOf(["a", "b"]);
		menu.addSubmenu(menuOf(["in"]), "sub");
		menu.getItemAt(0).keyEquivalent = "K";
		var view = new NativeMenuView(menu, true);
		stage.window.menu = view.menu;
		backend.menusBuilt = 0;
		view.update();
		menu.getItemAt(1).label = "b";
		Assert.equals(0, backend.menusBuilt);
		menu.getItemAt(1).label = "B";
		Assert.equals(1, backend.menusBuilt);
		stage.window.menu = null;
		view.dispose();
	}

	public function test_updateAfterEvent():Void
	{
		var sprite = box(50, "sprite");
		var backend = countingBackend();
		rightClick(60, 20);
		Assert.equals(0, backend.rendered);
		sprite.addEventListener(MouseEvent.CONTEXT_MENU, function(event:MouseEvent) event.updateAfterEvent());
		rightClick(60, 20);
		Assert.equals(1, backend.rendered);
	}
	#end

	// Presses a button as Lime tells of it, and returns whether that keeps the browser's own menu away
	private function hidesDefaultMenu(x:Float, y:Float, button:MouseButton):Bool
	{
		stage.window.onMouseDown = new lime.app.Event<Float->Float->MouseButton->Void>();
		stage.__onLimeMouseDown(stage.window, x, y, button);
		var canceled = stage.window.onMouseDown.canceled;
		mouse(button == MouseButton.RIGHT ? MouseEvent.RIGHT_MOUSE_UP : MouseEvent.MOUSE_UP, x, y, button);
		return canceled;
	}

	public function test_defaultContextMenu():Void
	{
		var sprite = box(50, "sprite");
		var isBrowser = #if (js && html5) true #else false #end;

		Assert.isFalse(hidesDefaultMenu(60, 20, MouseButton.RIGHT));
		stage.showDefaultContextMenu = false;
		Assert.isTrue(hidesDefaultMenu(60, 20, MouseButton.RIGHT));
		Assert.isFalse(hidesDefaultMenu(60, 20, MouseButton.LEFT));
		stage.showDefaultContextMenu = true;

		// The menu of an object takes the place of the one of the browser, also for what is in the object
		root.contextMenu = menuOf(["a"]);
		Assert.equals(isBrowser, hidesDefaultMenu(60, 20, MouseButton.RIGHT));
		Assert.isFalse(hidesDefaultMenu(60, 20, MouseButton.LEFT));
		// There is no object here
		Assert.isFalse(hidesDefaultMenu(300, 200, MouseButton.RIGHT));
		root.contextMenu = null;
		sprite.contextMenu = menuOf(["a"]);
		Assert.equals(isBrowser, hidesDefaultMenu(60, 20, MouseButton.RIGHT));
	}

	#if (js && html5)
	// What the page shows of the menus that are open
	private function drawn():Array<String>
	{
		return [for (label in js.Browser.document.querySelectorAll(".lime-menu .lime-menu-label")) label.textContent];
	}

	public function test_menuInThePage():Void
	{
		// Browsers let Lime draw the menu, so here a real one can be shown
		NativeMenuView.show = cast show;
		var backend:lime._internal.backend.html5.HTML5Window = Type.createEmptyInstance(lime._internal.backend.html5.HTML5Window);
		@:privateAccess backend.parent = stage.window;
		stage.window.__backend = backend;

		box(50, "sprite");
		var menu = new ContextMenu();
		menu.customItems = [new ContextMenuItem("a"), new ContextMenuItem("b")];
		logAll(menu, "menu");
		menu.addEventListener(Event.DISPLAYING, function(_) menu.getItemAt(0).label = "A");
		root.contextMenu = menu;
		rightClick(60, 20);
		Assert.same(["A", "b"], drawn());
		var place = js.Browser.document.querySelector(".lime-menu").getBoundingClientRect();
		Assert.equals(60, Math.round(place.left));
		Assert.equals(20, Math.round(place.top));

		entries.splice(0, entries.length);
		var rows = js.Browser.document.querySelectorAll(".lime-menu .lime-menu-item");
		rows[1].dispatchEvent(new js.html.MouseEvent("mouseup"));
		Assert.same(["b select", "menu select", "b menuItemSelect"], entries);
		Assert.same([], drawn());
	}

	public function test_commandKeyInABrowserOnMac():Void
	{
		var navigator = js.Browser.navigator;
		for (platform in ["MacIntel", "iPhone", "iPad", "Win32", "Linux x86_64"])
		{
			js.lib.Object.defineProperty(navigator, "platform", {value: platform, configurable: true});
			var isMac = platform != "Win32" && platform != "Linux x86_64";
			Assert.same([isMac ? Keyboard.COMMAND : Keyboard.CONTROL], new NativeMenuItem("a").keyEquivalentModifiers);
			Assert.equals(isMac ? KeyModifier.META : KeyModifier.CTRL, limeKey("k", null).keyModifier);
			Assert.equals(isMac ? KeyModifier.META : KeyModifier.NONE, limeKey("k", [Keyboard.COMMAND]).keyModifier);
		}
		// The browser's own again
		js.Syntax.delete(navigator, "platform");
	}
	#end

	public function test_rightClickWithoutMenu():Void
	{
		box(50, "sprite");
		rightClick(60, 20);
		Assert.same([
			"sprite rightMouseDown",
			"sprite contextMenu",
			"sprite rightMouseUp",
			"sprite rightClick"
		], entries);

		// The menu was not shown, so the click goes on
		root.contextMenu = new ContextMenu();
		entries.splice(0, entries.length);
		rightClick(60, 20);
		Assert.same([
			"sprite rightMouseDown",
			"sprite contextMenu",
			"sprite rightMouseUp",
			"sprite rightClick"
		], entries);
		Assert.equals(0, popups.length);
	}

	public function test_rightClickAfterMenu():Void
	{
		// The menu of one click does not take the next one
		var sprite = box(50, "sprite");
		sprite.contextMenu = menuOf(["a"]);
		rightClick(60, 20);
		sprite.contextMenu = null;
		entries.splice(0, entries.length);
		rightClick(60, 20);
		Assert.same([
			"sprite rightMouseDown",
			"sprite contextMenu",
			"sprite rightMouseUp",
			"sprite rightClick"
		], entries);
	}

	public function test_rightButtonReleasedElsewhere():Void
	{
		box(0, "left").contextMenu = menuOf(["left"]);
		box(100, "right").contextMenu = menuOf(["right"]);
		onPopup = function(limeMenu) entries.push("shows " + shown(limeMenu));
		mouse(MouseEvent.RIGHT_MOUSE_DOWN, 50, 50, 2);
		mouse(MouseEvent.RIGHT_MOUSE_UP, 150, 50, 2);
		// The menu that opens at the pointer is that of the object there
		Assert.same(["left rightMouseDown", "right contextMenu", "shows right"], entries);

		// A press outside the window is none of the stage's
		entries.splice(0, entries.length);
		mouse(MouseEvent.RIGHT_MOUSE_UP, 150, 50, 2);
		Assert.same(["right rightMouseUp"], entries);
	}

	public function test_clickCount():Void
	{
		// AIR counts the presses and releases, and gives 0 for the other events
		var sprite = box(50, "sprite");
		var counts:Array<String> = [];
		for (type in [MouseEvent.MOUSE_DOWN, MouseEvent.MOUSE_UP, MouseEvent.CLICK, MouseEvent.MOUSE_MOVE, MouseEvent.RIGHT_MOUSE_DOWN])
		{
			sprite.addEventListener(type, function(event:MouseEvent) counts.push(event.type + " " + event.clickCount));
		}
		window.clickCount = 2;
		mouse(MouseEvent.MOUSE_MOVE, 60, 20, 0);
		mouse(MouseEvent.MOUSE_DOWN, 60, 20, 0);
		mouse(MouseEvent.MOUSE_UP, 60, 20, 0);
		mouse(MouseEvent.RIGHT_MOUSE_DOWN, 60, 20, 2);
		window.clickCount = 0;
		Assert.same(["mouseMove 0", "mouseDown 2", "mouseUp 2", "click 0", "rightMouseDown 2"], counts);
	}

	public function test_otherButtonsShowNoMenu():Void
	{
		var sprite = box(50, "sprite");
		sprite.contextMenu = menuOf(["a"]);
		mouse(MouseEvent.MOUSE_DOWN, 60, 20, 0);
		mouse(MouseEvent.MOUSE_UP, 60, 20, 0);
		mouse(MouseEvent.MIDDLE_MOUSE_DOWN, 60, 20, 1);
		mouse(MouseEvent.MIDDLE_MOUSE_UP, 60, 20, 1);
		Assert.same([], entries);
		Assert.equals(0, popups.length);
	}
}

#if sys
private class TestWindowBackend extends lime._internal.backend.native.NativeWindow
{
	public var menusBuilt:Int;
	public var rendered:Int;

	public override function render():Void
	{
		rendered++;
	}

	public override function setMenu(menu:LimeMenu):Void
	{
		menusBuilt++;
	}
}
#end
#end

package;

import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.net.URLRequest;
import openfl.ui.ContextMenu;
import openfl.ui.ContextMenuBuiltInItems;
import openfl.ui.ContextMenuClipboardItems;
import openfl.ui.ContextMenuItem;
import utest.Assert;

class ContextMenuTest extends MenuTest
{
	private static inline var INVALID:String = "One of the parameters is invalid.";

	private function builtInItems(items:ContextMenuBuiltInItems):Array<Bool>
	{
		return [
			items.forwardAndBack,
			items.loop,
			items.play,
			items.print,
			items.quality,
			items.rewind,
			items.save,
			items.zoom
		];
	}

	private function clipboardItems(items:ContextMenuClipboardItems):Array<Bool>
	{
		return [items.clear, items.copy, items.cut, items.paste, items.selectAll];
	}

	public function test_new():Void
	{
		var menu = new ContextMenu();
		Assert.isOfType(menu, NativeMenu);
		Assert.same([for (i in 0...8) false], builtInItems(menu.builtInItems));
		Assert.same([false, false, false, false, true], clipboardItems(menu.clipboardItems));
		Assert.isFalse(menu.clipboardMenu);
		Assert.isNull(menu.link);
		Assert.equals(0, menu.customItems.length);
		Assert.equals(0, menu.numItems);
		Assert.isNull(menu.parent);
	}

	public function test_isSupported():Void
	{
		Assert.equals(NativeMenu.isSupported, ContextMenu.isSupported);
	}

	public function test_builtInItems():Void
	{
		var items = new ContextMenuBuiltInItems();
		Assert.same([for (i in 0...8) true], builtInItems(items));

		items.loop = false;
		items.save = false;
		Assert.same([true, false, true, true, true, true, false, true], builtInItems(items.clone()));

		// One at a time, so that no two are mixed up
		var setters:Array<ContextMenuBuiltInItems->Void> = [
			function(items) items.forwardAndBack = false,
			function(items) items.loop = false,
			function(items) items.play = false,
			function(items) items.print = false,
			function(items) items.quality = false,
			function(items) items.rewind = false,
			function(items) items.save = false,
			function(items) items.zoom = false
		];

		for (i in 0...setters.length)
		{
			items = new ContextMenuBuiltInItems();
			setters[i](items);
			var expected = [for (j in 0...8) i != j];
			Assert.same(expected, builtInItems(items));
			Assert.same(expected, builtInItems(items.clone()));
		}

		var menu = new ContextMenu();
		menu.builtInItems = new ContextMenuBuiltInItems();
		menu.hideBuiltInItems();
		Assert.same([for (i in 0...8) false], builtInItems(menu.builtInItems));

		menu.builtInItems = null;
		menu.hideBuiltInItems();
		Assert.isNull(menu.builtInItems);
	}

	public function test_clipboardItems():Void
	{
		var items = new ContextMenuClipboardItems();
		Assert.same([false, false, false, false, true], clipboardItems(items));

		var setters:Array<ContextMenuClipboardItems->Void> = [
			function(items) items.clear = true,
			function(items) items.copy = true,
			function(items) items.cut = true,
			function(items) items.paste = true
		];

		for (i in 0...setters.length)
		{
			items = new ContextMenuClipboardItems();
			items.selectAll = false;
			setters[i](items);
			Assert.same([for (j in 0...5) i == j], clipboardItems(items.clone()));
		}
	}

	public function test_customItemsIsTheMenusOwnArray():Void
	{
		var menu = new ContextMenu();
		menu.customItems.push(new ContextMenuItem("a"));
		menu.customItems.push(new NativeMenuItem("b"));
		Assert.equals(2, menu.numItems);
		Assert.equals("a,b", labels(menu));

		menu.addItem(new ContextMenuItem("c"));
		Assert.equals(3, menu.customItems.length);

		menu.customItems.splice(0, 1);
		Assert.equals("b,c", labels(menu));

		menu.removeAllItems();
		Assert.equals(0, menu.customItems.length);
	}

	public function test_customItemsSet():Void
	{
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		var b = new ContextMenuItem("b");
		var items:Array<Dynamic> = [a, b];
		menu.customItems = items;
		Assert.equals("a,b", labels(menu));
		Assert.equals(menu, a.menu);
		Assert.equals(menu, b.menu);

		// The array is kept
		items.push(new ContextMenuItem("c"));
		Assert.equals("a,b,c", labels(menu));

		// Items that are already in the menu
		menu.customItems = [b, a];
		Assert.equals("b,a", labels(menu));
		Assert.equals(menu, a.menu);

		menu.customItems = [b];
		Assert.isNull(a.menu);
		Assert.equals(menu, b.menu);

		menu.items = [a, b];
		Assert.equals(2, menu.customItems.length);
		Assert.equals(a, menu.customItems[0]);
		Assert.equals("a,b", labels(menu));
	}

	public function test_submenuOfReplacedItem():Void
	{
		var menu = new ContextMenu();
		var submenu = new NativeMenu();
		var item = new ContextMenuItem("item");
		item.submenu = submenu;
		menu.customItems = [item];
		Assert.equals(menu, submenu.parent);
		menu.customItems = [];
		Assert.isNull(submenu.parent);
	}

	public function test_customItemsSetToWrongItems():Void
	{
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		var b = new ContextMenuItem("b");
		menu.customItems = [a];

		throws(function() menu.customItems = null, ArgumentError, 2005, "Parameter value is of the incorrect type. Should be type .");
		throws(function() menu.items = null, ArgumentError, 2005, "Parameter value is of the incorrect type. Should be type .");
		throws(function() menu.customItems = [b, null], ArgumentError, 2007, "Parameter item must be non-null.");
		throws(function() menu.customItems = [b, "text"], TypeError, 1034, null);
		throws(function() menu.customItems = [b, b], ArgumentError, 2004, INVALID);
		throws(function() menu.customItems = [b, menuOf(["x"]).getItemAt(0)], ArgumentError, 2004, INVALID);

		Assert.equals("a", labels(menu));
		#if !flash
		// Nothing changed. In AIR, the items before a wrong one say that they are in the menu, and
		// those that are in it say that they are not.
		Assert.equals(menu, a.menu);
		Assert.isNull(b.menu);
		#end

		menu.customItems = [a];
		throws(function() new ContextMenu().customItems = [a], ArgumentError, 2004, INVALID);
		throws(function() new NativeMenu().addItem(a), ArgumentError, 2004, INVALID);
	}

	public function test_noLimitAndNoReservedCaptions():Void
	{
		var menu = new ContextMenu();
		var captions = ["Save", "Zoom In", "Settings", "Copy", "Adobe Flash Player", StringTools.lpad("", "x", 120)];
		for (i in 0...14) captions.push("item " + i);
		for (caption in captions) menu.customItems.push(new ContextMenuItem(caption));
		Assert.equals(captions.join(","), labels(menu));
	}

	public function test_link():Void
	{
		var menu = new ContextMenu();
		var request = new URLRequest("http://example.com/");
		menu.link = request;
		Assert.equals("http://example.com/", menu.link.url);
		menu.link = null;
		Assert.isNull(menu.link);
	}

	public function test_clone():Void
	{
		var menu = new ContextMenu();
		menu.customItems = [new ContextMenuItem("a", true), new NativeMenuItem("b")];
		menu.builtInItems = new ContextMenuBuiltInItems();
		menu.clipboardItems.cut = true;
		menu.clipboardMenu = true;
		menu.link = new URLRequest("http://example.com/");

		var clone:NativeMenu = menu.clone();
		Assert.isOfType(clone, ContextMenu);
		var clone:ContextMenu = cast clone;
		Assert.equals("a,b", labels(clone));
		Assert.isOfType(clone.getItemAt(0), ContextMenuItem);
		Assert.isTrue((cast clone.getItemAt(0) : ContextMenuItem).separatorBefore);
		Assert.notEquals(menu.getItemAt(0), clone.getItemAt(0));
		Assert.equals(2, clone.customItems.length);
		Assert.same([for (i in 0...8) false], builtInItems(clone.builtInItems));
		Assert.same([false, false, true, false, true], clipboardItems(clone.clipboardItems));
		Assert.notEquals(menu.clipboardItems, clone.clipboardItems);
		Assert.isTrue(clone.clipboardMenu);
		Assert.equals("http://example.com/", clone.link.url);

		menu.clipboardItems = null;
		menu.clipboardMenu = false;
		clone = cast menu.clone();
		Assert.isNull(clone.clipboardItems);
		Assert.isFalse(clone.clipboardMenu);
	}

	#if !flash
	public function test_methodsOfNativeMenu():Void
	{
		// In AIR, addItem() leaves the menu of the item null, so that it can be added twice,
		// and setItemIndex() and getItemByName() throw errors
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		var submenu = new NativeMenu();
		menu.addItem(a);
		menu.addSubmenu(submenu, "b");
		Assert.equals(menu, a.menu);
		Assert.equals(menu, submenu.parent);
		throws(function() menu.addItem(a), ArgumentError, 2004, INVALID);
		throws(function() submenu.addSubmenu(menu, "c"), ArgumentError, 2004, INVALID);
		throws(function() menu.customItems = [submenu.addSubmenu(menuOf([]), "d")], ArgumentError, 2004, INVALID);

		menu.setItemIndex(a, 1);
		Assert.equals("b,a", labels(menu));
		a.name = "name";
		Assert.equals(a, menu.getItemByName("name"));
		menu.removeItem(a);
		Assert.isNull(a.menu);

		var self = new NativeMenuItem("self");
		self.submenu = menu;
		throws(function() menu.customItems = [self], ArgumentError, 2004, INVALID);
	}

	public function test_itemTakenOutOfCustomItems():Void
	{
		// In AIR, it stays in the menu, and cannot be added to another
		var menu = new ContextMenu();
		var a = new ContextMenuItem("a");
		var submenu = new NativeMenu();
		a.submenu = submenu;
		menu.customItems = [a];
		menu.customItems.pop();
		Assert.isNull(a.menu);
		Assert.isNull(submenu.parent);
		menuOf(["b"]).addItem(a);
		Assert.notNull(a.menu);
	}
	#end
}

package;

import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.MouseEvent;
import utest.Assert;

class NativeMenuTest extends MenuTest
{
	private static inline var INVALID:String = "One of the parameters is invalid.";
	private static inline var NULL_ITEM:String = "Parameter item must be non-null.";
	private static inline var OUT_OF_BOUNDS:String = "The supplied index is out of bounds.";

	public function test_new():Void
	{
		var menu = new NativeMenu();
		Assert.equals(0, menu.numItems);
		Assert.same([], menu.items);
		Assert.isNull(menu.parent);
	}

	public function test_isSupported():Void
	{
		#if (flash || (windows && lime >= "8.4.0"))
		Assert.isTrue(NativeMenu.isSupported);
		#elseif (lime >= "8.4.0")
		Assert.equals(lime.ui.Menu.isSupported, NativeMenu.isSupported);
		#else
		Assert.isFalse(NativeMenu.isSupported);
		#end
	}

	public function test_addItem():Void
	{
		var menu = new NativeMenu();
		var a = new NativeMenuItem("a");
		Assert.equals(a, menu.addItem(a));
		Assert.equals(menu, a.menu);
		menu.addItem(new NativeMenuItem("b"));
		Assert.equals("a,b", labels(menu));

		throws(function() menu.addItem(null), ArgumentError, 2007, NULL_ITEM);
		throws(function() menu.addItem(a), ArgumentError, 2004, INVALID);
		throws(function() new NativeMenu().addItem(a), ArgumentError, 2004, INVALID);
		Assert.equals("a,b", labels(menu));
		Assert.equals(menu, a.menu);
	}

	public function test_addItemAt():Void
	{
		var menu = menuOf(["a", "b"]);
		var first = new NativeMenuItem("first");
		Assert.equals(first, menu.addItemAt(first, 0));
		menu.addItemAt(new NativeMenuItem("last"), 3);
		menu.addItemAt(new NativeMenuItem("middle"), 2);
		Assert.equals("first,a,middle,b,last", labels(menu));

		var item = new NativeMenuItem("x");
		throws(function() menu.addItemAt(item, -1), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.addItemAt(item, 6), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.addItemAt(null, 0), ArgumentError, 2007, NULL_ITEM);
		// The index is checked first
		throws(function() menu.addItemAt(null, 6), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.addItemAt(first, 6), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.addItemAt(first, 1), ArgumentError, 2004, INVALID);
		Assert.isNull(item.menu);
		Assert.equals(5, menu.numItems);
	}

	public function test_addSubmenu():Void
	{
		var menu = menuOf(["a"]);
		var submenu = menuOf(["in"]);
		var item = menu.addSubmenu(submenu, "sub");
		Assert.equals("sub", item.label);
		Assert.equals(submenu, item.submenu);
		Assert.equals(menu, item.menu);
		Assert.equals(menu, submenu.parent);
		Assert.equals("a,sub", labels(menu));

		// A menu is the submenu of one item, and leaves the one before
		var second = menu.addSubmenu(submenu, "second");
		Assert.isNull(item.submenu);
		Assert.equals(submenu, second.submenu);
		Assert.equals(menu, submenu.parent);
		var untouched = new NativeMenu();
		var fourth = menu.addSubmenu(untouched, "fourth");
		var other = new NativeMenu();
		var third = other.addSubmenu(submenu, "third");
		Assert.isNull(second.submenu);
		Assert.equals(untouched, fourth.submenu);
		Assert.equals(menu, untouched.parent);
		Assert.equals(submenu, third.submenu);
		Assert.equals(other, submenu.parent);
		Assert.equals("a,sub,second,fourth", labels(menu));

		Assert.isNull(menu.addSubmenu(null, "none").submenu);
		Assert.equals("", menu.addSubmenu(submenu, null).label);
	}

	public function test_addSubmenuAt():Void
	{
		var menu = menuOf(["a", "b"]);
		var submenu = new NativeMenu();
		var item = menu.addSubmenuAt(submenu, 1, "sub");
		Assert.equals(submenu, item.submenu);
		Assert.equals("a,sub,b", labels(menu));

		throws(function() menu.addSubmenuAt(submenu, 4, "x"), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.addSubmenuAt(submenu, -1, "x"), RangeError, 2006, OUT_OF_BOUNDS);
		Assert.equals(3, menu.numItems);
		#if !flash
		// After the error, it is still where it was
		Assert.equals(submenu, item.submenu);
		#end
	}

	#if !flash
	public function test_menuInsideItself():Void
	{
		// AIR does not return from this
		var menu = new NativeMenu();
		throws(function() menu.addSubmenu(menu, "self"), ArgumentError, 2004, INVALID);

		var outer = new NativeMenu();
		var middle = new NativeMenu();
		outer.addItem(new NativeMenuItem("a"));
		outer.addSubmenu(middle, "middle");
		middle.addSubmenu(menu, "menu");
		throws(function() menu.addSubmenu(outer, "outer"), ArgumentError, 2004, INVALID);
		throws(function() menu.addSubmenu(middle, "middle"), ArgumentError, 2004, INVALID);
		Assert.equals(0, menu.numItems);
		Assert.equals(outer, middle.parent);

		var item = new NativeMenuItem("item");
		item.submenu = outer;
		throws(function() menu.addItem(item), ArgumentError, 2004, INVALID);
		Assert.isNull(item.menu);
	}
	#end

	public function test_parentOfRemovedSubmenu():Void
	{
		var menu = new NativeMenu();
		var submenu = new NativeMenu();
		menu.addSubmenu(submenu, "sub");
		menu.removeItemAt(0);
		Assert.isNull(submenu.parent);

		menu.addSubmenu(submenu, "sub");
		menu.removeAllItems();
		Assert.isNull(submenu.parent);
	}

	public function test_containsItemAndGetItemIndex():Void
	{
		var menu = menuOf(["a", "b"]);
		var inner = new NativeMenuItem("inner");
		var submenu = new NativeMenu();
		submenu.addItem(inner);
		menu.addSubmenu(submenu, "sub");

		Assert.isTrue(menu.containsItem(menu.getItemAt(1)));
		Assert.equals(1, menu.getItemIndex(menu.getItemAt(1)));
		Assert.equals(0, menu.getItemIndex(menu.getItemAt(0)));
		Assert.isFalse(menu.containsItem(inner));
		Assert.equals(-1, menu.getItemIndex(inner));

		throws(function() menu.containsItem(null), ArgumentError, 2007, NULL_ITEM);
		throws(function() menu.getItemIndex(null), ArgumentError, 2007, NULL_ITEM);
	}

	public function test_getItemAt():Void
	{
		var menu = menuOf(["a", "b"]);
		Assert.equals("a", menu.getItemAt(0).label);
		Assert.equals("b", menu.getItemAt(1).label);
		throws(function() menu.getItemAt(-1), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.getItemAt(2), RangeError, 2006, OUT_OF_BOUNDS);
	}

	public function test_getItemByName():Void
	{
		var menu = menuOf(["a", "b", "c"]);
		Assert.isNull(menu.getItemByName("x"));
		menu.getItemAt(1).name = "x";
		menu.getItemAt(2).name = "x";
		Assert.equals(menu.getItemAt(1), menu.getItemByName("x"));
		Assert.isNull(menu.getItemByName("X"));
		Assert.isNull(menu.getItemByName("a"));

		var outer = new NativeMenu();
		outer.addSubmenu(menu, "sub");
		Assert.isNull(outer.getItemByName("x"));

		throws(function() menu.getItemByName(null), ArgumentError, 2007, "Parameter name must be non-null.");
	}

	public function test_setItemIndex():Void
	{
		var menu = menuOf(["a", "b", "c"]);
		var a = menu.getItemAt(0);
		menu.setItemIndex(a, 2);
		Assert.equals("b,c,a", labels(menu));
		menu.setItemIndex(a, 1);
		Assert.equals("b,a,c", labels(menu));
		menu.setItemIndex(a, 0);
		Assert.equals("a,b,c", labels(menu));
		Assert.equals(menu, a.menu);

		// An item that is in no menu is added
		var loose = new NativeMenuItem("loose");
		menu.setItemIndex(loose, 1);
		Assert.equals("a,loose,b,c", labels(menu));
		Assert.equals(menu, loose.menu);

		throws(function() menu.setItemIndex(a, 4), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.setItemIndex(a, -1), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.setItemIndex(null, 0), ArgumentError, 2007, NULL_ITEM);
		throws(function() menu.setItemIndex(menuOf(["x"]).getItemAt(0), 0), ArgumentError, 2004, INVALID);
		Assert.equals("a,loose,b,c", labels(menu));
	}

	public function test_removeItem():Void
	{
		var menu = menuOf(["a", "b", "c"]);
		var b = menu.getItemAt(1);
		Assert.equals(b, menu.removeItem(b));
		Assert.isNull(b.menu);
		Assert.equals("a,c", labels(menu));

		throws(function() menu.removeItem(b), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.removeItem(menuOf(["x"]).getItemAt(0)), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.removeItem(null), ArgumentError, 2007, NULL_ITEM);

		menu.addItem(b);
		Assert.equals("a,c,b", labels(menu));
	}

	public function test_removeItemAt():Void
	{
		var menu = menuOf(["a", "b"]);
		var a = menu.getItemAt(0);
		throws(function() menu.removeItemAt(2), RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() menu.removeItemAt(-1), RangeError, 2006, OUT_OF_BOUNDS);
		Assert.equals(a, menu.removeItemAt(0));
		Assert.isNull(a.menu);
		Assert.equals("b", labels(menu));
	}

	public function test_removeAllItems():Void
	{
		var menu = menuOf(["a", "b"]);
		var items = menu.items;
		menu.removeAllItems();
		Assert.equals(0, menu.numItems);
		Assert.isNull(items[0].menu);
		Assert.isNull(items[1].menu);
	}

	public function test_items():Void
	{
		var menu = menuOf(["a", "b", "c"]);
		var items = menu.items;
		items.pop();
		Assert.equals("a,b,c", labels(menu));

		// Its own items again, in another order
		items = menu.items;
		items.reverse();
		menu.items = items;
		Assert.equals("c,b,a", labels(menu));
		Assert.equals(menu, items[0].menu);

		var x = new NativeMenuItem("x");
		menu.items = [x];
		Assert.equals("x", labels(menu));
		Assert.equals(menu, x.menu);
		Assert.isNull(items[0].menu);

		throws(function() menu.items = null, TypeError, 1009, "Cannot access a property or method of a null object reference.");
		Assert.equals("x", labels(menu));

		// The items before a wrong one are added
		var y = new NativeMenuItem("y");
		throws(function() menu.items = [y, y], ArgumentError, 2004, INVALID);
		Assert.equals("y", labels(menu));
		throws(function() menu.items = [x, null], ArgumentError, 2007, NULL_ITEM);
		Assert.equals("x", labels(menu));
		throws(function() menu.items = [y, menuOf(["z"]).getItemAt(0)], ArgumentError, 2004, INVALID);
		Assert.equals("y", labels(menu));
	}

	public function test_clone():Void
	{
		var menu = menuOf(["a"]);
		menu.addSubmenu(menuOf(["in"]), "sub");
		var selected = 0;
		menu.addEventListener(Event.SELECT, function(_) selected++);

		var copy = menu.clone();
		Assert.equals("a,sub", labels(copy));
		Assert.notEquals(menu.getItemAt(0), copy.getItemAt(0));
		Assert.equals(copy, copy.getItemAt(0).menu);
		Assert.equals("in", labels(copy.getItemAt(1).submenu));
		Assert.equals(copy, copy.getItemAt(1).submenu.parent);
		Assert.notEquals(menu.getItemAt(1).submenu, copy.getItemAt(1).submenu);
		Assert.isNull(copy.parent);
		copy.dispatchEvent(new Event(Event.SELECT));
		Assert.equals(0, selected);
	}

	public function test_eventsOfItemsStayThere():Void
	{
		var menu = menuOf(["a"]);
		var entries = [];
		log(entries, menu, "menu", [Event.SELECT, Event.PREPARING]);
		log(entries, menu.getItemAt(0), "item", [Event.SELECT, Event.PREPARING]);
		menu.getItemAt(0).dispatchEvent(new Event(Event.SELECT));
		menu.getItemAt(0).dispatchEvent(new Event(Event.PREPARING));
		Assert.same(["item select", "item preparing"], entries);
	}

	public function test_displayWithoutStage():Void
	{
		throws(function() menuOf(["a"]).display(null, 0, 0), TypeError, 2007, "Parameter stage must be non-null.");
	}

	public function test_displayOfEmptyMenu():Void
	{
		var menu = new NativeMenu();
		var entries = [];
		log(entries, menu, "menu", [ContextMenuEvent.MENU_SELECT, Event.PREPARING, Event.DISPLAYING, Event.SELECT]);
		menu.addEventListener(Event.PREPARING, function(event:Event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.equals(menu, event.target);
		});
		menu.display(TestStage.get(), 10, 10);
		Assert.same(["menu preparing", "menu displaying"], entries);
	}

	public function test_dispatchContextMenuSelect():Void
	{
		#if (!flash || air)
		var menu = new NativeMenu();
		var sprite = new openfl.display.Sprite();
		var events:Array<ContextMenuEvent> = [];
		menu.addEventListener(ContextMenuEvent.MENU_SELECT, function(event) events.push(event));
		sprite.addEventListener(MouseEvent.CONTEXT_MENU, function(event) menu.dispatchContextMenuSelect(event));
		sprite.dispatchEvent(new MouseEvent(MouseEvent.CONTEXT_MENU));
		Assert.equals(1, events.length);
		Assert.equals(sprite, events[0].mouseTarget);
		Assert.equals(sprite, events[0].contextMenuOwner);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		#end
	}
}

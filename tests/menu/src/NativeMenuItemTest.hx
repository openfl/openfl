package;

import openfl.display.NativeMenu;
import openfl.display.NativeMenuItem;
import openfl.errors.ArgumentError;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.ui.Keyboard;
import utest.Assert;

class NativeMenuItemTest extends MenuTest
{
	private static inline var OUT_OF_BOUNDS:String = "The supplied index is out of bounds.";

	private function defaultModifiers():Array<UInt>
	{
		#if mac
		return [Keyboard.COMMAND];
		#else
		return [Keyboard.CONTROL];
		#end
	}

	public function test_new():Void
	{
		var item = new NativeMenuItem();
		Assert.isFalse(item.checked);
		Assert.isNull(item.data);
		Assert.isTrue(item.enabled);
		Assert.isFalse(item.isSeparator);
		Assert.isNull(item.keyEquivalent);
		Assert.same(defaultModifiers(), item.keyEquivalentModifiers);
		Assert.equals("", item.label);
		Assert.isNull(item.menu);
		Assert.equals(-1, item.mnemonicIndex);
		Assert.isNull(item.name);
		Assert.isNull(item.submenu);

		Assert.equals("Open", new NativeMenuItem("Open").label);
		Assert.equals("", new NativeMenuItem(null).label);
	}

	public function test_separator():Void
	{
		var item = new NativeMenuItem("label", true);
		Assert.isTrue(item.isSeparator);
		Assert.equals("label", item.label);
		Assert.isTrue(item.enabled);

		var message = "Functions called in incorrect sequence, or earlier call was unsuccessful.";
		throws(function() item.submenu = new NativeMenu(), IllegalOperationError, 2037, message);
		throws(function() item.submenu = null, IllegalOperationError, 2037, message);
	}

	public function test_label():Void
	{
		var item = new NativeMenuItem("Open");
		item.label = "Close";
		Assert.equals("Close", item.label);
		item.label = null;
		Assert.equals("", item.label);
	}

	public function test_checkedEnabledNameAndData():Void
	{
		var item = new NativeMenuItem("Open");
		var data = {id: 1};
		item.checked = true;
		item.enabled = false;
		item.name = "open";
		item.data = data;
		Assert.isTrue(item.checked);
		Assert.isFalse(item.enabled);
		Assert.equals("open", item.name);
		Assert.equals(data, item.data);
	}

	public function test_mnemonicIndex():Void
	{
		var item = new NativeMenuItem("Open");
		for (index in [0, 3, -1])
		{
			item.mnemonicIndex = index;
			Assert.equals(index, item.mnemonicIndex);
		}

		item.mnemonicIndex = 3;
		throws(function() item.mnemonicIndex = 4, RangeError, 2006, OUT_OF_BOUNDS);
		throws(function() item.mnemonicIndex = -2, RangeError, 2006, OUT_OF_BOUNDS);
		Assert.equals(3, item.mnemonicIndex);

		// The label is not looked at again
		item.label = "a";
		Assert.equals(3, item.mnemonicIndex);

		throws(function() new NativeMenuItem().mnemonicIndex = 0, RangeError, 2006, OUT_OF_BOUNDS);
	}

	private function checkKey(expectedKey:String, expectedModifiers:Array<UInt>, item:NativeMenuItem, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expectedKey, item.keyEquivalent, null, pos);
		Assert.same(expectedModifiers, item.keyEquivalentModifiers, true, null, null, pos);
	}

	private function itemWithKey(key:String, modifiers:Array<UInt>):NativeMenuItem
	{
		var item = new NativeMenuItem();
		item.keyEquivalentModifiers = modifiers;
		item.keyEquivalent = key;
		return item;
	}

	public function test_keyEquivalentWithUpperCaseAddsShift():Void
	{
		checkKey("k", [Keyboard.CONTROL], itemWithKey("k", [Keyboard.CONTROL]));
		checkKey("K", [Keyboard.SHIFT, Keyboard.CONTROL], itemWithKey("K", [Keyboard.CONTROL]));
		checkKey("K", [Keyboard.SHIFT], itemWithKey("K", []));
		checkKey("ab", [], itemWithKey("ab", []));
		checkKey("AB", [Keyboard.SHIFT], itemWithKey("aB", []));
		checkKey("!", [], itemWithKey("!", []));
		checkKey("1", [], itemWithKey("1", []));
		checkKey("", [], itemWithKey("", []));

		var item = itemWithKey("K", [Keyboard.CONTROL]);
		item.keyEquivalentModifiers = [Keyboard.CONTROL];
		checkKey("K", [Keyboard.SHIFT, Keyboard.CONTROL], item);
	}

	public function test_keyEquivalentWithShiftIsUpperCase():Void
	{
		checkKey("K", [Keyboard.SHIFT], itemWithKey("k", [Keyboard.SHIFT]));

		var item = itemWithKey("k", []);
		item.keyEquivalentModifiers = [Keyboard.SHIFT];
		checkKey("K", [Keyboard.SHIFT], item);

		// The key was changed, so it keeps the Shift key
		item.keyEquivalentModifiers = [];
		checkKey("K", [Keyboard.SHIFT], item);
		item.keyEquivalent = "j";
		checkKey("J", [Keyboard.SHIFT], item);

		item.keyEquivalent = null;
		checkKey(null, [Keyboard.SHIFT], item);
		item.keyEquivalentModifiers = [];
		checkKey(null, [], item);
	}

	public function test_keyEquivalentModifiers():Void
	{
		var item = new NativeMenuItem();
		item.keyEquivalentModifiers = [
			Keyboard.ALTERNATE,
			Keyboard.CONTROL,
			65,
			Keyboard.SHIFT,
			Keyboard.CONTROL,
			0,
			Keyboard.COMMAND
		];
		Assert.same([Keyboard.COMMAND, Keyboard.SHIFT, Keyboard.CONTROL, Keyboard.ALTERNATE], item.keyEquivalentModifiers);

		// A copy
		item.keyEquivalentModifiers.pop();
		Assert.equals(4, item.keyEquivalentModifiers.length);

		var modifiers:Array<UInt> = [Keyboard.SHIFT];
		item.keyEquivalentModifiers = modifiers;
		modifiers.push(Keyboard.CONTROL);
		Assert.same([Keyboard.SHIFT], item.keyEquivalentModifiers);

		item.keyEquivalentModifiers = null;
		Assert.same([], item.keyEquivalentModifiers);
	}

	public function test_toString():Void
	{
		Assert.equals('[NativeMenuItem label="" keyEquivalent=null keyEquivalentChar=0 keyEquivalentModifiers={ ${defaultModifiers()[0]} }]',
			new NativeMenuItem().toString());

		var item = itemWithKey("a", [Keyboard.CONTROL, Keyboard.ALTERNATE]);
		item.label = "Open";
		Assert.equals('[NativeMenuItem label="Open" keyEquivalent="a" keyEquivalentChar=97 keyEquivalentModifiers={ 17,18 }]', item.toString());

		Assert.equals('[NativeMenuItem label="" keyEquivalent="" keyEquivalentChar=0 keyEquivalentModifiers={  }]', itemWithKey("", []).toString());
	}

	public function test_submenu():Void
	{
		var item = new NativeMenuItem("File");
		var submenu = new NativeMenu();
		item.submenu = submenu;
		Assert.equals(submenu, item.submenu);
		// A loose item has no menu to be the parent
		Assert.isNull(submenu.parent);

		var menu = new NativeMenu();
		menu.addItem(item);
		Assert.equals(menu, submenu.parent);

		var other = new NativeMenu();
		item.submenu = other;
		Assert.equals(menu, other.parent);
		#if !flash
		// AIR leaves the parent of a submenu that is replaced as it was
		Assert.isNull(submenu.parent);
		#end

		item.submenu = null;
		Assert.isNull(item.submenu);
		#if !flash
		Assert.isNull(other.parent);
		#end
	}

	public function test_submenuTakenByAnotherItem():Void
	{
		var submenu = new NativeMenu();
		var menu = new NativeMenu();
		var a = menu.addSubmenu(submenu, "a");
		var b = new NativeMenuItem("b");
		b.submenu = submenu;
		Assert.isNull(a.submenu);
		Assert.equals(submenu, b.submenu);
		Assert.isNull(submenu.parent);

		a.submenu = submenu;
		Assert.equals(menu, submenu.parent);
		// It is not taken from an item that is in no menu
		Assert.equals(submenu, b.submenu);

		// Now it is in two, and its parent is the first
		var other = new NativeMenu();
		other.addItem(b);
		Assert.equals(submenu, a.submenu);
		Assert.equals(submenu, b.submenu);
		Assert.equals(menu, submenu.parent);
		other.removeItem(b);
		Assert.equals(menu, submenu.parent);

		a.submenu = submenu;
		Assert.equals(submenu, a.submenu);
		Assert.equals(menu, submenu.parent);

		// The item it is given to takes it, even if that item has it already
		other.addItem(b);
		b.submenu = submenu;
		Assert.isNull(a.submenu);
		Assert.equals(submenu, b.submenu);
		Assert.equals(other, submenu.parent);
	}

	#if !flash
	public function test_submenuInsideItself():Void
	{
		// AIR does not return from this
		var menu = new NativeMenu();
		var item = menu.addItem(new NativeMenuItem("File"));
		throws(function() item.submenu = menu, ArgumentError, 2004, "One of the parameters is invalid.");
		Assert.isNull(item.submenu);

		var outer = new NativeMenu();
		outer.addSubmenu(menu, "menu");
		throws(function() item.submenu = outer, ArgumentError, 2004, "One of the parameters is invalid.");
		Assert.isNull(item.submenu);
		Assert.equals(menu, item.menu);
	}
	#end

	public function test_clone():Void
	{
		var item = new NativeMenuItem("Open");
		item.checked = true;
		item.enabled = false;
		item.keyEquivalent = "K";
		item.keyEquivalentModifiers = [Keyboard.ALTERNATE];
		item.mnemonicIndex = 2;
		item.name = "open";
		item.data = {id: 1};
		item.submenu = menuOf(["in"]);
		menuOf([]).addItem(item);

		var selected = 0;
		item.addEventListener(Event.SELECT, function(_) selected++);

		var copy = item.clone();
		Assert.notEquals(item, copy);
		Assert.equals("Open", copy.label);
		Assert.isTrue(copy.checked);
		Assert.isFalse(copy.enabled);
		Assert.isFalse(copy.isSeparator);
		checkKey("K", [Keyboard.SHIFT, Keyboard.ALTERNATE], copy);
		Assert.equals(2, copy.mnemonicIndex);
		Assert.equals("open", copy.name);
		Assert.isNull(copy.data);
		Assert.isNull(copy.menu);

		Assert.notEquals(item.submenu, copy.submenu);
		Assert.equals("in", labels(copy.submenu));
		Assert.notEquals(item.submenu.getItemAt(0), copy.submenu.getItemAt(0));
		Assert.isNull(copy.submenu.parent);

		copy.dispatchEvent(new Event(Event.SELECT));
		Assert.equals(0, selected);

		// The copy is a value of its own
		copy.keyEquivalentModifiers = [];
		Assert.same([Keyboard.SHIFT, Keyboard.ALTERNATE], item.keyEquivalentModifiers);
	}

	#if !flash
	public function test_cloneOfWhatAIRCannotClone():Void
	{
		// AIR throws error 2037 for a separator, and 2006 for a mnemonic past the end of the label
		var separator = new NativeMenuItem("", true).clone();
		Assert.isTrue(separator.isSeparator);

		var item = new NativeMenuItem("Open");
		item.mnemonicIndex = 3;
		item.label = "a";
		Assert.equals(3, item.clone().mnemonicIndex);
	}
	#end
}

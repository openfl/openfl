package openfl.display;

#if !flash
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.events.EventDispatcher;
import openfl.ui.Keyboard;

/**
	The NativeMenuItem class represents a single item in a menu.

	Menu items can be commands, submenus, or separator lines:

	* To create a separator, pass `true` as the `isSeparator` argument of the
	  constructor.
	* To create a submenu, assign a NativeMenu to the `submenu` property, or call
	  the `addSubmenu()` method of the menu that contains it.
	* Every other item is a command, and dispatches a `select` event when the
	  user chooses it.

	An item can be in one menu only. Use `clone()` to put a copy in another one.

	@event displaying Dispatched by this NativeMenuItem object immediately before
					  its menu is displayed, after the menu and all its items
					  dispatched `preparing`.
	@event preparing  Dispatched by this NativeMenuItem object when its menu is
					  about to be displayed. A listener can set `enabled`,
					  `checked` and the other properties to what they are at
					  that moment.
	@event select     Dispatched by this NativeMenuItem object when the user
					  chooses it, with the mouse or with its key equivalent.
					  Submenus and separators do not dispatch it. After the
					  item, its menu and each menu that one is in dispatch an
					  event of their own, whose `target` is the item.

	@see `openfl.display.NativeMenu`
	@see `openfl.ui.ContextMenuItem`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.NativeMenu)
class NativeMenuItem extends EventDispatcher
{
	/**
		Controls whether a check mark is displayed next to the item. The default
		is `false`.
	**/
	public var checked(get, set):Bool;

	/**
		Any object to associate with the item, such as the document that a list
		of recent documents opens. The menu does not use it, and `clone()` does
		not copy it.
	**/
	public var data:Dynamic;

	/**
		Controls whether the item can be chosen. An item that is not enabled is
		displayed grayed out. The default is `true`.
	**/
	public var enabled(get, set):Bool;

	/**
		Indicates whether the item is a separator line. It is set by the
		constructor.
	**/
	public var isSeparator(default, null):Bool;

	/**
		The key that chooses this item, together with the keys of
		`keyEquivalentModifiers`, or `null` for none.

		In a menu bar the key equivalent works while the menu is closed. In
		other menus it is only displayed beside the label.

		With an upper-case letter, the Shift key is added to
		`keyEquivalentModifiers`. While the Shift key is one of them, the letter
		reads back in upper case.

		The first character is the key. Use the `STRING_` constants of the
		Keyboard class for the function keys, the arrow keys, Home, End, Page
		Up, Page Down, Insert and Delete, as in `Keyboard.STRING_F5`.
	**/
	public var keyEquivalent(get, set):String;

	/**
		The modifier keys that must be held together with `keyEquivalent`: any of
		`Keyboard.COMMAND`, `Keyboard.SHIFT`, `Keyboard.CONTROL` and
		`Keyboard.ALTERNATE`. Other values are left out.

		The default is `[Keyboard.COMMAND]` on macOS and `[Keyboard.CONTROL]`
		elsewhere. `Keyboard.COMMAND` is ignored where there is no such key.

		The array is a copy: change it by assigning it again.
	**/
	public var keyEquivalentModifiers(get, set):Array<UInt>;

	/**
		The text that is displayed for the item. The default is an empty string.
	**/
	public var label(get, set):String;

	/**
		The menu that contains this item, or `null`.
	**/
	public var menu(get, never):NativeMenu;

	/**
		The position in `label` of the character that is the mnemonic of the
		item, which chooses it while its menu is open, or `-1` for none. The
		default is `-1`.

		Windows underlines the mnemonic. macOS has none.

		@throws RangeError If the value is set to less than `-1`, or to a
						   position past the end of the label.
	**/
	public var mnemonicIndex(get, set):Int;

	/**
		A name for the item, which is not displayed.

		@see `openfl.display.NativeMenu.getItemByName()`
	**/
	public var name:String;

	/**
		The menu that opens from this item, or `null` for none. An item that has
		a submenu cannot be chosen itself.

		A menu that is the submenu of an item in another menu, or of another item
		in this one, is taken from that item.

		@throws ArgumentError         If the value is or contains the menu that
									  this item is in.
		@throws IllegalOperationError If this item is a separator.
	**/
	public var submenu(get, set):NativeMenu;

	@:noCompletion private var __checked:Bool;
	@:noCompletion private var __enabled:Bool;
	@:noCompletion private var __keyEquivalent:String;
	@:noCompletion private var __keyEquivalentModifiers:Array<UInt>;
	@:noCompletion private var __label:String;
	@:noCompletion private var __menu:NativeMenu;
	@:noCompletion private var __mnemonicIndex:Int;
	@:noCompletion private var __submenu:NativeMenu;
	#if (lime >= "8.4.0")
	// What an item of the default menu bar of macOS does, such as "terminate:" for Quit
	@:noCompletion private var __systemAction:String;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(NativeMenuItem.prototype, {
			"checked": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_checked (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_checked (v); }")
			},
			"enabled": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_enabled (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_enabled (v); }")
			},
			"keyEquivalent": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_keyEquivalent (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_keyEquivalent (v); }")
			},
			"keyEquivalentModifiers": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_keyEquivalentModifiers (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_keyEquivalentModifiers (v); }")
			},
			"label": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_label (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_label (v); }")
			},
			"menu": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_menu (); }")
			},
			"mnemonicIndex": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mnemonicIndex (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_mnemonicIndex (v); }")
			},
			"submenu": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_submenu (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_submenu (v); }")
			}
		});
	}
	#end

	/**
		Creates a new item.

		@param label       The text to display.
		@param isSeparator If `true`, the item is a separator line, and its label
						   is not displayed.
	**/
	public function new(label:String = "", isSeparator:Bool = false)
	{
		super();

		this.isSeparator = isSeparator;

		__label = label != null ? label : "";
		__checked = false;
		__enabled = true;
		__keyEquivalentModifiers = [__hasCommandKey() ? Keyboard.COMMAND : Keyboard.CONTROL];
		__mnemonicIndex = -1;
	}

	/**
		Creates a copy of this item, including a copy of its submenu. The copy is
		in no menu, and has no event listeners and no `data`.
	**/
	public function clone():NativeMenuItem
	{
		var item = new NativeMenuItem(label, isSeparator);
		__copyTo(item);
		return item;
	}

	public override function toString():String
	{
		var key = keyEquivalent;
		var hasKey = key != null && key.length > 0;

		return "[NativeMenuItem label=\"" + label + "\" keyEquivalent=" + (key != null ? "\"" + key + "\"" : "null") + " keyEquivalentChar="
			+ (hasKey ? key.charCodeAt(0) : 0) + " keyEquivalentModifiers={ " + keyEquivalentModifiers.join(",") + " }]";
	}

	@:noCompletion private function __copyTo(item:NativeMenuItem):Void
	{
		item.name = name;
		item.__checked = __checked;
		item.__enabled = __enabled;
		item.__keyEquivalent = __keyEquivalent;
		item.__keyEquivalentModifiers = __keyEquivalentModifiers;
		// Not through the setter, since the label may have become shorter since
		item.__mnemonicIndex = __mnemonicIndex;
		item.__submenu = __submenu != null ? __submenu.clone() : null;
		#if (lime >= "8.4.0")
		item.__systemAction = __systemAction;
		#end
	}

	// Whether the keyboard has a Command key, which menus then use in place of Control
	@:noCompletion private static function __hasCommandKey():Bool
	{
		#if mac
		return true;
		#elseif (js && html5)
		return ~/Mac|iP(hone|ad|od)/.match(js.Browser.navigator.platform);
		#else
		return false;
		#end
	}

	// The Shift key and an upper-case letter go together: each brings the other
	@:noCompletion private function __matchShift():Void
	{
		if (__keyEquivalent == null) return;

		var upperCase = __keyEquivalent.toUpperCase();

		if (__keyEquivalentModifiers.indexOf(Keyboard.SHIFT) != -1)
		{
			__keyEquivalent = upperCase;
		}
		else if (__keyEquivalent != __keyEquivalent.toLowerCase())
		{
			__keyEquivalent = upperCase;
			keyEquivalentModifiers = __keyEquivalentModifiers.concat([Keyboard.SHIFT]);
		}
	}

	@:noCompletion private function __setMenu(value:NativeMenu):Void
	{
		if (__submenu != null)
		{
			if (__submenu.__parent == __menu) __submenu.__parent = null;
			if (__submenu.__parent == null) __submenu.__parent = value;
		}

		__menu = value;
	}

	@:noCompletion private function __update():Void
	{
		if (menu != null) menu.__update();
	}

	// Get & Set Methods
	@:noCompletion private function get_checked():Bool
	{
		return __checked;
	}

	@:noCompletion private function set_checked(value:Bool):Bool
	{
		__checked = value;
		__update();
		return value;
	}

	@:noCompletion private function get_enabled():Bool
	{
		return __enabled;
	}

	@:noCompletion private function set_enabled(value:Bool):Bool
	{
		__enabled = value;
		__update();
		return value;
	}

	@:noCompletion private function get_keyEquivalent():String
	{
		return __keyEquivalent;
	}

	@:noCompletion private function set_keyEquivalent(value:String):String
	{
		__keyEquivalent = value;
		__matchShift();
		__update();
		return value;
	}

	@:noCompletion private function get_keyEquivalentModifiers():Array<UInt>
	{
		return __keyEquivalentModifiers.copy();
	}

	@:noCompletion private function set_keyEquivalentModifiers(value:Array<UInt>):Array<UInt>
	{
		__keyEquivalentModifiers = [];

		if (value != null)
		{
			for (modifier in [Keyboard.COMMAND, Keyboard.SHIFT, Keyboard.CONTROL, Keyboard.ALTERNATE])
			{
				if (value.indexOf(modifier) != -1) __keyEquivalentModifiers.push(modifier);
			}
		}

		__matchShift();
		__update();
		return value;
	}

	@:noCompletion private function get_label():String
	{
		return __label;
	}

	@:noCompletion private function set_label(value:String):String
	{
		__label = value != null ? value : "";
		__update();
		return value;
	}

	@:noCompletion private function get_menu():NativeMenu
	{
		// An item may have been taken out of ContextMenu.customItems, which is an array
		if (__menu != null && __menu.__items.indexOf(this) == -1)
		{
			__setMenu(null);
		}

		return __menu;
	}

	@:noCompletion private function get_mnemonicIndex():Int
	{
		return __mnemonicIndex;
	}

	@:noCompletion private function set_mnemonicIndex(value:Int):Int
	{
		if (value < -1 || value >= __label.length)
		{
			throw new RangeError("Error #2006: The supplied index is out of bounds.", 2006);
		}

		__mnemonicIndex = value;
		__update();
		return value;
	}

	@:noCompletion private function get_submenu():NativeMenu
	{
		return __submenu;
	}

	@:noCompletion private function set_submenu(value:NativeMenu):NativeMenu
	{
		if (isSeparator)
		{
			throw new IllegalOperationError("Error #2037: Functions called in incorrect sequence, or earlier call was unsuccessful.", 2037);
		}

		if (value == __submenu) return value;

		var menu = this.menu;
		if (menu != null) menu.__checkSubmenu(value);
		if (value != null && value.__parent != null) value.__parent.__releaseSubmenu(value);

		__setMenu(null);
		__submenu = value;
		__setMenu(menu);
		__update();
		return value;
	}
}
#else
typedef NativeMenuItem = flash.display.NativeMenuItem;
#end

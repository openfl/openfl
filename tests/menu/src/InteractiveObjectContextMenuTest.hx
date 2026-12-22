package;

import openfl.display.NativeMenu;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.errors.IllegalOperationError;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.EventPhase;
import openfl.events.MouseEvent;
import openfl.ui.ContextMenu;
import openfl.ui.ContextMenuItem;
import utest.Assert;

/**
	A `contextMenu` event that a program dispatches shows the menu as a right click does. In AIR, a
	menu that is shown waits for the user, so the menus here have nothing to show in the end, and get
	all their events up to there.
**/
class InteractiveObjectContextMenuTest extends MenuTest
{
	private static var MENU_EVENTS:Array<String> = [
		ContextMenuEvent.MENU_SELECT,
		ContextMenuEvent.MENU_ITEM_SELECT,
		Event.PREPARING,
		Event.DISPLAYING,
		Event.SELECT
	];

	private var child:Sprite;
	private var entries:Array<String>;
	private var parent:Sprite;
	private var stage:Stage;

	public function setup():Void
	{
		entries = [];
		stage = TestStage.get();
		parent = new Sprite();
		child = new Sprite();
		child.x = 5;
		child.y = 7;
		parent.addChild(child);
		stage.addChild(parent);
		log(entries, parent, "parent", [MouseEvent.CONTEXT_MENU]);
		log(entries, child, "child", [MouseEvent.CONTEXT_MENU]);
	}

	public function teardown():Void
	{
		stage.removeChild(parent);
	}

	private function menu(name:String):ContextMenu
	{
		var menu = new ContextMenu();
		log(entries, menu, name, MENU_EVENTS);
		return menu;
	}

	private function dispatch(?bubbles:Bool = true):Bool
	{
		return child.dispatchEvent(new MouseEvent(MouseEvent.CONTEXT_MENU, bubbles, true, 3, 4));
	}

	public function test_contextMenu():Void
	{
		Assert.isNull(child.contextMenu);
		var menu = new ContextMenu();
		child.contextMenu = menu;
		parent.contextMenu = menu;
		Assert.equals(menu, child.contextMenu);
		Assert.equals(menu, parent.contextMenu);
		child.contextMenu = null;
		Assert.isNull(child.contextMenu);

		// Any menu will do
		var nativeMenu = new NativeMenu();
		child.contextMenu = nativeMenu;
		Assert.equals(nativeMenu, child.contextMenu);
	}

	#if !flash
	public function test_objectRemovedInMenuSelect():Void
	{
		// AIR throws a TypeError for the stage that its own code has no longer
		var menu = menu("menu");
		menu.addEventListener(ContextMenuEvent.MENU_SELECT, function(_) parent.removeChild(child));
		child.contextMenu = menu;
		dispatch();
		Assert.same(["child contextMenu", "menu menuSelect", "menu preparing", "menu displaying"], entries);
	}	#end


	public function test_stageHasNone():Void
	{
		Assert.isNull(stage.contextMenu);
		throws(function() stage.contextMenu = new ContextMenu(), IllegalOperationError, 2071,
			"The Stage class does not implement this property or method.");
		Assert.isNull(stage.contextMenu);
	}

	public function test_noMenu():Void
	{
		Assert.isTrue(dispatch());
		Assert.same(["child contextMenu", "parent contextMenu"], entries);
	}

	public function test_nearestMenu():Void
	{
		parent.contextMenu = menu("menu");
		Assert.isTrue(dispatch());
		Assert.same([
			"child contextMenu",
			"parent contextMenu",
			"menu menuSelect",
			"menu preparing",
			"menu displaying"
		], entries);

		// The menu of the child takes the event
		entries.splice(0, entries.length);
		child.contextMenu = menu("child menu");
		dispatch();
		Assert.same([
			"child contextMenu",
			"child menu menuSelect",
			"child menu preparing",
			"child menu displaying"
		], entries);
	}

	public function test_menuSelectEvent():Void
	{
		var menu = menu("menu");
		var events:Array<ContextMenuEvent> = [];
		menu.addEventListener(ContextMenuEvent.MENU_SELECT, function(event) events.push(event));
		parent.contextMenu = menu;
		dispatch();
		Assert.equals(1, events.length);
		Assert.equals(menu, events[0].target);
		Assert.equals(child, events[0].mouseTarget);
		Assert.equals(parent, events[0].contextMenuOwner);
		Assert.isFalse(events[0].bubbles);
		Assert.isFalse(events[0].cancelable);
		Assert.isFalse(events[0].isMouseTargetInaccessible);
	}

	public function test_nativeMenuGetsMenuSelectToo():Void
	{
		var menu = new NativeMenu();
		log(entries, menu, "menu", MENU_EVENTS);
		child.contextMenu = menu;
		dispatch();
		Assert.same(["child contextMenu", "menu menuSelect", "menu preparing", "menu displaying"], entries);
	}

	public function test_eventThatDoesNotBubble():Void
	{
		parent.contextMenu = menu("menu");
		dispatch(false);
		Assert.same(["child contextMenu"], entries);
		child.contextMenu = parent.contextMenu;
		dispatch(false);
		Assert.equals(5, entries.length);
	}

	public function test_listenersThatStopTheMenu():Void
	{
		var stop:MouseEvent->Void = null;
		child.addEventListener(MouseEvent.CONTEXT_MENU, function(event) stop(event));
		child.contextMenu = menu("menu");
		parent.contextMenu = child.contextMenu;

		stop = function(event) event.preventDefault();
		Assert.isFalse(dispatch());
		Assert.same(["child contextMenu", "parent contextMenu"], entries);

		entries.splice(0, entries.length);
		stop = function(event) event.stopImmediatePropagation();
		dispatch();
		Assert.same(["child contextMenu"], entries);

		// The menu of the same object is still shown
		entries.splice(0, entries.length);
		stop = function(event) event.stopPropagation();
		dispatch();
		Assert.same(["child contextMenu", "menu menuSelect", "menu preparing", "menu displaying"], entries);

		// That of an object further up is not
		entries.splice(0, entries.length);
		child.contextMenu = null;
		dispatch();
		Assert.same(["child contextMenu"], entries);
	}

	public function test_listenerThatSetsTheMenu():Void
	{
		// In AIR, the first menu that an object ever has comes too late here
		child.contextMenu = menu("menu");
		child.contextMenu = null;
		child.addEventListener(MouseEvent.CONTEXT_MENU, function(_) child.contextMenu = menu("menu"));
		dispatch();
		Assert.same(["child contextMenu", "menu menuSelect", "menu preparing", "menu displaying"], entries);
	}

	public function test_captureListenerThatSetsTheMenu():Void
	{
		parent.addEventListener(MouseEvent.CONTEXT_MENU, function(event)
		{
			Assert.equals(EventPhase.CAPTURING_PHASE, event.eventPhase);
			parent.contextMenu = menu("menu");
		}, true);
		dispatch();
		// Not already on the way down
		Assert.same([
			"child contextMenu",
			"parent contextMenu",
			"menu menuSelect",
			"menu preparing",
			"menu displaying"
		], entries);
	}

	public function test_menuReplacedInMenuSelect():Void
	{
		var first = menu("first");
		first.addEventListener(ContextMenuEvent.MENU_SELECT, function(_) child.contextMenu = menu("second"));
		child.contextMenu = first;
		dispatch();
		Assert.same(["child contextMenu", "first menuSelect", "first preparing", "first displaying"], entries);
	}

	#if !flash
	// The order is that of a real right click in AIR, where this menu would wait for the user
	public function test_itemsGetPreparingAndDisplaying():Void
	{
		var menu = menu("menu");
		var a = new ContextMenuItem("a");
		var c = new ContextMenuItem("c");
		log(entries, a, "a", MENU_EVENTS);
		log(entries, c, "c", MENU_EVENTS);
		menu.customItems = [a, c];
		// Leaves nothing to show, but every item there was still gets its events
		a.addEventListener(Event.PREPARING, function(_) menu.removeAllItems());
		child.contextMenu = menu;
		dispatch();
		Assert.same([
			"child contextMenu",
			"menu menuSelect",
			"menu preparing",
			"a preparing",
			"c preparing",
			"menu displaying",
			"a displaying",
			"c displaying"
		], entries);
	}
	#end

	public function test_onlyHiddenItems():Void
	{
		var menu = menu("menu");
		var hidden = new ContextMenuItem("hidden", false, true, false);
		log(entries, hidden, "hidden", MENU_EVENTS);
		menu.customItems = [hidden];
		child.contextMenu = menu;
		dispatch();
		menu.display(stage, 0, 0);
		Assert.same([
			"child contextMenu",
			"menu menuSelect",
			"menu preparing",
			"menu displaying",
			"menu preparing",
			"menu displaying"
		], entries);
	}

	public function test_itemsRemovedInMenuSelectGetNoEvents():Void
	{
		var menu = menu("menu");
		var a = new ContextMenuItem("a");
		log(entries, a, "a", MENU_EVENTS);
		menu.customItems = [a];
		menu.addEventListener(ContextMenuEvent.MENU_SELECT, function(_) menu.removeAllItems());
		child.contextMenu = menu;
		dispatch();
		Assert.same(["child contextMenu", "menu menuSelect", "menu preparing", "menu displaying"], entries);
	}
}

package;

import openfl.display.Sprite;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.MouseEvent;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class ContextMenuEventTest extends Test
{
	public function test_constants():Void
	{
		Assert.equals("menuItemSelect", ContextMenuEvent.MENU_ITEM_SELECT);
		Assert.equals("menuSelect", ContextMenuEvent.MENU_SELECT);
		Assert.equals("contextMenu", MouseEvent.CONTEXT_MENU);
		#if (!flash || air)
		Assert.equals("preparing", Event.PREPARING);
		Assert.equals("displaying", Event.DISPLAYING);
		#end
		Assert.equals("select", Event.SELECT);
	}

	public function test_new():Void
	{
		var event = new ContextMenuEvent(ContextMenuEvent.MENU_SELECT);
		Assert.equals("menuSelect", event.type);
		Assert.isFalse(event.bubbles);
		Assert.isFalse(event.cancelable);
		Assert.isNull(event.mouseTarget);
		Assert.isNull(event.contextMenuOwner);
		Assert.isFalse(event.isMouseTargetInaccessible);
	}

	public function test_clone():Void
	{
		var mouseTarget = new Sprite();
		var owner = new Sprite();
		var event = new ContextMenuEvent("type", true, true, mouseTarget, owner);
		event.isMouseTargetInaccessible = true;
		var copy = event.clone();
		Assert.equals("type", copy.type);
		Assert.isTrue(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals(mouseTarget, copy.mouseTarget);
		Assert.equals(owner, copy.contextMenuOwner);
		Assert.isFalse(copy.isMouseTargetInaccessible);
	}

	public function test_toString():Void
	{
		Assert.equals('[ContextMenuEvent type="menuSelect" bubbles=false cancelable=false eventPhase=2 mouseTarget=null contextMenuOwner=null]',
			new ContextMenuEvent(ContextMenuEvent.MENU_SELECT).toString());
	}
}

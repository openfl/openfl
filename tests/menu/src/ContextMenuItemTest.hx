package;

import openfl.display.NativeMenuItem;
import openfl.ui.ContextMenuItem;
import openfl.ui.Keyboard;
import utest.Assert;

class ContextMenuItemTest extends MenuTest
{
	public function test_new():Void
	{
		var item = new ContextMenuItem("Reset");
		Assert.equals("Reset", item.caption);
		Assert.equals("Reset", item.label);
		Assert.isFalse(item.separatorBefore);
		Assert.isTrue(item.enabled);
		Assert.isTrue(item.visible);
		Assert.isFalse(item.checked);
		Assert.isFalse(item.isSeparator);
		Assert.isNull(item.menu);

		item = new ContextMenuItem("Reset", true, false, false);
		Assert.isTrue(item.separatorBefore);
		Assert.isFalse(item.enabled);
		Assert.isFalse(item.visible);

		Assert.equals("", new ContextMenuItem(null).caption);
	}

	public function test_captionIsLabel():Void
	{
		var item = new ContextMenuItem("a");
		item.caption = "b";
		Assert.equals("b", item.label);
		item.label = "c";
		Assert.equals("c", item.caption);
		item.caption = null;
		Assert.equals("", item.caption);
	}

	public function test_visibleAndSeparatorBefore():Void
	{
		var item = new ContextMenuItem("a");
		item.visible = false;
		Assert.isFalse(item.visible);
		item.separatorBefore = true;
		Assert.isTrue(item.separatorBefore);
	}

	public function test_clone():Void
	{
		var item = new ContextMenuItem("a", true, false, false);
		item.checked = true;
		item.name = "name";
		item.data = {};
		item.keyEquivalent = "z";
		item.submenu = menuOf(["in"]);
		var copy:NativeMenuItem = item.clone();
		Assert.isOfType(copy, ContextMenuItem);
		var copy:ContextMenuItem = cast copy;
		Assert.equals("a", copy.caption);
		Assert.isTrue(copy.separatorBefore);
		Assert.isFalse(copy.enabled);
		Assert.isFalse(copy.visible);
		Assert.isTrue(copy.checked);
		Assert.equals("name", copy.name);
		Assert.isNull(copy.data);
		Assert.equals("z", copy.keyEquivalent);
		Assert.equals("in", labels(copy.submenu));

		copy = cast new ContextMenuItem("b").clone();
		Assert.isFalse(copy.separatorBefore);
		Assert.isTrue(copy.enabled);
		Assert.isTrue(copy.visible);
	}

	public function test_toString():Void
	{
		var item = new ContextMenuItem("a");
		item.keyEquivalentModifiers = [Keyboard.CONTROL];
		Assert.equals('[NativeMenuItem label="a" keyEquivalent=null keyEquivalentChar=0 keyEquivalentModifiers={ 17 }]', item.toString());
	}
}

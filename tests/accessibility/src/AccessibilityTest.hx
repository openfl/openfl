package;

import openfl.accessibility.Accessibility;
import openfl.accessibility.ISearchableText;
import openfl.accessibility.ISimpleTextSelection;
import openfl.display.Sprite;
import openfl.errors.TypeError;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives where no screen reader runs
class AccessibilityTest extends Test
{
	public function test_active()
	{
		Assert.isFalse(Accessibility.active);
	}

	public function test_updateProperties()
	{
		Accessibility.updateProperties();
		Assert.isFalse(Accessibility.active);
	}

	public function test_sendEvent()
	{
		Accessibility.sendEvent(new Sprite(), 0, 0x800E);
		Accessibility.sendEvent(new Sprite(), 1, 0x8005, true);

		try
		{
			Accessibility.sendEvent(null, 0, 0x800E);
			Assert.fail("no error");
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
			Assert.equals("Error #2007: Parameter source must be non-null.", error.message);
		}
	}

	#if !flash
	public function test_interfaces()
	{
		var text = new Text();
		var searchable:ISearchableText = text;
		var selection:ISimpleTextSelection = text;
		Assert.equals("abc", searchable.searchText);
		Assert.equals(1, selection.selectionAnchorIndex);
		Assert.equals(2, selection.selectionActiveIndex);
	}
	#end
}

#if !flash
private class Text implements ISearchableText implements ISimpleTextSelection
{
	public var searchText(get, never):String;
	public var selectionActiveIndex(get, never):Int;
	public var selectionAnchorIndex(get, never):Int;

	public function new() {}

	private function get_searchText():String
	{
		return "abc";
	}

	private function get_selectionActiveIndex():Int
	{
		return 2;
	}

	private function get_selectionAnchorIndex():Int
	{
		return 1;
	}
}
#end

package;

import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextInteractionMode;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives on Windows.
**/
class TextInteractionModeTest extends Test
{
	public function test_constants()
	{
		Assert.equals("normal", (TextInteractionMode.NORMAL : Dynamic));
		Assert.equals("selection", (TextInteractionMode.SELECTION : Dynamic));
		Assert.equals("textInteractionModeChange", Event.TEXT_INTERACTION_MODE_CHANGE);
	}

	public function test_textInteractionMode()
	{
		var textField = new TextField();
		Assert.equals("normal", (textField.textInteractionMode : Dynamic));
		textField.selectable = false;
		Assert.equals("normal", (textField.textInteractionMode : Dynamic));
	}
}

package;

import openfl.display.Sprite;
import openfl.events.KeyboardEvent;
import utest.Assert;
import utest.Test;

class KeyboardEventTest extends Test
{
	public function test_altKey()
	{
		// TODO: Confirm functionality

		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		var exists = keyboardEvent.altKey;

		Assert.notNull(exists);
	}

	public function test_charCode()
	{
		// TODO: Confirm functionality

		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		var exists = keyboardEvent.charCode;

		Assert.notNull(exists);
	}

	public function test_ctrlKey()
	{
		// TODO: Confirm functionality

		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		var exists = keyboardEvent.ctrlKey;

		Assert.notNull(exists);
	}

	public function test_keyCode()
	{
		// TODO: Confirm functionality

		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		var exists = keyboardEvent.keyCode;

		Assert.notNull(exists);
	}

	public function test_shiftKey()
	{
		// TODO: Confirm functionality

		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		var exists = keyboardEvent.shiftKey;

		Assert.notNull(exists);
	}

	public function test_new_()
	{
		// as in AIR 32
		var keyboardEvent = new KeyboardEvent(KeyboardEvent.KEY_DOWN);
		Assert.isTrue(keyboardEvent.bubbles);
		Assert.isFalse(keyboardEvent.cancelable);

		var parent = new Sprite();
		var child = new Sprite();
		parent.addChild(child);
		var target:Dynamic = null;
		parent.addEventListener(KeyboardEvent.KEY_DOWN, function(event:KeyboardEvent) target = event.target);
		child.dispatchEvent(keyboardEvent);
		Assert.equals(child, target);
	}
}

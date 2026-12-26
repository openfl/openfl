package;

import openfl.events.GameInputEvent;
import utest.Assert;
import utest.Test;

class GameInputEventTest extends Test
{
	public function test_device()
	{
		// TODO: Confirm functionality

		var gameInputEvent = new GameInputEvent(GameInputEvent.DEVICE_ADDED);
		var exists = gameInputEvent.device;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// as in AIR 32
		var gameInputEvent = new GameInputEvent(GameInputEvent.DEVICE_ADDED);
		Assert.isFalse(gameInputEvent.bubbles);
		Assert.isFalse(gameInputEvent.cancelable);
	}
}

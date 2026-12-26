package;

import openfl.events.UncaughtErrorEvent;
import utest.Assert;
import utest.Test;

class UncaughtErrorEventTest extends Test
{
	public function test_info()
	{
		// TODO: Confirm functionality

		var uncaughtErrorEvent = new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR);
		var exists = uncaughtErrorEvent.error;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// as in AIR 32
		var uncaughtErrorEvent = new UncaughtErrorEvent();
		Assert.equals(UncaughtErrorEvent.UNCAUGHT_ERROR, uncaughtErrorEvent.type);
		Assert.isTrue(uncaughtErrorEvent.bubbles);
		Assert.isTrue(uncaughtErrorEvent.cancelable);
	}
}

package;

import openfl.errors.ArgumentError;
import openfl.events.AsyncErrorEvent;
import utest.Assert;
import utest.Test;

class AsyncErrorEventTest extends Test
{
	public function test_error()
	{
		// TODO: Confirm functionality

		var asyncErrorEvent = new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR);
		var exists = asyncErrorEvent.error;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var asyncErrorEvent = new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR);

		Assert.notNull(asyncErrorEvent);
	}

	// Expected values are what Adobe AIR 32 gives.
	public function test_errorID()
	{
		var error = new ArgumentError("message", 77);
		var event = new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false, "text", error);

		Assert.equals(77, event.errorID);
		Assert.equals(error, event.error);
		Assert.equals("text", event.text);
		Assert.equals(77, cast(event.clone(), AsyncErrorEvent).errorID);

		Assert.equals(0, new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false, "text", null).errorID);
		#if !flash
		Assert.equals(0, new AsyncErrorEvent(AsyncErrorEvent.ASYNC_ERROR, false, false, "text", "not an Error").errorID);
		#end
	}
}

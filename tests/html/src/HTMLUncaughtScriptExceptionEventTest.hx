package;

import openfl.errors.TypeError;
#if (!flash || air)
import openfl.events.HTMLUncaughtScriptExceptionEvent;
#end
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class HTMLUncaughtScriptExceptionEventTest extends Test
{
	#if (!flash || air)
	public function test_type()
	{
		Assert.equals("uncaughtScriptException", HTMLUncaughtScriptExceptionEvent.UNCAUGHT_SCRIPT_EXCEPTION);
	}

	public function test_new_()
	{
		var values:Array<Dynamic> = [5, 0, true, false, "text", "", {a: 1}, {stackTrace: null}, [1], new Plain()];

		for (value in values)
		{
			var event = new HTMLUncaughtScriptExceptionEvent(value);

			Assert.equals("uncaughtScriptException", event.type);
			Assert.isFalse(event.bubbles);
			Assert.isTrue(event.cancelable);
			Assert.isTrue(event.exceptionValue == value);
			Assert.isNull(event.stackTrace);
		}
	}

	public function test_new_null()
	{
		raises(null, 1009, "Error #1009: Cannot access a property or method of a null object reference.");
	}

	public function test_stackTrace()
	{
		var first = {sourceURL: "app:/a.html", line: 3.0, functionName: "f"};
		var trace = [first];
		var event = new HTMLUncaughtScriptExceptionEvent({stackTrace: trace});

		// a copy, with the same things in it
		Assert.equals(1, event.stackTrace.length);
		Assert.equals(first, event.stackTrace[0]);
		Assert.notEquals(trace, event.stackTrace);
		trace.push(first);
		Assert.equals(1, event.stackTrace.length);

		Assert.equals(0, new HTMLUncaughtScriptExceptionEvent({stackTrace: []}).stackTrace.length);
		Assert.equals(1, new HTMLUncaughtScriptExceptionEvent(event).stackTrace.length);

		event.stackTrace = trace;
		Assert.equals(trace, event.stackTrace);
		event.stackTrace = null;
		Assert.isNull(event.stackTrace);
	}

	public function test_stackTrace_notAnArray()
	{
		raises({stackTrace: "text"}, 1034, null);
		raises({stackTrace: 5}, 1034, "Error #1034: Type Coercion failed: cannot convert 5 to Array.");
		raises({stackTrace: {}}, 1034, null);
	}

	public function test_clone()
	{
		var trace = [{sourceURL: "app:/a.html", line: 3.0, functionName: "f"}];
		var value = {stackTrace: trace};
		var event = new HTMLUncaughtScriptExceptionEvent(value);
		event.stackTrace = null;

		// it takes the trace of the value again
		var copy = cast(event.clone(), HTMLUncaughtScriptExceptionEvent);
		Assert.notEquals(event, copy);
		Assert.equals("uncaughtScriptException", copy.type);
		Assert.isFalse(copy.bubbles);
		Assert.isTrue(copy.cancelable);
		Assert.equals(value, copy.exceptionValue);
		Assert.equals(1, copy.stackTrace.length);
		Assert.equals(trace[0], copy.stackTrace[0]);

		event.exceptionValue = 7;
		Assert.equals(7, cast(event.clone(), HTMLUncaughtScriptExceptionEvent).exceptionValue);
	}

	private function raises(value:Dynamic, id:Int, message:String):Void
	{
		try
		{
			new HTMLUncaughtScriptExceptionEvent(value);
			Assert.fail("nothing was thrown");
		}
		catch (error:TypeError)
		{
			Assert.equals(id, error.errorID);
			if (message != null) Assert.equals(message, error.message);
		}
	}
	#end
}

private class Plain
{
	public var stackTrace:Array<Int>;

	public function new() {}
}

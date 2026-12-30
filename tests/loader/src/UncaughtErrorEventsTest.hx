package;

import openfl.Lib;
import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.UncaughtErrorEvent;
import openfl.events.UncaughtErrorEvents;
import utest.Assert;
import utest.Test;

class UncaughtErrorEventsTest extends Test
{
	public function test_new_()
	{
		// TODO: Confirm functionality

		var uncaughtErrorEvents = new UncaughtErrorEvents();

		Assert.notNull(uncaughtErrorEvents);
	}

	/**
		An error that nothing catches comes from the `LoaderInfo`, and an event that a program dispatches itself from the
		object it was dispatched to, as in AIR 32.
	**/
	public function test_target()
	{
		var loaderInfo = Lib.current.loaderInfo;
		var uncaughtErrorEvents = loaderInfo.uncaughtErrorEvents;
		var events:Array<Array<Dynamic>> = [];
		function onError(event:UncaughtErrorEvent):Void
		{
			event.preventDefault();
			events.push([event.error, event.target, event.currentTarget, event.eventPhase]);
		}
		uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onError);

		// Haxe 4.1 wraps any other value in AIR
		var error = new Error("thrown");
		var dispatcher = new EventDispatcher();
		dispatcher.addEventListener("test", function(event:Event):Void throw error);
		dispatcher.dispatchEvent(new Event("test"));
		uncaughtErrorEvents.dispatchEvent(new UncaughtErrorEvent(UncaughtErrorEvent.UNCAUGHT_ERROR, true, true, "dispatched"));
		uncaughtErrorEvents.removeEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onError);

		Assert.equals(2, events.length);
		Assert.isTrue(events[0][0] == error);
		Assert.isTrue(events[0][1] == loaderInfo);
		Assert.isTrue(events[0][2] == loaderInfo);
		Assert.equals(2, events[0][3]);
		Assert.equals("dispatched", events[1][0]);
		Assert.isTrue(events[1][1] == uncaughtErrorEvents);
		Assert.isTrue(events[1][2] == uncaughtErrorEvents);
		Assert.equals(2, events[1][3]);
	}
}

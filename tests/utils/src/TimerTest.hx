package;

import openfl.errors.RangeError;
import openfl.events.TimerEvent;
import openfl.utils.Timer;
import utest.Assert;
import utest.Async;
import utest.Test;

class TimerTest extends Test
{
	public function test_new_()
	{
		var timer_default = new Timer(123);

		Assert.equals(false, timer_default.running);
		Assert.equals(123, timer_default.delay);
		Assert.equals(0, timer_default.repeatCount);
		Assert.equals(0, timer_default.currentCount);

		var timer = new Timer(234, 5);

		Assert.equals(false, timer.running);
		Assert.equals(234, timer.delay);
		Assert.equals(5, timer.repeatCount);
		Assert.equals(0, timer.currentCount);
	}

	public function test_newError()
	{
		for (delay in [-100.0, -0.5, Math.NaN, Math.NEGATIVE_INFINITY])
		{
			try
			{
				new Timer(delay);
				Assert.fail(Std.string(delay));
			}
			catch (error:RangeError)
			{
				Assert.equals("Error #2066: The Timer delay specified is out of range.", error.message);
				Assert.equals(2066, error.errorID);
			}
		}
	}

	// What a timer does, with its count and whether it runs, as AIR 32 has it. `change` is called for each event.
	private function check(async:Async, delay:Float, repeatCount:Int, change:Timer->String->Void, expected:String):Void
	{
		var log = [];
		var timer = new Timer(delay, repeatCount);
		function onEvent(event:TimerEvent):Void
		{
			log.push(event.type + " " + timer.currentCount + (timer.running ? " runs" : ""));
			Assert.isTrue(event.target == timer);
			change(timer, event.type);
		}
		timer.addEventListener(TimerEvent.TIMER, onEvent);
		timer.addEventListener(TimerEvent.TIMER_COMPLETE, onEvent);
		timer.start();
		#if (!flash && !js)
		if (openfl.Lib.application == null)
		{
			// Nothing ticks without an application
			while (@:privateAccess timer.__timer != null && log.length < 100)
			{
				@:privateAccess timer.timer_onTimer();
			}
			Assert.isFalse(timer.running);
			Assert.equals(expected, log.join(", "));
			async.done();
			return;
		}
		#end
		haxe.Timer.delay(function()
		{
			Assert.isFalse(timer.running);
			timer.stop();
			Assert.equals(expected, log.join(", "));
			async.done();
		}, 600);
	}

	@:timeout(10000)
	public function test_ticks(async:Async)
	{
		// It runs until the last event of the timer is over
		check(async, 10, 3, function(timer, type) {}, "timer 1 runs, timer 2 runs, timer 3 runs, timerComplete 3");
	}

	@:timeout(10000)
	public function test_ticks_moreAtTheEnd(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (timer.currentCount == 2) timer.repeatCount = 3;
		}, "timer 1 runs, timer 2 runs, timer 3 runs, timerComplete 3");
	}

	@:timeout(10000)
	public function test_ticks_less(async:Async)
	{
		check(async, 10, 5, function(timer, type)
		{
			if (timer.currentCount == 2) timer.repeatCount = 1;
		}, "timer 1 runs, timer 2 runs, timerComplete 2");
	}

	@:timeout(10000)
	public function test_ticks_stopAtTheEnd(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (timer.currentCount == 2) timer.stop();
		}, "timer 1 runs, timer 2 runs, timerComplete 2");
	}

	@:timeout(10000)
	public function test_ticks_stopBefore(async:Async)
	{
		check(async, 10, 3, function(timer, type)
		{
			if (timer.currentCount == 2) timer.stop();
		}, "timer 1 runs, timer 2 runs");
	}

	@:timeout(10000)
	public function test_ticks_resetAtTheEnd(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (timer.currentCount == 2) timer.reset();
		}, "timer 1 runs, timer 2 runs" #if !flash + ", timerComplete 0" #end);
	}

	@:timeout(10000)
	public function test_ticks_delayAtTheEnd(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (timer.currentCount == 2) timer.delay = 20;
		}, "timer 1 runs, timer 2 runs, timerComplete 2");
	}

	@:timeout(10000)
	public function test_ticks_startAtTheEnd(async:Async)
	{
		// OpenFL has always gone on after this, where the timer of Flash runs until the listeners are through
		check(async, 10, 2, function(timer, type)
		{
			if (type == TimerEvent.TIMER && timer.currentCount < 4) timer.start();
		}, "timer 1 runs, timer 2 runs, timerComplete 2" #if !flash + " runs, timer 3 runs, timerComplete 3 runs, timer 4 runs, timerComplete 4" #end);
	}

	@:timeout(10000)
	public function test_ticks_stopAndStartAtTheEnd(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (type != TimerEvent.TIMER || timer.currentCount != 2) return;
			timer.stop();
			timer.start();
		}, "timer 1 runs, timer 2 runs, timerComplete 2" #if !flash + " runs, timer 3 runs, timerComplete 3" #end);
	}

	@:timeout(10000)
	public function test_ticks_resetAndStartAtTheEnd(async:Async)
	{
		var rounds = 0;
		check(async, 10, 2, function(timer, type)
		{
			if (type != TimerEvent.TIMER || timer.currentCount != 2 || rounds++ == 1) return;
			timer.reset();
			timer.start();
		}, "timer 1 runs, timer 2 runs, " #if !flash + "timerComplete 0 runs, " #end + "timer 1 runs, timer 2 runs, timerComplete 2");
	}

	@:timeout(10000)
	public function test_ticks_startAgain(async:Async)
	{
		check(async, 10, 2, function(timer, type)
		{
			if (type == TimerEvent.TIMER_COMPLETE && timer.repeatCount == 2)
			{
				timer.reset();
				timer.repeatCount = 1;
				timer.start();
			}
		}, "timer 1 runs, timer 2 runs, timerComplete 2, timer 1 runs, timerComplete 1");
	}

	#if !air
	// The debugger of AIR writes an error down
	@:timeout(10000)
	public function test_ticks_error(async:Async)
	{
		if (openfl.Lib.current == null || openfl.Lib.current.stage == null)
		{
			async.done();
			Assert.pass();
			return;
		}
		var errors = 0;
		function onError(event:openfl.events.UncaughtErrorEvent):Void
		{
			event.preventDefault();
			errors++;
		}
		openfl.Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, onError);
		check(async, 10, 2, function(timer, type)
		{
			if (type == TimerEvent.TIMER) throw "error";
			Assert.equals(2, errors);
			openfl.Lib.current.loaderInfo.uncaughtErrorEvents.removeEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, onError);
		}, "timer 1 runs, timer 2 runs, timerComplete 2");
	}
	#end

	#if !flash
	/**
		Without a listener for `uncaughtError` the error goes on to who called.
	**/
	public function test_running_afterAnError()
	{
		var timer = new Timer(100000, 2);
		var ends = 0;
		var runs = [];
		timer.addEventListener(TimerEvent.TIMER, function(event:TimerEvent)
		{
			runs.push(timer.running);
			throw "error of the test";
		});
		timer.addEventListener(TimerEvent.TIMER_COMPLETE, function(event:TimerEvent) ends++);
		timer.start();
		var tick = function():String
		{
			try
			{
				@:privateAccess timer.timer_onTimer();
			}
			catch (e:Dynamic)
			{
				return Std.string(e);
			}
			return null;
		}
		// Without a stage nobody else takes the error either
		var stage = openfl.Lib.current != null ? openfl.Lib.current.stage : null;
		if (stage != null) Assert.isFalse(@:privateAccess stage.__uncaughtErrorEvents.__enabled);

		Assert.equals("error of the test", tick());
		Assert.isTrue(timer.running);
		Assert.equals("error of the test", tick());
		Assert.isFalse(timer.running);
		Assert.equals("true,true", runs.join(","));
		Assert.equals(0, ends);

		timer.repeatCount = 4;
		timer.start();
		Assert.isTrue(timer.running);
		Assert.isTrue(@:privateAccess timer.__timer != null);
		timer.stop();
	}
	#end

	public function test_delay()
	{
		var timer = new Timer(123);
		timer.start();

		Assert.equals(123, timer.delay);
		Assert.equals(true, timer.running);

		timer.delay = 321;

		Assert.equals(321, timer.delay);
		Assert.equals(true, timer.running);
	}

	public function test_repeatCount()
	{
		var timer_default = new Timer(123);

		Assert.equals(0, timer_default.repeatCount);

		var timer = new Timer(123, 3);

		Assert.equals(3, timer.repeatCount);

		timer.repeatCount = 10;

		Assert.equals(10, timer.repeatCount);
	}

	public function test_running()
	{
		var timer = new Timer(123);

		Assert.equals(false, timer.running);

		timer.start();

		Assert.equals(true, timer.running);
	}

	public function test_reset()
	{
		var timer = new Timer(123);
		timer.start();

		Assert.equals(true, timer.running);

		timer.reset();

		Assert.equals(0, timer.currentCount);
		Assert.equals(false, timer.running);
	}

	public function test_start()
	{
		var timer = new Timer(123);

		Assert.equals(false, timer.running);

		timer.start();

		Assert.equals(true, timer.running);
	}

	public function test_stop()
	{
		var timer = new Timer(123);
		timer.start();

		Assert.equals(true, timer.running);

		timer.stop();

		Assert.equals(false, timer.running);
	}
}

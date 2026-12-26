package;

import haxe.Timer;
import openfl.Lib;
import openfl.display.Stage;
import openfl.events.EventPhase;
import openfl.events.VsyncStateChangeAvailabilityEvent;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	`Stage.vsyncEnabled`, which can be changed where AIR 32 can too: when the window is drawn with the graphics card.
**/
#if (!flash || air)
class StageVsyncTest extends Test
{
	private function getStage():Stage
	{
		return Lib.current != null ? Lib.current.stage : null;
	}

	#if flash
	@Ignored
	#end
	@:timeout(5000)
	public function test_availability(async:Async):Void
	{
		#if flash
		// AIR dispatches it after its first frame, which was before this test
		async.done();
		#else
		var stage = getStage();
		if (stage == null || stage.window == null)
		{
			Assert.pass();
			return async.done();
		}

		var events:Array<VsyncStateChangeAvailabilityEvent> = [];
		function onEvent(event:VsyncStateChangeAvailabilityEvent):Void
		{
			Assert.equals(stage, event.target);
			Assert.equals(EventPhase.AT_TARGET, event.eventPhase);
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			events.push(event);
		}
		stage.addEventListener(VsyncStateChangeAvailabilityEvent.VSYNC_STATE_CHANGE_AVAILABILITY, onEvent);
		Assert.equals(0, events.length);

		Timer.delay(function():Void
		{
			// once, and not again for a listener that comes later
			stage.addEventListener(VsyncStateChangeAvailabilityEvent.VSYNC_STATE_CHANGE_AVAILABILITY, function(event) events.push(event));

			Timer.delay(function():Void
			{
				Assert.equals(1, events.length);
				if (events.length == 0) return async.done();
				#if (js || lime < "8.4.0")
				Assert.isFalse(events[0].available);
				#else
				Assert.equals(stage.context3D != null, events[0].available);
				#end
				async.done();
			}, 200);
		}, 200);
		#end
	}

	public function test_vsyncEnabled():Void
	{
		var stage = getStage();
		if (stage == null #if !flash || stage.window == null #end)
		{
			Assert.pass();
			return;
		}

		var before = stage.vsyncEnabled;
		#if flash
		// AIR has it on at first. Whether it can be changed is up to the render mode of the application
		Assert.isTrue(before);
		stage.vsyncEnabled = true;
		Assert.isTrue(stage.vsyncEnabled);
		#elseif js
		Assert.isTrue(before);
		stage.vsyncEnabled = false;
		Assert.isTrue(stage.vsyncEnabled);
		#elseif (lime >= "8.4.0")
		var window = stage.window;
		Assert.equals(window.vsyncMode != OFF, before);

		if (stage.context3D == null)
		{
			stage.vsyncEnabled = !before;
			Assert.equals(before, stage.vsyncEnabled);
			return;
		}

		stage.vsyncEnabled = false;
		Assert.isFalse(stage.vsyncEnabled);
		Assert.equals(lime.app.VSyncMode.OFF, window.vsyncMode);
		stage.vsyncEnabled = true;
		Assert.isTrue(stage.vsyncEnabled);
		Assert.equals(lime.app.VSyncMode.ON, window.vsyncMode);

		// it stays the kind that it is
		window.vsyncMode = ADAPTIVE;
		Assert.isTrue(stage.vsyncEnabled);
		stage.vsyncEnabled = true;
		Assert.equals(lime.app.VSyncMode.ADAPTIVE, window.vsyncMode);
		stage.vsyncEnabled = before;
		Assert.equals(before, stage.vsyncEnabled);
		#else
		stage.vsyncEnabled = before;
		Assert.equals(before, stage.vsyncEnabled);
		#end
	}
}
#else
class StageVsyncTest extends Test {}
#end

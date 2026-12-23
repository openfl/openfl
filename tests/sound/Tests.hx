import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AudioDeviceManagerTest());
		#if (js && html5 && lime_howlerjs)
		runner.addCase(new BrowserPanTest());
		#end
		#if !flash
		runner.addCase(new GeneratedSoundTest());
		#end
		runner.addCase(new ID3InfoTest());
		runner.addCase(new MicrophoneTest());
		runner.addCase(new SampleDataEventTest());
		runner.addCase(new SoundChannelTest());
		runner.addCase(new SoundLoaderContextTest());
		runner.addCase(new SoundMixerTest());
		runner.addCase(new SoundTest());
		runner.addCase(new SoundTransformTest());
		#if (!js && lime_openal)
		runner.addCase(new StereoPanTest());
		#end
		Report.create(runner);
		#if sys
		var done = false;
		runner.onComplete.add(function(_) done = true);
		#end
		runner.run();
		#if sys
		// `lime test` runs this inside an Application, which advances frames and timers itself
		if (lime.app.Application.current == null)
		{
			while (!done)
			{
				pump();
				Sys.sleep(0.005);
			}
		}
		#end
	}

	#if sys
	/**
		Run by hxp alone, there is no Application: nothing advances the
		timers that async tests wait for, and the run returned from main()
		before the first one ended, with no report.
	**/
	static function pump():Void
	{
		#if lime_cffi
		// Lime's haxe.Timer, which NativeApplication.updateTimer() advances in an app;
		// before Lime 8.2, stop() leaves null in sRunningTimers
		@:privateAccess
		{
			var now = haxe.Timer.getMS();
			for (timer in haxe.Timer.sRunningTimers.copy())
			{
				if (timer != null && timer.mRunning && now >= timer.mFireAt)
				{
					timer.mFireAt += timer.mTime;
					timer.run();
				}
			}
			haxe.Timer.sRunningTimers = haxe.Timer.sRunningTimers.filter(function(timer) return timer != null && timer.mRunning);
		}
		#else
		@:privateAccess haxe.MainLoop.tick();
		#end
	}
	#end
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if ((haxe4 && sys) || air)
		runner.addCase(new FileInfoTest());
		#end
		runner.addCase(new FileModeTest());
		runner.addCase(new FileTest());
		runner.addCase(new FilePathTest());
		runner.addCase(new FileOperationsTest());
		runner.addCase(new FileStreamTest());
		runner.addCase(new FileStreamDataTest());
		runner.addCase(new FileStreamAsyncTest());
		#if ((haxe4 && sys) || air)
		runner.addCase(new FileTrashTest());
		#end
		#if (sys || air)
		runner.addCase(new StorageVolumeTest());
		#end
		Report.create(runner);
		#if (sys && lime_cffi)
		// `lime test` runs this inside an Application. Run by hxp alone there is none, and without one the
		// background work of File and FileStream never dispatches its events, so the run ended without a
		// report at the first asynchronous test.
		var isAlone = lime.app.Application.current == null;
		if (isAlone) new lime.app.Application();
		var done = false;
		runner.onComplete.add(function(_) done = true);
		#end
		runner.run();
		#if (sys && lime_cffi)
		if (isAlone)
		{
			while (!done)
			{
				@:privateAccess lime.app.Application.current.__backend.updateTimer();
				lime.app.Application.current.onUpdate.dispatch(5);
				Sys.sleep(0.005);
			}
		}
		#end
	}
}

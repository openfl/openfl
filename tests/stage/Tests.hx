import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if (!flash && lime)
		runner.addCase(new CompositionTest());
		#end
		runner.addCase(new FullScreenEventTest());
		runner.addCase(new SoftKeyboardTest());
		runner.addCase(new StageAlignTest());
		runner.addCase(new StageDisplayStateTest());
		runner.addCase(new StageHostTest());
		runner.addCase(new StageQualityTest());
		runner.addCase(new StageScaleModeTest());
		runner.addCase(new StageTest());
		runner.addCase(new StageVsyncTest());
		Report.create(runner);
		runner.run();
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new DataEventTest());
		runner.addCase(new EventDispatcherTest());
		runner.addCase(new EventPhaseTest());
		runner.addCase(new EventTest());
		runner.addCase(new EventValuesTest());
		#if (!flash || haxe_ver >= 4.0)
		runner.addCase(new IMEEventTest());
		#end
		runner.addCase(new ExtendedClassesTest());
		runner.addCase(new NetDataEventTest());
		runner.addCase(new NetFilterEventTest());
		runner.addCase(new ProgressEventTest());
		runner.addCase(new ShaderEventTest());
		runner.addCase(new SoftKeyboardEventTest());
		runner.addCase(new StatusEventTest());
		runner.addCase(new SyncEventTest());
		runner.addCase(new TextEventTest());
		runner.addCase(new ThrottleEventTest());
		Report.create(runner);
		runner.run();
	}
}

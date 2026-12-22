import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if (!flash || air)
		runner.addCase(new ClipboardDataTest());
		runner.addCase(new NativeDragEventTest());
		runner.addCase(new NativeDragManagerTest());
		#end
		#if (!flash && lime >= "8.4.0")
		runner.addCase(new NativeDragTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

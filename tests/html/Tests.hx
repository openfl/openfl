import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new HTMLHistoryItemTest());
		runner.addCase(new HTMLHostTest());
		runner.addCase(new HTMLLoaderTest());
		runner.addCase(new HTMLUncaughtScriptExceptionEventTest());
		runner.addCase(new HTMLWindowCreateOptionsTest());
		Report.create(runner);
		runner.run();
	}
}

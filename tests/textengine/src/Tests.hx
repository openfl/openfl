import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new EngineConstantsTest());
		runner.addCase(new JustifierTest());
		runner.addCase(new TabStopTest());
		Report.create(runner);
		runner.run();
	}
}

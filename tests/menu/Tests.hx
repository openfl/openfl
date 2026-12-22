import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new ContextMenuEventTest());
		runner.addCase(new ContextMenuItemTest());
		runner.addCase(new ContextMenuTest());
		runner.addCase(new NativeMenuItemTest());
		runner.addCase(new NativeMenuTest());
		Report.create(runner);
		runner.run();
	}
}

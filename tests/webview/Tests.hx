import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		// Lime has web views on native targets only in what its tools build. Run by hxp, these tests see a StageWebView
		// that is not supported.
		var runner = new Runner();
		runner.addCase(new LocationChangeEventTest());
		runner.addCase(new StageWebViewTest());
		Report.create(runner);
		runner.run();
	}
}

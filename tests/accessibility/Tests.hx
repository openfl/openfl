import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AccessibilityImplementationTest());
		runner.addCase(new AccessibilityPropertiesTest());
		runner.addCase(new AccessibilityTest());
		Report.create(runner);
		runner.run();
	}
}

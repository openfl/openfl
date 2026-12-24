import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new DOMElementTest());
		runner.addCase(new DOMTransform3DTest());
		Report.create(runner);
		runner.run();
	}
}

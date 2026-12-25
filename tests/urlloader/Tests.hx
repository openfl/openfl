import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new FileReferenceListTest());
		runner.addCase(new FileReferenceTest());
		runner.addCase(new URLLoaderDataFormatTest());
		runner.addCase(new URLLoaderTest());
		runner.addCase(new URLStreamTest());
		Report.create(runner);
		runner.run();
	}
}

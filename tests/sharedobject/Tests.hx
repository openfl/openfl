import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if !flash
		runner.addCase(new AMFXmlTest());
		#end
		runner.addCase(new SharedObjectFlushStatusTest());
		runner.addCase(new SharedObjectTest());
		Report.create(runner);
		runner.run();
	}
}

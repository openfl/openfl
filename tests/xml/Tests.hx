import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new XMLNodeTest());
		runner.addCase(new XMLNodeTypeTest());
		runner.addCase(new XMLDocumentTest());
		runner.addCase(new XMLDeleteTest());
		runner.addCase(new XMLTest());
		runner.addCase(new XMLListTest());
		#if !flash
		runner.addCase(new XMLPropertyTest());
		runner.addCase(new XMLOperatorTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

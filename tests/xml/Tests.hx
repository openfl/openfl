import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new XMLNodeTest());
		#if (!flash || haxe4)
		// these are in a namespace in Flash, which Haxe 3 has no way to name
		runner.addCase(new XMLNotificationTest());
		#end
		runner.addCase(new XMLNodeTreeTest());
		runner.addCase(new XMLNodeTypeTest());
		runner.addCase(new XMLDocumentTest());
		runner.addCase(new XMLByteArrayTest());
		runner.addCase(new XMLChangeTest());
		runner.addCase(new XMLDeleteTest());
		runner.addCase(new XMLTest());
		runner.addCase(new XMLListTest());
		runner.addCase(new XMLMarkupTest());
		#if !flash
		runner.addCase(new XMLPropertyTest());
		runner.addCase(new XMLOperatorTest());
		runner.addCase(new XMLDefaultNamespaceTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

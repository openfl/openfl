import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new ContentChangeTest());
		runner.addCase(new ContentElementTest());
		runner.addCase(new ElementFormatTest());
		#if (!flash && lime_cffi)
		runner.addCase(new EmbeddedFontTest());
		#end
		runner.addCase(new EngineConstantsTest());
		runner.addCase(new FontDescriptionTest());
		runner.addCase(new FontMetricsTest());
		runner.addCase(new GraphicElementTest());
		runner.addCase(new GroupElementTest());
		runner.addCase(new JustifierTest());
		runner.addCase(new TabStopTest());
		runner.addCase(new TextElementTest());
		Report.create(runner);
		runner.run();
	}
}

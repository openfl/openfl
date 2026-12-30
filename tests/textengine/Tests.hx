import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		#if !flash
		TestFonts.initialize();
		#end
		var runner = new Runner();
		runner.addCase(new ContentChangeTest());
		runner.addCase(new ContentElementTest());
		runner.addCase(new EastAsianJustifierTest());
		runner.addCase(new ElementFormatTest());
		#if (!flash && lime_cffi)
		runner.addCase(new EmbeddedFontTest());
		#end
		runner.addCase(new EngineConstantsTest());
		#if (!flash && lime_cffi)
		runner.addCase(new FieldCasesTest());
		runner.addCase(new TextFaceTest());
		#end
		runner.addCase(new FontDescriptionTest());
		runner.addCase(new FontMetricsTest());
		runner.addCase(new GraphicElementTest());
		runner.addCase(new GroupElementTest());
		runner.addCase(new JustifierTest());
		#if (!flash && lime_cffi)
		runner.addCase(new LineCasesTest());
		#end
		runner.addCase(new TabStopTest());
		runner.addCase(new TextBlockTest());
		runner.addCase(new TextElementTest());
		runner.addCase(new TextLineDumpTest());
		#if (!flash && lime_cffi)
		runner.addCase(new TextFieldLayoutTest());
		#end
		#if (!flash && lime_cairo)
		runner.addCase(new TextLineDrawTest());
		#end
		runner.addCase(new TextLineMirrorRegionTest());
		#if (!flash && lime_cffi)
		runner.addCase(new TextLineTest());
		#end
		#if !flash
		runner.addCase(new TextParagraphTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AntiAliasTypeTest());
		runner.addCase(new CompositionAttributeRangeTest());
		runner.addCase(new FontStyleTest());
		runner.addCase(new FontTest());
		runner.addCase(new FontTypeTest());
		runner.addCase(new GridFitTypeTest());
		#if (sys || air)
		runner.addCase(new StageTextTest());
		#end
		runner.addCase(new StyleSheetTest());
		runner.addCase(new TextAdvanceTest());
		#if !flash
		runner.addCase(new ShapeCacheTest());
		#end
		runner.addCase(new TextFieldAutoSizeTest());
		#if (js && html5)
		runner.addCase(new TextFieldDOMTest());
		#end
		#if (!flash && lime && ((js && html5) || lime_cairo))
		runner.addCase(new TextFieldDrawTest());
		#end
		runner.addCase(new TextFieldFontTest());
		runner.addCase(new TextFieldHTMLTest());
		runner.addCase(new TextFieldFormatTest());
		#if !flash
		runner.addCase(new TextFieldRestrictTest());
		#end
		runner.addCase(new TextFieldRichTextTest());
		runner.addCase(new TextFieldSelectionTest());
		runner.addCase(new TextFieldTest());
		runner.addCase(new TextFieldTypeTest());
		runner.addCase(new TextFieldWheelTest());
		runner.addCase(new TextFormatAlignTest());
		runner.addCase(new TextFormatDisplayTest());
		runner.addCase(new TextFormatTest());
		runner.addCase(new TextInteractionModeTest());
		runner.addCase(new TextLineMetricsTest());
		runner.addCase(new TextRendererTest());
		runner.addCase(new TextRunTest());
		runner.addCase(new TextSnapshotTest());
		#if !flash
		runner.addCase(new TextUnicodeTest());
		#end
		// runner.addCase(new TextFieldRenderTest());
		Report.create(runner);
		runner.run();
	}
}

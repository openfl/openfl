import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new CurrencyFormatterTest());
		runner.addCase(new CurrencyParseResultTest());
		runner.addCase(new DateTimeFormatterTest());
		runner.addCase(new DateTimeNameContextTest());
		runner.addCase(new DateTimeNameStyleTest());
		runner.addCase(new DateTimeStyleTest());
		runner.addCase(new LastOperationStatusTest());
		runner.addCase(new LocaleIDTest());
		runner.addCase(new NationalDigitsTypeTest());
		runner.addCase(new NumberFormatterTest());
		runner.addCase(new NumberParseResultTest());
		runner.addCase(new StringToolsTest());
		runner.addCase(new CollatorModeTest());
		runner.addCase(new CollatorTest());
		Report.create(runner);
		runner.run();
	}
}

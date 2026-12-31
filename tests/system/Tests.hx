import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		#if (!flash && lime)
		openfl.utils._internal.Lib.current = openfl.Lib.current;
		#end

		var runner = new Runner();
		runner.addCase(new ApplicationDomainTest());
		runner.addCase(new CapabilitiesTest());
		runner.addCase(new IMETest());
		runner.addCase(new SystemTest());
		#if (!flash && sys)
		runner.addCase(new SystemToolTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new AccelerometerEventTest());
		runner.addCase(new AccelerometerTest());
		#if (!flash || air)
		runner.addCase(new GeolocationEventTest());
		runner.addCase(new GeolocationTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

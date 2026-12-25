import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		#if ((sys || air) && tools)
		// these tests only work on sys or air targets,
		// and you must use Lime tools
		var runner = new Runner();
		runner.addCase(new NativeApplicationMenuTest());
		runner.addCase(new NativeApplicationTest());
		#if (!flash && lime >= "8.4.0")
		runner.addCase(new NativeDragWindowTest());
		#end
		runner.addCase(new NativeWindowTest());
		#if flash
		// so that it can be seen which test AIR ended in, if there is no report
		runner.onTestStart.add(function(handler) trace(handler.fixture.method));
		#end
		Report.create(runner);
		runner.run();
		#else
		trace("Skipping NativeWindow tests");
		lime.system.System.exit(0);
		#end
	}
}

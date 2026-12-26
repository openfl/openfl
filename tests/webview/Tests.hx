import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		// Lime has web views on native targets only in what its tools build. Run by hxp, these tests see a StageWebView
		// that is not supported.
		var runner = new Runner();
		runner.addCase(new LocationChangeEventTest());
		// SDL's driver without a display makes no window of the system, which a web view goes into
		#if sys
		if (!openfl.media.StageWebView.isSupported || Sys.getEnv("SDL_VIDEODRIVER") != "dummy")
		#end
		runner.addCase(new StageWebViewTest());
		Report.create(runner);
		runner.run();
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if (!flash || air)
		#if (sys || air)
		runner.addCase(new BrowserInvokeEventTest());
		#end
		runner.addCase(new ClipboardDataTest());
		#if (sys || air)
		runner.addCase(new EncryptedLocalStoreTest());
		runner.addCase(new InteractiveIconTest());
		#end
		#if (!flash && sys)
		runner.addCase(new LoginItemTest());
		#end
		#if (sys || air)
		runner.addCase(new NativeApplicationTest());
		#end
		runner.addCase(new NativeDragEventTest());
		runner.addCase(new NativeDragManagerTest());
		#if (air || (haxe4 && !flash && sys))
		runner.addCase(new NativeProcessTest());
		#end
		#if (!flash && sys && lime)
		runner.addCase(new NativeWindowCloseTest());
		#end
		runner.addCase(new PrintJobTest());
		#if (sys || air)
		runner.addCase(new RemoteNotifierTest());
		#end
		#if (sys || air)
		runner.addCase(new ScreenModeTest());
		runner.addCase(new ScreenMouseEventTest());
		#end
		runner.addCase(new StageFocusTest());
		#end
		#if (!flash && lime >= "8.4.0")
		runner.addCase(new NativeDragTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

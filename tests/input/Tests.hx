import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new ActivityEventTest());
		#if !flash
		runner.addCase(new GameInputDeviceTest());
		#end
		runner.addCase(new GameInputEventTest());
		runner.addCase(new GestureEventTest());
		#if (lime && !flash)
		runner.addCase(new GestureRecognizerTest());
		runner.addCase(new GestureTest());
		#end
		runner.addCase(new KeyboardEventTest());
		runner.addCase(new KeyboardTest());
		runner.addCase(new MouseEventTest());
		runner.addCase(new MouseTest());
		runner.addCase(new MultitouchInputModeTest());
		runner.addCase(new MultitouchTest());
		runner.addCase(new PressAndTapGestureEventTest());
		runner.addCase(new TouchEventTest());
		runner.addCase(new TransformGestureEventTest());
		Report.create(runner);
		runner.run();
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new BitmapDataChannelTest());
		runner.addCase(new BitmapDataEncodeTest());
		runner.addCase(new BitmapDataRestoreImageTest());
		runner.addCase(new BitmapDataTest());
		runner.addCase(new JPEGEncoderOptionsTest());
		runner.addCase(new JPEGXREncoderOptionsTest());
		runner.addCase(new PNGEncoderOptionsTest());
		runner.addCase(new BitmapDataFileIOTest());
		Report.create(runner);
		runner.run();
	}
}

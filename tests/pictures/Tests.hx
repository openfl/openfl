import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		#if (flash && make_pictures)
		MakePictures.run();
		#else
		var runner = new Runner();
		runner.addCase(new PicturesTest());
		Report.create(runner);
		runner.run();
		#end
	}
}

import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		#if ((haxe4 && sys) || air)
		runner.addCase(new FileInfoTest());
		#end
		runner.addCase(new FileModeTest());
		runner.addCase(new FileTest());
		runner.addCase(new FileStreamTest());
		#if ((haxe4 && sys) || air)
		runner.addCase(new FileTrashTest());
		#end
		#if (sys || air)
		runner.addCase(new StorageVolumeTest());
		#end
		Report.create(runner);
		runner.run();
	}
}

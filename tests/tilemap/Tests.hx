import utest.Runner;
import utest.ui.Report;

class Tests
{
	public static function main()
	{
		var runner = new Runner();
		runner.addCase(new Context3DTilemapTest());
		runner.addCase(new TileBoundsTest());
		runner.addCase(new TileContainerTest());
		runner.addCase(new TilemapTest());
		runner.addCase(new TilesetTest());
		runner.addCase(new TileTest());
		runner.addCase(new TileColorTransformTest());
		Report.create(runner);
		runner.run();
	}
}

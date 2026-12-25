package;

import openfl.geom.Rectangle;
import openfl.text.engine.FontMetrics;
import utest.Assert;

class FontMetricsTest extends EngineTest
{
	public function test_values()
	{
		var box = new Rectangle(1, 2, 3, 4);
		var metrics = new FontMetrics(box, 5, 6, 7, 8, 9, 10, 11, 12, 13);
		Assert.isTrue(metrics.emBox == box);
		Assert.equals(5.0, metrics.strikethroughOffset);
		Assert.equals(6.0, metrics.strikethroughThickness);
		Assert.equals(7.0, metrics.underlineOffset);
		Assert.equals(8.0, metrics.underlineThickness);
		Assert.equals(9.0, metrics.subscriptOffset);
		Assert.equals(10.0, metrics.subscriptScale);
		Assert.equals(11.0, metrics.superscriptOffset);
		Assert.equals(12.0, metrics.superscriptScale);
		Assert.equals(13.0, metrics.lineGap);

		Assert.equals(0.0, new FontMetrics(null, 0, 0, 0, 0, 0, 0, 0, 0).lineGap);
		metrics.emBox = null;
		metrics.lineGap = -1;
		Assert.isNull(metrics.emBox);
		Assert.equals(-1.0, metrics.lineGap);
	}
}

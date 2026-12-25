package;

import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.text.engine.TabAlignment;
import openfl.text.engine.TabStop;
import utest.Assert;

class TabStopTest extends EngineTest
{
	public function test_constructor()
	{
		var stop = new TabStop();
		Assert.isTrue(stop.alignment == TabAlignment.START);
		Assert.equals(0.0, stop.position);
		Assert.equals("", stop.decimalAlignmentToken);

		stop = new TabStop(TabAlignment.DECIMAL, 20.5, ".");
		Assert.isTrue(stop.alignment == TabAlignment.DECIMAL);
		Assert.equals(20.5, stop.position);
		Assert.equals(".", stop.decimalAlignmentToken);

		var bad:Dynamic = "bad";
		assertError(ArgumentError, 2008, function() new TabStop(bad, -1), "alignment");
		assertError(ArgumentError, 2004, function() new TabStop(TabAlignment.END, -1));
	}

	public function test_alignment()
	{
		var stop = new TabStop();
		for (value in [TabAlignment.CENTER, TabAlignment.END, TabAlignment.START, TabAlignment.DECIMAL])
		{
			stop.alignment = value;
			Assert.isTrue(stop.alignment == value);
		}
		var bad:Dynamic = "bad";
		assertError(TypeError, 2007, function() stop.alignment = null, "alignment");
		assertError(ArgumentError, 2008, function() stop.alignment = bad, "alignment");
		Assert.isTrue(stop.alignment == TabAlignment.DECIMAL);
	}

	public function test_position()
	{
		var stop = new TabStop();
		for (value in [0.5, 0.0, 1e10])
		{
			stop.position = value;
			Assert.equals(value, stop.position);
		}
		assertError(ArgumentError, 2004, function() stop.position = -0.5);
		Assert.equals(1e10, stop.position);
		stop.position = Math.NaN;
		Assert.isTrue(Math.isNaN(stop.position));
	}

	public function test_decimalAlignmentToken()
	{
		var stop = new TabStop();
		for (value in [".", "ab", ""])
		{
			stop.decimalAlignmentToken = value;
			Assert.equals(value, stop.decimalAlignmentToken);
		}
		assertError(TypeError, 2007, function() stop.decimalAlignmentToken = null, "decimalAlignmentToken");
		Assert.equals("", stop.decimalAlignmentToken);
	}
}

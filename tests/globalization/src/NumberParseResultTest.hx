package;

import openfl.globalization.NumberParseResult;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 gives.
**/
class NumberParseResultTest extends Test
{
	public function test_new_defaults()
	{
		#if flash
		// Haxe's extern gives the value the default 0, where AIR's own is NaN
		var result = new NumberParseResult(Math.NaN);
		#else
		var result = new NumberParseResult();
		#end
		Assert.isTrue(Math.isNaN(result.value));
		Assert.equals(0x7fffffff, result.startIndex);
		Assert.equals(0x7fffffff, result.endIndex);
	}

	public function test_new()
	{
		var result = new NumberParseResult(-1.5, 2, 6);
		Assert.equals(-1.5, result.value);
		Assert.equals(2, result.startIndex);
		Assert.equals(6, result.endIndex);
	}

	public function test_new_anyPlaces()
	{
		var result = new NumberParseResult(0, -3, -7);
		Assert.equals(0, result.value);
		Assert.equals(-3, result.startIndex);
		Assert.equals(-7, result.endIndex);
	}
}

package;

import openfl.globalization.CurrencyParseResult;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 gives.
**/
class CurrencyParseResultTest extends Test
{
	public function test_new_defaults()
	{
		#if flash
		// Haxe's extern gives the value the default 0, where AIR's own is NaN
		var result = new CurrencyParseResult(Math.NaN);
		#else
		var result = new CurrencyParseResult();
		#end
		Assert.isTrue(Math.isNaN(result.value));
		Assert.equals("", result.currencyString);
	}

	public function test_new()
	{
		var result = new CurrencyParseResult(-5.25, "USD");
		Assert.equals(-5.25, result.value);
		Assert.equals("USD", result.currencyString);
	}
}

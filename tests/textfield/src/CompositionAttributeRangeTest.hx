package;

import openfl.text.ime.CompositionAttributeRange;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class CompositionAttributeRangeTest extends Test
{
	public function test_new_()
	{
		var range = new CompositionAttributeRange(1, 2, true, false);
		Assert.equals(1, range.relativeStart);
		Assert.equals(2, range.relativeEnd);
		Assert.isTrue(range.selected);
		Assert.isFalse(range.converted);

		range = new CompositionAttributeRange(3, 5, false, true);
		Assert.isFalse(range.selected);
		Assert.isTrue(range.converted);

		range.relativeStart = 6;
		range.relativeEnd = 7;
		range.selected = true;
		range.converted = false;
		Assert.equals(6, range.relativeStart);
		Assert.equals(7, range.relativeEnd);
		Assert.isTrue(range.selected);
		Assert.isFalse(range.converted);
	}
}

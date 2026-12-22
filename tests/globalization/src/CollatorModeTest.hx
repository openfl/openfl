package;

import openfl.globalization.CollatorMode;
import utest.Assert;
import utest.Test;

class CollatorModeTest extends Test
{
	public function test_test()
	{
		var matching:String = cast CollatorMode.MATCHING;
		var sorting:String = cast CollatorMode.SORTING;
		Assert.equals("matching", matching);
		Assert.equals("sorting", sorting);
	}
}

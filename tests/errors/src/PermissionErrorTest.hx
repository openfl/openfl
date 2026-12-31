package;

import openfl.errors.Error;
import openfl.errors.PermissionError;
import utest.Assert;
import utest.Test;

// The expected values are what AIR 32 gives
class PermissionErrorTest extends Test
{
	public function test_new_()
	{
		var error = new PermissionError("ab", 3);
		Assert.isTrue((error is Error));
		Assert.equals("ab", error.message);
		Assert.equals(3, error.errorID);
	}

	public function test_toString()
	{
		Assert.equals("PermissionError: 'ab'", new PermissionError("ab", 3).toString());
		Assert.equals("PermissionError: ''", new PermissionError("", 0).toString());
	}
}

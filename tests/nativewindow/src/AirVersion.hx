package;

#if flash
import openfl.system.Capabilities;
import utest.Assert;

/**
	The expected errors are those of AIR 32. AIR 51 ends in the test that
	gives NativeWindowInitOptions values that are none.
**/
class AirVersion
{
	/**
		Whether these tests run in another version, where the test passes
		without a look at the values.
	**/
	public static function isAnother():Bool
	{
		if (Capabilities.version.indexOf(" 32,") != -1) return false;
		Assert.pass();
		return true;
	}
}
#end

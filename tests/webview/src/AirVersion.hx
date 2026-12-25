package;

#if flash
import openfl.system.Capabilities;
import utest.Assert;

/**
	The expected values are those of AIR 32, which shows a page with
	Internet Explorer. Later versions use another browser, with other
	addresses and events.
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

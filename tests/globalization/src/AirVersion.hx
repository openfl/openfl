package;

#if flash
import openfl.system.Capabilities;
import utest.Assert;

/**
	The expected values are those of AIR 32. Later versions, and the later
	versions of Windows they run on, know other languages and other names.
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

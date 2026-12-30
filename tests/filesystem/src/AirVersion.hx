package;

/**
	The expected values are those of AIR 32. Later versions do some of it in
	another way.
**/
class AirVersion
{
	/**
		Whether these tests run in another version of AIR.
	**/
	public static function isAnother():Bool
	{
		return #if flash openfl.system.Capabilities.version.indexOf(" 32,") == -1 #else false #end;
	}
}

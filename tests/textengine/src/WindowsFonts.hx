package;

#if flash
import openfl.system.Capabilities;
#end

/**
	The fonts of Windows, for tests that need them.
**/
class WindowsFonts
{
	/** Whether they are there, and as wide as Windows draws them, which they are not in a browser. **/
	public static function areThere():Bool
	{
		#if flash
		return Capabilities.os.indexOf("Windows") == 0;
		#elseif (windows && !html5)
		return true;
		#else
		// OpenFL finds them for "_serif" and the like only where it is built for Windows
		return false;
		#end
	}
}

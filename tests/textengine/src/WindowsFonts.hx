package;

import openfl.system.Capabilities;

/**
	The fonts of Windows, for tests that need them.
**/
class WindowsFonts
{
	/** Whether they are there, and as wide as Windows draws them, which they are not in a browser. **/
	public static function areThere():Bool
	{
		#if (js && html5)
		return false;
		#else
		return Capabilities.os != null && Capabilities.os.indexOf("Windows") == 0;
		#end
	}
}

package;

#if target.threaded
import haxe.Timer;

class ThreadTools
{
	// Pauses the current thread until other threads have come as far as a test needs them, or for 5 seconds
	public static function waitUntil(condition:Void->Bool):Void
	{
		var end = Timer.stamp() + 5;

		while (!condition() && Timer.stamp() < end)
		{
			Sys.sleep(0.001);
		}
	}
}
#end

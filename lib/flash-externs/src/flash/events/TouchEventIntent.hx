package flash.events;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract TouchEventIntent(String) from String to String
{
	public var ERASER = "eraser";
	public var PEN = "pen";
	public var UNKNOWN = "unknown";
}
#else
typedef TouchEventIntent = openfl.events.TouchEventIntent;
#end

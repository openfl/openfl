package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract StageVideoAvailability(String) from String to String
{
	public var AVAILABLE = "available";
	public var UNAVAILABLE = "unavailable";
}
#else
typedef StageVideoAvailability = openfl.media.StageVideoAvailability;
#end

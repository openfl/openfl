package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoStatus(String) from String to String
{
	public var ACCELERATED = "accelerated";
	public var SOFTWARE = "software";
	public var UNAVAILABLE = "unavailable";
}
#else
typedef VideoStatus = openfl.media.VideoStatus;
#end

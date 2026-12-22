package openfl.media;

#if !flash
#if !openfljs
/**
	The VideoStatus class is an enumeration of how a video can be decoded and
	shown.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoStatus(Null<Int>)
{
	/**
		The graphics hardware decodes and shows the video.
	**/
	public var ACCELERATED = 0;

	/**
		Software decodes and shows the video.
	**/
	public var SOFTWARE = 1;

	/**
		The video cannot be shown.
	**/
	public var UNAVAILABLE = 2;

	@:from private static function fromString(value:String):VideoStatus
	{
		return switch (value)
		{
			case "accelerated": ACCELERATED;
			case "software": SOFTWARE;
			case "unavailable": UNAVAILABLE;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : VideoStatus)
		{
			case VideoStatus.ACCELERATED: "accelerated";
			case VideoStatus.SOFTWARE: "software";
			case VideoStatus.UNAVAILABLE: "unavailable";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoStatus(String) from String to String
{
	public var ACCELERATED = "accelerated";
	public var SOFTWARE = "software";
	public var UNAVAILABLE = "unavailable";
}
#end
#else
typedef VideoStatus = flash.media.VideoStatus;
#end

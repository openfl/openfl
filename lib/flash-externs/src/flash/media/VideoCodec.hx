package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoCodec(String) from String to String
{
	public var H264AVC = "H264Avc";
	public var SORENSON = "Sorenson";
	public var VP6 = "VP6";
}
#else
typedef VideoCodec = openfl.media.VideoCodec;
#end

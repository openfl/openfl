package openfl.media;

#if !flash
#if !openfljs
/**
	The VideoCodec class is an enumeration of the codecs of video streams, the
	values of the `VideoStreamSettings.codec` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoCodec(Null<Int>)
{
	/**
		The H.264/AVC codec.
	**/
	public var H264AVC = 0;

	/**
		The Sorenson Spark codec.
	**/
	public var SORENSON = 1;

	/**
		The On2 VP6 codec.
	**/
	public var VP6 = 2;

	@:from private static function fromString(value:String):VideoCodec
	{
		return switch (value)
		{
			case "H264Avc": H264AVC;
			case "Sorenson": SORENSON;
			case "VP6": VP6;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : VideoCodec)
		{
			case VideoCodec.H264AVC: "H264Avc";
			case VideoCodec.SORENSON: "Sorenson";
			case VideoCodec.VP6: "VP6";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract VideoCodec(String) from String to String
{
	public var H264AVC = "H264Avc";
	public var SORENSON = "Sorenson";
	public var VP6 = "VP6";
}
#end
#else
typedef VideoCodec = flash.media.VideoCodec;
#end

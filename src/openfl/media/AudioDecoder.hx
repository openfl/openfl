package openfl.media;

#if !flash
#if !openfljs
/**
	The AudioDecoder class is an enumeration of the names of multichannel audio
	formats, which `Capabilities.hasMultiChannelAudio()` is asked about.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioDecoder(Null<Int>)
{
	/**
		Dolby Digital audio, also known as AC-3.
	**/
	public var DOLBY_DIGITAL = 0;

	/**
		Dolby Digital Plus audio, also known as Enhanced AC-3.
	**/
	public var DOLBY_DIGITAL_PLUS = 1;

	/**
		DTS audio.
	**/
	public var DTS = 2;

	/**
		DTS Express audio, the low bit rate format.
	**/
	public var DTS_EXPRESS = 3;

	/**
		DTS-HD High Resolution Audio.
	**/
	public var DTS_HD_HIGH_RESOLUTION_AUDIO = 4;

	/**
		DTS-HD Master Audio, the lossless format.
	**/
	public var DTS_HD_MASTER_AUDIO = 5;

	@:from private static function fromString(value:String):AudioDecoder
	{
		return switch (value)
		{
			case "DolbyDigital": DOLBY_DIGITAL;
			case "DolbyDigitalPlus": DOLBY_DIGITAL_PLUS;
			case "DTS": DTS;
			case "DTSExpress": DTS_EXPRESS;
			case "DTSHDHighResolutionAudio": DTS_HD_HIGH_RESOLUTION_AUDIO;
			case "DTSHDMasterAudio": DTS_HD_MASTER_AUDIO;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : AudioDecoder)
		{
			case AudioDecoder.DOLBY_DIGITAL: "DolbyDigital";
			case AudioDecoder.DOLBY_DIGITAL_PLUS: "DolbyDigitalPlus";
			case AudioDecoder.DTS: "DTS";
			case AudioDecoder.DTS_EXPRESS: "DTSExpress";
			case AudioDecoder.DTS_HD_HIGH_RESOLUTION_AUDIO: "DTSHDHighResolutionAudio";
			case AudioDecoder.DTS_HD_MASTER_AUDIO: "DTSHDMasterAudio";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioDecoder(String) from String to String
{
	public var DOLBY_DIGITAL = "DolbyDigital";
	public var DOLBY_DIGITAL_PLUS = "DolbyDigitalPlus";
	public var DTS = "DTS";
	public var DTS_EXPRESS = "DTSExpress";
	public var DTS_HD_HIGH_RESOLUTION_AUDIO = "DTSHDHighResolutionAudio";
	public var DTS_HD_MASTER_AUDIO = "DTSHDMasterAudio";
}
#end
#else
typedef AudioDecoder = flash.media.AudioDecoder;
#end

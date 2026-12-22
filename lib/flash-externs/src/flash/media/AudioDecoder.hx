package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract AudioDecoder(String) from String to String
{
	public var DOLBY_DIGITAL = "DolbyDigital";
	public var DOLBY_DIGITAL_PLUS = "DolbyDigitalPlus";
	public var DTS = "DTS";
	public var DTS_EXPRESS = "DTSExpress";
	public var DTS_HD_HIGH_RESOLUTION_AUDIO = "DTSHDHighResolutionAudio";
	public var DTS_HD_MASTER_AUDIO = "DTSHDMasterAudio";
}
#else
typedef AudioDecoder = openfl.media.AudioDecoder;
#end

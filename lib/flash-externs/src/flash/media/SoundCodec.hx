package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract SoundCodec(String) from String to String
{
	public var NELLYMOSER = "NellyMoser";
	public var PCMA = "pcma";
	public var PCMU = "pcmu";
	public var SPEEX = "Speex";
}
#else
typedef SoundCodec = openfl.media.SoundCodec;
#end

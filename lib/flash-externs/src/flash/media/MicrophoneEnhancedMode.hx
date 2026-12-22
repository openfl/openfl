package flash.media;

#if flash
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract MicrophoneEnhancedMode(String) from String to String
{
	public var FULL_DUPLEX = "fullDuplex";
	public var HALF_DUPLEX = "halfDuplex";
	public var HEADSET = "headset";
	public var OFF = "off";
	public var SPEAKER_MUTE = "speakerMute";
}
#else
typedef MicrophoneEnhancedMode = openfl.media.MicrophoneEnhancedMode;
#end

package openfl.media;

#if !flash
#if !openfljs
/**
	The MicrophoneEnhancedMode class is an enumeration of the values of the
	`MicrophoneEnhancedOptions.mode` property.
**/
#if (haxe_ver >= 4.0) enum #else @:enum #end abstract MicrophoneEnhancedMode(Null<Int>)
{
	/**
		Both sides can talk at the same time, and the echo of the speakers is
		taken out of the recording. This suits good speakers and microphones.
	**/
	public var FULL_DUPLEX = 0;

	/**
		One side talks at a time. This suits simple devices, whose echo is hard
		to take out.
	**/
	public var HALF_DUPLEX = 1;

	/**
		As `MicrophoneEnhancedMode.FULL_DUPLEX`, for a headset, whose echo is
		low.
	**/
	public var HEADSET = 2;

	/**
		The recording is left as it is.
	**/
	public var OFF = 3;

	/**
		The echo is not taken out, and the speakers are to be silent while the
		microphone records.
	**/
	public var SPEAKER_MUTE = 4;

	@:from private static function fromString(value:String):MicrophoneEnhancedMode
	{
		return switch (value)
		{
			case "fullDuplex": FULL_DUPLEX;
			case "halfDuplex": HALF_DUPLEX;
			case "headset": HEADSET;
			case "off": OFF;
			case "speakerMute": SPEAKER_MUTE;
			default: null;
		}
	}

	@:to private function toString():String
	{
		return switch (cast this : MicrophoneEnhancedMode)
		{
			case MicrophoneEnhancedMode.FULL_DUPLEX: "fullDuplex";
			case MicrophoneEnhancedMode.HALF_DUPLEX: "halfDuplex";
			case MicrophoneEnhancedMode.HEADSET: "headset";
			case MicrophoneEnhancedMode.OFF: "off";
			case MicrophoneEnhancedMode.SPEAKER_MUTE: "speakerMute";
			default: null;
		}
	}
}
#else
@SuppressWarnings("checkstyle:FieldDocComment") #if (haxe_ver >= 4.0) enum #else @:enum #end abstract MicrophoneEnhancedMode(String) from String to String
{
	public var FULL_DUPLEX = "fullDuplex";
	public var HALF_DUPLEX = "halfDuplex";
	public var HEADSET = "headset";
	public var OFF = "off";
	public var SPEAKER_MUTE = "speakerMute";
}
#end
#else
typedef MicrophoneEnhancedMode = flash.media.MicrophoneEnhancedMode;
#end

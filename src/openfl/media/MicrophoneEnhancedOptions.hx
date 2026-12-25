package openfl.media;

#if !flash
/**
	The MicrophoneEnhancedOptions class holds the settings of the voice
	processing of a microphone from `Microphone.getEnhancedMicrophone()`,
	which takes the sound of the speakers out of the recording.

	Set the `Microphone.enhancedOptions` property to an object of this class.
	OpenFL gives the settings to the voice processing of the system or the
	browser when the microphone starts, as each property tells.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class MicrophoneEnhancedOptions
{
	/**
		Whether the level of the microphone is evened out. The default is
		`false`.
	**/
	public var autoGain:Bool = false;

	/**
		How long an echo can be to be taken out, in milliseconds: 128 or 256.
		Any other value is left out. The default is 128. OpenFL keeps the
		value, and the system chooses the length itself.
	**/
	public var echoPath(get, set):Int;

	/**
		Whether a voice was detected, as 1 or 0, or -1 when it is not known,
		which it never is in OpenFL.
	**/
	public var isVoiceDetected:Int = -1;

	/**
		What the microphone is used with: one of the values of the
		MicrophoneEnhancedMode class. The default is
		`MicrophoneEnhancedMode.FULL_DUPLEX`. A value that is none of them is
		left out.

		`MicrophoneEnhancedMode.OFF` and `MicrophoneEnhancedMode.SPEAKER_MUTE`
		leave the echo in, and the others have it taken out.
	**/
	public var mode(get, set):MicrophoneEnhancedMode;

	/**
		Whether what is left of the echo is lowered too. The default is `true`.
		Turn it off to record music. OpenFL keeps the value, and the system
		chooses itself.
	**/
	public var nonLinearProcessing:Bool = true;

	@:noCompletion private var __echoPath:Int = 128;
	@:noCompletion private var __mode:MicrophoneEnhancedMode = MicrophoneEnhancedMode.FULL_DUPLEX;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(MicrophoneEnhancedOptions.prototype, {
			"echoPath": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_echoPath (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_echoPath (v); }")
			},
			"mode": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_mode (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_mode (v); }")
			}
		});
	}
	#end

	/**
		Creates a MicrophoneEnhancedOptions object with the default settings.
	**/
	public function new() {}

	// Get & Set Methods
	@:noCompletion private function get_echoPath():Int
	{
		return __echoPath;
	}

	@:noCompletion private function set_echoPath(value:Int):Int
	{
		if (value == 128 || value == 256) __echoPath = value;
		return __echoPath;
	}

	@:noCompletion private function get_mode():MicrophoneEnhancedMode
	{
		return __mode;
	}

	@:noCompletion private function set_mode(value:MicrophoneEnhancedMode):MicrophoneEnhancedMode
	{
		// in HashLink, a switch takes null for the first mode
		if (value == null) return __mode;
		switch (value)
		{
			case FULL_DUPLEX, HALF_DUPLEX, HEADSET, OFF, SPEAKER_MUTE:
				__mode = value;
			default:
		}
		return __mode;
	}
}
#else
typedef MicrophoneEnhancedOptions = flash.media.MicrophoneEnhancedOptions;
#end

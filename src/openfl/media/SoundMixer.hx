package openfl.media;

#if !flash
#if openfl_max_sound_channels
import haxe.macro.Compiler;
#end
import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.utils.ByteArray;
#if (lime >= "8.4.0")
import lime.media.AudioManager;
#end

/**
	The SoundMixer class contains static properties and methods for global
	sound control in the application. The SoundMixer class controls embedded
	and streaming sounds in the application. it does not control dynamically
	created sounds (that is, sounds generated in response to a Sound object
	dispatching a `sampleData` event).
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundTransform)
@:final class SoundMixer
{
	#if openfl_max_sound_channels
	@:noCompletion private static var MAX_ACTIVE_CHANNELS:Int = Std.parseInt(Compiler.getDefine("openfl_max_sound_channels"));
	#else
	@:noCompletion private static inline var MAX_ACTIVE_CHANNELS:Int = 32;
	#end
	// How much of the sound computeSpectrum() looks at, what it writes for each side, and the points of its transform,
	// which takes what it looks at followed by silence
	@:noCompletion private static inline var SPECTRUM_SAMPLES:Int = 512;
	@:noCompletion private static inline var SPECTRUM_VALUES:Int = 256;
	@:noCompletion private static inline var SPECTRUM_POINTS:Int = 2048;

	#if (!flash_doc_gen || air_doc_gen)
	/**
		How the application's sound plays beside that of other applications,
		and whether the silent switch of the device silences it. The values
		are in the AudioPlaybackMode class, and `AudioPlaybackMode.MEDIA` is
		the default.

		Only iOS has these choices, and OpenFL needs Lime 8.4 or newer to make
		them. Elsewhere the value is kept and changes nothing.
		`AudioPlaybackMode.VOICE` plays as `AudioPlaybackMode.MEDIA` does.

		@throws ArgumentError The value is not one of the AudioPlaybackMode
							  class.
		@throws TypeError     The value is `null`.
	**/
	public static var audioPlaybackMode(get, set):AudioPlaybackMode;
	#end

	/**
		The number of seconds to preload an embedded streaming sound into a
		buffer before it starts to stream. The data in a loaded sound,
		including its buffer time, cannot be accessed by a SWF file that is in
		a different domain unless you implement a cross-domain policy file.
		For more information about security and sound, see the Sound class
		description. The data in a loaded sound, including its buffer time,
		cannot be accessed by code in a file that is in a different domain
		unless you implement a cross-domain policy file. However, in the
		application sandbox in an AIR application, code can access data in
		sound files from any source. For more information about security and
		sound, see the Sound class description.
		The `SoundMixer.bufferTime` property only affects the buffer time for
		embedded streaming sounds in a SWF and is independent of dynamically
		created Sound objects (that is, Sound objects created in
		Haxe code). The value of `SoundMixer.bufferTime` cannot override or
		set the default of the buffer time specified in the SoundLoaderContext
		object that is passed to the `Sound.load()` method.
	**/
	public static var bufferTime:Int = 5;

	/**
		The SoundTransform object that controls global sound properties. A
		SoundTransform object includes properties for setting volume, panning,
		left speaker assignment, and right speaker assignment. The
		SoundTransform object used in this property provides final sound
		settings that are applied to all sounds after any individual sound
		settings are applied.
	**/
	public static var soundTransform(get, set):SoundTransform;

	#if (!flash_doc_gen || air_doc_gen)
	/**
		Whether sound in the `AudioPlaybackMode.VOICE` mode plays through the
		speakerphone of a mobile device instead of its earpiece. OpenFL keeps
		the value, but always leaves the choice to the device.
	**/
	public static var useSpeakerphoneForVoice:Bool = false;
	#end

	#if (!flash_doc_gen || air_doc_gen)
	@:noCompletion private static var __audioPlaybackMode:AudioPlaybackMode = AudioPlaybackMode.MEDIA;
	#end
	@:noCompletion private static var __cosines:Array<Float>;
	@:noCompletion private static var __soundChannels:Array<SoundChannel> = new Array();
	@:noCompletion private static var __soundTransform:SoundTransform = #if (mute || mute_sound) new SoundTransform(0) #else new SoundTransform() #end;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(SoundMixer, {
			"audioPlaybackMode": {
				get: function()
				{
					return SoundMixer.get_audioPlaybackMode();
				},
				set: function(value)
				{
					return SoundMixer.set_audioPlaybackMode(value);
				}
			},
			"soundTransform": {
				get: function()
				{
					return SoundMixer.get_soundTransform();
				},
				set: function(value)
				{
					return SoundMixer.set_soundTransform(value);
				}
			}
		});
	}
	#end

	/**
		Determines whether any sounds are not accessible due to security
		restrictions. For example, a sound loaded from a domain other than
		that of the content calling this method is not accessible if the
		server for the sound has no URL policy file that grants access to the
		domain of that domain. The sound can still be loaded and played, but
		low-level operations, such as getting ID3 metadata for the sound,
		cannot be performed on inaccessible sounds.
		For AIR application content in the application security sandbox,
		calling this method always returns `false`. All sounds, including
		those loaded from other domains, are accessible to content in the
		application security sandbox.

		@return The string representation of the boolean.
	**/
	public static function areSoundsInaccessible():Bool
	{
		return false;
	}

	/**
		Takes a snapshot of the current sound wave and places it into the
		specified ByteArray object. The values are formatted as normalized
		floating-point values, in the range -1.0 to 1.0. The ByteArray object
		passed to the `outputArray` parameter is overwritten with the new
		values. The size of the ByteArray object created is fixed to 512
		floating-point values, where the first 256 values represent the left
		channel, and the second 256 values represent the right channel.

		The wave is that of the sounds playing at their positions now, at the
		volume and balance they play with. On HTML5, sounds that play through
		an audio element are left out, as their samples cannot be read. Sound
		files need Lime 8.4 or newer.

		@param outputArray   A ByteArray object that holds the values
							 associated with the sound. If all sounds are
							 stopped, the `outputArray` object is filled with
							 zeros.
		@param FFTMode       A Boolean value indicating whether a Fourier
							 transformation is performed on the sound data
							 first. Setting this parameter to `true` causes
							 the method to return a frequency spectrum instead
							 of the raw sound wave. In the frequency spectrum,
							 low frequencies are represented on the left and
							 high frequencies are on the right.
		@param stretchFactor The resolution of the sound samples. With 0, the
							 values cover 512 samples at 44.1 KHz, of which
							 every second one is given. With 1 or 2, they are
							 the first 256 of them, and with 3 and more, each
							 value is given 2 and more times.
		@throws RangeError   `stretchFactor` is negative.
		@throws TypeError    `outputArray` is `null`.
	**/
	public static function computeSpectrum(outputArray:ByteArray, FFTMode:Bool = false, stretchFactor:Int = 0):Void
	{
		if (outputArray == null)
		{
			throw new TypeError("Error #2007: Parameter sound must be non-null.", 2007);
		}
		if (stretchFactor < 0)
		{
			throw new RangeError("Error #2027: Parameter stretchFactor must be a non-negative number; got " + stretchFactor + ".", 2027);
		}

		var left = [for (i in 0...SPECTRUM_SAMPLES) 0.0];
		var right = [for (i in 0...SPECTRUM_SAMPLES) 0.0];

		for (channel in __soundChannels)
		{
			channel.__addSamples(left, right);
		}

		__writeSpectrum(outputArray, left, right, FFTMode, stretchFactor);
	}

	/**
		Stops all sounds currently playing.
		>In Flash Professional, this method does not stop the playhead. Sounds
		set to stream will resume playing as the playhead moves over the
		frames in which they are located.

		When using this property, consider the following security model:

		*  By default, calling the `SoundMixer.stopAll()` method stops only
		sounds in the same security sandbox as the object that is calling the
		method. Any sounds whose playback was not started from the same
		sandbox as the calling object are not stopped.
		* When you load the sound, using the `load()` method of the Sound
		class, you can specify a `context` parameter, which is a
		SoundLoaderContext object. If you set the `checkPolicyFile` property
		of the SoundLoaderContext object to `true`, Flash Player or Adobe AIR
		checks for a cross-domain policy file on the server from which the
		sound is loaded. If the server has a cross-domain policy file, and the
		file permits the domain of the calling content, then the file can stop
		the loaded sound by using the `SoundMixer.stopAll()` method; otherwise
		it cannot.

		However, in Adobe AIR, content in the `application` security sandbox
		(content installed with the AIR application) are not restricted by
		these security limitations.

		For more information related to security, see the Flash Player
		Developer Center Topic: [Security](http://www.adobe.com/go/devnet_security_en).

	**/
	public static function stopAll():Void
	{
		var i = __soundChannels.length;
		while (i > 0)
		{
			i--;
			__soundChannels[i].stop();
		}
	}

	@:noCompletion private static function __registerSoundChannel(soundChannel:SoundChannel):Void
	{
		__soundChannels.push(soundChannel);
	}

	@:noCompletion private static function __unregisterSoundChannel(soundChannel:SoundChannel):Void
	{
		__soundChannels.remove(soundChannel);
	}

	/**
		The volume and the pan that a sound is heard with, from its own transform
		and that of all sounds. Flash multiplies the levels that the two have on
		each side: the square roots of 1 - pan on the left, and of 1 + pan on the
		right. One pan and another volume give the same levels as two pans.
	**/
	@:noCompletion private static function __applySoundTransform(transform:SoundTransform):{volume:Float, pan:Float}
	{
		// The levels follow a pan that was set by name once it is read
		transform.get_pan();
		__soundTransform.get_pan();

		var left = __getLevel(transform.leftToLeft, transform.rightToLeft) * __getLevel(__soundTransform.leftToLeft, __soundTransform.rightToLeft);
		var right = __getLevel(transform.rightToRight, transform.leftToRight) * __getLevel(__soundTransform.rightToRight, __soundTransform.leftToRight);
		var sum = left * left + right * right;

		// One side only and then the other leaves nothing
		return {
			volume: __soundTransform.volume * transform.volume * Math.sqrt(sum / 2),
			pan: sum == 0 ? 0 : (right * right - left * left) / sum
		};
	}

	// How loud one side of the speakers is. No side of a sound can be sent to the other, so what should come from there
	// makes this one louder.
	@:noCompletion private static function __getLevel(sameSide:Float, otherSide:Float):Float
	{
		var level = Math.abs(sameSide + otherSide);
		// A pan beyond 1 leaves NaN on one side, and is heard as 1
		return level > 0 ? Math.min(level, Math.sqrt(2)) : 0;
	}

	@:noCompletion private static function __writeSpectrum(output:ByteArray, left:Array<Float>, right:Array<Float>, transformed:Bool, stretchFactor:Int):Void
	{
		// Flash Player's own numbers: 0 looks at every second value, 1 and 2 at the first ones, 3 gives each value twice
		var step = stretchFactor == 0 ? 2 : 1;
		var repeats = stretchFactor > 2 ? stretchFactor - 1 : 1;

		output.length = 0;

		for (side in [left, right])
		{
			for (i in 0...SPECTRUM_VALUES)
			{
				var index = Std.int(i / repeats) * step;

				if (transformed)
				{
					output.writeFloat(__getFrequency(side, index));
				}
				else
				{
					output.writeFloat(__limit(side[index]));
				}
			}
		}

		output.position = 0;
	}

	// The strength of one frequency as Flash Player gives it: a quarter of the natural logarithm of the real part of the
	// transform, and nothing below 1
	@:noCompletion private static function __getFrequency(samples:Array<Float>, index:Int):Float
	{
		if (__cosines == null)
		{
			__cosines = [for (i in 0...SPECTRUM_POINTS) Math.cos(2 * Math.PI * i / SPECTRUM_POINTS)];
		}

		var sum = 0.0;

		for (i in 0...SPECTRUM_SAMPLES)
		{
			sum += __limit(samples[i]) * __cosines[(i * index) % SPECTRUM_POINTS];
		}

		sum = Math.abs(sum);
		return sum > 1 ? Math.log(sum) / 4 : 0;
	}

	@:noCompletion private static function __limit(sample:Float):Float
	{
		return sample > 1 ? 1 : sample < -1 ? -1 : sample;
	}

	// Get & Set Methods
	#if (!flash_doc_gen || air_doc_gen)
	@:noCompletion private static function get_audioPlaybackMode():AudioPlaybackMode
	{
		return __audioPlaybackMode;
	}

	@:noCompletion private static function set_audioPlaybackMode(value:AudioPlaybackMode):AudioPlaybackMode
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter audioPlaybackMode must be non-null.", 2007);
		}
		if (value != AudioPlaybackMode.AMBIENT && value != AudioPlaybackMode.MEDIA && value != AudioPlaybackMode.VOICE)
		{
			throw new ArgumentError("Error #2004: One of the parameters is invalid.", 2004);
		}

		#if (lime >= "8.4.0")
		AudioManager.playbackMode = value == AudioPlaybackMode.AMBIENT ? AMBIENT : MEDIA;
		#end
		return __audioPlaybackMode = value;
	}
	#end

	@:noCompletion private static function get_soundTransform():SoundTransform
	{
		return __soundTransform;
	}

	#if lime
	@:noCompletion private static function __unregisterSoundChannelByBuffer(buffer:lime.media.AudioBuffer):Void
	{
		var i = __soundChannels.length;
		while (i > 0)
		{
			i--;
			var channel = __soundChannels[i];
			// that of a sound that is still loading has none
			if (channel.__audioSource != null && channel.__audioSource.buffer == buffer)
			{
				channel.stop();
			}
		}
	}
	#end

	@:noCompletion private static function set_soundTransform(value:SoundTransform):SoundTransform
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter sndTransform must be non-null.", 2007);
		}

		__soundTransform = value.clone();

		for (channel in __soundChannels)
		{
			channel.__updateTransform();
		}

		return value;
	}
}
#else
typedef SoundMixer = flash.media.SoundMixer;
#end

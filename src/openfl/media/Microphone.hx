package openfl.media;

#if !flash
import openfl.errors.TypeError;
import openfl.events.ActivityEvent;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.PermissionEvent;
import openfl.events.SampleDataEvent;
import openfl.events.StatusEvent;
import openfl.permissions.PermissionStatus;
import openfl.Lib;
import openfl.utils.ByteArray;
#if (lime >= "8.4.0")
import haxe.io.Bytes;
import lime.media.AudioInput;
import lime.media.AudioInputDevice;
#end

/**
	Use the Microphone class to capture sound from a microphone.

	Get a Microphone object with `Microphone.getMicrophone()`, or with
	`Microphone.getEnhancedMicrophone()` when the sound of the speakers is to
	be kept out of the recording, and listen to its `sampleData` event for the
	samples. `Microphone.setLoopBack()` plays them through the speakers.

	The microphone records while there is a listener for the `sampleData`
	event, or while it plays through the speakers, and is closed when there is
	neither. The samples only come while there is sound: see
	`Microphone.setSilenceLevel()`.

	_OpenFL target support:_ This feature is supported on native targets, and
	on HTML5 where the browser has a microphone to give, which needs a page
	from a secure address. It needs Lime 8.4 or newer. The codec settings are
	kept but not used, as there is no media server to send sound to.

	On iOS, macOS and Android, the project file must ask for the microphone:
	see `lime.media.AudioInput`.

	@event activity         Dispatched when the microphone begins to hear sound
							and when it has been silent for
							`Microphone.silenceTimeout` milliseconds.
	@event permissionStatus Dispatched when the user answered what
							`Microphone.requestPermission()` asked.
	@event sampleData       Dispatched when the microphone has samples: 32-bit
							floating-point values from -1 to 1 of one channel,
							at the rate of `Microphone.rate`.
	@event status           Dispatched when the user allows or refuses the
							microphone. The `code` property of the event is
							`"Microphone.Unmuted"` or `"Microphone.Muted"`.

	@see `openfl.media.MicrophoneEnhancedOptions`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.media.SoundMixer)
@:final class Microphone extends EventDispatcher
{
	/**
		Whether the platform lets applications use microphones. It is `true` on
		a computer that has none connected.
	**/
	public static var isSupported(get, never):Bool;

	/**
		The names of the microphones that are connected. The array is a new one
		each time. Browsers only tell the names once the user allowed the
		microphone.
	**/
	public static var names(get, never):Array<String>;

	/**
		Whether the user allowed the application to use the microphone.
	**/
	public static var permissionStatus(get, never):PermissionStatus;

	@:noCompletion private static inline var BLOCK_SIZE:Int = 2048;
	@:noCompletion private static var __microphones:Array<Microphone> = [];
	@:noCompletion private static var __rates:Array<Int> = [5, 8, 11, 16, 22, 44];

	/**
		How loud the sound is that the microphone hears, from 0 for silence to
		100, or -1 while the microphone is not used. It is the highest of the
		newest samples, after `Microphone.gain`.
	**/
	public var activityLevel(default, null):Float = -1;

	/**
		The codec that would compress the sound for a media server: one of the
		values of the SoundCodec class. The default is `SoundCodec.NELLYMOSER`.

		@throws TypeError The value is `null`.
	**/
	public var codec(get, set):SoundCodec;

	/**
		Whether the Speex codec leaves out silence. The default is `false`.
		OpenFL keeps the value but has no use for it.
	**/
	public var enableVAD:Bool = false;

	/**
		The quality of the Speex codec, from 0 to 10. The default is 6. OpenFL
		keeps the value but has no use for it.
	**/
	public var encodeQuality(get, set):Int;

	/**
		The settings of a microphone from
		`Microphone.getEnhancedMicrophone()`, and `null` on others, where
		setting it does nothing.
	**/
	public var enhancedOptions(get, set):MicrophoneEnhancedOptions;

	/**
		How many pieces of 20 milliseconds of Speex sound go into a packet. The
		default is 2. OpenFL keeps the value but has no use for it.
	**/
	public var framesPerPacket(get, set):Int;

	/**
		How much louder the samples are made: 50, the default, leaves them as
		they are, 100 makes them twice as loud and 0 silences them.
	**/
	public var gain(get, set):Float;

	/**
		The index of the microphone in `Microphone.names`.
	**/
	public var index(default, null):Int = 0;

	/**
		Whether the user refused the microphone, or was not asked yet.
	**/
	public var muted(get, never):Bool;

	/**
		The name of the microphone.
	**/
	public var name(default, null):String;

	/**
		How far noise is lowered, in decibels, as a negative number, or 0 to
		leave it in. The default is -30. It is used with the Speex codec and on
		a microphone from `Microphone.getEnhancedMicrophone()`. OpenFL asks the
		system to lower noise whenever it is not 0, and the system chooses how
		far.
	**/
	public var noiseSuppressionLevel(get, set):Int;

	/**
		The rate of the samples in kHz: 5, 8, 11, 16, 22 or 44, which stand for
		5512, 8000, 11025, 16000, 22050 and 44100 samples a second. The default
		is 8. Another value becomes the next higher one of them.
	**/
	public var rate(get, set):Int;

	/**
		How loud sound must be to count as sound, from 0 to 100. The default is
		10. Set it with `Microphone.setSilenceLevel()`.
	**/
	public var silenceLevel(default, null):Float = 10;

	/**
		How long the microphone must hear no sound before it counts as silent,
		in milliseconds. The default is 2000. Set it with
		`Microphone.setSilenceLevel()`.
	**/
	public var silenceTimeout(default, null):Int = 2000;

	/**
		The volume and balance of the microphone in the speakers, while
		`Microphone.setLoopBack()` has it played there.

		@throws TypeError The value is `null`.
	**/
	public var soundTransform(get, set):SoundTransform;

	/**
		Whether the sound of the speakers is taken out of the recording. Set it
		with `Microphone.setUseEchoSuppression()`.
	**/
	public var useEchoSuppression(default, null):Bool = false;

	@:noCompletion private var __codec:SoundCodec = SoundCodec.NELLYMOSER;
	@:noCompletion private var __encodeQuality:Int = 6;
	@:noCompletion private var __enhanced:Bool = false;
	@:noCompletion private var __enhancedOptions:MicrophoneEnhancedOptions;
	@:noCompletion private var __framesPerPacket:Int = 2;
	@:noCompletion private var __gain:Float = 50;
	@:noCompletion private var __isActive:Bool = false;
	@:noCompletion private var __loopBack:Bool = false;
	@:noCompletion private var __loopBackChannel:SoundChannel;
	@:noCompletion private var __loopBackData:Array<Float> = [];
	@:noCompletion private var __loopBackPosition:Float = 0;
	@:noCompletion private var __noiseSuppressionLevel:Int = -30;
	@:noCompletion private var __position:Float = 0;
	@:noCompletion private var __rate:Int = 8;
	@:noCompletion private var __silentSamples:Float = 0;
	@:noCompletion private var __soundTransform:SoundTransform = new SoundTransform();
	#if (lime >= "8.4.0")
	@:noCompletion private var __buffer:Bytes;
	@:noCompletion private var __device:AudioInputDevice;
	@:noCompletion private var __input:AudioInput;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(Microphone, {
			"isSupported": {get: function() return Microphone.get_isSupported()},
			"names": {get: function() return Microphone.get_names()},
			"permissionStatus": {get: function() return Microphone.get_permissionStatus()}
		});
		var properties:Dynamic = {};
		for (name in [
			"codec",
			"encodeQuality",
			"enhancedOptions",
			"framesPerPacket",
			"gain",
			"noiseSuppressionLevel",
			"rate",
			"soundTransform"
		])
		{
			Reflect.setField(properties, name, {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this['get_' + {0}] (); }", name),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this['set_' + {0}] (v); }", name)
			});
		}
		properties.muted = {get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_muted (); }")};
		untyped Object.defineProperties(Microphone.prototype, properties);
	}
	#end

	@:noCompletion private function new()
	{
		super();
	}

	/**
		Gives the microphone with the voice processing of the system or the
		browser turned on, which takes the sound of the speakers out of the
		recording. Set `Microphone.enhancedOptions` for more.

		@param index The index of the microphone in `Microphone.names`, or -1
					 for the default one.
		@return The Microphone object, or `null` when there is no microphone
				with that index.
	**/
	public static function getEnhancedMicrophone(index:Int = -1):Microphone
	{
		return __getMicrophone(index, true);
	}

	/**
		Gives a Microphone object for capturing sound. It is the same object
		each time for the same microphone.

		@param index The index of the microphone in `Microphone.names`, or -1
					 for the default one.
		@return The Microphone object, or `null` when there is no microphone
				with that index.
	**/
	public static function getMicrophone(index:Int = -1):Microphone
	{
		return __getMicrophone(index, false);
	}

	/**
		Asks the user to allow the microphone, where the platform does that and
		they have not answered yet. A `permissionStatus` event brings the
		answer.
	**/
	public function requestPermission():Void
	{
		#if (lime >= "8.4.0")
		function onPermission(_)
		{
			AudioInput.onPermission.remove(onPermission);
			dispatchEvent(new PermissionEvent(PermissionEvent.PERMISSION_STATUS, false, false, permissionStatus));
		}
		AudioInput.onPermission.add(onPermission);
		AudioInput.requestPermission();
		#end
	}

	/**
		Plays what the microphone hears through the speakers, with
		`Microphone.soundTransform`. Use headphones or an enhanced microphone,
		or the microphone hears itself.

		@param state Whether to play it.
	**/
	public function setLoopBack(state:Bool = true):Void
	{
		// One whose channel was stopped, or that got none, begins again
		var isPlaying = __loopBackChannel != null && SoundMixer.__soundChannels.indexOf(__loopBackChannel) != -1;
		if (state ? isPlaying : !__loopBack) return;

		__loopBack = state;

		if (state)
		{
			var sound = new Sound();
			sound.addEventListener(SampleDataEvent.SAMPLE_DATA, loopBack_onSampleData);
			__loopBackData = [];
			__loopBackPosition = 0;
			__loopBackChannel = sound.play(0, 0, __soundTransform);
		}
		else if (__loopBackChannel != null)
		{
			__loopBackChannel.stop();
			__loopBackChannel = null;
		}

		__updateInput();
	}

	/**
		Sets how loud sound must be to count as sound. An `activity` event is
		dispatched when the microphone begins to hear it, and when it has heard
		none for a while. In between there are `sampleData` events, and none
		while it is silent.

		@param silenceLevel How loud sound must be, from 0, which lets
							everything through, to 100, which lets nothing
							through.
		@param timeout      How long the microphone must hear no sound before
							it counts as silent, in milliseconds. -1 leaves it
							as it is.
	**/
	public function setSilenceLevel(silenceLevel:Float, timeout:Int = -1):Void
	{
		this.silenceLevel = silenceLevel > 100 ? 100 : silenceLevel > 0 ? silenceLevel : 0;
		if (timeout >= 0) silenceTimeout = timeout;
	}

	/**
		Sets whether the sound of the speakers is taken out of the recording.
		It is used from the next time the microphone starts to record.

		@param useEchoSuppression Whether to take it out.
	**/
	public function setUseEchoSuppression(useEchoSuppression:Bool):Void
	{
		this.useEchoSuppression = useEchoSuppression;
	}

	public override function addEventListener<T>(type:openfl.events.EventType<T>, listener:T->Void, useCapture:Bool = false, priority:Int = 0,
			useWeakReference:Bool = false):Void
	{
		super.addEventListener(type, listener, useCapture, priority, useWeakReference);
		__updateInput();
	}

	public override function removeEventListener<T>(type:openfl.events.EventType<T>, listener:T->Void, useCapture:Bool = false):Void
	{
		super.removeEventListener(type, listener, useCapture);
		__updateInput();
	}

	@:noCompletion private static function __getMicrophone(index:Int, enhanced:Bool):Microphone
	{
		#if (lime >= "8.4.0")
		var devices = AudioInput.devices;
		var device = index < 0 ? AudioInput.defaultDevice : devices[index];
		if (device == null) return null;

		if (index < 0)
		{
			index = 0;
			for (i in 0...devices.length)
			{
				if (devices[i].id == device.id) index = i;
			}
		}

		var microphone:Microphone = null;
		for (other in __microphones)
		{
			if (other.__device.id == device.id) microphone = other;
		}

		if (microphone == null)
		{
			microphone = new Microphone();
			__microphones.push(microphone);
		}

		microphone.__device = device;
		microphone.index = index;
		microphone.name = device.name;

		if (enhanced && !microphone.__enhanced)
		{
			microphone.__enhanced = true;
			microphone.__enhancedOptions = new MicrophoneEnhancedOptions();
		}

		// One that was unplugged while it was open is there again
		microphone.__startInput();

		return microphone;
		#else
		return null;
		#end
	}

	@:noCompletion private static function __getSampleRate(rate:Int):Int
	{
		return switch (rate)
		{
			case 5: 5512;
			case 11: 11025;
			case 22: 22050;
			case 44: 44100;
			default: rate * 1000;
		}
	}

	// A quarter of a second waits for the speakers at most
	@:noCompletion private function __cutLoopBackData():Void
	{
		// splice() takes nothing out for a number below 0
		__loopBackData.splice(0, __loopBackData.length - Std.int(__getSampleRate(__rate) / 4));
	}

	// Opens the microphone while something wants its samples, and closes it after
	@:noCompletion private function __updateInput():Void
	{
		#if (lime >= "8.4.0")
		var wanted = __device != null && (__loopBack || hasEventListener(SampleDataEvent.SAMPLE_DATA));

		if (wanted && __input == null)
		{
			__isActive = false;
			__position = 0;
			__silentSamples = 0;
			activityLevel = 0;

			AudioInput.onPermission.add(input_onPermission);
			Lib.current.addEventListener(Event.ENTER_FRAME, this_onEnterFrame);
			__openInput();
		}
		else if (!wanted && __input != null)
		{
			AudioInput.onPermission.remove(input_onPermission);
			Lib.current.removeEventListener(Event.ENTER_FRAME, this_onEnterFrame);
			__input.dispose();
			__input = null;
			activityLevel = -1;
		}
		#end
	}

	#if (lime >= "8.4.0")
	@:noCompletion private function __openInput():Void
	{
		__input = new AudioInput(__device, __getSampleRate(__rate), 1, 16, BLOCK_SIZE * 4);
		__setProcessing(__input);
		__input.onDisconnect.add(input_onDisconnect);
		__input.start();
	}

	// Starts the one that is open again, which does nothing while it runs. Without the permission, starting it asks for it.
	@:noCompletion private function __startInput():Void
	{
		if (__input != null && !muted) __input.start();
	}

	// What the system or the browser does to the sound before it comes here, which Lime sets when the input starts
	@:noCompletion private function __setProcessing(input:AudioInput):Void
	{
		var mode = __enhanced ? __enhancedOptions.mode : MicrophoneEnhancedMode.OFF;
		input.echoCancellation = useEchoSuppression
			|| (mode != MicrophoneEnhancedMode.OFF && mode != MicrophoneEnhancedMode.SPEAKER_MUTE);
		input.autoGain = __enhanced && __enhancedOptions.autoGain;
		input.noiseSuppression = __noiseSuppressionLevel < 0 && (__enhanced || __codec == SoundCodec.SPEEX);
	}

	// Takes 16-bit samples of one channel as the microphone gives them
	@:noCompletion private function __addSamples(samples:Bytes, count:Int):Void
	{
		var factor = __gain / 50 / 0x8000;
		var highest = 0.0;
		var data = new ByteArray(count * 4);
		data.endian = LITTLE_ENDIAN;

		for (i in 0...count)
		{
			var value = samples.getUInt16(i * 2);
			var sample = (value >= 0x8000 ? value - 0x10000 : value) * factor;
			if (sample > 1) sample = 1;
			if (sample < -1) sample = -1;

			var level = Math.abs(sample);
			if (level > highest) highest = level;
			data.writeFloat(sample);
		}

		activityLevel = highest * 100;

		if (activityLevel >= silenceLevel && silenceLevel < 100)
		{
			__silentSamples = 0;
			__setActive(true);
		}
		else
		{
			__silentSamples += count;
			if (__silentSamples * 1000 >= silenceTimeout * __getSampleRate(__rate)) __setActive(false);
		}

		if (!__isActive) return;

		if (__loopBack)
		{
			data.position = 0;
			for (i in 0...count)
				__loopBackData.push(data.readFloat());
			// Nobody else does it when the channel has ended
			__cutLoopBackData();
		}

		data.position = 0;
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, __position, data);
		__position += count;
		dispatchEvent(event);
	}

	@:noCompletion private function __setActive(value:Bool):Void
	{
		if (__isActive == value) return;

		__isActive = value;
		dispatchEvent(new ActivityEvent(ActivityEvent.ACTIVITY, false, false, value));
	}
	#end

	// Event Handlers
	#if (lime >= "8.4.0")
	@:noCompletion private function input_onDisconnect():Void
	{
		activityLevel = 0;
		__setActive(false);
	}

	@:noCompletion private function input_onPermission(_):Void
	{
		// It could not start before the user allowed it. A refusal is told while it starts, so it must not start again then.
		__startInput();
		dispatchEvent(new StatusEvent(StatusEvent.STATUS, false, false, muted ? "Microphone.Muted" : "Microphone.Unmuted", "status"));
	}

	@:noCompletion private function this_onEnterFrame(event:Event):Void
	{
		// A listener can close it
		while (__input != null)
		{
			var count = __input.samplesAvailable;
			if (count <= 0) return;
			if (count > BLOCK_SIZE) count = BLOCK_SIZE;
			if (__buffer == null) __buffer = Bytes.alloc(BLOCK_SIZE * 2);

			count = __input.read(__buffer, count);
			if (count <= 0) return;
			__addSamples(__buffer, count);
		}
	}
	#end

	@:noCompletion private function loopBack_onSampleData(event:SampleDataEvent):Void
	{
		// Sound that came while the speakers were busy would be heard later and later
		__cutLoopBackData();

		var step = __getSampleRate(__rate) / 44100;
		var length = __loopBackData.length;

		for (i in 0...BLOCK_SIZE)
		{
			var index = Std.int(__loopBackPosition);
			var sample = 0.0;
			if (index < length)
			{
				sample = __loopBackData[index];
				__loopBackPosition += step;
			}
			event.data.writeFloat(sample);
			event.data.writeFloat(sample);
		}

		var used = Std.int(__loopBackPosition);
		__loopBackData.splice(0, used);
		__loopBackPosition -= used;
	}

	// Get & Set Methods
	@:noCompletion private static function get_isSupported():Bool
	{
		#if ((lime >= "8.4.0") && lime_cffi)
		// Lime says no while no microphone is connected
		return true;
		#elseif (lime >= "8.4.0")
		return AudioInput.isSupported;
		#else
		return false;
		#end
	}

	@:noCompletion private static function get_names():Array<String>
	{
		#if (lime >= "8.4.0")
		return [for (device in AudioInput.devices) device.name];
		#else
		return [];
		#end
	}

	@:noCompletion private static function get_permissionStatus():PermissionStatus
	{
		#if (lime >= "8.4.0")
		return switch (AudioInput.permissionStatus)
		{
			case GRANTED: PermissionStatus.GRANTED;
			case DENIED: PermissionStatus.DENIED;
			default: PermissionStatus.UNKNOWN;
		}
		#else
		return PermissionStatus.DENIED;
		#end
	}

	@:noCompletion private function get_codec():SoundCodec
	{
		return __codec;
	}

	@:noCompletion private function set_codec(value:SoundCodec):SoundCodec
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter codecString must be non-null.", 2007);
		}

		switch (value)
		{
			case NELLYMOSER, PCMA, PCMU, SPEEX:
				__codec = value;
			default:
		}
		return __codec;
	}

	@:noCompletion private function get_encodeQuality():Int
	{
		return __encodeQuality;
	}

	@:noCompletion private function set_encodeQuality(value:Int):Int
	{
		return __encodeQuality = value < 0 ? 0 : value > 10 ? 10 : value;
	}

	@:noCompletion private function get_enhancedOptions():MicrophoneEnhancedOptions
	{
		return __enhancedOptions;
	}

	@:noCompletion private function set_enhancedOptions(value:MicrophoneEnhancedOptions):MicrophoneEnhancedOptions
	{
		if (__enhanced && value != null) __enhancedOptions = value;
		return __enhancedOptions;
	}

	@:noCompletion private function get_framesPerPacket():Int
	{
		return __framesPerPacket;
	}

	@:noCompletion private function set_framesPerPacket(value:Int):Int
	{
		return __framesPerPacket = value < 1 ? 1 : value;
	}

	@:noCompletion private function get_gain():Float
	{
		return __gain;
	}

	@:noCompletion private function set_gain(value:Float):Float
	{
		return __gain = value > 100 ? 100 : value > 0 ? value : 0;
	}

	@:noCompletion private function get_muted():Bool
	{
		return permissionStatus != PermissionStatus.GRANTED;
	}

	@:noCompletion private function get_noiseSuppressionLevel():Int
	{
		return __noiseSuppressionLevel;
	}

	@:noCompletion private function set_noiseSuppressionLevel(value:Int):Int
	{
		return __noiseSuppressionLevel = value > 0 ? 0 : value;
	}

	@:noCompletion private function get_rate():Int
	{
		return __rate;
	}

	@:noCompletion private function set_rate(value:Int):Int
	{
		var rate = 44;
		for (i in 0...__rates.length)
		{
			if (value <= __rates[i])
			{
				rate = __rates[i];
				break;
			}
		}

		if (rate == __rate) return rate;
		__rate = rate;

		#if (lime >= "8.4.0")
		if (__input != null)
		{
			// Lime sets the rate when it opens the microphone
			__input.dispose();
			__openInput();
		}
		#end
		return rate;
	}

	@:noCompletion private function get_soundTransform():SoundTransform
	{
		return __soundTransform.clone();
	}

	@:noCompletion private function set_soundTransform(value:SoundTransform):SoundTransform
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter sndTransform must be non-null.", 2007);
		}

		__soundTransform = value.clone();
		if (__loopBackChannel != null) __loopBackChannel.soundTransform = value;
		return value;
	}
}
#else
typedef Microphone = flash.media.Microphone;
#end

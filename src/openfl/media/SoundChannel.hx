package openfl.media;

#if !flash
import openfl.events.Event;
import openfl.events.EventDispatcher;
#if lime
import lime.media.AudioSource;
#end
#if (js && html5)
import openfl.events.SampleDataEvent;
import js.html.audio.AudioProcessingEvent;
import js.html.audio.ChannelMergerNode;
import js.html.audio.ChannelSplitterNode;
import js.html.audio.GainNode;
import js.html.audio.ScriptProcessorNode;
import openfl.utils.ByteArray;
#if lime_howlerjs
import openfl.media._internal.HowlerAudioSource;
#end
#end
#if lime_openal
import openfl.events.SampleDataEvent;
import openfl.utils.ByteArray;
import lime.media.AudioManager;
import lime.media.openal.AL;
import lime.media.openal.ALBuffer;
import lime.media.openal.ALSource;
import lime.utils.ArrayBufferView;
import lime.utils.Int16Array;
#end

/**
	The SoundChannel class controls a sound in an application. Every sound is
	assigned to a sound channel, and the application can have multiple sound
	channels that are mixed together. The SoundChannel class contains a
	`stop()` method, properties for monitoring the amplitude
	(volume) of the channel, and a property for assigning a SoundTransform
	object to the channel.

	@event soundComplete Dispatched when a sound has finished playing.

	@see [Playing sounds](https://books.openfl.org/openfl-developers-guide/working-with-sound/playing-sounds.html)
	@see `openfl.media.Sound`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(lime._internal.backend.native.NativeAudioSource)
@:access(lime.media.AudioSource)
@:access(openfl.events.Event)
@:access(openfl.events.SampleDataEvent)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundMixer)
@:final @:keep class SoundChannel extends EventDispatcher
{
	#if lime_openal
	// The properties of AL_SOFTX_source_panning, which lime.media.openal.AL does not have
	@:noCompletion private static inline var PANNING_ENABLED_SOFT:Int = 0x19EC;
	@:noCompletion private static inline var PAN_SOFT:Int = 0x19ED;
	#end

	/**
		The current amplitude (volume) of the left channel, from 0 (silent) to 1
		(full amplitude).
	**/
	public var leftPeak(default, null):Float;

	/**
		When the sound is playing, the `position` property indicates in
		milliseconds the current point that is being played in the sound file.
		When the sound is stopped or paused, the `position` property
		indicates the last point that was played in the sound file.

		A common use case is to save the value of the `position`
		property when the sound is stopped. You can resume the sound later by
		restarting it from that saved position.

		If the sound is looped, `position` is reset to 0 at the
		beginning of each loop.
	**/
	public var position(get, set):Float;

	/**
		The current amplitude (volume) of the right channel, from 0 (silent) to 1
		(full amplitude).
	**/
	public var rightPeak(default, null):Float;

	/**
		The SoundTransform object assigned to the sound channel. A SoundTransform
		object includes properties for setting volume, panning, left speaker
		assignment, and right speaker assignment.
	**/
	public var soundTransform(get, set):SoundTransform;

	@:noCompletion private var __sound:Sound;
	@:noCompletion private var __isValid:Bool;
	@:noCompletion private var __soundTransform:SoundTransform;
	#if lime
	@:noCompletion private var __audioSource:AudioSource;
	// What becomes the one above when the sound has loaded
	@:noCompletion private var __pendingAudioSource:AudioSource;
	#end

	#if (lime_openal || (js && html5))
	// What the sampleData listeners gave for the buffers playing now and next
	@:noCompletion private var __playingData:Array<ByteArray> = [];
	@:noCompletion private var __givenSamples:Float = 0;
	// Those before the buffer that plays now
	@:noCompletion private var __playedSamples:Float = 0;
	// Whether listeners gave their last samples, which may still have to play
	@:noCompletion private var __hasEnded:Bool = false;
	// What the listeners write to, emptied each time
	@:noCompletion private var __sampleData:ByteArray;
	#end

	#if (js && html5)
	@:noCompletion private var __playingSince:Float = 0;
	private var __sampleDataEvent:SampleDataEvent;
	private var __processor:ScriptProcessorNode;
	@:noCompletion private var __leftGain:GainNode;
	@:noCompletion private var __rightGain:GainNode;
	private var __firstRun:Bool = true;
	@:noCompletion private var __isLastBuffer:Bool = false;
	#end

	#if lime_openal
	private var __sampleDataEvent:SampleDataEvent;
	private var __alSource:ALSource;
	private var __outputBuffer:ByteArray;
	private var __bufferView:ArrayBufferView;
	private var __alBuffers:Array<ALBuffer>;
	private var __numberOfBuffers:Int = 3;
	@:noCompletion private var __leftScale:Float = 1;
	@:noCompletion private var __rightScale:Float = 1;
	#end

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(SoundChannel.prototype, {
			"position": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_position (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_position (v); }")
			},
			"soundTransform": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_soundTransform (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_soundTransform (v); }")
			},
		});
	}
	#end

	@:noCompletion private function new(sound:Sound, audioSource:#if lime AudioSource #else Dynamic #end = null, soundTransform:SoundTransform = null):Void
	{
		super(this);

		__sound = sound;

		leftPeak = 1;
		rightPeak = 1;

		if (soundTransform != null)
		{
			__soundTransform = soundTransform;
		}
		else
		{
			__soundTransform = new SoundTransform();
		}

		__initAudioSource(audioSource);

		SoundMixer.__registerSoundChannel(this);
	}

	/**
		Stops the sound playing in the channel.

		@see [Playing sounds](https://books.openfl.org/openfl-developers-guide/working-with-sound/playing-sounds.html)
	**/
	public function stop():Void
	{
		SoundMixer.__unregisterSoundChannel(this);

		#if lime
		// The sound still loads, and would play it at the end
		if (__sound != null) __sound.__pendingSoundChannels.remove(this);
		__pendingAudioSource = null;
		#end

		if (!__isValid) return;

		#if (js && html5)
		if (__processor != null)
		{
			__processor.disconnect();
			__processor.onaudioprocess = null;
			__processor = null;
		}
		#end

		#if lime_openal
		if (__alSource != null)
		{
			lime.app.Application.current.onUpdate.remove(watchBuffers);
			var alAudioContext = __sound.__alAudioContext;
			alAudioContext.sourceStop(__alSource);
			alAudioContext.deleteSource(__alSource);
			alAudioContext.deleteBuffers(__alBuffers);
			__alSource = null;
		}
		#end

		#if lime
		__audioSource.stop();
		#end
		__dispose();
	}

	@:noCompletion private function __dispose():Void
	{
		if (!__isValid) return;

		#if lime
		__audioSource.onComplete.remove(audioSource_onComplete);
		__audioSource.dispose();
		__audioSource = null;
		#end
		__isValid = false;
	}

	@:noCompletion private function __startSampleData():Void
	{
		#if (js && html5)
		var webAudioContext = __sound.__webAudioContext;
		if (webAudioContext != null)
		{
			var hasSampleData = __requestSamples();

			// A listener may have stopped it
			if (!__isValid) return;

			if (!hasSampleData)
			{
				// ensure that listeners can be added to the SoundChannel
				// before dispatching this event
				openfl.Lib.setTimeout(__completeSampleData, 1);
			}
			else
			{
				__processor = webAudioContext.createScriptProcessor(__sampleDataEvent.getBufferSize(), 0, 2);

				// Each side has a volume of its own
				var splitter:ChannelSplitterNode = webAudioContext.createChannelSplitter(2);
				var merger:ChannelMergerNode = webAudioContext.createChannelMerger(2);
				__leftGain = webAudioContext.createGain();
				__rightGain = webAudioContext.createGain();
				__updateSampleDataVolume();
				__processor.connect(splitter);
				splitter.connect(__leftGain, 0);
				splitter.connect(__rightGain, 1);
				__leftGain.connect(merger, 0, 0);
				__rightGain.connect(merger, 0, 1);
				merger.connect(webAudioContext.destination);

				__processor.onaudioprocess = onSample;
				#if (haxe_ver >= 4.2)
				webAudioContext.resume();
				#else
				Reflect.callMethod(webAudioContext, Reflect.field(webAudioContext, "resume"), []);
				#end
			}
		}
		#end
		#if lime_openal
		var alAudioContext = __sound.__alAudioContext;
		if (alAudioContext != null)
		{
			var hasSampleData = __requestSamples();

			// A listener may have stopped it
			if (!__isValid) return;

			if (!hasSampleData)
			{
				// ensure that listeners can be added to the SoundChannel
				// before dispatching this event
				openfl.Lib.setTimeout(__completeSampleData, 1);
			}
			else
			{
				__alSource = alAudioContext.createSource();
				// There is none without a sound device: nothing is heard then
				if (__alSource == null) return;

				__updateSampleDataVolume();
				alAudioContext.source3f(__alSource, AL.POSITION, 0, 0, 0);
				alAudioContext.sourcef(__alSource, AL.PITCH, 1.0);

				__alBuffers = alAudioContext.genBuffers(__numberOfBuffers);
				__outputBuffer = new ByteArray();
				__bufferView = new lime.utils.Int16Array(__outputBuffer);

				__queueSamples(__alBuffers[0]);
				__fillBuffers(__alBuffers.slice(1));

				if (!__isValid) return;

				alAudioContext.sourcePlay(__alSource);
				lime.app.Application.current.onUpdate.add(watchBuffers);
			}
		}
		#end
	}

	#if (lime_openal || (js && html5))
	@:noCompletion private static function __createSampleData():ByteArray
	{
		var data = new ByteArray();
		data.endian = LITTLE_ENDIAN;
		return data;
	}

	// Asks the listeners for the next samples. A listener may stop the sound.
	@:noCompletion private function __requestSamples():Bool
	{
		if (__sampleData == null) __sampleData = __createSampleData();
		__sampleData.length = 0;
		// A new event each time: one that was dispatched before is copied, and
		// data that a listener puts in the copy would not be seen
		__sampleDataEvent = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, __givenSamples, __sampleData);
		__sound.dispatchEvent(__sampleDataEvent);
		// A listener that takes the data away gives no samples
		if (__sampleDataEvent.data == null) __sampleDataEvent.data = __createSampleData();

		#if lime_openal
		var count = __sampleDataEvent.getBufferSize();
		#else
		// Only the first ones have to fill the buffer
		var count = __sampleDataEvent.data.length >> 3;
		#end
		__givenSamples += count;
		// As in Flash, a sound ends with fewer, which are still heard
		if (count < SampleDataEvent.MIN_SAMPLES) __hasEnded = true;
		return count > 0;
	}

	@:noCompletion private function __completeSampleData():Void
	{
		stop();

		#if openfl_pool_events
		var soundCompleteEvent = Event.__pool.get();
		soundCompleteEvent.type = Event.SOUND_COMPLETE;
		#else
		var soundCompleteEvent = new Event(Event.SOUND_COMPLETE);
		#end

		dispatchEvent(soundCompleteEvent);

		#if openfl_pool_events
		Event.__pool.release(soundCompleteEvent);
		#end
	}

	/**
		Gives samples that listeners made the volume and the pan of the two
		transforms, as other sounds have them from their AudioSource.
	**/
	@:noCompletion private function __updateSampleDataVolume():Void
	{
		var volume = __getVolume();
		var left = __getLeftBalance();
		var right = __getRightBalance();

		#if (js && html5)
		if (__processor != null)
		{
			__leftGain.gain.value = volume * left;
			__rightGain.gain.value = volume * right;
		}
		#end
		#if lime_openal
		if (__alSource != null)
		{
			// OpenAL plays stereo sounds in the middle, wherever their source is, so the samples carry the pan, which is
			// heard once those that wait have played. The gain carries the volume, as it is heard at once, but only goes
			// up to 1.
			var loudest = Math.max(left, right);
			var scale = Math.max(1 / loudest, volume);
			__sound.__alAudioContext.sourcef(__alSource, AL.GAIN, Math.min(volume * loudest, 1));
			__leftScale = left * scale;
			__rightScale = right * scale;
		}
		#end
	}
	#end

	#if lime_openal
	// Asks for samples for each buffer, until the last ones or a listener that stops the sound
	@:noCompletion private function __fillBuffers(buffers:Array<ALBuffer>):Void
	{
		for (buffer in buffers)
		{
			if (__hasEnded) return;

			var hasSampleData = __requestSamples();
			if (!__isValid) return;

			if (hasSampleData) __queueSamples(buffer);
		}
	}

	@:noCompletion private function __queueSamples(buffer:ALBuffer):Void
	{
		var alAudioContext = __sound.__alAudioContext;
		var bufferSize = __sampleDataEvent.getBufferSize();
		__sampleDataEvent.getSamples(__outputBuffer, __leftScale, __rightScale);
		alAudioContext.bufferData(buffer, AL.FORMAT_STEREO16, __bufferView, bufferSize * 4, 44100);
		alAudioContext.sourceQueueBuffer(__alSource, buffer);
		__keepSampleData();
	}
	#end

	// Adds the samples heard now to those of the other channels, for SoundMixer.computeSpectrum()
	@:noCompletion private function __addSamples(left:Array<Float>, right:Array<Float>):Void
	{
		var samples:Array<Float> = [];
		var step = 1.0;
		var read = 0;

		#if lime
		var rate = __sound.__getFrameRate();

		// 0 for a sound that sampleData listeners give
		if (rate > 0)
		{
			step = rate / Sound.EXTRACT_RATE;
			read = __sound.__readFrames(Std.int(position * rate / 1000), Math.ceil(left.length * step), samples);
		}
		#end
		#if lime_openal
		if (__alSource != null)
		{
			read = __readPlayingData(__sound.__alAudioContext.getSourcei(__alSource, AL.SAMPLE_OFFSET), left.length, samples);
		}
		#end
		#if (js && html5)
		if (__processor != null && __playingData.length > 0)
		{
			// The newest buffer plays when the one before it has, so this is late by up to one buffer
			var offset = Std.int((__sound.__webAudioContext.currentTime - __playingSince) * __sound.sampleRate);
			read = __readPlayingData(offset, left.length, samples);
		}
		#end

		var leftVolume = __getVolume() * __getLeftBalance();
		var rightVolume = __getVolume() * __getRightBalance();

		for (i in 0...left.length)
		{
			var index = Std.int(i * step);
			if (index >= read) break;
			left[i] += samples[index * 2] * leftVolume;
			right[i] += samples[index * 2 + 1] * rightVolume;
		}
	}

	#if (lime_openal || (js && html5))
	@:noCompletion private function __keepSampleData():Void
	{
		var data = __createSampleData();
		data.writeBytes(__sampleDataEvent.data);
		__playingData.push(data);
	}

	// Reads from sample `offset` of the kept buffers, one after the other
	@:noCompletion private function __readPlayingData(offset:Int, count:Int, output:Array<Float>):Int
	{
		var read = 0;

		for (data in __playingData)
		{
			var length = data.length >> 3;

			if (offset >= length)
			{
				offset -= length;
				continue;
			}

			data.position = offset << 3;

			while (read < count && offset < length)
			{
				output[read * 2] = data.readFloat();
				output[read * 2 + 1] = data.readFloat();
				read++;
				offset++;
			}

			offset = 0;
			if (read == count) break;
		}

		return read;
	}
	#end

	// The transforms of the channel and of SoundMixer as one
	@:noCompletion private function __getVolume():Float
	{
		return SoundMixer.__applySoundTransform(__soundTransform).volume;
	}

	@:noCompletion private function __getPan():Float
	{
		return SoundMixer.__applySoundTransform(__soundTransform).pan;
	}

	// What SoundTransform.pan sets leftToLeft to in Flash
	@:noCompletion private function __getLeftBalance():Float
	{
		return Math.sqrt(1 - __getPan());
	}

	// What SoundTransform.pan sets rightToRight to in Flash
	@:noCompletion private function __getRightBalance():Float
	{
		return Math.sqrt(1 + __getPan());
	}

	@:noCompletion private function __updateTransform():Void
	{
		this.soundTransform = soundTransform;
	}

	@:noCompletion private function __initAudioSource(audioSource:#if lime AudioSource #else Dynamic #end):Void
	{
		#if lime
		__audioSource = audioSource;
		if (__audioSource == null)
		{
			return;
		}

		#if (js && html5 && lime_howlerjs)
		// Lime's own only knows 3D positions
		__audioSource.__backend = new HowlerAudioSource(__audioSource);
		#end

		__audioSource.onComplete.add(audioSource_onComplete);
		__isValid = true;

		// Not before, as a sound that was still loading had nothing to set them on
		__updateAudioSource();
		__audioSource.play();
		__checkEnd();
		#end
	}

	// Lime tells of the end of a sound, but not on native targets of one that has no time left when it is started or moved
	@:noCompletion private function __checkEnd():Void
	{
		#if lime_openal
		if (__isAtEnd())
		{
			// ensure that listeners can be added to the SoundChannel
			// before dispatching this event
			openfl.Lib.setTimeout(function():Void
			{
				if (__isValid && __isAtEnd()) audioSource_onComplete();
			}, 1);
		}
		#end
	}

	#if lime_openal
	@:noCompletion private function __isAtEnd():Bool
	{
		return __audioSource.__backend.completed;
	}
	#end

	#if lime
	// Gives the AudioSource the volume and the pan of the two transforms
	@:noCompletion private function __updateAudioSource():Void
	{
		var volume = __getVolume();
		var pan = __getPan();

		#if lime_openal
		// OpenAL plays a stereo sound in the middle, wherever its source is, and makes a mono one less loud on each side
		// than Flash. The OpenAL Soft of Lime 8.4 can pan both as Flash does.
		var canPan = __hasOpenALExtension("AL_SOFTX_source_panning");
		var left = __getLeftBalance();
		var right = __getRightBalance();
		var loudest = Math.max(left, right);
		// OpenAL only makes one side less loud, so the gain makes the other one louder
		if (canPan) volume *= loudest;
		#end

		__audioSource.gain = volume;

		var position = __audioSource.position;
		position.x = pan;
		position.z = -1 * Math.sqrt(1 - Math.pow(pan, 2));
		__audioSource.position = position;

		#if lime_openal
		var alSource = __audioSource.__backend.handle;
		if (alSource == null) return;

		if (__hasOpenALExtension("AL_SOFT_gain_clamp_ex"))
		{
			// Or else it cuts the gain to 1
			AudioManager.context.openal.sourcef(alSource, AL.MAX_GAIN, Math.max(1, volume));
		}

		if (canPan)
		{
			AudioManager.context.openal.sourcei(alSource, PANNING_ENABLED_SOFT, AL.TRUE);
			AudioManager.context.openal.sourcef(alSource, PAN_SOFT, (right - left) / loudest);
		}
		#end
	}
	#end

	#if lime_openal
	@:noCompletion private static function __hasOpenALExtension(name:String):Bool
	{
		var context = AudioManager.context;
		return context != null && context.openal != null && context.openal.isExtensionPresent(name);
	}
	#end

	// Get & Set Methods
	@:noCompletion private function get_position():Float
	{
		if (!__isValid) return 0;

		#if lime_openal
		if (__alSource != null)
		{
			return (__playedSamples + __sound.__alAudioContext.getSourcei(__alSource, AL.SAMPLE_OFFSET)) / 44.1;
		}
		#end
		#if (js && html5)
		if (__processor != null)
		{
			if (__firstRun) return 0;

			// The browser fills the last buffer up with silence, which does not count
			var context = __sound.__webAudioContext;
			var position = __playedSamples / context.sampleRate + context.currentTime - __playingSince;
			return Math.max(0, Math.min(position, __givenSamples / context.sampleRate)) * 1000;
		}
		#end

		#if lime
		return __audioSource.currentTime + __audioSource.offset;
		#else
		return 0;
		#end
	}

	@:noCompletion private function set_position(value:Float):Float
	{
		if (!__isValid) return 0;

		#if lime
		__audioSource.currentTime = Std.int(value) - __audioSource.offset;
		__checkEnd();
		#end
		return value;
	}

	@:noCompletion private function get_soundTransform():SoundTransform
	{
		return __soundTransform.clone();
	}

	@:noCompletion private function set_soundTransform(value:SoundTransform):SoundTransform
	{
		if (value != null)
		{
			__soundTransform = value.clone();

			if (__isValid)
			{
				#if (lime_openal || (js && html5))
				__updateSampleDataVolume();
				#end
				#if lime
				__updateAudioSource();
				#end
			}
		}

		return value;
	}

	// Event Handlers
	@:noCompletion private function audioSource_onComplete():Void
	{
		SoundMixer.__unregisterSoundChannel(this);

		__dispose();

		#if openfl_pool_events
		var soundCompleteEvent = Event.__pool.get();
		soundCompleteEvent.type = Event.SOUND_COMPLETE;
		#else
		var soundCompleteEvent = new Event(Event.SOUND_COMPLETE);
		#end

		dispatchEvent(soundCompleteEvent);

		#if openfl_pool_events
		Event.__pool.release(soundCompleteEvent);
		#end
	}

	#if (js && html5)
	/**
		Fills the buffer after the one that begins to play now.
	**/
	private function onSample(event:AudioProcessingEvent):Void
	{
		// The last samples have been heard
		if (__isLastBuffer)
		{
			__completeSampleData();
			return;
		}

		// The samples that begin to play now are the last ones given, but silence comes before the first ones
		var playedSamples = __firstRun ? -__processor.bufferSize : __givenSamples - (__playingData[0].length >> 3);
		var hasSampleData = __firstRun || (!__hasEnded && __requestSamples());
		__firstRun = false;

		if (!__isValid) return;

		__playedSamples = playedSamples;
		__playingSince = __sound.__webAudioContext.currentTime;

		if (hasSampleData)
		{
			__sampleDataEvent.getSamples(event);
			__playingData = [];
			__keepSampleData();
		}
		else
		{
			__isLastBuffer = true;
		}
	}
	#end

	#if lime_openal
	private function watchBuffers(i:Int):Void
	{
		var alAudioContext = __sound.__alAudioContext;
		var bufferState = alAudioContext.getSourcei(__alSource, AL.BUFFERS_PROCESSED);
		if (bufferState == 0) return;

		var emptyBuffers = alAudioContext.sourceUnqueueBuffers(__alSource, bufferState);
		for (data in __playingData.splice(0, bufferState))
		{
			__playedSamples += data.length >> 3;
		}

		__fillBuffers(emptyBuffers);

		if (!__isValid) return;

		if (__playingData.length == 0)
		{
			__completeSampleData();
		}
		else if (alAudioContext.getSourcei(__alSource, AL.SOURCE_STATE) != AL.PLAYING)
		{
			alAudioContext.sourcePlay(__alSource);
		}
	}
	#end
}
#else
typedef SoundChannel = flash.media.SoundChannel;
#end

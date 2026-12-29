package;

import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.errors.TypeError;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;
#if !flash
import openfl.events.SampleDataEvent;
import openfl.media.AudioPlaybackMode;
import openfl.media.Sound;
import openfl.media.SoundChannel;
#if ((lime >= "8.4.0") && !js)
import lime.media.OpenALAudioContext;
#end
#if (lime >= "8.4.0")
import haxe.io.Bytes;
import lime.media.AudioBuffer;
import lime.media.AudioManager;
import lime.utils.UInt8Array;
#end
#end

/**
	Expected values are what Adobe AIR 32 gives, except where a test says
	otherwise.
**/
@:access(lime.media.AudioBuffer)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundMixer)
class SoundMixerTest extends Test
{
	#if !flash
	public function teardown()
	{
		SoundMixer.stopAll();
		SoundMixer.soundTransform = new SoundTransform();
		SoundMixer.audioPlaybackMode = AudioPlaybackMode.MEDIA;
		// For each test to make its own
		SoundMixer.__cosines = null;
	}
	#end

	private function errorOf(type:Class<Dynamic>, call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (error:Dynamic)
		{
			Assert.isOfType(error, type);
			return (error : openfl.errors.Error).errorID;
		}
		Assert.fail("no error");
		return 0;
	}

	public function test_bufferTime()
	{
		Assert.equals(5, SoundMixer.bufferTime);
		SoundMixer.bufferTime = 2;
		Assert.equals(2, SoundMixer.bufferTime);
		SoundMixer.bufferTime = 5;
	}

	public function test_areSoundsInaccessible()
	{
		Assert.isFalse(SoundMixer.areSoundsInaccessible());
	}

	#if (air || !flash)
	public function test_useSpeakerphoneForVoice()
	{
		Assert.isFalse(SoundMixer.useSpeakerphoneForVoice);
		SoundMixer.useSpeakerphoneForVoice = true;
		Assert.isTrue(SoundMixer.useSpeakerphoneForVoice);
		SoundMixer.useSpeakerphoneForVoice = false;
	}

	public function test_audioPlaybackMode()
	{
		Assert.equals("media", (SoundMixer.audioPlaybackMode : String));
		for (mode in ["ambient", "voice", "media"])
		{
			SoundMixer.audioPlaybackMode = mode;
			Assert.equals(mode, (SoundMixer.audioPlaybackMode : String));
		}
		Assert.equals(2007, errorOf(TypeError, function() SoundMixer.audioPlaybackMode = null));
		#if (flash || openfljs)
		// Elsewhere a string that is no mode is null
		Assert.equals(2004, errorOf(ArgumentError, function() SoundMixer.audioPlaybackMode = "loud"));
		#else
		Assert.equals(2004, errorOf(ArgumentError, function() SoundMixer.audioPlaybackMode = cast 3));
		#end
		Assert.equals("media", (SoundMixer.audioPlaybackMode : String));
	}
	#end

	#if (!flash && lime >= "8.4.0")
	public function test_audioPlaybackModeInLime()
	{
		SoundMixer.audioPlaybackMode = AudioPlaybackMode.AMBIENT;
		Assert.equals("ambient", (AudioManager.playbackMode : String));
		SoundMixer.audioPlaybackMode = AudioPlaybackMode.VOICE;
		Assert.equals("media", (AudioManager.playbackMode : String));
		SoundMixer.audioPlaybackMode = AudioPlaybackMode.AMBIENT;
		SoundMixer.audioPlaybackMode = AudioPlaybackMode.MEDIA;
		Assert.equals("media", (AudioManager.playbackMode : String));
	}
	#end

	public function test_computeSpectrumErrors()
	{
		Assert.equals(2007, errorOf(TypeError, function() SoundMixer.computeSpectrum(null)));
		var output = new ByteArray();
		output.writeInt(1);
		Assert.equals(2027, errorOf(RangeError, function() SoundMixer.computeSpectrum(output, false, -1)));
		Assert.equals(4, output.length);
	}

	public function test_computeSpectrumWithoutSound()
	{
		for (transformed in [false, true])
		{
			var output = new ByteArray();
			output.endian = Endian.LITTLE_ENDIAN;
			for (i in 0...1000)
				output.writeInt(-1);
			SoundMixer.computeSpectrum(output, transformed);
			Assert.equals(2048, output.length);
			Assert.equals(0, output.position);
			Assert.equals(Endian.LITTLE_ENDIAN, output.endian);
			var bits = 0;
			while (output.bytesAvailable > 0)
				bits |= output.readInt();
			Assert.equals(0, bits);
		}
	}

	#if !flash
	// The values for one side in hundredths, as Flash Player's tests round them
	private function valuesOf(level:Float, transformed:Bool, stretchFactor:Int):Array<Int>
	{
		var output = new ByteArray();
		var left = [for (i in 0...512) level];
		var right = [for (i in 0...512) -level];
		SoundMixer.__writeSpectrum(output, left, right, transformed, stretchFactor);
		Assert.equals(2048, output.length);
		Assert.equals(0, output.position);
		var values = [for (i in 0...256) Math.round(output.readFloat() * 100)];
		var others = [for (i in 0...256) Math.round(output.readFloat() * 100)];
		// Two opposite waves hold the same frequencies
		Assert.same(values, transformed ? others : [for (value in others) -value]);
		return values;
	}

	private function padded(values:Array<Int>):Array<Int>
	{
		return values.concat([for (i in 0...256 - values.length) 0]);
	}

	/**
		What Flash Player gives for a sound that stays at one level, from
		Ruffle's `audio_computespectrum` test. AIR plays nothing on a machine
		without an audio device, so these are not run there.
	**/
	public function test_computeSpectrumFrequencies()
	{
		Assert.same(padded([69]), valuesOf(0.031, true, 0));
		var quiet = [69, 58, 0, 30, 0, 18, 0, 9, 0, 3];
		Assert.same(padded(quiet), valuesOf(0.031, true, 1));
		Assert.same(padded(quiet), valuesOf(0.031, true, 2));
		Assert.same(padded([69, 69, 58, 58, 0, 0, 30, 30, 0, 0, 18, 18, 0, 0, 9, 9, 0, 0, 3, 3]), valuesOf(0.031, true, 3));

		Assert.same(padded([104]), valuesOf(0.125, true, 0));
		var louder = [
			104, 93, 0, 65, 0, 53, 0, 44, 0, 38, 0, 32, 0, 29, 0, 24, 0, 22, 0, 18, 0, 17, 0, 13, 0, 13, 0, 9, 0, 10, 0, 6, 0, 6, 0, 2, 0, 4, 0, 0, 0, 1
		];
		Assert.same(padded(louder), valuesOf(-0.125, true, 1));
	}

	public function test_computeSpectrumTone()
	{
		// Eight waves in the 512 samples lie at the 32nd of 2048 points. AIR could not be asked, so this is the
		// definition: half of the samples add up there, and a quarter of the logarithm of that is given.
		var samples = [for (i in 0...512) 0.5 * Math.cos(2 * Math.PI * i * 8 / 512)];
		var output = new ByteArray();
		SoundMixer.__writeSpectrum(output, samples, [for (i in 0...512) 0.0], true, 1);
		output.position = 32 * 4;
		Assert.floatEquals(Math.log(128) / 4, output.readFloat(), 0.00001);
		output.position = 0;
		var highest = 0, value = 0.0;
		for (i in 0...256)
		{
			var next = output.readFloat();
			if (next > value)
			{
				value = next;
				highest = i;
			}
		}
		Assert.equals(32, highest);
		for (i in 0...256)
			if (output.readFloat() != 0) Assert.fail("the other side is silent");

		SoundMixer.__writeSpectrum(output, samples, samples, true, 0);
		output.position = 16 * 4;
		Assert.floatEquals(Math.log(128) / 4, output.readFloat(), 0.00001);
	}

	public function test_computeSpectrumWave()
	{
		var samples = [for (i in 0...512) i / 1000];
		function values(stretchFactor:Int):Array<Int>
		{
			var output = new ByteArray();
			SoundMixer.__writeSpectrum(output, samples, samples, false, stretchFactor);
			return [for (i in 0...256) Math.round(output.readFloat() * 1000)];
		}
		Assert.same([for (i in 0...256) i * 2], values(0));
		Assert.same([for (i in 0...256) i], values(1));
		Assert.same([for (i in 0...256) i], values(2));
		Assert.same([for (i in 0...256) i >> 1], values(3));

		// Never past full volume
		Assert.same([for (i in 0...256) 100], valuesOf(1.5, false, 0));
		Assert.same([for (i in 0...256) -100], valuesOf(-1.5, false, 0));
		Assert.same(valuesOf(1, true, 1), valuesOf(9, true, 1));
	}

	#if ((lime >= "8.4.0") && !js)
	private function sound(rate:Int, count:Int, left:Int->Int, right:Int->Int):Sound
	{
		var bytes = Bytes.alloc(count * 4);
		for (i in 0...count)
		{
			bytes.setUInt16(i * 4, left(i) & 0xFFFF);
			bytes.setUInt16(i * 4 + 2, right(i) & 0xFFFF);
		}
		var buffer = new AudioBuffer();
		buffer.sampleRate = rate;
		buffer.channels = 2;
		buffer.bitsPerSample = 16;
		buffer.data = UInt8Array.fromBytes(bytes);
		return Sound.fromAudioBuffer(buffer);
	}

	public function test_maximumOfChannels()
	{
		var maximum = #if openfl_max_sound_channels Std.parseInt(haxe.macro.Compiler.getDefine("openfl_max_sound_channels")) #else 32 #end;
		var silence = sound(44100, 200, function(i) return 0, function(i) return 0);
		var channels = SoundMixer.__soundChannels;

		// All but one of the channels are taken
		SoundMixer.__soundChannels = [for (i in 0...maximum - 1) null];
		var last = silence.play();
		var over = silence.play();
		if (last != null) last.stop();
		var again = silence.play();
		if (again != null) again.stop();
		SoundMixer.__soundChannels = channels;

		Assert.notNull(last);
		Assert.isNull(over);
		Assert.notNull(again);
	}

	private function wave():{left:Array<Int>, right:Array<Int>}
	{
		var output = new ByteArray();
		SoundMixer.computeSpectrum(output, false, 1);
		var left = [for (i in 0...256) Math.round(output.readFloat() * 32768)];
		return {left: left, right: [for (i in 0...256) Math.round(output.readFloat() * 32768)]};
	}

	/**
		No audio device opens in these tests, so a channel stays where it
		started.
	**/
	public function test_computeSpectrumOfChannels()
	{
		if (AudioManager.context != null)
		{
			Assert.pass();
			return;
		}

		var ramp = sound(44100, 44100, function(i) return i & 0x3FFF, function(i) return -(i & 0x3FFF));
		var channel = ramp.play(0);
		Assert.same([for (i in 0...256) i], wave().left);
		Assert.same([for (i in 0...256) -i], wave().right);
		channel.stop();
		Assert.same([for (i in 0...256) 0], wave().left);

		// From where it plays, and with the other sounds that do
		channel = ramp.play(100);
		Assert.same([for (i in 0...256) 4410 + i], wave().left);
		var other = sound(44100, 200, function(i) return 1000, function(i) return 0).play();
		Assert.same([for (i in 0...256) 4410 + i + (i < 200 ? 1000 : 0)], wave().left);
		Assert.same([for (i in 0...256) -4410 - i], wave().right);
		channel.stop();
		Assert.same([for (i in 0...256) i < 200 ? 1000 : 0], wave().left);
		other.stop();
	}

	public function test_computeSpectrumVolume()
	{
		if (AudioManager.context != null)
		{
			Assert.pass();
			return;
		}

		var level = sound(44100, 44100, function(i) return 10000, function(i) return 8000);
		var channel = level.play(0, 0, new SoundTransform(0.5));
		Assert.equals(5000, wave().left[0]);
		Assert.equals(4000, wave().right[0]);
		SoundMixer.soundTransform = new SoundTransform(0.5);
		Assert.equals(2500, wave().left[255]);
		Assert.equals(2000, wave().right[255]);
		SoundMixer.soundTransform = new SoundTransform(0);
		Assert.equals(0, wave().left[0]);
		SoundMixer.soundTransform = new SoundTransform();

		// AIR's leftToLeft and rightToRight for a pan of 0.25
		channel.soundTransform = new SoundTransform(1, 0.25);
		Assert.equals(8660, wave().left[0]);
		Assert.equals(8944, wave().right[0]);
		channel.soundTransform = new SoundTransform(1, 1);
		Assert.equals(0, wave().left[0]);
		SoundMixer.soundTransform = new SoundTransform(1, 0.5);
		Assert.equals(0, wave().left[0]);
		Assert.equals(13856, wave().right[0]);
		channel.soundTransform = new SoundTransform(1, -1);
		SoundMixer.soundTransform = new SoundTransform(1, -0.5);
		Assert.equals(17321, wave().left[0]);
		Assert.equals(0, wave().right[0]);
		SoundMixer.soundTransform = new SoundTransform(1, 1);
		Assert.equals(0, wave().left[0]);
		Assert.equals(0, wave().right[0]);
	}

	public function test_computeSpectrumRate()
	{
		if (AudioManager.context != null)
		{
			Assert.pass();
			return;
		}

		sound(22050, 22050, function(i) return i & 0x3FFF, function(i) return 0).play(100);
		Assert.same([for (i in 0...256) 2205 + (i >> 1)], wave().left);
		SoundMixer.stopAll();
		sound(88200, 88200, function(i) return i & 0x3FFF, function(i) return 0).play(100);
		Assert.same([for (i in 0...256) 8820 + i * 2], wave().left);
	}

	public function test_dataOfListeners()
	{
		// the event has no data of its own, and a listener may take away what it is given
		var sound = new Sound();
		var channel = new SoundChannel(sound);
		var count = 2048;
		var log = [];
		var own = SoundChannel.__createSampleData();
		for (i in 0...10)
			own.writeFloat(0.25);
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			log.push(event.position + " " + event.data.length + " " + event.data.endian);
			for (i in 0...count * 2)
				event.data.writeFloat(0.5);
			if (count == 1) event.data = null;
			if (count == 3) event.data = own;
		});
		Assert.isTrue(channel.__requestSamples());
		Assert.isFalse(channel.__hasEnded);
		count = 1;
		Assert.isFalse(channel.__requestSamples());
		Assert.isTrue(channel.__hasEnded);
		// or put data of its own in its place
		count = 3;
		Assert.isTrue(channel.__requestSamples());
		Assert.isTrue(channel.__sampleDataEvent.data == own);
		count = 2;
		Assert.isTrue(channel.__requestSamples());
		Assert.equals(40, own.length);
		Assert.equals("0 0 littleEndian, 2048 0 littleEndian, 2048 0 littleEndian, 2053 0 littleEndian", log.join(", "));
	}

	/**
		The samples that sampleData listeners gave, of which a channel keeps
		those that play. The numbers are the samples themselves.
	**/
	public function test_samplesOfListeners()
	{
		var channel = new SoundChannel(new Sound());
		for (first in [1, 11])
		{
			var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 0, SoundChannel.__createSampleData());
			for (i in 0...4)
			{
				event.data.writeFloat(first + i);
				event.data.writeFloat(-first - i);
			}
			channel.__sampleDataEvent = event;
			channel.__keepSampleData();
		}

		function read(offset:Int, count:Int):String
		{
			var output:Array<Float> = [];
			var number = channel.__readPlayingData(offset, count, output);
			Assert.equals(number * 2, output.length);
			for (i in 0...number)
				Assert.equals(-output[i * 2], output[i * 2 + 1]);
			return [for (i in 0...number) output[i * 2]].join(" ");
		}

		Assert.equals("1 2 3", read(0, 3));
		Assert.equals("1 2 3 4", read(0, 4));
		Assert.equals("3 4 11 12", read(2, 4));
		Assert.equals("11 12", read(4, 2));
		Assert.equals("13 14", read(6, 5));
		Assert.equals("", read(8, 5));
		Assert.equals("", read(100, 5));
		Assert.equals("1 2 3 4 11 12 13 14", read(0, 100));
	}

	/**
		What `computeSpectrum()` takes from them, with a stand-in for the
		audio device.
	**/
	public function test_computeSpectrumOfListeners()
	{
		var sound = new Sound();
		var context = Type.createEmptyInstance(FakeAudioContext);
		context.offset = 3;
		sound.__alAudioContext = context;
		var channel = new SoundChannel(sound, null, new SoundTransform(0.5));
		channel.__alSource = cast 1;
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 0, SoundChannel.__createSampleData());
		for (i in 0...2048)
		{
			event.data.writeFloat(i * 2 / 32768);
			event.data.writeFloat(-i / 32768);
		}
		channel.__sampleDataEvent = event;
		channel.__keepSampleData();

		Assert.same([for (i in 0...256) i + 3], wave().left);
		SoundMixer.soundTransform = new SoundTransform(2);
		Assert.same([for (i in 0...256) -i - 3], wave().right);
		channel.__alSource = null;
		SoundMixer.stopAll();
	}
	#end

	#if ((lime >= "8.4.0") && (js || lime_cffi))
	/**
		A sound of a second that goes from silence to its loudest, played with
		the sound off, or not at all where there is no audio device.
	**/
	@:timeout(15000)
	public function test_computeSpectrumPlaying(async:Async)
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...44100)
			bytes.writeFloat(i / 44100);
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, 44100, "float", false);
		Assert.equals(1000, sound.length);
		#if js
		// Howler makes its context with the first sound, and a sound that is played before the context runs and the
		// sound is decoded never starts
		untyped Howler.ctx.resume();
		waitFor(function() return untyped Howler.state == "running" && sound.__buffer.__srcHowl.state() == "loaded",
			function() playingSound(sound, async));
		#else
		playingSound(sound, async);
		#end
	}

	#if js
	// Goes on once something is so, or after 5 seconds, for the test to say what is wrong
	private function waitFor(isReady:Void->Bool, goOn:Void->Void, tries:Int = 100):Void
	{
		if (isReady() || tries == 0) goOn();
		else haxe.Timer.delay(function() waitFor(isReady, goOn, tries - 1), 50);
	}
	#end

	#if js
	/**
		What `computeSpectrum()` takes from the samples of sampleData listeners
		in a browser, by the clock of its audio context.
	**/
	public function test_computeSpectrumOfListenersByClock()
	{
		var sound = new Sound();
		sound.__webAudioContext = cast {currentTime: 10 + 3.5 / 48000, sampleRate: 48000};
		var channel = new SoundChannel(sound);
		channel.__playingSince = 10;
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 0, SoundChannel.__createSampleData());
		for (i in 0...2048)
		{
			event.data.writeFloat(i / 32768);
			event.data.writeFloat(0);
		}
		channel.__sampleDataEvent = event;

		function first():Array<Int>
		{
			var output = new ByteArray();
			SoundMixer.computeSpectrum(output, false, 1);
			return [for (i in 0...4) Math.round(output.readFloat() * 32768)];
		}

		channel.__processor = cast {disconnect: function() {}};
		Assert.same([0, 0, 0, 0], first());
		channel.__keepSampleData();
		Assert.same([3, 4, 5, 6], first());
		channel.__processor = null;
		Assert.same([0, 0, 0, 0], first());
		channel.stop();
	}

	/**
		The browser makes a copy at the rate of its audio device, while the
		sound keeps the samples and the rate it was given.
	**/
	@:timeout(15000)
	public function test_rateOfSamples(async:Async)
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...1000)
			bytes.writeFloat(i / 1000);
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, 1000, "float", false, 22050);
		sound.play(0, 0, new SoundTransform(0)).stop();
		waitFor(function() return sound.__buffer.__srcHowl.state() == "loaded", function()
		{
			Assert.equals("loaded", sound.__buffer.__srcHowl.state());
			Assert.equals(22050, sound.__getFrameRate());
			var output:Array<Float> = [];
			Assert.equals(2, sound.__readFrames(998, 5, output));
			Assert.floatEquals(0.999, output[2], 0.0001);
			async.done();
		});
	}
	#end

	private function playingSound(sound:Sound, async:Async):Void
	{
		var channel = sound.play();
		haxe.Timer.delay(function()
		{
			var output = new ByteArray();
			SoundMixer.computeSpectrum(output, false, 1);
			// Where a sound is and what is read of it are as far along
			var at = channel.position / 1000;
			var first = output.readFloat();
			Assert.isTrue(Math.abs(first - at) < 0.06, first + " at " + at);
			output.position = 255 * 4;
			Assert.floatEquals(first + 255 / 44100, output.readFloat(), 0.0001);
			#if js
			Assert.isTrue(at > 0, "it does not play");
			#end
			channel.stop();
			async.done();
		}, 300);
	}
	#end
	#end

	public function test_soundTransform_keepsLevels()
	{
		var transform = new SoundTransform(0.5);
		transform.leftToLeft = 0.75;
		transform.leftToRight = 0.25;
		transform.rightToRight = 0.5;
		transform.rightToLeft = 1;
		SoundMixer.soundTransform = transform;
		transform.leftToLeft = 0;
		var given = SoundMixer.soundTransform;
		SoundMixer.soundTransform = new SoundTransform();
		Assert.same([0.5, 0, 0.75, 0.25, 0.5, 1],
			[given.volume, given.pan, given.leftToLeft, given.leftToRight, given.rightToRight, given.rightToLeft]);
	}

	public function test_soundTransform_null()
	{
		try
		{
			SoundMixer.soundTransform = null;
			Assert.fail("no error");
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
		}
		Assert.equals(1, SoundMixer.soundTransform.volume);
	}
}

#if ((lime >= "8.4.0") && !js && !flash)
private class FakeAudioContext extends OpenALAudioContext
{
	public var offset:Int;

	public override function getSourcei(source:lime.media.openal.ALSource, param:Int):Dynamic
	{
		return param == lime.media.openal.AL.SAMPLE_OFFSET ? offset : 0;
	}
}
#end

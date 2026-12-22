package;

import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.ActivityEvent;
import openfl.events.SampleDataEvent;
import openfl.media.Microphone;
import openfl.media.MicrophoneEnhancedMode;
import openfl.media.MicrophoneEnhancedOptions;
import openfl.media.SoundCodec;
import openfl.media.SoundTransform;
import utest.Assert;
import utest.Test;
#if (lime >= "8.4.0" && !flash)
import haxe.io.Bytes;
import lime.media.AudioInput;
#end

/**
	What Adobe AIR 32 gives without a microphone, and what the ActionScript
	3.0 reference says of one that is connected. No test opens a microphone:
	those that hear something put the samples into the object.
**/
@:access(openfl.media.Microphone)
class MicrophoneTest extends Test
{
	public function test_isSupported()
	{
		#if (flash || (lime >= "8.4.0" && lime_cffi))
		Assert.isTrue(Microphone.isSupported);
		#elseif !(lime >= "8.4.0")
		Assert.isFalse(Microphone.isSupported);
		#else
		Assert.notNull(Microphone.isSupported);
		#end
	}

	// Without a sound device, AIR sometimes ends when it is asked for microphones and for SoundMixer in one run. The
	// define keeps this out of the run of all the tests, for which Lime makes an older SWF.
	#if (!flash || flash32)
	public function test_getMicrophone()
	{
		var count = Microphone.names.length;
		Assert.isNull(Microphone.getMicrophone(count));
		Assert.isNull(Microphone.getMicrophone(count + 5));
		Assert.isNull(Microphone.getEnhancedMicrophone(count));

		var microphone = Microphone.getMicrophone();
		if (count == 0)
		{
			Assert.isNull(microphone);
			Assert.isNull(Microphone.getEnhancedMicrophone());
		}
		else if (microphone != null)
		{
			Assert.equals(microphone.name, Microphone.names[microphone.index]);
			Assert.isTrue(microphone == Microphone.getMicrophone(microphone.index));
			Assert.equals(-1, microphone.activityLevel);
		}
	}

	#end

	#if !flash
	private function errorOf(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (error:TypeError)
		{
			return error.errorID;
		}
		return 0;
	}

	public function test_nullErrors()
	{
		// AIR makes one that hears nothing and gives these errors, but ends the application when getMicrophone() was
		// called before
		var microphone = new Microphone();
		Assert.equals(2007, errorOf(function() microphone.codec = null));
		Assert.equals(2007, errorOf(function() microphone.soundTransform = null));
		microphone.enhancedOptions = null;
		microphone.enhancedOptions = new MicrophoneEnhancedOptions();
		Assert.isNull(microphone.enhancedOptions);
		Assert.isNull(microphone.name);
	}

	public function test_defaults()
	{
		var microphone = new Microphone();
		Assert.equals(-1, microphone.activityLevel);
		Assert.equals("NellyMoser", (microphone.codec : String));
		Assert.isFalse(microphone.enableVAD);
		Assert.equals(6, microphone.encodeQuality);
		Assert.equals(2, microphone.framesPerPacket);
		Assert.equals(50, microphone.gain);
		Assert.equals(-30, microphone.noiseSuppressionLevel);
		Assert.equals(8, microphone.rate);
		Assert.equals(10, microphone.silenceLevel);
		Assert.equals(2000, microphone.silenceTimeout);
		Assert.equals(1, microphone.soundTransform.volume);
		Assert.isFalse(microphone.useEchoSuppression);
	}

	public function test_codec()
	{
		var microphone = new Microphone();
		for (codec in ["Speex", "pcma", "pcmu", "NellyMoser"])
		{
			microphone.codec = codec;
			Assert.equals(codec, (microphone.codec : String));
		}
	}

	public function test_limits()
	{
		var microphone = new Microphone();
		for (values in [[0, 0], [10, 10], [11, 10], [-1, 0], [5, 5]])
		{
			microphone.encodeQuality = values[0];
			Assert.equals(values[1], microphone.encodeQuality);
		}
		for (values in ([[0, 0], [100, 100], [100.5, 100], [-1, 0], [33.5, 33.5], [Math.NaN, 0]] : Array<Array<Float>>))
		{
			microphone.gain = values[0];
			Assert.equals(values[1], microphone.gain);
		}
		for (values in [[1, 1], [0, 1], [-3, 1], [7, 7]])
		{
			microphone.framesPerPacket = values[0];
			Assert.equals(values[1], microphone.framesPerPacket);
		}
		for (values in [[0, 0], [1, 0], [-1, -1], [-100, -100]])
		{
			microphone.noiseSuppressionLevel = values[0];
			Assert.equals(values[1], microphone.noiseSuppressionLevel);
		}
	}

	public function test_rate()
	{
		var microphone = new Microphone();
		for (rate in [5, 8, 11, 16, 22, 44])
		{
			microphone.rate = rate;
			Assert.equals(rate, microphone.rate);
		}
		for (values in [[0, 5], [6, 8], [9, 11], [12, 16], [17, 22], [23, 44], [45, 44], [96, 44], [-1, 5]])
		{
			microphone.rate = values[0];
			Assert.equals(values[1], microphone.rate);
		}
	}

	public function test_setSilenceLevel()
	{
		var microphone = new Microphone();
		function set(level:Float, timeout:Int):String
		{
			microphone.setSilenceLevel(level, timeout);
			return microphone.silenceLevel + " " + microphone.silenceTimeout;
		}
		Assert.equals("20 1000", set(20, 1000));
		Assert.equals("0 0", set(0, 0));
		Assert.equals("100 5", set(100, 5));
		Assert.equals("100 7", set(101, 7));
		Assert.equals("0 7", set(-1, -1));
		Assert.equals("0 7", set(Math.NaN, -5));
		microphone.setSilenceLevel(5.5);
		Assert.equals("5.5 7", microphone.silenceLevel + " " + microphone.silenceTimeout);
	}

	public function test_setUseEchoSuppression()
	{
		var microphone = new Microphone();
		microphone.setUseEchoSuppression(true);
		Assert.isTrue(microphone.useEchoSuppression);
		microphone.setUseEchoSuppression(false);
		Assert.isFalse(microphone.useEchoSuppression);
	}

	public function test_soundTransform()
	{
		var microphone = new Microphone();
		var transform = new SoundTransform(0.5, -0.25);
		microphone.soundTransform = transform;
		transform.volume = 0.1;
		Assert.equals(0.5, microphone.soundTransform.volume);
		Assert.equals(-0.25, microphone.soundTransform.pan);
		microphone.soundTransform.volume = 0.2;
		Assert.equals(0.5, microphone.soundTransform.volume);
	}
	#end

	#if (lime >= "8.4.0" && !flash)
	private var events:Array<String>;

	private function listen(microphone:Microphone):Void
	{
		events = [];
		microphone.addEventListener(ActivityEvent.ACTIVITY, function(event:ActivityEvent) events.push("activating " + event.activating));
		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			var samples = [];
			Assert.equals(0, event.data.position);
			while (event.data.bytesAvailable > 0)
				samples.push(Math.round(event.data.readFloat() * 1000));
			events.push("samples " + event.position + " " + (samples.length > 4 ? samples.length + " of " + samples[0] : samples.join(" ")));
		});
	}

	private function hear(microphone:Microphone, samples:Array<Int>):String
	{
		var bytes = Bytes.alloc(samples.length * 2);
		for (i in 0...samples.length)
			bytes.setUInt16(i * 2, samples[i] & 0xFFFF);
		events = [];
		microphone.__addSamples(bytes, samples.length);
		return events.join(", ");
	}

	private function level(value:Int, count:Int):Array<Int>
	{
		return [for (i in 0...count) value];
	}

	public function test_sampleData()
	{
		var microphone = new Microphone();
		listen(microphone);
		Assert.equals("activating true, samples 0 500 -500 1000 0", hear(microphone, [16384, -16384, 32767, 0]));
		Assert.floatEquals(100, microphone.activityLevel, 0.01);
		Assert.equals("samples 4 250 -1000", hear(microphone, [8192, -32768]));
		Assert.equals(100, microphone.activityLevel);
		Assert.equals("samples 6 250", hear(microphone, [8192]));
		Assert.equals(25, microphone.activityLevel);
		Assert.isNull(microphone.__input, "a microphone is open");
	}

	public function test_gain()
	{
		var microphone = new Microphone();
		listen(microphone);
		microphone.gain = 100;
		Assert.equals("activating true, samples 0 500 -500 1000 -1000", hear(microphone, [8192, -8192, 20000, -20000]));
		Assert.equals(100, microphone.activityLevel);
		microphone.gain = 25;
		Assert.equals("samples 4 125", hear(microphone, [8192]));
		Assert.equals(12.5, microphone.activityLevel);
		microphone.gain = 0;
		Assert.equals("samples 5 0", hear(microphone, [8192]));
		Assert.equals(0, microphone.activityLevel);
	}

	public function test_silence()
	{
		var microphone = new Microphone();
		listen(microphone);
		// 10 of 100 is the level at first: 3276.8 of 32768
		Assert.equals("", hear(microphone, level(3276, 100)));
		Assert.floatEquals(9.997, microphone.activityLevel, 0.001);
		Assert.equals("activating true, samples 0 100 of 100", hear(microphone, level(3277, 100)));

		// Two seconds at 8000 samples a second
		Assert.equals("samples 100 8000 of 0", hear(microphone, level(0, 8000)));
		Assert.equals("samples 8100 7999 of 0", hear(microphone, level(0, 7999)));
		Assert.equals("activating false", hear(microphone, level(0, 1)));
		Assert.equals("", hear(microphone, level(0, 8000)));
		Assert.equals("activating true, samples 16099 1000", hear(microphone, [32767]));

		// Sound begins the time again
		hear(microphone, level(0, 15999));
		hear(microphone, level(9999, 1));
		Assert.equals("samples 32100 8000 of 0", hear(microphone, level(0, 8000)));

		// The rate and the time count
		microphone.rate = 44;
		microphone.setSilenceLevel(10, 1000);
		hear(microphone, level(9999, 1));
		Assert.equals("samples 40101 44099 of 0", hear(microphone, level(0, 44099)));
		Assert.equals("activating false", hear(microphone, level(0, 1)));
	}

	public function test_silenceLevelEnds()
	{
		var microphone = new Microphone();
		listen(microphone);
		// 0 lets silence through, and 100 not even the loudest
		microphone.setSilenceLevel(0, 0);
		Assert.equals("activating true, samples 0 0", hear(microphone, [0]));
		Assert.equals("samples 1 0", hear(microphone, [0]));
		microphone.setSilenceLevel(100);
		Assert.equals("activating false", hear(microphone, [-32768]));
		Assert.equals("", hear(microphone, [-32768]));
		Assert.equals(100, microphone.activityLevel);
	}

	public function test_loopBack()
	{
		var microphone = new Microphone();
		microphone.rate = 22;
		microphone.setSilenceLevel(0);
		microphone.__loopBack = true;
		hear(microphone, [for (i in 0...100) i * 100]);

		function played():Array<Int>
		{
			var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA);
			microphone.loopBack_onSampleData(event);
			Assert.equals(2048 * 8, event.data.length);
			event.data.position = 0;
			return [
				for (i in 0...4096)
					Math.round(event.data.readFloat() * 32768)
			];
		}

		// 22050 samples a second as 44100 on both sides, then silence
		var samples = played();
		Assert.same([0, 0, 0, 0, 100, 100, 100, 100, 200, 200], samples.slice(0, 10));
		Assert.same([9900, 9900, 9900, 9900, 0, 0], samples.slice(396, 402));
		Assert.same([0], [for (i in 400...4096) if (samples[i] != 0 || i == 400) samples[i]]);

		// Carries on from there
		hear(microphone, [500, 600]);
		Assert.same([500, 500, 500, 500, 600, 600, 600, 600, 0], played().slice(0, 9));

		// More than a quarter of a second of sound is too late: 5512 samples are left
		hear(microphone, [for (i in 0...6000) i]);
		Assert.same([488, 488, 488, 488, 489, 489], played().slice(0, 6));
		Assert.same([1512, 1512, 1512, 1512, 1513], played().slice(0, 5));
	}

	public function test_getMicrophoneOfDevices()
	{
		// Only the settings of what is connected can be asked here
		for (device in AudioInput.devices)
			Assert.isTrue(Microphone.names.indexOf(device.name) >= 0);
		Assert.equals(AudioInput.devices.length, Microphone.names.length);
	}
	#end

	public function test_MicrophoneEnhancedOptions()
	{
		var options = new MicrophoneEnhancedOptions();
		Assert.isFalse(options.autoGain);
		Assert.equals(128, options.echoPath);
		Assert.equals(-1, options.isVoiceDetected);
		Assert.equals("fullDuplex", (options.mode : String));
		Assert.isTrue(options.nonLinearProcessing);

		#if !flash
		// AIR has none on Windows, and leaves it false
		options.autoGain = true;
		Assert.isTrue(options.autoGain);
		#end

		for (values in [[256, 256], [0, 256], [128, 128], [127, 128], [129, 128], [512, 128], [-1, 128], [255, 128], [257, 128]])
		{
			options.echoPath = values[0];
			Assert.equals(values[1], options.echoPath);
		}

		for (value in [1, 0, 5, -1])
		{
			options.isVoiceDetected = value;
			Assert.equals(value, options.isVoiceDetected);
		}

		options.nonLinearProcessing = false;
		Assert.isFalse(options.nonLinearProcessing);

		for (mode in ["halfDuplex", "headset", "off", "speakerMute", "fullDuplex"])
		{
			options.mode = mode;
			Assert.equals(mode, (options.mode : String));
		}
		options.mode = MicrophoneEnhancedMode.HEADSET;
		options.mode = null;
		Assert.equals("headset", (options.mode : String));
		options.mode = "loud";
		Assert.equals("headset", (options.mode : String));
	}

	public function test_constants()
	{
		Assert.equals("NellyMoser", (SoundCodec.NELLYMOSER : String));
		Assert.equals("pcma", (SoundCodec.PCMA : String));
		Assert.equals("pcmu", (SoundCodec.PCMU : String));
		Assert.equals("Speex", (SoundCodec.SPEEX : String));
		Assert.equals("fullDuplex", (MicrophoneEnhancedMode.FULL_DUPLEX : String));
		Assert.equals("halfDuplex", (MicrophoneEnhancedMode.HALF_DUPLEX : String));
		Assert.equals("headset", (MicrophoneEnhancedMode.HEADSET : String));
		Assert.equals("off", (MicrophoneEnhancedMode.OFF : String));
		Assert.equals("speakerMute", (MicrophoneEnhancedMode.SPEAKER_MUTE : String));
	}
}

package;

import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.ActivityEvent;
import openfl.events.SampleDataEvent;
import openfl.media.Microphone;
import openfl.media.MicrophoneEnhancedMode;
import openfl.media.MicrophoneEnhancedOptions;
import openfl.media.SoundChannel;
import openfl.media.SoundCodec;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import utest.Assert;
import utest.Test;
#if ((lime >= "8.4.0") && !flash)
import haxe.io.Bytes;
import lime.media.AudioInput;
import lime.media.AudioInputDevice;
import lime.system.PermissionStatus as LimePermissionStatus;
import openfl.events.Event;
import openfl.events.PermissionEvent;
import openfl.events.StatusEvent;
import openfl.permissions.PermissionStatus;
import openfl.Lib;
#end

/**
	What Adobe AIR 32 gives without a microphone, and what the ActionScript
	3.0 reference says of one that is connected. No test opens a microphone:
	those that hear something put the samples into the object, and those that
	begin to listen do so to a device that does not exist.
**/
@:access(lime.media.AudioInput)
@:access(openfl.media.Microphone)
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundMixer)
class MicrophoneTest extends Test
{
	public function test_isSupported()
	{
		#if (flash || ((lime >= "8.4.0") && lime_cffi))
		Assert.isTrue(Microphone.isSupported);
		#elseif !(lime >= "8.4.0")
		Assert.isFalse(Microphone.isSupported);
		#else
		Assert.notNull(Microphone.isSupported);
		#end
	}

	#if air
	public function test_permissionStatus()
	{
		Assert.equals("granted", (Microphone.permissionStatus : String));
	}
	#end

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
		Assert.floatEquals(-0.25, microphone.soundTransform.pan, 1e-12);
		microphone.soundTransform.volume = 0.2;
		Assert.equals(0.5, microphone.soundTransform.volume);
	}
	#end

	#if ((lime >= "8.4.0") && !flash)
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
			var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 0, SoundChannel.__createSampleData());
			microphone.loopBack_onSampleData(event);
			Assert.equals(2048 * 8, event.data.length);
			event.data.position = 0;
			return [
				for (i in 0...4096)
					Math.round(event.data.readFloat() * 32768)
			];
		}

		// Kept only for the speakers
		Assert.equals(100, microphone.__loopBackData.length);
		microphone.__loopBack = false;
		hear(microphone, [1, 2, 3]);
		Assert.equals(100, microphone.__loopBackData.length);
		microphone.__loopBack = true;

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

	public function test_loopBackThatWasOff()
	{
		var microphone = new Microphone();
		microphone.setLoopBack(false);
		microphone.setLoopBack(false);
		Assert.isNull(microphone.__loopBackChannel);
		Assert.isFalse(microphone.__loopBack);
	}

	public function test_eventsOfActivity()
	{
		var microphone = new Microphone();
		var count = 0;
		microphone.addEventListener(ActivityEvent.ACTIVITY, function(event:ActivityEvent)
		{
			count++;
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		});
		hear(microphone, [32767]);
		Assert.equals(1, count);
	}

	#if sys
	// A microphone that Lime cannot open
	private function absent(name:String = "a microphone for tests"):Microphone
	{
		var microphone = new Microphone();
		microphone.__device = new AudioInputDevice(name, name);
		return microphone;
	}

	public function test_opening()
	{
		var microphone = absent();
		function other(_) {}
		function listener(_) {}
		function second(_) {}
		microphone.addEventListener(ActivityEvent.ACTIVITY, other);
		Assert.isNull(microphone.__input);
		Assert.equals(-1, microphone.activityLevel);

		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		var input = microphone.__input;
		Assert.notNull(input);
		Assert.equals(8000, input.sampleRate);
		Assert.equals(1, input.channels);
		Assert.equals(16, input.bitsPerSample);
		Assert.equals(microphone.__device, input.device);
		Assert.equals(0, microphone.activityLevel);
		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, second);
		microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		Assert.isTrue(input == microphone.__input);

		// Another rate opens it again
		microphone.rate = 8;
		Assert.isTrue(input == microphone.__input);
		microphone.rate = 44;
		Assert.isFalse(input == microphone.__input);
		Assert.isTrue(input.__disposed);
		input = microphone.__input;
		Assert.equals(44100, input.sampleRate);

		microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, second);
		Assert.isNull(microphone.__input);
		Assert.isTrue(input.__disposed);
		Assert.equals(-1, microphone.activityLevel);
		microphone.rate = 8;
		Assert.isNull(microphone.__input);
	}

	public function test_openingAgain()
	{
		// It begins as a new one: silent, and at the first sample
		var microphone = absent();
		function listener(event:SampleDataEvent)
			events.push("samples " + event.position);
		microphone.addEventListener(ActivityEvent.ACTIVITY, function(event:ActivityEvent) events.push("activating " + event.activating));
		for (i in 0...2)
		{
			microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, listener);
			Assert.equals("activating true, samples 0", hear(microphone, [32767, 0]));
			Assert.equals("samples 2", hear(microphone, level(0, 9000)));
			microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		}
	}

	public function test_openingForLoopBack()
	{
		var microphone = absent();
		microphone.setLoopBack(false);
		Assert.isNull(microphone.__input);
		microphone.setLoopBack();
		var input = microphone.__input;
		var channel = microphone.__loopBackChannel;
		Assert.notNull(input);
		Assert.notNull(channel);
		microphone.setLoopBack(true);
		Assert.isTrue(input == microphone.__input);
		Assert.isTrue(channel == microphone.__loopBackChannel);

		// What was not played is not kept for the next time
		microphone.setSilenceLevel(0);
		hear(microphone, [1, 2, 3]);
		microphone.__loopBackPosition = 0.5;
		microphone.setLoopBack(false);
		Assert.isNull(microphone.__input);
		Assert.isNull(microphone.__loopBackChannel);
		Assert.isTrue(SoundMixer.__soundChannels.indexOf(channel) == -1);
		microphone.setLoopBack(true);
		Assert.equals(0, microphone.__loopBackData.length);
		Assert.equals(0, microphone.__loopBackPosition);
		microphone.setLoopBack(false);
	}

	public function test_loopBackVolume()
	{
		function transformOf(microphone:Microphone):String
		{
			var transform = microphone.__loopBackChannel.soundTransform;
			// The pan is worked out of the levels, and C++ writes the last digits of it too
			return transform.volume + " " + Math.round(transform.pan * 1e9) / 1e9;
		}

		var microphone = absent();
		microphone.soundTransform = new SoundTransform(0.5, -0.25);
		microphone.setLoopBack();
		Assert.equals("0.5 -0.25", transformOf(microphone));
		microphone.soundTransform = new SoundTransform(0.25, 1);
		Assert.equals("0.25 1", transformOf(microphone));

		// The channel turns the volume, so the samples stay as they are
		microphone.rate = 44;
		microphone.setSilenceLevel(0);
		hear(microphone, [10000]);
		var event = new SampleDataEvent(SampleDataEvent.SAMPLE_DATA, false, false, 0, SoundChannel.__createSampleData());
		microphone.loopBack_onSampleData(event);
		event.data.position = 0;
		Assert.equals(10000, Math.round(event.data.readFloat() * 32768));
		Assert.equals(10000, Math.round(event.data.readFloat() * 32768));

		microphone.setLoopBack(false);
		microphone.soundTransform = new SoundTransform(0.75);
		microphone.setLoopBack(true);
		Assert.equals("0.75 0", transformOf(microphone));
		microphone.setLoopBack(false);
	}

	public function test_loopBackWithoutChannelKeepsLittle()
	{
		// Nothing asks for the samples once the channel has ended, so a quarter of a second is all that is kept
		var microphone = absent();
		microphone.setSilenceLevel(0);
		microphone.setLoopBack(true);
		var channel = microphone.__loopBackChannel;
		SoundMixer.stopAll();
		hear(microphone, level(1, 1999));
		Assert.equals(1999, microphone.__loopBackData.length);
		hear(microphone, level(2, 1));
		Assert.equals(2000, microphone.__loopBackData.length);
		hear(microphone, level(3, 1));
		Assert.equals(2000, microphone.__loopBackData.length);
		for (i in 0...10)
			hear(microphone, level(4, 1500));
		Assert.equals(2000, microphone.__loopBackData.length);

		// It is heard again when it is asked for again
		microphone.setLoopBack(true);
		Assert.notNull(microphone.__loopBackChannel);
		Assert.isFalse(channel == microphone.__loopBackChannel);
		Assert.isTrue(SoundMixer.__soundChannels.indexOf(microphone.__loopBackChannel) != -1);
		Assert.equals(0, microphone.__loopBackData.length);
		microphone.setLoopBack(false);
		Assert.isNull(microphone.__input);
	}

	private function replaceInput(microphone:Microphone):FakeInput
	{
		var input = Type.createEmptyInstance(FakeInput);
		microphone.__input.dispose();
		microphone.__input = input;
		input.available = 0;
		input.reads = [];
		input.starts = 0;
		input.running = false;
		return input;
	}

	#if (js || neko)
	// Those of Lime's functions that a test needs in another way can't be replaced on the other targets
	public function test_allowedLater()
	{
		var allowed = LimePermissionStatus.DENIED;
		var saved = Reflect.field(AudioInput, "get_permissionStatus");
		Reflect.setField(AudioInput, "get_permissionStatus", function() return allowed);

		var microphone = absent();
		function listener(_) {}
		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		var input = replaceInput(microphone);
		var told = [];
		microphone.addEventListener(StatusEvent.STATUS, function(event:StatusEvent) told.push(event.code + " " + input.starts));

		// Lime tells of a refusal while it starts, so another start here would go on for ever
		AudioInput.onPermission.dispatch(allowed);
		allowed = LimePermissionStatus.GRANTED;
		AudioInput.onPermission.dispatch(allowed);
		Assert.same(["Microphone.Muted 0", "Microphone.Unmuted 1"], told);
		microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		AudioInput.onPermission.dispatch(allowed);
		Assert.equals(1, input.starts);
		Reflect.setField(AudioInput, "get_permissionStatus", saved);
	}

	public function test_unplugged()
	{
		var device = new AudioInputDevice("a microphone for tests", "a microphone for tests");
		var names = ["get_devices", "get_defaultDevice", "get_permissionStatus"];
		var saved = [for (name in names) Reflect.field(AudioInput, name)];
		Reflect.setField(AudioInput, "get_devices", function() return [device]);
		Reflect.setField(AudioInput, "get_defaultDevice", function() return device);
		Reflect.setField(AudioInput, "get_permissionStatus", function() return LimePermissionStatus.GRANTED);
		var microphones = Microphone.__microphones;
		Microphone.__microphones = [];

		var microphone = Microphone.getMicrophone();
		listen(microphone);
		microphone.setSilenceLevel(10);
		Assert.equals("activating true, samples 0 1000", hear(microphone, [32767]));
		events = [];
		microphone.__input.onDisconnect.dispatch();
		Assert.equals("activating false", events.join(", "));
		Assert.equals(0, microphone.activityLevel);

		// Plugged in again, it starts once the program asks for it
		var input = replaceInput(microphone);
		Assert.isTrue(microphone == Microphone.getMicrophone());
		Assert.equals(1, input.starts);

		Microphone.__microphones = microphones;
		for (i in 0...names.length)
			Reflect.setField(AudioInput, names[i], saved[i]);
		microphone.__device = null;
		microphone.__updateInput();
	}
	#end

	public function test_openingForLoopBackWithoutChannel()
	{
		// As many sounds as can play already do, so that there is nothing to stop
		var channels = SoundMixer.__soundChannels;
		SoundMixer.__soundChannels = [for (i in 0...SoundMixer.MAX_ACTIVE_CHANNELS) null];
		var microphone = absent();
		microphone.setLoopBack(true);
		SoundMixer.__soundChannels = channels;
		Assert.isNull(microphone.__loopBackChannel);
		Assert.notNull(microphone.__input);
		microphone.setLoopBack(false);
		Assert.isNull(microphone.__input);
	}

	public function test_reading()
	{
		var microphone = absent();
		var counts = [];
		var listener = function(event:SampleDataEvent) counts.push(event.data.length >> 2);
		microphone.setSilenceLevel(0);
		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		var input = Type.createEmptyInstance(FakeInput);
		microphone.__input.dispose();
		microphone.__input = input;

		function frame(available:Int):String
		{
			input.available = available;
			input.reads = [];
			counts = [];
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			return input.reads.join(" ") + ", " + counts.join(" ");
		}

		Assert.equals(", ", frame(0));
		Assert.equals("1, 1", frame(1));
		Assert.equals("2048, 2048", frame(2048));
		Assert.equals("2048 2048 904, 2048 2048 904", frame(5000));
		// A device that says it has some and gives none
		input.isStuck = true;
		Assert.equals("5, ", frame(5));
		input.isStuck = false;

		// A listener that closes it
		function closing(_)
		{
			microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, listener);
			microphone.removeEventListener(SampleDataEvent.SAMPLE_DATA, closing);
		}
		microphone.addEventListener(SampleDataEvent.SAMPLE_DATA, closing);
		Assert.equals("2048, 2048", frame(5000));
		Assert.isNull(microphone.__input);
		Assert.equals(", ", frame(5000));
	}

	public function test_processing()
	{
		function processing(microphone:Microphone):String
		{
			// Never started, so this is what is asked for
			var input = Type.createEmptyInstance(FakeInput);
			@:privateAccess input.__processing = 0;
			microphone.__setProcessing(input);
			return [
				input.echoCancellation ? "echo" : "",
				input.noiseSuppression ? "noise" : "",
				input.autoGain ? "gain" : ""
			].join(" ");
		}

		var microphone = new Microphone();
		Assert.equals("  ", processing(microphone));
		microphone.setUseEchoSuppression(true);
		Assert.equals("echo  ", processing(microphone));
		microphone.setUseEchoSuppression(false);
		// Only Speex has it
		microphone.codec = SoundCodec.SPEEX;
		Assert.equals(" noise ", processing(microphone));
		microphone.noiseSuppressionLevel = 0;
		Assert.equals("  ", processing(microphone));
		microphone.codec = SoundCodec.NELLYMOSER;
		microphone.noiseSuppressionLevel = -1;
		Assert.equals("  ", processing(microphone));

		microphone.__enhanced = true;
		var options = new MicrophoneEnhancedOptions();
		microphone.enhancedOptions = options;
		for (mode in [
			MicrophoneEnhancedMode.FULL_DUPLEX,
			MicrophoneEnhancedMode.HALF_DUPLEX,
			MicrophoneEnhancedMode.HEADSET
		])
		{
			options.mode = mode;
			Assert.equals("echo noise ", processing(microphone), mode);
		}
		for (mode in [MicrophoneEnhancedMode.OFF, MicrophoneEnhancedMode.SPEAKER_MUTE])
		{
			options.mode = mode;
			Assert.equals(" noise ", processing(microphone), mode);
		}
		options.autoGain = true;
		Assert.equals(" noise gain", processing(microphone));
		microphone.setUseEchoSuppression(true);
		microphone.noiseSuppressionLevel = 0;
		Assert.equals("echo  gain", processing(microphone));
		microphone.__enhanced = false;
		Assert.equals("echo  ", processing(microphone));
	}
	#end

	#if neko
	/**
		With devices that are not there, put in place of Lime's, which only
		Neko allows.
	**/
	public function test_devices()
	{
		function device(name:String):AudioInputDevice
			return new AudioInputDevice(name, "id " + name);

		var devices = [device("A"), device("B"), device("C")];
		var standard = devices[1];
		var status = LimePermissionStatus.UNDETERMINED;
		var requests = 0;
		var saved = [
			for (name in ["get_devices", "get_defaultDevice", "get_permissionStatus", "requestPermission"])
				name => Reflect.field(AudioInput, name)
		];
		Reflect.setField(AudioInput, "get_devices", function() return devices);
		Reflect.setField(AudioInput, "get_defaultDevice", function() return standard);
		Reflect.setField(AudioInput, "get_permissionStatus", function() return status);
		Reflect.setField(AudioInput, "requestPermission", function() requests++);
		var microphones = Microphone.__microphones;
		Microphone.__microphones = [];

		function describe(microphone:Microphone):String
			return microphone == null ? "null" : microphone.name + " " + microphone.index;

		Assert.equals("A B C", Microphone.names.join(" "));
		Assert.equals("B 1", describe(Microphone.getMicrophone()));
		var first = Microphone.getMicrophone(0);
		Assert.equals("A 0", describe(first));
		Assert.equals("C 2", describe(Microphone.getMicrophone(2)));
		Assert.equals("null", describe(Microphone.getMicrophone(3)));
		Assert.isTrue(Microphone.getMicrophone() == Microphone.getMicrophone(1));
		Assert.isTrue(Microphone.getMicrophone(-5) == Microphone.getMicrophone(1));
		Assert.isTrue(first == Microphone.getMicrophone(0));
		Assert.equals(3, Microphone.__microphones.length);
		Assert.isNull(first.enhancedOptions);

		// It stays the same one when the list changes
		devices = [device("C"), device("A")];
		Assert.isTrue(first == Microphone.getMicrophone(1));
		Assert.equals("A 1", describe(first));
		Assert.equals("B 0", describe(Microphone.getMicrophone()));
		standard = devices[1];
		Assert.isTrue(first == Microphone.getMicrophone());
		standard = null;
		Assert.equals("null", describe(Microphone.getMicrophone()));

		var enhanced = Microphone.getEnhancedMicrophone(1);
		Assert.isTrue(first == enhanced);
		var options = enhanced.enhancedOptions;
		Assert.notNull(options);
		Assert.isTrue(options == Microphone.getEnhancedMicrophone(1).enhancedOptions);
		enhanced.enhancedOptions = null;
		Assert.isTrue(options == enhanced.enhancedOptions);
		Assert.isTrue(options == Microphone.getMicrophone(1).enhancedOptions);
		options = new MicrophoneEnhancedOptions();
		enhanced.enhancedOptions = options;
		Assert.isTrue(options == enhanced.enhancedOptions);

		// What the user allowed
		var told = [];
		first.addEventListener(PermissionEvent.PERMISSION_STATUS, function(event:PermissionEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			told.push((event.status : String));
		});
		first.addEventListener(StatusEvent.STATUS, function(event:StatusEvent)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			Assert.equals("status", event.level);
			told.push(event.code);
		});
		Assert.equals("unknown", (Microphone.permissionStatus : String));
		Assert.isTrue(first.muted);
		first.requestPermission();
		Assert.equals(1, requests);
		Assert.same([], told);
		status = LimePermissionStatus.GRANTED;
		AudioInput.onPermission.dispatch(status);
		Assert.same(["granted"], told);
		Assert.equals("granted", (Microphone.permissionStatus : String));
		Assert.isFalse(first.muted);
		AudioInput.onPermission.dispatch(status);
		Assert.same(["granted"], told);

		// While it is open, a status event tells of every change
		function listener(_) {}
		first.addEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		AudioInput.onPermission.dispatch(status);
		status = LimePermissionStatus.DENIED;
		AudioInput.onPermission.dispatch(status);
		Assert.same(["granted", "Microphone.Unmuted", "Microphone.Muted"], told);
		Assert.equals("denied", (Microphone.permissionStatus : String));
		first.removeEventListener(SampleDataEvent.SAMPLE_DATA, listener);
		AudioInput.onPermission.dispatch(status);
		Assert.equals(3, told.length);

		Microphone.__microphones = microphones;
		for (name in saved.keys())
			Reflect.setField(AudioInput, name, saved[name]);
	}
	#end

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

#if ((lime >= "8.4.0") && sys && !flash)
// Has as many samples as a test says, all of them silent
private class FakeInput extends AudioInput
{
	public var available:Int;
	public var isStuck:Bool;
	public var reads:Array<Int>;
	public var starts:Int;

	public override function dispose():Void {}

	public override function start():Void
	{
		starts++;
	}

	public override function read(buffer:Bytes, samples:Int):Int
	{
		reads.push(samples);
		if (isStuck) return 0;

		buffer.fill(0, samples * 2, 0);
		available -= samples;
		return samples;
	}

	private override function get_samplesAvailable():Int
	{
		return available;
	}
}
#end

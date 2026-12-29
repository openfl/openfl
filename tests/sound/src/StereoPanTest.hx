package;

#if (!js && lime_openal)
import haxe.Timer;
import haxe.io.Bytes;
import lime._internal.backend.native.NativeAudioSource;
import lime.media.AudioBuffer;
import lime.media.AudioContext;
import lime.media.AudioManager;
import lime.media.AudioSource;
import lime.media.OpenALAudioContext;
import lime.media.openal.AL;
import lime.media.openal.ALSource;
import lime.utils.UInt8Array;
import openfl.events.Event;
import openfl.media.Sound;
import openfl.media.SoundChannel;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	The volume and the pan of sounds from files on native targets.

	OpenAL plays a stereo sound in the middle wherever its source is, and a
	mono one less loud than it is. Their two sides are made as loud as AIR's
	`leftToLeft` and `rightToRight` say: the square root of 1 - pan on the
	left, that of 1 + pan on the right. A mono sound is one with the same on
	both sides, as AIR's `extract()` gives it. AIR
	plays nothing on a machine without an audio device, so what is heard there
	could not be recorded, and none of this runs there. Nothing here needs a
	device: a stand-in for OpenAL says what it would play.
**/
@:access(lime.media.AudioContext)
@:access(lime.media.AudioSource)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundMixer)
class StereoPanTest extends Test
{
	private var output:FakeOutput;
	private var context:AudioContext;

	public function setup()
	{
		context = AudioManager.context;
		output = Type.createEmptyInstance(FakeOutput);
		output.hasPanning = true;
		output.hasLoudGain = true;
		output.hasTimeLeft = true;
		output.reset();
		AudioManager.context = new AudioContext(CUSTOM);
		AudioManager.context.openal = output;
	}

	public function teardown()
	{
		SoundMixer.stopAll();
		SoundMixer.soundTransform = new SoundTransform();
		AudioManager.context = context;
	}

	private function buffer(channels:Int):AudioBuffer
	{
		var buffer = new AudioBuffer();
		buffer.bitsPerSample = 16;
		buffer.channels = channels;
		buffer.sampleRate = 44100;
		buffer.data = UInt8Array.fromBytes(Bytes.alloc(4096));
		return buffer;
	}

	private function play(channels:Int, transform:SoundTransform = null, hasSource:Bool = true):SoundChannel
	{
		output.reset();
		output.channels = channels;
		var source = new AudioSource();
		source.__backend = new FakeSource(source, output, hasSource);
		source.buffer = buffer(channels);
		source.init();
		return new SoundChannel(Sound.fromAudioBuffer(source.buffer), source, transform);
	}

	// What is heard of a stereo sound of 0.4 on the left and 0.2 on the right, or of a mono one of 0.4, in thousandths
	private function heard(transform:SoundTransform, channels:Int = 2):String
	{
		var channel = play(channels, transform);
		var atStart = output.heardAtStart;

		// The same when it is set later, whatever was set before
		channel.stop();
		channel = play(channels, new SoundTransform(0.3, -0.6));
		channel.soundTransform = transform;
		Assert.equals(atStart, output.heard());
		channel.stop();
		return atStart;
	}

	public function test_volume()
	{
		Assert.equals("400 200", heard(new SoundTransform()));
		Assert.equals("200 100", heard(new SoundTransform(0.5)));
		Assert.equals("0 0", heard(new SoundTransform(0)));
	}

	// Flash makes a sound louder than it is
	public function test_volumeAbove1()
	{
		Assert.equals("800 400", heard(new SoundTransform(2)));
		Assert.equals("0 566", heard(new SoundTransform(2, 1)));
		Assert.equals("600 600", heard(new SoundTransform(1.5), 1));

		SoundMixer.soundTransform = new SoundTransform(4);
		Assert.equals("800 400", heard(new SoundTransform(0.5)));
		SoundMixer.soundTransform = new SoundTransform();

		var channel = play(2, new SoundTransform(2));
		channel.soundTransform = new SoundTransform(0.5);
		Assert.equals("200 100", output.heard());
	}

	// OpenAL Soft could do this long before it could pan
	public function test_volumeAbove1WithoutPanning()
	{
		output.hasPanning = false;
		Assert.equals("800 400", heard(new SoundTransform(2, 1)));
	}

	// An OpenAL that cannot plays them as loud as they are, and must not be asked for more
	public function test_withoutLoudGain()
	{
		output.hasPanning = false;
		output.hasLoudGain = false;
		Assert.equals("400 200", heard(new SoundTransform(2)));
		Assert.equals("200 100", heard(new SoundTransform(0.5)));
	}

	public function test_pan()
	{
		Assert.equals("0 283", heard(new SoundTransform(1, 1)));
		Assert.equals("566 0", heard(new SoundTransform(1, -1)));
		Assert.equals("346 224", heard(new SoundTransform(1, 0.25)));
		Assert.equals("447 173", heard(new SoundTransform(1, -0.25)));
		Assert.equals("283 245", heard(new SoundTransform(1, 0.5)));
		Assert.equals("0 283", heard(new SoundTransform(1, 3)));
		Assert.equals("566 0", heard(new SoundTransform(1, -3)));
		Assert.equals("0 141", heard(new SoundTransform(0.5, 1)));
		Assert.equals("0 0", heard(new SoundTransform(0, 1)));
	}

	// Flash multiplies the levels that the two pans have on each side
	public function test_mixer()
	{
		SoundMixer.soundTransform = new SoundTransform(0.5, 0.5);
		Assert.equals("173 87", heard(new SoundTransform(1, -0.5)));
		Assert.equals("35 81", heard(new SoundTransform(0.5, 0.75)));
		Assert.equals("200 0", heard(new SoundTransform(1, -1)));
		Assert.equals("0 173", heard(new SoundTransform(1, 1)));
		Assert.equals("35 162", heard(new SoundTransform(0.5, 0.75), 1));

		// Nothing is left of what goes to one side only, and then to the other
		SoundMixer.soundTransform = new SoundTransform(1, 1);
		Assert.equals("0 0", heard(new SoundTransform(1, -1)));
		Assert.equals("0 0", heard(new SoundTransform(1, -3)));
		Assert.equals("0 400", heard(new SoundTransform(1, 3)));

		// Sounds that play already hear of it
		SoundMixer.soundTransform = new SoundTransform();
		play(2);
		Assert.equals("400 200", output.heard());
		SoundMixer.soundTransform = new SoundTransform(0.5, -1);
		Assert.equals("283 0", output.heard());
	}

	public function test_mono()
	{
		Assert.equals("400 400", heard(new SoundTransform(), 1));
		Assert.equals("0 566", heard(new SoundTransform(1, 1), 1));
		Assert.equals("566 0", heard(new SoundTransform(1, -1), 1));
		Assert.equals("346 447", heard(new SoundTransform(1, 0.25), 1));
		Assert.equals("200 200", heard(new SoundTransform(0.5), 1));
		Assert.equals("245 141", heard(new SoundTransform(0.5, -0.5), 1));
	}

	// An OpenAL that cannot pan them moves these by their position, as ever
	public function test_monoWithoutPanning()
	{
		output.hasPanning = false;
		var channel = play(1, new SoundTransform(0.5, 0.6));
		Assert.isFalse(output.isPanned);
		Assert.equals(0.5, output.gain);
		Assert.equals(1, output.maxGain);
		Assert.equals("0.6 -0.8", output.positionAtStart);
		channel.soundTransform = new SoundTransform(0.25, -0.8);
		Assert.isFalse(output.isPanned);
		Assert.equals(0.25, output.gain);
		Assert.equals("-0.8 -0.6", output.position());
	}

	public function test_mixerWithoutPanning()
	{
		output.hasPanning = false;
		SoundMixer.soundTransform = new SoundTransform(0.5, 0.5);
		play(1, new SoundTransform(1, 0.4));
		Assert.floatEquals(0.5 * Math.sqrt(1.2), output.gain);
		Assert.floatEquals(0.75, output.x);
		play(1, new SoundTransform(1, -0.5));
		Assert.floatEquals(0.5 * Math.sqrt(0.75), output.gain);
		Assert.floatEquals(0, output.x);
		SoundMixer.soundTransform = new SoundTransform(1, 1);
		play(1, new SoundTransform(1, -1));
		Assert.equals(0, output.gain);
		Assert.equals("0 -1", output.position());
	}

	// An OpenAL that cannot pan them plays them in the middle, as loud as they were
	public function test_withoutPanning()
	{
		output.hasPanning = false;
		Assert.equals("400 200", heard(new SoundTransform(1, 1)));
		Assert.equals("200 100", heard(new SoundTransform(0.5, -0.5)));
		play(2, new SoundTransform(1, 1));
		Assert.isFalse(output.isPanned);
		Assert.equals(1, output.gain);
		Assert.equals(1, output.maxGain);
	}

	// With every OpenAL source in use there is none for this sound
	public function test_withoutSource()
	{
		var channel = play(2, new SoundTransform(1, 1), false);
		channel.soundTransform = new SoundTransform(1, -1);
		Assert.isFalse(output.isPanned);
		Assert.equals(1, output.maxGain);
		Assert.floatEquals(-1, channel.soundTransform.pan, 1e-12);
	}

	public function test_withoutOutput()
	{
		AudioManager.context.openal = null;
		var channel = play(2, new SoundTransform(0.5, 1));
		Assert.equals("200 100", output.heardAtStart);
		AudioManager.context = null;
		channel.soundTransform = new SoundTransform(0.25, 1);
		Assert.equals("100 50", output.heard());
	}

	/**
		A sound that is played while it loads has no OpenAL source before it
		is there, and what is set until then has to wait for it.
	**/
	public function test_playedWhileLoading()
	{
		for (setLater in [false, true])
		{
			for (channels in 1...3)
			{
				output.reset();
				output.channels = channels;
				var sound = new Sound();
				sound.__urlLoading = true;
				var transform = new SoundTransform(0.5, 1);
				var channel = sound.play(0, 0, setLater ? null : transform);
				if (setLater) channel.soundTransform = transform;
				var source = channel.__pendingAudioSource;
				source.__backend = new FakeSource(source, output, true);
				sound.AudioBuffer_onURLLoad(buffer(channels));
				Assert.equals(channels == 2 ? "0 141" : "0 283", output.heardAtStart);
				channel.stop();
			}
		}
	}

	public function test_play()
	{
		AudioManager.context = null;
		for (pan in [0.6, -0.6, 0.28, 0.6])
		{
			var channel = Sound.fromAudioBuffer(buffer(1)).play(0, 0, new SoundTransform(0.5, pan));
			// what it was given: Lime 8.3 reads z of a source wrongly on HashLink
			var position:lime.math.Vector4 = @:privateAccess (channel.__audioSource.__backend.position);
			var depth = pan == 0.28 ? 0.96 : 0.8;
			var square = Math.pow(pan, 2);
			Assert.floatEquals(1 - depth * depth, square, "the square of " + pan);
			Assert.floatEquals(depth, Math.sqrt(1 - square), "the root for " + pan);
			Assert.floatEquals(pan, position.x, "x of " + pan);
			Assert.floatEquals(-depth, position.z, "z of " + pan);
			channel.stop();
		}
	}

	/**
		Lime plays nothing of a sound that has no time left, and says nothing
		of its end.
	**/
	public function test_playedFromTheEnd(async:Async)
	{
		var before = SoundMixer.__soundChannels.length;
		var ends = [];
		function listen(channel:SoundChannel, name:String):SoundChannel
		{
			channel.addEventListener(Event.SOUND_COMPLETE, function(_) ends.push(name + " " + (SoundMixer.__soundChannels.indexOf(channel) == -1)));
			return channel;
		}

		output.hasTimeLeft = false;
		listen(play(2), "started");
		listen(play(2), "stopped").stop();
		var moved = listen(play(2), "moved");
		output.hasTimeLeft = true;
		var set = listen(play(2), "set");
		var other = listen(play(2), "other");
		moved.position = 0;
		set.position = FakeSource.LENGTH;
		set.position = FakeSource.LENGTH + 1;
		other.position = FakeSource.LENGTH - 1;

		// A listener that is added after play() hears of it too
		Assert.same([], ends);
		Timer.delay(function()
		{
			Assert.same(["set true", "started true"], sorted(ends));
			Assert.equals(before + 2, SoundMixer.__soundChannels.length);
			moved.stop();
			other.stop();
			async.done();
		}, 100);
	}

	private function sorted(texts:Array<String>):Array<String>
	{
		texts.sort(Reflect.compare);
		return texts;
	}

	public function test_transformAfterTheEnd()
	{
		var channel = play(2, new SoundTransform(1, 0.5));
		channel.stop();
		channel.soundTransform = new SoundTransform(0.5, -1);
		Assert.equals("283 245", output.heard());
		Assert.floatEquals(-1, channel.soundTransform.pan, 1e-12);
	}

	// lime.media.openal.AL does not name these, so an OpenAL that gives them other numbers must not go unnoticed
	public function test_numbers()
	{
		if (AL.getEnumValue("AL_PAN_SOFT") > 0)
		{
			Assert.equals(FakeOutput.PANNING_ENABLED, AL.getEnumValue("AL_PANNING_ENABLED_SOFT"));
			Assert.equals(FakeOutput.PAN, AL.getEnumValue("AL_PAN_SOFT"));
		}
		else
		{
			Assert.pass();
		}
	}
}

// OpenAL, as far as it says how loud the sides of one source are
private class FakeOutput extends OpenALAudioContext
{
	public static inline var PANNING_ENABLED:Int = 0x19EC;
	public static inline var PAN:Int = 0x19ED;

	public var hasPanning:Bool;
	public var hasLoudGain:Bool;
	public var hasTimeLeft:Bool = true;
	public var channels:Int;
	public var isPanned:Bool;
	public var gain:Float;
	public var maxGain:Float;
	public var x:Float;
	public var z:Float;
	public var heardAtStart:String;
	public var positionAtStart:String;

	private var pan:Float;

	public function reset():Void
	{
		channels = 2;
		isPanned = false;
		gain = 1;
		maxGain = 1;
		pan = 0;
		x = 0;
		z = 0;
		heardAtStart = null;
		positionAtStart = null;
	}

	public function heard():String
	{
		var level = Math.min(gain, maxGain) * 1000;
		var left = isPanned ? Math.min(1 - pan, 1) : 1;
		var right = isPanned ? Math.min(1 + pan, 1) : 1;
		// OpenAL gives a mono sound that it pans to both sides. What it plays of one that it places is not known here.
		return Math.round(0.4 * left * level) + " " + Math.round((channels == 1 ? 0.4 : 0.2) * right * level);
	}

	public function position():String
	{
		return Math.round(x * 1000) / 1000 + " " + Math.round(z * 1000) / 1000;
	}

	public override function isExtensionPresent(extname:String #if (lime >= "8.4.0"), device:lime.media.openal.ALDevice = null #end):Bool
	{
		return (hasPanning && extname == "AL_SOFTX_source_panning") || (hasLoudGain && extname == "AL_SOFT_gain_clamp_ex");
	}

	public override function sourcei(source:ALSource, param:Int, value:Dynamic):Void
	{
		Assert.equals(FakeSource.HANDLE, (cast source : Int));
		Assert.equals(PANNING_ENABLED, param);
		isPanned = value == 1;
	}

	public override function sourcef(source:ALSource, param:Int, value:Float):Void
	{
		Assert.equals(FakeSource.HANDLE, (cast source : Int));
		if (param == AL.MAX_GAIN)
		{
			// What OpenAL takes, 1 at most without the extension
			Assert.isTrue(value >= 0 && (hasLoudGain || value <= 1), "largest gain " + value);
			maxGain = value;
		}
		else
		{
			Assert.equals(PAN, param);
			// What OpenAL takes
			Assert.isTrue(value >= -1 && value <= 1, "pan " + value);
			pan = value;
		}
	}
}

// Lime's part, which has its OpenAL source once it has a buffer
private class FakeSource extends NativeAudioSource
{
	public static inline var HANDLE:Int = 7;
	public static inline var LENGTH:Int = 1000;

	private var output:FakeOutput;
	private var hasSource:Bool;

	public function new(parent:AudioSource, output:FakeOutput, hasSource:Bool)
	{
		super(parent);
		this.output = output;
		this.hasSource = hasSource;
	}

	public override function init():Void
	{
		handle = hasSource ? cast HANDLE : null;
	}

	public override function play():Void
	{
		output.heardAtStart = output.heard();
		output.positionAtStart = output.position();
		completed = !output.hasTimeLeft;
	}

	// As Lime does for a sound that plays
	public override function setCurrentTime(value:Int):Int
	{
		completed = value >= LENGTH;
		return value;
	}

	public override function stop():Void {}

	public override function dispose():Void
	{
		handle = null;
	}

	public override function getCurrentTime():Int
	{
		return 0;
	}

	public override function getPitch():Float
	{
		return 1;
	}

	public override function getPosition():lime.math.Vector4
	{
		return position;
	}

	public override function getGain():Float
	{
		return output.gain;
	}

	public override function setGain(value:Float):Float
	{
		if (handle != null) output.gain = value;
		return value;
	}

	public override function setPosition(value:lime.math.Vector4):lime.math.Vector4
	{
		if (handle != null)
		{
			output.x = value.x;
			output.z = value.z;
		}
		return value;
	}
}
#end

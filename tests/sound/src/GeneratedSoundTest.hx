package;

#if !flash
import openfl.events.Event;
import openfl.events.SampleDataEvent;
import openfl.media.Sound;
import openfl.media.SoundChannel;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (js && html5)
import js.html.audio.AudioBuffer;
import js.html.audio.OfflineAudioContext;
#elseif lime_openal
import lime.app.Application;
import lime.media.OpenALAudioContext;
import lime.media.openal.AL;
import lime.media.openal.ALBuffer;
import lime.media.openal.ALSource;
import lime.utils.ArrayBufferView;
#end

/**
	Sounds made of the samples that `sampleData` listeners give.

	A volume and a pan do what AIR's `leftToLeft` and `rightToRight` say:
	the left side is the square root of 1 - pan, the right one that of
	1 + pan. AIR plays nothing on a machine without an audio device, so what
	is heard there could not be recorded, and none of this runs there.
**/
@:access(lime.app.Application)
@:access(openfl.events.SampleDataEvent)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundMixer)
class GeneratedSoundTest extends Test
{
	private static inline var COUNT:Int = 2048;

	private var positions:Array<Float>;

	public function setup()
	{
		positions = [];
		#if (!js && lime_openal)
		output = Type.createEmptyInstance(FakeOutput);
		output.reset();
		madeApplication = false;
		#end
	}

	public function teardown()
	{
		SoundMixer.stopAll();
		SoundMixer.soundTransform = new SoundTransform();
		#if (!js && lime_openal)
		if (madeApplication) Application.current = null;
		#end
	}

	// A sound of so many buffers, each with one level from first to last: `left` and `right` times its number
	private function generate(buffers:Int, left:Float, right:Float, count:Int = COUNT):Sound
	{
		var sound = new Sound();
		var given = 0;
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			positions.push(event.position);
			if (given == buffers) return;
			given++;
			for (i in 0...count)
			{
				event.data.writeFloat(left * given);
				event.data.writeFloat(right * given);
			}
		});
		return sound;
	}

	// A sound of so many full buffers and then one of fewer samples, however often it is asked. The levels are as above.
	private function generateShort(buffers:Int, last:Int):Sound
	{
		var sound = new Sound();
		var given = 0;
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			positions.push(event.position);
			given++;
			for (i in 0...(given > buffers ? last : COUNT) * 2)
				event.data.writeFloat(0.1 * given);
		});
		return sound;
	}

	#if (!js && lime_openal)
	private var output:FakeOutput;
	private var madeApplication:Bool;

	private function play(sound:Sound, transform:SoundTransform = null):SoundChannel
	{
		// Run by hxp alone, there is no Application. A new one would open the audio device that other tests do without.
		if (Application.current == null)
		{
			Application.current = Type.createEmptyInstance(Application);
			Application.current.onUpdate = new lime.app.Event<Int->Void>();
			madeApplication = true;
		}
		sound.__alAudioContext = output;
		return sound.play(0, 0, transform);
	}

	private function update():Void
	{
		Application.current.onUpdate.dispatch(16);
	}

	// Plays one level on each side and says what is heard once the samples given before are gone, in thousandths
	private function heard(transform:SoundTransform, left:Float = 0.4, right:Float = 0.2):String
	{
		output.reset();
		var sound = new Sound();
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			for (i in 0...COUNT)
			{
				event.data.writeFloat(left);
				event.data.writeFloat(right);
			}
		});
		var channel = play(sound, transform);
		var atStart = output.heard();

		// The same when it is set later
		channel.stop();
		output.reset();
		channel = play(sound);
		channel.soundTransform = transform;
		output.finish(3);
		update();
		Assert.equals(atStart, output.heard());
		channel.stop();
		return atStart;
	}

	/**
		AIR gives no channel without a sound device. OpenFL always gave one that
		is not heard, which programs may rely on.
	**/
	public function test_withoutDevice()
	{
		output.hasDevice = false;
		var channel = play(generate(10, 0.1, 0.1), new SoundTransform(0.5, -0.25));
		Assert.equals(0.5, channel.soundTransform.volume);
		Assert.floatEquals(-0.25, channel.soundTransform.pan, 1e-12);
		channel.soundTransform = new SoundTransform(0.25, 1);
		SoundMixer.soundTransform = new SoundTransform(0.5);
		Assert.equals("0.25 1", channel.soundTransform.volume + " " + channel.soundTransform.pan);
		update();
		Assert.equals(0.0, channel.position);
		channel.stop();
		update();
		// Nothing asks for more
		Assert.equals("0", positions.join(" "));
		Assert.equals(0, output.starts);
		Assert.isFalse(output.isDeleted);
	}

	public function test_volume()
	{
		Assert.equals("400 200", heard(new SoundTransform()));
		Assert.equals("200 100", heard(new SoundTransform(0.5)));
		Assert.equals("0 0", heard(new SoundTransform(0)));
		Assert.equals("800 400", heard(new SoundTransform(2)));
	}

	public function test_pan()
	{
		Assert.equals("0 283", heard(new SoundTransform(1, 1)));
		Assert.equals("566 0", heard(new SoundTransform(1, -1)));
		Assert.equals("346 224", heard(new SoundTransform(1, 0.25)));
		Assert.equals("447 173", heard(new SoundTransform(1, -0.25)));
		Assert.equals("0 283", heard(new SoundTransform(1, 3)));
		Assert.equals("566 0", heard(new SoundTransform(1, -3)));
		Assert.equals("0 141", heard(new SoundTransform(0.5, 1)));
		Assert.equals("0 0", heard(new SoundTransform(0, 1)));
	}

	// Set one by one, they do the same as a volume and a pan
	public function test_levels()
	{
		function levels(leftToLeft:Float, leftToRight:Float, rightToRight:Float, rightToLeft:Float, volume:Float = 1):SoundTransform
		{
			var transform = new SoundTransform(volume);
			transform.leftToLeft = leftToLeft;
			transform.leftToRight = leftToRight;
			transform.rightToRight = rightToRight;
			transform.rightToLeft = rightToLeft;
			return transform;
		}

		Assert.equals("400 0", heard(levels(1, 0, 0, 0)));
		Assert.equals("0 200", heard(levels(0, 0, 1, 0)));
		Assert.equals("200 150", heard(levels(0.5, 0, 0.75, 0)));
		Assert.equals("100 75", heard(levels(0.5, 0, 0.75, 0, 0.5)));
		Assert.equals("0 0", heard(levels(0, 0, 0, 0)));
		// All of it on the right
		Assert.equals("0", heard(levels(0, 1, 1, 0)).split(" ")[0]);
		// A sound that is the same on both sides stays as it is when they change places, or are mixed
		Assert.equals("400 400", heard(levels(0, 1, 0, 1), 0.4, 0.4));
		Assert.equals("400 400", heard(levels(0.5, 0.5, 0.5, 0.5), 0.4, 0.4));

		SoundMixer.soundTransform = levels(1, 0, 0, 0);
		Assert.equals("400 0", heard(new SoundTransform()));
		Assert.equals("0 0", heard(new SoundTransform(1, 1)));
	}

	/**
		OpenAL takes no gain above 1, and the samples are whole numbers of 16
		bits, so what is louder than the loudest is cut there, not before.
	**/
	public function test_loudest()
	{
		// A pan makes one side louder, which a low volume makes up for
		Assert.equals("0 707", heard(new SoundTransform(0.5, 1), 1, 1));
		Assert.equals("0 990", heard(new SoundTransform(0.7, 1), 1, 1));
		Assert.equals("0 1000", heard(new SoundTransform(0.8, 1), 1, 1));
		Assert.equals("1000 -1000", heard(new SoundTransform(3), 0.9, -0.9));
		Assert.equals("500 -500", heard(new SoundTransform(0.5), 4, -4));
	}

	// 1 is one more than the highest number of 16 bits, and became the lowest
	public function test_samples()
	{
		function samples(left:Float, right:Float):Array<Int>
		{
			output.reset();
			play(generate(1, left, right)).stop();
			return output.written.slice(0, 2);
		}

		Assert.same([32767, -32768], samples(1, -1));
		Assert.same([32767, -32768], samples(1.5, -1.5));
		Assert.same([32767, -32767], samples(32767 / 32768, -32767 / 32768));
		Assert.same([16384, -8192], samples(0.5, -0.25));
	}

	// The gain of the source is heard at once, while samples wait for those before them
	public function test_volumeIsHeardAtOnce()
	{
		var channel = play(generate(1000, 0.0001, 0.0001));
		Assert.equals(1, output.gain);
		channel.soundTransform = new SoundTransform(0.25);
		Assert.equals(0.25, output.gain);
		SoundMixer.soundTransform = new SoundTransform(0.5);
		Assert.equals(0.125, output.gain);
		channel.soundTransform = new SoundTransform(0);
		Assert.equals(0, output.gain);
	}

	public function test_mixer()
	{
		SoundMixer.soundTransform = new SoundTransform(0.5, 0.5);
		Assert.equals("173 87", heard(new SoundTransform(1, -0.5)));
		Assert.equals("35 81", heard(new SoundTransform(0.5, 0.75)));
		SoundMixer.soundTransform = new SoundTransform(1, 1);
		Assert.equals("0 0", heard(new SoundTransform(1, -1)));
		Assert.equals("0 400", heard(new SoundTransform(1, 1)));

		SoundMixer.soundTransform = new SoundTransform();
		output.reset();
		play(generate(1000, 0.0001, 0.0001));
		SoundMixer.soundTransform = new SoundTransform(1, 1);
		output.finish(3);
		update();
		Assert.equals("0", output.heard().split(" ")[0]);
	}

	public function test_transformAfterTheEnd()
	{
		var channel = play(generate(1000, 0.1, 0.1));
		channel.stop();
		channel.soundTransform = new SoundTransform(0.5);
		Assert.equals(1, output.gain);
		Assert.equals(0.5, channel.soundTransform.volume);
	}

	public function test_positions()
	{
		var channel = play(generate(1000, 0.0001, 0.0001, 3000));
		Assert.same([0, 3000, 6000], positions);
		Assert.equals(0, channel.position);
		output.offset = 441;
		Assert.equals(10, channel.position);
		// Until they are taken out, the buffers that are done count for OpenAL
		output.offset = 6000 + 441;
		output.finish(2);
		Assert.floatEquals(6441 / 44.1, channel.position);
		output.offset = 441;
		update();
		Assert.floatEquals(6441 / 44.1, channel.position);
		Assert.same([0, 3000, 6000, 9000, 12000], positions);
		channel.stop();
		Assert.equals(0, channel.position);
	}

	public function test_end()
	{
		for (buffers in 1...7)
		{
			output.reset();
			positions = [];
			var completed = 0;
			var channel = play(generate(buffers, 0.1, 0.1));
			channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
			for (i in 0...buffers)
			{
				Assert.equals(0, completed);
				Assert.isTrue(output.isPlaying);
				update();
				output.finish(1);
				update();
			}
			// All of it was heard, once, and nobody was asked again after the end
			Assert.equals([for (i in 1...buffers + 1) i].join(" "), [for (first in output.finished) Math.round(first / 3276.8)].join(" "));
			Assert.equals(1, completed);
			Assert.equals(1, output.starts);
			Assert.equals(buffers + 1, positions.length);
			Assert.isFalse(output.isPlaying);
			Assert.equals(0, SoundMixer.__soundChannels.length);
			update();
			Assert.equals(1, completed);
		}
	}

	// With fewer than 2048 samples, Flash plays them and ends the sound
	public function test_shortEnd()
	{
		for (last in [1, 100, 2047])
		{
			for (buffers in 0...5)
			{
				output.reset();
				positions = [];
				var completed = 0;
				var channel = play(generateShort(buffers, last));
				channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
				for (i in 0...buffers + 1)
				{
					Assert.equals(0, completed);
					Assert.isTrue(output.isPlaying);
					update();
					Assert.floatEquals(i * COUNT / 44.1, channel.position);
					output.finish(1);
					update();
				}
				// All of it was heard, once, and nobody was asked again after the end
				Assert.equals([for (i in 1...buffers + 2) i].join(" "), [for (first in output.finished) Math.round(first / 3276.8)].join(" "));
				Assert.equals(last * 2, output.written.length);
				Assert.same([for (i in 0...buffers + 1) i * COUNT], positions);
				Assert.equals(1, completed);
				Assert.equals(1, output.starts);
				Assert.isFalse(output.isPlaying);
				Assert.equals(0, SoundMixer.__soundChannels.length);
			}
		}
	}

	// Of a sample that lacks its right side, or a part of it, nothing is heard
	public function test_wholeSamples()
	{
		for (floats in [201, 2 * COUNT + 1])
		{
			output.reset();
			var sound = new Sound();
			sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
			{
				for (i in 0...floats)
					event.data.writeFloat(0.1);
				event.data.writeByte(1);
			});
			play(sound).stop();
			Assert.equals(floats - 1, output.written.length);
		}
	}

	// Buffers that ran out together, as when the application stood still
	public function test_endAfterAPause()
	{
		var completed = 0;
		var channel = play(generate(4, 0.1, 0.1));
		channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
		output.finish(3);
		Assert.isFalse(output.isPlaying);
		update();
		Assert.isTrue(output.isPlaying);
		Assert.equals(1, output.queue.length);
		Assert.equals(2, output.starts);
		update();
		Assert.equals(2, output.starts);
		Assert.equals(0, completed);
		output.finish(1);
		update();
		Assert.equals(1, completed);
		Assert.equals(2, output.starts);
	}

	public function test_stopInListener()
	{
		var sound = new Sound();
		var channel:SoundChannel = null;
		var calls = 0, completed = 0;
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			calls++;
			if (channel != null) channel.stop();
			for (i in 0...COUNT * 2)
				event.data.writeFloat(0);
		});
		channel = play(sound);
		channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
		output.finish(2);
		update();
		Assert.equals(4, calls);
		Assert.isTrue(output.isDeleted);
		Assert.equals(3, output.bufferCalls);
		update();
		Assert.equals(4, calls);
		Assert.equals(0, completed);
	}

	public function test_stopAllInListener()
	{
		var sound = new Sound();
		var calls = 0;
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			calls++;
			if (calls == 2) SoundMixer.stopAll();
			for (i in 0...COUNT * 2)
				event.data.writeFloat(0);
		});
		play(sound);
		Assert.equals(2, calls);
		Assert.isTrue(output.isDeleted);
		Assert.isFalse(output.isPlaying);
		update();
		Assert.equals(2, calls);
	}
	#end

	// Before there is anything to play it with
	public function test_stopAllInFirstCall()
	{
		for (samples in [0, COUNT])
		{
			var sound = new Sound();
			var calls = 0;
			sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
			{
				calls++;
				SoundMixer.stopAll();
				for (i in 0...samples * 2)
					event.data.writeFloat(0);
			});
			#if (js && html5)
			sound.__webAudioContext = cast new OfflineAudioContext(2, 128, 44100);
			var channel = sound.play();
			Assert.isNull(channel.__processor);
			#elseif lime_openal
			var channel = play(sound);
			Assert.isNull(channel.__alSource);
			Assert.equals(0, output.bufferCalls);
			#end
			Assert.equals(1, calls);
			Assert.equals(0, SoundMixer.__soundChannels.length);
			channel.addEventListener(Event.SOUND_COMPLETE, function(_) Assert.fail("complete"));
		}
	}

	#if (!js && lime_openal)
	/**
		OpenFL takes 8192 samples at a time at most and says so before it makes
		anything to play them with.
	**/
	public function test_wrongCount()
	{
		output.source = null;
		Assert.raises(function() play(generate(1, 0, 0, 8193)));
		Assert.isNull(output.source);
		SoundMixer.stopAll();

		for (count in [1, 2047, 2048, 8192])
		{
			output.reset();
			play(generate(1, 0.5, 0.5, count)).stop();
			Assert.equals(count * 2, output.written.length);
		}
	}
	#end

	@:timeout(5000)
	public function test_withoutSamples(async:Async)
	{
		var sound = generate(0, 0, 0);
		#if (js && html5)
		sound.__webAudioContext = cast new OfflineAudioContext(2, 128, 44100);
		var channel = sound.play();
		#elseif lime_openal
		// Without the Application of play(), as Tests.hx only waits for this test when there is none
		sound.__alAudioContext = output;
		var channel = sound.play();
		Assert.equals(0, output.bufferCalls);
		#end
		// There is nothing to turn the volume of
		channel.soundTransform = new SoundTransform(0.5);
		Assert.equals(0.5, channel.soundTransform.volume);
		Assert.equals(0, channel.position);
		channel.addEventListener(Event.SOUND_COMPLETE, function(_)
		{
			Assert.same([0], positions);
			Assert.equals(0, SoundMixer.__soundChannels.length);
			async.done();
		});
	}

	#if (js && html5)
	private static inline var RATE:Int = 44100;

	/**
		Plays a sound into a buffer instead of the speakers. A browser waits
		for the listeners there, so what comes out is always the same.
	**/
	private function render(sound:Sound, buffers:Int, transform:SoundTransform, start:(SoundChannel, OfflineAudioContext) -> Void, done:AudioBuffer->Void):Void
	{
		var context = new OfflineAudioContext(2, COUNT * buffers, RATE);
		var channel = playIn(context, sound, transform);
		if (start != null) start(channel, context);
		context.startRendering().then(done, function(error) Assert.fail(Std.string(error)));
	}

	private function playIn(context:OfflineAudioContext, sound:Sound, transform:SoundTransform = null):SoundChannel
	{
		sound.__webAudioContext = cast context;
		// Unlike one for the speakers, it refuses this before it starts
		Reflect.setField(context, "resume", function() {});
		var channel = sound.play(0, 0, transform);
		Reflect.deleteField(context, "resume");
		return channel;
	}

	// Calls a function once so many samples have been played
	private function at(context:OfflineAudioContext, time:Int, call:Void->Void):Void
	{
		// Haxe's class lacks this one
		var context:Dynamic = context;
		context.suspend(time / RATE).then(function(_)
		{
			call();
			context.resume();
		});
	}

	// The levels of a side in thousandths, without the silence at the start, each with how many samples it lasts
	private function levels(buffer:AudioBuffer, side:Int):String
	{
		var data = buffer.getChannelData(side);
		var runs:Array<{level:Int, count:Int}> = [];
		for (i in 0...data.length)
		{
			var level = Math.round(data[i] * 1000);
			var last = runs[runs.length - 1];
			if (last != null && last.level == level) last.count++;
			else if (last != null || level != 0) runs.push({level: level, count: 1});
		}
		return [for (run in runs) run.level + "x" + run.count].join(" ");
	}

	@:timeout(10000)
	public function test_transforms(async:Async)
	{
		var cases:Array<{transform:SoundTransform, mixer:SoundTransform, left:Int, right:Int}> = [
			{transform: null, mixer: null, left: 400, right: 200},
			{transform: new SoundTransform(0.5), mixer: null, left: 200, right: 100},
			{transform: new SoundTransform(0), mixer: null, left: 0, right: 0},
			{transform: new SoundTransform(2), mixer: null, left: 800, right: 400},
			{transform: new SoundTransform(1, 1), mixer: null, left: 0, right: 283},
			{transform: new SoundTransform(1, -1), mixer: null, left: 566, right: 0},
			{transform: new SoundTransform(1, 0.25), mixer: null, left: 346, right: 224},
			{transform: new SoundTransform(1, -3), mixer: null, left: 566, right: 0},
			{transform: new SoundTransform(1, -0.5), mixer: new SoundTransform(0.5, 0.5), left: 173, right: 87},
			{transform: new SoundTransform(0.5, 0.75), mixer: new SoundTransform(0.5, 0.5), left: 35, right: 81},
			{transform: new SoundTransform(1, -1), mixer: new SoundTransform(1, 1), left: 0, right: 0},
		];

		function next()
		{
			var item = cases.shift();
			if (item == null)
			{
				async.done();
				return;
			}
			SoundMixer.soundTransform = item.mixer == null ? new SoundTransform() : item.mixer;
			render(generate(1, 0.4, 0.2), 4, item.transform, null, function(buffer)
			{
				var name = item.transform == null ? "none" : item.transform.volume + " " + item.transform.pan;
				Assert.equals(item.left == 0 ? "" : item.left + "x2048 0", levels(buffer, 0).split("x").slice(0, 2).join("x"), name);
				Assert.equals(item.right == 0 ? "" : item.right + "x2048 0", levels(buffer, 1).split("x").slice(0, 2).join("x"), name);
				next();
			});
		}
		next();
	}

	@:timeout(10000)
	public function test_transformWhilePlaying(async:Async)
	{
		var sound = new Sound();
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			for (i in 0...COUNT)
			{
				event.data.writeFloat(0.4);
				event.data.writeFloat(0.2);
			}
		});
		render(sound, 8, null, function(channel, context)
		{
			// In the middle of a buffer
			at(context, COUNT * 4 + 1024, function() channel.soundTransform = new SoundTransform(0.5, -1));
			at(context, COUNT * 5 + 512, function() SoundMixer.soundTransform = new SoundTransform(0.5, 0.5));
		}, function(buffer)
			{
				var left = buffer.getChannelData(0), right = buffer.getChannelData(1);
				function level(time:Int):String
				{
					return Math.round(left[time] * 1000) + " " + Math.round(right[time] * 1000);
				}
				Assert.equals("400 200", level(COUNT * 4 + 1023));
				Assert.equals("283 0", level(COUNT * 4 + 1024));
				Assert.equals("283 0", level(COUNT * 5 + 511));
				Assert.equals("100 0", level(COUNT * 5 + 512));
				async.done();
			});
	}

	@:timeout(10000)
	public function test_end(async:Async)
	{
		var buffers = 0;
		function next()
		{
			buffers++;
			if (buffers == 5)
			{
				async.done();
				return;
			}
			positions = [];
			var completed = 0;
			var channel:SoundChannel = null;
			render(generate(buffers, 0.1, 0.1), 9, null, function(playing, _)
			{
				channel = playing;
				channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
			}, function(buffer)
				{
					// All of it was heard, and nobody was asked again after the end
					var expected = [for (i in 1...buffers + 1) i * 100 + "x2048"].join(" ");
					Assert.equals(expected, levels(buffer, 0).split(" 0x")[0]);
					Assert.same([for (i in 0...buffers + 1) i * COUNT], positions);
					Assert.equals(1, completed);
					Assert.equals(0, channel.position);
					next();
				});
		}
		next();
	}

	// With fewer than 2048 samples, Flash plays them and ends the sound
	@:timeout(10000)
	public function test_shortEnd(async:Async)
	{
		var cases = [for (last in [1, 100, 2047]) for (buffers in 0...4) {buffers: buffers, last: last}];
		function next()
		{
			var item = cases.shift();
			if (item == null)
			{
				async.done();
				return;
			}
			positions = [];
			var completed = 0;
			var channel:SoundChannel = null;
			render(generateShort(item.buffers, item.last), 9, null, function(playing, _)
			{
				channel = playing;
				channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
			}, function(buffer)
				{
					// All of it was heard, then silence, and nobody was asked again after the end
					var expected = [for (i in 1...item.buffers + 1) i * 100 + "x2048"].concat([(item.buffers + 1) * 100 + "x" + item.last, "0"]).join(" ");
					for (side in 0...2)
						Assert.equals(expected, ~/x[0-9]+$/.replace(levels(buffer, side), ""));
					Assert.same([for (i in 0...item.buffers + 1) i * COUNT], positions);
					Assert.equals(1, completed);
					Assert.equals(0, channel.position);
					Assert.equals(0, SoundMixer.__soundChannels.length);
					next();
				});
		}
		next();
	}

	// The silence that fills the last buffer is no part of the sound
	@:timeout(10000)
	public function test_positionInShortEnd(async:Async)
	{
		var found:Array<{time:Int, position:Float}> = [];
		render(generateShort(1, 1000), 7, null, function(channel, context)
		{
			for (i in 0...24)
			{
				var time = i * 512 + 256;
				at(context, time, function() found.push({time: time, position: channel.position * RATE / 1000}));
			}
		}, function(buffer)
			{
				var data = buffer.getChannelData(0);
				var first = 0;
				while (data[first] == 0)
					first++;
				var checked = 0;
				for (item in found)
				{
					var expected = Math.min(item.time - first, COUNT + 1000);
					if (expected < 0 || item.time - first >= COUNT * 2) continue;
					checked++;
					Assert.floatEquals(expected, item.position, 128.1, item.position + " at " + item.time);
				}
				Assert.equals(8, checked);
				async.done();
			});
	}

	// What a browser can take at a time
	public function test_wrongCount()
	{
		function start(count:Int):SoundChannel
		{
			return playIn(new OfflineAudioContext(2, 128, RATE), generate(1, 0, 0, count));
		}

		for (count in [2049, 3000, 8193, 16384])
		{
			Assert.raises(function() start(count));
			SoundMixer.stopAll();
		}
		for (count in [1, 2047, 2048])
			Assert.equals(2048, start(count).__processor.bufferSize);
		Assert.equals(4096, start(4096).__processor.bufferSize);
		Assert.equals(8192, start(8192).__processor.bufferSize);
	}

	// The browser's buffers stay as long as the first one, so one that is shorter leaves silence behind it
	@:timeout(10000)
	public function test_shorterBuffer(async:Async)
	{
		var counts = [4096, 2048, 4096];
		var sound = new Sound();
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			if (counts.length > 0) for (i in 0...counts.shift() * 2)
				event.data.writeFloat(0.1 * (3 - counts.length));
		});
		render(sound, 12, null, null, function(buffer)
		{
			Assert.equals("100x4096 200x2048 0x2048 300x4096 0", ~/x[0-9]+$/.replace(levels(buffer, 0), ""));
			async.done();
		});
	}

	/**
		Where a sound is, against what the browser plays then. The browser's
		clock moves on by 128 samples at a time.
	**/
	@:timeout(10000)
	public function test_position(async:Async)
	{
		var found:Array<{time:Int, position:Float}> = [];
		render(generate(4, 0.1, 0.1), 8, null, function(channel, context)
		{
			for (i in 0...12)
			{
				var time = i * 1024 + 512;
				at(context, time, function() found.push({time: time, position: channel.position * RATE / 1000}));
			}
		}, function(buffer)
			{
				var data = buffer.getChannelData(0);
				var first = 0;
				while (data[first] == 0)
					first++;
				Assert.equals(12, found.length);
				for (item in found)
				{
					var expected = item.time - first;
					if (expected < 0) expected = 0;
					if (expected < COUNT * 4) Assert.floatEquals(expected, item.position, 128.1, item.position + " at " + item.time);
				}
				async.done();
			});
	}

	@:timeout(10000)
	public function test_stopInListener(async:Async)
	{
		var sound = new Sound();
		var channel:SoundChannel = null;
		var calls = 0, completed = 0;
		sound.addEventListener(SampleDataEvent.SAMPLE_DATA, function(event:SampleDataEvent)
		{
			calls++;
			// Without samples, which would be the end of the sound otherwise
			if (calls == 3)
			{
				channel.stop();
				return;
			}
			for (i in 0...COUNT * 2)
				event.data.writeFloat(0.1);
		});
		render(sound, 8, null, function(playing, _)
		{
			channel = playing;
			channel.addEventListener(Event.SOUND_COMPLETE, function(_) completed++);
		}, function(_)
			{
				Assert.equals(3, calls);
				Assert.equals(0, completed);
				async.done();
			});
	}
	#end
}

#if (!js && lime_openal)
// Stands in for the audio device: `finish()` plays buffers to their end
private class FakeOutput extends OpenALAudioContext
{
	public var gain:Float;
	public var offset:Int;
	public var isPlaying:Bool;
	public var isDeleted:Bool;
	public var source:ALSource;
	public var starts:Int;
	public var bufferCalls:Int;
	public var hasDevice:Bool;
	// The samples of the newest buffer
	public var written:Array<Int>;
	// The first sample of each buffer that waits or plays, and of each that is done
	public var queue:Array<{buffer:ALBuffer, first:Int}>;
	public var finished:Array<Int>;

	private var contents:Array<{buffer:ALBuffer, first:Int}>;
	private var processed:Int;

	public function reset():Void
	{
		gain = 1;
		offset = 0;
		isPlaying = false;
		isDeleted = false;
		starts = 0;
		bufferCalls = 0;
		hasDevice = true;
		written = [];
		queue = [];
		finished = [];
		contents = [];
		processed = 0;
	}

	public function finish(count:Int):Void
	{
		for (i in processed...processed + count)
			finished.push(queue[i].first);
		processed += count;
		if (processed == queue.length) isPlaying = false;
	}

	// The newest samples as they leave the source, in thousandths
	public function heard():String
	{
		return Math.round(written[0] * gain / 32.768) + " " + Math.round(written[1] * gain / 32.768);
	}

	public override function createSource():ALSource
	{
		return source = hasDevice ? cast 1 : null;
	}

	public override function genBuffers(n:Int):Array<ALBuffer>
	{
		return [for (i in 0...n) cast i + 10];
	}

	public override function sourcef(source:ALSource, param:Int, value:Float):Void
	{
		Assert.notNull(source);
		if (param == AL.GAIN)
		{
			// What OpenAL takes
			Assert.isTrue(value >= 0 && value <= 1, "gain " + value);
			gain = value;
		}
	}

	public override function source3f(source:ALSource, param:Int, value1:Float, value2:Float, value3:Float):Void
	{
		Assert.notNull(source);
	}

	public override function bufferData(buffer:ALBuffer, format:Int, data:ArrayBufferView, size:Int, freq:Int):Void
	{
		Assert.isFalse(isDeleted);
		Assert.equals(AL.FORMAT_STEREO16, format);
		Assert.equals(44100, freq);
		bufferCalls++;
		written = [];
		for (i in 0...size >> 1)
		{
			var value = data.buffer.getUInt16(i * 2);
			written.push(value > 32767 ? value - 65536 : value);
		}
		// Every sample is the same, up to the last one
		Assert.equals(written[0], written[written.length - 2]);
		Assert.equals(written[1], written[written.length - 1]);
		contents = contents.filter(function(item) return item.buffer != buffer);
		contents.push({buffer: buffer, first: written[0]});
	}

	public override function sourceQueueBuffer(source:ALSource, buffer:ALBuffer):Void
	{
		for (item in contents)
			if (item.buffer == buffer) queue.push(item);
	}

	public override function sourceQueueBuffers(source:ALSource, nb:Int, buffers:Array<ALBuffer>):Void
	{
		for (i in 0...nb)
			sourceQueueBuffer(source, buffers[i]);
	}

	public override function sourceUnqueueBuffers(source:ALSource, nb:Int):Array<ALBuffer>
	{
		// Only when there are some
		Assert.isTrue(nb > 0);
		Assert.equals(processed, nb);
		processed = 0;
		return [for (item in queue.splice(0, nb)) item.buffer];
	}

	public override function getSourcei(source:ALSource, param:Int):Dynamic
	{
		Assert.notNull(source);
		return switch (param)
		{
			case AL.BUFFERS_PROCESSED: processed;
			case AL.SAMPLE_OFFSET: offset;
			case AL.SOURCE_STATE: isPlaying ? AL.PLAYING : AL.STOPPED;
			default: 0;
		}
	}

	public override function sourcePlay(source:ALSource):Void
	{
		Assert.notNull(source);
		Assert.isFalse(isDeleted);
		isPlaying = true;
		starts++;
	}

	public override function sourceStop(source:ALSource):Void
	{
		isPlaying = false;
	}

	public override function deleteSource(source:ALSource):Void
	{
		isDeleted = true;
	}

	public override function deleteBuffers(buffers:Array<ALBuffer>):Void {}
}
#end
#end

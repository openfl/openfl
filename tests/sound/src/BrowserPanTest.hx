package;

#if (js && html5 && lime_howlerjs)
import haxe.Timer;
import haxe.crypto.Base64;
import js.html.audio.AudioBuffer;
import js.html.audio.OfflineAudioContext;
import lime.media.AudioSource;
import lime.media.howlerjs.Howl;
import lime.media.howlerjs.Howler;
import openfl.media.Sound;
import openfl.media.SoundChannel;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import openfl.utils.ByteArray;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	The volume and the pan of sounds from files in the browser.

	The two sides of a stereo sound are as loud as AIR's `leftToLeft` and
	`rightToRight` say: the square root of 1 - pan on the left, that of
	1 + pan on the right, and nothing of one side is heard on the other. A
	mono sound is one with the same on both sides, as AIR's `extract()` gives
	it. AIR plays nothing on a machine without an audio device, so what is
	heard there could not be recorded. Here Howler plays into an
	`OfflineAudioContext`, which gives the samples it would play.
**/
@:access(lime.media.AudioBuffer)
@:access(lime.media.AudioSource)
@:access(lime._internal.backend.html5.HTML5AudioSource)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundChannel)
class BrowserPanTest extends Test
{
	private static inline var RATE:Int = 44100;
	// The browser stops an OfflineAudioContext only between blocks of so many samples
	private static inline var BLOCK:Int = 128;

	private var context:OfflineAudioContext;
	private var saved:Dynamic;

	public function setup()
	{
		var howler:Dynamic = Howler;
		// Makes its own context, if it has none yet
		Howler.volume(1);
		saved = {ctx: howler.ctx, masterGain: howler.masterGain, state: howler.state, autoSuspend: howler.autoSuspend};
		context = new OfflineAudioContext(2, BLOCK * 64, RATE);
		howler.ctx = context;
		howler.masterGain = context.createGain();
		howler.masterGain.connect(context.destination);
		howler.state = "running";
		howler.autoSuspend = false;
	}

	public function teardown()
	{
		SoundMixer.stopAll();
		SoundMixer.soundTransform = new SoundTransform();
		for (field in Reflect.fields(saved))
			Reflect.setField(Howler, field, Reflect.field(saved, field));
	}

	// A sound of one second with the same level from first to last on each side
	private function sound(levels:Array<Float>):Sound
	{
		var bytes = new ByteArray();
		bytes.endian = LITTLE_ENDIAN;
		for (i in 0...RATE)
			for (level in levels)
				bytes.writeFloat(level);
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, RATE, "float", levels.length == 2);
		return sound;
	}

	private function stereo():Sound
	{
		return sound([0.4, 0.2]);
	}

	private static function howlOf(sound:Sound):Dynamic
	{
		return sound.__buffer.__srcHowl;
	}

	// Calls back once the browser has decoded it, and Howler has done all that waited for it
	private function loaded(sound:Sound, callback:Void->Void):Void
	{
		var howl = howlOf(sound);
		var tries = 0;
		function check()
		{
			if ((howl.state() == "loaded" && howl._queue.length == 0) || ++tries == 100) callback();
			else Timer.delay(check, 5);
		}
		check();
	}

	private function at(block:Int, change:Void->Void):Void
	{
		// Haxe's class lacks this one
		var context:Dynamic = context;
		context.suspend(block * BLOCK / RATE).then(function(_)
		{
			change();
			context.resume();
		});
	}

	// What is heard, in thousandths, in the middle of a block
	private function heard(buffer:AudioBuffer, block:Int):String
	{
		var time = block * BLOCK + (BLOCK >> 1);
		return Math.round(buffer.getChannelData(0)[time] * 1000) + " " + Math.round(buffer.getChannelData(1)[time] * 1000);
	}

	private function render(callback:AudioBuffer->Void):Void
	{
		context.startRendering().then(callback, function(error) Assert.fail(Std.string(error)));
	}

	// Sets each transform in turn while the sound plays, and says what is heard of each
	private function hear(sound:Sound, transforms:Array<SoundTransform>, callback:Array<String>->Void):Void
	{
		loaded(sound, function()
		{
			var channel = sound.play(0, 0, transforms[0]);
			for (i in 1...transforms.length)
				at(i * 4, function() channel.soundTransform = transforms[i]);
			render(function(buffer) callback([for (i in 0...transforms.length) heard(buffer, i * 4 + 2)]));
		});
	}

	private function pans(volume:Float, pans:Array<Float>):Array<SoundTransform>
	{
		return [for (pan in pans) new SoundTransform(volume, pan)];
	}

	@:timeout(5000)
	public function test_pan(async:Async)
	{
		hear(stereo(), pans(1, [0, 1, -1, 0.25, -0.25, 0.5, 3, -3, 0]), function(levels)
		{
			Assert.same(["400 200", "0 283", "566 0", "346 224", "447 173", "283 245", "0 283", "566 0", "400 200"], levels);
			async.done();
		});
	}

	@:timeout(5000)
	public function test_panAtStart(async:Async)
	{
		hear(stereo(), pans(1, [1, 0]), function(levels)
		{
			Assert.same(["0 283", "400 200"], levels);
			async.done();
		});
	}

	@:timeout(5000)
	public function test_volume(async:Async)
	{
		hear(stereo(), pans(0.5, [0, 1, -1]).concat(pans(0, [1])), function(levels)
		{
			Assert.same(["200 100", "0 141", "283 0", "0 0"], levels);
			async.done();
		});
	}

	// Flash makes a sound louder than it is
	@:timeout(5000)
	public function test_volumeAbove1(async:Async)
	{
		hear(stereo(), pans(2, [0, 1]).concat(pans(0.5, [0])).concat(pans(3, [0])).concat(pans(1, [0])), function(levels)
		{
			Assert.same(["800 400", "0 566", "200 100", "1200 600", "400 200"], levels);
			async.done();
		});
	}

	@:timeout(5000)
	public function test_volumeAbove1InLoops(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			var channel = stereo.play(0, 2, new SoundTransform(0.5));
			at(4, function() channel.soundTransform = new SoundTransform(2));
			at(8, function() channel.__audioSource.__backend.howl_onEnd());
			render(function(buffer)
			{
				Assert.equals("200 100", heard(buffer, 2));
				Assert.equals("800 400", heard(buffer, 6));
				Assert.equals("800 400", heard(buffer, 10));
				async.done();
			});
		});
	}

	// The last volume counts, whichever way each was set
	@:timeout(5000)
	public function test_volumesWhileLoading(async:Async)
	{
		var sounds = [stereo(), stereo()];
		var channel = sounds[0].play(0, 0, new SoundTransform(0.25));
		channel.soundTransform = new SoundTransform(0.5);
		channel.soundTransform = new SoundTransform(2);
		channel = sounds[1].play(0, 0, new SoundTransform(3));
		channel.soundTransform = new SoundTransform(2);
		channel.soundTransform = new SoundTransform(0.5);
		loaded(sounds[0], function() loaded(sounds[1], function() render(function(buffer)
		{
			// Both at once: 800 400 and 200 100
			Assert.equals("1000 500", heard(buffer, 2));
			async.done();
		})));
	}

	@:timeout(5000)
	public function test_mixer(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			SoundMixer.soundTransform = new SoundTransform(0.5, 0.5);
			stereo.play(0, 0, new SoundTransform(1, -0.5));
			at(4, function() SoundMixer.soundTransform = new SoundTransform(0.5, -0.5));
			at(8, function() SoundMixer.soundTransform = new SoundTransform());
			at(12, function() SoundMixer.soundTransform = new SoundTransform(0.5, 1));
			render(function(buffer)
			{
				Assert.equals("173 87", heard(buffer, 2));
				Assert.equals("300 50", heard(buffer, 6));
				Assert.equals("490 141", heard(buffer, 10));
				Assert.equals("0 100", heard(buffer, 14));
				async.done();
			});
		});
	}

	@:timeout(5000)
	public function test_mono(async:Async)
	{
		hear(sound([0.4]), pans(1, [0, 1, -1, 0.25]).concat(pans(0.5, [0, -0.5])), function(levels)
		{
			Assert.same(["400 400", "0 566", "566 0", "346 447", "200 200", "245 141"], levels);
			async.done();
		});
	}

	// Lime starts another sound of Howler's for each loop
	@:timeout(5000)
	public function test_loops(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			var channel = stereo.play(0, 3, new SoundTransform(1, 1));
			var backend = channel.__audioSource.__backend;
			var id = backend.id;
			at(4, function() backend.howl_onEnd());
			at(8, function() channel.soundTransform = new SoundTransform(1, -0.5));
			at(12, function() backend.howl_onEnd());
			at(16, function() backend.howl_onEnd());
			render(function(buffer)
			{
				Assert.notEquals(id, backend.id);
				Assert.equals("0 283", heard(buffer, 2));
				Assert.equals("0 283", heard(buffer, 6));
				Assert.equals("490 141", heard(buffer, 10));
				Assert.equals("490 141", heard(buffer, 14));
				Assert.equals("0 0", heard(buffer, 18));
				async.done();
			});
		});
	}

	// Channels of one sound share what Howler loaded, and Howler uses what it made for one that ended again
	@:timeout(5000)
	public function test_channels(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			var first = stereo.play(0, 0, new SoundTransform(1, 1));
			var second:SoundChannel = null;
			at(4, function() second = stereo.play(0, 0, new SoundTransform(1, -1)));
			at(8, function() first.stop());
			at(12, function() stereo.play());
			at(16, function() second.stop());
			render(function(buffer)
			{
				Assert.equals("0 283", heard(buffer, 2));
				Assert.equals("566 283", heard(buffer, 6));
				Assert.equals("566 0", heard(buffer, 10));
				Assert.equals("966 200", heard(buffer, 14));
				Assert.equals("400 200", heard(buffer, 18));
				async.done();
			});
		});
	}

	@:timeout(5000)
	public function test_position(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			var channel = stereo.play(0, 0, new SoundTransform(1, 1));
			at(4, function() channel.position = 500);
			render(function(buffer)
			{
				Assert.equals("0 283", heard(buffer, 2));
				Assert.equals("0 283", heard(buffer, 6));
				async.done();
			});
		});
	}

	/**
		A sound that is played while the browser still decodes it is heard
		once it has, with what was set in the meantime.
	**/
	@:timeout(5000)
	public function test_playedWhileLoading(async:Async)
	{
		var sounds = [stereo(), stereo(), sound([0.4])];
		var expected = ["0 141", "141 122", "0 283"];
		Assert.equals("loading", howlOf(sounds[0]).state());
		sounds[0].play(0, 0, new SoundTransform(0.5, 1));
		sounds[1].play().soundTransform = new SoundTransform(0.5, 0.5);
		sounds[2].play(0, 0, new SoundTransform(0.5, 1));
		// One at a time, each is heard alone
		loaded(sounds[0], function() loaded(sounds[1], function() loaded(sounds[2], function()
		{
			howlOf(sounds[1]).volume(0);
			howlOf(sounds[2]).volume(0);
			for (i in 1...3)
			{
				at(i * 4, function()
				{
					howlOf(sounds[i - 1]).volume(0);
					howlOf(sounds[i]).volume(0.5);
				});
			}
			render(function(buffer)
			{
				for (i in 0...3)
					Assert.equals(expected[i], heard(buffer, i * 4 + 2));
				for (sound in sounds)
					Assert.equals(0, howlOf(sound)._queue.length);
				async.done();
			});
		})));
	}

	// Howler gives what it made for a sound that ended to the next one, before the channel hears that it ended
	@:timeout(5000)
	public function test_transformAtTheEnd(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			var channel = stereo.play(0, 0, new SoundTransform(1, 1));
			at(4, function()
			{
				howlOf(stereo)._ended(howlOf(stereo)._soundById(channel.__audioSource.__backend.id));
				stereo.play();
				channel.soundTransform = new SoundTransform(1, -1);
			});
			render(function(buffer)
			{
				Assert.equals("0 283", heard(buffer, 2));
				Assert.equals("400 200", heard(buffer, 6));
				async.done();
			});
		});
	}

	/**
		Without Web Audio, Howler has nothing to pan with, and an audio element
		throws an error for a volume above 1. The browser may let it play or
		not, as it waits for the user to click.
	**/
	@:timeout(5000)
	public function test_audioElement(async:Async)
	{
		var file = "data:audio/wav;base64," + Base64.encode(Sound.__toWave(sound([0, 0]).__buffer));
		var buffer = new lime.media.AudioBuffer();
		var howl:Dynamic = new Howl({src: [file], html5: true});
		buffer.src = howl;
		var channel = Sound.fromAudioBuffer(buffer).play(0, 0, new SoundTransform(2, 1));
		for (item in (howl._queue : Array<Dynamic>))
			Assert.notEquals("pos", item.event);

		var node = howl._sounds[0]._node;
		var tries = 0;
		function check()
		{
			if ((howl.state() != "loaded" || howl._playLock) && ++tries < 40)
			{
				Timer.delay(check, 5);
				return;
			}

			Assert.equals("loaded", howl.state());
			Assert.equals(1, node.volume);
			channel.soundTransform = new SoundTransform(0.25, -1);
			Assert.equals(0.25, node.volume);
			Assert.floatEquals(-1, channel.soundTransform.pan, 1e-12);
			channel.soundTransform = new SoundTransform(3);
			Assert.equals(1, node.volume);
			Assert.equals(3, channel.soundTransform.volume);
			async.done();
		}
		check();
	}

	// What a source was told before a channel takes it
	public function test_source()
	{
		var source = new AudioSource(stereo().__buffer, 0, 500, 2);
		new SoundChannel(stereo(), source);
		Assert.equals(500, source.length);
		Assert.equals(2, source.loops);
	}

	// Until the user clicks, the browser plays nothing, and Howler starts the sound when it may
	@:timeout(5000)
	public function test_playedBeforeAllowed(async:Async)
	{
		var stereo = stereo();
		loaded(stereo, function()
		{
			(Howler : Dynamic).state = "suspended";
			(context : Dynamic).resume = function() return js.lib.Promise.resolve();
			stereo.play(0, 0, new SoundTransform(1, 1));
			Assert.isTrue(howlOf(stereo)._sounds[0]._paused);
			Timer.delay(function() loaded(stereo, function() render(function(buffer)
			{
				Assert.equals("0 283", heard(buffer, 2));
				async.done();
			})), 20);
		});
	}
}
#end

package;

import openfl.errors.Error;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.ProgressEvent;
import openfl.media.Sound;
import openfl.media.SoundChannel;
import openfl.media.SoundMixer;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;
#if (lime && !flash)
import haxe.io.Bytes;
import lime.app.Application;
import lime.media.AudioBuffer;
import lime.utils.UInt8Array;
#end

/**
	What the `extract` tests expect was read from Adobe AIR 32. AIR takes
	sound files of 5.5, 11, 22 and 44 kHz with the samples these tests use out
	of a SWF; no build for AIR can make them, so those tests are not run there.
**/
@:access(lime.app.Application)
@:access(lime.media.AudioBuffer)
@:access(openfl.media.Sound)
@:access(openfl.media.SoundChannel)
@:access(openfl.media.SoundMixer)
class SoundTest extends Test
{
	public function test_bytesLoaded()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.bytesLoaded;

		Assert.notNull(exists);
	}

	public function test_bytesTotal()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.bytesTotal;

		Assert.notNull(exists);
	}

	public function test_id3()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.id3;

		Assert.notNull(exists);
	}

	public function test_isBuffering()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.isBuffering;

		Assert.notNull(exists);
	}

	public function test_length()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.length;

		Assert.notNull(exists);
	}

	public function test_isURLInaccessible()
	{
		// as in AIR 32
		Assert.isFalse(new Sound().isURLInaccessible);
	}

	public function test_url()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.url;

		Assert.isNull(exists);
	}

	public function test_new_()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		Assert.notNull(sound);
	}

	public function test_close()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.close;

		Assert.notNull(exists);
	}

	#if (lime && !flash)
	private function loadMissing(log:Array<String>, onOpen:Sound->Void):Sound
	{
		var sound = new Sound();
		for (type in ["open", "progress", "complete", "ioError"])
		{
			sound.addEventListener(type, function(event:Dynamic)
			{
				log.push(event.type);
				if (event.type == "open" && onOpen != null) onOpen(sound);
			});
		}
		sound.load(new openfl.net.URLRequest("missing.ogg"));
		return sound;
	}

	public function test_closeInOpenListener()
	{
		// No event comes after close(), and the sound can load again
		var log = [];
		var sound = loadMissing(log, function(sound)
		{
			sound.close();
			Assert.isFalse(@:privateAccess sound.__urlLoading);
		});
		Assert.equals("open", log.join(" "));
		sound.close();
		Assert.equals("open", log.join(" "));
	}

	#if sys
	// A sound whose file is on its way until AudioBuffer_onURLLoad() is called
	private function loading(log:Array<String>):Sound
	{
		var sound = new Sound();
		sound.__urlLoading = true;
		for (type in ["progress", "complete", "ioError"])
		{
			sound.addEventListener(type, function(event:Dynamic) log.push(event.type));
		}
		return sound;
	}

	private function second():AudioBuffer
	{
		var buffer = new AudioBuffer();
		buffer.bitsPerSample = 16;
		buffer.channels = 1;
		buffer.sampleRate = 44100;
		buffer.data = UInt8Array.fromBytes(Bytes.alloc(88200));
		return buffer;
	}

	public function test_closeInListener()
	{
		var before = SoundMixer.__soundChannels.length;
		for (type in ["progress", "complete"])
		{
			var log = [];
			var sound = loading(log);
			var channel = sound.play();
			sound.addEventListener(type, function(_) sound.close());
			sound.AudioBuffer_onURLLoad(second());
			Assert.equals(type == "progress" ? "progress" : "progress complete", log.join(" "));
			Assert.isFalse(channel.__isValid == true);
			Assert.isNull(sound.__buffer);
			Assert.equals(before, SoundMixer.__soundChannels.length);
		}
	}

	public function test_loadInListener()
	{
		// What waits for the second load doesn't play the first one
		var log = [];
		var sound = loading(log);
		var first = sound.play();
		var other:SoundChannel = null;
		sound.addEventListener("complete", function(_)
		{
			if (other != null) return;
			sound.close();
			sound.__urlLoading = true;
			other = sound.play();
		});
		sound.AudioBuffer_onURLLoad(second());
		Assert.isFalse(first.__isValid == true);
		Assert.isFalse(other.__isValid == true);
		var buffer = second();
		sound.AudioBuffer_onURLLoad(buffer);
		Assert.isFalse(first.__isValid == true);
		Assert.isTrue(other.__isValid);
		Assert.equals(buffer, other.__audioSource.buffer);
		other.stop();
	}

	public function test_stopWhileLoading()
	{
		var before = SoundMixer.__soundChannels.length;
		for (all in [false, true])
		{
			var log = [];
			var sound = loading(log);
			var channel = sound.play();
			var other = sound.play();
			if (all) SoundMixer.stopAll();
			else
				channel.stop();
			sound.AudioBuffer_onURLLoad(second());
			Assert.equals("progress complete", log.join(" "));
			Assert.isFalse(channel.__isValid == true);
			Assert.isNull(channel.__audioSource);
			Assert.equals(!all, other.__isValid == true);
			other.stop();
			Assert.equals(before, SoundMixer.__soundChannels.length);
		}
	}

	public function test_playTwiceWhileLoading()
	{
		var sound = loading([]);
		var first = sound.play();
		var second = sound.play(250);
		sound.AudioBuffer_onURLLoad(this.second());
		Assert.isTrue(first.__isValid);
		Assert.isTrue(second.__isValid);
		Assert.equals(0, first.__audioSource.offset);
		Assert.equals(250, second.__audioSource.offset);
		first.stop();
		second.stop();
	}

	public function test_loadFails()
	{
		// No channel is used up, however often it happens
		var before = SoundMixer.__soundChannels.length;
		for (i in 0...SoundMixer.MAX_ACTIVE_CHANNELS + 1)
		{
			var log = [];
			var sound = loading(log);
			Assert.notNull(sound.play());
			Assert.notNull(sound.play());
			sound.AudioBuffer_onURLLoad(null);
			Assert.equals("ioError", log.join(" "));
			Assert.equals(before, SoundMixer.__soundChannels.length);
		}
	}
	#end

	#if (lime_cffi || lime_howlerjs)
	/**
		A listener of `open` that closes the sound and loads another file.
		Both files are there and are loaded for real, and nothing may come of
		the first one.
	**/
	@:timeout(20000)
	public function test_loadInOpenListener(async:Async)
	{
		// The second one still plays when it is looked at
		var urls = [createFile(8820), createFile(88200)];
		var log = [];
		var channel:SoundChannel = null;
		var sound = new Sound();

		function check():Void
		{
			Assert.equals("open open complete", log.join(" "));
			Assert.equals(urls[1], sound.url);
			Assert.floatEquals(2000, sound.length, 1);
			Assert.isTrue(channel.__isValid);
			Assert.equals(sound.__buffer, channel.__audioSource.buffer);
			channel.stop();
			sound.close();
			#if sys
			for (url in urls)
				sys.FileSystem.deleteFile(url);
			#end
			async.done();
		}

		for (type in ["open", "complete", "ioError"])
		{
			sound.addEventListener(type, function(event:Dynamic) log.push(event.type));
		}
		sound.addEventListener(Event.OPEN, function(_)
		{
			if (log.length > 1) return;
			sound.close();
			sound.load(new openfl.net.URLRequest(urls[1]));
			channel = sound.play();
		});
		#if sys
		// Lime loads files with the events of an Application, and there is none when hxp alone runs the tests. This is no
		// whole one, which would open the audio device, and it is there for these loads only.
		var application:Application = null;
		if (Application.current == null)
		{
			application = Type.createEmptyInstance(Application);
			application.onUpdate = new lime.app.Event<Int->Void>();
			#if (lime >= "8.4.0")
			application.__onDeliver = new lime.app.Event<Void->Void>();
			#end
			Application.current = application;
		}
		#end
		sound.load(new openfl.net.URLRequest(urls[0]));

		#if sys
		if (application != null)
		{
			var end = Sys.time() + 15;
			var isOver = false;
			while (Sys.time() < end)
			{
				application.onUpdate.dispatch(5);
				Sys.sleep(0.005);
				// Once one has come, the other one has time to come too
				if (log.length > 2 && !isOver)
				{
					isOver = true;
					end = Sys.time() + 0.4;
				}
			}
			Application.current = null;
			check();
			return;
		}
		#end
		var timer = new haxe.Timer(20);
		var waits = 0;
		timer.run = function()
		{
			// Once one has come, the other one has time to come too
			if (log.length > 2) waits++;
			if (waits < 20) return;
			timer.stop();
			check();
		};
	}

	private function createFile(count:Int):String
	{
		var wave = waveFile(1, count);
		var bytes = Bytes.alloc(wave.length);
		for (i in 0...bytes.length)
			bytes.set(i, wave.readUnsignedByte());
		#if sys
		var folder = Sys.getEnv(Sys.systemName() == "Windows" ? "TEMP" : "TMPDIR");
		var path = haxe.io.Path.join([folder != null ? folder : "/tmp", "openfl-sound-" + Std.random(0x3FFFFFFF) + ".wav"]);
		sys.io.File.saveBytes(path, bytes);
		return path;
		#else
		return "data:audio/wav;base64," + haxe.crypto.Base64.encode(bytes);
		#end
	}
	#end

	#if (js && html5)
	@:timeout(10000)
	public function test_closeWhileLoading(async:Async)
	{
		var log = [];
		var channels = @:privateAccess openfl.media.SoundMixer.__soundChannels;
		var before = channels.length;
		var sound = loadMissing(log, null);
		sound.play();
		Assert.equals(before + 1, channels.length);
		sound.close();
		Assert.equals(before, channels.length);

		// one that is left alone says when it failed, which the closed one, asked for before it, never does
		var otherLog = [];
		var other:Sound = null;
		other = loadMissing(otherLog, null);
		other.addEventListener(IOErrorEvent.IO_ERROR, function(_)
		{
			haxe.Timer.delay(function()
			{
				Assert.equals("open ioError", otherLog.join(" "));
				Assert.equals("open", log.join(" "));
				async.done();
			}, 50);
		});
	}
	#end
	#end

	public function test_load()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.load;

		Assert.notNull(exists);
	}

	public function test_load_null()
	{
		var sound = new Sound();
		var opened = false;
		sound.addEventListener(Event.OPEN, function(_) opened = true);
		sound.load(null);
		Assert.isFalse(opened);
		Assert.isNull(sound.url);
	}

	public function test_loadCompressedDataFromByteArray()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.loadCompressedDataFromByteArray;

		Assert.notNull(exists);
	}

	public function test_loadPCMFromByteArray()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.loadPCMFromByteArray;

		Assert.notNull(exists);
	}

	private function errorOf(call:Void->Void):Int
	{
		try
		{
			call();
		}
		catch (e:Dynamic)
		{
			var error = cast(e, Error);
			if (error.errorID == 2084) Assert.equals("Error #2084: The AMF encoding of the arguments cannot exceed 40K.", error.message);
			if (error.errorID == 2030) Assert.equals("Error #2030: End of file was encountered.", error.message);
			return error.errorID;
		}
		return 0;
	}

	private var ioErrors:Int = 0;

	private function errorOfCompressed(length:Int, position:Int, bytesLength:Int, shareable:Bool = false):Int
	{
		var bytes = new ByteArray();
		bytes.length = length;
		bytes.position = position;
		if (shareable) bytes.shareable = true;
		return errorOf(function()
		{
			var sound = new Sound();
			ioErrors = 0;
			sound.addEventListener("ioError", function(_) ioErrors++);
			sound.loadCompressedDataFromByteArray(bytes, bytesLength);
		});
	}

	#if !flash
	/**
		The sound's length in milliseconds, and -1 if it has none but an `ioError` event.
	**/
	private function lengthOfPCM(length:Int, position:Int, samples:Int, format:String = "float", stereo:Bool = true, rate:Float = 44100):Float
	{
		var bytes = new ByteArray();
		bytes.length = length;
		bytes.position = position;
		var sound = new Sound();
		ioErrors = 0;
		sound.addEventListener("ioError", function(_) ioErrors++);
		sound.loadPCMFromByteArray(bytes, samples, format, stereo, rate);
		return ioErrors > 0 ? -1 : sound.length;
	}
	#end

	private function errorOfPCM(length:Int, position:Int, samples:Int, format:String = "float", stereo:Bool = true, rate:Float = 44100,
			shareable:Bool = false):Int
	{
		var bytes = new ByteArray();
		bytes.length = length;
		bytes.position = position;
		if (shareable) bytes.shareable = true;
		return errorOf(function() new Sound().loadPCMFromByteArray(bytes, samples, format, stereo, rate));
	}

	public function test_loadCompressedDataErrors()
	{
		Assert.equals(0, errorOfCompressed(100, 0, 100));
		// Only what is left counts
		Assert.equals(0, errorOfCompressed(100, 50, 50));
		Assert.equals(2084, errorOfCompressed(100, 50, 51));
		#if flash
		Assert.equals(2007, errorOf(function() new Sound().loadCompressedDataFromByteArray(null, 0)));
		Assert.equals(2084, errorOfCompressed(0, 0, 0));
		Assert.equals(2084, errorOfCompressed(100, 0, 0));
		Assert.equals(2084, errorOfCompressed(100, 0, -1));
		Assert.equals(2084, errorOfCompressed(100, 0, 101));
		Assert.equals(2084, errorOfCompressed(100, 100, 1));
		#else
		// OpenFL has never thrown an error for these, and says that there is no sound
		var sound = new Sound();
		var errors = 0;
		sound.addEventListener("ioError", function(_) errors++);
		sound.loadCompressedDataFromByteArray(null, 0);
		sound.loadCompressedDataFromByteArray(null, 10);
		Assert.equals(2, errors);

		for (arguments in [[0, 0, 0], [0, 0, 1], [100, 0, 0], [100, 0, -1], [100, 50, 0], [100, 100, 1], [100, 100, 0]])
		{
			Assert.equals(0, errorOfCompressed(arguments[0], arguments[1], arguments[2]), arguments.join(" "));
			Assert.equals(1, ioErrors, arguments.join(" "));
		}
		// From the start, a length that is too large is all there is
		Assert.equals(0, errorOfCompressed(100, 0, 101));
		#end
	}

	#if !flash
	public function test_loadCompressedDataUnknown()
	{
		var bytes = new ByteArray();
		bytes.length = 100;
		var errors = 0;
		var sound = new Sound();
		sound.addEventListener("ioError", function(_) errors++);
		sound.loadCompressedDataFromByteArray(bytes, 100);
		Assert.equals(1, errors);
	}
	#end

	public function test_loadCompressedDataShareable()
	{
		// AIR looks at this before the length
		Assert.equals(3735, errorOfCompressed(100, 0, 100, true));
		Assert.equals(3735, errorOfCompressed(100, 0, 101, true));
		#if flash
		Assert.equals(3735, errorOfCompressed(0, 0, 0, true));
		Assert.equals(3735, errorOfCompressed(100, 0, -1, true));
		#end
	}

	public function test_loadPCMErrors()
	{
		Assert.equals(0, errorOfPCM(800, 0, 100));
		Assert.equals(0, errorOfPCM(800, 0, 100, "float", true, 2));
		Assert.equals(0, errorOfPCM(800, 0, 200, "short"));
		Assert.equals(0, errorOfPCM(800, 0, 400, "short", false));
		Assert.equals(0, errorOfPCM(800, 0, 200, "float", false));
		Assert.equals(0, errorOfPCM(800, 400, 50));
		Assert.equals(2030, errorOfPCM(800, 400, 51));
		Assert.equals(2030, errorOfPCM(800, 400, 100));
		Assert.equals(2084, errorOfPCM(800, 400, 101));

		#if flash
		Assert.equals(2007, errorOf(function() new Sound().loadPCMFromByteArray(null, 0, "x")));
		Assert.equals(2084, errorOfPCM(800, 0, 0));
		Assert.equals(3767, errorOfPCM(800, 0, -1));
		Assert.equals(2084, errorOfPCM(800, 0, 100, "float", true, 0));
		Assert.equals(2084, errorOfPCM(800, 0, -1, "float", true, 0));
		Assert.equals(2084, errorOfPCM(800, 0, 100, "float", true, 1));

		// The format comes before the length and the rate
		Assert.equals(2005, errorOfPCM(800, 0, 100, "x"));
		Assert.equals(2005, errorOfPCM(800, 0, 100, "Float"));
		Assert.equals(2005, errorOfPCM(800, 0, 0, "x"));
		Assert.equals(2005, errorOfPCM(800, 0, -1, "x"));
		Assert.equals(2005, errorOfPCM(800, 0, 100, "x", true, 0));

		Assert.equals(2084, errorOfPCM(800, 0, 201, "short"));
		Assert.equals(2084, errorOfPCM(800, 0, 401, "short", false));

		// Bytes enough for 16-bit samples but not for floats are another error
		Assert.equals(2030, errorOfPCM(800, 0, 101));
		Assert.equals(2030, errorOfPCM(800, 0, 200));
		Assert.equals(2084, errorOfPCM(800, 0, 201));
		Assert.equals(2030, errorOfPCM(800, 0, 201, "float", false));
		#else
		// OpenFL has never thrown an error for a ByteArray that is null, and says that there is no sound
		var sound = new Sound();
		var errors = 0;
		sound.addEventListener("ioError", function(_) errors++);
		sound.loadPCMFromByteArray(null, 0, "x");
		sound.loadPCMFromByteArray(null, 100);
		Assert.equals(2, errors);
		#end
	}

	#if !flash
	public function test_loadPCMAnyArguments()
	{
		// Flash throws an error for all of these but the first. OpenFL has never thrown one: another format is "short",
		// and there are as many samples as there is data for
		var second = 8 * 44100;
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 44100));
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 44101));
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 88200));
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 1000000));
		Assert.floatEquals(2000, lengthOfPCM(second, 0, 1000000, "short"));
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 44100, "x"));
		Assert.floatEquals(1000, lengthOfPCM(second, 0, 44100, "Float"));
		Assert.floatEquals(500, lengthOfPCM(second, 0, 22050, "x"));

		for (samples in [0, -1])
		{
			Assert.floatEquals(1000, lengthOfPCM(second, 0, samples));
			Assert.floatEquals(2000, lengthOfPCM(second, 0, samples, "x"));
			Assert.floatEquals(500, lengthOfPCM(second, second >> 1, samples));
			Assert.floatEquals(0, lengthOfPCM(second, second, samples));
			Assert.floatEquals(0, lengthOfPCM(0, 0, samples));
		}
		Assert.floatEquals(0, lengthOfPCM(0, 0, 100));
		for (rate in [0, 1, -1, Math.NaN])
		{
			Assert.equals(0, errorOfPCM(800, 0, 100, "float", true, rate), Std.string(rate));
			Assert.equals(0, errorOfPCM(800, 0, 0, "x", false, rate), Std.string(rate));
		}
		Assert.floatEquals(100000, lengthOfPCM(800, 0, 100, "float", true, 1));

		// Such a sound can be played
		for (samples in [0, 100])
		{
			for (rate in [0, 44100])
			{
				var bytes = new ByteArray();
				bytes.length = 800;
				var sound = new Sound();
				sound.loadPCMFromByteArray(bytes, samples, "float", true, rate);
				Assert.equals(0, errorOf(function()
				{
					var channel = sound.play();
					if (channel != null) channel.stop();
				}));
			}
		}
	}
	#end

	public function test_loadPCMShareable()
	{
		Assert.equals(0, errorOfPCM(800, 0, 100, "float", true, 44100, true));
		#if flash
		Assert.equals(2005, errorOfPCM(0, 0, 0, "x", true, 44100, true));
		Assert.equals(2084, errorOfPCM(0, 0, 0, "float", true, 44100, true));
		#end
	}

	public function test_play()
	{
		// TODO: Confirm functionality

		var sound = new Sound();
		var exists = sound.play;

		Assert.notNull(exists);
	}

	// Samples of the two sides from 32-bit floats: `left(i)` and its negative
	private function pcm(count:Int, left:Int->Float):Sound
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...count)
		{
			bytes.writeFloat(left(i));
			bytes.writeFloat(-left(i));
		}
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, count);
		return sound;
	}

	public function test_extractWithoutSamples()
	{
		var target = new ByteArray();
		var sound = new Sound();
		Assert.equals(0, sound.extract(target, 4));
		Assert.equals(0, sound.extract(null, 4));
		Assert.equals(0, target.length);
	}

	#if (!flash && lime >= "8.4.0")
	public function test_extractEmptyBuffer()
	{
		var target = new ByteArray();
		var sound = Sound.fromAudioBuffer(new AudioBuffer());
		Assert.equals(0, @:privateAccess sound.__getFrameRate());
		Assert.equals(0, sound.extract(target, 10));
		Assert.equals(0, target.length);
	}
	#end

	public function test_extractNullTarget()
	{
		Assert.equals(0, pcm(100, function(i) return 0.25).extract(null, 4));
	}

	#if (flash || lime >= "8.4.0")
	public function test_extractPCM()
	{
		// AIR plays loaded PCM 31 samples late, so this looks at what does not depend on that
		var sound = pcm(1000, function(i) return i < 500 ? 0.25 : 0.5);
		var target = new ByteArray();
		target.endian = Endian.LITTLE_ENDIAN;
		target.writeInt(7);
		target.writeInt(8);
		target.position = 4;

		Assert.equals(3, sound.extract(target, 3, 200));
		Assert.equals(4 + 3 * 8, target.position);
		Assert.equals(4 + 3 * 8, target.length);
		target.position = 0;
		Assert.equals(7, target.readInt());
		for (i in 0...3)
		{
			Assert.floatEquals(0.25, target.readFloat());
			Assert.floatEquals(-0.25, target.readFloat());
		}

		// In the target's own byte order
		target = new ByteArray();
		target.endian = Endian.BIG_ENDIAN;
		Assert.equals(1, sound.extract(target, 1, 700));
		target.position = 0;
		Assert.floatEquals(0.5, target.readFloat());
		Assert.floatEquals(-0.5, target.readFloat());
	}

	public function test_extractPosition()
	{
		var sound = pcm(1000, function(i) return i / 1024);
		var step = 1 / 1024;

		function first(length:Float, ?start:Float):Float
		{
			var target = new ByteArray();
			var count = start == null ? sound.extract(target, length) : sound.extract(target, length, start);
			target.position = 0;
			return count > 0 ? target.readFloat() : 0;
		}

		var start = first(5, 100);
		Assert.floatEquals(start + 5 * step, first(5), 0.0001);
		// Any negative position carries on, and a fraction is dropped
		Assert.floatEquals(start + 10 * step, first(2, -1), 0.0001);
		Assert.floatEquals(start + 12 * step, first(2.9, -7.5), 0.0001);
		Assert.floatEquals(start + 14 * step, first(1), 0.0001);
		Assert.floatEquals(start + 50 * step, first(1, 150.9), 0.0001);
	}

	public function test_extractCount()
	{
		var sound = pcm(1000, function(i) return i / 1024);

		function count(length:Float, ?start:Float):Float
		{
			var target = new ByteArray();
			var result = start == null ? sound.extract(target, length) : sound.extract(target, length, start);
			Assert.equals(Std.int(result) * 8, target.length);
			return result;
		}

		Assert.equals(5, count(5));
		Assert.equals(1000, count(1000, 0));
		Assert.equals(0, count(5));
		Assert.equals(1000, count(1001, 0));
		Assert.equals(1000, count(1e10, 0));
		Assert.equals(1000, count(Math.POSITIVE_INFINITY, 0));
		Assert.equals(2, count(5, 998));
		Assert.equals(0, count(5));
		Assert.equals(1, count(5, 999));
		Assert.equals(0, count(5, 1000));
		Assert.equals(0, count(5, 1001));
		#if !flash
		// AIR reads from somewhere in the sound when the position is no 32-bit integer
		Assert.equals(0, count(5, 1e10));
		#end
		// No length leaves the position where it was, at the end
		for (length in [0, -1, -7, Math.NaN])
		{
			Assert.equals(0, count(length, 2));
			Assert.equals(0, count(1));
		}
		// A length under 1 reads nothing, but moves it
		Assert.equals(0, count(0.9, 998));
		Assert.equals(2, count(5));
		// Not a number is the beginning
		Assert.equals(1000, count(2000, Math.NaN));
	}
	#end

	#if (flash || lime >= "8.4.0")
	public function test_loadPCMRounding()
	{
		// Floats, and the 32768ths that AIR makes of them
		var values = [
			0.5, 16384, -0.5, -16384, 1, 32767, -1, -32767, 2, 32767, -2, -32768, 0, 0, 100.4 / 32767, 100, 100.6 / 32767, 101, -100.4 / 32767, -100,
			-100.6 / 32767, -101, 20000.8 / 32768, 20000, -20000.8 / 32768, -20000
		];
		for (i in 0...values.length >> 1)
		{
			var target = new ByteArray();
			Assert.equals(1, pcm(1000, function(_) return values[i * 2]).extract(target, 1, 500));
			target.position = 0;
			Assert.floatEquals(values[i * 2 + 1], target.readFloat() * 32768, 0.001);
		}
	}

	public function test_loadPCMAgain()
	{
		// The bytes are read and left as they were
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...1000)
			bytes.writeFloat(0.25);
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, 1000, "float", false);
		#if !flash
		Assert.equals(0, bytes.position);
		#end
		Assert.equals(4000, bytes.length);
		bytes.position = 0;
		Assert.floatEquals(0.25, bytes.readFloat());
	}

	public function test_loadPCMByteOrder()
	{
		for (endian in [Endian.BIG_ENDIAN, Endian.LITTLE_ENDIAN])
		{
			for (format in ["float", "short"])
			{
				for (skipped in [0, 10])
				{
					var bytes = new ByteArray();
					bytes.endian = endian;
					for (i in 0...skipped)
						bytes.writeInt(0x7F7F7F7F);
					for (i in 0...1000)
					{
						if (format == "float")
						{
							bytes.writeFloat(0.25);
							// Too loud, which is cut to the loudest there is
							bytes.writeFloat(i % 2 == 0 ? -2 : 2);
						}
						else
						{
							bytes.writeShort(8192);
							bytes.writeShort(-4096);
						}
					}
					bytes.position = skipped * 4;

					var sound = new Sound();
					sound.loadPCMFromByteArray(bytes, 1000, format);
					var target = new ByteArray();
					Assert.equals(2, sound.extract(target, 2, 500));
					target.position = 0;
					Assert.floatEquals(0.25, target.readFloat());
					var right = target.readFloat();
					Assert.floatEquals(format == "float" ? 1 : 0.125, Math.abs(right), 0.0001);
				}
			}
		}
	}
	#end

	#if ((lime >= "8.4.0") && !flash)
	private function file(rate:Int, channels:Int, bitsPerSample:Int, count:Int, sample:Int->Int->Int):Sound
	{
		var size = bitsPerSample >> 3;
		var bytes = Bytes.alloc(count * channels * size);
		for (i in 0...count)
		{
			for (channel in 0...channels)
			{
				var position = (i * channels + channel) * size;
				if (size == 1) bytes.set(position, sample(i, channel));
				else
					bytes.setUInt16(position, sample(i, channel) & 0xFFFF);
			}
		}
		var buffer = new AudioBuffer();
		buffer.sampleRate = rate;
		buffer.channels = channels;
		buffer.bitsPerSample = bitsPerSample;
		buffer.data = UInt8Array.fromBytes(bytes);
		return Sound.fromAudioBuffer(buffer);
	}

	// What a call gives, and the samples it wrote for the left side in 32768ths
	private function extract(sound:Sound, length:Float, ?start:Float, right:Bool = false):String
	{
		var target = new ByteArray();
		var result = start == null ? sound.extract(target, length) : sound.extract(target, length, start);
		var samples = [];
		target.position = 0;
		while (target.bytesAvailable > 0)
		{
			var left = target.readFloat() * 32768;
			var other = target.readFloat() * 32768;
			samples.push(Math.round(right ? other : left));
		}
		if (samples.length > 12) samples = samples.slice(0, 5).concat(samples.slice(samples.length - 5));
		return result + "/" + Std.int(target.length / 8) + ": " + samples.join(" ");
	}

	public function test_extractFile44()
	{
		var sound = file(44100, 2, 16, 600, function(i, channel) return channel == 0 ? i + 1 : -i - 1);
		Assert.equals("8/8: 1 2 3 4 5 6 7 8", extract(sound, 8, 0));
		Assert.equals("7/7: 9 10 11 12 13 14 15", extract(sound, 7));
		Assert.equals("3/3: -101 -102 -103", extract(sound, 3, 100, true));
		Assert.equals("600/600: 1 2 3 4 5 596 597 598 599 600", extract(sound, 601, 0));
		Assert.equals("500/500: 101 102 103 104 105 596 597 598 599 600", extract(sound, 1200, 100));
	}

	public function test_extractFile22()
	{
		var sound = file(22050, 1, 16, 600, function(i, channel) return i + 1);
		Assert.equals("8/8: 1 1 2 2 3 3 4 4", extract(sound, 8, 0));
		// An odd length is cut to whole samples of the file, of which 1 is less than one
		Assert.equals("6/6: 5 5 6 6 7 7", extract(sound, 7));
		Assert.equals("0/0: ", extract(sound, 1));
		Assert.equals("8/8: 8 8 9 9 10 10 11 11", extract(sound, 9));
		// The position counts the samples of the file
		Assert.equals("8/8: 2 2 3 3 4 4 5 5", extract(sound, 8, 1));
		Assert.equals("4/4: 101 101 102 102", extract(sound, 4, 100, true));
		Assert.equals("1200/1200: 1 1 2 2 3 598 599 599 600 600", extract(sound, 1201, 0));
		// Cut short by the end, it counts the samples read
		Assert.equals("600/1200: 1 1 2 2 3 598 599 599 600 600", extract(sound, 1202, 0));
		Assert.equals("1/2: 600 600", extract(sound, 8, 599));
		Assert.equals("0/0: ", extract(sound, 8, 600));
	}

	public function test_extractFile11()
	{
		var sound = file(11025, 1, 16, 600, function(i, channel) return i + 1);
		Assert.equals("8/8: 1 1 1 1 2 2 2 2", extract(sound, 8, 0));
		Assert.equals("4/4: 3 3 3 3", extract(sound, 7));
		Assert.equals("596/596: 1 1 1 1 2 148 149 149 149 149", extract(sound, 599, 0));
		Assert.equals("2400/2400: 1 1 1 1 2 599 600 600 600 600", extract(sound, 2401, 0));
		Assert.equals("600/2400: 1 1 1 1 2 599 600 600 600 600", extract(sound, 8192, 0));
	}

	public function test_extractFile5()
	{
		for (rate in [5512, 5513])
		{
			var sound = file(rate, 1, 16, 600, function(i, channel) return i + 1);
			Assert.equals("8/8: 1 1 1 1 1 1 1 1", extract(sound, 8, 0));
			Assert.equals("0/0: ", extract(sound, 7));
			Assert.equals("16/16: 2 2 2 2 2 3 3 3 3 3", extract(sound, 16));
			Assert.equals("4792/4792: 1 1 1 1 1 599 599 599 599 599", extract(sound, 4799, 0));
			Assert.equals("600/4800: 1 1 1 1 1 600 600 600 600 600", extract(sound, 8192, 0));
		}
	}

	public function test_extractFile8Bit()
	{
		var sound = file(22050, 2, 8, 600, function(i, channel) return channel == 0 ? i % 127 + 129 : 127 - i % 127);
		Assert.equals("8/8: 256 256 512 512 768 768 1024 1024", extract(sound, 8, 0));
		Assert.equals("4/4: -256 -256 -512 -512", extract(sound, 4, 0, true));
		Assert.equals("1/2: 23552 23552", extract(sound, 8, 599));
		Assert.equals("1/1: -32768", extract(file(44100, 1, 8, 1, function(i, channel) return 0), 1));
	}

	public function test_extractManySides()
	{
		// Flash has no sound with more than two sides: only the first two of these are given
		var sound = file(44100, 6, 16, 4, function(i, channel) return i * 10 + channel);
		Assert.equals("4/4: 0 10 20 30", extract(sound, 4, 0));
		Assert.equals("4/4: 1 11 21 31", extract(sound, 4, 0, true));
	}

	public function test_extractLong()
	{
		// Longer than the blocks it is read in
		var sound = file(22050, 1, 16, 10000, function(i, channel) return i + 1);
		Assert.equals("20000/20000: 1 1 2 2 3 9998 9999 9999 10000 10000", extract(sound, 20000));
		Assert.equals("4096/8192: 5905 5905 5906 5906 5907 9998 9999 9999 10000 10000", extract(sound, 8194, 5904));
		Assert.equals("8194/8194: 1001 1001 1002 1002 1003 5095 5096 5096 5097 5097", extract(sound, 8194, 1000));
	}

	#if !js
	public function test_lengthOfFileInParts()
	{
		// Lime reads some files bit by bit and keeps no samples of them
		var buffer = new AudioBuffer();
		buffer.sampleRate = 44100;
		var sound = Sound.fromAudioBuffer(buffer);
		Assert.equals(0, sound.length);
		buffer.__srcSDLSoundDuration = 1234;
		Assert.equals(1234, sound.length);
		buffer.__srcSDLSoundDuration = 0;
		#if lime_vorbis
		buffer.__srcVorbisFile = Type.createEmptyInstance(FakeVorbisFile);
		Assert.equals(500, sound.length);
		#end
	}
	#end

	private function rated(rate:Float, count:Int):Sound
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.LITTLE_ENDIAN;
		for (i in 0...count)
			bytes.writeShort(i * 4);
		bytes.position = 0;
		var sound = new Sound();
		sound.loadPCMFromByteArray(bytes, count, "short", false, rate);
		return sound;
	}

	public function test_extractConvertedCount()
	{
		// How many samples AIR makes of 8 and of 2000 at these rates
		var expected = [
			[8000, 44, 11025], [11025, 32, 8000], [16000, 22, 5512], [22050, 16, 4000], [32000, 11, 2756], [48000, 7, 1837], [96000, 3, 918]
		];
		for (item in expected)
		{
			Assert.equals(item[1], Std.int(rated(item[0], 8).extract(new ByteArray(), 100, 0)), "8 at " + item[0]);
			Assert.equals(item[2], Std.int(rated(item[0], 2000).extract(new ByteArray(), 1e9, 0)), "2000 at " + item[0]);
		}
	}

	public function test_extractConverted()
	{
		// AIR gives noise for loaded PCM at another rate. These lie on the lines between the samples.
		Assert.equals("9/9: 0 2 4 6 8 10 12 14 16", extract(rated(22050, 100), 9, 0));
		// The position counts samples at 44100 Hz, and carries on
		var sound = rated(22050, 100);
		Assert.equals("3/3: 14 16 18", extract(sound, 3, 7));
		Assert.equals("3/3: 20 22 24", extract(sound, 3));
		Assert.equals("2/2: 396 396", extract(sound, 9, 198));
		Assert.equals("0/0: ", extract(sound, 9));
		Assert.equals(5000, Std.int(rated(24000, 10000).extract(new ByteArray(), 5000, 100)));

		// Longer than one block
		var target = new ByteArray();
		Assert.equals(18375, Std.int(rated(24000, 10000).extract(target, 1e9)));
		target.position = 0;
		var worst = 0.0;
		for (i in 0...18374)
		{
			var difference = Math.abs(target.readFloat() * 32768 - (i * 24000 / 44100 * 4 + 32768) % 65536 + 32768);
			target.readFloat();
			// Not where the samples pass the largest short and start again at the smallest
			if (difference > worst && difference < 1000) worst = difference;
		}
		Assert.isTrue(worst < 0.01, "off by " + worst);
	}

	public function test_extractFileConverted()
	{
		// A file at a rate Flash cannot play is converted too
		Assert.equals("4/4: 0 49 98 147", extract(file(21609, 1, 16, 100, function(i, channel) return i * 100), 4, 0));
		Assert.equals("4/4: 0 0 100 100", extract(file(22051, 1, 16, 100, function(i, channel) return i * 100), 4, 0));
		var sides = file(21609, 2, 16, 100, function(i, channel) return channel == 0 ? i * 100 : 5000 - i * 200);
		Assert.equals("4/4: 0 49 98 147", extract(sides, 4, 0));
		Assert.equals("4/4: 5000 4902 4804 4706", extract(sides, 4, 0, true));
	}
	#end

	#if ((lime >= "8.4.0") && lime_howlerjs)
	// Browsers do not look at the size, but others that read the file do
	public function test_toWave()
	{
		var buffer = new AudioBuffer();
		buffer.bitsPerSample = 16;
		buffer.channels = 2;
		buffer.data = new UInt8Array([1, 2, 3, 4, 5, 6, 7, 8]);
		buffer.sampleRate = 22050;
		var wave = @:privateAccess Sound.__toWave(buffer);
		Assert.equals(52, wave.length);
		wave.position = 4;
		Assert.equals(44, wave.readInt());
		wave.position = 24;
		Assert.equals("22050 88200", wave.readInt() + " " + wave.readInt());
		wave.position = 40;
		Assert.equals(8, wave.readInt());
		Assert.equals(0x04030201, wave.readInt());
	}
	#end

	private function waveFile(channels:Int, count:Int):ByteArray
	{
		var wave = new ByteArray();
		wave.endian = Endian.LITTLE_ENDIAN;
		wave.writeUTFBytes("RIFF");
		wave.writeInt(36 + count * 2 * channels);
		wave.writeUTFBytes("WAVEfmt ");
		wave.writeInt(16);
		wave.writeShort(1);
		wave.writeShort(channels);
		wave.writeInt(44100);
		wave.writeInt(44100 * 2 * channels);
		wave.writeShort(2 * channels);
		wave.writeShort(16);
		wave.writeUTFBytes("data");
		wave.writeInt(count * 2 * channels);
		for (i in 0...count)
		{
			wave.writeShort(Std.int(i / 2));
			if (channels == 2) wave.writeShort(-Std.int(i / 4));
		}
		wave.position = 0;
		return wave;
	}

	#if (((lime >= "8.4.0") && lime_howlerjs) || ((lime >= "8.4.0") && lime_cffi && !flash))
	/**
		A sound the platform decodes, which the browser gives back at the rate
		of its audio device.
	**/
	@:timeout(4000)
	public function test_extractDecoded(async:Async)
	{
		checkDecoded(decoded(2), 2, async);
	}

	@:timeout(4000)
	public function test_extractDecodedMono(async:Async)
	{
		checkDecoded(decoded(1), 1, async);
	}

	public function test_loadCompressedDataEvents()
	{
		var wave = waveFile(1, 100);
		var sound = new Sound();
		var events = [];
		sound.addEventListener(Event.OPEN, function(event) events.push(event));
		sound.addEventListener(ProgressEvent.PROGRESS, function(event) events.push(event));
		sound.addEventListener(IOErrorEvent.IO_ERROR, function(event) events.push(event));

		// There is a sound in it, and none in a part without a length
		sound.loadCompressedDataFromByteArray(wave, 0);
		Assert.equals("ioError", [for (event in events) event.type].join(" "));

		events = [];
		sound.loadCompressedDataFromByteArray(wave, wave.length);
		#if js
		// The browser decodes it later
		Assert.equals(-1, [for (event in events) event.type].indexOf("ioError"));
		#else
		Assert.equals("open progress", [for (event in events) event.type].join(" "));
		var progress:ProgressEvent = cast events[events.length - 1];
		Assert.equals(244.0, progress.bytesLoaded);
		Assert.equals(244.0, progress.bytesTotal);
		#end

		// The same for samples without a file
		wave.position = 44;
		sound.loadPCMFromByteArray(wave, 50, "short", false);
		var progress:ProgressEvent = cast events[events.length - 1];
		Assert.equals("progress", progress.type);
		Assert.equals(100.0, progress.bytesLoaded);
		Assert.equals(100.0, progress.bytesTotal);

		for (event in events)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
		}
	}

	// A second that rises on the left and falls half as fast on the right
	private function decoded(channels:Int):Sound
	{
		var wave = waveFile(channels, 44100);
		var sound = new Sound();
		sound.loadCompressedDataFromByteArray(wave, wave.length);
		return sound;
	}

	private function checkDecoded(sound:Sound, channels:Int, async:Async):Void
	{
		var target = new ByteArray();
		var read = sound.extract(target, 100, 20000);

		#if js
		if (read == 0)
		{
			// The browser is decoding it
			haxe.Timer.delay(function() checkDecoded(sound, channels, async), 50);
			return;
		}
		#end

		Assert.equals(100, read);
		target.position = 0;
		Assert.floatEquals(10000 / 32768, target.readFloat(), 0.001);
		Assert.floatEquals((channels == 2 ? -5000 : 10000) / 32768, target.readFloat(), 0.001);
		target.position = 99 * 8;
		Assert.floatEquals(10049 / 32768, target.readFloat(), 0.0005);
		Assert.floatEquals((channels == 2 ? -5024 : 10049) / 32768, target.readFloat(), 0.0005);
		Assert.floatEquals(44100, sound.extract(new ByteArray(), 1e9, 0), 1);
		Assert.equals(0, sound.extract(new ByteArray(), 10, 50000));
		async.done();
	}
	#end
}

#if ((lime >= "8.4.0") && lime_vorbis && !js && !flash)
private class FakeVorbisFile extends lime.media.vorbis.VorbisFile
{
	public override function seekable():Bool
	{
		return true;
	}

	public override function pcmTotal(bitstream:Int = -1):haxe.Int64
	{
		return 22050;
	}
}
#end

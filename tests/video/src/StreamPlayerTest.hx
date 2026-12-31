package;

#if (sys && lime >= "8.4.0")
import haxe.Timer;
import haxe.io.Bytes;
import haxe.io.Path;
import lime.media.VideoDecoder;
import lime.media.VideoFrame;
import lime.media.VideoSource;
import lime.utils.UInt8Array;
import openfl.events.Event;
import openfl.events.NetStatusEvent;
import openfl.filesystem.File;
import openfl.Lib;
import openfl.media.SoundMixer;
import openfl.media.SoundTransform;
import openfl.media.Video;
import openfl.net.NetConnection;
import openfl.net.NetStream;
import openfl.net.NetStreamAppendBytesAction;
import openfl.net._internal.AppendPart;
import openfl.net._internal.AppendPlayer;
import openfl.net._internal.FilePlayer;
import openfl.net._internal.MP4Writer.MediaSample;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	What the players of a NetStream object do with a video that behaves as a
	test says: one that has no picture yet, that waits for its bytes, that
	cannot seek or that fails. NetStreamTest has what AIR 32 gives for real
	videos, and the codes and their order here are the same.
**/
@:access(openfl.net.NetStream)
@:access(openfl.net._internal)
class StreamPlayerTest extends Test
{
	private var codes:Array<String>;
	private var infos:Array<Dynamic>;
	private var source:FakeSource;
	private var stream:NetStream;

	public function setup():Void
	{
		var connection = new NetConnection();
		connection.connect(null);
		stream = new NetStream(connection);
		stream.client = {};
		codes = [];
		infos = [];
		stream.addEventListener(NetStatusEvent.NET_STATUS, function(event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			var code:String = event.info.code;
			codes.push(code.substr("NetStream.".length));
			infos.push(event.info);
		});
		source = new FakeSource();
	}

	public function teardown():Void
	{
		stream.close();
	}

	// The codes since the last call
	private function news():String
	{
		var result = codes.join(" ");
		codes = [];
		return result;
	}

	private function createPlayer(source:FakeSource):FilePlayer
	{
		var player = new FilePlayer(stream, null);
		player.__hasFailed = false;
		player.source_onLoad(source);
		stream.__player = player;
		return player;
	}

	public function test_fileWithoutName():Void
	{
		for (name in [null, ""])
		{
			var player = new FilePlayer(stream, name);
			Assert.equals("", news());
			player.__update();
			Assert.equals("Play.StreamNotFound", news());
			// Said once
			player.__update();
			player.seek(1);
			player.__update();
			Assert.equals("SeekStart.Notify", news());
			player.dispose();
		}
	}

	public function test_fileStart():Void
	{
		var metaData:Dynamic = null;
		stream.client = {onMetaData: function(value) metaData = value};
		var player = createPlayer(source);
		Assert.isNull(player.__source);
		player.seek(1);
		Assert.equals("SeekStart.Notify", news());
		Assert.equals("", source.takeLog());

		player.__update();
		Assert.equals("Play.Start", news());
		Assert.equals("play", source.takeLog());
		Assert.equals(320, metaData.width);
		Assert.equals(180, metaData.height);
		Assert.equals(2, metaData.duration);
		Assert.equals(15, metaData.videoframerate);
		Assert.equals(1000, stream.bytesTotal);
		Assert.equals(1000, stream.bytesLoaded);

		// Full comes with the first picture
		player.__update();
		Assert.equals("", news());
		source.at = 100;
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush", news());
		Assert.equals(0.1, stream.time);
		Assert.equals(1.9, stream.bufferLength);
		Assert.equals(1, stream.decodedFrames);
		player.__update();
		Assert.equals("", news());
	}

	public function test_fileOfSound():Void
	{
		var metaData:Dynamic = null;
		stream.client = {onMetaData: function(value) metaData = value};
		source.isVideo = false;
		var player = createPlayer(source);
		player.__update();
		Assert.equals("duration", Reflect.fields(metaData).join(" "));
		player.__update();
		Assert.equals("Play.Start Buffer.Full Buffer.Flush", news());
	}

	public function test_fileOfUnknownSize():Void
	{
		var metaData:Dynamic = null;
		stream.client = {onMetaData: function(value) metaData = value};
		source.size = 0;
		source.rateOfFrames = 0;
		source.hasFrame = true;
		var player = createPlayer(source);
		player.__update();
		player.__update();
		Assert.isFalse(Reflect.hasField(metaData, "videoframerate"));
		Assert.equals("Play.Start Buffer.Full", news());
		Assert.equals(0, stream.bufferLength);

		// Nor does it know how long it is
		source.duration = 0;
		player.seek(500);
		Assert.equals("SeekStart.Notify", news());
		Assert.equals(500000, source.at);
	}

	public function test_resumeWithoutSource():Void
	{
		// Before the file is there
		var player = createPlayer(source);
		player.pause();
		player.resume();
		Assert.equals("Pause.Notify Unpause.Notify", news());
		Assert.isFalse(player.isPaused);
		Assert.equals("", source.takeLog());
	}

	public function test_filePaused():Void
	{
		var player = createPlayer(source);
		player.pause();
		player.__update();
		Assert.equals("", source.takeLog());
		player.seek(1);
		Assert.equals("seek 1000", source.takeLog());
		player.resume();
		Assert.equals("play", source.takeLog());
		player.seek(0);
		Assert.equals("seek 0, play", source.takeLog());
		Assert.equals("Pause.Notify Play.Start SeekStart.Notify Unpause.Notify SeekStart.Notify", news());
	}

	public function test_fileSeek():Void
	{
		var player = createPlayer(source);
		source.hasFrame = true;
		player.__update();
		player.__update();
		news();

		// To the end, but no further
		player.seek(2);
		Assert.equals("SeekStart.Notify", news());
		player.seek(2.001);
		Assert.equals("SeekStart.Notify Seek.InvalidTime", news());
		Assert.equals(2, infos[infos.length - 1].details);
		Assert.equals(2000, source.at);

		source.hasFrame = true;
		player.__update();
		Assert.equals("", news());
		source.onSeek.dispatch();
		player.__update();
		#if (js && html5)
		// Until the video has moved, a browser has old pictures
		Assert.equals("Seek.Notify", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush Seek.Complete", news());
		#else
		// Elsewhere Lime has moved before it says so, and that was the new one
		Assert.equals("Seek.Notify Buffer.Full Buffer.Flush Seek.Complete", news());

		// The one before the next seek is not
		source.hasFrame = true;
		player.__update();
		player.seek(1);
		source.onSeek.dispatch();
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush Seek.Complete", news());

		// Nor is the one between two seeks
		player.seek(1.5);
		source.hasFrame = true;
		player.__update();
		player.seek(2);
		source.onSeek.dispatch();
		player.__update();
		Assert.equals("SeekStart.Notify SeekStart.Notify Seek.Notify", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush Seek.Complete", news());
		#end
		source.hasFrame = true;
		player.__update();
		Assert.equals("", news());

		// A video that goes to another place than it was told to
		source.error = 100;
		player.seek(1);
		Assert.equals("SeekStart.Notify", news());
		source.error = -101;
		player.seek(1);
		Assert.equals("SeekStart.Notify Seek.Failed", news());
	}

	public function test_fileSeekToEnd():Void
	{
		source.endsAtOnce = true;
		var player = createPlayer(source);
		source.hasFrame = true;
		player.__update();
		player.__update();
		news();
		source.takeLog();

		// It ends, and stays at its end
		player.seek(2);
		Assert.equals("SeekStart.Notify Play.Stop Buffer.Empty", news());
		Assert.equals("seek 2000", source.takeLog());
		Assert.equals(2, stream.time);
		Assert.equals(0, stream.bufferLength);
		source.onSeek.dispatch();
		player.__update();
		Assert.equals("Seek.Notify", news());
		player.resume();
		Assert.equals("", source.takeLog());
		Assert.equals("Unpause.Notify", news());

		// Once more, when it does not play any longer
		player.seek(2);
		Assert.equals("seek 2000", source.takeLog());
		Assert.equals(2000, source.at);
		news();

		// Back from there it plays, but not when it could not go back
		source.error = 2000;
		player.seek(0);
		Assert.equals("SeekStart.Notify Seek.Failed", news());
		player.resume();
		Assert.equals("seek 0", source.takeLog());
		source.error = 0;
		player.seek(1.999);
		Assert.equals("seek 1999, play", source.takeLog());
	}

	public function test_fileSeekToEndPaused():Void
	{
		source.endsAtOnce = true;
		var player = createPlayer(source);
		player.__update();
		news();
		source.takeLog();

		player.pause();
		player.seek(2);
		Assert.equals("Pause.Notify SeekStart.Notify", news());
		player.resume();
		Assert.equals("Unpause.Notify Play.Stop Buffer.Empty", news());
		Assert.equals("pause, seek 2000", source.takeLog());
		Assert.equals(2000, source.at);

		// Closed by who is told that it plays on
		player.pause();
		player.seek(1);
		source.takeLog();
		closeAt("Unpause.Notify");
		player.resume();
		Assert.equals("dispose", source.takeLog());
	}

	public function test_fileSeekToEndWithListeners():Void
	{
		// Closing the stream when it stops is what many programs do
		source.endsAtOnce = true;
		var player = createPlayer(source);
		player.__update();
		news();
		closeAt("Play.Stop");
		player.seek(2);
		Assert.equals("SeekStart.Notify Play.Stop", news());
		Assert.isTrue(source.isDisposed);

		// Or playing it again
		setup();
		source.endsAtOnce = true;
		player = createPlayer(source);
		player.__update();
		news();
		source.takeLog();
		stream.addEventListener(NetStatusEvent.NET_STATUS, function(event) if (event.info.code == "NetStream.Play.Stop") stream.seek(0));
		player.seek(2);
		Assert.equals("SeekStart.Notify Play.Stop SeekStart.Notify Buffer.Empty", news());
		Assert.equals("seek 2000, seek 0, play", source.takeLog());
		Assert.equals(0, source.at);
		player.resume();
		Assert.equals("play", source.takeLog());
	}

	public function test_fileSeekToDuration():Void
	{
		// 2.007 * 1000 is a little more than 2007, and 1.001 * 1000 a little less than 1001
		for (length in [1001, 2007, 4014, 8028])
		{
			stream.close();
			setup();
			var duration = 0.0;
			stream.client = {onMetaData: function(value) duration = value.duration};
			source.duration = length;
			var player = createPlayer(source);
			player.pause();
			player.__update();
			news();
			player.seek(duration);
			Assert.equals("SeekStart.Notify", news());
			Assert.equals(length, source.at);
			player.seek((length + 1) / 1000);
			Assert.equals("SeekStart.Notify Seek.InvalidTime", news());
			player.seek(1e12);
			Assert.equals("SeekStart.Notify Seek.InvalidTime", news());
			player.seek(Math.POSITIVE_INFINITY);
			Assert.equals("SeekStart.Notify Seek.InvalidTime", news());
			Assert.equals(length, source.at);
		}
	}

	public function test_fileBuffering():Void
	{
		var player = createPlayer(source);
		player.__update();
		news();
		// The buffer has not been full yet
		source.onBuffering.dispatch(true);
		source.onBuffering.dispatch(false);
		Assert.equals("", news());

		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush", news());
		source.onBuffering.dispatch(false);
		Assert.equals("", news());
		source.onBuffering.dispatch(true);
		source.onBuffering.dispatch(true);
		Assert.equals("Buffer.Empty", news());
		source.onBuffering.dispatch(false);
		source.onBuffering.dispatch(false);
		Assert.equals("Buffer.Full", news());

		// A seek waits for bytes without a word
		player.seek(1);
		source.onBuffering.dispatch(true);
		source.onSeek.dispatch();
		player.__update();
		source.onBuffering.dispatch(true);
		Assert.equals("SeekStart.Notify Seek.Notify", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush Seek.Complete", news());
		source.onBuffering.dispatch(true);
		Assert.equals("Buffer.Empty", news());
	}

	public function test_fileEnd():Void
	{
		var player = createPlayer(source);
		source.hasFrame = true;
		player.__update();
		player.__update();
		news();
		source.takeLog();

		source.at = 1950;
		source.onComplete.dispatch();
		Assert.equals("Play.Stop Buffer.Empty", news());
		Assert.equals(1.95, stream.time);
		Assert.equals(0, stream.bufferLength);
		// It plays again only after a seek
		player.resume();
		Assert.equals("", source.takeLog());
		player.seek(0.5);
		Assert.equals("seek 500, play", source.takeLog());
		news();

		source.onError.dispatch("it broke");
		Assert.equals("Play.Failed Play.Stop", news());
		player.resume();
		Assert.equals("", source.takeLog());
	}

	// Each code can be the one that makes a listener close the stream
	private function closeAt(code:String):Void
	{
		stream.addEventListener(NetStatusEvent.NET_STATUS, function(event) if (event.info.code == "NetStream." + code) stream.close());
	}

	public function test_fileClosedByListener():Void
	{
		for (item in [
			["Play.Start", "Play.Start"],
			["Buffer.Full", "Play.Start Buffer.Full"],
			["Buffer.Flush", "Play.Start Buffer.Full Buffer.Flush"],
			["Seek.Notify", "Play.Start Buffer.Full Buffer.Flush SeekStart.Notify Seek.Notify"],
			["Play.Stop", "Play.Start Buffer.Full Buffer.Flush SeekStart.Notify Seek.Notify Buffer.Full Buffer.Flush Seek.Complete Play.Stop"]
		])
		{
			setup();
			var player = createPlayer(source);
			closeAt(item[0]);
			for (i in 0...6)
			{
				if (player.__isDisposed) break;
				source.hasFrame = true;
				if (i == 2) player.seek(1);
				if (i == 3) source.onSeek.dispatch();
				if (i == 5) source.onComplete.dispatch();
				else
					player.__update();
			}
			Assert.equals(item[1], news());
			Assert.isTrue(source.isDisposed);
		}
	}

	public function test_fileClosedByClient():Void
	{
		stream.client = {onMetaData: function(_) stream.close()};
		var player = createPlayer(source);
		player.__update();
		Assert.equals("Play.Start", news());
		Assert.equals("dispose", source.takeLog());

		setup();
		stream.client = {onPlayStatus: function(_) stream.close()};
		player = createPlayer(source);
		player.__update();
		source.onComplete.dispatch();
		Assert.equals("Play.Start Play.Stop", news());

		// Or while a picture is read
		setup();
		player = createPlayer(source);
		player.__update();
		source.hasFrame = true;
		source.onRead = function() stream.close();
		player.__update();
		Assert.equals("Play.Start", news());
		Assert.equals(0, stream.time);
		Assert.equals(0, stream.decodedFrames);
	}

	public function test_fileThatLoadsLate():Void
	{
		// Loaded, but not started yet
		var player = createPlayer(source);
		player.dispose();
		Assert.isTrue(source.isDisposed);

		var late = new FakeSource();
		player.source_onLoad(late);
		Assert.isTrue(late.isDisposed);
		Assert.isNull(player.__loaded);
	}

	public function test_sound():Void
	{
		stream.soundTransform = new SoundTransform(0.5, 0.25);
		var player = createPlayer(source);
		player.__update();
		Assert.equals(0.5, source.volume);
		Assert.floatEquals(0.25, source.side);
		Assert.equals(1, source.speed);
		stream.soundTransform = new SoundTransform(0.1, -0.75);
		Assert.equals(0.1, source.volume);
		Assert.floatEquals(-0.75, source.side);
		stream.speed = 2;
		Assert.equals(2, stream.speed);
		Assert.equals(2, source.speed);

		// Each frame of the application takes over what all sounds have. Flash multiplies the levels that the two pans
		// have on each side, which one pan and another volume do as well.
		SoundMixer.soundTransform = new SoundTransform(0.5, -0.5);
		stream.soundTransform = new SoundTransform(0.5, 0.25);
		Assert.floatEquals(0.25 * Math.sqrt(0.875), source.volume);
		Assert.floatEquals(-0.25 / 0.875, source.side);
		SoundMixer.soundTransform = new SoundTransform(0.25, 1);
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.floatEquals(0.125 * Math.sqrt(1.25), source.volume);
		Assert.equals(1, source.side);
		SoundMixer.soundTransform = new SoundTransform(1, -1);
		stream.soundTransform = new SoundTransform(1, -0.5);
		Assert.equals(-1, source.side);
		SoundMixer.soundTransform = new SoundTransform();
	}

	public function test_framesOfApplication():Void
	{
		createPlayer(source);
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals("Play.Start", news());
		stream.close();
		Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals("play, dispose", source.takeLog());
		Assert.isTrue(source.isDisposed);
	}

	public function test_currentFPS():Void
	{
		var player = createPlayer(source);
		player.__update();
		// Browsers have frames of a sound too, which have no size
		source.hasFrame = true;
		source.frameWidth = 0;
		player.__update();
		Assert.equals(0, stream.decodedFrames);
		Assert.equals(0, stream.currentFPS);
		source.frameWidth = 1;
		for (i in 1...4)
		{
			source.hasFrame = true;
			player.__update();
			Assert.equals(i, stream.decodedFrames);
			Assert.equals(i, stream.currentFPS);
		}

		// Those of the last second count
		var now = Timer.stamp();
		player.__frameTimes = [now - 1.5, now - 1, now - 0.5, now + 1];
		player.__update();
		Assert.equals(2, stream.currentFPS);
		player.__frameTimes = [now - 2];
		player.__update();
		Assert.equals(0, stream.currentFPS);

		// Closed by who shows the picture
		stream.__picture.onChange.push(stream.close);
		source.hasFrame = true;
		news();
		player.__update();
		Assert.equals(0, stream.decodedFrames);
		Assert.equals(0, stream.currentFPS);
		Assert.equals("", news());
		stream.__picture.onChange.remove(stream.close);
	}

	public function test_seekClosed():Void
	{
		var player = createPlayer(source);
		player.__update();
		closeAt("SeekStart.Notify");
		source.takeLog();
		player.seek(1);
		Assert.equals("dispose", source.takeLog());
		Assert.equals(0, player.getDroppedFrames());
	}

	// Videos made of bytes

	private function createPart(source:FakeSource, start:Int, end:Int):AppendPart
	{
		var part = Type.createEmptyInstance(AppendPart);
		part.start = start;
		part.end = end;
		part.source = source;
		part.hasFailed = false;
		// Where there is no file
		part.__path = "";
		return part;
	}

	private function createAppendPlayer(end:Int):FakeAppendPlayer
	{
		var player = new FakeAppendPlayer(stream);
		stream.__player = player;
		stream.__isAppending = true;
		// play() makes it 0.1 at least
		stream.bufferTime = stream.bufferTime;
		player.__data.end = end;
		return player;
	}

	public function test_partsOneAfterAnother():Void
	{
		var player = createAppendPlayer(1000);
		var second = new FakeSource();
		player.parts = [createPart(source, 0, 400), createPart(second, 401, 1000)];
		player.__update();
		Assert.equals("0", player.takeOpened());
		// Its first picture says that the buffer is full
		Assert.equals("play", source.takeLog());
		Assert.equals("", news());
		source.at = 0;
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full", news());
		Assert.equals(1, stream.bufferLength);

		// The next one opens before this one ends, and plays when it has
		source.at = 200;
		player.__update();
		Assert.equals("401", player.takeOpened());
		Assert.equals(0.2, stream.time);
		Assert.equals("", second.takeLog());
		// Never past its own end, and never back
		source.at = 700;
		player.__update();
		Assert.equals(0.4, stream.time);
		source.at = 300;
		player.__update();
		Assert.equals(0.4, stream.time);
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("play", second.takeLog());
		Assert.equals("", news());

		// The one before goes with the first picture of the new one
		Assert.isFalse(source.isDisposed);
		second.at = 10;
		second.hasFrame = true;
		player.__update();
		Assert.isTrue(source.isDisposed);
		Assert.isNull(player.__previous);
		Assert.equals(0.411, stream.time);

		second.at = 599;
		second.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Empty", news());
		Assert.equals(1, stream.time);
		Assert.equals(0, stream.bufferLength);
		player.__update();
		Assert.equals("", news());
		Assert.isFalse(second.isDisposed);
		Assert.equals("", player.takeOpened());
		stream.close();
		Assert.isTrue(second.isDisposed);
	}

	public function test_partOfSound():Void
	{
		// It has no picture to wait for, and is too short for a frame of the application
		var player = createAppendPlayer(50);
		player.__data.isEnded = true;
		source.isVideo = false;
		player.parts = [createPart(source, 0, 50)];
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Flush Buffer.Full", news());
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Empty", news());

		// A video that ends before its first picture
		setup();
		player = createAppendPlayer(50);
		player.__data.isEnded = true;
		player.parts = [createPart(source, 0, 50)];
		player.__update();
		Assert.equals("Buffer.Flush", news());
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Full Buffer.Empty", news());
	}

	public function test_partsWait():Void
	{
		// For as much as `bufferTime` says, 0.1 seconds at least
		stream.bufferTime = 0.5;
		var player = createAppendPlayer(0);
		player.parts = [createPart(source, 0, 500)];
		player.__update();
		Assert.equals("", player.takeOpened());
		player.__data.end = 499;
		player.__update();
		Assert.equals("", player.takeOpened());
		player.__data.end = 500;
		player.__update();
		Assert.equals("0", player.takeOpened());

		// Or for what there is, when no more comes
		setup();
		stream.bufferTime = 0.5;
		player = createAppendPlayer(0);
		player.parts = [createPart(source, 0, 40)];
		player.__data.isEnded = true;
		player.__update();
		Assert.equals("", player.takeOpened());
		player.__data.end = 40;
		player.__update();
		Assert.equals("0", player.takeOpened());
		// While it plays, more is needed half a second before its end
		player.parts = [createPart(new FakeSource(), 41, 2000), createPart(new FakeSource(), 2001, 4000)];
		player.__data.end = 4000;
		player.__update();
		Assert.equals("41", player.takeOpened());
		source.onComplete.dispatch();
		player.__update();
		player.__update();
		Assert.equals("", player.takeOpened());
		var part = player.__current;
		var current:FakeSource = cast part.source;
		current.at = 1500 - 41;
		player.__update();
		player.__update();
		Assert.equals("", player.takeOpened());
		current.at = 1501 - 41;
		player.__update();
		player.__update();
		Assert.equals("2001", player.takeOpened());
	}

	public function test_partPaused():Void
	{
		var player = createAppendPlayer(1000);
		player.parts = [createPart(source, 0, 1000)];
		player.pause();
		player.__update();
		Assert.equals("", source.takeLog());
		player.resume();
		Assert.equals("play", source.takeLog());
	}

	public function test_partPausedAtItsEnd():Void
	{
		var player = createAppendPlayer(100);
		var second = new FakeSource();
		player.parts = [createPart(source, 0, 100), createPart(second, 101, 300)];
		player.__update();
		source.at = 100;
		source.hasFrame = true;
		player.__update();
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Full Buffer.Empty", news());
		source.takeLog();

		// It waits for more, and does not play the last bytes again
		player.pause();
		player.resume();
		Assert.equals("pause", source.takeLog());
		player.__data.end = 300;
		player.__update();
		Assert.equals("play", second.takeLog());
	}

	public function test_partSeek():Void
	{
		var player = createAppendPlayer(1000);
		player.parts = [createPart(source, 0, 1000)];
		player.__update();
		source.hasFrame = true;
		player.__update();
		news();
		source.takeLog();

		player.seek(3);
		Assert.equals("pause", source.takeLog());
		Assert.equals(0, stream.bufferLength);
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify", news());
		Assert.equals(3, infos[infos.length - 1].seekPoint);
		player.__update();
		Assert.equals("", news());

		// The old picture stays until there is a new one
		Assert.isFalse(source.isDisposed);
		var second = new FakeSource();
		player.parts = [createPart(second, 0, 800)];
		player.__data.end = 800;
		player.__update();
		player.__update();
		Assert.isFalse(source.isDisposed);
		second.hasFrame = true;
		player.__update();
		Assert.isTrue(source.isDisposed);
		Assert.equals("Buffer.Full", news());

		// Again, with nothing in between
		player.seek(1);
		player.seek(2);
		player.__update();
		Assert.equals("SeekStart.Notify SeekStart.Notify Seek.Notify", news());

		// Closed by who is told
		player.seek(1);
		closeAt("Seek.Notify");
		player.__update();
		Assert.isTrue(second.isDisposed);
		Assert.equals("SeekStart.Notify Seek.Notify", news());
	}

	public function test_partsFlush():Void
	{
		// AIR says that the buffer is full first when there was enough to begin
		stream.bufferTime = 0.5;
		var player = createAppendPlayer(500);
		player.__data.isEnded = true;
		player.parts = [createPart(source, 0, 500)];
		player.__update();
		Assert.equals("", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full Buffer.Flush", news());
		player.__update();
		Assert.equals("", news());

		// Again for what comes after a seek, also when all of it comes at once
		player.seek(0);
		player.__data.end = 500;
		player.__data.isEnded = true;
		player.parts = [createPart(source, 0, 500)];
		player.__update();
		source.hasFrame = true;
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify Buffer.Full Buffer.Flush", news());

		// It does not wait when the end is why it begins
		player.seek(0);
		player.__data.end = 499;
		player.__data.isEnded = true;
		player.parts = [createPart(source, 0, 499)];
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify Buffer.Flush", news());
		source.hasFrame = true;
		player.__update();
		Assert.equals("Buffer.Full", news());

		// While it plays, and once more when it was not the end
		player.__data.isEnded = false;
		player.__update();
		player.__data.isEnded = true;
		player.__update();
		Assert.equals("Buffer.Flush", news());

		// Not when a listener closes the stream before
		player.seek(0);
		player.__data.end = 500;
		player.__data.isEnded = true;
		player.parts = [createPart(source, 0, 500)];
		player.__update();
		source.hasFrame = true;
		closeAt("Buffer.Full");
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify Buffer.Full", news());
	}

	public function test_partsEndWithoutData():Void
	{
		var player = createAppendPlayer(0);
		player.__data.isEnded = true;
		player.__update();
		player.__update();
		Assert.equals("Buffer.Flush", news());
		Assert.equals("", player.takeOpened());
	}

	public function test_partSeekToBeginning():Void
	{
		var player = createAppendPlayer(1000);
		player.seek(0);
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify", news());
		// What is no time only says that it was asked for
		player.seek(-0.5);
		player.__update();
		Assert.equals("Seek.Notify", news());

		// By who shows the picture
		player.parts = [createPart(source, 0, 1000)];
		player.__data.end = 1000;
		player.__update();
		source.at = 500;
		source.hasFrame = true;
		source.onRead = function()
		{
			source.onRead = null;
			player.seek(0);
		}
		player.__update();
		Assert.equals("SeekStart.Notify", news());
		Assert.equals(0, stream.time);
		Assert.isFalse(source.isDisposed);
	}

	public function test_partSeekWithScripts():Void
	{
		// In the same frame as the seek
		var calls = 0;
		stream.client = {mine: function(_) calls++};
		var player = createAppendPlayer(0);
		player.seek(1);
		player.__data.__scripts = [{time: 0, name: "mine", value: 1}];
		player.__update();
		Assert.equals("SeekStart.Notify Seek.Notify", news());
		Assert.equals(1, calls);

		// Unless the seek made a listener close the stream
		player.seek(1);
		player.__data.__scripts = [{time: 0, name: "mine", value: 1}];
		closeAt("Seek.Notify");
		player.__update();
		Assert.equals(1, calls);
	}

	public function test_appendClosed():Void
	{
		stream.play(null);
		stream.appendBytes(SampleVideo.video());
		Assert.equals(7, stream.videoCodec);
		Assert.isTrue(stream.bufferLength > 0.9);

		stream.close();
		stream.client = {onSeekPoint: function(_, _) stream.close()};
		stream.play(null);
		stream.appendBytes(SampleVideo.video());
		Assert.equals(2048, stream.videoCodec);
		Assert.equals(0, stream.bufferLength);
		// Nothing takes them any more, and it is no error
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		stream.appendBytes(SampleVideo.video());
		Assert.equals(0, stream.bufferLength);
	}

	public function test_partStartsBefore():Void
	{
		// A video from a key frame before the time it is for
		var player = createAppendPlayer(1000);
		player.__position = 500;
		player.parts = [createPart(source, 300, 1000)];
		player.__update();
		source.at = 100;
		source.hasFrame = true;
		player.__update();
		Assert.equals(0.5, stream.time);
		source.at = 250;
		player.__update();
		Assert.equals(0.55, stream.time);
	}

	public function test_partsThatFail():Void
	{
		// The one that comes next
		var player = createAppendPlayer(1000);
		var part = createPart(null, 0, 1000);
		player.parts = [part];
		player.__update();
		Assert.equals("", news());
		part.hasFailed = true;
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());
		player.__update();
		Assert.equals("", news());

		// The one that plays
		setup();
		player = createAppendPlayer(1000);
		part = createPart(source, 0, 1000);
		player.parts = [part];
		player.__update();
		part.hasFailed = true;
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());

		// Bytes with nothing in them to play
		setup();
		player = createAppendPlayer(1000);
		player.isReal = true;
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());
		Assert.isNull(player.__next);
	}

	// An FLV tag with the size of the one before
	private function tag(type:Int, time:Int, data:Array<Int>):ByteArray
	{
		var bytes = new ByteArray();
		bytes.endian = Endian.BIG_ENDIAN;
		bytes.writeInt(0);
		bytes.writeByte(type);
		bytes.writeByte(0);
		bytes.writeShort(data.length);
		bytes.writeShort(time >> 8);
		bytes.writeByte(time & 0xFF);
		bytes.writeInt(0);
		for (value in data)
			bytes.writeByte(value);
		return bytes;
	}

	private function header(flags:Int):ByteArray
	{
		var bytes = new ByteArray();
		for (value in [0x46, 0x4C, 0x56, 1, flags, 0, 0, 0, 9])
			bytes.writeByte(value);
		return bytes;
	}

	// The times of the part that opened, which Neko waits for
	private function describe(player:AppendPlayer):String
	{
		var part = player.__next != null ? player.__next : player.__current;
		return part == null ? "null" : part.start + " " + part.end;
	}

	public function test_partsThatBeginLater():Void
	{
		// Pictures before the first key frame, as after a seek to any place: nothing yet, but no failure
		var player = createAppendPlayer(0);
		player.isReal = true;
		stream.appendBytes(header(1));
		stream.appendBytes(tag(9, 0, [0x17, 0, 0, 0, 0, 1, 2, 3]));
		for (i in 0...5)
			stream.appendBytes(tag(9, i * 40, [0x27, 1, 0, 0, 0, 9]));
		player.__update();
		player.__update();
		Assert.equals("", news());
		Assert.equals("null", describe(player));
		// As much as `bufferTime` asks for has to follow
		stream.appendBytes(tag(9, 200, [0x17, 1, 0, 0, 0, 9]));
		player.__update();
		Assert.equals("null", describe(player));
		stream.appendBytes(tag(9, 260, [0x27, 1, 0, 0, 0, 9]));
		player.__update();
		Assert.equals("200 260", describe(player));
		Assert.isFalse(player.__hasFailed);

		// Sound that cannot be played, before the first picture
		stream.close();
		setup();
		player = createAppendPlayer(0);
		player.isReal = true;
		stream.appendBytes(header(5));
		for (i in 0...6)
			stream.appendBytes(tag(8, i * 26, [0x2F, 1, 2, 3]));
		player.__update();
		Assert.equals("", news());
		stream.appendBytes(tag(9, 130, [0x17, 0, 0, 0, 0, 1, 2, 3]));
		stream.appendBytes(tag(9, 160, [0x17, 1, 0, 0, 0, 9]));
		stream.appendBytes(tag(9, 240, [0x27, 1, 0, 0, 0, 9]));
		player.__update();
		Assert.equals("160 240", describe(player));

		// When there will be no pictures, or no more bytes, it has failed
		stream.close();
		setup();
		player = createAppendPlayer(0);
		player.isReal = true;
		stream.appendBytes(header(4));
		for (i in 0...6)
			stream.appendBytes(tag(8, i * 26, [0x2F, 1, 2, 3]));
		player.__update();
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());

		stream.close();
		setup();
		player = createAppendPlayer(0);
		player.isReal = true;
		stream.appendBytes(header(5));
		for (i in 0...6)
			stream.appendBytes(tag(8, i * 26, [0x2F, 1, 2, 3]));
		player.__update();
		stream.appendBytesAction(NetStreamAppendBytesAction.END_SEQUENCE);
		player.__update();
		player.__update();
		Assert.equals("Buffer.Flush Play.Failed Play.Stop", news());
	}

	public function test_partsThenSoundOnly():Void
	{
		// MP3 that goes on after the last picture, which stays
		var player = createAppendPlayer(100);
		player.parts = [createPart(source, 0, 100)];
		player.__update();
		source.at = 100;
		source.hasFrame = true;
		player.__update();
		news();
		player.isReal = true;
		player.__data.videoCodec = 7;
		player.__data.audioCodec = 2;
		player.__data.end = 400;
		player.__update();
		Assert.isNull(player.__next);
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Buffer.Empty", news());
		Assert.equals(0.4, stream.time);
		player.__data.end = 500;
		player.__data.isEnded = true;
		player.__update();
		player.__update();
		Assert.equals("Buffer.Flush", news());
		Assert.isNull(player.__next);
		Assert.isFalse(source.isDisposed);
	}

	public function test_partsClosedByListener():Void
	{
		for (code in ["Buffer.Flush", "Buffer.Full", "Buffer.Empty", "Play.Failed"])
		{
			setup();
			var player = createAppendPlayer(99);
			player.__data.isEnded = true;
			player.parts = [createPart(source, 0, 99)];
			closeAt(code);
			player.__update();
			if (code != "Buffer.Flush")
			{
				var part = player.__current;
				if (code == "Play.Failed") part.hasFailed = true;
				source.onComplete.dispatch();
				player.__update();
			}
			var all = news();
			Assert.equals(code, all.substr(all.lastIndexOf(" ") + 1));
			Assert.isTrue(player.__isDisposed);
		}

		// By the client, and while a picture is read
		setup();
		var calls = 0;
		stream.client = {
			mine: function(_)
			{
				calls++;
				stream.close();
			}
		};
		var player = createAppendPlayer(100);
		player.__data.__scripts = [{time: 0, name: "mine", value: 1}, {time: 0, name: "mine", value: 2}];
		player.parts = [createPart(source, 0, 100)];
		player.__update();
		Assert.equals(1, calls);
		Assert.equals("", player.takeOpened());

		setup();
		player = createAppendPlayer(100);
		player.parts = [createPart(source, 0, 100)];
		player.__update();
		source.hasFrame = true;
		source.onRead = function() stream.close();
		player.__update();
		Assert.equals("", news());
		Assert.equals(0, stream.time);
	}

	public function test_partsWaitAgain():Void
	{
		// What was played already does not count
		var player = createAppendPlayer(1000);
		player.parts = [createPart(source, 0, 1000), createPart(new FakeSource(), 1001, 1100)];
		player.__update();
		source.at = 1000;
		source.hasFrame = true;
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("0", player.takeOpened());
		Assert.equals("Buffer.Full Buffer.Empty", news());
		player.__data.end = 1099;
		player.__update();
		Assert.equals("", player.takeOpened());
		player.__data.end = 1100;
		player.__update();
		Assert.equals("1001", player.takeOpened());
	}

	public function test_partFailsAfterAnother():Void
	{
		// Nothing follows the failure
		var player = createAppendPlayer(100);
		player.parts = [createPart(source, 0, 100)];
		player.__update();
		player.isReal = true;
		player.__data.end = 200;
		source.at = 100;
		source.onComplete.dispatch();
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());
		player.__update();
		Assert.equals("", news());
	}

	public function test_partScripts():Void
	{
		// All that is due comes in the same frame, and only onMetaData describes the video
		var calls = [];
		stream.client = {
			onMetaData: function(value:Dynamic) calls.push("data " + value.duration),
			onCuePoint: function(value:Dynamic) calls.push("cue " + value.duration)
		};
		var player = createAppendPlayer(50);
		player.__data.__scripts = [
			{time: 0, name: "onMetaData", value: {duration: 4}},
			{time: 0, name: "onCuePoint", value: {duration: 1}},
			{time: 1, name: "onCuePoint", value: {duration: 2}}
		];
		player.__update();
		Assert.equals("data 4, cue 1", calls.join(", "));
		Assert.equals(4, stream.__metaData.duration);
	}

	public function test_attachedTwice():Void
	{
		// A StageVideo object takes the stream from the Video object that got it last
		var first = new Video();
		var second = new Video();
		first.attachNetStream(stream);
		Assert.isTrue(stream.__videoObject == first);
		second.attachNetStream(stream);
		first.attachNetStream(null);
		Assert.isTrue(stream.__videoObject == second);
		second.attachNetStream(null);
		Assert.isNull(stream.__videoObject);
	}

	public function test_soundWithoutPlayer():Void
	{
		stream.soundTransform = new SoundTransform(0.5);
		stream.speed = 2;
		Assert.equals(0.5, stream.soundTransform.volume);
		Assert.equals(2, stream.speed);
		stream.soundTransform = null;
		Assert.equals(0.5, stream.soundTransform.volume);
	}

	#if neko
	public function test_partWithoutSupport():Void
	{
		// Only Neko lets a test take the place of a static method
		var getter = Reflect.field(VideoSource, "get_isSupported");
		Reflect.setField(VideoSource, "get_isSupported", function() return false);
		var part = new AppendPart({start: 5, end: 100, bytes: Bytes.alloc(1)}, 0);
		Reflect.setField(VideoSource, "get_isSupported", getter);
		Assert.isTrue(part.hasFailed);
		Assert.isNull(part.__path);
		Assert.equals("5 100", part.start + " " + part.end);
	}

	public function test_partWithoutFile():Void
	{
		// As when there is no folder for temporary files
		var getDirectory = Reflect.field(VideoDecoder, "__getTemporaryDirectory");
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", function() return null);
		var part = new AppendPart({start: 0, end: 100, bytes: Bytes.alloc(1)}, 0);
		Assert.isTrue(part.hasFailed);

		var player = createAppendPlayer(0);
		player.isReal = true;
		stream.appendBytes(SampleVideo.video());
		player.__update();
		player.__update();
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());

		// Or the folder cannot be made, here as a file has its name
		var folder = File.createTempDirectory();
		var file = folder.resolvePath("file");
		sys.io.File.saveContent(file.nativePath, "");
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", function() return Path.join([file.nativePath, "videos"]));
		part = new AppendPart({start: 0, end: 100, bytes: Bytes.alloc(1)}, 0);
		Assert.isTrue(part.hasFailed);
		file.deleteFile();

		// Or when the disk is full, where nothing is left of the file
		var written = null;
		var saveBytes = Reflect.field(sys.io.File, "saveBytes");
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", function() return folder.nativePath);
		Reflect.setField(sys.io.File, "saveBytes", function(path:String, bytes:Bytes)
		{
			sys.io.File.saveContent(path, "a part of it");
			written = folder.getDirectoryListing().length;
			throw "disk full";
		});
		part = new AppendPart({start: 0, end: 100, bytes: Bytes.alloc(1)}, 0);
		Reflect.setField(sys.io.File, "saveBytes", saveBytes);
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", getDirectory);
		Assert.isTrue(part.hasFailed);
		Assert.equals(1, written);
		Assert.equals(0, folder.getDirectoryListing().length);
		folder.deleteDirectory();
	}

	@:timeout(30000)
	public function test_partInFolderOfLime(async:Async):Void
	{
		// The folder for temporary files is every user's on Linux, and Android may have none. Lime has one that is neither,
		// which it makes when it needs it, and clears of old files that begin with "video-".
		var folder = File.createTempDirectory();
		var directory = Path.join([folder.nativePath, "videos"]);
		var getDirectory = Reflect.field(VideoDecoder, "__getTemporaryDirectory");
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", function() return directory);
		var bytes:Bytes = SampleVideo.file();
		var part = new AppendPart({start: 0, end: 1000, bytes: bytes}, 0);
		var other = new AppendPart({start: 0, end: 1000, bytes: bytes}, 0);
		Reflect.setField(VideoDecoder, "__getTemporaryDirectory", getDirectory);

		Assert.equals(directory, Path.directory(part.__path));
		Assert.equals(directory, Path.directory(other.__path));
		Assert.notEquals(part.__path, other.__path);
		Assert.isTrue(StringTools.startsWith(Path.withoutDirectory(part.__path), "video-"));
		Assert.equals("mp4", Path.extension(part.__path));
		Assert.equals(0, bytes.compare(sys.io.File.getBytes(part.__path)));

		// Lime opens a file on a thread, and until it has done so the file cannot be deleted
		part.dispose();
		other.dispose();
		wait(function() return sys.FileSystem.readDirectory(directory).length == 0, function()
		{
			Assert.equals(0, sys.FileSystem.readDirectory(directory).length);
			folder.deleteDirectory(true);
			async.done();
		});
	}

	public function test_partThatCannotBeWritten():Void
	{
		var player = createAppendPlayer(1000);
		player.isReal = true;
		player.__data.__video = [new MediaSample(0, 0, true, null, null)];
		player.__update();
		player.__update();
		Assert.equals("Play.Failed Play.Stop", news());
	}
	#end

	public function test_info():Void
	{
		var player = createAppendPlayer(700);
		source.dropped = 4;
		player.parts = [createPart(source, 0, 700)];
		player.__update();
		player.__update();
		Assert.equals(0.7, stream.bufferLength);
		Assert.equals(0, stream.info.audioBufferLength);
		Assert.equals(0, stream.info.videoBufferLength);
		Assert.equals(4, stream.info.droppedFrames);
		player.__data.__audio = [
			new MediaSample(0, 0, true, null, Bytes.alloc(3)),
			new MediaSample(5, 0, true, null, Bytes.alloc(4))
		];
		player.__data.__video = [new MediaSample(7, 0, true, null, Bytes.alloc(100))];
		Assert.equals(4, stream.info.audioBufferByteLength);
		Assert.equals(100, stream.info.videoBufferByteLength);
		stream.audioCodec = 10;
		Assert.equals(0.7, stream.info.audioBufferLength);
		Assert.equals(0, stream.info.videoBufferLength);
		stream.videoCodec = 7;
		stream.audioCodec = 128;
		Assert.equals(0, stream.info.audioBufferLength);
		Assert.equals(0.7, stream.info.videoBufferLength);
		Assert.isFalse(stream.info.isLive);
		stream.__isAppending = false;
		Assert.isTrue(stream.info.isLive);

		// A file has both, whatever they are
		stream.videoCodec = 2048;
		Assert.equals(0, stream.info.videoBufferLength);
		stream.__resourceName = "video.mp4";
		Assert.equals(0.7, stream.info.videoBufferLength);
		Assert.isFalse(stream.info.isLive);
		stream.__resourceName = null;

		// Bytes for each second need both numbers
		Assert.equals(0, stream.info.playbackBytesPerSecond);
		stream.bytesTotal = 1000;
		Assert.equals(0, stream.info.playbackBytesPerSecond);
		stream.__metaData = {duration: 0};
		Assert.equals(0, stream.info.playbackBytesPerSecond);
		stream.__metaData = {duration: 4};
		Assert.equals(250, stream.info.playbackBytesPerSecond);
		stream.bytesTotal = 0;
		Assert.equals(0, stream.info.playbackBytesPerSecond);
	}

	// Goes on when something is so, or after some seconds
	private function wait(isSo:Void->Bool, goOn:Void->Void):Void
	{
		var end = Timer.stamp() + 10;
		var timer = new Timer(10);
		timer.run = function()
		{
			@:privateAccess sys.thread.Thread.processEvents();
			if (!isSo() && Timer.stamp() < end) return;
			timer.stop();
			goOn();
		}
	}

	@:timeout(30000)
	public function test_partOfWrongBytes(async:Async):Void
	{
		var part = new AppendPart({start: 0, end: 100, bytes: Bytes.ofString("no video at all")}, 0);
		// Neko opens it at once
		wait(function() return part.hasFailed, function()
		{
			Assert.isTrue(part.hasFailed);
			Assert.isNull(part.source);
			Assert.isFalse(sys.FileSystem.exists(part.__path));
			part.dispose();
			async.done();
		});
	}

	public function test_partThatOpensLate():Void
	{
		var part = createPart(null, 0, 1000);
		part.__time = 0;
		part.dispose();
		part.__open(source);
		Assert.equals("dispose", source.takeLog());

		// It goes to the time that it is for
		part = createPart(null, 300, 1000);
		part.__time = 500;
		part.__open(source);
		Assert.equals("seek 200", source.takeLog());
		part.__time = 300;
		part.__open(source);
		Assert.equals("", source.takeLog());
	}

	public function test_partAfterPart():Void
	{
		// The first is over before the second has a picture, and the third comes: only one is kept
		var player = createAppendPlayer(3000);
		var second = new FakeSource();
		var third = new FakeSource();
		player.parts = [createPart(source, 0, 1000), createPart(second, 1001, 2000), createPart(third, 2001, 3000)];
		player.__update();
		source.onComplete.dispatch();
		player.__update();
		player.__update();
		Assert.isFalse(source.isDisposed);
		second.onComplete.dispatch();
		player.__update();
		player.__update();
		Assert.isTrue(source.isDisposed);
		Assert.isFalse(second.isDisposed);
		Assert.isFalse(third.isDisposed);
		third.hasFrame = true;
		player.__update();
		Assert.isTrue(second.isDisposed);
	}

	@:timeout(30000)
	public function test_partDisposed(async:Async):Void
	{
		var bytes:Bytes = SampleVideo.file();
		var part = new AppendPart({start: 0, end: 1000, bytes: bytes}, 0);
		wait(function() return part.source != null, function()
		{
			Assert.isFalse(part.hasFailed);
			// Once it plays, an error is one of the video, whose file is still open
			part.source.onError.dispatch("it broke");
			Assert.isTrue(part.hasFailed);
			part.dispose();
			Assert.isFalse(sys.FileSystem.exists(part.__path));

			// Before it is open
			part = new AppendPart({start: 0, end: 1000, bytes: bytes}, 0);
			part.dispose();
			wait(function() return part.source != null, function()
			{
				Assert.isFalse(part.source.hasVideo);
				Assert.isFalse(sys.FileSystem.exists(part.__path));
				async.done();
			});
		});
	}
}

private class FakeSource extends VideoSource
{
	public var at:Int = 0;
	public var dropped:Int = 0;
	public var duration:Int = 2000;

	// Whether a seek to the end is over at once while it plays, as in Lime when nothing is left to decode
	public var endsAtOnce:Bool = false;

	// How far a seek misses
	public var error:Int = 0;
	public var frameWidth:Int = 1;
	public var hasFrame:Bool = false;
	public var isDisposed:Bool = false;
	public var isPlaying:Bool = false;
	public var isVideo:Bool = true;
	public var onRead:Void->Void;
	public var rateOfFrames:Float = 15;
	public var side:Float = 0;
	public var size:Float = 1000;
	public var speed:Float = 0;
	public var volume:Float = 1;

	private var log:Array<String> = [];
	private var pixels:UInt8Array = new UInt8Array(4);

	public function new()
	{
		super();
	}

	public function takeLog():String
	{
		var result = log.join(", ");
		log = [];
		return result;
	}

	public override function dispose():Void
	{
		log.push("dispose");
		isDisposed = true;
	}

	public override function pause():Void
	{
		log.push("pause");
		isPlaying = false;
	}

	public override function play():Void
	{
		log.push("play");
		// Lime begins again at the end
		if (!isPlaying && duration > 0 && at >= duration) at = 0;
		isPlaying = true;
	}

	public override function readFrame(frame:VideoFrame):Bool
	{
		if (onRead != null) onRead();
		if (!hasFrame) return false;

		hasFrame = false;
		frame.width = frameWidth;
		frame.height = 1;
		frame.data = pixels;
		return true;
	}

	private override function get_bytesLoaded():Float
	{
		return size;
	}

	private override function get_bytesTotal():Float
	{
		return size;
	}

	private override function get_currentTime():Int
	{
		return at;
	}

	private override function set_currentTime(value:Int):Int
	{
		log.push("seek " + value);
		at = value + error;
		if (endsAtOnce && isPlaying && at >= duration)
		{
			isPlaying = false;
			onComplete.dispatch();
		}
		return value;
	}

	private override function get_droppedFrames():Int
	{
		return dropped;
	}

	private override function get_frameRate():Float
	{
		return rateOfFrames;
	}

	private override function set_gain(value:Float):Float
	{
		return volume = value;
	}

	private override function get_hasVideo():Bool
	{
		return isVideo;
	}

	private override function get_height():Int
	{
		return 180;
	}

	private override function get_length():Int
	{
		return duration;
	}

	private override function set_pan(value:Float):Float
	{
		return side = value;
	}

	private override function get_playing():Bool
	{
		return isPlaying;
	}

	private override function set_rate(value:Float):Float
	{
		return speed = value;
	}

	private override function get_width():Int
	{
		return 320;
	}
}

// Takes its videos from a test
@:access(openfl.net._internal)
private class FakeAppendPlayer extends AppendPlayer
{
	public var isReal:Bool = false;
	public var parts:Array<AppendPart> = [];

	private var opened:Array<Int> = [];

	public function takeOpened():String
	{
		var result = opened.join(" ");
		opened = [];
		return result;
	}

	private override function __open():Void
	{
		if (isReal)
		{
			super.__open();
			return;
		}

		__next = parts.shift();
		opened.push(__next.start);
		__end = __next.end;
	}
}
#end

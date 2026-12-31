package;

import haxe.Timer;
#if (sys && lime >= "8.4.0")
import lime.media.VideoDecoder;
import lime.media.VideoFrame;
#end
import openfl.display.BitmapData;
import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.TypeError;
import openfl.events.AsyncErrorEvent;
import openfl.events.Event;
import openfl.events.NetStatusEvent;
import openfl.media.SoundTransform;
import openfl.media.Video;
import openfl.net.NetConnection;
import openfl.net.NetStream;
import openfl.net.NetStreamAppendBytesAction;
import openfl.net.NetStreamPlayOptions;
import openfl.utils.ByteArray;
import openfl.Lib;
#if (sys || flash)
import openfl.filesystem.File;
import openfl.filesystem.FileMode;
import openfl.filesystem.FileStream;
#end
import utest.Assert;
import utest.Async;
import utest.Test;

/**
	The expected values were read from Adobe AIR 32.
**/
class NetStreamTest extends Test
{
	private var codes:Array<String>;
	private var directory:#if (sys || flash) File #else Dynamic #end;
	private var infos:Array<Dynamic>;
	private var stream:NetStream;

	#if flash
	// The first streams of an application that has only just begun play nothing
	@:timeout(5000)
	public function setupClass(async:Async):Void
	{
		Timer.delay(function() async.done(), 1000);
	}
	#end

	public function setup():Void
	{
		var connection = new NetConnection();
		connection.connect(null);
		use(new NetStream(connection));
		stream.client = {};
	}

	private function use(newStream:NetStream):Void
	{
		stream = newStream;
		stream.soundTransform = new SoundTransform(0);
		codes = [];
		infos = [];
		stream.addEventListener(NetStatusEvent.NET_STATUS, function(event)
		{
			// Those of the test before may still have something to say
			if (event.target != stream) return;

			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			codes.push(event.info.code);
			infos.push(event.info);
		});
	}

	public function teardown():Void
	{
		stream.close();
		#if (sys || flash)
		if (directory != null)
		{
			try
			{
				directory.deleteDirectory(true);
			}
			catch (e:Dynamic)
			{
				// AIR lets go of the file a little later
			}
		}
		directory = null;
		#end
	}

	#if (sys || flash)
	private function createFile():String
	{
		directory = File.createTempDirectory();
		directory.createDirectory();
		var file = directory.resolvePath(#if flash "video.flv" #else "video.mp4" #end);
		#if flash
		var output = new FileStream();
		output.open(file, FileMode.WRITE);
		output.writeBytes(SampleVideo.file());
		output.close();
		return file.url;
		#else
		var video = SampleVideo.file();
		var output = sys.io.File.write(file.nativePath, true);
		output.writeFullBytes(video, 0, video.length);
		output.close();
		return file.nativePath;
		#end
	}
	#end

	private function check<T:Error>(type:Class<T>, id:Int, call:Void->Void, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail("no error", pos);
		}
		catch (e:Dynamic)
		{
			Assert.isTrue(#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (e, type), Std.string(e), pos);
			Assert.equals(id, (e : Error).errorID, pos);
		}
	}

	// Goes on when something is so, or after some seconds
	private function wait(isSo:Void->Bool, goOn:Void->Void, seconds:Float = 20):Void
	{
		var end = Timer.stamp() + seconds;
		var timer = new Timer(10);
		timer.run = function()
		{
			#if !flash
			#if (sys && haxe_ver >= 4.2)
			@:privateAccess sys.thread.Thread.processEvents();
			#end
			// Without an application, nothing else makes frames, also when another test made a stage
			if (lime.app.Application.current == null) Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			#end

			if (isSo() || Timer.stamp() > end)
			{
				timer.stop();
				goOn();
			}
		}
	}

	private function has(code:String):Bool
	{
		return codes.indexOf(code) != -1;
	}

	public function test_new():Void
	{
		#if flash
		check(TypeError, 2007, function() new NetStream(null));
		check(ArgumentError, 2126, function() new NetStream(new NetConnection()));
		#else
		// OpenFL has never thrown an error for these
		for (connection in [null, new NetConnection()])
		{
			use(new NetStream(connection));
			Assert.equals(stream, stream.client);
			Assert.isTrue(stream.info.isLive);
			test_idle();
			stream.close();
			Assert.equals(0, stream.time);
		}
		#end
	}

	#if (!flash && (sys || (js && html5)) && lime >= "8.4.0")
	private function playWithout(connection:NetConnection, client:Dynamic, done:Void->Void):Void
	{
		var heard:Array<String> = [];
		if (connection != null)
		{
			connection.addEventListener(NetStatusEvent.NET_STATUS, function(event) heard.push(event.info.code));
		}
		use(new NetStream(connection));
		stream.client = client;
		var video = new Video();
		video.attachNetStream(stream);
		#if sys
		var file = createFile();
		#else
		var bytes:haxe.io.Bytes = SampleVideo.file();
		var file = js.html.URL.createObjectURL(new js.html.Blob([bytes.getData()], {type: "video/mp4"}));
		#end
		stream.play(file);

		wait(function() return stream.time > 0.3, function()
		{
			Assert.isTrue(stream.time > 0.3);
			Assert.equals(320, video.videoWidth);
			Assert.equals(180, video.videoHeight);
			stream.pause();
			stream.seek(0.1);
			stream.resume();

			wait(function() return has("NetStream.Play.Stop"), function()
			{
				Assert.isTrue(has("NetStream.Play.Start"));
				#if (js && html5)
				// The connection hears it too in a browser, whether it is connected or not
				if (connection != null) Assert.isTrue(heard.indexOf("NetStream.Play.Start") != -1);
				#end
				stream.close();
				Assert.equals(0, video.videoWidth);
				#if sys
				directory.deleteDirectory(true);
				directory = null;
				#else
				js.html.URL.revokeObjectURL(file);
				#end
				done();
			});
		});
	}

	@:timeout(60000)
	public function test_play_not_connected(async:Async):Void
	{
		playWithout(new NetConnection(), {}, function() async.done());
	}

	@:timeout(60000)
	public function test_play_without_connection(async:Async):Void
	{
		playWithout(null, {}, function() async.done());
	}

	// Flash throws an error for a client that is null
	@:timeout(60000)
	public function test_play_without_client(async:Async):Void
	{
		var connection = new NetConnection();
		connection.connect(null);
		playWithout(connection, null, function()
		{
			Assert.isNull(stream.client);
			async.done();
		});
	}
	#end

	public function test_defaults():Void
	{
		var connection = new NetConnection();
		connection.connect(null);
		var stream = new NetStream(connection);
		Assert.equals(128, stream.audioCodec);
		Assert.equals(0, stream.bufferLength);
		Assert.equals(0, stream.bufferTime);
		Assert.equals(0, stream.bytesLoaded);
		Assert.equals(0, stream.bytesTotal);
		Assert.isFalse(stream.checkPolicyFile);
		Assert.equals(stream, stream.client);
		Assert.equals(0, stream.currentFPS);
		Assert.equals(0, stream.decodedFrames);
		Assert.equals(0, stream.liveDelay);
		Assert.equals(3, stream.objectEncoding);
		Assert.equals(1, stream.soundTransform.volume);
		Assert.equals(0, stream.time);
		Assert.isTrue(stream.useHardwareDecoder);
		Assert.equals(2048, stream.videoCodec);
		#if !flash
		// The name it had until OpenFL 9.6
		Assert.equals(2048, stream.videoCode);
		#end
	}

	public function test_properties():Void
	{
		stream.bufferTime = 3;
		Assert.equals(3, stream.bufferTime);
		stream.bufferTime = 0.05;
		Assert.equals(0.1, stream.bufferTime);
		stream.bufferTime = -1;
		Assert.equals(0.1, stream.bufferTime);

		stream.useHardwareDecoder = false;
		Assert.isFalse(stream.useHardwareDecoder);
		#if flash
		check(TypeError, 2004, function() stream.client = null);
		#else
		stream.client = null;
		Assert.isNull(stream.client);
		#end
	}

	// Nothing plays yet
	public function test_idle():Void
	{
		stream.step(1);
		stream.pause();
		stream.resume();
		stream.togglePause();
		stream.seek(1);
		Assert.equals(0, codes.length);
		check(ArgumentError, 2001, function() stream.play2(null));
	}

	public function test_info():Void
	{
		var info = stream.info;
		Assert.isTrue(info.isLive);
		Assert.isNull(info.metaData);
		Assert.isNull(info.resourceName);
		Assert.equals(0, info.playbackBytesPerSecond);
		Assert.equals(0, info.videoBufferLength);
		Assert.isFalse(info == stream.info);
	}

	public function test_appendBytes_errors():Void
	{
		var bytes = SampleVideo.video();
		check(TypeError, 2004, function() stream.appendBytes(bytes));
		check(TypeError, 2004, function() stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN));

		stream.play(null);
		check(TypeError, 2004, function() stream.appendBytes(null));
		check(TypeError, 2004, function() stream.appendBytesAction(null));
		check(TypeError, 2004, function() stream.appendBytesAction("resetbegin"));
		stream.appendBytes(new ByteArray());
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		Assert.equals(0.1, stream.bufferTime);

		stream.close();
		stream.appendBytes(bytes);
		Assert.equals(0, stream.bufferLength);

		// Without a name there is no file to play
		stream.play2(new NetStreamPlayOptions());
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		stream.appendBytes(bytes);
		Assert.equals(0, codes.length);
	}

	#if (flash || lime >= "8.4.0")
	public function test_appendBytes_seekPoints():Void
	{
		var points:Array<Array<Float>> = [];
		stream.client = {onSeekPoint: function(time:Float, position:Float) points.push([time, position])};
		var bytes = SampleVideo.video();
		stream.play(null);

		// The point is known when its tag has come as a whole
		var start = SampleVideo.tag(bytes, #if flash 1 #else 2 #end);
		var end = SampleVideo.tag(bytes, #if flash 2 #else 3 #end) - 4;
		var part = new ByteArray();
		part.writeBytes(bytes, 0, end - 1);
		part.position = 10;
		stream.appendBytes(part);
		Assert.equals(0, points.length);
		Assert.equals(10, part.position);
		Assert.equals(0, stream.bytesLoaded);
		part = new ByteArray();
		part.writeBytes(bytes, end - 1, 1);
		stream.appendBytes(part);
		Assert.equals("[[0," + start + "]]", haxe.Json.stringify(points));

		// The count begins anew, and with a tag instead of a file
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_SEEK);
		part = new ByteArray();
		part.writeBytes(bytes, start, end - start);
		part[7] = 0;
		part[5] = 1;
		stream.appendBytes(part);
		Assert.equals("[[0," + start + "],[0.256,0]]", haxe.Json.stringify(points));

		// A tag that is not whole is dropped
		part.length = 20;
		stream.appendBytes(part);
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		stream.appendBytes(bytes);
		Assert.equals("[[0," + start + "],[0.256,0],[0," + start + "]]", haxe.Json.stringify(points));
	}

	@:timeout(60000)
	public function test_appendBytes(async:Async):Void
	{
		var metaData:Dynamic = null;
		var ended = false;
		stream.client = {
			onMetaData: function(value) metaData = value,
			onPlayStatus: function(_) ended = true
		};
		var video = new Video();
		video.attachNetStream(stream);

		// In small parts, whose ends have nothing to do with those of the tags
		var bytes = SampleVideo.video();
		var position = 0;
		var length:Int = bytes.length;
		stream.play(null);
		while (position < length)
		{
			var part = new ByteArray();
			part.writeBytes(bytes, position, Std.int(Math.min(97, length - position)));
			stream.appendBytes(part);
			position += 97;
		}
		stream.appendBytesAction(NetStreamAppendBytesAction.END_SEQUENCE);
		Assert.floatEquals(0.933, stream.bufferLength, 0.001);
		Assert.equals(0, stream.time);
		Assert.equals(0, codes.length);

		wait(function() return has("NetStream.Buffer.Empty"), function()
		{
			// AIR has Buffer.Full both before and after the flush
			codes.remove("NetStream.Buffer.Flush");
			while (codes.length > 2 && codes[1] == "NetStream.Buffer.Full") codes.shift();
			Assert.equals("NetStream.Buffer.Full NetStream.Buffer.Empty", codes.join(" "));
			Assert.equals("status", infos[0].level);
			Assert.equals(320, metaData.width);
			Assert.equals(180, metaData.height);
			Assert.equals(320, video.videoWidth);
			Assert.equals(180, video.videoHeight);
			Assert.floatEquals(0.933, stream.time, 0.001);
			Assert.floatEquals(0, stream.bufferLength, 0.001);
			Assert.isTrue(stream.decodedFrames > 3);
			Assert.equals(#if flash 2 #else 7 #end, stream.videoCodec);
			#if !flash
			Assert.equals(7, stream.videoCode);
			#end
			Assert.equals(128, stream.audioCodec);
			Assert.equals(320, stream.info.metaData.width);
			Assert.isFalse(stream.info.isLive);
			Assert.isFalse(ended);

			stream.close();
			Assert.equals(0, stream.time);
			Assert.equals(0, stream.decodedFrames);
			Assert.equals(2048, stream.videoCodec);
			Assert.equals(0, video.videoWidth);
			Assert.equals(0, video.videoHeight);
			async.done();
		});
	}

	@:timeout(60000)
	public function test_appendBytes_waits(async:Async):Void
	{
		var bytes = SampleVideo.video();
		// Up to the picture at 0.4 seconds
		var middle = SampleVideo.tag(bytes, #if flash 8 #else 9 #end);
		var part = new ByteArray();
		part.writeBytes(bytes, 0, middle);
		stream.play(null);
		stream.appendBytes(part);
		Assert.floatEquals(0.4, stream.bufferLength, 0.001);

		wait(function() return has("NetStream.Buffer.Empty"), function()
		{
			Assert.equals("NetStream.Buffer.Full NetStream.Buffer.Empty", codes.join(" "));
			Assert.floatEquals(0.4, stream.time, 0.11);
			var frames = stream.decodedFrames;

			// The rest of the file goes on where the first part ended
			part = new ByteArray();
			part.writeBytes(bytes, middle, bytes.length - middle);
			stream.appendBytes(part);
			codes = [];

			wait(function() return has("NetStream.Buffer.Empty"), function()
			{
				Assert.equals("NetStream.Buffer.Full NetStream.Buffer.Empty", codes.join(" "));
				Assert.floatEquals(0.933, stream.time, 0.11);
				// Only what is new
				Assert.isTrue(stream.decodedFrames - frames > 2 && stream.decodedFrames - frames < 12);
				async.done();
			});
		});
	}

	// As a download gives them
	@:timeout(60000)
	public function test_appendBytes_pieces(async:Async):Void
	{
		var bytes = SampleVideo.video();
		var length:Int = bytes.length;
		stream.play(null);
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);

		var position = 0;
		var timer = new Timer(30);
		timer.run = function()
		{
			var piece = new ByteArray();
			piece.writeBytes(bytes, position, Std.int(Math.min(length - position, length / 12)));
			stream.appendBytes(piece);
			position += piece.length;
			if (position < length) return;

			timer.stop();
			stream.appendBytesAction(NetStreamAppendBytesAction.END_SEQUENCE);
			wait(function() return has("NetStream.Buffer.Flush") && codes[codes.length - 1] == "NetStream.Buffer.Empty", function()
			{
				Assert.isTrue(has("NetStream.Buffer.Full"));
				Assert.floatEquals(0.933, stream.time, 0.11);
				// On a busy machine AIR may not decode them all
				Assert.isTrue(stream.decodedFrames >= #if flash 1 #else 8 #end);
				async.done();
			});
		}
	}

	@:timeout(60000)
	public function test_appendBytes_playlist(async:Async):Void
	{
		var bytes = SampleVideo.video();
		stream.play(null);
		stream.appendBytes(bytes);
		stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
		stream.appendBytes(bytes);
		stream.appendBytesAction(NetStreamAppendBytesAction.END_SEQUENCE);
		// The second begins at the time of the last picture of the first
		var length = 1.866;
		Assert.floatEquals(length, stream.bufferLength, 0.001);

		wait(function() return has("NetStream.Buffer.Empty"), function()
		{
			// AIR may say again that it is full, just before it is empty
			Assert.equals("NetStream.Buffer.Full NetStream.Buffer.Flush", codes.slice(0, 2).join(" "));
			Assert.floatEquals(length, stream.time, 0.001);
			async.done();
		});
	}

	@:timeout(60000)
	public function test_appendBytes_seek(async:Async):Void
	{
		var bytes = SampleVideo.video();
		stream.play(null);
		stream.appendBytes(bytes);

		wait(function() return stream.time > 0.2, function()
		{
			codes = [];
			infos = [];
			stream.seek(0.5);
			Assert.equals("NetStream.SeekStart.Notify", codes.join(" "));
			Assert.equals("Start Seeking 500", infos[0].description);
			Assert.equals(0, stream.bufferLength);

			// Nobody knows where these bytes are from
			stream.appendBytes(bytes);
			Assert.equals(0, stream.bufferLength);

			wait(function() return has("NetStream.Seek.Notify"), function()
			{
				Assert.equals("NetStream.SeekStart.Notify NetStream.Seek.Notify", codes.join(" "));
				Assert.equals(0.5, infos[1].seekPoint);

				codes = [];
				stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
				stream.appendBytes(bytes);
				Assert.floatEquals(0.933, stream.bufferLength, 0.001);

				wait(function() return has("NetStream.Buffer.Full") && stream.time > 0.1, function()
				{
					// The time begins anew with the bytes
					Assert.isTrue(stream.time < 0.9);
					async.done();
				});
			});
		});
	}

	#if (js && html5)
	@:timeout(60000)
	public function test_appendBytes_seekKeepsPicture(async:Async):Void
	{
		var bytes = SampleVideo.video();
		stream.play(null);
		stream.appendBytes(bytes);

		wait(function() return stream.time > 0.2, function()
		{
			var picture = @:privateAccess stream.__picture;
			var old = picture.element;
			var frames = stream.decodedFrames;
			stream.seek(0.5);
			stream.appendBytesAction(NetStreamAppendBytesAction.RESET_BEGIN);
			stream.appendBytes(bytes);
			codes = [];

			// In each frame there is something to draw, and the buffer is full with the first new picture
			var checked = 0;
			wait(function()
			{
				if (picture.element == old)
				{
					checked++;
					Assert.isTrue(old.readyState >= 2, "no picture in frame " + checked);
					Assert.isFalse(has("NetStream.Buffer.Full"));
				}
				return stream.decodedFrames > frames;
			}, function()
			{
				Assert.isTrue(checked > 0);
				Assert.isTrue(picture.element != old);
				Assert.isTrue(picture.element.readyState >= 2);
				async.done();
			});
		});
	}
	#end

	@:timeout(60000)
	public function test_appendBytes_badSeek(async:Async):Void
	{
		var bytes = SampleVideo.video();
		stream.play(null);
		stream.appendBytes(bytes);

		wait(function() return stream.time > 0.2, function()
		{
			// It plays on, but bytes are ignored as after any seek
			codes = [];
			infos = [];
			stream.seek(-1);
			Assert.equals(0, codes.length);
			Assert.isTrue(stream.bufferLength > 0.3);
			stream.appendBytes(bytes);
			Assert.isTrue(stream.bufferLength < 0.8);

			wait(function() return has("NetStream.Buffer.Empty"), function()
			{
				Assert.equals("NetStream.Seek.Notify NetStream.Buffer.Empty", codes.join(" "));
				Assert.equals(-1, infos[0].seekPoint);
				Assert.floatEquals(0.933, stream.time, 0.11);
				async.done();
			});
		});
	}

	@:timeout(60000)
	public function test_appendBytes_pause(async:Async):Void
	{
		stream.play(null);
		stream.appendBytes(SampleVideo.video());

		wait(function() return stream.time > 0.2, function()
		{
			codes = [];
			infos = [];
			stream.pause();
			stream.pause();
			Assert.equals("NetStream.Pause.Notify NetStream.Pause.Notify", codes.join(" "));
			Assert.equals("Pausing", infos[0].description);
			var time = stream.time;

			wait(function() return false, function()
			{
				Assert.floatEquals(time, stream.time, 0.07);
				stream.togglePause();
				Assert.equals("NetStream.Unpause.Notify", codes[2]);
				Assert.equals("Unpausing", infos[2].description);

				wait(function() return stream.time > time + 0.2, function()
				{
					Assert.isTrue(stream.time > time + 0.2);
					stream.togglePause();
					Assert.equals("NetStream.Pause.Notify", codes[3]);
					async.done();
				});
			}, 0.4);
		});
	}

	@:timeout(60000)
	public function test_appendBytes_sound(async:Async):Void
	{
		stream.play(null);
		stream.appendBytes(SampleVideo.sound());
		stream.appendBytesAction(NetStreamAppendBytesAction.END_SEQUENCE);
		Assert.equals(2048, stream.videoCodec);
		Assert.floatEquals(0.192, stream.bufferLength, 0.001);

		wait(function() return has("NetStream.Buffer.Empty") || stream.time >= 0.192, function()
		{
			Assert.isTrue(has("NetStream.Buffer.Full"));
			Assert.floatEquals(0.192, stream.time, 0.001);
			Assert.equals(0, stream.decodedFrames);
			// AIR does not say so on a machine without a sound card
			#if !flash
			Assert.equals(10, stream.audioCodec);
			#end
			async.done();
		});
	}
	#end

	#if (!flash && lime >= "8.4.0")
	// The expected picture is the one that Lime decodes. AIR only draws a stream whose server allows it.
	@:timeout(60000)
	public function test_draw(async:Async):Void
	{
		var video = new Video();
		video.attachNetStream(stream);
		stream.play(null);
		stream.pause();
		stream.appendBytes(SampleVideo.video());

		wait(function() return stream.decodedFrames > 0, function()
		{
			var picture = new BitmapData(320, 180, true, 0);
			picture.draw(video);

			#if sys
			var decoder = VideoDecoder.fromBytes(SampleVideo.file(), BGRA);
			var frame = new VideoFrame();
			// It decodes in the background
			for (i in 0...500)
			{
				if (decoder.readFrame(frame)) break;
				Sys.sleep(0.01);
			}
			for (point in [[0, 0], [50, 20], [160, 90], [250, 100], [319, 179]])
			{
				var i = (point[1] * 320 + point[0]) * 4;
				var color = (frame.data[i + 2] << 16) | (frame.data[i + 1] << 8) | frame.data[i];
				Assert.equals(StringTools.hex(color, 6), StringTools.hex(picture.getPixel(point[0], point[1]), 6));
			}
			decoder.close();
			#end
			Assert.equals(0xFF, picture.getPixel32(160, 90) >>> 24);
			Assert.isFalse(picture.getPixel(50, 20) == picture.getPixel(250, 100));

			// The picture stays when the video goes, until it is cleared
			video.attachNetStream(null);
			#if sys
			var color = picture.getPixel32(160, 90);
			picture.fillRect(picture.rect, 0);
			picture.draw(video);
			Assert.equals(color, picture.getPixel32(160, 90));
			video.clear();
			#end
			picture.fillRect(picture.rect, 0);
			picture.draw(video);
			Assert.equals(0, picture.getPixel32(160, 90));
			async.done();
		});
	}
	#end

	#if (js && html5)
	@:timeout(60000)
	public function test_play_html5(async:Async):Void
	{
		var metaData:Dynamic = null;
		stream.client = {onMetaData: function(value) metaData = value};
		var video = new Video();
		video.attachNetStream(stream);
		var bytes:haxe.io.Bytes = SampleVideo.file();
		var url = js.html.URL.createObjectURL(new js.html.Blob([bytes.getData()], {type: "video/mp4"}));
		// It plays from the element of the stream, also after bytes
		stream.play(null);
		stream.play(url);

		wait(function() return stream.time > 0.3, function()
		{
			Assert.isTrue(has("NetStream.Play.Start"));
			Assert.isFalse(has("NetStream.Buffer.Full"));
			Assert.equals(320, metaData.width);
			Assert.equals(320, video.videoWidth);
			Assert.equals(180, video.videoHeight);
			Assert.equals(url, stream.info.resourceName);
			Assert.equals(320, stream.info.metaData.width);

			codes = [];
			stream.seek(0.1);
			Assert.equals("NetStream.SeekStart.Notify", codes[0]);

			wait(function() return has("NetStream.Play.Complete"), function()
			{
				Assert.isTrue(has("NetStream.Play.Stop"));
				stream.close();
				Assert.equals(0, stream.time);
				Assert.equals(0, video.videoWidth);

				// A stream that was closed plays again
				stream.play(url);
				wait(function() return stream.time > 0.2, function()
				{
					Assert.isTrue(stream.time > 0.2);
					Assert.equals(320, video.videoWidth);
					js.html.URL.revokeObjectURL(url);
					async.done();
				});
			});
		});
	}
	#end

	#if (flash || (sys && lime >= "8.4.0"))
	@:timeout(60000)
	public function test_play(async:Async):Void
	{
		var metaData:Dynamic = null;
		var playStatus:Dynamic = null;
		stream.client = {
			onMetaData: function(value)
			{
				Assert.isTrue(has("NetStream.Play.Start"));
				metaData = value;
			},
			onPlayStatus: function(value)
			{
				Assert.isTrue(has("NetStream.Play.Stop"));
				playStatus = value;
			}
		};
		var video = new Video();
		video.attachNetStream(stream);
		var file = createFile();
		stream.play(file);
		Assert.equals(0.1, stream.bufferTime);
		Assert.equals(0, codes.length);
		// The bytes of a file are not for the application to give
		check(TypeError, 2004, function() stream.appendBytes(new ByteArray()));

		wait(function() return stream.time > 0.3, function()
		{
			Assert.equals("NetStream.Play.Start NetStream.Buffer.Full NetStream.Buffer.Flush", codes.join(" "));
			Assert.equals("status", infos[0].level);
			Assert.equals(320, metaData.width);
			Assert.equals(180, metaData.height);
			Assert.floatEquals(1, metaData.duration, 0.07);
			Assert.equals(320, video.videoWidth);
			Assert.equals(180, video.videoHeight);
			Assert.isTrue(stream.decodedFrames > 1);
			// AIR counts for a second first
			#if !flash
			Assert.isTrue(stream.currentFPS > 1);
			#end
			Assert.isTrue(stream.bufferLength > 0 && stream.bufferLength < 0.7);
			var size:Int = SampleVideo.file().length;
			Assert.equals(size, stream.bytesLoaded);
			Assert.equals(size, stream.bytesTotal);
			var info = stream.info;
			Assert.isFalse(info.isLive);
			Assert.equals(file, info.resourceName);
			Assert.equals(320, info.metaData.width);
			Assert.isTrue(info.playbackBytesPerSecond > size * 0.9 && info.playbackBytesPerSecond < size * 1.1);
			Assert.equals(stream.bufferLength, info.videoBufferLength);
			codes = [];
			infos = [];

			wait(function() return has("NetStream.Buffer.Empty"), function()
			{
				codes.remove("NetStream.Buffer.Full");
				Assert.equals("NetStream.Play.Stop NetStream.Buffer.Empty", codes.join(" "));
				Assert.equals("NetStream.Play.Complete", playStatus.code);
				Assert.equals("status", playStatus.level);
				Assert.floatEquals(0.97, stream.time, 0.07);
				Assert.equals(0, stream.bufferLength);

				stream.close();
				Assert.equals(0, stream.time);
				Assert.equals(0, stream.bytesTotal);
				Assert.equals(0, stream.currentFPS);
				Assert.isNull(stream.info.resourceName);
				async.done();
			});
		});
	}

	@:timeout(60000)
	public function test_play_seek(async:Async):Void
	{
		stream.play(createFile());

		wait(function() return stream.time > 0.2, function()
		{
			codes = [];
			infos = [];
			stream.seek(-1);
			stream.seek(Math.NaN);
			Assert.equals("NetStream.Seek.Failed NetStream.Seek.Failed", codes.join(" "));
			Assert.equals("status", infos[0].level);

			codes = [];
			infos = [];
			stream.seek(100);
			Assert.equals("NetStream.SeekStart.Notify", codes.shift());
			Assert.equals("Start Seeking 100000", infos.shift().description);

			wait(function() return codes.length > 0, function()
			{
				Assert.equals("NetStream.Seek.InvalidTime", codes[0]);
				Assert.equals("error", infos[0].level);
				// AIR only seeks to key frames, of which this video has one
				Assert.floatEquals(#if flash 0 #else 1 #end, infos[0].details, 0.07);
				Assert.isTrue(stream.time < 0.9);

				codes = [];
				stream.pause();
				Assert.equals("NetStream.Pause.Notify", codes.shift());
				var time = #if flash 0 #else 0.6 #end;
				stream.seek(time);
				Assert.equals("NetStream.SeekStart.Notify", codes.join(" "));

				wait(function() return has("NetStream.Seek.Complete"), function()
				{
					codes.remove("NetStream.Buffer.Flush");
					// AIR gives this one before or after the last
					codes.remove("NetStream.Buffer.Full");
					Assert.equals("NetStream.SeekStart.Notify NetStream.Seek.Notify NetStream.Seek.Complete", codes.join(" "));
					#if !flash
					Assert.floatEquals(time, stream.time, 0.02);
					#end

					// In AIR it can still be the time from before the seek
					wait(function() return Math.abs(stream.time - time) <= 0.02, function()
					{
						stream.resume();

						wait(function() return stream.time > time + 0.1, function()
						{
							Assert.isTrue(stream.time > time + 0.1 && stream.time < time + 0.35);
							async.done();
						});
					});
				});
			});
		});
	}

	#if !flash
	#if (flash || sys)
	// The picture can be there before the player hears that it has moved
	@:timeout(60000)
	public function test_play_seekWithFastPicture(async:Async):Void
	{
		stream.play(createFile());

		wait(function() return stream.time > 0.2, function()
		{
			stream.pause();
			codes = [];
			stream.seek(#if flash 0 #else 0.6 #end);
			#if !flash
			// Long enough for the picture, and only then the frame, before any timer
			Sys.sleep(0.3);
			Lib.current.dispatchEvent(new Event(Event.ENTER_FRAME));
			#end

			wait(function() return has("NetStream.Seek.Complete") && has("NetStream.Buffer.Full"), function()
			{
				Assert.isTrue(has("NetStream.Buffer.Full"));
				Assert.equals("NetStream.SeekStart.Notify", codes[0]);
				Assert.equals("NetStream.Seek.Notify", codes[1]);
				Assert.isTrue(has("NetStream.Seek.Complete"));
				async.done();
			}, 5);
		});
	}
	#end

	@:timeout(60000)
	public function test_play_seekToEnd(async:Async):Void
	{
		var duration = 0.0;
		stream.client = {onMetaData: function(value) duration = value.duration};
		var file = createFile();
		stream.play(file);

		wait(function() return stream.time > 0.1, function()
		{
			codes = [];
			stream.seek(duration);
			wait(function() return has("NetStream.Buffer.Empty"), function()
			{
				Assert.isTrue(has("NetStream.Play.Stop"));
				Assert.isFalse(has("NetStream.Seek.InvalidTime"));

				// It does not begin again
				wait(function() return stream.time < duration - 0.1, function()
				{
					Assert.floatEquals(duration, stream.time, 0.01);

					// Nor when it was paused, or is at its end already
					stream.pause();
					stream.seek(duration);
					codes = [];
					stream.resume();
					wait(function() return stream.time < duration - 0.1, function()
					{
						Assert.floatEquals(duration, stream.time, 0.01);
						Assert.isTrue(has("NetStream.Play.Stop"));

						// What stops the stream may close it
						stream.play(file);
						wait(function() return stream.time > 0.1, function()
						{
							stream.addEventListener(NetStatusEvent.NET_STATUS, function(event) if (event.info.code == "NetStream.Play.Stop") stream.close());
							codes = [];
							stream.seek(duration);
							wait(function() return has("NetStream.Play.Stop"), function()
							{
								Assert.equals("NetStream.Play.Stop", codes[codes.length - 1]);
								async.done();
							});
						});
					}, 0.5);
				}, 0.5);
			});
		});
	}
	#end

	@:timeout(60000)
	public function test_play_again(async:Async):Void
	{
		var file = createFile();
		stream.play(file);

		wait(function() return stream.time > 0.2, function()
		{
			codes = [];
			var options = new NetStreamPlayOptions();
			options.streamName = file;
			stream.play2(options);

			wait(function() return has("NetStream.Buffer.Full") && stream.time > 0.1, function()
			{
				Assert.equals("NetStream.Play.Start", codes[0]);
				Assert.isTrue(stream.time < 0.6);

				// A pause holds for what plays, not for what plays next
				stream.pause();
				stream.play(file);
				wait(function() return stream.time > 0.2, function()
				{
					Assert.isTrue(stream.time > 0.2);
					async.done();
				});
			});
		});
	}

	@:timeout(60000)
	public function test_play_missing(async:Async):Void
	{
		stream.play("nothing.mp4");

		wait(function() return codes.length > 0, function()
		{
			Assert.equals("NetStream.Play.StreamNotFound", codes.join(" "));
			Assert.equals("error", infos[0].level);
			async.done();
		});
	}

	@:timeout(60000)
	public function test_client(async:Async):Void
	{
		var errors:Array<AsyncErrorEvent> = [];
		stream.addEventListener(AsyncErrorEvent.ASYNC_ERROR, function(event)
		{
			Assert.isFalse(event.bubbles);
			Assert.isFalse(event.cancelable);
			errors.push(event);
		});
		var file = createFile();

		// An object without the method is no mistake
		stream.play(file);
		wait(function() return has("NetStream.Buffer.Full"), function()
		{
			Assert.equals(0, errors.length);

			// The stream itself is the client of a new stream
			codes = [];
			stream.client = stream;
			stream.play(file);
			wait(function() return errors.length > 0, function()
			{
				Assert.equals(1069, errors[0].errorID);
				Assert.equals("Error #2095: flash.net.NetStream was unable to invoke callback onMetaData.", errors[0].text);

				errors = [];
				stream.client = {onMetaData: function(_) throw new Error("mine", 5)};
				stream.play(file);
				wait(function() return errors.length > 0, function()
				{
					Assert.equals("mine", (errors[0].error : Error).message);

					errors = [];
					stream.client = {onMetaData: 5};
					stream.play(file);
					wait(function() return errors.length > 0, function()
					{
						Assert.equals(1006, errors[0].errorID);
						async.done();
					});
				});
			});
		});
	}
	#end
}

package openfl.net._internal;

#if (!flash && lime >= "8.4.0")
import lime.media.VideoSource;

/**
	Plays a file or URL.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.NetStream)
@SuppressWarnings("checkstyle:FieldDocComment")
class FilePlayer extends StreamPlayer
{
	private var __hasFailed:Bool = false;
	private var __hasSought:Bool = false;
	// Whether the picture of a seek came before the news that it is done
	private var __hasSoughtFrame:Bool = false;
	private var __isEmpty:Bool = false;
	private var __isEnded:Bool = false;
	private var __isSeeking:Bool = false;
	private var __loaded:VideoSource;
	private var __needsFrame:Bool = false;
	private var __seekCount:Int = 0;

	public function new(stream:NetStream, url:String)
	{
		super(stream);

		if (!VideoSource.isSupported || url == null || url == "")
		{
			__hasFailed = true;
			return;
		}

		VideoSource.loadFromFile(url, BGRA).onComplete(source_onLoad).onError(function(_) __hasFailed = true);
	}

	public override function dispose():Void
	{
		super.dispose();
		if (__loaded != null) __loaded.dispose();
		__loaded = null;
	}

	public override function seek(time:Float):Void
	{
		// Also when it is no number
		if (time >= 0) super.seek(time);
		else
			__stream.__sendStatus({code: "NetStream.Seek.Failed", level: "status"});
	}

	private override function __play():Void
	{
		// At its end, a video plays on only after a seek
		if (__isEnded) return;

		// Lime plays a video that was moved to its end from the beginning. One that plays already ends by itself.
		if (__source != null && !__source.playing && __source.length > 0 && __source.currentTime >= __source.length)
		{
			source_onComplete();
			return;
		}

		super.__play();
	}

	private override function __seek(time:Float):Void
	{
		if (__source == null) return;

		// In whole milliseconds, as the duration from onMetaData times 1000 can be a little more than the length
		var position = Math.fround(time * 1000);
		if (__source.length > 0 && position > __source.length)
		{
			__stream.__sendStatus({code: "NetStream.Seek.InvalidTime", level: "error", details: __source.length / 1000});
			return;
		}

		var wasEnded = __isEnded;
		var wasSeeking = __isSeeking;
		var neededFrame = __needsFrame;
		var count = ++__seekCount;
		__isEnded = false;
		__isSeeking = true;
		__needsFrame = false;
		__hasSoughtFrame = false;

		__source.currentTime = Std.int(position);
		// A video that plays can end within that, and those who hear of it may close the stream or seek again
		if (__isDisposed || __isEnded || count != __seekCount) return;

		if (Math.abs(__source.currentTime - position) > 100)
		{
			// It stays where it is when it cannot seek
			__isEnded = wasEnded;
			__isSeeking = wasSeeking;
			__needsFrame = neededFrame;
			__stream.__sendStatus({code: "NetStream.Seek.Failed", level: "status"});
			return;
		}

		if (!isPaused) __play();
	}

	private function __start():Void
	{
		__source = __loaded;
		__loaded = null;
		__needsFrame = true;
		__source.onBuffering.add(source_onBuffering);
		__source.onComplete.add(source_onComplete);
		__source.onError.add(source_onError);
		__source.onSeek.add(function() __hasSought = true);
		__setSound(__source);

		__stream.bytesLoaded = Std.int(__source.bytesLoaded);
		__stream.bytesTotal = Std.int(__source.bytesTotal);
		__stream.decodedFrames = 0;

		if (!__sendCodes(["NetStream.Play.Start"])) return;

		var metaData:Dynamic = {duration: __source.length / 1000};
		if (__source.hasVideo)
		{
			metaData.width = __source.width;
			metaData.height = __source.height;
			if (__source.frameRate > 0) metaData.videoframerate = __source.frameRate;
		}
		__stream.__metaData = metaData;
		__stream.__callClient("onMetaData", metaData);

		if (!__isDisposed && !isPaused) __play();
	}

	private override function __update():Void
	{
		if (__loaded != null)
		{
			__start();
			return;
		}

		if (__hasFailed)
		{
			// Like AIR, which has one code for what is missing and what it cannot read
			__hasFailed = false;
			__stream.__sendStatus({code: "NetStream.Play.StreamNotFound", level: "error"});
			return;
		}

		if (__source == null) return;

		var hasFrame = __readFrame(__source);
		if (__isDisposed) return;

		__stream.time = __source.currentTime / 1000;
		// All of a local file counts as loaded
		__stream.bufferLength = __stream.bytesTotal > 0 ? Math.max(0, __source.length / 1000 - __stream.time) : 0;

		// Lime moves at once and says so later, while a browser can still show the old picture until then
		#if !(js && html5)
		if (hasFrame && __isSeeking) __hasSoughtFrame = true;
		#end

		if (__hasSought)
		{
			__hasSought = false;
			__needsFrame = true;
			hasFrame = hasFrame || __hasSoughtFrame;
			if (!__sendCodes(["NetStream.Seek.Notify"])) return;
		}

		if (__needsFrame && (hasFrame || !__source.hasVideo))
		{
			__isEmpty = false;
			__needsFrame = false;
			if (!__sendCodes(["NetStream.Buffer.Full"])) return;
			if (__stream.bytesTotal > 0 && !__sendCodes(["NetStream.Buffer.Flush"])) return;

			if (__isSeeking)
			{
				__isSeeking = false;
				__sendCodes(["NetStream.Seek.Complete"]);
			}
		}
	}

	// Event Handlers
	private function source_onBuffering(isBuffering:Bool):Void
	{
		// Until the first frame, the buffer has not been full yet
		if (isBuffering == __isEmpty || __needsFrame || __isSeeking) return;
		__isEmpty = isBuffering;
		__sendCodes([isBuffering ? "NetStream.Buffer.Empty" : "NetStream.Buffer.Full"]);
	}

	private function source_onComplete():Void
	{
		__isEnded = true;
		__stream.time = __source.currentTime / 1000;
		__stream.bufferLength = 0;

		if (!__sendCodes(["NetStream.Play.Stop"])) return;
		__stream.__callClient("onPlayStatus", {code: "NetStream.Play.Complete", level: "status"});
		if (!__isDisposed) __sendCodes(["NetStream.Buffer.Empty"]);
	}

	private function source_onError(message:String):Void
	{
		__isEnded = true;
		__sendCodes(["NetStream.Play.Failed", "NetStream.Play.Stop"]);
	}

	private function source_onLoad(source:VideoSource):Void
	{
		if (__isDisposed)
		{
			source.dispose();
			return;
		}

		// play() returns before the stream says anything, also where files load at once
		__loaded = source;
	}
}
#end

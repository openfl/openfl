package openfl.net._internal;

#if (!flash && lime >= "8.4.0")
import lime.media.VideoSource;
import openfl.utils.ByteArray;

/**
	Plays the bytes from `NetStream.appendBytes()`. What there is becomes one
	video, and what comes while that plays becomes the next one, which goes on
	where it ends.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.net.NetStream)
@SuppressWarnings("checkstyle:FieldDocComment")
class AppendPlayer extends StreamPlayer
{
	// The next video opens this long before the one that plays ends, in milliseconds
	private static inline var OPEN_AHEAD:Int = 500;

	private var __data:AppendedVideo;
	private var __end:Int = -1;
	private var __hasFailed:Bool = false;
	private var __hasFlushed:Bool = false;
	private var __isCompleted:Bool = false;
	private var __isWaiting:Bool = true;
	private var __needsFrame:Bool = false;
	private var __next:VideoSource;
	private var __nextEnd:Int = 0;
	private var __nextStart:Int = 0;
	private var __position:Int = 0;

	// The one before, which HTML5 shows until the first frame of the current one
	private var __previous:VideoSource;
	private var __seekPoint:Null<Float>;
	private var __start:Int = 0;

	public function new(stream:NetStream)
	{
		super(stream);
		__data = new AppendedVideo(data_onSeekPoint);
	}

	public function append(bytes:ByteArray):Void
	{
		__data.append(bytes, bytes.length);
		if (__isDisposed) return;

		__stream.audioCodec = __data.audioCodec;
		__stream.videoCodec = __data.videoCodec;
		__updateBuffer();
	}

	public override function dispose():Void
	{
		super.dispose();
		__disposeOthers();
	}

	// How many bytes are left to play
	public function getSize(isVideo:Bool):Int
	{
		return __data.getSize(isVideo, __position);
	}

	public override function seek(time:Float):Void
	{
		// The bytes for that time are for the application to give
		__data.ignore();
		__seekPoint = time;
		// What there is plays on when there is no such time
		if (time >= 0) super.seek(time);
	}

	public function setAction(action:NetStreamAppendBytesAction):Void
	{
		__data.setAction(action);
	}

	private function __disposeOthers():Void
	{
		if (__next != null) __next.dispose();
		__next = null;
		if (__previous != null) __previous.dispose();
		__previous = null;
	}

	private function __fail():Void
	{
		// Said once, as nothing that follows can be played either
		if (__hasFailed) return;
		__hasFailed = true;
		__sendCodes(["NetStream.Play.Failed", "NetStream.Play.Stop"]);
	}

	// Makes a video of what there is from a time on
	private function __open(time:Int):Bool
	{
		var file = __data.write(time);
		var source = new VideoSource();
		if (file == null || !VideoSource.isSupported || !source.openBytes(file.bytes, BGRA))
		{
			__fail();
			return false;
		}

		__next = source;
		__nextStart = file.start;
		__nextEnd = file.end;
		source.onError.add(function(_) __fail());
		__setSound(source);
		// Decoders start at a key frame, which may be before the time
		if (time > file.start) source.currentTime = time - file.start;
		return true;
	}

	private override function __seek(time:Float):Void
	{
		__data.clear();
		__disposeOthers();
		if (__source != null) __source.pause();
		__previous = __source;
		__source = null;
		__isCompleted = false;
		__isWaiting = true;
		__hasFailed = false;
		__hasFlushed = false;
		__position = 0;
		__end = -1;
		__stream.bufferLength = 0;
	}

	// The video that was opened takes over
	private function __switch():Void
	{
		if (__previous != null) __previous.dispose();
		__previous = __source;
		__source = __next;
		__next = null;
		__source.onComplete.add(source_onComplete);
		__start = __nextStart;
		__end = __nextEnd;
		__isCompleted = false;
		__needsFrame = __isWaiting;
		__isWaiting = false;
		if (!isPaused) __play();
	}

	private override function __update():Void
	{
		if (__seekPoint != null)
		{
			var point = __seekPoint;
			__seekPoint = null;
			__stream.__sendStatus({code: "NetStream.Seek.Notify", level: "status", seekPoint: point});
			if (__isDisposed) return;
		}

		if (!__updateScripts()) return;

		if (__data.isEnded && !__hasFlushed)
		{
			__hasFlushed = true;
			if (!__sendCodes(["NetStream.Buffer.Flush"])) return;
		}
		else if (!__data.isEnded)
		{
			__hasFlushed = false;
		}

		if (__hasFailed) return;

		if (__isWaiting)
		{
			var ahead = __data.end - __position;
			if (ahead > 0 && (__data.isEnded || ahead >= __stream.bufferTime * 1000))
			{
				if (!__open(__end >= 0 ? __data.getNextTime(__end) : __position)) return;
				__switch();
			}
		}
		else if (__next == null && __data.end > __end && (__isCompleted || __end - __position < OPEN_AHEAD))
		{
			if (!__open(__data.getNextTime(__end))) return;
		}

		if (__source == null) return;

		if (__isCompleted)
		{
			__isCompleted = false;

			if (__next != null)
			{
				__switch();
			}
			else if (!__isWaiting)
			{
				__isWaiting = true;
				__position = __end;
				__stream.time = __position / 1000;
				__updateBuffer();
				if (__needsFrame && !__sendCodes(["NetStream.Buffer.Full"])) return;
				__needsFrame = false;
				if (!__sendCodes(["NetStream.Buffer.Empty"])) return;
			}
		}

		var hasFrame = __readFrame(__source);
		if (__isDisposed || __source == null) return;

		if (__previous != null && (hasFrame || !__source.hasVideo))
		{
			__previous.dispose();
			__previous = null;
		}

		if (!__isWaiting)
		{
			__position = Std.int(Math.max(__position, Math.min(__end, __start + __source.currentTime)));
			__stream.time = __position / 1000;
			__updateBuffer();

			if (__needsFrame && (hasFrame || !__source.hasVideo))
			{
				__needsFrame = false;
				__sendCodes(["NetStream.Buffer.Full"]);
			}
		}
	}

	private function __updateBuffer():Void
	{
		__stream.bufferLength = Math.max(0, (__data.end - __position) / 1000);
	}

	// Calls the client with the data that is due
	private function __updateScripts():Bool
	{
		var script = __data.getScript(__position);
		while (script != null)
		{
			if (script.name == "onMetaData") __stream.__metaData = script.value;
			__stream.__callClient(script.name, script.value);
			if (__isDisposed) return false;
			script = __data.getScript(__position);
		}
		return true;
	}

	// Event Handlers
	private function data_onSeekPoint(time:Float, position:Int):Void
	{
		__stream.__callClient("onSeekPoint", time, position);
	}

	private function source_onComplete():Void
	{
		__isCompleted = true;
	}
}
#end

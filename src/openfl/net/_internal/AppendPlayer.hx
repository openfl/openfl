package openfl.net._internal;

#if (!flash && lime >= "8.4.0")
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

	private var __current:AppendPart;
	private var __data:AppendedVideo;

	// Until when there are videos, those that are not open yet included
	private var __end:Int = -1;
	private var __hasFailed:Bool = false;
	private var __hasFlushed:Bool = false;
	private var __isCompleted:Bool = false;
	private var __isWaiting:Bool = true;
	private var __needsFrame:Bool = false;
	private var __next:AppendPart;
	private var __position:Int = 0;

	// The one before, which HTML5 shows until the first frame of the current one
	private var __previous:AppendPart;
	private var __seekPoint:Null<Float>;

	// Until when there is nothing that can be played
	private var __skipped:Int = 0;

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
		__disposeParts();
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

	private function __disposeParts():Void
	{
		for (part in [__previous, __current, __next])
		{
			if (part != null) part.dispose();
		}
		__previous = null;
		__current = null;
		__next = null;
	}

	private function __fail():Void
	{
		// Said once, as nothing that follows can be played either
		__hasFailed = true;
		__sendCodes(["NetStream.Play.Failed", "NetStream.Play.Stop"]);
	}

	// Makes a video of what comes after those there are
	private function __open():Void
	{
		var file = null;
		try
		{
			file = __data.writeNext();
		}
		catch (e:Dynamic)
		{
			// It is not to be tried again on each frame
			__fail();
			return;
		}

		if (file != null)
		{
			__next = new AppendPart(file, file.time);
			__end = file.end;
		}
		else if (__data.canPlay())
		{
			// Like pictures before the first key frame, or sound that no platform plays. What follows them can be played.
			__end = __data.end;
			__skipped = __end;
		}
		else
			__fail();
	}

	private override function __play():Void
	{
		// Lime would play a video that is over from its beginning
		if (!__isCompleted) super.__play();
	}

	private override function __seek(time:Float):Void
	{
		__data.clear();
		// HTML5 shows the picture of a video for as long as that is there
		var last = __current;
		__current = null;
		__disposeParts();
		__previous = last;
		if (last != null) last.source.pause();
		__source = null;

		__end = -1;
		__hasFailed = false;
		__hasFlushed = false;
		__isWaiting = true;
		__position = 0;
		__skipped = 0;
		__stream.bufferLength = 0;
	}

	// Whether there is as much to play as `bufferTime` asks for
	private function __hasEnough():Bool
	{
		return __data.end - Math.max(__position, __skipped) >= __stream.bufferTime * 1000;
	}

	// The next video takes over
	private function __switch():Void
	{
		// After a seek there is none that plays, and the picture is still that of the one before
		if (__current != null)
		{
			if (__previous != null) __previous.dispose();
			__previous = __current;
		}
		__current = __next;
		__next = null;

		__source = __current.source;
		__source.onComplete.add(source_onComplete);
		__setSound(__source);

		__isCompleted = false;
		if (__isWaiting) __needsFrame = true;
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

		// When there is enough to begin, the buffer is full first
		if (!((__isWaiting || __needsFrame) && __hasEnough()) && !__updateFlush()) return;

		if (!__hasFailed) __updateParts();
		if (__source == null) return;

		var hasFrame = __readFrame(__source);
		// Who shows the picture may have closed the stream, or gone to another time
		if (__source == null) return;

		if (__previous != null && (hasFrame || !__current.hasVideo))
		{
			__previous.dispose();
			__previous = null;
		}

		if (__isWaiting) return;

		// The last video begins at a key frame, which may be before where it goes on
		var time = __current.start + __source.currentTime;
		__position = Std.int(Math.max(__position, Math.min(__current.end, time)));
		__stream.time = __position / 1000;
		__updateBuffer();

		if (__needsFrame && (hasFrame || !__current.hasVideo))
		{
			__needsFrame = false;
			if (__sendCodes(["NetStream.Buffer.Full"])) __updateFlush();
		}
	}

	private function __updateBuffer():Void
	{
		__stream.bufferLength = Math.max(0, (__data.end - __position) / 1000);
	}

	// Says once that there is no more to come
	private function __updateFlush():Bool
	{
		if (__data.isEnded == __hasFlushed) return true;

		__hasFlushed = __data.isEnded;
		return !__hasFlushed || __sendCodes(["NetStream.Buffer.Flush"]);
	}

	// Opens the next video in time, and goes on to it when the current one is over
	private function __updateParts():Void
	{
		if ((__next != null && __next.hasFailed) || (__current != null && __current.hasFailed))
		{
			__fail();
			return;
		}

		if (__next == null)
		{
			var needsMore = __isWaiting ? __data.end > __position
				&& (__data.isEnded || __hasEnough()) : __isCompleted || __end - __position < OPEN_AHEAD;
			if (needsMore && __data.end > __end) __open();
			// All that there was is skipped, and nothing follows
			if (__next == null && __current == null && __end != -1 && __data.isEnded && !__hasFailed) __fail();
			if (__isDisposed || __hasFailed) return;
		}

		if (__next != null)
		{
			if (__next.source != null && (__isWaiting || __isCompleted)) __switch();
		}
		else if (__isCompleted && !__isWaiting)
		{
			__position = __end;
			__stream.time = __position / 1000;
			__updateBuffer();
			__isWaiting = true;
			// A video can be too short for a frame
			if (__needsFrame && !__sendCodes(["NetStream.Buffer.Full"])) return;
			__needsFrame = false;
			__sendCodes(["NetStream.Buffer.Empty"]);
		}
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

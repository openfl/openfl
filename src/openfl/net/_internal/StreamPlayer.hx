package openfl.net._internal;

#if (!flash && lime >= "8.4.0")
import lime.media.VideoFrame;
import lime.media.VideoSource;
import openfl.events.Event;
import openfl.media.SoundMixer;

/**
	Plays a video for a NetStream object, from the call of `play()` until the
	stream is closed or plays another. It keeps the picture and the properties
	of the stream up to date on each frame of the application.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.media.SoundMixer)
@:access(openfl.net.NetStream)
@SuppressWarnings("checkstyle:FieldDocComment")
class StreamPlayer
{
	public var isPaused(default, null):Bool = false;

	private var __frame:VideoFrame = new VideoFrame();
	private var __frameTimes:Array<Float> = [];
	private var __isDisposed:Bool = false;
	private var __source:VideoSource;
	private var __stream:NetStream;

	private function new(stream:NetStream)
	{
		__stream = stream;
		Lib.current.addEventListener(Event.ENTER_FRAME, this_onEnterFrame);
	}

	public function dispose():Void
	{
		__isDisposed = true;
		Lib.current.removeEventListener(Event.ENTER_FRAME, this_onEnterFrame);
		if (__source != null) __source.dispose();
		__source = null;
	}

	public function getDroppedFrames():Int
	{
		return __source != null ? __source.droppedFrames : 0;
	}

	public function pause():Void
	{
		isPaused = true;
		if (__source != null) __source.pause();
		__stream.__sendStatus({code: "NetStream.Pause.Notify", level: "status", description: "Pausing"});
	}

	public function resume():Void
	{
		isPaused = false;
		// First, as a video at its end says so at once
		__stream.__sendStatus({code: "NetStream.Unpause.Notify", level: "status", description: "Unpausing"});
		if (!__isDisposed && !isPaused) __play();
	}

	public function seek(time:Float):Void
	{
		__stream.__sendStatus({code: "NetStream.SeekStart.Notify", level: "status", description: "Start Seeking " + Std.int(time * 1000)});
		if (!__isDisposed) __seek(time);
	}

	public function updateSound():Void
	{
		if (__source != null) __setSound(__source);
	}

	private function __play():Void
	{
		if (__source != null) __source.play();
	}

	// Shows the frame that is due, and says whether there was one
	private function __readFrame(source:VideoSource):Bool
	{
		var now = haxe.Timer.stamp();
		// Browsers also have frames of a sound, without a size
		var hasFrame = source.readFrame(__frame) && __frame.width > 0;
		// Its handlers may have closed the stream
		if (__isDisposed) return false;

		if (hasFrame)
		{
			__stream.decodedFrames++;
			__frameTimes.push(now);
			__stream.__picture.setFrame(__frame);
			if (__isDisposed) return false;
		}

		while (__frameTimes.length > 0 && __frameTimes[0] <= now - 1)
		{
			__frameTimes.shift();
		}
		__stream.currentFPS = __frameTimes.length;
		return hasFrame;
	}

	private function __seek(time:Float):Void {}

	private function __setSound(source:VideoSource):Void
	{
		var transform = SoundMixer.__applySoundTransform(__stream.__soundTransform);
		source.gain = transform.volume;
		source.pan = transform.pan;
		source.rate = __stream.__speed;
	}

	// Sends several codes, until one of the listeners closes the stream
	private function __sendCodes(codes:Array<String>):Bool
	{
		for (code in codes)
		{
			__stream.__sendStatus({code: code, level: "status"});
			if (__isDisposed) return false;
		}
		return true;
	}

	private function __update():Void {}

	// Event Handlers
	private function this_onEnterFrame(event:Event):Void
	{
		// The sound of all streams follows SoundMixer.soundTransform
		updateSound();
		__update();
	}
}
#end

package openfl.net._internal;

#if (!flash && lime >= "8.4.0")
import haxe.io.Bytes;
import lime.media.VideoSource;
#if sys
import haxe.io.Path;
import lime.media.VideoDecoder;
import sys.FileSystem;
import sys.io.File;
#end

/**
	One of the videos that `AppendPlayer` plays after each other.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
#if sys
@:access(lime.media.VideoDecoder)
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class AppendPart
{
	// Whether it cannot be played
	public var hasFailed(default, null):Bool = false;

	// Whether it has pictures, which browsers find out some time after they opened it
	public var hasVideo(get, never):Bool;

	// The times where it begins and ends, in milliseconds on the timeline of the stream
	public var end(default, null):Int;
	public var start(default, null):Int;

	// It is `null` until the video is open
	public var source(default, null):VideoSource;

	private var __hasVideo:Bool;
	private var __isDisposed:Bool = false;
	private var __path:String;
	private var __time:Int;

	// Opens the video, to play from a time on
	public function new(file:{start:Int, end:Int, bytes:Bytes, ?hasVideo:Bool}, time:Int)
	{
		__hasVideo = file.hasVideo == true;
		start = file.start;
		end = file.end;
		__time = time;

		if (!VideoSource.isSupported)
		{
			hasFailed = true;
			return;
		}

		#if sys
		// Lime opens a file without holding up the application, and cannot seek in a video from memory
		try
		{
			__path = __createPath();
			File.saveBytes(__path, file.bytes);
		}
		catch (e:Dynamic)
		{
			// The disk is full, or there is no folder for it
			if (__path != null) __deleteFile();
			hasFailed = true;
			return;
		}
		VideoSource.loadFromFile(__path, BGRA).onComplete(__open).onError(source_onError);
		#else
		var source = new VideoSource();
		if (source.openBytes(file.bytes, BGRA)) __open(source);
		else
			hasFailed = true;
		#end
	}

	public function dispose():Void
	{
		__isDisposed = true;
		if (source == null) return;

		source.dispose();
		#if sys
		__deleteFile();
		#end
	}

	#if sys
	// The folder for temporary files is every user's on Linux, and Android may have none. Lime has one of its own for the
	// same purpose, and tells by the beginning of a name which old files there are left from an application that crashed.
	private static function __createPath():String
	{
		var directory = VideoDecoder.__getTemporaryDirectory();
		if (directory == null) throw "There is no folder for temporary files";
		if (!FileSystem.exists(directory)) FileSystem.createDirectory(directory);
		VideoDecoder.__clearOldCopies(directory);

		var path = null;
		do
		{
			path = Path.join([directory, "video-openfl-" + Std.random(0xFFFFFF) + ".mp4"]);
		}
		while (FileSystem.exists(path));
		return path;
	}

	private function __deleteFile():Void
	{
		try
		{
			FileSystem.deleteFile(__path);
		}
		catch (e:Dynamic)
		{
			// It is cleared later, when it is a day old
		}
	}
	#end

	private function __open(source:VideoSource):Void
	{
		this.source = source;

		if (__isDisposed)
		{
			dispose();
			return;
		}

		source.onError.add(source_onError);
		// Decoders start at a key frame, which may be before the time
		if (__time > start) source.currentTime = __time - start;
	}

	private function get_hasVideo():Bool
	{
		return #if (js && html5) __hasVideo && !hasFailed #else source != null && source.hasVideo #end;
	}

	// Event Handlers
	private function source_onError(_):Void
	{
		hasFailed = true;
		#if sys
		__deleteFile();
		#end
	}
}
#end

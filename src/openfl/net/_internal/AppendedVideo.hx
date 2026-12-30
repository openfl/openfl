package openfl.net._internal;

#if !flash
import haxe.io.Bytes;
import openfl.net.NetStreamAppendBytesAction;
import openfl.net._internal.MP4Writer.MediaSample;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import openfl.utils._internal.AMF0Reader;

/**
	What `NetStream.appendBytes()` was given: the tags of one or more FLV files
	on one timeline, from which it makes MP4 files to play.

	All times are in milliseconds from the start of the timeline.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class AppendedVideo
{
	public static inline var NO_AUDIO_CODEC:Int = 128;
	public static inline var NO_VIDEO_CODEC:Int = 2048;

	private static inline var AUDIO_AAC:Int = 10;
	private static inline var VIDEO_AVC:Int = 7;

	// A file ends a millisecond after its last tag, and that has to be a number, too
	private static inline var MAX_TIME:Int = 0x7FFFFFFE;
	// How far sound or pictures can go back when it is only the order of the tags, in milliseconds, as in Lime
	private static inline var RESTART:Int = 1000;

	public var audioCodec:Int = NO_AUDIO_CODEC;

	// The time of the last tag
	public var end:Int = 0;

	// Whether NetStreamAppendBytesAction.END_SEQUENCE said that nothing follows
	public var isEnded:Bool = false;
	public var videoCodec:Int = NO_VIDEO_CODEC;

	private var __audio:Array<MediaSample> = [];
	private var __audioConfig:Bytes;
	private var __audioEnd:Int = 0;

	// How many of `__audio` are in a file already
	private var __audioTaken:Int = 0;

	private var __isInSeekPoint:Bool = false;

	// Where the next file goes on
	private var __limit:Int = 0;
	private var __needsAction:Bool = false;
	private var __offset:Int = 0;
	private var __onSeekPoint:Float->Int->Void;
	private var __reader:FLVReader;
	private var __scripts:Array<{time:Int, name:String, value:Dynamic}> = [];

	// Those in the bytes that are being read
	private var __seekPoints:Array<{time:Float, position:Int}> = [];
	private var __startsAnew:Bool = true;
	private var __video:Array<MediaSample> = [];
	private var __videoConfig:Bytes;
	private var __videoEnd:Int = 0;

	public function new(onSeekPoint:Float->Int->Void)
	{
		__onSeekPoint = onSeekPoint;
		__reader = new FLVReader(__addTag);
	}

	public function append(bytes:Bytes, length:Int):Void
	{
		// The documentation of onSeekPoint has it that calls from within it are ignored
		if (__needsAction || __isInSeekPoint) return;

		isEnded = false;
		__seekPoints = [];
		__reader.add(bytes, length);
		__callSeekPoints();
	}

	public function setAction(action:NetStreamAppendBytesAction):Void
	{
		if (action == NetStreamAppendBytesAction.END_SEQUENCE)
		{
			isEnded = true;
			return;
		}

		__needsAction = false;
		__startsAnew = true;
		__reader.reset(action == NetStreamAppendBytesAction.RESET_BEGIN);
	}

	// After a seek the bytes are of no use until an action says where they are from
	public function ignore():Void
	{
		__needsAction = true;
	}

	// Whether some of it can be played, or may be when its file has more. Without sound or without pictures so far, the
	// header of the file says whether to wait for them.
	public function canPlay():Bool
	{
		if (videoCodec == VIDEO_AVC || audioCodec == AUDIO_AAC) return true;
		if (videoCodec == NO_VIDEO_CODEC) return audioCodec != NO_AUDIO_CODEC && __reader.hasVideo;
		return audioCodec == NO_AUDIO_CODEC && __reader.hasAudio;
	}

	// Drops all there is
	public function clear():Void
	{
		__audio = [];
		__video = [];
		__scripts = [];
		__audioTaken = 0;
		__limit = 0;
		end = 0;
		isEnded = false;
	}

	// The next data for the client that is due
	public function getScript(time:Int):{time:Int, name:String, value:Dynamic}
	{
		return __scripts.length > 0 && __scripts[0].time <= time ? __scripts.shift() : null;
	}

	// The time of the first sound or picture after a time
	public function getNextTime(time:Int):Int
	{
		var result = -1;
		for (samples in [__video, __audio])
		{
			for (sample in samples)
			{
				if (sample.time > time)
				{
					if (result == -1 || sample.time < result) result = sample.time;
					break;
				}
			}
		}
		return result != -1 ? result : time + 1;
	}

	// How many bytes of sound or video there are after a time
	public function getSize(isVideo:Bool, time:Int):Int
	{
		var size = 0;
		for (sample in (isVideo ? __video : __audio))
		{
			if (sample.time > time) size += sample.data.length;
		}
		return size;
	}

	// Makes a file to play from a time on, and drops what is before it. It can start earlier, as decoders can only start
	// at a key frame. The result is `null` when there is nothing to play.
	public function write(time:Int):{start:Int, end:Int, time:Int, hasVideo:Bool, bytes:Bytes}
	{
		var first = 0;
		for (i in 0...__video.length)
		{
			if (__video[i].isKey && __video[i].time <= time) first = i;
		}
		__video.splice(0, first);
		var start = __video.length > 0 && __video[0].time < time ? __video[0].time : time;

		// Another file of a playlist begins at the time of the last sound before, so the time alone does not say what is over
		var next = __audioTaken;
		while (next < __audio.length && __audio[next].time < time)
		{
			next++;
		}
		// Without sound from there on, that of the last settings is what goes with the pictures from the key frame on
		if (next > 0 && next == __audio.length) next--;
		first = 0;
		while (first < __audio.length
			&& (__audio[first].time < start || (first < next && next < __audio.length && __audio[first].config != __audio[next].config)))
		{
			first++;
		}
		__audio.splice(0, first);
		__audioTaken = 0;

		// A decoder can only take one configuration, so the file ends where that of the pictures or of the sound changes
		var video = __takeAlike(__video);
		var audio = __takeAlike(__audio);
		var videoLimit = video.length < __video.length ? __video[video.length].time : end + 1;
		var audioLimit = audio.length < __audio.length ? __audio[audio.length].time : end + 1;
		var limit = videoLimit < audioLimit ? videoLimit : audioLimit;
		if (videoLimit > limit) __cut(video, limit);
		if (audioLimit > limit) __cut(audio, limit);
		if (video.length == 0 && audio.length == 0) return null;

		__audioTaken = audio.length;
		__limit = limit;

		start = video.length > 0 ? video[0].time : audio[0].time;
		if (audio.length > 0 && audio[0].time < start) start = audio[0].time;

		// Two files can have the same time where one ends and the other begins
		var last = limit - 1;
		if (video.length > 0 && video[video.length - 1].time > last) last = video[video.length - 1].time;
		if (audio.length > 0 && audio[audio.length - 1].time > last) last = audio[audio.length - 1].time;
		return {
			start: start,
			end: last,
			time: time > start ? time : start,
			hasVideo: video.length > 0,
			bytes: MP4Writer.write(video, audio, start)
		};
	}

	// Makes a file of what comes after the last one
	public function writeNext():{start:Int, end:Int, time:Int, hasVideo:Bool, bytes:Bytes}
	{
		for (samples in [__video, __audio])
		{
			if (samples.length > 0 && samples[samples.length - 1].time >= __limit) return write(getNextTime(__limit - 1));
		}
		return null;
	}

	// Only when all bytes are read, as the application can seek or give an action there, which is not for the rest of them
	private function __callSeekPoints():Void
	{
		__isInSeekPoint = true;
		try
		{
			for (point in __seekPoints)
			{
				__onSeekPoint(point.time, point.position);
			}
		}
		catch (e:Dynamic)
		{
			__isInSeekPoint = false;
			throw e;
		}
		__isInSeekPoint = false;
	}

	private static function __cut(samples:Array<MediaSample>, limit:Int):Void
	{
		while (samples.length > 0 && samples[samples.length - 1].time >= limit)
		{
			samples.pop();
		}
	}

	private static function __takeAlike(samples:Array<MediaSample>):Array<MediaSample>
	{
		var result = [];
		for (sample in samples)
		{
			if (sample.config != samples[0].config) break;
			result.push(sample);
		}
		return result;
	}

	private function __addTag(type:Int, time:Int, data:Bytes, position:Int):Void
	{
		if (data.length == 0) return;

		if (type == FLVReader.SCRIPT)
		{
			var at = time + __offset;
			__addScript(__startsAnew || at < end - RESTART ? end : at, data);
			return;
		}

		if (type != FLVReader.AUDIO && type != FLVReader.VIDEO) return;

		if (__startsAnew)
		{
			// Another file begins at the time of the last tag before
			__offset = end - time;
			__audioEnd = end;
			__videoEnd = end;
			__startsAnew = false;
		}

		// JavaScript has larger numbers than those of a tag
		var at = (time + __offset) | 0;
		var offset = __offset;
		var last = type == FLVReader.VIDEO ? __videoEnd : __audioEnd;
		if (at < last - RESTART)
		{
			// The file was made of several, and the next one begins here
			offset = end - time;
			at = end;
		}
		else if (at < last) at = last;
		if (at > MAX_TIME) at = MAX_TIME;

		var isConfig = type == FLVReader.VIDEO ? __addVideo(at, data) : __addAudio(at, data);
		if (isConfig) return;

		if (type == FLVReader.VIDEO && data.get(0) >> 4 == 1) __seekPoints.push({time: time / 1000, position: position});
		if (at > end) end = at;
		if (type == FLVReader.VIDEO) __videoEnd = at;
		else
			__audioEnd = at;
		__offset = offset;
	}

	private function __addAudio(time:Int, data:Bytes):Bool
	{
		audioCodec = data.get(0) >> 4;
		if (audioCodec != AUDIO_AAC || data.length < 2) return false;

		var content = data.sub(2, data.length - 2);
		if (data.get(1) == 0)
		{
			var isValid = content.length >= 2 && content.length <= MP4Writer.MAX_SOUND_CONFIG;
			if (isValid && (__audioConfig == null || __audioConfig.compare(content) != 0)) __audioConfig = content;
			return true;
		}

		if (__audioConfig != null) __audio.push(new MediaSample(time, 0, true, __audioConfig, content));
		return false;
	}

	private function __addVideo(time:Int, data:Bytes):Bool
	{
		videoCodec = data.get(0) & 0xF;
		if (videoCodec != VIDEO_AVC || data.length < 5) return false;

		var kind = data.get(1);
		var content = data.sub(5, data.length - 5);
		if (kind == 0)
		{
			if (__videoConfig == null || __videoConfig.compare(content) != 0) __videoConfig = content;
			return true;
		}

		// Another kind only says that the video ends
		if (kind != 1) return true;

		var isKey = data.get(0) >> 4 == 1;
		var last = __video.length > 0 ? __video[__video.length - 1] : null;
		// A decoder starts at a key frame, also after another configuration
		if (__videoConfig == null || (!isKey && (last == null || last.config != __videoConfig))) return false;

		var offset = (data.get(2) << 16) | (data.get(3) << 8) | data.get(4);
		if (offset >= 0x800000) offset -= 0x1000000;
		__video.push(new MediaSample(time, offset, isKey, __videoConfig, content));
		return false;
	}

	private function __addScript(time:Int, data:Bytes):Void
	{
		var bytes:ByteArray = ByteArray.fromBytes(data);
		bytes.endian = Endian.BIG_ENDIAN;
		// Its arrays get no more elements than it has bytes, as many small tags could ask for all memory there is
		var reader = new AMF0Reader(bytes, data.length);

		try
		{
			var name:String = reader.read();
			var value:Dynamic = bytes.bytesAvailable > 0 ? reader.read() : null;
			__scripts.push({time: time, name: name, value: value});
		}
		catch (e:Dynamic)
		{
			// Data that cannot be read is left out, and the video plays on
		}
	}
}
#end

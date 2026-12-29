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

	public var audioCodec:Int = NO_AUDIO_CODEC;

	// The time of the last tag
	public var end:Int = 0;

	// Whether NetStreamAppendBytesAction.END_SEQUENCE said that nothing follows
	public var isEnded:Bool = false;
	public var videoCodec:Int = NO_VIDEO_CODEC;

	private var __audio:Array<MediaSample> = [];
	private var __audioConfig:Bytes;
	private var __needsAction:Bool = false;
	private var __offset:Int = 0;
	private var __onSeekPoint:Float->Int->Void;
	private var __reader:FLVReader;
	private var __scripts:Array<{time:Int, name:String, value:Dynamic}> = [];
	private var __startsAnew:Bool = true;
	private var __video:Array<MediaSample> = [];
	private var __videoConfig:Bytes;

	public function new(onSeekPoint:Float->Int->Void)
	{
		__onSeekPoint = onSeekPoint;
		__reader = new FLVReader(__addTag);
	}

	public function append(bytes:Bytes, length:Int):Void
	{
		if (__needsAction) return;

		isEnded = false;
		__reader.add(bytes, length);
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

	// Drops all there is
	public function clear():Void
	{
		__audio = [];
		__video = [];
		__scripts = [];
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
	public function write(time:Int):{start:Int, end:Int, bytes:Bytes}
	{
		var first = 0;
		for (i in 0...__video.length)
		{
			if (__video[i].isKey && __video[i].time <= time) first = i;
		}
		__video.splice(0, first);

		// A decoder can only take one configuration
		var video = __takeAlike(__video);
		var start = video.length > 0 && video[0].time < time ? video[0].time : time;
		while (__audio.length > 0 && __audio[0].time < start)
		{
			__audio.shift();
		}

		var limit = video.length < __video.length ? __video[video.length].time : end + 1;
		var audio = [for (sample in __takeAlike(__audio)) if (sample.time < limit) sample];
		if (video.length == 0 && audio.length == 0) return null;

		if (video.length > 0) start = video[0].time;
		else start = audio[0].time;

		var last = limit - 1;
		if (audio.length < __audio.length && video.length == 0) last = __audio[audio.length].time - 1;
		return {start: start, end: last, bytes: MP4Writer.write(video, audio)};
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
			__addScript(__startsAnew ? end : time + __offset, data);
			return;
		}

		if (type != FLVReader.AUDIO && type != FLVReader.VIDEO) return;

		if (__startsAnew)
		{
			// Another file begins at the time of the last tag before
			__offset = end - time;
			__startsAnew = false;
		}

		var at = time + __offset;
		var isConfig = type == FLVReader.VIDEO ? __addVideo(at, data) : __addAudio(at, data);
		if (isConfig) return;

		if (type == FLVReader.VIDEO && data.get(0) >> 4 == 1) __onSeekPoint(time / 1000, position);
		if (at > end) end = at;
	}

	private function __addAudio(time:Int, data:Bytes):Bool
	{
		audioCodec = data.get(0) >> 4;
		if (audioCodec != AUDIO_AAC || data.length < 2) return false;

		var content = data.sub(2, data.length - 2);
		if (data.get(1) == 0)
		{
			if (content.length >= 2 && (__audioConfig == null || __audioConfig.compare(content) != 0)) __audioConfig = content;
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
		if (__videoConfig == null || (__video.length == 0 && !isKey)) return false;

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

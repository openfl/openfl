package openfl.net._internal;

#if !flash
import haxe.io.Bytes;
import haxe.io.BytesOutput;

/**
	Makes an MP4 file of H.264 video and AAC sound that are compressed
	already, as platforms and browsers play that but no FLV.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class MP4Writer
{
	// The longest configuration of sound that a file can hold, as the sizes around it have seven bits. No AAC needs as many bytes.
	public static inline var MAX_SOUND_CONFIG:Int = 104;

	private static inline var AAC_FRAME_SIZE:Int = 1024;
	// How many frames of silence a file gets, which is an hour or more. Tags can have any time.
	private static inline var MAX_SILENCE:Int = 200000;
	// How far sound may be from the time of its tag before that is put right, in milliseconds
	private static inline var SOUND_TOLERANCE:Int = 60;
	// Times of FLV tags are in milliseconds
	private static inline var TIMESCALE:Int = 1000;
	private static var __sampleRates:Array<Int> = [
		96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350
	];

	// Each list may be empty, but not both. The samples of a list share their configuration. The file begins at a time that
	// no sample is before.
	public static function write(video:Array<MediaSample>, audio:Array<MediaSample>, start:Int):Bytes
	{
		audio = __alignSound(audio, start);

		// The size of the header does not depend on the offsets in it, so the first one tells where the data goes
		var header = __writeHeader(video, audio, start, 0);
		header = __writeHeader(video, audio, start, header.length + 8);

		var size = 8;
		for (sample in video.concat(audio))
		{
			size += sample.data.length;
		}

		var output = __createOutput();
		output.write(header);
		output.writeInt32(size);
		output.writeString("mdat");
		for (sample in video.concat(audio))
		{
			output.write(sample.data);
		}
		return output.getBytes();
	}

	// The size of the picture, from the sequence parameter set in the configuration of H.264. It is 0 when that is broken.
	public static function getVideoSize(config:Bytes):{width:Int, height:Int}
	{
		var none = {width: 0, height: 0};
		if (config.length < 12) return none;

		var bits = new BitReader(config, 8);
		bits.skip(8);
		var profile = bits.read(8);
		bits.skip(16);
		bits.readUnsigned();

		var chromaFormat = 1;
		switch (profile)
		{
			case 100, 110, 122, 244, 44, 83, 86, 118, 128:
				chromaFormat = bits.readUnsigned();
				if (chromaFormat == 3) bits.skip(1);
				bits.readUnsigned();
				bits.readUnsigned();
				bits.skip(1);
				if (bits.read(1) == 1)
				{
					for (i in 0...(chromaFormat != 3 ? 8 : 12))
					{
						if (bits.read(1) == 1) __skipScalingList(bits, i < 6 ? 16 : 64);
					}
				}
			default:
		}

		bits.readUnsigned();
		switch (bits.readUnsigned())
		{
			case 0:
				bits.readUnsigned();
			case 1:
				bits.skip(1);
				bits.readSigned();
				bits.readSigned();
				var count = bits.readUnsigned();
				// H.264 allows no more, and a few bytes could ask for a billion turns
				if (count > 255) return none;
				for (i in 0...count)
				{
					bits.readSigned();
				}
			default:
		}

		bits.readUnsigned();
		bits.skip(1);
		var columns = bits.readUnsigned() + 1;
		var rows = bits.readUnsigned() + 1;
		var isProgressive = bits.read(1) == 1;
		if (!isProgressive)
		{
			rows *= 2;
			bits.skip(1);
		}
		bits.skip(1);

		var width = columns * 16;
		var height = rows * 16;
		if (bits.read(1) == 1)
		{
			// Cropping counts in chroma samples
			var unitX = chromaFormat == 1 || chromaFormat == 2 ? 2 : 1;
			var unitY = (chromaFormat == 1 ? 2 : 1) * (isProgressive ? 1 : 2);
			width -= (bits.readUnsigned() + bits.readUnsigned()) * unitX;
			height -= (bits.readUnsigned() + bits.readUnsigned()) * unitY;
		}
		// MP4 files have 16 bits for each
		return width > 0 && width <= 0xFFFF && height > 0 && height <= 0xFFFF ? {width: width, height: height} : none;
	}

	private static function __skipScalingList(bits:BitReader, size:Int):Void
	{
		var last = 8;
		for (i in 0...size)
		{
			var next = (last + bits.readSigned() + 256) & 0xFF;
			if (next == 0) return;
			last = next;
		}
	}

	private static function __createOutput():BytesOutput
	{
		var output = new BytesOutput();
		output.bigEndian = true;
		return output;
	}

	private static function __writeBox(output:BytesOutput, name:String, write:BytesOutput->Void):Void
	{
		var content = __createOutput();
		write(content);
		var bytes = content.getBytes();
		output.writeInt32(bytes.length + 8);
		output.writeString(name);
		output.write(bytes);
	}

	private static function __writeZeros(output:BytesOutput, count:Int):Void
	{
		for (i in 0...count)
		{
			output.writeByte(0);
		}
	}

	private static function __writeMatrix(output:BytesOutput):Void
	{
		for (value in [0x10000, 0, 0, 0, 0x10000, 0, 0, 0, 0x40000000])
		{
			output.writeInt32(value);
		}
	}

	// Platforms play the sound of a file without a gap, whatever times it has there. So frames of silence go where there is
	// none, and a frame that comes too early by its tag is left out, as after some files in a row.
	private static function __alignSound(samples:Array<MediaSample>, start:Int):Array<MediaSample>
	{
		if (samples.length == 0) return samples;

		var config = samples[0].config;
		var silence = __getSilence(config);
		if (silence == null) return samples;

		var frameTime = AAC_FRAME_SIZE / __getSampleRate(config) * TIMESCALE;
		var tolerance = Math.max(SOUND_TOLERANCE, frameTime);
		var silenceLeft = MAX_SILENCE;
		var result = [];
		for (i in 0...samples.length)
		{
			var sample = samples[i];
			var late = sample.time - start - result.length * frameTime;
			// Sound whose tags all have the same time is played as it comes
			if (i > 0 && late < -tolerance && sample.time > samples[i - 1].time) continue;

			if (i == 0 || late > tolerance)
			{
				var count = Math.fround(late / frameTime);
				if (count <= silenceLeft)
				{
					silenceLeft -= Std.int(count);
					for (j in 0...Std.int(count))
					{
						result.push(new MediaSample(sample.time, 0, true, config, silence));
					}
				}
			}
			result.push(sample);
		}
		return result;
	}

	// A frame of AAC with nothing to hear (ISO/IEC 14496-3, 4.4.2.1), or `null` for a configuration that needs another kind
	private static function __getSilence(config:Bytes):Bytes
	{
		// AAC Main, LC, SSR and LTP have the same frames, also below SBR and PS
		var type = config.get(0) >> 3;
		var channels = __getChannels(config);
		if ([1, 2, 3, 4, 5, 29].indexOf(type) == -1 || channels < 1 || channels > 7) return null;

		// One channel (0), two (1), or the one for low sounds (3)
		var elements = [[0], [1], [0, 1], [0, 1, 0], [0, 1, 1], [0, 1, 1, 3], [0, 1, 1, 1, 3]][channels - 1];
		var tags = [0, 0, 0, 0];
		var bits = "";
		for (element in elements)
		{
			bits += StringTools.lpad(__toBits(element), "0", 3) + StringTools.lpad(__toBits(tags[element]++), "0", 4);
			// A pair has one description of its window. No band of frequencies has any sound.
			bits += element == 1 ? "1" + StringTools.lpad("", "0", 35) : StringTools.lpad("", "0", 22);
		}
		bits += "111";

		var result = Bytes.alloc((bits.length + 7) >> 3);
		result.fill(0, result.length, 0);
		for (i in 0...bits.length)
		{
			if (bits.charAt(i) == "1") result.set(i >> 3, result.get(i >> 3) | (0x80 >> (i & 7)));
		}
		return result;
	}

	private static function __toBits(value:Int):String
	{
		return (value > 1 ? "1" : "") + (value & 1);
	}

	private static function __writeHeader(video:Array<MediaSample>, audio:Array<MediaSample>, start:Int, dataPosition:Int):Bytes
	{
		var audioPosition = dataPosition;
		for (sample in video)
		{
			audioPosition += sample.data.length;
		}

		// Media Foundation can give all pictures the same length, so a longer one at the beginning is no way to be late
		var videoDelay = video.length > 0 ? video[0].time - start : 0;
		var videoDurations = __getDurations(video);
		var videoDuration = 0;
		for (duration in videoDurations)
		{
			videoDuration += duration;
		}

		var sampleRate = audio.length > 0 ? __getSampleRate(audio[0].config) : TIMESCALE;
		var audioDuration = audio.length * AAC_FRAME_SIZE;
		var audioTime = Std.int(audioDuration / sampleRate * TIMESCALE);

		var output = __createOutput();
		__writeBox(output, "ftyp", function(output)
		{
			output.writeString("isom");
			output.writeInt32(0x200);
			output.writeString("isomiso2avc1mp41");
		});
		__writeBox(output, "moov", function(output)
		{
			__writeBox(output, "mvhd", function(output)
			{
				__writeZeros(output, 12);
				output.writeInt32(TIMESCALE);
				output.writeInt32(videoDelay + videoDuration > audioTime ? videoDelay + videoDuration : audioTime);
				output.writeInt32(0x10000);
				output.writeInt16(0x100);
				__writeZeros(output, 10);
				__writeMatrix(output);
				__writeZeros(output, 24);
				output.writeInt32(3);
			});

			if (video.length > 0)
			{
				var size = getVideoSize(video[0].config);
				__writeTrack(output, 1, "vide", size.width, size.height, videoDelay, videoDuration, TIMESCALE, videoDuration, function(output)
				{
					__writeVideoTable(output, video, videoDurations, size.width, size.height, dataPosition);
				});
			}

			if (audio.length > 0)
			{
				__writeTrack(output, 2, "soun", 0, 0, 0, audioTime, sampleRate, audioDuration, function(output)
				{
					__writeAudioTable(output, audio, sampleRate, audioPosition);
				});
			}
		});
		return output.getBytes();
	}

	private static function __writeTrack(output:BytesOutput, id:Int, type:String, width:Int, height:Int, delay:Int, time:Int, timescale:Int,
			duration:Int, writeTable:BytesOutput->Void):Void
	{
		var isVideo = type == "vide";

		__writeBox(output, "trak", function(output)
		{
			__writeBox(output, "tkhd", function(output)
			{
				// Enabled, and part of what is played
				output.writeInt32(3);
				__writeZeros(output, 8);
				output.writeInt32(id);
				__writeZeros(output, 4);
				output.writeInt32(delay + time);
				__writeZeros(output, 12);
				output.writeInt16(isVideo ? 0 : 0x100);
				__writeZeros(output, 2);
				__writeMatrix(output);
				output.writeInt32(width << 16);
				output.writeInt32(height << 16);
			});
			if (delay > 0)
			{
				__writeBox(output, "edts", function(output)
				{
					__writeBox(output, "elst", function(output)
					{
						// Two parts: one with nothing (-1) and all that there is, each at its normal speed
						for (value in [0, 2, delay, -1, 0x10000, time, 0, 0x10000])
						{
							output.writeInt32(value);
						}
					});
				});
			}
			__writeBox(output, "mdia", function(output)
			{
				__writeBox(output, "mdhd", function(output)
				{
					__writeZeros(output, 12);
					output.writeInt32(timescale);
					output.writeInt32(duration);
					// No language
					output.writeUInt16(0x55C4);
					__writeZeros(output, 2);
				});
				__writeBox(output, "hdlr", function(output)
				{
					__writeZeros(output, 8);
					output.writeString(type);
					__writeZeros(output, 13);
				});
				__writeBox(output, "minf", function(output)
				{
					__writeBox(output, isVideo ? "vmhd" : "smhd", function(output)
					{
						output.writeInt32(isVideo ? 1 : 0);
						__writeZeros(output, isVideo ? 8 : 4);
					});
					__writeBox(output, "dinf", function(output)
					{
						__writeBox(output, "dref", function(output)
						{
							output.writeInt32(0);
							output.writeInt32(1);
							// The data is in this file
							__writeBox(output, "url ", function(output) output.writeInt32(1));
						});
					});
					__writeBox(output, "stbl", writeTable);
				});
			});
		});
	}

	private static function __writeVideoTable(output:BytesOutput, samples:Array<MediaSample>, durations:Array<Int>, width:Int, height:Int, position:Int):Void
	{
		__writeBox(output, "stsd", function(output)
		{
			output.writeInt32(0);
			output.writeInt32(1);
			__writeBox(output, "avc1", function(output)
			{
				__writeZeros(output, 6);
				output.writeInt16(1);
				__writeZeros(output, 16);
				output.writeUInt16(width);
				output.writeUInt16(height);
				output.writeInt32(0x480000);
				output.writeInt32(0x480000);
				output.writeInt32(0);
				output.writeInt16(1);
				__writeZeros(output, 32);
				output.writeInt16(24);
				output.writeInt16(-1);
				__writeBox(output, "avcC", function(output) output.write(samples[0].config));
			});
		});
		__writeRuns(output, "stts", durations);
		__writeRuns(output, "ctts", [for (sample in samples) sample.offset]);
		__writeBox(output, "stss", function(output)
		{
			var keys = [for (i in 0...samples.length) if (samples[i].isKey) i + 1];
			output.writeInt32(0);
			output.writeInt32(keys.length);
			for (key in keys)
			{
				output.writeInt32(key);
			}
		});
		__writeChunk(output, samples, position);
	}

	private static function __writeAudioTable(output:BytesOutput, samples:Array<MediaSample>, sampleRate:Int, position:Int):Void
	{
		var config = samples[0].config;

		__writeBox(output, "stsd", function(output)
		{
			output.writeInt32(0);
			output.writeInt32(1);
			__writeBox(output, "mp4a", function(output)
			{
				__writeZeros(output, 6);
				output.writeInt16(1);
				__writeZeros(output, 8);
				output.writeInt16(__getChannels(config));
				output.writeInt16(16);
				__writeZeros(output, 4);
				output.writeUInt16(sampleRate & 0xFFFF);
				output.writeInt16(0);
				__writeBox(output, "esds", function(output)
				{
					output.writeInt32(0);
					// The descriptor of the stream, which holds that of the decoder, which holds the configuration
					output.writeByte(3);
					output.writeByte(23 + config.length);
					output.writeInt16(0);
					output.writeByte(0);
					output.writeByte(4);
					output.writeByte(15 + config.length);
					output.writeByte(0x40);
					output.writeByte(0x15);
					__writeZeros(output, 11);
					output.writeByte(5);
					output.writeByte(config.length);
					output.write(config);
					output.writeByte(6);
					output.writeByte(1);
					output.writeByte(2);
				});
			});
		});
		__writeRuns(output, "stts", [for (sample in samples) AAC_FRAME_SIZE]);
		__writeChunk(output, samples, position);
	}

	// Values that repeat are written once, with how often they do
	private static function __writeRuns(output:BytesOutput, name:String, values:Array<Int>):Void
	{
		__writeBox(output, name, function(output)
		{
			var runs = [];
			var version = 0;
			for (value in values)
			{
				// Only the second version of a table, which that of the offsets has, knows numbers below 0
				if (value < 0) version = 1;
				var last = runs[runs.length - 1];
				if (last != null && last.value == value)
				{
					last.count++;
				}
				else
				{
					runs.push({count: 1, value: value});
				}
			}

			output.writeInt32(version << 24);
			output.writeInt32(runs.length);
			for (run in runs)
			{
				output.writeInt32(run.count);
				output.writeInt32(run.value);
			}
		});
	}

	// The samples of a track follow each other, as one chunk
	private static function __writeChunk(output:BytesOutput, samples:Array<MediaSample>, position:Int):Void
	{
		__writeBox(output, "stsc", function(output)
		{
			for (value in [0, 1, 1, samples.length, 1])
			{
				output.writeInt32(value);
			}
		});
		__writeBox(output, "stsz", function(output)
		{
			output.writeInt32(0);
			output.writeInt32(0);
			output.writeInt32(samples.length);
			for (sample in samples)
			{
				output.writeInt32(sample.data.length);
			}
		});
		__writeBox(output, "stco", function(output)
		{
			output.writeInt32(0);
			output.writeInt32(1);
			output.writeInt32(position);
		});
	}

	private static function __getDurations(samples:Array<MediaSample>):Array<Int>
	{
		var durations = [];
		for (i in 1...samples.length)
		{
			var duration = samples[i].time - samples[i - 1].time;
			durations.push(duration > 0 ? duration : 0);
		}
		// Nothing says how long the last one lasts
		if (samples.length > 0) durations.push(samples.length > 1 ? durations[durations.length - 1] : 40);
		return durations;
	}

	private static function __getChannels(config:Bytes):Int
	{
		// They follow the rate, which may be written out
		var isLong = (((config.get(0) & 7) << 1) | (config.get(1) >> 7)) == 15 && config.length >= 5;
		return (config.get(isLong ? 4 : 1) >> 3) & 0xF;
	}

	private static function __getSampleRate(config:Bytes):Int
	{
		var index = ((config.get(0) & 7) << 1) | (config.get(1) >> 7);
		if (index == 15 && config.length >= 5)
		{
			// The rate is written out
			var rate = ((config.get(1) & 0x7F) << 17) | (config.get(2) << 9) | (config.get(3) << 1) | (config.get(4) >> 7);
			if (rate > 0) return rate;
		}
		return index < __sampleRates.length ? __sampleRates[index] : 44100;
	}
}

@SuppressWarnings("checkstyle:FieldDocComment")
class MediaSample
{
	public var config:Bytes;
	public var data:Bytes;
	public var isKey:Bool;

	// How much later than its time the picture is shown, in milliseconds
	public var offset:Int;
	public var time:Int;

	public function new(time:Int, offset:Int, isKey:Bool, config:Bytes, data:Bytes)
	{
		this.time = time;
		this.offset = offset;
		this.isKey = isKey;
		this.config = config;
		this.data = data;
	}
}

@SuppressWarnings("checkstyle:FieldDocComment")
private class BitReader
{
	private var __data:Bytes;
	private var __position:Int;

	public function new(data:Bytes, start:Int)
	{
		__data = data;
		__position = start * 8;
	}

	// Past the end there are only zeros
	public function read(count:Int):Int
	{
		var value = 0;
		for (i in 0...count)
		{
			var index = __position >> 3;
			// A zero byte pair is followed by a 3 where three zeros would mark the start of a unit
			if (__position & 7 == 0 && index >= 2 && index < __data.length && __data.get(index) == 3 && __data.get(index - 1) == 0
				&& __data.get(index - 2) == 0)
			{
				__position += 8;
				index++;
			}
			var bit = index < __data.length ? (__data.get(index) >> (7 - (__position & 7))) & 1 : 0;
			value = (value << 1) | bit;
			__position++;
		}
		return value;
	}

	public function readSigned():Int
	{
		var value = readUnsigned();
		return value & 1 == 1 ? (value + 1) >> 1 : -(value >> 1);
	}

	public function readUnsigned():Int
	{
		var zeros = 0;
		while (zeros < 32 && read(1) == 0)
		{
			zeros++;
		}
		return zeros >= 32 ? 0 : (1 << zeros) - 1 + read(zeros);
	}

	public function skip(count:Int):Void
	{
		for (i in 0...count)
		{
			read(1);
		}
	}
}
#end

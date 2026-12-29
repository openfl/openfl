package;

#if !flash
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import openfl.net.NetStreamAppendBytesAction;
import openfl.net.ObjectEncoding;
import openfl.net._internal.AppendedVideo;
import openfl.net._internal.FLVReader;
import openfl.net._internal.MP4Writer;
import openfl.utils.ByteArray;
import openfl.utils.Endian;
import utest.Assert;
import utest.Test;

/**
	The parts of `NetStream.appendBytes()` that need no player. What an FLV
	file holds is from Adobe's Video File Format Specification 10.1, what an
	MP4 file holds from ISO/IEC 14496-12, and the size of a picture from the
	sequence parameter set of ISO/IEC 14496-10.
**/
class AppendedVideoTest extends Test
{
	private var points:Array<String>;
	private var video:AppendedVideo;

	public function setup():Void
	{
		points = [];
		video = new AppendedVideo(function(time, position) points.push(time + " " + position));
	}

	private function text(value:String):Bytes
	{
		return Bytes.ofString(value);
	}

	private function join(parts:Array<Bytes>):Bytes
	{
		var buffer = new BytesBuffer();
		for (part in parts)
			buffer.add(part);
		return buffer.getBytes();
	}

	private static function bytesOf(values:Array<Int>):Bytes
	{
		var result = Bytes.alloc(values.length);
		for (i in 0...values.length)
			result.set(i, values[i]);
		return result;
	}

	// One tag with its header, without the size of the one before
	private function tag(type:Int, time:Int, data:Bytes):Bytes
	{
		var size = data.length;
		return join([
			bytesOf([
				type, size >> 16, (size >> 8) & 0xFF, size & 0xFF, (time >> 16) & 0xFF, (time >> 8) & 0xFF, time & 0xFF, time >>> 24, 0, 0, 0
			]),
			data
		]);
	}

	private function file(tags:Array<Bytes>, headerSize:Int = 9):Bytes
	{
		var parts = [bytesOf([0x46, 0x4C, 0x56, 1, 5, 0, 0, 0, headerSize]), Bytes.alloc(headerSize > 9 ? headerSize - 9 : 0)];
		for (item in tags)
		{
			// Readers do not look at the size of the tag before, so it can be anything
			parts.push(bytesOf([0, 0, 0, 0]));
			parts.push(item);
		}
		return join(parts);
	}

	private function avcConfig(time:Int, config:String):Bytes
	{
		return tag(9, time, join([bytesOf([0x17, 0, 0, 0, 0]), text(config)]));
	}

	private function avc(time:Int, isKey:Bool, content:String, offset:Int = 0):Bytes
	{
		return tag(9, time, join([
			bytesOf([isKey ? 0x17 : 0x27, 1, (offset >> 16) & 0xFF, (offset >> 8) & 0xFF, offset & 0xFF]),
			text(content)
		]));
	}

	private function aacConfig(time:Int, config:Bytes):Bytes
	{
		return tag(8, time, join([bytesOf([0xAF, 0]), config]));
	}

	private function aac(time:Int, content:String):Bytes
	{
		return tag(8, time, join([bytesOf([0xAF, 1]), text(content)]));
	}

	private function script(time:Int, values:Array<Dynamic>):Bytes
	{
		var bytes = new ByteArray();
		bytes.objectEncoding = ObjectEncoding.AMF0;
		for (value in values)
			bytes.writeObject(value);
		return tag(18, time, (bytes : Bytes).sub(0, bytes.length));
	}

	private function append(tags:Array<Bytes>):Void
	{
		var bytes = file(tags);
		video.append(bytes, bytes.length);
	}

	// Another file, whose tags go on where the last one ended
	private function appendNext(tags:Array<Bytes>):Void
	{
		video.setAction(NetStreamAppendBytesAction.RESET_BEGIN);
		append(tags);
	}

	// 44100 Hz and two channels
	private static var CONFIG:Bytes = bytesOf([0x12, 0x10]);
	private static var OTHER_CONFIG:Bytes = bytesOf([0x11, 0x90]);

	// The start and end of the file for a time, and the samples in it
	private function write(time:Int):String
	{
		var result = video.write(time);
		return result == null ? "null" : result.start + "-" + result.end + " " + box(result.bytes, "mdat").toString();
	}

	private function int32(bytes:Bytes, position:Int):Int
	{
		return (bytes.get(position) << 24) | (bytes.get(position + 1) << 16) | (bytes.get(position + 2) << 8) | bytes.get(position + 3);
	}

	// The content of the first box at a path, or `null`
	private function box(bytes:Bytes, path:String):Bytes
	{
		for (name in path.split("/"))
		{
			var position = 0;
			var found:Bytes = null;
			while (position < bytes.length && found == null)
			{
				var size = int32(bytes, position);
				Assert.isTrue(size >= 8 && position + size <= bytes.length, "the size of a box in " + path);
				if (size < 8) return null;
				if (bytes.getString(position + 4, 4) == name) found = bytes.sub(position + 8, size - 8);
				position += size;
			}
			if (found == null) return null;
			bytes = found;
		}
		return bytes;
	}

	private function table(bytes:Bytes, name:String):String
	{
		var content = box(bytes, "moov/trak/mdia/minf/stbl/" + name);
		return [for (i in 1...content.length >> 2) int32(content, i * 4)].join(" ");
	}

	private function readTags(pieces:Array<Bytes>, ?reader:FLVReader):String
	{
		var result = [];
		function onTag(type:Int, time:Int, data:Bytes, position:Int):Void
			result.push(type + "@" + time + " " + data.toString() + " " + position);
		if (reader == null) reader = new FLVReader(onTag);
		else
			reader.onTag = onTag;
		for (piece in pieces)
			reader.add(piece, piece.length);
		return result.join(", ");
	}

	public function test_reader():Void
	{
		var bytes = file([tag(18, 0, text("ab")), tag(8, 1000, text("cde")), tag(9, 0x12345678, text("f"))]);
		var expected = "18@0 ab 13, 8@1000 cde 30, 9@305419896 f 48";
		Assert.equals(expected, readTags([bytes]));
		Assert.equals(expected, readTags([for (i in 0...bytes.length) bytes.sub(i, 1)]));
		Assert.equals(expected, readTags([bytes.sub(0, 12), bytes.sub(12, 25), bytes.sub(37, bytes.length - 37)]));

		// Only as many bytes as are said to count
		var reader = new FLVReader(null);
		var last = 0;
		reader.onTag = function(type, _, _, _) last = type;
		reader.add(bytes, bytes.length - 1);
		Assert.equals(8, last);

		// The header says where the tags begin
		Assert.equals("8@0 x 17", readTags([file([tag(8, 0, text("x"))], 13)]));
		Assert.equals("", readTags([file([tag(8, 0, text("x"))], 8)]));
		// The upper bits of the type are flags, and a tag can be empty
		Assert.equals("9@0 x 13, 8@5  29", readTags([file([tag(0x29, 0, text("x")), tag(8, 5, text(""))])]));
	}

	public function test_readerOfWrongHeader():Void
	{
		// The last four bytes of a header say how long it is, which is 9 at least
		var next = file([tag(8, 0, text("x"))]);
		for (size in [[0, 0, 0, 0], [0, 0, 0, 8], [0, 0, 4, 1], [0x7F, 0xFF, 0xFF, 0xFF], [0xFF, 0xFF, 0xFF, 0xFF]])
		{
			var bytes = file([tag(8, 0, text("x"))]);
			for (i in 0...4)
				bytes.set(5 + i, size[i]);
			var reader = new FLVReader(null);
			Assert.equals("", readTags([bytes, Bytes.alloc(2000), next], reader));
			// It keeps nothing of what it cannot read
			Assert.equals(0, @:privateAccess reader.__pending.length);
			reader.reset(true);
			Assert.equals("8@0 x 13", readTags([next], reader));
		}

		// The longest that is read
		var long = join([bytesOf([0x46, 0x4C, 0x56, 1, 5, 0, 0, 4, 0]), Bytes.alloc(1015 + 4), tag(8, 0, text("x"))]);
		Assert.equals("8@0 x 1028", readTags([long.sub(0, 900), long.sub(900, long.length - 900)]));

		var reader = new FLVReader(null);
		readTags([text("no FLV file at all")], reader);
		Assert.equals(0, @:privateAccess reader.__pending.length);
	}

	public function test_readerOfOtherFiles():Void
	{
		var bytes = file([tag(8, 0, text("x"))]);
		var reader = new FLVReader(null);
		// It stays broken until it is told of a new file
		Assert.equals("", readTags([text("FLA"), bytes], reader));
		reader.reset(true);
		Assert.equals("8@0 x 13", readTags([text("FL"), bytes.sub(2, bytes.length - 2)], reader));

		// Only its first letters are wrong
		bytes = bytes.sub(0, bytes.length);
		bytes.set(2, "A".code);
		Assert.equals("", readTags([bytes]));

		// From another place of the same file, where a tag comes without the size of the one before
		reader.add(bytes, 10);
		reader.reset(false);
		Assert.equals("8@3 y 0, 9@4 z 16", readTags([join([tag(8, 3, text("y")), bytesOf([0, 0, 0, 0]), tag(9, 4, text("z"))])], reader));
	}

	public function test_new():Void
	{
		Assert.isFalse(video.isEnded);
		Assert.equals(0, video.end);
		Assert.equals(128, video.audioCodec);
		Assert.equals(2048, video.videoCodec);
		Assert.equals("null", write(0));
		Assert.isNull(video.getScript(1000));
	}

	public function test_video():Void
	{
		append([
			avcConfig(0, "config"),
			avc(0, true, "[K"),
			avc(40, false, "a"),
			avc(80, false, "b"),
			avc(120, true, "[L"),
			avc(160, false, "c")
		]);
		Assert.equals(160, video.end);
		Assert.equals(7, video.videoCodec);
		Assert.equals(128, video.audioCodec);
		Assert.equals("0 39, 0.12 103", points.join(", "));
		Assert.equals("0-160 [Kab[Lc", write(0));
		// From the key frame before, which is where a decoder can start
		Assert.equals("0-160 [Kab[Lc", write(119));
		Assert.equals("120-160 [Lc", write(120));
		Assert.equals("120-160 [Lc", write(1000));
	}

	public function test_videoThatStartsAtNoKey():Void
	{
		append([
			avc(0, true, "no configuration"),
			avcConfig(20, "config"),
			avc(40, false, "no key"),
			avc(80, true, "[K"),
			avc(120, false, "a"),
			// The end of a sequence, and a tag that is too short, are nothing to play
			tag(9, 500, bytesOf([0x17, 2, 0, 0, 0]))
		]);
		Assert.equals("80-120 [Ka", write(0));
		append([]);
		Assert.equals(120, video.end);

		setup();
		append([avcConfig(0, "config"), avc(40, false, "a")]);
		Assert.equals(40, video.end);
		Assert.equals("null", write(0));
	}

	public function test_videoWithTwoConfigurations():Void
	{
		append([
			avcConfig(0, "one"),
			avc(0, true, "[K"),
			avcConfig(0, "one"),
			avc(40, false, "a"),
			aacConfig(0, CONFIG),
			aac(0, "0"),
			aac(79, "1"),
			aac(80, "2"),
			aac(100, "3"),
			avcConfig(80, "two"),
			avc(80, true, "[L"),
			avc(120, false, "b")
		]);
		// One file up to where the other begins, with its sound
		Assert.equals("0-79 [Ka01", write(0));
		Assert.equals(80, video.getNextTime(79));
		Assert.equals("80-120 [Lb23", write(80));
	}

	public function test_sound():Void
	{
		append([
			aac(0, "no configuration"),
			aacConfig(0, bytesOf([0x12])),
			aac(0, "half a configuration"),
			aacConfig(0, CONFIG),
			aac(10, "a"),
			aac(33, "b"),
			aac(56, "c")
		]);
		Assert.equals(10, video.audioCodec);
		Assert.equals(2048, video.videoCodec);
		Assert.equals(0, points.length);
		Assert.equals("10-56 abc", write(0));
		Assert.equals("33-56 bc", write(33));
		Assert.equals("56-56 c", write(34));
		Assert.equals("null", write(57));

		setup();
		append([
			aacConfig(0, CONFIG),
			aac(0, "a"),
			aacConfig(10, CONFIG),
			aac(23, "b"),
			aacConfig(40, OTHER_CONFIG),
			aac(46, "c"),
			aac(69, "d")
		]);
		Assert.equals("0-45 ab", write(0));
		Assert.equals("46-69 cd", write(46));
	}

	public function test_soundWithLongConfiguration():Void
	{
		// The size of each descriptor around it has seven bits in the file
		var longest = join([CONFIG, Bytes.alloc(102)]);
		var longer = join([OTHER_CONFIG, Bytes.alloc(103)]);
		append([aacConfig(0, longest), aac(0, "a"), aacConfig(23, longer), aac(23, "b")]);
		var file = video.write(0);
		Assert.equals("0 23", file.start + " " + file.end);
		var entry = box(file.bytes, "moov/trak/mdia/minf/stbl/stsd");
		Assert.equals("037f0000000477", box(entry.sub(8 + 8 + 28, entry.length - 44), "esds").sub(4, 7).toHex());
	}

	public function test_soundWithVideo():Void
	{
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			aac(0, "0"),
			avc(40, true, "[K"),
			aac(40, "1"),
			avc(80, false, "a"),
			aac(90, "2")
		]);
		// Sound that comes before the video is kept when it is asked for, and all times are from where that begins
		Assert.equals("0-90 [Ka012", write(0));
		// The video begins at its key frame, and the sound with it
		Assert.equals("40-90 [Ka12", write(70));
	}

	// What comes after the last file that was made, with the time to go on from
	private function writeNext():String
	{
		var result = video.writeNext();
		return result == null ? "null" : result.start + "-" + result.end + " from " + result.time + " " + box(result.bytes, "mdat").toString();
	}

	public function test_writeNext():Void
	{
		Assert.equals("null", writeNext());
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			avc(0, true, "[K"),
			aac(0, "0"),
			aac(23, "1"),
			avc(40, false, "a")
		]);
		Assert.equals("0-40 from 0 [Ka01", writeNext());
		Assert.equals("null", writeNext());

		// It goes on in the same group of pictures, with the sound from the key frame on
		var more = join([for (item in [aac(46, "2"), avc(80, false, "b")]) join([bytesOf([0, 0, 0, 0]), item])]);
		video.append(more, more.length);
		Assert.equals("0-80 from 46 [Kab012", writeNext());

		// The time of what cannot be played moves the end, but gives nothing to play
		more = join([bytesOf([0, 0, 0, 0]), tag(8, 500, bytesOf([0x2F, 1, 2, 3]))]);
		video.append(more, more.length);
		Assert.equals(500, video.end);
		Assert.equals("null", writeNext());
		more = join([for (item in [avc(540, true, "[L"), avc(580, false, "c")]) join([bytesOf([0, 0, 0, 0]), item])]);
		video.append(more, more.length);
		Assert.equals("540-580 from 540 [Lc", writeNext());

		// After a seek, all begins again
		video.clear();
		video.setAction(NetStreamAppendBytesAction.RESET_SEEK);
		more = avc(700, true, "[M");
		video.append(more, more.length);
		Assert.equals("0-0 from 0 [M", writeNext());
	}

	public function test_soundOfNextFileWithOtherSettings():Void
	{
		// The next file begins at the time of the last sound, so both have the same time for once
		append([aacConfig(0, CONFIG), aac(0, "a"), aac(23, "b"), aac(46, "c")]);
		appendNext([aacConfig(0, OTHER_CONFIG), aac(0, "d"), aac(21, "e")]);
		Assert.equals("0-46 from 0 abc", writeNext());
		Assert.equals("46-67 from 46 de", writeNext());
		Assert.equals("null", writeNext());

		// Each of them can be as short as can be
		setup();
		append([aacConfig(0, CONFIG), aac(0, "a")]);
		appendNext([aacConfig(0, OTHER_CONFIG), aac(0, "b")]);
		appendNext([aacConfig(0, CONFIG), aac(0, "c"), aac(23, "d")]);
		Assert.equals("0-0 from 0 a", writeNext());
		Assert.equals("0-0 from 0 b", writeNext());
		Assert.equals("0-23 from 0 cd", writeNext());
		Assert.equals("null", writeNext());
	}

	public function test_soundWithOtherSettingsAndSameVideo():Void
	{
		append([
			avcConfig(0, "config"),
			aacConfig(0, CONFIG),
			avc(0, true, "[K"),
			aac(0, "0"),
			aac(23, "1"),
			avc(40, false, "a"),
			aac(46, "2")
		]);
		appendNext([
			avcConfig(0, "config"),
			aacConfig(0, OTHER_CONFIG),
			avc(0, true, "[L"),
			aac(0, "3"),
			aac(21, "4"),
			avc(40, false, "b"),
			aac(42, "5")
		]);
		Assert.equals("0-46 from 0 [Ka012", writeNext());
		Assert.equals("46-88 from 46 [Lb345", writeNext());
		Assert.equals("null", writeNext());

		// Within a group of pictures, which the next file needs again
		setup();
		append([
			avcConfig(0, "config"),
			aacConfig(0, CONFIG),
			avc(0, true, "[K"),
			aac(0, "0"),
			avc(40, false, "a"),
			aacConfig(60, OTHER_CONFIG),
			aac(60, "1"),
			avc(80, false, "b")
		]);
		Assert.equals("0-59 from 0 [Ka0", writeNext());
		var file = video.writeNext();
		Assert.equals("0 80 60", [file.start, file.end, file.time].join(" "));
		// Without sound before the other settings: three frames of 1024 samples at 48000 Hz are 64 milliseconds
		Assert.equals("[Kab" + "1", box(file.bytes, "mdat").sub(0, 4).toString() + box(file.bytes, "mdat").sub(4 + 3 * 6, 1).toString());
		Assert.isNull(video.writeNext());
	}

	public function test_configurationWithoutKeyFrame():Void
	{
		append([
			avcConfig(0, "one"),
			avc(0, true, "[K"),
			avc(40, false, "a"),
			avcConfig(80, "two"),
			avc(80, false, "x"),
			avc(120, false, "y")
		]);
		Assert.equals("0-120 from 0 [Ka", writeNext());
		Assert.equals("null", writeNext());
		var more = join([for (item in [avc(160, true, "[L"), avc(200, false, "b")]) join([bytesOf([0, 0, 0, 0]), item])]);
		video.append(more, more.length);
		Assert.equals("160-200 from 160 [Lb", writeNext());
	}

	// What a file has of sound: how long each frame lasts, how many there are, and their sizes
	private function soundOf(bytes:Bytes):String
	{
		var all = tracks(bytes);
		var content = box(all[all.length - 1], "mdia/minf/stbl/stts");
		Assert.equals(1, int32(content, 4));
		Assert.equals(1024, int32(content, 12));
		var sizes = box(all[all.length - 1], "mdia/minf/stbl/stsz");
		Assert.equals(int32(content, 8), int32(sizes, 8));
		return [for (i in 0...int32(sizes, 8)) int32(sizes, 12 + i * 4)].join("");
	}

	public function test_soundBeforeVideo():Void
	{
		// 1024 samples at 44100 Hz are 23.2 milliseconds, and each frame here has one byte
		var tags = [aacConfig(0, CONFIG), avcConfig(0, "config")];
		for (i in 0...10)
			tags.push(aac(Math.round(i * 23.22), "s"));
		tags.push(avc(200, true, "[K"));
		tags.push(avc(240, false, "a"));
		append(tags);
		var file = video.write(0);
		Assert.equals("0 240", file.start + " " + file.end);
		Assert.equals("1 2 40", table(file.bytes, "stts"));
		// The track of the pictures begins with 200 milliseconds of nothing (-1), and then has its 80
		var edits = box(file.bytes, "moov/trak/edts/elst");
		Assert.equals("0 2 200 -1 65536 80 0 65536", [for (i in 0...edits.length >> 2) int32(edits, i * 4)].join(" "));
		Assert.equals(280, int32(box(file.bytes, "moov/trak/tkhd"), 20));
		Assert.equals(80, int32(box(file.bytes, "moov/trak/mdia/mdhd"), 16));
		Assert.equals("1111111111", soundOf(file.bytes));
		Assert.isNull(box(tracks(file.bytes)[1], "edts"));
		Assert.equals(280, int32(box(file.bytes, "moov/mvhd"), 16));
	}

	public function test_soundAfterVideo():Void
	{
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			avc(0, true, "[K"),
			avc(40, false, "a"),
			aac(93, "s"),
			aac(116, "s")
		]);
		var file = video.write(0);
		Assert.equals("0 116", file.start + " " + file.end);
		Assert.equals("1 2 40", table(file.bytes, "stts"));
		Assert.isNull(box(file.bytes, "moov/trak/edts"));
		// Four frames of silence are 93 milliseconds
		Assert.equals("666611", soundOf(file.bytes));
		var data = box(file.bytes, "mdat");
		Assert.equals("210000" + "00001c", data.sub(3, 6).toHex());
	}

	public function test_soundWithGap():Void
	{
		// The sound of the first file is 300 milliseconds shorter than its pictures
		append([aacConfig(0, CONFIG), avcConfig(0, "config"), avc(0, true, "[K"), aac(0, "s"), aac(23, "s"), avc(346, false, "a")]);
		appendNext([aacConfig(0, CONFIG), avcConfig(0, "config"), avc(0, true, "[L"), aac(0, "s"), aac(23, "s")]);
		// Its next frame would be at 46, and 300 milliseconds are 13 frames
		Assert.equals("11" + "6666666666666" + "11", soundOf(video.write(0).bytes));

		// Times that are a little off are none, as those of a live stream are, and many small errors do not add up
		setup();
		append([aacConfig(0, CONFIG)].concat([for (time in [0, 30, 40, 100, 129, 116, 139, 175]) aac(time, "s")]));
		Assert.equals("11111111", soundOf(video.write(0).bytes));
		setup();
		// 24 instead of 23.2 for each of 200 frames are 155 milliseconds, or 6.7 frames
		append([aacConfig(0, CONFIG)].concat([for (i in 0...200) aac(i * 24, "s")]));
		var sizes = soundOf(video.write(0).bytes);
		Assert.isTrue(sizes.length >= 204 && sizes.length <= 207, sizes);

		// Sound that is longer than the time to the next file, 23 milliseconds with each
		setup();
		append([aacConfig(0, CONFIG)]);
		for (i in 0...20)
			appendNext([aac(0, "s"), aac(23, "s"), aac(46, "s"), aac(69, "s")]);
		sizes = soundOf(video.write(0).bytes);
		// The last sound is at 20 times 69, which is the time of frame 59, and up to 60 milliseconds off are left as they are
		Assert.isTrue(sizes.length >= 60 && sizes.length <= 63, sizes);

		// But all is played when nothing says when
		setup();
		append([aacConfig(0, CONFIG)].concat([for (i in 0...50) aac(0, "s")]));
		Assert.equals(50, soundOf(video.write(0).bytes).length);

		// A time that is far away does not ask for all memory
		setup();
		append([aacConfig(0, CONFIG), aac(0, "s"), aac(0x7FFFFFF0, "s")]);
		Assert.equals("11", soundOf(video.write(0).bytes));
	}

	public function test_silence():Void
	{
		function silenceOf(config:Array<Int>):String
		{
			setup();
			append([aacConfig(0, bytesOf(config)), avcConfig(0, "config"), avc(0, true, "[K"), aac(50, "s")]);
			var data = box(video.write(0).bytes, "mdat");
			// Two frames of silence, except where 1024 samples last longer
			var size = (data.length - 3) >> 1;
			return size == 0 ? "" : data.sub(2, size).toHex();
		}

		// By the channels of AAC LC at 44100 Hz: one element has 3 bits for its kind and 4 for its number
		Assert.equals("00000007", silenceOf([0x12, 0x08]));
		Assert.equals("21000000001c", silenceOf([0x12, 0x10]));
		// One channel in 29 bits, then two in 43, and 111 at the end
		Assert.equals("00000001" + "0800000000" + "e0", silenceOf([0x12, 0x18]));
		// Another kind of AAC, and channels that only a list in the configuration names
		Assert.equals("", silenceOf([0xBA, 0x10]));
		Assert.equals("", silenceOf([0x12, 0x00]));
	}

	public function test_canPlay():Void
	{
		var mp3 = tag(8, 0, bytesOf([0x2F, 1, 2, 3]));
		var vp6 = tag(9, 0, bytesOf([0x14, 1, 0, 0, 0, 9]));
		function check(expected:Bool, flags:Int, tags:Array<Bytes>, ?pos:haxe.PosInfos):Void
		{
			setup();
			var bytes = file(tags);
			bytes.set(4, flags);
			video.append(bytes, bytes.length);
			Assert.equals(expected, video.canPlay(), pos);
		}

		// The header says whether there are pictures (1) and sound (4)
		check(true, 5, [mp3]);
		check(false, 4, [mp3]);
		check(true, 5, [vp6]);
		check(false, 1, [vp6]);
		check(false, 5, [mp3, vp6]);
		check(true, 5, [mp3, avc(0, false, "a")]);
		check(true, 0, [vp6, aac(0, "a")]);
		check(false, 5, []);
	}

	public function test_codecs():Void
	{
		append([
			// MP3 and VP6, which are told of but not played
			tag(8, 20, bytesOf([0x2F, 1, 2, 3])),
			tag(9, 30, bytesOf([0x14, 1, 0, 0, 0, 9])),
			tag(8, 35, bytesOf([0x2F, 1, 2, 3])),
			// No sound and no picture
			tag(15, 500, bytesOf([0x2F, 1, 2, 3])),
			tag(9, 600, text(""))
		]);
		Assert.equals(2, video.audioCodec);
		Assert.equals(4, video.videoCodec);
		// It begins at the time of its first tag
		Assert.equals(15, video.end);
		Assert.equals("null", write(0));

		append([]);
		setup();
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			// Tags without content, and those that are cut short
			aac(20, ""),
			tag(8, 30, bytesOf([0xAF])),
			avc(40, true, ""),
			tag(9, 50, bytesOf([0x17, 1, 0, 0])),
			tag(8, 60, bytesOf([0xAF]))
		]);
		Assert.equals(60, video.end);
		var result = video.write(0);
		Assert.equals("1 1", table(result.bytes, "stss"));
		Assert.equals("0 1 0", table(result.bytes, "stsz"));
	}

	public function test_timeOfOtherTags():Void
	{
		// The last one counts, also when it cannot be played
		for (last in [
			tag(8, 35, bytesOf([0x2F, 1, 2, 3])),
			tag(9, 35, bytesOf([0x14, 1, 0, 0, 0, 9])),
			tag(8, 35, bytesOf([0xAF])),
			tag(9, 35, bytesOf([0x17, 1, 0, 0]))
		])
		{
			setup();
			append([aacConfig(0, CONFIG), aac(0, "a"), last]);
			Assert.equals(35, video.end);
		}
	}

	public function test_configurationsAreNoTime():Void
	{
		append([
			avcConfig(0, "config"),
			aacConfig(0, CONFIG),
			avc(0, true, "[K"),
			aac(40, "a"),
			avcConfig(500, "config"),
			aacConfig(500, CONFIG),
			aacConfig(600, bytesOf([])),
			// Back in time
			aac(23, "b")
		]);
		Assert.equals(40, video.end);
	}

	// The files one after the other, of which there can be no more than there are samples
	private function writeAll():String
	{
		var result = [];
		var file = writeNext();
		while (file != "null" && result.length < 20)
		{
			result.push(file);
			file = writeNext();
		}
		return result.join(", ");
	}

	public function test_timesThatGoBack():Void
	{
		// More than a second back, all begins anew, as in a file that was made of several, and goes on like another file
		append([
			avcConfig(0, "config"),
			aacConfig(0, CONFIG),
			avc(0, true, "[K"),
			aac(0, "0"),
			aac(700, "1"),
			avc(1900, false, "a"),
			script(0, ["second", 2]),
			avcConfig(0, "config"),
			avc(0, true, "[L"),
			aacConfig(0, CONFIG),
			aac(0, "2"),
			avc(40, false, "b"),
			aac(23, "3")
		]);
		Assert.equals("0 58, 0 196", points.join(", "));
		Assert.equals(1940, video.end);
		Assert.isNull(video.getScript(1899));
		Assert.equals("second", video.getScript(1900).name);
		var file = video.writeNext();
		Assert.equals("0 1940", file.start + " " + file.end);
		// Both begin again at the same time, also where the sound was over before
		Assert.equals("3 1 1900 1 0 2 40", table(file.bytes, "stts"));
		var data = box(file.bytes, "mdat");
		Assert.equals("23", data.sub(data.length - 2, 2).toString());
		Assert.isNull(video.writeNext());

		// A little back is only the order of the tags, and there is no time before the last one
		for (step in [1, 1000])
		{
			setup();
			append([avcConfig(0, "config"), avc(0, true, "[K"), avc(1500, false, "a"), avc(1500 - step, false, "b"), avc(1540, false, "c")]);
			Assert.equals(1540, video.end);
			Assert.equals("3 1 1500 1 0 2 40", table(video.write(0).bytes, "stts"));
		}
		setup();
		append([avcConfig(0, "config"), avc(0, true, "[K"), avc(1500, false, "a"), avc(499, false, "b"), avc(539, false, "c")]);
		Assert.equals(1540, video.end);
		Assert.equals("3 1 1500 1 0 2 40", table(video.write(0).bytes, "stts"));

		// Nor before the first tag of a file
		setup();
		append([aacConfig(50, CONFIG), aac(50, "0"), avcConfig(20, "config"), avc(20, true, "[K"), avc(60, false, "a")]);
		Assert.equals("0-10 from 0 [Ka0", writeAll());
	}

	public function test_filesOfTimesThatGoBack():Void
	{
		// Other settings begin at a time before the last one
		append([aacConfig(0, CONFIG), aac(0, "a"), aac(500, "b"), aacConfig(100, OTHER_CONFIG), aac(100, "c")]);
		Assert.equals("0-500 from 0 a", writeNext().substr(0, 14));
		Assert.equals("500-500 from 500 c", writeNext());
		Assert.equals("null", writeNext());

		setup();
		append([avcConfig(0, "one"), avc(0, true, "[K"), avc(500, false, "a"), avcConfig(100, "two"), avc(100, true, "[L"), avc(600, false, "b")]);
		Assert.equals("0-500 from 0 [Ka, 500-600 from 500 [Lb", writeAll());

		// The largest time of all
		setup();
		append([aacConfig(0, CONFIG), aac(-1, "a"), aac(0x7FFFFFFE, "b"), aac(10, "c")]);
		Assert.equals("0-2147483646 from 0 abc", writeAll());
	}

	public function test_soundThatComesLate():Void
	{
		append([avcConfig(0, "config"), avc(0, true, "[K"), avc(2000, false, "a")]);
		Assert.equals("0-2000 from 0 [Ka", writeNext());
		// Its settings change where all pictures are in a file already
		var more = join([
			for (item in [aacConfig(0, CONFIG), aac(0, "0"), aacConfig(1000, OTHER_CONFIG), aac(1000, "1"), avc(2040, false, "b")])
				join([bytesOf([0, 0, 0, 0]), item])
		]);
		video.append(more, more.length);
		var file = video.writeNext();
		Assert.equals("0 2040 2040", [file.start, file.end, file.time].join(" "));
		Assert.isNull(video.writeNext());
	}

	public function test_nextFile():Void
	{
		append([
			script(0, ["first", 1]),
			avcConfig(700, "config"),
			avc(700, true, "[K"),
			avc(740, false, "a")
		]);
		Assert.equals(40, video.end);
		Assert.equals("0.7 71", points.join(", "));
		// Its times begin where the last file ended, and its data comes then too
		appendNext([
			script(0, ["second", 2]),
			avcConfig(50, "config"),
			avc(50, true, "[L"),
			script(60, ["third", 3]),
			avc(90, false, "b")
		]);
		Assert.equals(80, video.end);
		Assert.equals("40-80 [Lb", write(40));

		function next(time:Int):String
		{
			var item = video.getScript(time);
			return item == null ? "null" : item.time + " " + item.name + " " + item.value;
		}
		Assert.equals("null", next(-1));
		Assert.equals("0 first 1", next(0));
		Assert.equals("null", next(39));
		Assert.equals("40 second 2", next(40));
		Assert.equals("null", next(49));
		Assert.equals("50 third 3", next(1000));
		Assert.equals("null", next(1000));
	}

	public function test_scripts():Void
	{
		append([
			script(0, ["alone"]),
			// No AMF at all
			tag(18, 0, bytesOf([2, 0, 200, 65])),
			script(0, ["both", "x"])
		]);
		var item = video.getScript(0);
		Assert.equals("alone", item.name);
		Assert.isNull(item.value);
		item = video.getScript(0);
		Assert.equals("both", item.name);
		Assert.equals("x", item.value);
		Assert.isNull(video.getScript(0));
	}

	public function test_scriptsThatAskForMemory():Void
	{
		// An array of names that says it has 1048575 elements, and one with an element of that number, take 8 and 19 bytes
		var holes = bytesOf([8, 0, 0xF, 0xFF, 0xFF, 0, 0, 9]);
		var last = join([bytesOf([8, 0, 0, 0, 0, 0, 7]), text("1048575"), bytesOf([1, 1, 0, 0, 9])]);
		var name = join([bytesOf([2, 0, 1]), text("a")]);
		append([tag(18, 0, join([name, holes])), tag(18, 0, join([name, last]))]);
		for (i in 0...2)
		{
			var array:Array<Dynamic> = video.getScript(0).value;
			Assert.equals(0, array.length);
		}

		// As many as a tag has bytes, which are 17 here, for all of its arrays together
		var ten = bytesOf([8, 0, 0, 0, 10, 0, 0, 9]);
		appendNext([tag(18, 0, join([name, bytesOf([10, 0, 0, 0, 1]), ten]))]);
		Assert.equals(10, video.getScript(0).value[0].length);
		appendNext([tag(18, 0, join([name, bytesOf([10, 0, 0, 0, 3]), ten, ten, ten]))]);
		var arrays:Array<Dynamic> = video.getScript(0).value;
		Assert.equals("10 10 10", [for (array in arrays) array.length].join(" "));
		appendNext([tag(18, 0, join([name, bytesOf([10, 0, 0, 0, 2]), bytesOf([8, 0, 0, 0, 16, 0, 0, 9]), ten]))]);
		arrays = video.getScript(0).value;
		Assert.equals("16 0", [for (array in arrays) array.length].join(" "));

		// Arrays in arrays, some thousand times. The next tag is read as ever.
		appendNext([tag(18, 0, join([name].concat([for (i in 0...50000) bytesOf([10, 0, 0, 0, 1])]))), script(0, ["b", 1])]);
		Assert.equals("b", video.getScript(0).name);
	}

	public function test_scriptsInOtherEndian():Void
	{
		var endian = ByteArray.defaultEndian;
		ByteArray.defaultEndian = Endian.LITTLE_ENDIAN;
		append([tag(18, 0, join([bytesOf([2, 0, 1]), text("a"), bytesOf([0, 0x3F, 0xF0, 0, 0, 0, 0, 0, 0])]))]);
		ByteArray.defaultEndian = endian;
		var item = video.getScript(0);
		Assert.equals("a", item.name);
		Assert.equals(1, item.value);
	}

	public function test_actions():Void
	{
		var bytes = file([avcConfig(0, "config"), avc(0, true, "[K"), avc(40, false, "a")]);
		var middle = bytes.length - 17;
		video.append(bytes, middle);
		video.setAction(NetStreamAppendBytesAction.END_SEQUENCE);
		Assert.isTrue(video.isEnded);
		Assert.equals(0, video.end);
		// More bytes say that it did not end
		video.append(bytes.sub(middle, 17), 17);
		Assert.isFalse(video.isEnded);
		Assert.equals(40, video.end);

		// After a seek, bytes wait for an action
		video.setAction(NetStreamAppendBytesAction.END_SEQUENCE);
		video.clear();
		Assert.isFalse(video.isEnded);
		Assert.equals(0, video.end);
		video.ignore();
		// Also those that would go on where the last ones ended
		var next = join([bytesOf([0, 0, 0, 0]), avc(80, true, "[X")]);
		video.append(next, next.length);
		Assert.equals(0, video.end);
		video.append(bytes, bytes.length);
		Assert.equals("null", write(0));
		var tags = join([avc(400, true, "[L"), bytesOf([0, 0, 0, 0]), avc(440, false, "b")]);
		video.setAction(NetStreamAppendBytesAction.RESET_SEEK);
		video.append(tags, tags.length);
		Assert.equals("0-40 [Lb", write(0));
		Assert.equals("0 39, 0.4 0", points.join(", "));
	}

	// Bytes with two key frames, and what is called at the first one
	private function appendWithCall(call:Void->Void):Void
	{
		var isCalled = false;
		video = new AppendedVideo(function(time, position)
		{
			points.push(time + " " + position);
			if (isCalled) return;
			isCalled = true;
			call();
		});
		append([
			avcConfig(0, "config"),
			avc(0, true, "[K"),
			avc(40, false, "a"),
			avc(80, true, "[L"),
			avc(120, false, "b")
		]);
	}

	public function test_seekInSeekPoint():Void
	{
		// As NetStream.seek() and then appendBytesAction() do
		appendWithCall(function()
		{
			video.ignore();
			video.clear();
			video.setAction(NetStreamAppendBytesAction.RESET_BEGIN);
		});
		// Nothing of the bytes before is left
		Assert.equals(0, video.end);
		Assert.equals("null", write(0));

		append([avcConfig(500, "config"), avc(500, true, "[X"), avc(540, false, "c")]);
		Assert.equals(40, video.end);
		Assert.equals("0-40 [Xc", write(0));
	}

	public function test_actionInSeekPoint():Void
	{
		// It is for the bytes that follow, and those before keep their times
		appendWithCall(function() video.setAction(NetStreamAppendBytesAction.RESET_BEGIN));
		Assert.equals(120, video.end);

		append([avcConfig(500, "config"), avc(500, true, "[X"), avc(540, false, "c")]);
		Assert.equals(160, video.end);
		Assert.equals("0-160 [Ka[Lb[Xc", write(0));
	}

	public function test_appendInSeekPoint():Void
	{
		// Adobe's documentation of onSeekPoint: calls to appendBytes() from within it are ignored
		var more = join([bytesOf([0, 0, 0, 0]), avc(160, false, "c")]);
		appendWithCall(function() video.append(more, more.length));
		Assert.equals(120, video.end);
		Assert.equals(2, points.length);
		Assert.equals("0-120 [Ka[Lb", write(0));

		// The same bytes are taken once it is over
		video.append(more, more.length);
		Assert.equals(160, video.end);
	}

	public function test_errorInSeekPoint():Void
	{
		Assert.raises(function() appendWithCall(function() throw "mine"), String);
		// What follows is not taken for a call from within it
		var more = join([bytesOf([0, 0, 0, 0]), avc(160, false, "c")]);
		video.append(more, more.length);
		Assert.equals(160, video.end);
	}

	public function test_clear():Void
	{
		append([
			script(0, ["name", 1]),
			avcConfig(0, "config"),
			aacConfig(0, CONFIG),
			avc(0, true, "[K"),
			aac(5, "a")
		]);
		video.clear();
		Assert.isNull(video.getScript(1000));
		Assert.equals(0, video.getSize(true, -1));
		Assert.equals(0, video.getSize(false, -1));
		Assert.equals("null", write(0));
	}

	public function test_getNextTime():Void
	{
		Assert.equals(8, video.getNextTime(7));
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			aac(0, "0"),
			avc(10, true, "[K"),
			aac(30, "1"),
			avc(50, false, "a"),
			avc(60, false, "b"),
			aac(60, "2")
		]);
		for (item in [[-1, 0], [0, 10], [9, 10], [10, 30], [29, 30], [30, 50], [49, 50], [50, 60], [60, 61], [100, 101]])
			Assert.equals(item[1], video.getNextTime(item[0]), "after " + item[0]);
	}

	public function test_getSize():Void
	{
		append([
			aacConfig(0, CONFIG),
			avcConfig(0, "config"),
			avc(0, true, "123"),
			aac(0, "1234567"),
			avc(40, false, "1234"),
			avc(80, false, "12345"),
			aac(80, "1")
		]);
		for (item in [[-1, 12, 8], [0, 9, 1], [39, 9, 1], [40, 5, 1], [79, 5, 1], [80, 0, 0]])
		{
			Assert.equals(item[1], video.getSize(true, item[0]), "video after " + item[0]);
			Assert.equals(item[2], video.getSize(false, item[0]), "sound after " + item[0]);
		}
	}

	public function test_videoTables():Void
	{
		append([
			avcConfig(0, "config"),
			avc(0, true, "123", 80),
			avc(40, false, "1", -40),
			avc(80, false, "12", -40),
			avc(120, true, "1234", 0x7FFFFF),
			avc(200, false, "5", -0x800000)
		]);
		var bytes = video.write(0).bytes;
		// Durations and offsets, each as how often and how much
		Assert.equals("2 3 40 2 80", table(bytes, "stts"));
		Assert.equals("4 1 80 2 -40 1 8388607 1 -8388608", table(bytes, "ctts"));
		// The version is the first byte, and the first one has no numbers below 0
		Assert.equals(1, box(bytes, "moov/trak/mdia/minf/stbl/ctts").get(0));
		Assert.equals(0, box(bytes, "moov/trak/mdia/minf/stbl/stts").get(0));
		Assert.equals("2 1 4", table(bytes, "stss"));
		Assert.equals("0 5 3 1 2 4 1", table(bytes, "stsz"));
		Assert.equals("1 1 5 1", table(bytes, "stsc"));
		Assert.equals("config", box(sampleEntry(bytes, 78), "avcC").toString());

		// Where the samples are
		var position = int32(box(bytes, "moov/trak/mdia/minf/stbl/stco"), 8);
		Assert.equals("1231121234" + "5", bytes.getString(position, 11));
		Assert.equals(bytes.length, position + 11);

		// Nothing says how long a single one lasts
		setup();
		append([avcConfig(0, "config"), avc(0, true, "1")]);
		Assert.equals("1 1 40", table(video.write(0).bytes, "stts"));
		Assert.equals(0, box(video.write(0).bytes, "moov/trak/mdia/minf/stbl/ctts").get(0));

		// A file cannot say that time goes back
		setup();
		append([avcConfig(0, "config"), avc(0, true, "1"), avc(40, false, "2"), avc(20, false, "3")]);
		Assert.equals("2 1 40 2 0", table(video.write(0).bytes, "stts"));
	}

	// The boxes in the entry that says how the samples are compressed, after fields of a known size
	private function sampleEntry(bytes:Bytes, fields:Int):Bytes
	{
		var content = box(bytes, "moov/trak/mdia/minf/stbl/stsd");
		return content.sub(8 + 8 + fields, content.length - 16 - fields);
	}

	public function test_soundTables():Void
	{
		function rateOf(config:Bytes):Int
		{
			setup();
			append([aacConfig(0, config), aac(0, "123"), aac(23, "4567")]);
			var bytes = video.write(0).bytes;
			Assert.equals("1 2 1024", table(bytes, "stts"));
			Assert.equals("0 2 3 4", table(bytes, "stsz"));
			return int32(box(bytes, "moov/trak/mdia/mdhd"), 12);
		}

		// The rates of ISO/IEC 14496-3, by the number in the configuration
		var rates = [
			96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350
		];
		for (i in 0...rates.length)
			Assert.equals(rates[i], rateOf(bytesOf([0x10 | (i >> 1), (i & 1) << 7 | 0x10])));
		// Or written out, in 24 bits
		Assert.equals(37800, rateOf(bytesOf([0x17, 0x80 | (37800 >> 17), (37800 >> 9) & 0xFF, (37800 >> 1) & 0xFF, 0x10])));
		// More can follow a rate that has a number, and two numbers have no rate
		Assert.equals(44100, rateOf(bytesOf([0x12, 0x10, 0x56, 0xE5, 0])));
		Assert.equals(44100, rateOf(bytesOf([0x16, 0x90])));

		// A file without pictures lasts as long as its sound
		setup();
		append([aacConfig(0, CONFIG), aac(0, "1")]);
		Assert.equals(23, int32(box(video.write(0).bytes, "moov/mvhd"), 16));
	}

	private function tracks(bytes:Bytes):Array<Bytes>
	{
		var movie = box(bytes, "moov");
		var result = [];
		var position = 0;
		while (position < movie.length)
		{
			var size = int32(movie, position);
			if (movie.getString(position + 4, 4) == "trak") result.push(movie.sub(position + 8, size - 8));
			position += size;
		}
		return result;
	}

	public function test_tracks():Void
	{
		// 320 by 180 pixels, in blocks of 16
		var config = configOf([
			bitsOf(66, 8),
			bitsOf(0, 8),
			bitsOf(30, 8),
			ue(0),
			ue(0),
			ue(0),
			ue(2),
			ue(1),
			"0",
			ue(19),
			ue(11),
			"11",
			"1",
			ue(0),
			ue(0),
			ue(0),
			ue(6)
		].join(""));

		function make(sounds:Int):Bytes
		{
			setup();
			var tags = [tag(9, 0, join([bytesOf([0x17, 0, 0, 0, 0]), config])), aacConfig(0, CONFIG)];
			for (i in 0...3)
				tags.push(avc(i * 40, i == 0, "vid".substr(i)));
			for (i in 0...sounds)
				tags.push(aac(i * 23, "sound"));
			append(tags);
			return video.write(0).bytes;
		}

		var bytes = make(2);
		var parts = tracks(bytes);
		Assert.equals(2, parts.length);
		// 2 times 1024 samples are 46 milliseconds, and three pictures are 120
		Assert.equals(1000, int32(box(bytes, "moov/mvhd"), 12));
		Assert.equals(120, int32(box(bytes, "moov/mvhd"), 16));

		var expected:Array<Dynamic> = [
			{
				id: 1,
				time: 120,
				volume: 0,
				width: 320,
				height: 180,
				timescale: 1000,
				duration: 120,
				type: "vide",
				header: "vmhd",
				position: 0
			},
			{
				id: 2,
				time: 46,
				volume: 0x100,
				width: 0,
				height: 0,
				timescale: 44100,
				duration: 2048,
				type: "soun",
				header: "smhd",
				position: 6
			}
		];
		var data = bytes.length - box(bytes, "mdat").length;
		for (i in 0...2)
		{
			var track = box(parts[i], "tkhd");
			var media = box(parts[i], "mdia/mdhd");
			var actual:Dynamic = {
				id: int32(track, 12),
				time: int32(track, 20),
				volume: int32(track, 36) >> 16,
				width: int32(track, 76) >> 16,
				height: int32(track, 80) >> 16,
				timescale: int32(media, 12),
				duration: int32(media, 16),
				type: box(parts[i], "mdia/hdlr").getString(8, 4),
				header: box(parts[i], "mdia/minf").getString(4, 4),
				position: int32(box(parts[i], "mdia/minf/stbl/stco"), 8) - data
			};
			Assert.same(expected[i], actual);
			Assert.equals(3, int32(track, 0));
			Assert.equals(84, track.length);
			Assert.equals(24, media.length);
		}
		// The flags of the header for video are 1, and it has four numbers more
		Assert.equals("00000001" + "0000000000000000", box(parts[0], "mdia/minf/vmhd").toHex());
		Assert.equals("0000000000000000", box(parts[1], "mdia/minf/smhd").toHex());
		Assert.equals("vididdsoundsound", box(bytes, "mdat").toString());

		// Whatever lasts longer
		Assert.equals(232, int32(box(make(10), "moov/mvhd"), 16));

		// The configuration of the sound, in its descriptors: ISO/IEC 14496-1
		var entry = box(parts[1], "mdia/minf/stbl/stsd");
		var descriptors = box(entry.sub(8 + 8 + 28, entry.length - 44), "esds");
		Assert.equals("00000000" + "0319000000" + "041140150000000000000000000000" + "05021210" + "060102", descriptors.toHex());
		Assert.equals(2, int32(entry, 32) >> 16);
		Assert.equals(44100, (int32(entry, 40) >> 16) & 0xFFFF);
	}

	// The configuration of H.264 around a sequence parameter set given as bits, with the bytes that keep it apart from a start code
	private function configOf(bits:String):Bytes
	{
		bits += "1";
		while (bits.length % 8 != 0)
			bits += "0";
		var data = [0x67];
		for (i in 0...bits.length >> 3)
		{
			var value = 0;
			for (j in 0...8)
				value = value * 2 + (bits.charAt(i * 8 + j) == "1" ? 1 : 0);
			if (value <= 3 && data.length > 2 && data[data.length - 1] == 0 && data[data.length - 2] == 0) data.push(3);
			data.push(value);
		}
		// Its profile and level are in front too, where OpenFL does not read them
		return bytesOf([1, 0, 0, 0, 0xFF, 0xE1, data.length >> 8, data.length & 0xFF].concat(data));
	}

	private function bitsOf(value:Int, count:Int):String
	{
		return [for (i in 0...count) (value >> (count - 1 - i)) & 1].join("");
	}

	// Exp-Golomb codes
	private function ue(value:Int):String
	{
		var count = 0;
		while ((value + 1) >> (count + 1) > 0)
			count++;
		return bitsOf(0, count) + bitsOf(value + 1, count + 1);
	}

	private function se(value:Int):String
	{
		return ue(value > 0 ? value * 2 - 1 : -value * 2);
	}

	private function size(bits:Array<String>):String
	{
		var result = MP4Writer.getVideoSize(configOf(bits.join("")));
		return result.width + "x" + result.height;
	}

	public function test_getVideoSize():Void
	{
		var baseline = bitsOf(66, 8) + bitsOf(0, 8) + bitsOf(30, 8) + ue(0) + ue(0);
		// In blocks of 16 pixels; whether pictures are whole, and one flag more; no cropping
		var order = ue(0) + ue(2);
		var whole = "1" + "1";
		Assert.equals("320x192", size([baseline, order, ue(1), "0", ue(19), ue(11), whole, "0"]));
		Assert.equals("320x180", size([baseline, order, ue(1), "0", ue(19), ue(11), whole, "1", ue(0), ue(0), ue(0), ue(6)]));
		Assert.equals("308x178", size([baseline, order, ue(1), "0", ue(19), ue(11), whole, "1", ue(2), ue(4), ue(3), ue(4)]));
		Assert.equals("1920x1088", size([baseline, order, ue(4), "1", ue(119), ue(67), whole, "0"]));
		// Pictures of two fields: the rows and the cropping count twice
		var fields = "0" + "1" + "1";
		Assert.equals("1920x1080", size([baseline, order, ue(4), "0", ue(119), ue(33), fields, "1", ue(0), ue(0), ue(0), ue(2)]));

		// The other ways to say the order of pictures
		Assert.equals("320x192", size([baseline, ue(2), ue(1), "0", ue(19), ue(11), whole, "0"]));
		var cycle = ue(1) + "1" + se(-3) + se(200) + ue(3) + se(1) + se(-70000) + se(0);
		Assert.equals("320x192", size([baseline, cycle, ue(1), "0", ue(19), ue(11), whole, "0"]));

		Assert.equals("0x0", size([]));
		// One that is cut short goes on with zeros: a block in each of two fields
		var result = MP4Writer.getVideoSize(configOf(baseline).sub(0, 12));
		Assert.equals("16x32", result.width + "x" + result.height);
	}

	public function test_getVideoSizeOfHighProfiles():Void
	{
		function high(profile:Int, chroma:Int, matrix:String):String
			return bitsOf(profile, 8)
				+ bitsOf(0, 8)
				+ bitsOf(40, 8)
				+ ue(0)
				+ ue(chroma)
				+ (chroma == 3 ? "0" : "")
				+ ue(2)
				+ ue(2)
				+ "0"
				+ matrix
				+ ue(0);
		var rest = [ue(2), ue(1), "0", ue(19), ue(11), "1", "1", "1", ue(1), ue(2), ue(3), ue(4)];

		// What cropping counts in is one pixel or two, by how much colour there is
		for (profile in [100, 110, 122, 244, 44, 83, 86, 118, 128])
		{
			Assert.equals("314x178", size([high(profile, 1, "0")].concat(rest)), "profile " + profile);
			Assert.equals("314x185", size([high(profile, 2, "0")].concat(rest)), "profile " + profile);
			Assert.equals("317x185", size([high(profile, 3, "0")].concat(rest)), "profile " + profile);
			Assert.equals("317x185", size([high(profile, 0, "0")].concat(rest)), "profile " + profile);
		}
		var fields = [ue(2), ue(1), "0", ue(19), ue(5), "0", "0", "1", "1", ue(1), ue(2), ue(3), ue(4)];
		Assert.equals("314x164", size([high(100, 1, "0")].concat(fields)));
		Assert.equals("314x178", size([high(100, 2, "0")].concat(fields)));

		// Lists of 16 and of 64 numbers, of which some are there and some end early
		function numbers(count:Int):String
			return "1" + [for (i in 0...count) se(i % 2 == 0 ? 3 : -2)].join("");
		// 8 and -8 are 0, which ends a list
		var short = "1" + se(-8);
		var later = "1" + se(5) + se(-13);
		Assert.equals("314x178", size([high(100, 1, "1" + numbers(16) + "0" + short + later + "0" + numbers(16) + numbers(64) + "0")].concat(rest)));
		Assert.equals("317x185", size([
			high(244, 3, "1" + "000000" + numbers(64) + short + "0" + later + "0" + numbers(64))].concat(rest)));
		// Past 255 the numbers begin again
		var turns = "1" + [for (i in 0...16) se(100)].join("");
		Assert.equals("314x178", size([high(100, 1, "1" + turns + "0000000")].concat(rest)));
	}

	public function test_getVideoSizeOfBrokenSet():Void
	{
		var baseline = bitsOf(66, 8) + bitsOf(0, 8) + bitsOf(30, 8) + ue(0) + ue(0);
		var whole = "1" + "1";
		function sizeOf(columns:Int, rows:Int):String
			return size([baseline, ue(0), ue(2), ue(1), "0", ue(columns - 1), ue(rows - 1), whole, "0"]);

		// An MP4 file has 16 bits for each number
		Assert.equals("65520x65520", sizeOf(4095, 4095));
		Assert.equals("0x0", sizeOf(4096, 1));
		Assert.equals("0x0", sizeOf(1, 4096));

		// Cropping that takes all there is, or more
		function crop(right:Int, bottom:Int):String
			return size([baseline, ue(0), ue(2), ue(1), "0", ue(0), ue(0), whole, "1", ue(0), ue(right), ue(0), ue(bottom)]);
		Assert.equals("2x2", crop(7, 7));
		Assert.equals("0x0", crop(8, 7));
		Assert.equals("0x0", crop(7, 8));
		Assert.equals("0x0", crop(9, 0));

		// The order of pictures repeats after 255 of them at most
		function cycle(count:Int, numbers:Int):String
			return size([baseline, ue(1), "1", se(0), se(0), ue(count), [for (i in 0...numbers) se(1)].join(""), ue(1), "0", ue(19), ue(11), whole, "0"]);
		Assert.equals("320x192", cycle(255, 255));
		Assert.equals("0x0", cycle(256, 256));
		Assert.equals("0x0", cycle(1 << 29, 1));
	}

	public function test_brokenConfigurations():Void
	{
		// They make a file all the same, which is for the platform to refuse
		var baseline = bitsOf(66, 8) + bitsOf(0, 8) + bitsOf(30, 8) + ue(0) + ue(0);
		var config = configOf(baseline + ue(0) + ue(2) + ue(1) + "0" + ue(0) + ue(0) + "11" + "1" + ue(0) + ue(9) + ue(0) + ue(9));
		append([tag(9, 0, join([bytesOf([0x17, 0, 0, 0, 0]), config])), avc(0, true, "[K")]);
		Assert.equals("0-0 [K", write(0));

		// A rate of 0 that is written out
		setup();
		append([aacConfig(0, bytesOf([0x17, 0x80, 0, 0, 0x10])), aac(0, "1")]);
		var bytes = video.write(0).bytes;
		Assert.equals(44100, int32(box(bytes, "moov/trak/mdia/mdhd"), 12));
		Assert.equals(23, int32(box(bytes, "moov/mvhd"), 16));
	}

	public function test_getVideoSizeWithZeros():Void
	{
		// Bytes of zero in the set are followed by a 3 that is none of its bits
		var threes = 0;
		for (number in [0, 1, 3, 7, 15])
		{
			var bits = bitsOf(66, 8) + bitsOf(0, 8) + bitsOf(0, 8) + ue(number) + ue(0) + ue(1) + "0" + se(1 << 26) + se(-(1 << 26)) + ue(0) + ue(1)
				+ "0" + ue(19) + ue(11) + "11" + "0";
			var config = configOf(bits);
			for (i in 11...config.length - 1)
				if (config.get(i) == 0 && config.get(i + 1) == 3) threes++;
			Assert.equals("320x192", size([bits]));
		}
		Assert.isTrue(threes > 5, "only " + threes);
	}
}
#end

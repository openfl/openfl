package openfl.net._internal;

#if !flash
import haxe.io.Bytes;

/**
	Takes the bytes of an FLV file in pieces of any size, and gives its tags
	as they become whole.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@SuppressWarnings("checkstyle:FieldDocComment")
class FLVReader
{
	public static inline var AUDIO:Int = 8;
	public static inline var SCRIPT:Int = 18;
	public static inline var VIDEO:Int = 9;

	private static inline var HEADER_SIZE:Int = 9;
	// Headers of other versions may be larger, but not without a limit, as nothing plays before all of it is there
	private static inline var MAX_HEADER_SIZE:Int = 1024;
	// Before each tag is the size of the one before
	private static inline var PREVIOUS_SIZE:Int = 4;
	private static inline var TAG_HEADER_SIZE:Int = 11;

	// What the header of the file says that there is, or both when there was none
	public var hasAudio(default, null):Bool = true;
	public var hasVideo(default, null):Bool = true;

	// Called with the type of a tag, its time in milliseconds, its data and where it began
	public var onTag:Int->Int->Bytes->Int->Void;

	private var __isBroken:Bool;
	private var __needsHeader:Bool;
	private var __pending:Bytes;
	private var __position:Int;
	private var __skipped:Int;

	public function new(onTag:Int->Int->Bytes->Int->Void)
	{
		this.onTag = onTag;
		reset(true);
	}

	public function add(bytes:Bytes, length:Int):Void
	{
		// What is no FLV file stays none, whatever follows
		if (__isBroken) return;

		var kept = __pending.length;
		var data = Bytes.alloc(kept + length);
		data.blit(0, __pending, 0, kept);
		data.blit(kept, bytes, 0, length);

		var position = 0;

		if (__needsHeader)
		{
			if (data.length >= 3 && data.getString(0, 3) != "FLV")
			{
				__isBroken = true;
				__pending = Bytes.alloc(0);
				return;
			}

			var headerSize = data.length >= HEADER_SIZE ? __getInt32(data, 5) : HEADER_SIZE;
			if (headerSize < HEADER_SIZE || headerSize > MAX_HEADER_SIZE)
			{
				__isBroken = true;
				__pending = Bytes.alloc(0);
				return;
			}

			if (data.length < headerSize)
			{
				__pending = data;
				return;
			}

			hasAudio = data.get(4) & 4 != 0;
			hasVideo = data.get(4) & 1 != 0;
			__needsHeader = false;
			__skipped = PREVIOUS_SIZE;
			position = headerSize;
		}

		while (data.length - position >= __skipped + TAG_HEADER_SIZE)
		{
			var start = position + __skipped;
			var size = __getInt24(data, start + 1);
			var end = start + TAG_HEADER_SIZE + size;
			if (end > data.length) break;

			var time = __getInt24(data, start + 4) | (data.get(start + 7) << 24);
			// The upper bits of the type say whether the tag is encrypted
			onTag(data.get(start) & 0x1F, time, data.sub(start + TAG_HEADER_SIZE, size), __position + start);
			__skipped = PREVIOUS_SIZE;
			position = end;
		}

		__pending = data.sub(position, data.length - position);
		__position += position;
	}

	// Expects a new file, or a tag of the same one from another place
	public function reset(needsHeader:Bool):Void
	{
		__isBroken = false;
		__needsHeader = needsHeader;
		__pending = Bytes.alloc(0);
		__position = 0;
		__skipped = 0;
	}

	private static function __getInt24(data:Bytes, position:Int):Int
	{
		return (data.get(position) << 16) | (data.get(position + 1) << 8) | data.get(position + 2);
	}

	private static function __getInt32(data:Bytes, position:Int):Int
	{
		return (data.get(position) << 24) | __getInt24(data, position + 1);
	}
}
#end

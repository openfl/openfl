package openfl.utils._internal;

/**
	A string as RegExp reads it: a run of Unicode code points, as Flash
	Player's engine reads a string converted to UTF-8. Positions are code
	point indexes, which is what Flash Player gives as `index`, `lastIndex`
	and the result of `search()`. A lone surrogate reads as U+FFFD, and the
	strings taken from the subject hold U+FFFD in its place, as in Flash.
**/
@:noCompletion class RegExpSubject
{
	/**
		Whether the target's strings are UTF-8 bytes, as Neko's are, and not
		UTF-16.
	**/
	@:noCompletion private static var __isUtf8:Bool = "\u{1F600}".length == 4;

	/**
		The code points, and -1 after the last, which is no character, so that
		one past the end can be read as any other.
	**/
	public var chars(default, null):Array<Int>;
	public var length(default, null):Int;
	public var text(default, null):String;

	// The code unit index of each code point and of the end, or null when they are the same
	@:noCompletion private var __units:Array<Int>;
	// The text with each lone surrogate as U+FFFD
	@:noCompletion private var __clean:String;
	@:noCompletion private var __utf8:Array<Int>;

	public function new(text:String)
	{
		this.text = text;
		var chars = [];
		var units:Array<Int> = null;
		var clean:StringBuf = null;
		var count = text.length;
		var i = 0;
		if (__isUtf8)
		{
			while (i < count)
			{
				var start = i;
				var c = __decodeUtf8(text, i, count);
				i += __utf8Width;
				if (units == null && __utf8Width > 1)
				{
					units = [for (j in 0...chars.length) j];
				}
				if (units != null) units.push(start);
				chars.push(c);
			}
		}
		else
		{
			while (i < count)
			{
				var start = i;
				var c = StringTools.fastCodeAt(text, i++);
				if (c >= 0xD800 && c <= 0xDFFF)
				{
					// Past the end this is no surrogate
					var next = StringTools.fastCodeAt(text, i);
					if (c <= 0xDBFF && next >= 0xDC00 && next <= 0xDFFF)
					{
						c = ((c - 0xD800) << 10) + (next - 0xDC00) + 0x10000;
						i++;
						if (units == null)
						{
							units = [for (j in 0...chars.length) j];
						}
					}
					else
					{
						if (clean == null)
						{
							clean = new StringBuf();
							clean.addSub(text, 0, start);
						}
						clean.addChar(0xFFFD);
						if (units != null) units.push(start);
						chars.push(0xFFFD);
						continue;
					}
				}
				if (units != null) units.push(start);
				if (clean != null) clean.addSub(text, start, i - start);
				chars.push(c);
			}
		}
		if (units != null) units.push(count);
		length = chars.length;
		chars.push(-1);
		this.chars = chars;
		__units = units;
		__clean = clean == null ? text : clean.toString();
	}

	/**
		The text from code point `start` to code point `end`, or an empty
		string when `start` is past the end of the text.
	**/
	public function substring(start:Int, end:Int):String
	{
		if (start >= length) return "";
		if (__units == null) return __clean.substring(start, end);
		return __clean.substring(__units[start], __units[end]);
	}

	/**
		The number of UTF-8 bytes before code point `index`, which Flash
		Player gives a replacement function as the index of a match.
	**/
	public function utf8Offset(index:Int):Int
	{
		if (__utf8 == null)
		{
			var offsets = [0];
			var total = 0;
			for (i in 0...length)
			{
				total += RegExpProgram.unitCount(chars[i]);
				offsets.push(total);
			}
			__utf8 = offsets;
		}
		return __utf8[index];
	}

	@:noCompletion private static var __utf8Width:Int = 1;

	/**
		The code point at byte `i`, whose width goes to `__utf8Width`. A byte
		that starts no character reads as itself, as in the strings that Flash
		Player's `ByteArray.readUTFBytes()` makes of such bytes.
	**/
	@:noCompletion private static function __decodeUtf8(text:String, i:Int, count:Int):Int
	{
		var c = StringTools.fastCodeAt(text, i);
		__utf8Width = 1;
		var extra = c < 0xC2 ? 0 : c < 0xE0 ? 1 : c < 0xF0 ? 2 : 3;
		if (extra == 0 || i + extra >= count) return c;
		var value = c & (0x3F >> extra);
		for (j in 1...extra + 1)
		{
			var next = StringTools.fastCodeAt(text, i + j);
			if (next & 0xC0 != 0x80) return c;
			value = (value << 6) | (next & 0x3F);
		}
		__utf8Width = extra + 1;
		return value;
	}
}

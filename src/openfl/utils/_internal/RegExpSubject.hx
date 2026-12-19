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
		How many code units the target's strings use for U+1F600: 2 for
		UTF-16, 4 for UTF-8 (Neko), 1 for code points.
	**/
	@:noCompletion private static var __unitsPerAstral:Int = "\u{1F600}".length;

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
		if (__unitsPerAstral == 4)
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
					var next = i < count ? StringTools.fastCodeAt(text, i) : 0;
					if (c <= 0xDBFF && next >= 0xDC00 && next <= 0xDFFF && __unitsPerAstral == 2)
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
		this.chars = chars;
		length = chars.length;
		__units = units;
		__clean = clean == null ? text : clean.toString();
	}

	/**
		The text from code point `start` to code point `end`.
	**/
	public function substring(start:Int, end:Int):String
	{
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
			for (c in chars)
			{
				total += c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
				offsets.push(total);
			}
			__utf8 = offsets;
		}
		return __utf8[index];
	}

	@:noCompletion private static var __utf8Width:Int = 1;

	@:noCompletion private static function __decodeUtf8(text:String, i:Int, count:Int):Int
	{
		var c = StringTools.fastCodeAt(text, i);
		__utf8Width = 1;
		if (c < 0x80) return c;
		var extra = c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : c >= 0xC0 ? 1 : 0;
		if (extra == 0 || i + extra >= count) return 0xFFFD;
		var value = c & (0x3F >> extra);
		for (j in 1...extra + 1)
		{
			var next = StringTools.fastCodeAt(text, i + j);
			if (next & 0xC0 != 0x80) return 0xFFFD;
			value = (value << 6) | (next & 0x3F);
		}
		__utf8Width = extra + 1;
		return value;
	}
}

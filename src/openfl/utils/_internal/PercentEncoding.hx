package openfl.utils._internal;

import haxe.io.Bytes;
import haxe.io.BytesBuffer;

/**
	Text as `escapeMultiByte()` and `unescapeMultiByte()` of ActionScript 3.0
	write and read it.
**/
@:noCompletion class PercentEncoding
{
	// Flash escapes `-`, `.` and `_` too
	public static function escape(value:String, keepsMarks:Bool = false):String
	{
		// Flash Player turns null into the text "null"
		var bytes = Bytes.ofString(value == null ? "null" : value);
		var result = new StringBuf();
		for (i in 0...bytes.length)
		{
			var code = bytes.get(i);
			// and takes the text to end at a zero
			if (code == 0) break;
			if ((code >= "0".code && code <= "9".code) || (code >= "A".code && code <= "Z".code) || (code >= "a".code && code <= "z".code)
				|| (keepsMarks && (code == "-".code || code == ".".code || code == "_".code)))
			{
				result.addChar(code);
			}
			else
			{
				result.add("%" + StringTools.hex(code, 2));
			}
		}
		return result.toString();
	}

	public static function unescape(value:String):String
	{
		var bytes = Bytes.ofString(value == null ? "null" : value);
		var length = bytes.length;
		var result = new BytesBuffer();
		var i = 0;
		while (i < length)
		{
			var code = bytes.get(i++);
			if (code == 0) break;
			if (code == "%".code)
			{
				// a character that is no digit is left out with what is before it
				var high = i < length ? __digit(bytes.get(i++)) : -1;
				if (high == -1) continue;
				var low = i < length ? __digit(bytes.get(i++)) : -1;
				if (low == -1) continue;
				code = high << 4 | low;
				if (code == 0)
				{
					// it ends the bytes that are written with a percent sign up to the next one that is not
					while (i < length && bytes.get(i) == "%".code)
					{
						i += 3;
					}
					continue;
				}
			}
			result.addByte(code);
		}
		return __decode(result.getBytes());
	}

	// a byte that is not part of a character in UTF-8 is a character itself
	@:noCompletion private static function __decode(bytes:Bytes):String
	{
		var result = new BytesBuffer();
		var i = 0;
		while (i < bytes.length)
		{
			var code = bytes.get(i);
			var length = __sequenceLength(bytes, i);
			if (length == 0)
			{
				result.addByte(0xC0 | code >> 6);
				result.addByte(0x80 | (code & 0x3F));
				i++;
			}
			else
			{
				result.addBytes(bytes, i, length);
				i += length;
			}
		}
		return result.getBytes().toString();
	}

	@:noCompletion private static function __digit(code:Int):Int
	{
		if (code >= "0".code && code <= "9".code) return code - "0".code;
		if (code >= "A".code && code <= "F".code) return code - "A".code + 10;
		if (code >= "a".code && code <= "f".code) return code - "a".code + 10;
		return -1;
	}

	// 0 when no character starts there
	@:noCompletion private static function __sequenceLength(bytes:Bytes, start:Int):Int
	{
		var code = bytes.get(start);
		if (code < 0x80) return 1;

		// C0 and C1, and what is above F4, start no character
		var length = code >= 0xC2 && code <= 0xDF ? 2 : code >= 0xE0 && code <= 0xEF ? 3 : code >= 0xF0 && code <= 0xF4 ? 4 : 0;
		if (start + length > bytes.length) return 0;
		for (i in 1...length)
		{
			if (bytes.get(start + i) & 0xC0 != 0x80) return 0;
		}

		// longer than the character needs, or above the last character
		var second = length > 2 ? bytes.get(start + 1) : 0;
		if ((code == 0xE0 && second < 0xA0) || (code == 0xF0 && second < 0x90) || (code == 0xF4 && second > 0x8F)) return 0;
		return length;
	}
}

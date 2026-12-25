package openfl.globalization._internal;

#if !flash
// openfl.globalization has a StringTools of its own
import StringTools;

/**
	Reads and writes strings by Unicode code point, on the targets whose
	strings are UTF-16 and on Neko, whose strings are UTF-8 bytes.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class CodePoints
{
	/**
		Gives the code points of a text. An `offsets` array gets the place in
		the string where each of them starts, and the string's length last.
	**/
	public static function split(text:String, offsets:Array<Int> = null):Array<Int>
	{
		var codes:Array<Int> = [];
		var i = 0;
		while (i < text.length)
		{
			if (offsets != null) offsets.push(i);
			var code = StringTools.fastCodeAt(text, i++);
			#if neko
			if (code >= 0xC0)
			{
				var more = code >= 0xF0 ? 3 : code >= 0xE0 ? 2 : 1;
				code &= 0x3F >> more;
				while (more-- > 0 && i < text.length)
				{
					code = (code << 6) | (StringTools.fastCodeAt(text, i++) & 0x3F);
				}
			}
			#else
			if (code >= 0xD800 && code < 0xDC00 && i < text.length)
			{
				var low = StringTools.fastCodeAt(text, i);
				if (low >= 0xDC00 && low < 0xE000)
				{
					code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00);
					i++;
				}
			}
			#end
			codes.push(code);
		}
		if (offsets != null) offsets.push(text.length);
		return codes;
	}

	/**
		Writes one code point as a string.
	**/
	public static function toString(code:Int):String
	{
		#if neko
		if (code < 0x80) return String.fromCharCode(code);
		if (code < 0x800) return String.fromCharCode(0xC0 | (code >> 6)) + String.fromCharCode(0x80 | (code & 0x3F));
		if (code < 0x10000)
		{
			return String.fromCharCode(0xE0 | (code >> 12))
				+ String.fromCharCode(0x80 | ((code >> 6) & 0x3F))
				+ String.fromCharCode(0x80 | (code & 0x3F));
		}
		return String.fromCharCode(0xF0 | (code >> 18))
			+ String.fromCharCode(0x80 | ((code >> 12) & 0x3F))
			+ String.fromCharCode(0x80 | ((code >> 6) & 0x3F))
			+ String.fromCharCode(0x80 | (code & 0x3F));
		#elseif hl
		// a string of HashLink cannot have half of a pair
		return String.fromCharCode(code >= 0xD800 && code < 0xE000 ? 0xFFFD : code);
		#else
		if (code < 0x10000) return String.fromCharCode(code);
		return String.fromCharCode(0xD800 + ((code - 0x10000) >> 10)) + String.fromCharCode(0xDC00 + ((code - 0x10000) & 0x3FF));
		#end
	}

	/**
		The length that Flash gives a text, in UTF-16 code units.
	**/
	public static function lengthOf(text:String):Int
	{
		#if neko
		var length = 0;
		for (code in split(text))
		{
			length += code < 0x10000 ? 1 : 2;
		}
		return length;
		#else
		return text.length;
		#end
	}
}
#end

package openfl.utils._internal;

#if !flash
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import openfl.globalization._internal.CodePoints;
#if sys
import sys.io.Process;
#end

/**
	Reads and writes text in the character sets of `readMultiByte()` and
	`writeMultiByte()`, as AIR does on Windows.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.utils._internal.CharacterSetData)
@:noCompletion class CharacterSet
{
	@:noCompletion private static inline var DIGITS:String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
	@:noCompletion private static inline var QUESTION_MARK:Int = 0x3F;
	@:noCompletion private static inline var REPLACEMENT:Int = 0xFFFD;

	// The names of the sets of Unicode, whose places are after those of CharacterSetData.
	// AIR does not know "utf8", but programs for other targets use it.
	@:noCompletion private static var UNICODE_NAMES:Array<String> = [
		"utf-8 utf8 unicode-1-1-utf-8 unicode-2-0-utf-8 x-unicode-2-0-utf-8",
		"unicode csunicode iso-10646-ucs-2 utf-16 utf-16le",
		"unicodefffe utf-16be"
	];

	@:noCompletion private static var __places:Map<String, Int>;
	@:noCompletion private static var __sets:Array<CharacterSet> = [];
	@:noCompletion private static var __systemName:String;

	// The character of each byte, or -1 for the first of two bytes
	@:noCompletion private var __characters:Array<Int>;
	// The character of each two bytes from 0x8000 on, or 0
	@:noCompletion private var __pairs:Array<Int>;
	// What is read for two bytes that are no character
	@:noCompletion private var __missing:Int;
	// The one or two bytes of each character, only filled once something is written
	@:noCompletion private var __bytes:Map<Int, Int>;
	@:noCompletion private var __place:Int;

	/**
		Reads a text. As in Flash, it ends at the first zero.
	**/
	public static function decode(bytes:Bytes, start:Int, length:Int, charSet:String):String
	{
		var place = __find(charSet);

		#if js
		if (place == -1)
		{
			// a browser knows some that are not in the tables
			try
			{
				var text = new js.html.TextDecoder(charSet).decode(bytes.getData().slice(start, start + length));
				var end = text.indexOf("\x00");
				return end == -1 ? text : text.substr(0, end);
			}
			catch (e:Dynamic) {}
		}
		#end

		if (place == -1) place = __getSystemPlace();

		return switch (place - CharacterSetData.NAMES.length)
		{
			case 0: __decodeUTF8(bytes, start, start + length);
			case 1: __decodeUTF16(bytes, start, start + (length & ~1), 0);
			case 2: __decodeUTF16(bytes, start, start + (length & ~1), 1);
			default: __get(place).__decode(bytes, start, start + length);
		}
	}

	/**
		Writes a text. As in Flash, it ends at the first zero.
	**/
	public static function encode(text:String, charSet:String):Bytes
	{
		var place = __find(charSet);
		if (place == -1) place = __getSystemPlace();

		var output = new BytesBuffer();
		var unicode = place - CharacterSetData.NAMES.length;
		var set = unicode < 0 ? __get(place) : null;

		for (code in CodePoints.split(text))
		{
			if (code == 0) break;

			if (set != null)
			{
				set.__encode(output, code);
			}
			else if (unicode == 0)
			{
				__encodeUTF8(output, code);
			}
			else if (code < 0x10000)
			{
				__encodeUnit(output, code, unicode == 2);
			}
			else
			{
				__encodeUnit(output, 0xD800 + ((code - 0x10000) >> 10), unicode == 2);
				__encodeUnit(output, 0xDC00 + ((code - 0x10000) & 0x3FF), unicode == 2);
			}
		}

		return output.getBytes();
	}

	/**
		Reads a text of UTF-16 up to its end, zeros too, as `ByteArray.toString()`
		does.
	**/
	public static function decodeUTF16(bytes:Bytes, start:Int, end:Int, bigEndian:Bool):String
	{
		return __decodeUTF16(bytes, start, end - ((end - start) & 1), bigEndian ? 1 : 0, true);
	}

	/**
		Leaves out the mark at the start of a text that says what it is written in
		(U+FEFF), as Flash does.
	**/
	public static function withoutMark(text:String):String
	{
		// strings are UTF-8 bytes on Neko
		if (StringTools.fastCodeAt(text, 0) != #if neko 0xEF #else 0xFEFF #end) return text;
		return StringTools.startsWith(text, "\uFEFF") ? text.substr("\uFEFF".length) : text;
	}

	/**
		How many of the bytes AIR takes as read. It leaves the last one if there is
		half a character of UTF-16.
	**/
	public static function getReadLength(length:Int, charSet:String):Int
	{
		return __find(charSet) > CharacterSetData.NAMES.length ? length & ~1 : length;
	}

	/**
		The name of the character set that the system uses for text, which also
		stands for the names that are not known.
	**/
	public static function getSystemName():String
	{
		if (__systemName == null)
		{
			__systemName = "utf-8";

			#if sys
			if (Sys.systemName() == "Windows")
			{
				// The code page of programs that do not use Unicode, by the names Windows has for them
				__systemName = __getCodePageName(__getCodePage());
			}
			#end
		}

		return __systemName;
	}

	#if sys
	@:noCompletion private static function __getCodePage():String
	{
		try
		{
			var process = new Process("reg", ["query", "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Nls\\CodePage", "/v", "ACP"]);
			var output = process.stdout.readAll().toString();
			process.close();

			var pattern = ~/REG_SZ\s+(\d+)/;
			if (pattern.match(output)) return pattern.matched(1);
		}
		catch (e:Dynamic) {}

		return "65001";
	}

	@:noCompletion private static function __getCodePageName(codePage:String):String
	{
		return switch (codePage)
		{
			case "932": "shift_jis";
			case "936": "gb2312";
			case "949": "ks_c_5601-1987";
			case "950": "big5";
			case "65001": "utf-8";
			default: "windows-" + codePage;
		}
	}
	#end

	@:noCompletion private static function __getSystemPlace():Int
	{
		var place = __find(getSystemName());
		return place == -1 ? CharacterSetData.NAMES.length : place;
	}

	@:noCompletion private static function __find(charSet:String):Int
	{
		if (__places == null)
		{
			var places = new Map<String, Int>();
			var place = 0;
			for (names in CharacterSetData.NAMES.concat(UNICODE_NAMES))
			{
				for (name in names.split(" "))
				{
					places.set(name, place);
				}
				place++;
			}
			// only once it is whole, as another thread may look for a name too
			__places = places;
		}

		var place = __places.get(charSet.toLowerCase());
		return place == null ? -1 : place;
	}

	@:noCompletion private static function __get(place:Int):CharacterSet
	{
		if (__sets[place] == null) __sets[place] = new CharacterSet(place);
		return __sets[place];
	}

	@:noCompletion private function new(place:Int)
	{
		__place = place;
		__characters = [for (i in 0...128) i];
		__missing = QUESTION_MARK;

		var singles = CharacterSetData.SINGLES[place];
		if (singles == "")
		{
			// US-ASCII, whose bytes have seven bits
			for (i in 0...128)
			{
				__characters.push(i);
			}
			return;
		}

		for (character in __unpack(singles))
		{
			__characters.push(character == 0 ? -1 : character);
		}

		if (__characters.indexOf(-1) != -1)
		{
			__pairs = [for (i in 0...0x8000) 0];
			__readPairs(CharacterSetData.NAMES[place].split(" ")[0]);
		}
	}

	@:noCompletion private function __readPairs(name:String):Void
	{
		if (name == "shift_jis" || name == "euc-jp") __missing = 0x30FB;

		#if js
		// The browser has the tables. A line for each two bytes keeps them apart, whatever it makes of them.
		var input = new BytesBuffer();
		var places = [];
		for (first in 0x80...0x100)
		{
			if (__characters[first] != -1) continue;
			for (second in 0x40...0xFF)
			{
				places.push((first << 8 | second) - 0x8000);
				input.addByte(first);
				input.addByte(second);
				input.addByte("\n".code);
			}
		}
		var lines = new js.html.TextDecoder(name).decode(input.getBytes().getData()).split("\n");
		for (i in 0...places.length)
		{
			var codes = CodePoints.split(lines[i]);
			if (codes.length == 1 && codes[0] != REPLACEMENT) __pairs[places[i]] = codes[0];
		}
		#else
		switch (name)
		{
			case "shift_jis":
				__fillPairs(CharacterSetData.SHIFT_JIS, [0x40, 0x7E, 0x80, 0xFC]);
			case "gb2312":
				__fillPairs(CharacterSetData.GB2312, [0x40, 0x7E, 0x80, 0xFE]);
			case "ks_c_5601-1987":
				__fillPairs(CharacterSetData.KS_C_5601, [0x41, 0x5A, 0x61, 0x7A, 0x81, 0xFE]);
			case "big5":
				__fillPairs(CharacterSetData.BIG5, [0x40, 0x7E, 0xA1, 0xFE]);
			case "euc-jp":
				__fillFromShiftJIS();
			default:
				__fillFromKorean();
		}
		#end
	}

	#if !js
	@:noCompletion private function __fillPairs(texts:Array<String>, seconds:Array<Int>):Void
	{
		var characters = __unpack(texts.join(""));
		var next = 0;
		for (first in 0x80...0x100)
		{
			if (__characters[first] != -1) continue;
			var i = 0;
			while (i < seconds.length)
			{
				for (second in seconds[i]...seconds[i + 1] + 1)
				{
					__pairs[(first << 8 | second) - 0x8000] = characters[next++];
				}
				i += 2;
			}
		}
	}

	// Both have the characters of JIS X 0208, in rows and columns of 94, at other places
	@:noCompletion private function __fillFromShiftJIS():Void
	{
		var other = __get(__find("shift_jis")).__pairs;
		for (row in 0...84)
		{
			for (column in 0...94)
			{
				var first = (row >> 1) + (row < 62 ? 0x81 : 0xC1);
				var second = row & 1 == 1 ? column + 0x9F : column + (column < 63 ? 0x40 : 0x41);
				__pairs[(row + 0xA1 << 8 | column + 0xA1) - 0x8000] = other[(first << 8 | second) - 0x8000];
			}
		}

		// katakana of half the width
		for (i in 0...63)
		{
			__pairs[0x8EA1 - 0x8000 + i] = 0xFF61 + i;
		}

		var changes = CodePoints.split(CharacterSetData.EUC_JP_CHANGES);
		var i = 0;
		while (i < changes.length)
		{
			var place = Std.parseInt("0x" + [for (k in 0...4) String.fromCharCode(changes[i + k])].join(""));
			__pairs[place - 0x8000] = changes[i + 4] == "!".code ? 0 : changes[i + 4];
			i += 5;
		}
	}

	// ks_c_5601-1987 has more characters, where euc-kr has none
	@:noCompletion private function __fillFromKorean():Void
	{
		var other = __get(__find("ks_c_5601-1987")).__pairs;
		for (first in 0xA1...0xFF)
		{
			if (__characters[first] != -1 || first == 0xC9) continue;
			for (second in 0xA1...0xFF)
			{
				var place = (first << 8 | second) - 0x8000;
				__pairs[place] = other[place];
			}
		}
	}
	#end

	// Gives the characters of a text of CharacterSetData, with 0 for a place that has none
	@:noCompletion private static function __unpack(text:String):Array<Int>
	{
		var result = [];
		var number = 0;
		var none = false;
		for (code in CodePoints.split(text))
		{
			if (code == "!".code)
			{
				none = true;
			}
			else if (code >= "0".code && code <= "9".code)
			{
				number = number * 10 + code - "0".code;
			}
			else if (code == ";".code)
			{
				for (i in 0...number)
				{
					result.push(none ? 0 : result[result.length - 1] + 1);
				}
				number = 0;
				none = false;
			}
			else
			{
				result.push(code);
			}
		}
		return result;
	}

	@:noCompletion private function __decode(bytes:Bytes, start:Int, end:Int):String
	{
		var result = new StringBuf();
		while (start < end)
		{
			var first = bytes.get(start++);
			var code = __characters[first];
			if (code == -1)
			{
				code = 0;
				if (start < end && bytes.get(start) != 0) code = __pairs[(first << 8 | bytes.get(start++)) - 0x8000];
				if (code == 0) code = __missing;
			}
			if (code == 0) break;
			__add(result, code);
		}
		return result.toString();
	}

	@:noCompletion private function __encode(output:BytesBuffer, code:Int):Void
	{
		if (__bytes == null) __bytes = __getBytes();

		var value = __bytes.get(code);
		if (value == null)
		{
			output.addByte(QUESTION_MARK);
			// Windows has two UTF-16 code units there
			if (code >= 0x10000) output.addByte(QUESTION_MARK);
			return;
		}

		if (value > 0xFF) output.addByte(value >> 8);
		output.addByte(value & 0xFF);
	}

	@:noCompletion private function __getBytes():Map<Int, Int>
	{
		var result = new Map<Int, Int>();
		for (i in 0...256)
		{
			if (__characters[i] != -1 && !result.exists(__characters[i])) result.set(__characters[i], i);
		}

		if (__pairs != null)
		{
			var name = CharacterSetData.NAMES[__place].split(" ")[0];

			// Where a character has several places the first one is written, but some places are only read.
			// The 0 of a place without a character is there already, as the first byte.
			for (rarely in [false, true])
			{
				for (i in 0...__pairs.length)
				{
					var code = __pairs[i];
					if (!result.exists(code) && __isRare(name, i + 0x8000) == rarely) result.set(code, i + 0x8000);
				}
			}
		}

		for (fallback in CharacterSetData.FALLBACKS)
		{
			var colon = fallback.indexOf(":");
			if (fallback.substr(0, colon).indexOf(DIGITS.charAt(__place)) == -1) continue;

			var codes = CodePoints.split(fallback.substr(colon + 1));
			var i = 0;
			while (i < codes.length)
			{
				var value = result.get(codes[i + 1]);
				if (value != null) result.set(codes[i], value);
				i += 2;
			}
		}
		return result;
	}

	@:noCompletion private static function __isRare(name:String, value:Int):Bool
	{
		return switch (name)
		{
			// what NEC chose of the characters that IBM added, which are also at their own places
			case "shift_jis": value >= 0xED40 && value <= 0xEEFC;
			case "big5": value < 0xA100 || (value >= 0xA2A4 && value <= 0xA2A7) || value == 0xA2CC || value == 0xA2CE;
			default: false;
		}
	}

	@:noCompletion private static function __decodeUTF16(bytes:Bytes, start:Int, end:Int, high:Int, whole:Bool = false):String
	{
		var result = new StringBuf();
		while (start < end)
		{
			var code = bytes.get(start + 1 - high) << 8 | bytes.get(start + high);
			start += 2;
			if (code == 0 && !whole) break;

			if (code >= 0xD800 && code < 0xDC00 && start < end)
			{
				var low = bytes.get(start + 1 - high) << 8 | bytes.get(start + high);
				if (low >= 0xDC00 && low < 0xE000)
				{
					code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00);
					start += 2;
				}
			}
			__add(result, code);
		}
		return result.toString();
	}

	@:noCompletion private static function __encodeUnit(output:BytesBuffer, unit:Int, bigEndian:Bool):Void
	{
		output.addByte(bigEndian ? unit >> 8 : unit & 0xFF);
		output.addByte(bigEndian ? unit & 0xFF : unit >> 8);
	}

	@:noCompletion private static function __decodeUTF8(bytes:Bytes, start:Int, end:Int):String
	{
		// The target reads a text without faults faster
		var i = start;
		while (i < end && bytes.get(i) != 0)
		{
			var length = __getSequenceLength(bytes, i, end);
			if (length <= 0) break;
			i += length;
		}
		if (i == end || bytes.get(i) == 0) return bytes.getString(start, i - start);

		var result = new StringBuf();
		result.add(bytes.getString(start, i - start));
		while (i < end)
		{
			var code = bytes.get(i);
			if (code == 0) break;

			var length = __getSequenceLength(bytes, i, end);
			if (length > 1)
			{
				code &= 0x7F >> length;
				for (k in 1...length)
				{
					code = code << 6 | (bytes.get(i + k) & 0x3F);
				}
			}
			__add(result, length > 0 ? code : REPLACEMENT);
			i += length > 0 ? length : -length;
		}
		return result.toString();
	}

	// How many bytes the character takes, or less than 0 for that many bytes that stand for one damaged character
	@:noCompletion private static function __getSequenceLength(bytes:Bytes, start:Int, end:Int):Int
	{
		var first = bytes.get(start);
		if (first < 0x80) return 1;
		if (first < 0xC2 || first > 0xF4) return -1;

		var length = first < 0xE0 ? 2 : first < 0xF0 ? 3 : 4;
		for (i in 1...length)
		{
			if (start + i >= end || bytes.get(start + i) & 0xC0 != 0x80) return -i;

			// longer than the character needs, half of a pair of UTF-16, or above the last character
			var next = bytes.get(start + i);
			if (i == 1 && ((first == 0xE0 && next < 0xA0) || (first == 0xED && next > 0x9F) || (first == 0xF0 && next < 0x90) || (first == 0xF4 && next > 0x8F)))
			{
				return -2;
			}
		}
		return length;
	}

	@:noCompletion private static function __encodeUTF8(output:BytesBuffer, code:Int):Void
	{
		if (code >= 0xD800 && code < 0xE000) code = REPLACEMENT;

		if (code < 0x80)
		{
			output.addByte(code);
		}
		else if (code < 0x800)
		{
			output.addByte(0xC0 | code >> 6);
			output.addByte(0x80 | (code & 0x3F));
		}
		else
		{
			if (code < 0x10000)
			{
				output.addByte(0xE0 | code >> 12);
			}
			else
			{
				output.addByte(0xF0 | code >> 18);
				output.addByte(0x80 | (code >> 12 & 0x3F));
			}
			output.addByte(0x80 | (code >> 6 & 0x3F));
			output.addByte(0x80 | (code & 0x3F));
		}
	}

	@:noCompletion private static function __add(result:StringBuf, code:Int):Void
	{
		#if neko
		result.add(CodePoints.toString(code));
		#elseif hl
		// a string of HashLink cannot have half of a pair
		result.addChar(code >= 0xD800 && code < 0xE000 ? REPLACEMENT : code);
		#else
		if (code < 0x10000)
		{
			result.addChar(code);
		}
		else
		{
			result.addChar(0xD800 + ((code - 0x10000) >> 10));
			result.addChar(0xDC00 + ((code - 0x10000) & 0x3FF));
		}
		#end
	}
}
#end

package;

import openfl.utils.RegExp;
import openfl.utils._internal.RegExpSubject;
import utest.Assert;
import utest.Test;

/**
	Every case of RegExpCorpus against AIR 32's answer: the result of
	`String.match()`, of a global `String.replace()` with `"[$&]"` and of
	`String.split()`. On Flash the cases call Flash Player's own String
	methods. A case whose strings hold a lone surrogate runs only where
	strings are UTF-16.
**/
class RegExpCorpusTest extends Test
{
	public function test_corpus()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var count = 0;
		for (line in RegExpCorpus.lines)
		{
			var fields = fieldsOf(line);
			var source = decode(fields[0]);
			var flags = decode(fields[1]);
			var subject = decode(fields[2]);
			if (source == null || subject == null) continue;
			var re = new RegExp(source, flags);
			Assert.equals(fields[3], showResult(match(subject, re)), line);
			var all = new RegExp(source, flags.indexOf("g") >= 0 ? flags : flags + "g");
			Assert.equals(fields[4], showString(replace(subject, all, "[$&]")), line);
			Assert.equals(fields[5], showArray(split(subject, re)), line);
			count++;
		}
		Assert.isTrue(count > 1000);
	}

	/**
		The fields of a line: separated by spaces outside quotes.
	**/
	private static function fieldsOf(line:String):Array<String>
	{
		var fields = [];
		var start = 0;
		var quoted = false;
		for (i in 0...line.length)
		{
			var c = StringTools.fastCodeAt(line, i);
			if (c == "\"".code) quoted = !quoted;
			if (c == " ".code && !quoted)
			{
				fields.push(line.substring(start, i));
				start = i + 1;
			}
		}
		fields.push(line.substring(start));
		return fields;
	}

	/**
		The string a quoted field stands for, or null when it holds a lone
		surrogate and the target's strings cannot.
	**/
	private static function decode(field:String):String
	{
		var units = [];
		var i = 1;
		while (i < field.length - 1)
		{
			if (StringTools.fastCodeAt(field, i) == "\\".code)
			{
				units.push(Std.parseInt("0x" + field.substr(i + 2, 4)));
				i += 6;
			}
			else
			{
				units.push(StringTools.fastCodeAt(field, i));
				i++;
			}
		}
		var utf16 = "\u{1F600}".length == 2;
		var out = new StringBuf();
		var j = 0;
		while (j < units.length)
		{
			var unit = units[j];
			if (unit >= 0xD800 && unit <= 0xDBFF && j + 1 < units.length && units[j + 1] >= 0xDC00 && units[j + 1] <= 0xDFFF)
			{
				out.add(codePoint(((unit - 0xD800) << 10) + (units[j + 1] - 0xDC00) + 0x10000));
				j += 2;
				continue;
			}
			if (unit >= 0xD800 && unit <= 0xDFFF && !utf16) return null;
			out.add(codePoint(unit));
			j++;
		}
		return out.toString();
	}

	public static function codePoint(c:Int):String
	{
		if ("\u{1F600}".length == 4)
		{
			// Neko's strings are UTF-8 bytes, and fromCharCode makes one byte
			if (c < 0x80) return String.fromCharCode(c);
			var bytes = c < 0x800 ? [0xC0 | (c >> 6), 0x80 | (c & 0x3F)] : c < 0x10000 ? [0xE0 | (c >> 12), 0x80 | ((c >> 6) & 0x3F), 0x80 | (c & 0x3F)] : [
				0xF0 | (c >> 18), 0x80 | ((c >> 12) & 0x3F), 0x80 | ((c >> 6) & 0x3F), 0x80 | (c & 0x3F)];
			return [for (b in bytes) String.fromCharCode(b)].join("");
		}
		return String.fromCharCode(c);
	}

	/**
		A string as RegExpCorpus writes it.
	**/
	private static function showString(text:String):String
	{
		if (text == null) return "undefined";
		var out = new StringBuf();
		out.add("\"");
		var subject = new RegExpSubject(text);
		for (i in 0...subject.length)
		{
			var c = subject.chars[i];
			if (c > 0xFFFF)
			{
				out.add(escape(0xD800 + ((c - 0x10000) >> 10)));
				out.add(escape(0xDC00 + ((c - 0x10000) & 0x3FF)));
			}
			else if (c < 32 || c > 126 || c == "\"".code || c == "\\".code)
			{
				out.add(escape(c));
			}
			else
			{
				out.addChar(c);
			}
		}
		out.add("\"");
		return out.toString();
	}

	private static function escape(unit:Int):String
	{
		return "\\u" + StringTools.hex(unit, 4).toLowerCase();
	}

	private static function showArray(values:Array<String>):String
	{
		return "[" + [for (value in values) showString(value)].join(",") + "]";
	}

	private static function showResult(result:Dynamic):String
	{
		if (result == null) return "null";
		#if flash
		var values:Array<String> = [];
		var array:Array<Dynamic> = result;
		for (i in 0...array.length)
		{
			values.push(array[i]);
		}
		var out = showArray(values);
		if (Reflect.hasField(result, "index")) out += "@" + result.index;
		return out;
		#else
		var match:openfl.utils.RegExpMatch = result;
		var out = showArray(match.groups);
		if (match.index >= 0) out += "@" + match.index;
		return out;
		#end
	}

	private static function match(subject:String, re:RegExp):Dynamic
	{
		#if flash
		var text:Dynamic = subject;
		return text.match(re);
		#else
		return re.match(subject);
		#end
	}

	private static function replace(subject:String, re:RegExp, replacement:String):String
	{
		#if flash
		var text:Dynamic = subject;
		return text.replace(re, replacement);
		#else
		return re.replace(subject, replacement);
		#end
	}

	private static function split(subject:String, re:RegExp):Array<String>
	{
		#if flash
		var text:Dynamic = subject;
		return text.split(re);
		#else
		return re.split(subject);
		#end
	}
}

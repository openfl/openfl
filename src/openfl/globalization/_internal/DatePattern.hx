package openfl.globalization._internal;

#if (!flash && !(js && html5))
// openfl.globalization has a StringTools of its own
import StringTools;
import openfl.globalization.LastOperationStatus;

/**
	A pattern such as `d MMMM yyyy 'at' HH:mm`, which says how a date is
	written.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class DatePattern
{
	/**
		The longest text that a pattern can have, and that it can write.
	**/
	public static inline var MAX_LENGTH:Int = 255;

	/**
		The letters that stand for a part of a date, and how often each can be
		repeated.
	**/
	private static var DATE_LETTERS:String = "G1y5M5d2E5Q4w2D3F1W1";

	/**
		The letters that stand for a part of a time, or for a time zone.
	**/
	private static var TIME_LETTERS:String = "a1K2h2H2k2m2s2S5z4Z4v4";

	/**
		The letters of the parts that Flash does not write on Windows.
	**/
	private static inline var UNSUPPORTED:String = "QwDFWSzZv";

	/**
		The pattern as Flash gives it back, with nothing repeated too often and
		the last quote closed.
	**/
	public var text(default, null):String;

	/**
		Whether Flash can write all of it, some of it in another way, or none.
	**/
	public var status(default, null):LastOperationStatus;

	/**
		The letters of each part, or the text between two parts.
	**/
	private var __parts:Array<String>;

	private var __isText:Array<Bool>;
	private var __hasDate:Bool;

	public function new(pattern:String)
	{
		text = "";
		status = NO_ERROR;
		__parts = [];
		__isText = [];
		__hasDate = false;
		if (CodePoints.lengthOf(pattern) > MAX_LENGTH)
		{
			status = PATTERN_SYNTAX_ERROR;
			return;
		}
		var i = 0;
		while (i < pattern.length)
		{
			var char = pattern.charAt(i);
			var start = i++;
			if (char == "'")
			{
				i = __readQuote(pattern, i);
			}
			else if (!__isLetter(StringTools.fastCodeAt(char, 0)))
			{
				__addText(char);
				text += char;
			}
			else
			{
				while (pattern.charAt(i) == char) i++;
				__addPart(char, i - start);
			}
			if (status == PATTERN_SYNTAX_ERROR) return;
		}
	}

	private static function __isLetter(code:Int):Bool
	{
		return (code >= "A".code && code <= "Z".code) || (code >= "a".code && code <= "z".code);
	}

	/**
		Reads what follows a quote, up to the place where it returns.
	**/
	private function __readQuote(pattern:String, start:Int):Int
	{
		if (pattern.charAt(start) == "'")
		{
			__addText("'");
			text += "''";
			return start + 1;
		}
		var i = start;
		var quoted = "";
		while (i < pattern.length)
		{
			var char = pattern.charAt(i++);
			if (char != "'")
			{
				quoted += char;
			}
			else if (pattern.charAt(i) == "'")
			{
				quoted += char;
				i++;
			}
			else
			{
				__addText(quoted);
				text += pattern.substring(start - 1, i);
				return i;
			}
		}
		// Flash adds the quote that is missing, and a quote at the end so becomes a pair
		__addText(quoted == "" ? "'" : quoted);
		text += pattern.substring(start - 1) + "'";
		__setStatus(USING_FALLBACK_WARNING);
		return i;
	}

	private function __addText(value:String):Void
	{
		__parts.push(value);
		__isText.push(true);
	}

	private function __addPart(letter:String, length:Int):Void
	{
		var isDate = DATE_LETTERS.indexOf(letter) >= 0;
		var letters = isDate ? DATE_LETTERS : TIME_LETTERS;
		var place = letters.indexOf(letter);
		if (place < 0)
		{
			status = PATTERN_SYNTAX_ERROR;
			return;
		}
		if (isDate) __hasDate = true;
		var longest = Std.parseInt(letters.charAt(place + 1));
		if (length > longest)
		{
			// five of them are the narrow name, which is not what was asked for
			length = letter == "M" || letter == "E" ? 4 : longest;
			__setStatus(USING_FALLBACK_WARNING);
		}
		if (letter == "K" || letter == "k" || (letter == "y" && length == 1)) __setStatus(USING_FALLBACK_WARNING);
		var part = StringTools.rpad("", letter, length);
		text += part;
		if (UNSUPPORTED.indexOf(letter) >= 0)
		{
			__setStatus(UNSUPPORTED_ERROR);
			// a part of a date that is left out does not come between a month and its day
			if (isDate) part = "";
		}
		__parts.push(part);
		__isText.push(part == "");
	}

	private function __setStatus(value:LastOperationStatus):Void
	{
		if (status != UNSUPPORTED_ERROR) status = value;
	}

	/**
		Writes a date, or gives `null` if the locale's calendar does not have
		it.
	**/
	public function format(date:Date, utc:Bool, locale:DateText):String
	{
		var fields = new DateFields(date, utc);
		var day = new DateCalendar(locale.calendar, fields.year, fields.month + 1, fields.day);
		if (__hasDate && !(fields.valid && day.valid)) return null;
		var result = "";
		// where the last part of the time ended, or -1 after a part of the date
		var end = 0;
		for (i in 0...__parts.length)
		{
			if (__isText[i])
			{
				result += __parts[i];
				// what a part of a date that is left out has here
				if (__parts[i] == "") end = -1;
				continue;
			}
			var written = __formatPart(i, fields, day, locale);
			var isTime = TIME_LETTERS.indexOf(__parts[i].charAt(0)) >= 0;
			// without a word for the time of the day, Windows leaves out the text before it too
			if (__parts[i] == "a" && written == "" && end >= 0) result = result.substr(0, end);
			result += written;
			if (!isTime) end = -1;
			else if (end < 0 || written != "") end = result.length;
		}
		return result;
	}

	private function __formatPart(index:Int, fields:DateFields, day:DateCalendar, locale:DateText):String
	{
		var part = __parts[index];
		var length = part.length;
		return switch (part.charAt(0))
		{
			case "G": locale.era;
			case "y": length == 2 ? __pad(day.year % 100, 2) : Std.string(day.year);
			case "M": length < 3 ? __pad(day.month, length) : locale.getMonthName(day.month, length == 3, __isBesideDay(index));
			case "d": __pad(day.day, length);
			case "E": locale.getWeekdayName(fields.weekday, length < 4);
			case "a": locale.meridiems[fields.hours < 12 ? 0 : 1];
			case "h", "K": __pad(fields.hours % 12 == 0 ? 12 : fields.hours % 12, length);
			case "H", "k": __pad(fields.hours, length);
			case "m": __pad(fields.minutes, length);
			case "s": __pad(fields.seconds, length);
			default: "";
		}
	}

	private static function __pad(value:Int, length:Int):String
	{
		return StringTools.lpad(Std.string(value), "0", length);
	}

	/**
		Whether the part before a month is the day, or the one after it and any
		other months.
	**/
	private function __isBesideDay(index:Int):Bool
	{
		var i = index - 1;
		while (i >= 0 && __isText[i]) i--;
		if (i >= 0 && __parts[i].charAt(0) == "d") return true;
		i = index + 1;
		while (i < __parts.length && (__isText[i] || __parts[i].charAt(0) == "M")) i++;
		return i < __parts.length && __parts[i].charAt(0) == "d";
	}
}
#end

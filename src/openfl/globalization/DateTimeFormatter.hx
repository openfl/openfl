package openfl.globalization;

#if !flash
import openfl.Vector;
#if !(js && html5)
import openfl.globalization._internal.CodePoints;
import openfl.globalization._internal.DateData;
import openfl.globalization._internal.DatePattern;
import openfl.globalization._internal.DateText;
import openfl.globalization._internal.LocaleChoice;
import openfl.globalization._internal.LocaleData;
#elseif haxe4
import haxe.EnumTools.EnumValueTools;
import js.lib.intl.DateTimeFormat;
// openfl.globalization has a StringTools of its own
import StringTools;
#end

#if !(js && html5)
/**
	The DateTimeFormatter class writes dates and times as the people of a locale
	write them, or by a pattern of your own.

	OpenFL has data for the locales that Adobe AIR knows on Windows, and writes
	what AIR writes there. In a web browser the browser's own data is used, and
	the result for a locale can differ a little.

	In some locales Flash uses another calendar than the Gregorian one: the
	Buddhist one in Thailand, that of Umm al-Qura in Saudi Arabia, and the
	Persian one in Iran and Afghanistan. `getMonthNames()` gives the names of
	the Gregorian months in all of them.

	@see `openfl.globalization.DateTimeStyle`
	@see `openfl.globalization.LocaleID`
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:final class DateTimeFormatter
{
	/**
		The name of the locale whose conventions this formatter uses.

		It can be another one than `requestedLocaleIDName`, if there is no data
		for that one.
	**/
	public var actualLocaleIDName(get, never):String;

	/**
		Tells how the last call to this formatter went.
	**/
	public var lastOperationStatus(default, null):LastOperationStatus;

	/**
		The name of the locale that was given to the constructor.
	**/
	public var requestedLocaleIDName(get, never):String;

	@:noCompletion private var __dateStyle:DateTimeStyle;
	@:noCompletion private var __locale:LocaleChoice;
	@:noCompletion private var __pattern:DatePattern;
	@:noCompletion private var __requestedLocaleIDName:String;
	@:noCompletion private var __text:DateText;
	@:noCompletion private var __timeStyle:DateTimeStyle;

	/**
		The pattern that writes the date, if it is not the one to show.
	**/
	@:noCompletion private var __writtenPattern:DatePattern;

	/**
		Creates a formatter for a locale.

		`lastOperationStatus` is `USING_FALLBACK_WARNING` or
		`USING_DEFAULT_WARNING` if another locale is used in place of the one
		asked for. It is `USING_FALLBACK_WARNING` too if one of the styles is
		`MEDIUM`, which is written as `LONG` is.

		@param requestedLocaleIDName The name of a locale, such as `"en-US"`, or
			`LocaleID.DEFAULT` for the user's own. `null`, for which Flash
			throws an error, stands for `"en-US"`.
		@param dateStyle How long the date is.
		@param timeStyle How long the time is. If one of the styles is `CUSTOM`,
			for which Flash throws an error, both are `LONG` until
			`setDateTimePattern()` is called.
	**/
	public function new(requestedLocaleIDName:String, dateStyle:DateTimeStyle = LONG, timeStyle:DateTimeStyle = LONG)
	{
		__locale = new LocaleChoice(requestedLocaleIDName != null ? requestedLocaleIDName : LocaleData.FALLBACK);
		__requestedLocaleIDName = requestedLocaleIDName != null ? __locale.requestedName : null;
		if (dateStyle == CUSTOM || timeStyle == CUSTOM)
		{
			dateStyle = LONG;
			timeStyle = LONG;
		}
		__text = DateData.getDateText(__locale.actualName);
		setDateTimeStyles(dateStyle, timeStyle);
		if (lastOperationStatus == NO_ERROR) lastOperationStatus = __locale.status;
	}

	/**
		Writes a date in the time zone of the computer.

		@param dateTime A date from the year 1601 to the year 30827.
		@return The text, or an empty string if the date is another one, with
			`lastOperationStatus` set to `ILLEGAL_ARGUMENT_ERROR`. If the text
			has more than 255 characters, it is an empty string and
			`BUFFER_OVERFLOW_ERROR`.
		@throws TypeError If the date is `null`.
	**/
	public function format(dateTime:Date):String
	{
		return __format(dateTime, false);
	}

	/**
		Writes a date in universal time (UTC).

		@param dateTime A date from the year 1601 to the year 30827.
		@return The text, as from `format()`.
		@throws TypeError If the date is `null`.
	**/
	public function formatUTC(dateTime:Date):String
	{
		return __format(dateTime, true);
	}

	@:noCompletion private function __format(dateTime:Date, utc:Bool):String
	{
		LocaleChoice.checkNonNull(dateTime, "dateTime");
		var result = __writtenPattern.format(dateTime, utc, __text);
		if (result == null)
		{
			lastOperationStatus = ILLEGAL_ARGUMENT_ERROR;
			return "";
		}
		if (CodePoints.lengthOf(result) > DatePattern.MAX_LENGTH)
		{
			lastOperationStatus = BUFFER_OVERFLOW_ERROR;
			return "";
		}
		lastOperationStatus = NO_ERROR;
		return result;
	}

	/**
		Gives the names of all locales that this class has data for.
	**/
	public static function getAvailableLocaleIDNames():Vector<String>
	{
		return Vector.ofArray(LocaleData.getNames());
	}

	/**
		Gives the style of the date, which is `CUSTOM` after
		`setDateTimePattern()`.
	**/
	public function getDateStyle():DateTimeStyle
	{
		lastOperationStatus = NO_ERROR;
		return __dateStyle;
	}

	/**
		Gives the pattern in use.
	**/
	public function getDateTimePattern():String
	{
		lastOperationStatus = NO_ERROR;
		return __pattern.text;
	}

	/**
		Gives the day that a week starts with in this locale, where 0 is Sunday.
	**/
	public function getFirstWeekday():Int
	{
		lastOperationStatus = NO_ERROR;
		return __text.firstWeekday;
	}

	/**
		Gives the names of the twelve months.

		@param nameStyle How long the names are. The two abbreviations are the
			same.
		@param context `FORMAT` for the names as they are in a date, beside the
			number of a day. Many languages have another form of them there.
	**/
	public function getMonthNames(nameStyle:DateTimeNameStyle = FULL, context:DateTimeNameContext = STANDALONE):Vector<String>
	{
		lastOperationStatus = NO_ERROR;
		return Vector.ofArray((nameStyle != FULL ? __text.shortMonths : context == FORMAT ? __text.monthsInDate : __text.months).copy());
	}

	/**
		Gives the style of the time, which is `CUSTOM` after
		`setDateTimePattern()`.
	**/
	public function getTimeStyle():DateTimeStyle
	{
		lastOperationStatus = NO_ERROR;
		return __timeStyle;
	}

	/**
		Gives the names of the days of the week, starting with Sunday.

		@param nameStyle How long the names are.
		@param context It makes no difference.
	**/
	public function getWeekdayNames(nameStyle:DateTimeNameStyle = FULL, context:DateTimeNameContext = STANDALONE):Vector<String>
	{
		lastOperationStatus = NO_ERROR;
		return Vector.ofArray(switch (nameStyle)
		{
			case LONG_ABBREVIATION: __text.shortWeekdays.copy();
			case SHORT_ABBREVIATION: __text.narrowWeekdays.copy();
			default: __text.weekdays.copy();
		});
	}

	/**
		Sets the pattern to write dates with. Each letter stands for a part of
		the date, and the number of letters says how it is written:

		| Letter | Part |
		| --- | --- |
		| `G` | the era |
		| `y` | the year, and with `yy` its last two digits |
		| `M` | the month: `M` or `MM` for its number, `MMM` for its short name, `MMMM` for its name |
		| `d` | the day of the month |
		| `E` | the day of the week: `EEE` for its short name, `EEEE` for its name |
		| `a` | the word for the time before noon, or after it |
		| `h` | the hour from 1 to 12 |
		| `H` | the hour from 0 to 23 |
		| `m`, `s` | the minute and the second |

		`K` is written as `h` is, and `k` as `H` is. The letters `Q`, `w`, `D`,
		`F`, `W`, `S`, `z`, `Z` and `v` are left out, and `lastOperationStatus`
		is `UNSUPPORTED_ERROR` then. Text goes between single quotes, and two
		quotes stand for one. All other characters stand for themselves.

		`lastOperationStatus` is `PATTERN_SYNTAX_ERROR` if the pattern has
		another letter or is longer than 255 characters. The pattern stays as it
		was then. For `null` it is the same here, and Flash throws an error.
	**/
	public function setDateTimePattern(pattern:String):Void
	{
		if (pattern == null)
		{
			lastOperationStatus = PATTERN_SYNTAX_ERROR;
			return;
		}
		var parsed = new DatePattern(pattern);
		lastOperationStatus = parsed.status;
		if (parsed.status == PATTERN_SYNTAX_ERROR) return;
		__dateStyle = CUSTOM;
		__timeStyle = CUSTOM;
		__pattern = parsed;
		__writtenPattern = parsed;
	}

	/**
		Sets the styles to write dates and times with.

		`lastOperationStatus` is `ILLEGAL_ARGUMENT_ERROR` if one of them is
		`CUSTOM`, and nothing changes. It is `USING_FALLBACK_WARNING` if one of
		them is `MEDIUM`, which is written as `LONG` is.
	**/
	public function setDateTimeStyles(dateStyle:DateTimeStyle = LONG, timeStyle:DateTimeStyle = LONG):Void
	{
		if (dateStyle == CUSTOM || timeStyle == CUSTOM)
		{
			lastOperationStatus = ILLEGAL_ARGUMENT_ERROR;
			return;
		}
		__dateStyle = dateStyle;
		__timeStyle = timeStyle;
		__pattern = __joinPatterns(__pick(dateStyle, __text.longDate, __text.shortDate), __pick(timeStyle, __text.longTime, __text.shortTime));
		__writtenPattern = __joinPatterns(__pick(dateStyle, __text.writtenLongDate, __text.writtenShortDate),
			__pick(timeStyle, __text.longTime, __text.writtenShortTime));
		lastOperationStatus = dateStyle == MEDIUM || timeStyle == MEDIUM ? USING_FALLBACK_WARNING : NO_ERROR;
	}

	@:noCompletion private static function __pick(style:DateTimeStyle, long:String, short:String):String
	{
		return style == NONE ? "" : style == SHORT ? short : long;
	}

	@:noCompletion private static function __joinPatterns(date:String, time:String):DatePattern
	{
		return new DatePattern(date == "" || time == "" ? date + time : date + " " + time);
	}

	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __locale.actualName;
	}

	@:noCompletion private function get_requestedLocaleIDName():String
	{
		return __requestedLocaleIDName;
	}
}
#elseif haxe4
@:final class DateTimeFormatter
{
	public static function getAvailableLocaleIDNames():Vector<String>
	{
		// there doesn't seem to be a way to get this in JS?
		return new Vector<String>();
	}

	public function new(requestedLocaleIDName:String, dateStyle:DateTimeStyle = LONG, timeStyle:DateTimeStyle = LONG)
	{
		this.__requestedLocaleIDName = requestedLocaleIDName;
		this._normalizedRequestedLocaleIDName = @:privateAccess LocaleID.normalizeRequestedLocaleIDName(requestedLocaleIDName);

		this.setDateTimeStyles(dateStyle, timeStyle);
		this.__actualLocaleIDName = this.intlDateTimeFormat.resolvedOptions().locale;
		this.lastOperationStatus = NO_ERROR;
	}

	private var intlDateTimeFormat:DateTimeFormat;
	private var intlDateTimeFormatUTC:DateTimeFormat;
	private var dateStyle:DateTimeStyle;
	private var timeStyle:DateTimeStyle;
	private var dateTimePattern:String;

	public function getDateStyle():DateTimeStyle
	{
		this.lastOperationStatus = NO_ERROR;
		return this.dateStyle;
	}

	public function getTimeStyle():DateTimeStyle
	{
		this.lastOperationStatus = NO_ERROR;
		return this.timeStyle;
	}

	public function getDateTimePattern():String
	{
		this.lastOperationStatus = NO_ERROR;
		return this.dateTimePattern;
	}

	public function getFirstWeekday():Int
	{
		// there doesn't seem to be a way to get this in JS?
		this.lastOperationStatus = PLATFORM_API_FAILED;
		return 0;
	}

	public var actualLocaleIDName(get, never):String;
	public var requestedLocaleIDName(get, never):String;

	@:noCompletion private var __actualLocaleIDName:String;
	@:noCompletion private var __requestedLocaleIDName:String;
	private var _normalizedRequestedLocaleIDName:String;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(DateTimeFormatter.prototype, {
			"actualLocaleIDName": {
				get: untyped js.Syntax.code("function () { return this.get_actualLocaleIDName (); }")
			},
			"requestedLocaleIDName": {
				get: untyped js.Syntax.code("function () { return this.get_requestedLocaleIDName (); }")
			}
		});
	}
	#end

	// Getters, as on the other targets: a script that is compiled for one of them calls these by name
	@:noCompletion private function get_actualLocaleIDName():String
	{
		return __actualLocaleIDName;
	}

	@:noCompletion private function get_requestedLocaleIDName():String
	{
		return __requestedLocaleIDName;
	}

	public var lastOperationStatus(default, null):LastOperationStatus;

	public function format(date:Date):String
	{
		var jsDate = js.lib.Date.fromHaxeDate(date);
		if (this.dateStyle == CUSTOM || this.timeStyle == CUSTOM)
		{
			var result = this.formatPatternJS(jsDate, false);
			this.lastOperationStatus = NO_ERROR;
			return result;
		}
		else
		{
			try
			{
				var result = this.intlDateTimeFormat.format(jsDate);
				this.lastOperationStatus = NO_ERROR;
				return result;
			}
			catch (e:Dynamic)
			{
				this.lastOperationStatus = ERROR_CODE_UNKNOWN;
				return null;
			}
		}
	}

	public function formatUTC(date:Date):String
	{
		var jsDate = js.lib.Date.fromHaxeDate(date);
		if (this.dateTimePattern != null)
		{
			var result = this.formatPatternJS(jsDate, true);
			this.lastOperationStatus = NO_ERROR;
			return result;
		}
		else
		{
			try
			{
				var result = this.intlDateTimeFormatUTC.format(jsDate);
				this.lastOperationStatus = NO_ERROR;
				return result;
			}
			catch (e:Dynamic)
			{
				this.lastOperationStatus = ERROR_CODE_UNKNOWN;
				return null;
			}
		}
	}

	private function formatPatternJS(date:js.lib.Date, utc:Bool):String
	{
		var result = "";
		var tokens = DateTimeFormatTokenizer.tokenize(this.dateTimePattern);
		var timeZone = utc ? "UTC" : js.Syntax.code("undefined");
		for (token in tokens)
		{
			result += switch (token)
			{
				case Invalid(_): "";
				case Text(text): text;
				case Era(length): // G
					getDateFormatPart("era", switch (length)
					{
						case 5: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {era: "narrow", timeZone: timeZone})).formatToParts(date);
						case 4: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {era: "long", timeZone: timeZone})).formatToParts(date);
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {era: "short", timeZone: timeZone})).formatToParts(date);
					});
				case Year(length): // y
					switch (length)
					{
						case 1: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {year: "numeric", timeZone: timeZone})).formatToParts(date)[0].value;
						case 2: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {year: "2-digit", timeZone: timeZone})).formatToParts(date)[0].value;
						default: StringTools.lpad((new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {year: "numeric", timeZone: timeZone})).formatToParts(date)[0].value,
								"0", Std.int(Math.min(4, length)));
					}
				case Month(length): // M
					getDateFormatPart("month", switch (length)
					{
						case 1: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {month: "numeric", timeZone: timeZone})).formatToParts(date);
						case 2: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {month: "2-digit", timeZone: timeZone})).formatToParts(date);
						case 3: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {month: "short", timeZone: timeZone})).formatToParts(date);
						case 4: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {month: "long", timeZone: timeZone})).formatToParts(date);
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {month: "narrow", timeZone: timeZone})).formatToParts(date);
					});
				case Date(length): // d
					getDateFormatPart("day", switch (length)
					{
						case 1: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {day: "numeric", timeZone: timeZone})).formatToParts(date);
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {day: "2-digit", timeZone: timeZone})).formatToParts(date);
					});
				case Weekday(length): // E
					getDateFormatPart("weekday", switch (length)
					{
						case 5: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {weekday: "narrow", timeZone: timeZone})).formatToParts(date);
						case 4: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {weekday: "long", timeZone: timeZone})).formatToParts(date);
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {weekday: "short", timeZone: timeZone})).formatToParts(date);
					});
				case Quarter(_): // Q
					""; // not supported by Intl.DateTimeFormat
				case WeekOfYear(_): // w
					""; // not supported by Intl.DateTimeFormat
				case DayOfYear(_): // D
					""; // not supported by Intl.DateTimeFormat
				case DayOfWeekOccurence: // F
					""; // not supported by Intl.DateTimeFormat
				case WeekOfMonth: // W
					""; // not supported by Intl.DateTimeFormat
				case AMPM: // a
					getDateFormatPart("dayPeriod", (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {
						hour: "numeric",
						hour12: true,
						// for AM/PM, specify hour12 only. don't set a value for
						// dayPeriod. otherwise, you'll get stuff like
						// "at night" or "in the afternoon"
						timeZone: timeZone
					})).formatToParts(date));
				case Hour11(length): // K
					getDateFormatPart("hour", switch (length)
					{
						case 1:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "numeric", hourCycle: "h11", timeZone: timeZone})).formatToParts(date);
						default:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "2-digit", hourCycle: "h11", timeZone: timeZone})).formatToParts(date);
					});
				case Hour12(length): // h
					getDateFormatPart("hour", switch (length)
					{
						case 1:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "numeric", hourCycle: "h12", timeZone: timeZone})).formatToParts(date);
						default:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "2-digit", hourCycle: "h12", timeZone: timeZone})).formatToParts(date);
					});
				case Hour23(length): // H
					getDateFormatPart("hour", switch (length)
					{
						case 1:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "numeric", hourCycle: "h23", timeZone: timeZone})).formatToParts(date);
						default:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "2-digit", hourCycle: "h23", timeZone: timeZone})).formatToParts(date);
					});
				case Hour24(length): // k
					getDateFormatPart("hour", switch (length)
					{
						case 1:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "numeric", hourCycle: "h24", timeZone: timeZone})).formatToParts(date);
						default:
							(new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "2-digit", hourCycle: "h24", timeZone: timeZone})).formatToParts(date);
					});
				case Minute(length): // m
					getDateFormatPart("minute", switch (length)
					{
						case 1: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {minute: "numeric", timeZone: timeZone})).formatToParts(date);
						// a minute asked for alone has one digit below 10, whatever is asked
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {hour: "2-digit", minute: "2-digit", timeZone: timeZone})).formatToParts(date);
					});
				case Second(length): // s
					getDateFormatPart("second", switch (length)
					{
						case 1: (new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast {second: "numeric", timeZone: timeZone})).formatToParts(date);
						// as is a second
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {minute: "2-digit", second: "2-digit", timeZone: timeZone})).formatToParts(date);
					});
				case Millisecond(length): // S
					""; // not supported by Intl.DateTimeFormat
				case TimeZoneDST(length): // z
					getDateFormatPart("timeZoneName", switch (length)
					{
						case 4: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {timeZoneName: "long", timeZone: timeZone})).formatToParts(date);
						default: (new DateTimeFormat(this._normalizedRequestedLocaleIDName,
								cast {timeZoneName: "short", timeZone: timeZone})).formatToParts(date);
					});
				case TimeZoneOffset(length): // Z
					""; // not supported by Intl.DateTimeFormat
				case TimeZone(length): // v
					""; // not supported by Intl.DateTimeFormat
			}
		}
		return result;
	}

	private function getDateFormatPart(partName:String, parts:Array<DateTimeFormatPart>):String
	{
		var result = "";
		for (part in parts)
		{
			var typeAsString = Std.string(part.type);
			if (typeAsString != partName)
			{
				continue;
			}
			result = part.value;
		}
		return result;
	}

	public function getMonthNames(nameStyle:DateTimeNameStyle = FULL, context:DateTimeNameContext = STANDALONE):Vector<String>
	{
		try
		{
			var monthStyle = switch (nameStyle)
			{
				case FULL: "long";
				default: "short";
			}
			var intlDateTimeFormat = new DateTimeFormat(this.actualLocaleIDName, cast {month: monthStyle});
			var monthNames:Array<String> = [];
			for (i in 0...12)
			{
				var date = new Date(2000, i, 1, 0, 0, 0);
				monthNames[i] = intlDateTimeFormat.format(js.lib.Date.fromHaxeDate(date));
			}
			this.lastOperationStatus = NO_ERROR;
			return new Vector(monthNames.length, true, monthNames);
		}
		catch (e:Dynamic)
		{
			this.lastOperationStatus = ERROR_CODE_UNKNOWN;
			return null;
		}
	}

	public function getWeekdayNames(nameStyle:DateTimeNameStyle = FULL, context:DateTimeNameContext = STANDALONE):Vector<String>
	{
		try
		{
			var weekdayStyle = switch (nameStyle)
			{
				case FULL: "long";
				case SHORT_ABBREVIATION: "narrow";
				default: "short";
			}
			var intlDateTimeFormat = new DateTimeFormat(this.actualLocaleIDName, cast {weekday: weekdayStyle});
			var weekdayNames:Array<String> = [];
			for (i in 0...7)
			{
				// 2006 started on a sunday
				var date = new Date(2006, 0, i + 1, 0, 0, 0);
				weekdayNames[i] = intlDateTimeFormat.format(js.lib.Date.fromHaxeDate(date));
			}
			this.lastOperationStatus = NO_ERROR;
			return new Vector(weekdayNames.length, true, weekdayNames);
		}
		catch (e:Dynamic)
		{
			this.lastOperationStatus = ERROR_CODE_UNKNOWN;
			return null;
		}
	}

	public function setDateTimeStyles(dateStyle:DateTimeStyle = LONG, timeStyle:DateTimeStyle = LONG):Void
	{
		if (dateStyle == CUSTOM || timeStyle == CUSTOM)
		{
			this.lastOperationStatus = ILLEGAL_ARGUMENT_ERROR;
			return;
		}
		this.dateStyle = dateStyle;
		this.timeStyle = timeStyle;
		this.dateTimePattern = null;
		var options:Dynamic = {};
		if (dateStyle != NONE)
		{
			options.dateStyle = switch (dateStyle)
			{
				case LONG: "full"; // more closely matches swf than "long"
				case MEDIUM: "long"; // more closely matches swf than "medium"
				default: "short";
			};
		}
		if (timeStyle != NONE)
		{
			options.timeStyle = switch (timeStyle)
			{
				case LONG: "medium"; // more closely matches swf than "long"
				case MEDIUM: "medium"; // swf long and medium are the same
				default: "short";
			};
		}
		try
		{
			this.intlDateTimeFormat = new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast options);
			options.timeZone = "UTC";
			this.intlDateTimeFormatUTC = new DateTimeFormat(this._normalizedRequestedLocaleIDName, cast options);
			this.resolveDateTimePattern();
			this.lastOperationStatus = NO_ERROR;
		}
		catch (e:Dynamic)
		{
			this.lastOperationStatus = ERROR_CODE_UNKNOWN;
		}
	}

	public function setDateTimePattern(pattern:String):Void
	{
		if (pattern == null || pattern.length > 255)
		{
			this.lastOperationStatus = PATTERN_SYNTAX_ERROR;
			return;
		}
		this.dateStyle = CUSTOM;
		this.timeStyle = CUSTOM;
		this.dateTimePattern = pattern;
		try
		{
			var tokens = DateTimeFormatTokenizer.tokenize(this.dateTimePattern);
			this.lastOperationStatus = NO_ERROR;
			for (token in tokens)
			{
				switch (token)
				{
					case Invalid(text):
						this.lastOperationStatus = PATTERN_SYNTAX_ERROR;
						return;
					case Quarter(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case WeekOfYear(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case DayOfYear(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case DayOfWeekOccurence: // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case WeekOfMonth: // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case Millisecond(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
					case TimeZoneOffset(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					case TimeZone(_): // not supported by Intl.DateTimeFormat
						this.lastOperationStatus = UNSUPPORTED_ERROR;
						return;
					default: // do nothing
				}
			}
		}
		catch (e:Dynamic)
		{
			// something went terribly wrong!
			trace("Date time tokenization error: " + e);
			this.dateTimePattern = "";
			this.lastOperationStatus = PATTERN_SYNTAX_ERROR;
			return;
		}
	}

	private function resolveDateTimePattern():Void
	{
		var pattern = "";
		var parts = this.intlDateTimeFormat.formatToParts(js.lib.Date.fromHaxeDate(new Date(2021, 9, 12, 0, 0, 0)));
		for (part in parts)
		{
			pattern += switch (part.type)
			{
				case Month: "M";
				case Day: "d";
				case Year: "y";
				case Hour: "h";
				case Minute: "m";
				case Second: "s";
				case DayPeriod: "a";
				case Era: "G";
				case TimeZoneName: "z";
				case Weekday: "E";
				case Literal: part.value;
				default: "";
			}
		}
		this.dateTimePattern = pattern;
	}
}

private class DateTimeFormatTokenizer
{
	public static function tokenize(format:String):Array<DateTimeFormatToken>
	{
		var tokens:Array<DateTimeFormatToken> = [];
		var unquotedText = "";
		var currentToken:DateTimeFormatToken = null;
		var i = 0;
		while (i < format.length)
		{
			var char = format.charAt(i);
			i++;
			if (currentToken != null)
			{
				switch (currentToken)
				{
					case Text(text):
						switch (char)
						{
							case "'":
								var nextChar = (i < format.length) ? format.charAt(i) : null;
								if (nextChar == "'")
								{
									currentToken = Text(text + char);
									i++;
								}
								else
								{
									tokens.push(currentToken);
									currentToken = null;
								}
							default:
								currentToken = Text(text + char);
						}
						continue;
					default: // do nothing
				}
			}
			var newToken = switch (char)
			{
				case "G": Era(1);
				case "y": Year(1);
				case "M": Month(1);
				case "d": Date(1);
				case "E": Weekday(1);
				case "Q": Quarter(1);
				case "w": WeekOfYear(1);
				case "D": DayOfYear(1);
				case "F": DayOfWeekOccurence;
				case "W": WeekOfMonth;
				case "a": AMPM;
				case "K": Hour11(1);
				case "h": Hour12(1);
				case "H": Hour23(1);
				case "k": Hour24(1);
				case "m": Minute(1);
				case "s": Second(1);
				case "S": Millisecond(1);
				case "v": TimeZone(1);
				case "z": TimeZoneDST(1);
				case "Z": TimeZoneOffset(1);
				case "'": Text("");
				default:
					if (~/^[A-Za-z]$/.match(char))
					{
						Invalid(char);
					}
					else
					{
						unquotedText += char;
						null;
					}
			}
			if (newToken != null && unquotedText.length > 0)
			{
				tokens.push(Text(unquotedText));
				unquotedText = "";
			}
			if (currentToken != null && newToken != null && EnumValueTools.getName(newToken) == EnumValueTools.getName(currentToken))
			{
				currentToken = switch (currentToken)
				{
					case Era(length): Era(Std.int(Math.min(5, length + 1)));
					case Year(length): Year(Std.int(Math.min(5, length + 1)));
					case Month(length): Month(Std.int(Math.min(5, length + 1)));
					case Date(length): Date(Std.int(Math.min(2, length + 1)));
					case Weekday(length): Weekday(Std.int(Math.min(5, length + 1)));
					case Quarter(length): Quarter(Std.int(Math.min(4, length + 1)));
					case WeekOfYear(length): WeekOfYear(Std.int(Math.min(2, length + 1)));
					case WeekOfMonth: WeekOfMonth;
					case DayOfYear(length): DayOfYear(Std.int(Math.min(3, length + 1)));
					case DayOfWeekOccurence: DayOfWeekOccurence;
					case AMPM: AMPM;
					case Hour11(length): Hour11(Std.int(Math.min(2, length + 1)));
					case Hour12(length): Hour12(Std.int(Math.min(2, length + 1)));
					case Hour23(length): Hour23(Std.int(Math.min(2, length + 1)));
					case Hour24(length): Hour24(Std.int(Math.min(2, length + 1)));
					case Minute(length): Minute(Std.int(Math.min(2, length + 1)));
					case Second(length): Second(Std.int(Math.min(2, length + 1)));
					case Millisecond(length): Millisecond(Std.int(Math.min(5, length + 1)));
					case TimeZone(length): TimeZone(Std.int(Math.min(4, length + 1)));
					case TimeZoneDST(length): TimeZoneDST(Std.int(Math.min(4, length + 1)));
					case TimeZoneOffset(length): TimeZoneOffset(Std.int(Math.min(4, length + 1)));
					case Text(text): Invalid(text);
					case Invalid(text): Invalid(text);
				}
			}
			else
			{
				if (currentToken != null)
				{
					tokens.push(currentToken);
				}
				currentToken = newToken;
			}
		}
		if (currentToken != null)
		{
			tokens.push(currentToken);
			currentToken = null;
		}
		if (unquotedText.length > 0)
		{
			tokens.push(Text(unquotedText));
			unquotedText = "";
		}
		return tokens;
	}
}

private enum DateTimeFormatToken
{
	Text(text:String);
	Invalid(text:String);
	Weekday(length:Int);
	Era(length:Int);
	Year(length:Int);
	Month(length:Int);
	Date(length:Int);
	Quarter(length:Int);
	WeekOfYear(length:Int);
	WeekOfMonth;
	DayOfYear(length:Int);
	DayOfWeekOccurence;
	AMPM;
	Hour11(length:Int);
	Hour12(length:Int);
	Hour23(length:Int);
	Hour24(length:Int);
	Minute(length:Int);
	Second(length:Int);
	Millisecond(length:Int);
	TimeZone(length:Int);
	TimeZoneDST(length:Int);
	TimeZoneOffset(length:Int);
}
#end
#else
typedef DateTimeFormatter = flash.globalization.DateTimeFormatter;
#end

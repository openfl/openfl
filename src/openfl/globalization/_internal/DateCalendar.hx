package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	A day in the calendar of a locale.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class DateCalendar
{
	public static inline var GREGORIAN:String = "G";
	public static inline var BUDDHIST:String = "B";
	public static inline var HIJRI:String = "H";
	public static inline var PERSIAN:String = "P";

	/**
		The months with 30 days, for each year of the calendar of Umm al-Qura
		from 1318 to 1500. Each hexadecimal digit stands for four months, the
		first one in its highest bit. The other months have 29 days.
	**/
	private static var HIJRI_MONTHS:String = "5749764B725752B6956CAAD555B25D92DC95D4AEA56D2AD555AAAB54B6A5752BA9374AB6556AAAD52DA95D4AEA4DD26E92EAA6D54DAA5B52B693749BA4BB25B54B6A56D4ADA55D25E92EC9"
		+ "6D4AEA56B4AB695B49BA4BB25B52BA95B4AB5556B26D92EC96E4AEA56D2AD555AAAB54BB25B92BA95B4ABA55AAAB5556A96D4AEA57526E936AAAD555AA5B52BA95B49BA4DB25D52DAA5AD4"
		+ "AEA56D4BD23D91DA95B4AB5A56D2B693B49B6556A9754B6A56CAAD555B29B92BA95D4ADA55AAAB595749764BAA5B52B6A56D2AE9572A75535A95D49BA4DD26D535AAAAD4B6A57527A95B4A"
		+ "B5536C9AE4B6A96B4ADA55D25D92DC96D4AD6556D2B693749B64D72AB54B6A5752B6956B2AD94DC95D4AEA56CAAD5556C97";

	private static inline var HIJRI_FIRST_YEAR:Int = 1318;

	/**
		The day on which that calendar starts, counted from 1 January 1601.
	**/
	private static inline var HIJRI_FIRST_DAY:Int = 109326;

	/**
		The Persian leap years, which are four or five years apart: how many
		steps of four years there are before each step of five. The first one
		is the year 978.
	**/
	private static var PERSIAN_STEPS:String = "077767867777777767867777777777776778677777777777767876778677777777687767777777777767777777677777776777777767777776777677777767776777677767767767776776"
		+ "7767767676776776776677677667677676677667676676766767666767667667667666676676666766676666676666666676666666666666666669";

	private static inline var PERSIAN_FIRST_YEAR:Int = 978;

	/**
		The day on which that year starts, counted from 1 January 1601.
	**/
	private static inline var PERSIAN_FIRST_DAY:Int = -652;

	/**
		The last year that has a date in the Persian calendar.
	**/
	private static inline var PERSIAN_LAST_YEAR:Int = 9999;

	/**
		The years that Flash can write.
	**/
	private static inline var FIRST_YEAR:Int = 1601;

	private static inline var LAST_YEAR:Int = 30827;

	private static inline var DAYS_OF_FOUR_YEARS:Int = 1461;

	/**
		Whether the calendar has the day. If not, it cannot be written.
	**/
	public var valid(default, null):Bool;

	public var year(default, null):Int;

	/**
		The month, starting with 1.
	**/
	public var month(default, null):Int;

	public var day(default, null):Int;

	/**
		Finds a day of the Gregorian calendar, whose month starts with 1.
	**/
	public function new(calendar:String, year:Int, month:Int, day:Int)
	{
		this.year = year;
		this.month = month;
		this.day = day;
		valid = year >= FIRST_YEAR && year <= LAST_YEAR;
		if (!valid) return;
		switch (calendar)
		{
			case BUDDHIST:
				this.year += 543;
			case HIJRI:
				__findHijri(__countDays(year, month, day) - HIJRI_FIRST_DAY);
			case PERSIAN:
				valid = year <= PERSIAN_LAST_YEAR;
				if (valid) __findPersian(__countDays(year, month, day) - PERSIAN_FIRST_DAY);
			default:
		}
	}

	/**
		The number of days from 1 January 1601.
	**/
	private static function __countDays(year:Int, month:Int, day:Int):Int
	{
		// with the year starting in March, a leap day is its last one
		var years = month < 3 ? year - 1601 : year - 1600;
		var months = month < 3 ? month + 9 : month - 3;
		// 1 March 1600 is 306 days before 1 January 1601
		return years * 365 + (years >> 2) - Std.int(years / 100) + Std.int(years / 400) + Std.int((months * 153 + 2) / 5) + day - 1 - 306;
	}

	private function __findHijri(days:Int):Void
	{
		valid = false;
		if (days < 0) return;
		for (i in 0...HIJRI_MONTHS.length * 4)
		{
			var digit = Std.parseInt("0x" + HIJRI_MONTHS.charAt(i >> 2));
			var length = (digit >> (3 - (i & 3))) & 1 == 1 ? 30 : 29;
			if (days < length)
			{
				valid = true;
				year = HIJRI_FIRST_YEAR + Std.int(i / 12);
				month = i % 12 + 1;
				day = days + 1;
				return;
			}
			days -= length;
		}
	}

	private function __findPersian(days:Int):Void
	{
		year = PERSIAN_FIRST_YEAR;
		for (i in 0...PERSIAN_STEPS.length)
		{
			var steps = Std.parseInt(PERSIAN_STEPS.charAt(i));
			// each step has a leap year, and the last one a year more
			var length = steps * DAYS_OF_FOUR_YEARS + DAYS_OF_FOUR_YEARS + 365;
			if (days < length)
			{
				var step = Std.int(Math.min(Std.int(days / DAYS_OF_FOUR_YEARS), steps));
				days -= step * DAYS_OF_FOUR_YEARS;
				year += step * 4;
				break;
			}
			days -= length;
			year += steps * 4 + 5;
		}
		// the leap year is the first one of a step
		if (days >= 366)
		{
			days -= 366;
			year += 1 + Std.int(days / 365);
			days %= 365;
		}
		// six months of 31 days, and then months of 30
		if (days < 186)
		{
			month = Std.int(days / 31) + 1;
			day = days % 31 + 1;
		}
		else
		{
			month = Std.int((days - 186) / 30) + 7;
			day = (days - 186) % 30 + 1;
		}
	}
}
#end

package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	How a locale writes dates and times.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class DateText
{
	/**
		The name of the locale.
	**/
	public var name(default, null):String;

	/**
		The patterns that DateTimeFormatter shows for the styles.
	**/
	public var longDate:String;

	public var shortDate:String;
	public var longTime:String;
	public var shortTime:String;

	/**
		The patterns that dates are written with. They are other ones if the
		locale has a calendar of its own.
	**/
	public var writtenLongDate(get, never):String;

	public var writtenShortDate(get, never):String;

	/**
		The pattern that a short time is written with, which Windows has apart
		from the one it lists.
	**/
	public var writtenShortTime:String;

	/**
		The words for the time before noon and after it.
	**/
	public var meridiems:Array<String>;

	public var era:String;
	public var firstWeekday:Int;

	/**
		The names of the months, as they are alone and as they are beside the
		number of a day, where many languages have another form.
	**/
	public var months:Array<String>;

	public var monthsInDate:Array<String>;
	public var shortMonths:Array<String>;
	public var shortMonthsInDate:Array<String>;

	public var weekdays:Array<String>;
	public var shortWeekdays:Array<String>;
	public var narrowWeekdays:Array<String>;

	/**
		The calendar, one of the constants of `DateCalendar`.
	**/
	public var calendar(default, null):String;

	private var __calendarTexts:Array<String>;

	public function new(name:String)
	{
		this.name = name;
		calendar = DateCalendar.GREGORIAN;
	}

	/**
		Sets a calendar, with its long date, short date, names and short names
		of the months, and names and short names of the days of the week.
	**/
	public function setCalendar(calendar:String, texts:Array<String>):Void
	{
		this.calendar = calendar;
		__calendarTexts = texts;
	}

	/**
		The name that a month of the locale's calendar has in a date.
	**/
	public function getMonthName(month:Int, short:Bool, besideDay:Bool):String
	{
		if (__calendarTexts != null) return __calendarTexts[short ? 3 : 2].split("_")[month - 1];
		var names = short ? (besideDay ? shortMonthsInDate : shortMonths) : (besideDay ? monthsInDate : months);
		return names[month - 1];
	}

	/**
		The name that a day of the week has in a date.
	**/
	public function getWeekdayName(weekday:Int, short:Bool):String
	{
		if (__calendarTexts != null) return __calendarTexts[short ? 5 : 4].split("_")[weekday];
		return (short ? shortWeekdays : weekdays)[weekday];
	}

	private function get_writtenLongDate():String
	{
		return __calendarTexts == null ? longDate : __calendarTexts[0];
	}

	private function get_writtenShortDate():String
	{
		return __calendarTexts == null ? shortDate : __calendarTexts[1];
	}
}
#end

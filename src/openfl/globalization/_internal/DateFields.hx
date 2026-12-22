package openfl.globalization._internal;

#if (!flash && !(js && html5))
/**
	The parts of a date and time, here or in universal time.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:noCompletion class DateFields
{
	/**
		Whether the date is a day at all.
	**/
	public var valid(default, null):Bool;

	public var year(default, null):Int;

	/**
		The month, starting with 0.
	**/
	public var month(default, null):Int;

	public var day(default, null):Int;
	public var weekday(default, null):Int;
	public var hours(default, null):Int;
	public var minutes(default, null):Int;
	public var seconds(default, null):Int;

	public function new(date:Date, utc:Bool)
	{
		valid = !Math.isNaN(date.getTime());
		if (!valid)
		{
			// Flash writes midnight then
			hours = minutes = seconds = 0;
			return;
		}
		#if haxe4
		if (utc)
		{
			year = date.getUTCFullYear();
			month = date.getUTCMonth();
			day = date.getUTCDate();
			weekday = date.getUTCDay();
			hours = date.getUTCHours();
			minutes = date.getUTCMinutes();
			seconds = date.getUTCSeconds();
			return;
		}
		#end
		year = date.getFullYear();
		month = date.getMonth();
		day = date.getDate();
		weekday = date.getDay();
		hours = date.getHours();
		minutes = date.getMinutes();
		seconds = date.getSeconds();
	}
}
#end

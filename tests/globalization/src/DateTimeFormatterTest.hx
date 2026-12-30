package;

import openfl.errors.TypeError;
import openfl.globalization.DateTimeFormatter;
import openfl.globalization.DateTimeNameContext;
import openfl.globalization.DateTimeNameStyle;
import openfl.globalization.DateTimeStyle;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
#if (!flash && !(js && html5))
import openfl.globalization._internal.DateCalendar;
#end
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 on Windows gives. A browser has data and
	patterns of its own.
**/
class DateTimeFormatterTest extends Test
{
	#if (js && html5)
	public function test_actualLocaleIDName()
	{
		// TODO: Confirm functionality

		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.actualLocaleIDName;

		Assert.notEquals(exists, null);
	}

	public function test_requestedLocaleIDName()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.requestedLocaleIDName;
		Assert.notEquals(exists, null);
	}

	public function test_lastOperationStatus()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.lastOperationStatus;
		Assert.notEquals(exists, null);
	}

	public function test_new()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		Assert.notEquals(dateTimeFormatter, null);
	}

	public function test_format()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.format;
		Assert.notEquals(exists, null);
	}

	public function test_format_leadingZeros()
	{
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		dateTimeFormatter.setDateTimePattern("HH:mm:ss");
		Assert.equals("04:05:06", dateTimeFormatter.format(new Date(2020, 0, 2, 4, 5, 6)));
	}

	public function test_formatUTC()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.formatUTC;
		Assert.notEquals(exists, null);
	}

	public function test_getDateStyle()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.getDateStyle;
		Assert.notEquals(exists, null);
	}

	public function test_getDateTimePattern()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.getDateTimePattern;
		Assert.notEquals(exists, null);
	}

	public function test_getFirstWeekday()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.getFirstWeekday;
		Assert.notEquals(exists, null);
	}

	public function test_getMonthNames()
	{
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var monthNames = dateTimeFormatter.getMonthNames();
		Assert.notNull(monthNames);
		Assert.equals(12, monthNames.length);
	}

	public function test_getTimeStyle()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.getTimeStyle;
		Assert.notEquals(exists, null);
	}

	public function test_getWeekdayNames()
	{
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var weekdayNames = dateTimeFormatter.getWeekdayNames();
		Assert.notNull(weekdayNames);
		Assert.equals(7, weekdayNames.length);
	}

	public function test_setDateTimePattern()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.setDateTimePattern;
		Assert.notEquals(exists, null);
	}

	public function test_setDateTimeStyles()
	{
		// TODO: Confirm functionality
		var dateTimeFormatter = new DateTimeFormatter("en-US");
		var exists = dateTimeFormatter.setDateTimeStyles;
		Assert.notEquals(exists, null);
	}

	public function test_getAvailableLocaleIDNames()
	{
		// TODO: Confirm functionality
		var exists = DateTimeFormatter.getAvailableLocaleIDNames;
		Assert.notEquals(exists, null);
	}
	#else
	/**
		For each locale: its name, the long pattern, two dates written with it,
		the short pattern, two dates written with that, the months alone, the
		months in a date, the short months, the days of the week, the short and
		the narrow ones, and the first day of the week.
	**/
	private static var LOCALES:Array<Array<String>> = [
		[
			"en-US",
			"EEEE, MMMM d, yyyy h:mm:ss a",
			"Friday, March 4, 2005 1:06:07 AM",
			"Monday, November 25, 2013 1:45:56 PM",
			"M/d/yyyy h:mm a",
			"3/4/2005 1:06 AM",
			"11/25/2013 1:45 PM",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec",
			"Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"Su|Mo|Tu|We|Th|Fr|Sa",
			"0"
		],
		[
			"en-GB",
			"dd MMMM yyyy HH:mm:ss",
			"04 March 2005 01:06:07",
			"25 November 2013 13:45:56",
			"dd/MM/yyyy HH:mm",
			"04/03/2005 01:06",
			"25/11/2013 13:45",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec",
			"Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"Su|Mo|Tu|We|Th|Fr|Sa",
			"1"
		],
		[
			"de-DE",
			"EEEE, d. MMMM yyyy HH:mm:ss",
			"Freitag, 4. M\u00E4rz 2005 01:06:07",
			"Montag, 25. November 2013 13:45:56",
			"dd.MM.yyyy HH:mm",
			"04.03.2005 01:06",
			"25.11.2013 13:45",
			"Januar|Februar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember",
			"Januar|Februar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember",
			"Jan|Feb|Mrz|Apr|Mai|Jun|Jul|Aug|Sep|Okt|Nov|Dez",
			"Sonntag|Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag",
			"So|Mo|Di|Mi|Do|Fr|Sa",
			"So|Mo|Di|Mi|Do|Fr|Sa",
			"1"
		],
		[
			"de-AT",
			"EEEE, d. MMMM yyyy HH:mm:ss",
			"Freitag, 4. M\u00E4rz 2005 01:06:07",
			"Montag, 25. November 2013 13:45:56",
			"dd.MM.yyyy HH:mm",
			"04.03.2005 01:06",
			"25.11.2013 13:45",
			"J\u00E4nner|Februar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember",
			"J\u00E4nner|Februar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember",
			"J\u00E4n|Feb|M\u00E4r|Apr|Mai|Jun|Jul|Aug|Sep|Okt|Nov|Dez",
			"Sonntag|Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag",
			"So.|Mo.|Di.|Mi.|Do.|Fr.|Sa.",
			"So.|Mo.|Di.|Mi.|Do.|Fr.|Sa.",
			"1"
		],
		[
			"fr-FR",
			"EEEE d MMMM yyyy HH:mm:ss",
			"vendredi 4 mars 2005 01:06:07",
			"lundi 25 novembre 2013 13:45:56",
			"dd/MM/yyyy HH:mm",
			"04/03/2005 01:06",
			"25/11/2013 13:45",
			"janvier|f\u00E9vrier|mars|avril|mai|juin|juillet|ao\u00FBt|septembre|octobre|novembre|d\u00E9cembre",
			"janvier|f\u00E9vrier|mars|avril|mai|juin|juillet|ao\u00FBt|septembre|octobre|novembre|d\u00E9cembre",
			"janv.|f\u00E9vr.|mars|avr.|mai|juin|juil.|ao\u00FBt|sept.|oct.|nov.|d\u00E9c.",
			"dimanche|lundi|mardi|mercredi|jeudi|vendredi|samedi",
			"dim.|lun.|mar.|mer.|jeu.|ven.|sam.",
			"di|lu|ma|me|je|ve|sa",
			"1"
		],
		[
			"ca-ES",
			"EEEE, d MMMM 'de' yyyy H:mm:ss",
			"divendres, 4 de mar\u00E7 de 2005 1:06:07",
			"dilluns, 25 de novembre de 2013 13:45:56",
			"d/M/yyyy H:mm",
			"4/3/2005 1:06",
			"25/11/2013 13:45",
			"gener|febrer|mar\u00E7|abril|maig|juny|juliol|agost|setembre|octubre|novembre|desembre",
			"de gener|de febrer|de mar\u00E7|d\u2019abril|de maig|de juny|de juliol|d\u2019agost|de setembre|d\u2019octubre|de novembre|de desembre",
			"gen.|febr.|mar\u00E7|abr.|maig|juny|jul.|ag.|set.|oct.|nov.|des.",
			"diumenge|dilluns|dimarts|dimecres|dijous|divendres|dissabte",
			"dg.|dl.|dt.|dc.|dj.|dv.|ds.",
			"dg.|dl.|dt.|dc.|dj.|dv.|ds.",
			"1"
		],
		[
			"es-PE",
			"EEEE, d 'de' MMMM 'de' yyyy HH:mm:ss",
			"viernes, 4 de marzo de 2005 01:06:07",
			"lunes, 25 de noviembre de 2013 13:45:56",
			"d/MM/yyyy HH:mm",
			"4/03/2005 01:06",
			"25/11/2013 13:45",
			"Enero|Febrero|Marzo|Abril|Mayo|Junio|Julio|Agosto|Setiembre|Octubre|Noviembre|Diciembre",
			"enero|febrero|marzo|abril|mayo|junio|julio|agosto|setiembre|octubre|noviembre|diciembre",
			"Ene.|Feb.|Mar.|Abr.|May.|Jun.|Jul.|Ago.|Set.|Oct.|Nov.|Dic.",
			"domingo|lunes|martes|mi\u00E9rcoles|jueves|viernes|s\u00E1bado",
			"dom.|lun.|mar.|mi\u00E9.|jue.|vie.|s\u00E1b.",
			"DO|LU|MA|MI|JU|VI|SA",
			"0"
		],
		[
			"ru-RU",
			"d MMMM yyyy '\u0433.' H:mm:ss",
			"4 \u043C\u0430\u0440\u0442\u0430 2005 \u0433. 1:06:07",
			"25 \u043D\u043E\u044F\u0431\u0440\u044F 2013 \u0433. 13:45:56",
			"dd.MM.yyyy H:mm",
			"04.03.2005 1:06",
			"25.11.2013 13:45",
			"\u042F\u043D\u0432\u0430\u0440\u044C|\u0424\u0435\u0432\u0440\u0430\u043B\u044C|\u041C\u0430\u0440\u0442|\u0410\u043F\u0440\u0435\u043B\u044C|\u041C\u0430\u0439|\u0418\u044E\u043D\u044C|\u0418\u044E\u043B\u044C|\u0410\u0432\u0433\u0443\u0441\u0442|\u0421\u0435\u043D\u0442\u044F\u0431\u0440\u044C|\u041E\u043A\u0442\u044F\u0431\u0440\u044C|\u041D\u043E\u044F\u0431\u0440\u044C|\u0414\u0435\u043A\u0430\u0431\u0440\u044C",
			"\u044F\u043D\u0432\u0430\u0440\u044F|\u0444\u0435\u0432\u0440\u0430\u043B\u044F|\u043C\u0430\u0440\u0442\u0430|\u0430\u043F\u0440\u0435\u043B\u044F|\u043C\u0430\u044F|\u0438\u044E\u043D\u044F|\u0438\u044E\u043B\u044F|\u0430\u0432\u0433\u0443\u0441\u0442\u0430|\u0441\u0435\u043D\u0442\u044F\u0431\u0440\u044F|\u043E\u043A\u0442\u044F\u0431\u0440\u044F|\u043D\u043E\u044F\u0431\u0440\u044F|\u0434\u0435\u043A\u0430\u0431\u0440\u044F",
			"\u044F\u043D\u0432|\u0444\u0435\u0432|\u043C\u0430\u0440|\u0430\u043F\u0440|\u043C\u0430\u0439|\u0438\u044E\u043D|\u0438\u044E\u043B|\u0430\u0432\u0433|\u0441\u0435\u043D|\u043E\u043A\u0442|\u043D\u043E\u044F|\u0434\u0435\u043A",
			"\u0432\u043E\u0441\u043A\u0440\u0435\u0441\u0435\u043D\u044C\u0435|\u043F\u043E\u043D\u0435\u0434\u0435\u043B\u044C\u043D\u0438\u043A|\u0432\u0442\u043E\u0440\u043D\u0438\u043A|\u0441\u0440\u0435\u0434\u0430|\u0447\u0435\u0442\u0432\u0435\u0440\u0433|\u043F\u044F\u0442\u043D\u0438\u0446\u0430|\u0441\u0443\u0431\u0431\u043E\u0442\u0430",
			"\u0412\u0441|\u041F\u043D|\u0412\u0442|\u0421\u0440|\u0427\u0442|\u041F\u0442|\u0421\u0431",
			"\u0412\u0441|\u041F\u043D|\u0412\u0442|\u0421\u0440|\u0427\u0442|\u041F\u0442|\u0421\u0431",
			"1"
		],
		[
			"pl-PL",
			"EEEE, d MMMM yyyy HH:mm:ss",
			"pi\u0105tek, 4 marca 2005 01:06:07",
			"poniedzia\u0142ek, 25 listopada 2013 13:45:56",
			"dd.MM.yyyy HH:mm",
			"04.03.2005 01:06",
			"25.11.2013 13:45",
			"stycze\u0144|luty|marzec|kwiecie\u0144|maj|czerwiec|lipiec|sierpie\u0144|wrzesie\u0144|pa\u017Adziernik|listopad|grudzie\u0144",
			"stycznia|lutego|marca|kwietnia|maja|czerwca|lipca|sierpnia|wrze\u015Bnia|pa\u017Adziernika|listopada|grudnia",
			"sty|lut|mar|kwi|maj|cze|lip|sie|wrz|pa\u017A|lis|gru",
			"niedziela|poniedzia\u0142ek|wtorek|\u015Broda|czwartek|pi\u0105tek|sobota",
			"niedz.|pon.|wt.|\u015Br.|czw.|pt.|sob.",
			"nie|pon|wto|\u015Bro|czw|pi\u0105|sob",
			"1"
		],
		[
			"el-GR",
			"EEEE, d MMMM yyyy h:mm:ss a",
			"\u03A0\u03B1\u03C1\u03B1\u03C3\u03BA\u03B5\u03C5\u03AE, 4 \u039C\u03B1\u03C1\u03C4\u03AF\u03BF\u03C5 2005 1:06:07 \u03C0\u03BC",
			"\u0394\u03B5\u03C5\u03C4\u03AD\u03C1\u03B1, 25 \u039D\u03BF\u03B5\u03BC\u03B2\u03C1\u03AF\u03BF\u03C5 2013 1:45:56 \u03BC\u03BC",
			"d/M/yyyy h:mm a",
			"4/3/2005 1:06 \u03C0\u03BC",
			"25/11/2013 1:45 \u03BC\u03BC",
			"\u0399\u03B1\u03BD\u03BF\u03C5\u03AC\u03C1\u03B9\u03BF\u03C2|\u03A6\u03B5\u03B2\u03C1\u03BF\u03C5\u03AC\u03C1\u03B9\u03BF\u03C2|\u039C\u03AC\u03C1\u03C4\u03B9\u03BF\u03C2|\u0391\u03C0\u03C1\u03AF\u03BB\u03B9\u03BF\u03C2|\u039C\u03AC\u03B9\u03BF\u03C2|\u0399\u03BF\u03CD\u03BD\u03B9\u03BF\u03C2|\u0399\u03BF\u03CD\u03BB\u03B9\u03BF\u03C2|\u0391\u03CD\u03B3\u03BF\u03C5\u03C3\u03C4\u03BF\u03C2|\u03A3\u03B5\u03C0\u03C4\u03AD\u03BC\u03B2\u03C1\u03B9\u03BF\u03C2|\u039F\u03BA\u03C4\u03CE\u03B2\u03C1\u03B9\u03BF\u03C2|\u039D\u03BF\u03AD\u03BC\u03B2\u03C1\u03B9\u03BF\u03C2|\u0394\u03B5\u03BA\u03AD\u03BC\u03B2\u03C1\u03B9\u03BF\u03C2",
			"\u0399\u03B1\u03BD\u03BF\u03C5\u03B1\u03C1\u03AF\u03BF\u03C5|\u03A6\u03B5\u03B2\u03C1\u03BF\u03C5\u03B1\u03C1\u03AF\u03BF\u03C5|\u039C\u03B1\u03C1\u03C4\u03AF\u03BF\u03C5|\u0391\u03C0\u03C1\u03B9\u03BB\u03AF\u03BF\u03C5|\u039C\u03B1\u0390\u03BF\u03C5|\u0399\u03BF\u03C5\u03BD\u03AF\u03BF\u03C5|\u0399\u03BF\u03C5\u03BB\u03AF\u03BF\u03C5|\u0391\u03C5\u03B3\u03BF\u03CD\u03C3\u03C4\u03BF\u03C5|\u03A3\u03B5\u03C0\u03C4\u03B5\u03BC\u03B2\u03C1\u03AF\u03BF\u03C5|\u039F\u03BA\u03C4\u03C9\u03B2\u03C1\u03AF\u03BF\u03C5|\u039D\u03BF\u03B5\u03BC\u03B2\u03C1\u03AF\u03BF\u03C5|\u0394\u03B5\u03BA\u03B5\u03BC\u03B2\u03C1\u03AF\u03BF\u03C5",
			"\u0399\u03B1\u03BD|\u03A6\u03B5\u03B2|\u039C\u03B1\u03C1|\u0391\u03C0\u03C1|\u039C\u03B1\u03CA|\u0399\u03BF\u03C5\u03BD|\u0399\u03BF\u03C5\u03BB|\u0391\u03C5\u03B3|\u03A3\u03B5\u03C0|\u039F\u03BA\u03C4|\u039D\u03BF\u03B5|\u0394\u03B5\u03BA",
			"\u039A\u03C5\u03C1\u03B9\u03B1\u03BA\u03AE|\u0394\u03B5\u03C5\u03C4\u03AD\u03C1\u03B1|\u03A4\u03C1\u03AF\u03C4\u03B7|\u03A4\u03B5\u03C4\u03AC\u03C1\u03C4\u03B7|\u03A0\u03AD\u03BC\u03C0\u03C4\u03B7|\u03A0\u03B1\u03C1\u03B1\u03C3\u03BA\u03B5\u03C5\u03AE|\u03A3\u03AC\u03B2\u03B2\u03B1\u03C4\u03BF",
			"\u039A\u03C5\u03C1|\u0394\u03B5\u03C5|\u03A4\u03C1\u03B9|\u03A4\u03B5\u03C4|\u03A0\u03B5\u03BC|\u03A0\u03B1\u03C1|\u03A3\u03B1\u03B2",
			"\u039A\u03C5|\u0394\u03B5|\u03A4\u03C1|\u03A4\u03B5|\u03A0\u03B5|\u03A0\u03B1|\u03A3\u03B1",
			"1"
		],
		[
			"ja-JP",
			"yyyy'\u5E74'M'\u6708'd'\u65E5' H:mm:ss",
			"2005\u5E743\u67084\u65E5 1:06:07",
			"2013\u5E7411\u670825\u65E5 13:45:56",
			"yyyy/MM/dd H:mm",
			"2005/03/04 1:06",
			"2013/11/25 13:45",
			"1\u6708|2\u6708|3\u6708|4\u6708|5\u6708|6\u6708|7\u6708|8\u6708|9\u6708|10\u6708|11\u6708|12\u6708",
			"1\u6708|2\u6708|3\u6708|4\u6708|5\u6708|6\u6708|7\u6708|8\u6708|9\u6708|10\u6708|11\u6708|12\u6708",
			"1|2|3|4|5|6|7|8|9|10|11|12",
			"\u65E5\u66DC\u65E5|\u6708\u66DC\u65E5|\u706B\u66DC\u65E5|\u6C34\u66DC\u65E5|\u6728\u66DC\u65E5|\u91D1\u66DC\u65E5|\u571F\u66DC\u65E5",
			"\u65E5|\u6708|\u706B|\u6C34|\u6728|\u91D1|\u571F",
			"\u65E5|\u6708|\u706B|\u6C34|\u6728|\u91D1|\u571F",
			"0"
		],
		[
			"zh-CN",
			"yyyy'\u5E74'M'\u6708'd'\u65E5' H:mm:ss",
			"2005\u5E743\u67084\u65E5 1:06:07",
			"2013\u5E7411\u670825\u65E5 13:45:56",
			"yyyy/M/d H:mm",
			"2005/3/4 1:06",
			"2013/11/25 13:45",
			"\u4E00\u6708|\u4E8C\u6708|\u4E09\u6708|\u56DB\u6708|\u4E94\u6708|\u516D\u6708|\u4E03\u6708|\u516B\u6708|\u4E5D\u6708|\u5341\u6708|\u5341\u4E00\u6708|\u5341\u4E8C\u6708",
			"\u4E00\u6708|\u4E8C\u6708|\u4E09\u6708|\u56DB\u6708|\u4E94\u6708|\u516D\u6708|\u4E03\u6708|\u516B\u6708|\u4E5D\u6708|\u5341\u6708|\u5341\u4E00\u6708|\u5341\u4E8C\u6708",
			"1\u6708|2\u6708|3\u6708|4\u6708|5\u6708|6\u6708|7\u6708|8\u6708|9\u6708|10\u6708|11\u6708|12\u6708",
			"\u661F\u671F\u65E5|\u661F\u671F\u4E00|\u661F\u671F\u4E8C|\u661F\u671F\u4E09|\u661F\u671F\u56DB|\u661F\u671F\u4E94|\u661F\u671F\u516D",
			"\u5468\u65E5|\u5468\u4E00|\u5468\u4E8C|\u5468\u4E09|\u5468\u56DB|\u5468\u4E94|\u5468\u516D",
			"\u65E5|\u4E00|\u4E8C|\u4E09|\u56DB|\u4E94|\u516D",
			"1"
		],
		[
			"zh-TW",
			"yyyy'\u5E74'M'\u6708'd'\u65E5' a hh:mm:ss",
			"2005\u5E743\u67084\u65E5 \u4E0A\u5348 01:06:07",
			"2013\u5E7411\u670825\u65E5 \u4E0B\u5348 01:45:56",
			"yyyy/M/d a hh:mm",
			"2005/3/4 \u4E0A\u5348 01:06",
			"2013/11/25 \u4E0B\u5348 01:45",
			"\u4E00\u6708|\u4E8C\u6708|\u4E09\u6708|\u56DB\u6708|\u4E94\u6708|\u516D\u6708|\u4E03\u6708|\u516B\u6708|\u4E5D\u6708|\u5341\u6708|\u5341\u4E00\u6708|\u5341\u4E8C\u6708",
			"\u4E00\u6708|\u4E8C\u6708|\u4E09\u6708|\u56DB\u6708|\u4E94\u6708|\u516D\u6708|\u4E03\u6708|\u516B\u6708|\u4E5D\u6708|\u5341\u6708|\u5341\u4E00\u6708|\u5341\u4E8C\u6708",
			"\u4E00\u6708|\u4E8C\u6708|\u4E09\u6708|\u56DB\u6708|\u4E94\u6708|\u516D\u6708|\u4E03\u6708|\u516B\u6708|\u4E5D\u6708|\u5341\u6708|\u5341\u4E00\u6708|\u5341\u4E8C\u6708",
			"\u661F\u671F\u65E5|\u661F\u671F\u4E00|\u661F\u671F\u4E8C|\u661F\u671F\u4E09|\u661F\u671F\u56DB|\u661F\u671F\u4E94|\u661F\u671F\u516D",
			"\u9031\u65E5|\u9031\u4E00|\u9031\u4E8C|\u9031\u4E09|\u9031\u56DB|\u9031\u4E94|\u9031\u516D",
			"\u65E5|\u4E00|\u4E8C|\u4E09|\u56DB|\u4E94|\u516D",
			"0"
		],
		[
			"ko-KR",
			"yyyy'\uB144' M'\uC6D4' d'\uC77C' EEEE a h:mm:ss",
			"2005\uB144 3\uC6D4 4\uC77C \uAE08\uC694\uC77C \uC624\uC804 1:06:07",
			"2013\uB144 11\uC6D4 25\uC77C \uC6D4\uC694\uC77C \uC624\uD6C4 1:45:56",
			"yyyy-MM-dd a h:mm",
			"2005-03-04 \uC624\uC804 1:06",
			"2013-11-25 \uC624\uD6C4 1:45",
			"1\uC6D4|2\uC6D4|3\uC6D4|4\uC6D4|5\uC6D4|6\uC6D4|7\uC6D4|8\uC6D4|9\uC6D4|10\uC6D4|11\uC6D4|12\uC6D4",
			"1\uC6D4|2\uC6D4|3\uC6D4|4\uC6D4|5\uC6D4|6\uC6D4|7\uC6D4|8\uC6D4|9\uC6D4|10\uC6D4|11\uC6D4|12\uC6D4",
			"1|2|3|4|5|6|7|8|9|10|11|12",
			"\uC77C\uC694\uC77C|\uC6D4\uC694\uC77C|\uD654\uC694\uC77C|\uC218\uC694\uC77C|\uBAA9\uC694\uC77C|\uAE08\uC694\uC77C|\uD1A0\uC694\uC77C",
			"\uC77C|\uC6D4|\uD654|\uC218|\uBAA9|\uAE08|\uD1A0",
			"\uC77C|\uC6D4|\uD654|\uC218|\uBAA9|\uAE08|\uD1A0",
			"0"
		],
		[
			"he-IL",
			"EEEE dd MMMM yyyy HH:mm:ss",
			"\u05D9\u05D5\u05DD\u00A0\u05E9\u05D9\u05E9\u05D9 04 \u05DE\u05E8\u05E5 2005 01:06:07",
			"\u05D9\u05D5\u05DD\u00A0\u05E9\u05E0\u05D9 25 \u05E0\u05D5\u05D1\u05DE\u05D1\u05E8 2013 13:45:56",
			"dd/MM/yyyy HH:mm",
			"04/03/2005 01:06",
			"25/11/2013 13:45",
			"\u05D9\u05E0\u05D5\u05D0\u05E8|\u05E4\u05D1\u05E8\u05D5\u05D0\u05E8|\u05DE\u05E8\u05E5|\u05D0\u05E4\u05E8\u05D9\u05DC|\u05DE\u05D0\u05D9|\u05D9\u05D5\u05E0\u05D9|\u05D9\u05D5\u05DC\u05D9|\u05D0\u05D5\u05D2\u05D5\u05E1\u05D8|\u05E1\u05E4\u05D8\u05DE\u05D1\u05E8|\u05D0\u05D5\u05E7\u05D8\u05D5\u05D1\u05E8|\u05E0\u05D5\u05D1\u05DE\u05D1\u05E8|\u05D3\u05E6\u05DE\u05D1\u05E8",
			"\u05D9\u05E0\u05D5\u05D0\u05E8|\u05E4\u05D1\u05E8\u05D5\u05D0\u05E8|\u05DE\u05E8\u05E5|\u05D0\u05E4\u05E8\u05D9\u05DC|\u05DE\u05D0\u05D9|\u05D9\u05D5\u05E0\u05D9|\u05D9\u05D5\u05DC\u05D9|\u05D0\u05D5\u05D2\u05D5\u05E1\u05D8|\u05E1\u05E4\u05D8\u05DE\u05D1\u05E8|\u05D0\u05D5\u05E7\u05D8\u05D5\u05D1\u05E8|\u05E0\u05D5\u05D1\u05DE\u05D1\u05E8|\u05D3\u05E6\u05DE\u05D1\u05E8",
			"\u05D9\u05E0\u05D5|\u05E4\u05D1\u05E8|\u05DE\u05E8\u05E5|\u05D0\u05E4\u05E8|\u05DE\u05D0\u05D9|\u05D9\u05D5\u05E0|\u05D9\u05D5\u05DC|\u05D0\u05D5\u05D2|\u05E1\u05E4\u05D8|\u05D0\u05D5\u05E7|\u05E0\u05D5\u05D1|\u05D3\u05E6\u05DE",
			"\u05D9\u05D5\u05DD\u00A0\u05E8\u05D0\u05E9\u05D5\u05DF|\u05D9\u05D5\u05DD\u00A0\u05E9\u05E0\u05D9|\u05D9\u05D5\u05DD\u00A0\u05E9\u05DC\u05D9\u05E9\u05D9|\u05D9\u05D5\u05DD\u00A0\u05E8\u05D1\u05D9\u05E2\u05D9|\u05D9\u05D5\u05DD\u00A0\u05D7\u05DE\u05D9\u05E9\u05D9|\u05D9\u05D5\u05DD\u00A0\u05E9\u05D9\u05E9\u05D9|\u05E9\u05D1\u05EA",
			"\u05D9\u05D5\u05DD\u00A0\u05D0|\u05D9\u05D5\u05DD\u00A0\u05D1|\u05D9\u05D5\u05DD\u00A0\u05D2|\u05D9\u05D5\u05DD\u00A0\u05D3|\u05D9\u05D5\u05DD\u00A0\u05D4|\u05D9\u05D5\u05DD\u00A0\u05D5|\u05E9\u05D1\u05EA",
			"\u05D0|\u05D1|\u05D2|\u05D3|\u05D4|\u05D5|\u05E9",
			"0"
		],
		[
			"ar-EG",
			"dd MMMM, yyyy hh:mm:ss a",
			"04 \u0645\u0627\u0631\u0633, 2005 01:06:07 \u0635",
			"25 \u0646\u0648\u0641\u0645\u0628\u0631, 2013 01:45:56 \u0645",
			"dd/MM/yyyy hh:mm a",
			"04/03/2005 01:06 \u0635",
			"25/11/2013 01:45 \u0645",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u0627\u0644\u0623\u062D\u062F|\u0627\u0644\u0625\u062B\u0646\u064A\u0646|\u0627\u0644\u062B\u0644\u0627\u062B\u0627\u0621|\u0627\u0644\u0623\u0631\u0628\u0639\u0627\u0621|\u0627\u0644\u062E\u0645\u064A\u0633|\u0627\u0644\u062C\u0645\u0639\u0629|\u0627\u0644\u0633\u0628\u062A",
			"\u0627\u0644\u0623\u062D\u062F|\u0627\u0644\u0625\u062B\u0646\u064A\u0646|\u0627\u0644\u062B\u0644\u0627\u062B\u0627\u0621|\u0627\u0644\u0623\u0631\u0628\u0639\u0627\u0621|\u0627\u0644\u062E\u0645\u064A\u0633|\u0627\u0644\u062C\u0645\u0639\u0629|\u0627\u0644\u0633\u0628\u062A",
			"\u062D|\u0646|\u062B|\u0631|\u062E|\u062C|\u0633",
			"6"
		],
		[
			"ar-SA",
			"dd MMMM, yyyy hh:mm:ss a",
			"23/\u0645\u062D\u0631\u0645/1426 01:06:07 \u0635",
			"22/\u0645\u062D\u0631\u0645/1435 01:45:56 \u0645",
			"dd/MM/yyyy hh:mm a",
			"23/01/26 01:06 \u0635",
			"22/01/35 01:45 \u0645",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u064A\u0646\u0627\u064A\u0631|\u0641\u0628\u0631\u0627\u064A\u0631|\u0645\u0627\u0631\u0633|\u0623\u0628\u0631\u064A\u0644|\u0645\u0627\u064A\u0648|\u064A\u0648\u0646\u064A\u0648|\u064A\u0648\u0644\u064A\u0648|\u0623\u063A\u0633\u0637\u0633|\u0633\u0628\u062A\u0645\u0628\u0631|\u0623\u0643\u062A\u0648\u0628\u0631|\u0646\u0648\u0641\u0645\u0628\u0631|\u062F\u064A\u0633\u0645\u0628\u0631",
			"\u0627\u0644\u0623\u062D\u062F|\u0627\u0644\u0625\u062B\u0646\u064A\u0646|\u0627\u0644\u062B\u0644\u0627\u062B\u0627\u0621|\u0627\u0644\u0623\u0631\u0628\u0639\u0627\u0621|\u0627\u0644\u062E\u0645\u064A\u0633|\u0627\u0644\u062C\u0645\u0639\u0629|\u0627\u0644\u0633\u0628\u062A",
			"\u0627\u0644\u0623\u062D\u062F|\u0627\u0644\u0625\u062B\u0646\u064A\u0646|\u0627\u0644\u062B\u0644\u0627\u062B\u0627\u0621|\u0627\u0644\u0623\u0631\u0628\u0639\u0627\u0621|\u0627\u0644\u062E\u0645\u064A\u0633|\u0627\u0644\u062C\u0645\u0639\u0629|\u0627\u0644\u0633\u0628\u062A",
			"\u062D|\u0646|\u062B|\u0631|\u062E|\u062C|\u0633",
			"0"
		],
		[
			"fa-IR",
			"EEEE, dd MMMM yyyy hh:mm:ss a",
			"\u062C\u0645\u0639\u0647, 14 \u0627\u0633\u0641\u0646\u062F 1383 01:06:07 \u0642.\u0638",
			"\u062F\u0648\u0634\u0646\u0628\u0647, 4 \u0622\u0630\u0631 1392 01:45:56 \u0628.\u0638",
			"dd/MM/yyyy hh:mm a",
			"14/12/1383 01:06 \u0642.\u0638",
			"04/09/1392 01:45 \u0628.\u0638",
			"\u0698\u0627\u0646\u0648\u064A\u0647|\u0641\u0648\u0631\u064A\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u064A\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u064A\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u064F\u0643\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"\u0698\u0627\u0646\u0648\u064A\u0647|\u0641\u0648\u0631\u064A\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u064A\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u064A\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u064F\u0643\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"\u0698\u0627\u0646\u0648\u064A\u0647|\u0641\u0648\u0631\u064A\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u064A\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u064A\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u064F\u0643\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"\u064A\u0643\u0634\u0646\u0628\u0647|\u062F\u0648\u0634\u0646\u0628\u0647|\u0633\u0647\u00A0\u0634\u0646\u0628\u0647|\u0686\u0647\u0627\u0631\u0634\u0646\u0628\u0647|\u067E\u0646\u062C\u0634\u0646\u0628\u0647|\u062C\u0645\u0639\u0647|\u0634\u0646\u0628\u0647",
			"\u064A\u0643\u0634\u0646\u0628\u0647|\u062F\u0648\u0634\u0646\u0628\u0647|\u0633\u0647\u00A0\u0634\u0646\u0628\u0647|\u0686\u0647\u0627\u0631\u0634\u0646\u0628\u0647|\u067E\u0646\u062C\u0634\u0646\u0628\u0647|\u062C\u0645\u0639\u0647|\u0634\u0646\u0628\u0647",
			"\u06CC|\u062F|\u0633|\u0686|\u067E|\u062C|\u0634",
			"6"
		],
		[
			"ps-AF",
			"EEEE \u062F yyyy \u062F MMMM d H:mm:ss",
			"14 \u0643\u0628 1383 1:06:07",
			"4 \u0644\u064A\u0646\u062F\u06CD 1392 13:45:56",
			"yyyy/M/d H:mm",
			"1383/12/14 1:06",
			"1392/9/4 13:45",
			"\u062C\u0646\u0648\u0631\u064A|\u0641\u06D0\u0628\u0631\u0648\u0631\u064A|\u0645\u0627\u0631\u0686|\u0627\u067E\u0631\u06CC\u0644|\u0645\u06CD|\u062C\u0648\u0646|\u062C\u0648\u0644\u0627\u06CC|\u0627\u06AF\u0633\u062A|\u0633\u067E\u062A\u0645\u0628\u0631|\u0627\u06A9\u062A\u0648\u0628\u0631|\u0646\u0648\u0645\u0628\u0631|\u062F\u0633\u0645\u0628\u0631",
			"\u062C\u0646\u0648\u0631\u064A|\u0641\u06D0\u0628\u0631\u0648\u0631\u064A|\u0645\u0627\u0631\u0686|\u0627\u067E\u0631\u06CC\u0644|\u0645\u06CD|\u062C\u0648\u0646|\u062C\u0648\u0644\u0627\u06CC|\u0627\u06AF\u0633\u062A|\u0633\u067E\u062A\u0645\u0628\u0631|\u0627\u06A9\u062A\u0648\u0628\u0631|\u0646\u0648\u0645\u0628\u0631|\u062F\u0633\u0645\u0628\u0631",
			"\u062C\u0646\u0648\u0631\u064A|\u0641\u0628\u0631\u0648\u0631\u064A|\u0645\u0627\u0631\u0686|\u0627\u067E\u0631\u06CC\u0644|\u0645\u06CD|\u062C\u0648\u0646|\u062C\u0648\u0644\u0627\u06CC|\u0627\u06AF\u0633\u062A|\u0633\u067E\u062A\u0645\u0628\u0631|\u0627\u06A9\u062A\u0648\u0628\u0631|\u0646\u0648\u0645\u0628\u0631|\u062F\u0633\u0645\u0628\u0631",
			"\u064A\u0648\u0646\u06CD|\u062F\u0648\u0646\u06CD|\u062F\u0631\u06D0\u0646\u06CD|\u0685\u0644\u0631\u0646\u06CD|\u067E\u064A\u0646\u0681\u0646\u06CD|\u062C\u0645\u0639\u0647|\u0627\u0648\u0646\u06CD",
			"\u064A\u0648\u0646\u06CD|\u062F\u0648\u0646\u06CD|\u062F\u0631\u06D0\u0646\u06CD|\u0685\u0644\u0631\u0646\u06CD|\u067E\u064A\u0646\u0681\u0646\u06CD|\u062C\u0645\u0639\u0647|\u0627\u0648\u0646\u06CD",
			"\u064A\u0648\u0646\u06CD|\u062F\u0648\u0646\u06CD|\u062F\u0631\u06D0\u0646\u06CD|\u0685\u0644\u0631\u0646\u06CD|\u067E\u064A\u0646\u0681\u0646\u06CD|\u062C\u0645\u0639\u0647|\u0627\u0648\u0646\u06CD",
			"6"
		],
		[
			"prs-AF",
			"yyyy, dd, MMMM, EEEE h:mm:ss a",
			"\u062C\u0645\u0639\u0647, 14 \u062D\u0648\u062A 1383 1:06:07 \u063A.\u0645",
			"\u062F\u0648\u0634\u0646\u0628\u0647, 4 \u0642\u0648\u0633 1392 1:45:56 \u063A.\u0648",
			"yyyy/M/d h:mm a",
			"1383/12/14 1:06 \u063A.\u0645",
			"1392/9/4 1:45 \u063A.\u0648",
			"\u062C\u062F\u06CC|\u062F\u0644\u0648|\u062D\u0648\u062A|\u062D\u0645\u0644|\u062B\u0648\u0631|\u062C\u0648\u0632\u0627|\u0633\u0631\u0637\u0627\u0646|\u0627\u0633\u062F|\u0633\u0646\u0628\u0644\u0647|\u0645\u06CC\u0632\u0627\u0646|\u0639\u0642\u0631\u0628|\u0642\u0648\u0633",
			"\u062C\u062F\u06CC|\u062F\u0644\u0648|\u062D\u0648\u062A|\u062D\u0645\u0644|\u062B\u0648\u0631|\u062C\u0648\u0632\u0627|\u0633\u0631\u0637\u0627\u0646|\u0627\u0633\u062F|\u0633\u0646\u0628\u0644\u0647|\u0645\u06CC\u0632\u0627\u0646|\u0639\u0642\u0631\u0628|\u0642\u0648\u0633",
			"\u062C\u062F\u06CC|\u062F\u0644\u0648|\u062D\u0648\u062A|\u062D\u0645\u0644|\u062B\u0648\u0631|\u062C\u0648\u0632\u0627|\u0633\u0631\u0637\u0627\u0646|\u0627\u0633\u062F|\u0633\u0646\u0628\u0644\u0647|\u0645\u06CC\u0632\u0627\u0646|\u0639\u0642\u0631\u0628|\u0642\u0648\u0633",
			"\u06CC\u06A9\u0634\u0646\u0628\u0647|\u062F\u0648\u0634\u0646\u0628\u0647|\u0633\u0647\u200C \u0634\u0646\u0628\u0647|\u0686\u0647\u0627\u0631 \u0634\u0646\u0628\u0647|\u067E\u0646\u062C\u0634\u0646\u0628\u0647|\u062C\u0645\u0639\u0647|\u0634\u0646\u0628\u0647",
			"\u06CC\u06A9\u0634\u0646\u0628\u0647|\u062F\u0648\u0634\u0646\u0628\u0647|\u0633\u0647\u200C \u0634\u0646\u0628\u0647|\u0686\u0647\u0627\u0631 \u0634\u0646\u0628\u0647|\u067E\u0646\u062C\u0634\u0646\u0628\u0647|\u062C\u0645\u0639\u0647|\u0634\u0646\u0628\u0647",
			"\u06CC|\u062F|\u0633|\u0686|\u067E|\u062C|\u0634",
			"6"
		],
		[
			"uz-Arab-AF",
			"yyyy \u0646\u0686\u06CC \u06CC\u06CC\u0644 d \u0646\u0686\u06CC MMMM EEEE \u06A9\u0648\u0646\u06CC H:mm:ss",
			"\u062C\u0645\u0639\u0647 14 \u062D\u0648\u062A 1383 1:06:07",
			"\u062F\u0648\u0634\u0646\u0628\u0647 4 \u0642\u0648\u0633 1392 13:45:56",
			"yyyy/M/d H:mm",
			"14/12 1383 1:06",
			"04/09 1392 13:45",
			"\u062C\u0646\u0648\u0631\u06CC|\u0641\u0628\u0631\u0648\u0631\u06CC|\u0645\u0627\u0631\u0686|\u0627\u067E\u0631\u06CC\u0644|\u0645\u06CC|\u062C\u0648\u0646|\u062C\u0648\u0644\u0627\u06CC|\u0627\u06AF\u0633\u062A|\u0633\u067E\u062A\u0645\u0628\u0631|\u0627\u06A9\u062A\u0648\u0628\u0631|\u0646\u0648\u0645\u0628\u0631|\u062F\u0633\u0645\u0628\u0631",
			"\u062C\u0646\u0648\u0631\u06CC|\u0641\u0628\u0631\u0648\u0631\u06CC|\u0645\u0627\u0631\u0686|\u0627\u067E\u0631\u06CC\u0644|\u0645\u06CC|\u062C\u0648\u0646|\u062C\u0648\u0644\u0627\u06CC|\u0627\u06AF\u0633\u062A|\u0633\u067E\u062A\u0645\u0628\u0631|\u0627\u06A9\u062A\u0648\u0628\u0631|\u0646\u0648\u0645\u0628\u0631|\u062F\u0633\u0645\u0628\u0631",
			"\u062C\u0646\u0648|\u0641\u0628\u0631|\u0645\u0627\u0631|\u0627\u067E\u0631|\u0645\u06CC|\u062C\u0648\u0646|\u062C\u0648\u0644|\u0627\u06AF\u0633|\u0633\u067E\u062A|\u0627\u06A9\u062A|\u0646\u0648\u0645|\u062F\u0633\u0645",
			"\u06CC\u06A9\u0634\u0646\u0628\u0647|\u062F\u0648\u0634\u0646\u0628\u0647|\u0633\u0647\u200C\u0634\u0646\u0628\u0647|\u0686\u0647\u0627\u0631\u0634\u0646\u0628\u0647|\u067E\u0646\u062C\u0634\u0646\u0628\u0647|\u062C\u0645\u0639\u0647|\u0634\u0646\u0628\u0647",
			"\u06CC.|\u062F.|\u0633.|\u0686.|\u067E.|\u062C.|\u0634.",
			"\u06CC.|\u062F.|\u0633.|\u0686.|\u067E.|\u062C.|\u0634.",
			"6"
		],
		[
			"ku-Arab-IR",
			"yyyy MMMM d, EEEE HH:mm:ss",
			"\u062C\u0645\u0639\u0647, 14 \u0627\u0633\u0641\u0646\u062F 1383 01:06:07",
			"\u062F\u0648\u0634\u0646\u0628\u0647, 4 \u0622\u0630\u0631 1392 13:45:56",
			"yyyy-MM-dd HH:mm",
			"14/12/1383 01:06",
			"04/09/1392 13:45",
			"\u06A9\u0627\u0646\u0648\u0648\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u0634\u0648\u0628\u0627\u062A|\u0626\u0627\u0632\u0627\u0631|\u0646\u06CC\u0633\u0627\u0646|\u0626\u0627\u06CC\u0627\u0631|\u062D\u0648\u0632\u06D5\u06CC\u0631\u0627\u0646|\u062A\u06D5\u0645\u0648\u0648\u0632|\u0626\u0627\u0628|\u0626\u06D5\u06CC\u0644\u0648\u0648\u0644|\u062A\u0634\u0631\u06CC\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645|\u062A\u0634\u0631\u06CC\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u06A9\u0627\u0646\u0648\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645",
			"\u06A9\u0627\u0646\u0648\u0648\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u0634\u0648\u0628\u0627\u062A|\u0626\u0627\u0632\u0627\u0631|\u0646\u06CC\u0633\u0627\u0646|\u0626\u0627\u06CC\u0627\u0631|\u062D\u0648\u0632\u06D5\u06CC\u0631\u0627\u0646|\u062A\u06D5\u0645\u0648\u0648\u0632|\u0626\u0627\u0628|\u0626\u06D5\u06CC\u0644\u0648\u0648\u0644|\u062A\u0634\u0631\u06CC\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645|\u062A\u0634\u0631\u06CC\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u06A9\u0627\u0646\u0648\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645",
			"\u06A9\u0627\u0646\u0648\u0648\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u0634\u0648\u0628\u0627\u062A|\u0626\u0627\u0632\u0627\u0631|\u0646\u06CC\u0633\u0627\u0646|\u0626\u0627\u06CC\u0627\u0631|\u062D\u0648\u0632\u06D5\u06CC\u0631\u0627\u0646|\u062A\u06D5\u0645\u0648\u0648\u0632|\u0626\u0627\u0628|\u0626\u06D5\u06CC\u0644\u0648\u0648\u0644|\u062A\u0634\u0631\u06CC\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645|\u062A\u0634\u0631\u06CC\u0646\u06CC \u062F\u0648\u0648\u06D5\u0645|\u06A9\u0627\u0646\u0648\u0646\u06CC \u06CC\u06D5\u06A9\u06D5\u0645",
			"\u06CC\u06D5\u06A9\u0634\u06D5\u0645\u0645\u06D5|\u062F\u0648\u0648\u0634\u06D5\u0645\u0645\u06D5|\u0633\u06CE\u0634\u06D5\u0645\u0645\u06D5|\u0686\u0648\u0627\u0631\u0634\u06D5\u0645\u0645\u06D5|\u067E\u06CE\u0646\u062C\u0634\u06D5\u0645\u0645\u06D5|\u06BE\u06D5\u06CC\u0646\u06CC|\u0634\u06D5\u0645\u0645\u06D5",
			"\u06CC\u06D5\u06A9\u0634\u06D5\u0645\u0645\u06D5|\u062F\u0648\u0648\u0634\u06D5\u0645\u0645\u06D5|\u0633\u06CE\u0634\u06D5\u0645\u0645\u06D5|\u0686\u0648\u0627\u0631\u0634\u06D5\u0645\u0645\u06D5|\u067E\u06CE\u0646\u062C\u0634\u06D5\u0645\u0645\u06D5|\u06BE\u06D5\u06CC\u0646\u06CC|\u0634\u06D5\u0645\u0645\u06D5",
			"\u0661\u0634|\u0662\u0634|\u0663\u0634|\u0664\u0634|\u0665\u0634|\u06BE|\u0634",
			"6"
		],
		[
			"mzn-IR",
			"yyyy MMMM d, EEEE HH:mm:ss",
			"\u062C\u0645\u0639\u0647, 14 \u0627\u0633\u0641\u0646\u062F 1383 01:06:07",
			"\u062F\u0648\u0634\u0646\u0628\u0647, 4 \u0622\u0630\u0631 1392 13:45:56",
			"yyyy-MM-dd HH:mm",
			"14/12/1383 01:06",
			"04/09/1392 13:45",
			"\u0698\u0627\u0646\u0648\u06CC\u0647|\u0641\u0648\u0631\u06CC\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u06CC\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u06CC\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u06A9\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"\u0698\u0627\u0646\u0648\u06CC\u0647|\u0641\u0648\u0631\u06CC\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u06CC\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u06CC\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u06A9\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"\u0698\u0627\u0646\u0648\u06CC\u0647|\u0641\u0648\u0631\u06CC\u0647|\u0645\u0627\u0631\u0633|\u0622\u0648\u0631\u06CC\u0644|\u0645\u0647|\u0698\u0648\u0626\u0646|\u0698\u0648\u0626\u06CC\u0647|\u0627\u0648\u062A|\u0633\u067E\u062A\u0627\u0645\u0628\u0631|\u0627\u06A9\u062A\u0628\u0631|\u0646\u0648\u0627\u0645\u0628\u0631|\u062F\u0633\u0627\u0645\u0628\u0631",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"6"
		],
		[
			"th-TH",
			"'\u0E27\u0E31\u0E19'EEEE'\u0E17\u0E35\u0E48' d MMMM yyyy H:mm:ss",
			"4 \u0E21\u0E35\u0E19\u0E32\u0E04\u0E21 2548 1:06:07",
			"25 \u0E1E\u0E24\u0E28\u0E08\u0E34\u0E01\u0E32\u0E22\u0E19 2556 13:45:56",
			"d/M/yyyy H:mm",
			"4/3/2548 1:06",
			"25/11/2556 13:45",
			"\u0E21\u0E01\u0E23\u0E32\u0E04\u0E21|\u0E01\u0E38\u0E21\u0E20\u0E32\u0E1E\u0E31\u0E19\u0E18\u0E4C|\u0E21\u0E35\u0E19\u0E32\u0E04\u0E21|\u0E40\u0E21\u0E29\u0E32\u0E22\u0E19|\u0E1E\u0E24\u0E29\u0E20\u0E32\u0E04\u0E21|\u0E21\u0E34\u0E16\u0E38\u0E19\u0E32\u0E22\u0E19|\u0E01\u0E23\u0E01\u0E0E\u0E32\u0E04\u0E21|\u0E2A\u0E34\u0E07\u0E2B\u0E32\u0E04\u0E21|\u0E01\u0E31\u0E19\u0E22\u0E32\u0E22\u0E19|\u0E15\u0E38\u0E25\u0E32\u0E04\u0E21|\u0E1E\u0E24\u0E28\u0E08\u0E34\u0E01\u0E32\u0E22\u0E19|\u0E18\u0E31\u0E19\u0E27\u0E32\u0E04\u0E21",
			"\u0E21\u0E01\u0E23\u0E32\u0E04\u0E21|\u0E01\u0E38\u0E21\u0E20\u0E32\u0E1E\u0E31\u0E19\u0E18\u0E4C|\u0E21\u0E35\u0E19\u0E32\u0E04\u0E21|\u0E40\u0E21\u0E29\u0E32\u0E22\u0E19|\u0E1E\u0E24\u0E29\u0E20\u0E32\u0E04\u0E21|\u0E21\u0E34\u0E16\u0E38\u0E19\u0E32\u0E22\u0E19|\u0E01\u0E23\u0E01\u0E0E\u0E32\u0E04\u0E21|\u0E2A\u0E34\u0E07\u0E2B\u0E32\u0E04\u0E21|\u0E01\u0E31\u0E19\u0E22\u0E32\u0E22\u0E19|\u0E15\u0E38\u0E25\u0E32\u0E04\u0E21|\u0E1E\u0E24\u0E28\u0E08\u0E34\u0E01\u0E32\u0E22\u0E19|\u0E18\u0E31\u0E19\u0E27\u0E32\u0E04\u0E21",
			"\u0E21.\u0E04.|\u0E01.\u0E1E.|\u0E21\u0E35.\u0E04.|\u0E40\u0E21.\u0E22.|\u0E1E.\u0E04.|\u0E21\u0E34.\u0E22.|\u0E01.\u0E04.|\u0E2A.\u0E04.|\u0E01.\u0E22.|\u0E15.\u0E04.|\u0E1E.\u0E22.|\u0E18.\u0E04.",
			"\u0E2D\u0E32\u0E17\u0E34\u0E15\u0E22\u0E4C|\u0E08\u0E31\u0E19\u0E17\u0E23\u0E4C|\u0E2D\u0E31\u0E07\u0E04\u0E32\u0E23|\u0E1E\u0E38\u0E18|\u0E1E\u0E24\u0E2B\u0E31\u0E2A\u0E1A\u0E14\u0E35|\u0E28\u0E38\u0E01\u0E23\u0E4C|\u0E40\u0E2A\u0E32\u0E23\u0E4C",
			"\u0E2D\u0E32.|\u0E08.|\u0E2D.|\u0E1E.|\u0E1E\u0E24.|\u0E28.|\u0E2A.",
			"\u0E2D\u0E32|\u0E08|\u0E2D|\u0E1E|\u0E1E\u0E24|\u0E28|\u0E2A",
			"1"
		],
		[
			"yo-NG",
			"EEEE, d MMM yyyy H:m:s",
			"\u1ECCj\u1ECD\u0301 \u1EB8t\u00EC, 4 \u1EB8r\u1EB9\u0300n 2005 1:6:7",
			"\u1ECCj\u1ECD\u0301 Aj\u00E9, 25 B\u00E9l 2013 13:45:56",
			"d/M/yyyy H:m:s",
			"4/3/2005 1:6",
			"25/11/2013 13:45",
			"\u1E62\u1EB9\u0301r\u1EB9\u0301|\u00C8r\u00E8l\u00E8|\u1EB8r\u1EB9\u0300n\u00E0|\u00CCgb\u00E9|\u1EB8\u0300bibi|\u00D2k\u00FAdu|Ag\u1EB9m\u1ECD|\u00D2g\u00FAn|Owewe|\u1ECC\u0300w\u00E0r\u00E0|B\u00E9l\u00FA|\u1ECC\u0300p\u1EB9\u0300",
			"O\u1E63\u00F9 \u1E62\u1EB9\u0301r\u1EB9\u0301|O\u1E63\u00F9 \u00C8r\u00E8l\u00E8|O\u1E63\u00F9 \u1EB8r\u1EB9\u0300n\u00E0|O\u1E63\u00F9 \u00CCgb\u00E9|O\u1E63\u00F9 \u1EB8\u0300bibi|O\u1E63\u00F9 \u00D2k\u00FAdu|O\u1E63\u00F9 Ag\u1EB9m\u1ECD|O\u1E63\u00F9 \u00D2g\u00FAn|O\u1E63\u00F9 Owewe|O\u1E63\u00F9 \u1ECC\u0300w\u00E0r\u00E0|O\u1E63\u00F9 B\u00E9l\u00FA|O\u1E63\u00F9 \u1ECC\u0300p\u1EB9\u0300",
			"\u1E62\u1EB9\u0301|\u00C8r|\u1EB8r|\u00CCg|\u1EB8\u0300b|\u00D2k|Ag|\u00D2g|Ow|\u1ECC\u0300w|B\u00E9|\u1ECC\u0300p",
			"\u1ECCj\u1ECD\u0301 \u00C0\u00ECk\u00FA|\u1ECCj\u1ECD\u0301 Aj\u00E9|\u1ECCj\u1ECD\u0301 \u00CCs\u1EB9\u0301gun|\u1ECCj\u1ECD\u0301r\u00FA|\u1ECCj\u1ECD\u0301b\u1ECD|\u1ECCj\u1ECD\u0301 \u1EB8t\u00EC|\u1ECCj\u1ECD\u0301 \u00C0b\u00E1m\u1EB9\u0301ta",
			"\u00C0\u00ECk|Aj|\u00CCs\u1EB9\u0301g|\u1ECCj\u1ECD\u0301r|\u1ECCj\u1ECD\u0301b|\u1EB8t|\u00C0b\u00E1m",
			"\u00C0\u00ECk\u00FA|Aj\u00E9|\u00CCs\u1EB9\u0301gun|\u1ECCj\u1ECD\u0301r\u00FA|\u1ECCj\u1ECD\u0301b\u1ECD|\u1EB8t\u00EC|\u00C0b\u00E1m\u1EB9\u0301ta",
			"1"
		],
		[
			"oc-FR",
			"EEEE d MMMM' de 'yyyy HH.mm.ss",
			"divendres 4 de mar\u00E7 de 2005 01.06.07",
			"diluns 25 de novembre de 2013 13.45.56",
			"dd/MM/yyyy HH.mm",
			"04/03/2005 01 h 06",
			"25/11/2013 13 h 45",
			"geni\u00E8r|febri\u00E8r|mar\u00E7|abril|mai|junh|julhet|agost|setembre|octobre|novembre|decembre",
			"de geni\u00E8r|de febri\u00E8r|de mar\u00E7|d'abril|de mai|de junh|de julhet|d'agost|de setembre|d'octobre|de novembre|de decembre",
			"gen.|feb.|mar\u00E7|abr.|mai|junh|julh|ag.|set.|oct.|nov.|dec.",
			"dimenge|diluns|dimarts|dim\u00E8cres|dij\u00F2us|divendres|dissabte",
			"dg.|dl.|dma.|dmc.|dj.|dv.|ds.",
			"dg|dl|da|dc|dj|dv|ds",
			"1"
		],
		[
			"hsb-DE",
			"EEEE, d. MMMM yyyy H:mm:ss",
			"pjatk, 4. m\u011Brca 2005 1:06:07",
			"p\u00F3nd\u017Aela, 25. nowembra 2013 13:45:56",
			"d.M.yyyy H:mm",
			"4.3.2005 1:06 hod\u017A.",
			"25.11.2013 13:45 hod\u017A.",
			"januar|februar|m\u011Brc|apryl|meja|junij|julij|awgust|september|oktober|nowember|december",
			"januara|februara|m\u011Brca|apryla|meje|junija|julija|awgusta|septembra|oktobra|nowembra|decembra",
			"jan|feb|m\u011Br|apr|mej|jun|jul|awg|sep|okt|now|dec",
			"njed\u017Aela|p\u00F3nd\u017Aela|wutora|srjeda|\u0161tw\u00F3rtk|pjatk|sobota",
			"nje|p\u00F3n|wut|srj|\u0161tw|pja|sob",
			"nj|p\u00F3|wu|sr|\u0161t|pj|so",
			"1"
		],
		[
			"bin-NG",
			"EEEE, MMMM dd, yyyy h:mm:ss a",
			"Friday, March 04, 2005 1:06:07 AM",
			"Monday, November 25, 2013 1:45:56 PM",
			"d/M/yyyy h:mm a",
			"4/3/2005 1:06AM",
			"25/11/2013 1:45PM",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"January|February|March|April|May|June|July|August|September|October|November|December",
			"Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec",
			"Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday",
			"Sun|Mon|Tue|Wed|Thu|Fri|Sat",
			"Su|Mo|Tu|We|Th|Fr|Sa",
			"0"
		],
		[
			"nds-DE",
			"EEEE, 'de' d. MMMM yyyy 'Klock' H.mm:ss",
			"Freedag, de 4. M\u00E4rz 2005 Klock 1.06:07",
			"Maandag, de 25. November 2013 Klock 13.45:56",
			"d.MM.yyyy 'Klock' H.mm",
			"4.03.2005 Kl. 1.06",
			"25.11.2013 Kl. 13.45",
			"Januaar|Februaar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktover|November|Dezember",
			"Januaar|Februaar|M\u00E4rz|April|Mai|Juni|Juli|August|September|Oktover|November|Dezember",
			"Jan.|Feb.|M\u00E4rz|Apr.|Mai|Juni|Juli|Aug.|Sep.|Okt.|Nov.|Dez.",
			"S\u00FCnndag|Maandag|Dingsdag|Middeweken|Dunnersdag|Freedag|S\u00FCnnavend",
			"S\u00FC.|Ma.|Di.|Mi.|Du.|Fr.|Sa.",
			"S\u00FC.|Ma.|Di.|Mi.|Du.|Fr.|Sa.",
			"1"
		],
		[
			"dz-BT",
			"EEEE, \u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F63\u0F7C\u0F0Byyyy MMMM \u0F5A\u0F7A\u0F66\u0F0Bdd \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0Bh:mm:ss a",
			"\u0F42\u0F5F\u0F60\u0F0B\u0F66\u0FA4\u0F7A\u0F53\u0F0B\u0F54\u0F0B, \u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F63\u0F7C\u0F0B2005 \u0F5F\u0FB3\u0F0B\u0F42\u0F66\u0F74\u0F58\u0F0B\u0F54\u0F0B \u0F5A\u0F7A\u0F66\u0F0B04 \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0B1:06:07 \u0F66\u0F94\u0F0B\u0F46\u0F0B",
			"\u0F42\u0F5F\u0F60\u0F0B\u0F58\u0F72\u0F42\u0F0B\u0F51\u0F58\u0F62\u0F0B, \u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F63\u0F7C\u0F0B2013 \u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F42\u0F45\u0F72\u0F42\u0F0B\u0F54\u0F0B \u0F5A\u0F7A\u0F66\u0F0B25 \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0B1:45:56 \u0F55\u0FB1\u0F72\u0F0B\u0F46\u0F0B",
			"yyyy-MM-dd \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0Bh:mm a",
			"2005-03-04 \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0B 1 \u0F66\u0F90\u0F62\u0F0B\u0F58\u0F0B 06 \u0F66\u0F94\u0F0B\u0F46\u0F0B",
			"2013-11-25 \u0F46\u0F74\u0F0B\u0F5A\u0F7C\u0F51\u0F0B 1 \u0F66\u0F90\u0F62\u0F0B\u0F58\u0F0B 45 \u0F55\u0FB1\u0F72\u0F0B\u0F46\u0F0B",
			"\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F51\u0F44\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F42\u0F49\u0F72\u0F66\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F42\u0F66\u0F74\u0F58\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F5E\u0F72\u0F0B\u0F54|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F63\u0F94\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F51\u0FB2\u0F74\u0F42\u0F0B\u0F54|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F51\u0F74\u0F53\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F62\u0F92\u0FB1\u0F51\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F51\u0F42\u0F74\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F42\u0F45\u0F72\u0F42\u0F0B\u0F54\u0F0B|\u0F66\u0FA4\u0FB1\u0F72\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F42\u0F49\u0F72\u0F66\u0F0B\u0F54\u0F0B",
			"\u0F5F\u0FB3\u0F0B\u0F51\u0F44\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F42\u0F49\u0F72\u0F66\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F42\u0F66\u0F74\u0F58\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F56\u0F5E\u0F72\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F63\u0F94\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F51\u0FB2\u0F74\u0F42\u0F0B\u0F54|\u0F5F\u0FB3\u0F0B\u0F56\u0F51\u0F74\u0F53\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F56\u0F62\u0F92\u0FB1\u0F51\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F51\u0F42\u0F74\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F42\u0F45\u0F72\u0F42\u0F0B\u0F54\u0F0B|\u0F5F\u0FB3\u0F0B\u0F56\u0F45\u0F74\u0F0B\u0F42\u0F49\u0F72\u0F66\u0F0B\u0F54\u0F0B",
			"\u0F5F\u0FB3\u0F0B\u0F21|\u0F5F\u0FB3\u0F0B\u0F22|\u0F5F\u0FB3\u0F0B\u0F23|\u0F5F\u0FB3\u0F0B\u0F24|\u0F5F\u0FB3\u0F0B\u0F25|\u0F5F\u0FB3\u0F0B\u0F26|\u0F5F\u0FB3\u0F0B\u0F27|\u0F5F\u0FB3\u0F0B\u0F28|\u0F5F\u0FB3\u0F0B\u0F29|\u0F5F\u0FB3\u0F0B\u0F21\u0F20|\u0F5F\u0FB3\u0F0B\u0F21\u0F21|\u0F5F\u0FB3\u0F0B\u0F21\u0F22",
			"\u0F42\u0F5F\u0F60\u0F0B\u0F5F\u0FB3\u0F0B\u0F56\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F58\u0F72\u0F42\u0F0B\u0F51\u0F58\u0F62\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F63\u0FB7\u0F42\u0F0B\u0F54\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F55\u0F74\u0F62\u0F0B\u0F56\u0F74\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F54\u0F0B\u0F66\u0F44\u0F66\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F66\u0FA4\u0F7A\u0F53\u0F0B\u0F54\u0F0B|\u0F42\u0F5F\u0F60\u0F0B\u0F49\u0F72\u0F0B\u0F58\u0F0B",
			"\u0F5F\u0FB3\u0F0B|\u0F58\u0F72\u0F62\u0F0B|\u0F63\u0FB7\u0F42\u0F0B|\u0F55\u0F74\u0F62\u0F0B|\u0F66\u0F44\u0F66\u0F0B|\u0F66\u0FA4\u0F7A\u0F53\u0F0B|\u0F49\u0F72\u0F0B",
			"\u0F5F\u0FB3\u0F0B|\u0F58\u0F72\u0F62\u0F0B|\u0F63\u0FB7\u0F42\u0F0B|\u0F55\u0F74\u0F62\u0F0B|\u0F66\u0F44\u0F66\u0F0B|\u0F66\u0FA4\u0F7A\u0F53\u0F0B|\u0F49\u0F72\u0F0B",
			"0"
		],
		[
			"ccp-Cakm-BD",
			"EEEE, d MMMM, yyyy h:mm:ss a",
			"\u{11125}\u{1112A}\u{11107}\u{11134}\u{11107}\u{1112E}\u{11122}\u{11134}\u{1111D}\u{11122}\u{11134}, 4 \u{1111F}\u{11122}\u{11134}\u{1110C}\u{11127}, 2005 1:06:07 AM",
			"\u{11125}\u{11127}\u{1111F}\u{11134}\u{1111D}\u{11122}\u{11134}, 25 \u{1111A}\u{11127}\u{1111E}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}, 2013 1:45:56 PM",
			"d/M/yyyy h:mm a",
			"4/3/2005 1:06 AM",
			"25/11/2013 1:45 PM",
			"\u{1110E}\u{1111A}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111C}\u{1112C}\u{1111B}\u{11134}\u{1111D}\u{11133}\u{11122}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111F}\u{11122}\u{11134}\u{1110C}\u{11127}|\u{11103}\u{1112C}\u{1111B}\u{11133}\u{11122}\u{11128}\u{11123}\u{11134}|\u{1111F}\u{1112C}|\u{1110E}\u{1112A}\u{1111A}\u{11134}|\u{1110E}\u{1112A}\u{11123}\u{1112D}|\u{11103}\u{11109}\u{11127}\u{1110C}\u{11134}\u{11111}\u{11134}|\u{11125}\u{1112C}\u{1111B}\u{11134}\u{11111}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11103}\u{11127}\u{11107}\u{11134}\u{11111}\u{1112E}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{1111A}\u{11127}\u{1111E}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11113}\u{11128}\u{11125}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}",
			"\u{1110E}\u{1111A}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111C}\u{1112C}\u{1111B}\u{11134}\u{1111D}\u{11133}\u{11122}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111F}\u{11122}\u{11134}\u{1110C}\u{11127}|\u{11103}\u{1112C}\u{1111B}\u{11133}\u{11122}\u{11128}\u{11123}\u{11134}|\u{1111F}\u{1112C}|\u{1110E}\u{1112A}\u{1111A}\u{11134}|\u{1110E}\u{1112A}\u{11123}\u{1112D}|\u{11103}\u{11109}\u{11127}\u{1110C}\u{11134}\u{11111}\u{11134}|\u{11125}\u{1112C}\u{1111B}\u{11134}\u{11111}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11103}\u{11127}\u{11107}\u{11134}\u{11111}\u{1112C}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{1111A}\u{11127}\u{1111E}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11113}\u{11128}\u{11125}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}",
			"\u{1110E}\u{1111A}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111C}\u{1112C}\u{1111B}\u{11134}\u{1111D}\u{11133}\u{11122}\u{1112A}\u{11120}\u{11122}\u{11128}|\u{1111F}\u{11122}\u{11134}\u{1110C}\u{11127}|\u{11103}\u{1112C}\u{1111B}\u{11133}\u{11122}\u{11128}\u{11123}\u{11134}|\u{1111F}\u{1112C}|\u{1110E}\u{1112A}\u{1111A}\u{11134}|\u{1110E}\u{1112A}\u{11123}\u{1112D}|\u{11103}\u{11109}\u{11127}\u{1110C}\u{11134}\u{11111}\u{11134}|\u{11125}\u{1112C}\u{1111B}\u{11134}\u{11111}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11103}\u{11127}\u{11107}\u{11134}\u{11111}\u{1112E}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{1111A}\u{11127}\u{1111E}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}|\u{11113}\u{11128}\u{11125}\u{1112C}\u{1111F}\u{11134}\u{1111D}\u{11127}\u{11122}\u{11134}",
			"\u{11122}\u{11127}\u{1111D}\u{11128}\u{1111D}\u{11122}\u{11134}|\u{11125}\u{11127}\u{1111F}\u{11134}\u{1111D}\u{11122}\u{11134}|\u{1111F}\u{11127}\u{11101}\u{11109}\u{11127}\u{11123}\u{11134}\u{1111D}\u{11122}\u{11134}|\u{1111D}\u{1112A}\u{11116}\u{11134}\u{1111D}\u{11122}\u{11134}|\u{1111D}\u{11133}\u{11122}\u{11128}\u{11125}\u{1112A}\u{1111B}\u{11134}\u{1111D}\u{11122}\u{11134}|\u{11125}\u{1112A}\u{11107}\u{11134}\u{11107}\u{1112E}\u{11122}\u{11134}\u{1111D}\u{11122}\u{11134}|\u{11125}\u{11127}\u{1111A}\u{11128}\u{1111D}\u{11122}\u{11134}",
			"\u{11122}\u{11127}\u{1111D}\u{11128}|\u{11125}\u{11127}\u{1111F}\u{11134}|\u{1111F}\u{11127}\u{11101}\u{11109}\u{11127}\u{11123}\u{11134}|\u{1111D}\u{1112A}\u{11116}\u{11134}|\u{1111D}\u{11133}\u{11122}\u{11128}\u{11125}\u{1112A}\u{1111B}\u{11134}|\u{11125}\u{1112A}\u{11107}\u{11134}\u{11107}\u{1112E}\u{11122}\u{11134}|\u{11125}\u{11127}\u{1111A}\u{11128}",
			"\u{11122}\u{11127}\u{1111D}\u{11128}|\u{11125}\u{11127}\u{1111F}\u{11134}|\u{1111F}\u{11127}\u{11101}\u{11109}\u{11127}\u{11123}\u{11134}|\u{1111D}\u{1112A}\u{11116}\u{11134}|\u{1111D}\u{11133}\u{11122}\u{11128}\u{11125}\u{1112A}\u{1111B}\u{11134}|\u{11125}\u{1112A}\u{11107}\u{11134}\u{11107}\u{1112E}\u{11122}\u{11134}|\u{11125}\u{11127}\u{1111A}\u{11128}",
			"0"
		],
		[
			"az-Cyrl-AZ",
			"d MMMM yyyy HH:mm:ss",
			"4 \u043C\u0430\u0440\u0442 2005 01:06:07",
			"25 \u043D\u043E\u0458\u0430\u0431\u0440 2013 13:45:56",
			"dd.MM.yyyy HH:mm",
			"04.03.2005 1:06",
			"25.11.2013 13:45",
			"j\u0430\u043D\u0432\u0430\u0440|\u0444\u0435\u0432\u0440\u0430\u043B|\u043C\u0430\u0440\u0442|\u0430\u043F\u0440\u0435\u043B|\u043C\u0430\u0458|\u0438\u0458\u0443\u043D|\u0438\u0458\u0443\u043B|\u0430\u0432\u0433\u0443\u0441\u0442|\u0441\u0435\u043D\u0442\u0458\u0430\u0431\u0440|\u043E\u043A\u0442\u0458\u0430\u0431\u0440|\u043D\u043E\u0458\u0430\u0431\u0440|\u0434\u0435\u043A\u0430\u0431\u0440",
			"\u0458\u0430\u043D\u0432\u0430\u0440|\u0444\u0435\u0432\u0440\u0430\u043B|\u043C\u0430\u0440\u0442|\u0430\u043F\u0440\u0435\u043B|\u043C\u0430\u0458|\u0438\u0458\u0443\u043D|\u0438\u0458\u0443\u043B|\u0430\u0432\u0433\u0443\u0441\u0442|\u0441\u0435\u043D\u0442\u0458\u0430\u0431\u0440|\u043E\u043A\u0442\u0458\u0430\u0431\u0440|\u043D\u043E\u0458\u0430\u0431\u0440|\u0434\u0435\u043A\u0430\u0431\u0440",
			"\u0408\u0430\u043D|\u0424\u0435\u0432|\u041C\u0430\u0440|\u0410\u043F\u0440|\u041C\u0430\u0458|\u0418\u0458\u0443\u043D|\u0418\u0458\u0443\u043B|\u0410\u0432\u0433|\u0421\u0435\u043D|\u041E\u043A\u0442|\u041D\u043E\u044F|\u0414\u0435\u043A",
			"\u0431\u0430\u0437\u0430\u0440|\u0431\u0430\u0437\u0430\u0440\u00A0\u0435\u0440\u0442\u04D9\u0441\u0438|\u0447\u04D9\u0440\u0448\u04D9\u043D\u0431\u04D9\u00A0\u0430\u0445\u0448\u0430\u043C\u044B|\u0447\u04D9\u0440\u0448\u04D9\u043D\u0431\u04D9|\u04B9\u04AF\u043C\u04D9\u00A0\u0430\u0445\u0448\u0430\u043C\u044B|\u04B9\u04AF\u043C\u04D9|\u0448\u04D9\u043D\u0431\u04D9",
			"\u0411|\u0411\u0435|\u0427\u0430|\u0427|\u04B8\u0430|\u04B8|\u0428",
			"\u0411|\u0411\u0435|\u0427\u0430|\u0427|\u04B8\u0430|\u04B8|\u0428",
			"1"
		]
	];

	private static var PATTERNS:Array<{
		pattern:String,
		status:LastOperationStatus,
		text:String,
		first:String,
		second:String
	}> = [
		{pattern: "A", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "B", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "C", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "D", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "D", first: "", second: ""},
		{pattern: "DD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DD", first: "", second: ""},
		{pattern: "DDD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DDD", first: "", second: ""},
		{pattern: "DDDD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DDD", first: "", second: ""},
		{pattern: "DDDDD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DDD", first: "", second: ""},
		{pattern: "DDDDDD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DDD", first: "", second: ""},
		{pattern: "DDDDDDD", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "DDD", first: "", second: ""},
		{pattern: "E", status: LastOperationStatus.NO_ERROR, text: "E", first: "Fri", second: "Mon"},
		{pattern: "EE", status: LastOperationStatus.NO_ERROR, text: "EE", first: "Fri", second: "Mon"},
		{pattern: "EEE", status: LastOperationStatus.NO_ERROR, text: "EEE", first: "Fri", second: "Mon"},
		{pattern: "EEEE", status: LastOperationStatus.NO_ERROR, text: "EEEE", first: "Friday", second: "Monday"},
		{pattern: "EEEEE", status: LastOperationStatus.NO_ERROR, text: "EEEEE", first: "Friday", second: "Monday"},
		{pattern: "EEEEEE", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "EEEE", first: "Friday", second: "Monday"},
		{pattern: "EEEEEEE", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "EEEE", first: "Friday", second: "Monday"},
		{pattern: "F", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FFF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FFFF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FFFFF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FFFFFF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "FFFFFFF", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "F", first: "", second: ""},
		{pattern: "G", status: LastOperationStatus.NO_ERROR, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GGG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GGGG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GGGGG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GGGGGG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "GGGGGGG", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "G", first: "A.D.", second: "A.D."},
		{pattern: "H", status: LastOperationStatus.NO_ERROR, text: "H", first: "1", second: "13"},
		{pattern: "HH", status: LastOperationStatus.NO_ERROR, text: "HH", first: "01", second: "13"},
		{pattern: "HHH", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "HH", first: "01", second: "13"},
		{pattern: "HHHH", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "HH", first: "01", second: "13"},
		{pattern: "HHHHH", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "HH", first: "01", second: "13"},
		{pattern: "HHHHHH", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "HH", first: "01", second: "13"},
		{pattern: "HHHHHHH", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "HH", first: "01", second: "13"},
		{pattern: "I", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "J", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "K", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "K", first: "1", second: "1"},
		{pattern: "KK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "KKK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "KKKK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "KKKKK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "KKKKKK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "KKKKKKK", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "KK", first: "01", second: "01"},
		{pattern: "L", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "M", status: LastOperationStatus.NO_ERROR, text: "M", first: "3", second: "11"},
		{pattern: "MM", status: LastOperationStatus.NO_ERROR, text: "MM", first: "03", second: "11"},
		{pattern: "MMM", status: LastOperationStatus.NO_ERROR, text: "MMM", first: "Mar", second: "Nov"},
		{pattern: "MMMM", status: LastOperationStatus.NO_ERROR, text: "MMMM", first: "March", second: "November"},
		{pattern: "MMMMM", status: LastOperationStatus.NO_ERROR, text: "MMMMM", first: "March", second: "November"},
		{pattern: "MMMMMM", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "MMMM", first: "March", second: "November"},
		{pattern: "MMMMMMM", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "MMMM", first: "March", second: "November"},
		{pattern: "N", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "O", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "P", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "Q", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "Q", first: "", second: ""},
		{pattern: "QQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQ", first: "", second: ""},
		{pattern: "QQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQ", first: "", second: ""},
		{pattern: "QQQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQQ", first: "", second: ""},
		{pattern: "QQQQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQQ", first: "", second: ""},
		{pattern: "QQQQQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQQ", first: "", second: ""},
		{pattern: "QQQQQQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQQ", first: "", second: ""},
		{pattern: "R", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "S", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "S", first: "", second: ""},
		{pattern: "SS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SS", first: "", second: ""},
		{pattern: "SSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SSS", first: "", second: ""},
		{pattern: "SSSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SSSS", first: "", second: ""},
		{pattern: "SSSSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SSSSS", first: "", second: ""},
		{pattern: "SSSSSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SSSSS", first: "", second: ""},
		{pattern: "SSSSSSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "SSSSS", first: "", second: ""},
		{pattern: "T", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "U", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "V", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "W", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WWW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WWWW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WWWWW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WWWWWW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "WWWWWWW", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "W", first: "", second: ""},
		{pattern: "X", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "Y", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "Z", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "Z", first: "", second: ""},
		{pattern: "ZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZ", first: "", second: ""},
		{pattern: "ZZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZZ", first: "", second: ""},
		{pattern: "ZZZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZZZ", first: "", second: ""},
		{pattern: "ZZZZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZZZ", first: "", second: ""},
		{pattern: "ZZZZZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZZZ", first: "", second: ""},
		{pattern: "ZZZZZZZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ZZZZ", first: "", second: ""},
		{pattern: "a", status: LastOperationStatus.NO_ERROR, text: "a", first: "AM", second: "PM"},
		{pattern: "aa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "aaa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "aaaa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "aaaaa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "aaaaaa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "aaaaaaa", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a", first: "AM", second: "PM"},
		{pattern: "b", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "c", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "d", status: LastOperationStatus.NO_ERROR, text: "d", first: "4", second: "25"},
		{pattern: "dd", status: LastOperationStatus.NO_ERROR, text: "dd", first: "04", second: "25"},
		{pattern: "ddd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd", first: "04", second: "25"},
		{pattern: "dddd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd", first: "04", second: "25"},
		{pattern: "ddddd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd", first: "04", second: "25"},
		{pattern: "dddddd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd", first: "04", second: "25"},
		{pattern: "ddddddd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd", first: "04", second: "25"},
		{pattern: "e", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "f", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "g", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "h", status: LastOperationStatus.NO_ERROR, text: "h", first: "1", second: "1"},
		{pattern: "hh", status: LastOperationStatus.NO_ERROR, text: "hh", first: "01", second: "01"},
		{pattern: "hhh", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "hh", first: "01", second: "01"},
		{pattern: "hhhh", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "hh", first: "01", second: "01"},
		{pattern: "hhhhh", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "hh", first: "01", second: "01"},
		{pattern: "hhhhhh", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "hh", first: "01", second: "01"},
		{pattern: "hhhhhhh", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "hh", first: "01", second: "01"},
		{pattern: "i", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "j", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "k", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "k", first: "1", second: "13"},
		{pattern: "kk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "kkk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "kkkk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "kkkkk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "kkkkkk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "kkkkkkk", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "kk", first: "01", second: "13"},
		{pattern: "l", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "m", status: LastOperationStatus.NO_ERROR, text: "m", first: "6", second: "45"},
		{pattern: "mm", status: LastOperationStatus.NO_ERROR, text: "mm", first: "06", second: "45"},
		{pattern: "mmm", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "mm", first: "06", second: "45"},
		{pattern: "mmmm", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "mm", first: "06", second: "45"},
		{pattern: "mmmmm", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "mm", first: "06", second: "45"},
		{pattern: "mmmmmm", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "mm", first: "06", second: "45"},
		{pattern: "mmmmmmm", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "mm", first: "06", second: "45"},
		{pattern: "n", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "o", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "p", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "q", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "r", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "s", status: LastOperationStatus.NO_ERROR, text: "s", first: "7", second: "56"},
		{pattern: "ss", status: LastOperationStatus.NO_ERROR, text: "ss", first: "07", second: "56"},
		{pattern: "sss", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "ss", first: "07", second: "56"},
		{pattern: "ssss", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "ss", first: "07", second: "56"},
		{pattern: "sssss", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "ss", first: "07", second: "56"},
		{pattern: "ssssss", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "ss", first: "07", second: "56"},
		{pattern: "sssssss", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "ss", first: "07", second: "56"},
		{pattern: "t", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "u", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "v", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "v", first: "", second: ""},
		{pattern: "vv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vv", first: "", second: ""},
		{pattern: "vvv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vvv", first: "", second: ""},
		{pattern: "vvvv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vvvv", first: "", second: ""},
		{pattern: "vvvvv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vvvv", first: "", second: ""},
		{pattern: "vvvvvv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vvvv", first: "", second: ""},
		{pattern: "vvvvvvv", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "vvvv", first: "", second: ""},
		{pattern: "w", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "w", first: "", second: ""},
		{pattern: "ww", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "www", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "wwww", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "wwwww", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "wwwwww", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "wwwwwww", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ww", first: "", second: ""},
		{pattern: "x", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "y", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "y", first: "2005", second: "2013"},
		{pattern: "yy", status: LastOperationStatus.NO_ERROR, text: "yy", first: "05", second: "13"},
		{pattern: "yyy", status: LastOperationStatus.NO_ERROR, text: "yyy", first: "2005", second: "2013"},
		{pattern: "yyyy", status: LastOperationStatus.NO_ERROR, text: "yyyy", first: "2005", second: "2013"},
		{pattern: "yyyyy", status: LastOperationStatus.NO_ERROR, text: "yyyyy", first: "2005", second: "2013"},
		{pattern: "yyyyyy", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "yyyyy", first: "2005", second: "2013"},
		{pattern: "yyyyyyy", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "yyyyy", first: "2005", second: "2013"},
		{pattern: "z", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "z", first: "", second: ""},
		{pattern: "zz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zz", first: "", second: ""},
		{pattern: "zzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzz", first: "", second: ""},
		{pattern: "zzzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzzz", first: "", second: ""},
		{pattern: "zzzzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzzz", first: "", second: ""},
		{pattern: "zzzzzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzzz", first: "", second: ""},
		{pattern: "zzzzzzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzzz", first: "", second: ""},
		{pattern: "", status: LastOperationStatus.NO_ERROR, text: "", first: "", second: ""},
		{pattern: " ", status: LastOperationStatus.NO_ERROR, text: " ", first: " ", second: " "},
		{pattern: "'", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "''", first: "'", second: "'"},
		{pattern: "''", status: LastOperationStatus.NO_ERROR, text: "''", first: "'", second: "'"},
		{pattern: "'''", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "''''", first: "''", second: "''"},
		{pattern: "''''", status: LastOperationStatus.NO_ERROR, text: "''''", first: "''", second: "''"},
		{pattern: "'a", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "'a'", first: "a", second: "a"},
		{pattern: "'a'", status: LastOperationStatus.NO_ERROR, text: "'a'", first: "a", second: "a"},
		{pattern: "'a''b'", status: LastOperationStatus.NO_ERROR, text: "'a''b'", first: "a'b", second: "a'b"},
		{pattern: "a'b", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "a'b'", first: "AMb", second: "PMb"},
		{pattern: "a''b", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "'d'd", status: LastOperationStatus.NO_ERROR, text: "'d'd", first: "d4", second: "d25"},
		{pattern: "d'd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "d'd'", first: "4d", second: "25d"},
		{pattern: "d'd'", status: LastOperationStatus.NO_ERROR, text: "d'd'", first: "4d", second: "25d"},
		{pattern: "d''d", status: LastOperationStatus.NO_ERROR, text: "d''d", first: "4'4", second: "25'25"},
		{pattern: "'d''d'd", status: LastOperationStatus.NO_ERROR, text: "'d''d'd", first: "d'd4", second: "d'd25"},
		{pattern: "h 'o''clock' a", status: LastOperationStatus.NO_ERROR, text: "h 'o''clock' a", first: "1 o'clock AM", second: "1 o'clock PM"},
		{pattern: "yyyy-MM-dd'T'HH:mm:ss", status: LastOperationStatus.NO_ERROR, text: "yyyy-MM-dd'T'HH:mm:ss", first: "2005-03-04T01:06:07", second: "2013-11-25T13:45:56"},
		{pattern: "yyyy.MM.dd G 'at' HH:mm:ss", status: LastOperationStatus.NO_ERROR, text: "yyyy.MM.dd G 'at' HH:mm:ss", first: "2005.03.04 A.D. at 01:06:07", second: "2013.11.25 A.D. at 13:45:56"},
		{pattern: "hh 'o''clock' a", status: LastOperationStatus.NO_ERROR, text: "hh 'o''clock' a", first: "01 o'clock AM", second: "01 o'clock PM"},
		{pattern: "yyyyy.MMMMM.dd GGG hh:mm a", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "yyyyy.MMMMM.dd G hh:mm a", first: "2005.March.04 A.D. 01:06 AM", second: "2013.November.25 A.D. 01:45 PM"},
		{pattern: "EEE, d MMM yyyy HH:mm:ss Z", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "EEE, d MMM yyyy HH:mm:ss Z", first: "Fri, 4 Mar 2005 01:06:07 ", second: "Mon, 25 Nov 2013 13:45:56 "},
		{pattern: "yyMMddHHmmssZ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "yyMMddHHmmssZ", first: "050304010607", second: "131125134556"},
		{pattern: "MMMM", status: LastOperationStatus.NO_ERROR, text: "MMMM", first: "March", second: "November"},
		{pattern: "MMMM yyyy", status: LastOperationStatus.NO_ERROR, text: "MMMM yyyy", first: "March 2005", second: "November 2013"},
		{pattern: "yyyy MMMM", status: LastOperationStatus.NO_ERROR, text: "yyyy MMMM", first: "2005 March", second: "2013 November"},
		{pattern: "d MMMM", status: LastOperationStatus.NO_ERROR, text: "d MMMM", first: "4 March", second: "25 November"},
		{pattern: "MMMM d", status: LastOperationStatus.NO_ERROR, text: "MMMM d", first: "March 4", second: "November 25"},
		{pattern: "MMMM dd", status: LastOperationStatus.NO_ERROR, text: "MMMM dd", first: "March 04", second: "November 25"},
		{pattern: "dd MMMM yyyy", status: LastOperationStatus.NO_ERROR, text: "dd MMMM yyyy", first: "04 March 2005", second: "25 November 2013"},
		{pattern: "MMMM yyyy d", status: LastOperationStatus.NO_ERROR, text: "MMMM yyyy d", first: "March 2005 4", second: "November 2013 25"},
		{pattern: "d yyyy MMMM", status: LastOperationStatus.NO_ERROR, text: "d yyyy MMMM", first: "4 2005 March", second: "25 2013 November"},
		{pattern: "MMMM 'x' d", status: LastOperationStatus.NO_ERROR, text: "MMMM 'x' d", first: "March x 4", second: "November x 25"},
		{pattern: "'d' MMMM", status: LastOperationStatus.NO_ERROR, text: "'d' MMMM", first: "d March", second: "d November"},
		{pattern: "MMMM 'd'", status: LastOperationStatus.NO_ERROR, text: "MMMM 'd'", first: "March d", second: "November d"},
		{pattern: "EEEE MMMM", status: LastOperationStatus.NO_ERROR, text: "EEEE MMMM", first: "Friday March", second: "Monday November"},
		{pattern: "MMMM EEEE", status: LastOperationStatus.NO_ERROR, text: "MMMM EEEE", first: "March Friday", second: "November Monday"},
		{pattern: "EEEE, MMMM d", status: LastOperationStatus.NO_ERROR, text: "EEEE, MMMM d", first: "Friday, March 4", second: "Monday, November 25"},
		{pattern: "d h MMMM", status: LastOperationStatus.NO_ERROR, text: "d h MMMM", first: "4 1 March", second: "25 1 November"},
		{pattern: "MMMM h d", status: LastOperationStatus.NO_ERROR, text: "MMMM h d", first: "March 1 4", second: "November 1 25"},
		{pattern: "h MMMM d", status: LastOperationStatus.NO_ERROR, text: "h MMMM d", first: "1 March 4", second: "1 November 25"},
		{pattern: "d MMM", status: LastOperationStatus.NO_ERROR, text: "d MMM", first: "4 Mar", second: "25 Nov"},
		{pattern: "MMM d", status: LastOperationStatus.NO_ERROR, text: "MMM d", first: "Mar 4", second: "Nov 25"},
		{pattern: "MMM yyyy", status: LastOperationStatus.NO_ERROR, text: "MMM yyyy", first: "Mar 2005", second: "Nov 2013"},
		{pattern: "MMM", status: LastOperationStatus.NO_ERROR, text: "MMM", first: "Mar", second: "Nov"},
		{pattern: "MMMM H", status: LastOperationStatus.NO_ERROR, text: "MMMM H", first: "March 1", second: "November 13"},
		{pattern: "MMMM HH d", status: LastOperationStatus.NO_ERROR, text: "MMMM HH d", first: "March 01 4", second: "November 13 25"},
		{pattern: "d MMMM MMMM", status: LastOperationStatus.NO_ERROR, text: "d MMMM MMMM", first: "4 March March", second: "25 November November"},
		{pattern: "MMMM MMMM d", status: LastOperationStatus.NO_ERROR, text: "MMMM MMMM d", first: "March March 4", second: "November November 25"},
		{pattern: "d. MMMM", status: LastOperationStatus.NO_ERROR, text: "d. MMMM", first: "4. March", second: "25. November"},
		{pattern: "d/MMMM", status: LastOperationStatus.NO_ERROR, text: "d/MMMM", first: "4/March", second: "25/November"},
		{pattern: "dMMMM", status: LastOperationStatus.NO_ERROR, text: "dMMMM", first: "4March", second: "25November"},
		{pattern: "MMMMd", status: LastOperationStatus.NO_ERROR, text: "MMMMd", first: "March4", second: "November25"},
		{pattern: "MMMMdd", status: LastOperationStatus.NO_ERROR, text: "MMMMdd", first: "March04", second: "November25"},
		{pattern: "h", status: LastOperationStatus.NO_ERROR, text: "h", first: "1", second: "1"},
		{pattern: "h:mm", status: LastOperationStatus.NO_ERROR, text: "h:mm", first: "1:06", second: "1:45"},
		{pattern: "h:mm a", status: LastOperationStatus.NO_ERROR, text: "h:mm a", first: "1:06 AM", second: "1:45 PM"},
		{pattern: "H:mm a", status: LastOperationStatus.NO_ERROR, text: "H:mm a", first: "1:06 AM", second: "13:45 PM"},
		{pattern: "a h", status: LastOperationStatus.NO_ERROR, text: "a h", first: "AM 1", second: "PM 1"},
		{pattern: "ah", status: LastOperationStatus.NO_ERROR, text: "ah", first: "AM1", second: "PM1"},
		{pattern: "dh", status: LastOperationStatus.NO_ERROR, text: "dh", first: "41", second: "251"},
		{pattern: "hd", status: LastOperationStatus.NO_ERROR, text: "hd", first: "14", second: "125"},
		{pattern: "d#", status: LastOperationStatus.NO_ERROR, text: "d#", first: "4#", second: "25#"},
		{pattern: "#", status: LastOperationStatus.NO_ERROR, text: "#", first: "#", second: "#"},
		{pattern: "[", status: LastOperationStatus.NO_ERROR, text: "[", first: "[", second: "["},
		{pattern: "{d}", status: LastOperationStatus.NO_ERROR, text: "{d}", first: "{4}", second: "{25}"},
		{pattern: "1d2", status: LastOperationStatus.NO_ERROR, text: "1d2", first: "142", second: "1252"},
		{pattern: "\\d", status: LastOperationStatus.NO_ERROR, text: "\\d", first: "\\4", second: "\\25"},
		{pattern: "\"d\"", status: LastOperationStatus.NO_ERROR, text: "\"d\"", first: "\"4\"", second: "\"25\""},
		{pattern: "d\nM", status: LastOperationStatus.NO_ERROR, text: "d\nM", first: "4\n3", second: "25\n11"},
		{pattern: "d\tM", status: LastOperationStatus.NO_ERROR, text: "d\tM", first: "4\t3", second: "25\t11"},
		{pattern: "\u0434", status: LastOperationStatus.NO_ERROR, text: "\u0434", first: "\u0434", second: "\u0434"},
		{pattern: "d\u0434M", status: LastOperationStatus.NO_ERROR, text: "d\u0434M", first: "4\u04343", second: "25\u043411"},
		{pattern: "d.M.yyyy", status: LastOperationStatus.NO_ERROR, text: "d.M.yyyy", first: "4.3.2005", second: "25.11.2013"},
		{pattern: "d\u00A0MMMM", status: LastOperationStatus.NO_ERROR, text: "d\u00A0MMMM", first: "4\u00A0March", second: "25\u00A0November"},
		{pattern: "\u200Fdd/MM/yyyy", status: LastOperationStatus.NO_ERROR, text: "\u200Fdd/MM/yyyy", first: "\u200F04/03/2005", second: "\u200F25/11/2013"},
		{pattern: "dd'", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "dd''", first: "04'", second: "25'"},
		{pattern: "'dd", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "'dd'", first: "dd", second: "dd"},
		{pattern: "yyyy'", status: LastOperationStatus.USING_FALLBACK_WARNING, text: "yyyy''", first: "2005'", second: "2013'"},
		{pattern: "Hms", status: LastOperationStatus.NO_ERROR, text: "Hms", first: "167", second: "134556"},
		{pattern: "mm:ss.SSS", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "mm:ss.SSS", first: "06:07.", second: "45:56."},
		{pattern: "ss.S", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "ss.S", first: "07.", second: "56."},
		{pattern: "QQQQ d", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "QQQQ d", first: " 4", second: " 25"},
		{pattern: "d QQQQ", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "d QQQQ", first: "4 ", second: "25 "},
		{pattern: "d w", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "d w", first: "4 ", second: "25 "},
		{pattern: "zzzz", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "zzzz", first: "", second: ""},
		{pattern: "d z", status: LastOperationStatus.UNSUPPORTED_ERROR, text: "d z", first: "4 ", second: "25 "},
		{pattern: "d j M", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "d ' ' M", status: LastOperationStatus.NO_ERROR, text: "d ' ' M", first: "4   3", second: "25   11"},
		{pattern: "t", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "h tt", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "g", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "dd g", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"},
		{pattern: "%", status: LastOperationStatus.NO_ERROR, text: "%", first: "%", second: "%"},
		{pattern: "%d", status: LastOperationStatus.NO_ERROR, text: "%d", first: "%4", second: "%25"},
		{pattern: "d%n", status: LastOperationStatus.PATTERN_SYNTAX_ERROR, text: "M/d/yyyy", first: "3/4/2005", second: "11/25/2013"}
	];

	/**
		A locale, a pattern and the first date written with it.
	**/
	private static var IN_LOCALES:Array<Array<String>> = [
		["ru-RU", "MMMM yyyy", "\u041C\u0430\u0440\u0442 2005"],
		["ru-RU", "yyyy MMMM", "2005 \u041C\u0430\u0440\u0442"],
		["ru-RU", "d MMMM", "4 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM d", "\u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "MMMM dd", "\u043C\u0430\u0440\u0442\u0430 04"],
		["ru-RU", "dd MMMM yyyy", "04 \u043C\u0430\u0440\u0442\u0430 2005"],
		["ru-RU", "MMMM yyyy d", "\u041C\u0430\u0440\u0442 2005 4"],
		["ru-RU", "d yyyy MMMM", "4 2005 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM 'x' d", "\u043C\u0430\u0440\u0442\u0430 x 4"],
		["ru-RU", "'d' MMMM", "d \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM 'd'", "\u041C\u0430\u0440\u0442 d"],
		["ru-RU", "d MMM", "4 \u043C\u0430\u0440"],
		["ru-RU", "MMM d", "\u043C\u0430\u0440 4"],
		["ru-RU", "MMM yyyy", "\u043C\u0430\u0440 2005"],
		["ru-RU", "d MMMM MMMM", "4 \u043C\u0430\u0440\u0442\u0430 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM MMMM d", "\u043C\u0430\u0440\u0442\u0430 \u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "d. MMMM", "4. \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "d/MMMM", "4/\u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "dMMMM", "4\u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMMd", "\u043C\u0430\u0440\u0442\u04304"],
		["ru-RU", "MMMMdd", "\u043C\u0430\u0440\u0442\u043004"],
		["ru-RU", "d\u00A0MMMM", "4\u00A0\u043C\u0430\u0440\u0442\u0430"],
		["ca-ES", "MMMM yyyy", "mar\u00E7 2005"],
		["ca-ES", "yyyy MMMM", "2005 mar\u00E7"],
		["ca-ES", "d MMMM", "4 de mar\u00E7"],
		["ca-ES", "MMMM d", "de mar\u00E7 4"],
		["ca-ES", "MMMM dd", "de mar\u00E7 04"],
		["ca-ES", "dd MMMM yyyy", "04 de mar\u00E7 2005"],
		["ca-ES", "MMMM yyyy d", "mar\u00E7 2005 4"],
		["ca-ES", "d yyyy MMMM", "4 2005 mar\u00E7"],
		["ca-ES", "MMMM 'x' d", "de mar\u00E7 x 4"],
		["ca-ES", "'d' MMMM", "d mar\u00E7"],
		["ca-ES", "MMMM 'd'", "mar\u00E7 d"],
		["ca-ES", "d MMM", "4 de mar\u00E7"],
		["ca-ES", "MMM d", "de mar\u00E7 4"],
		["ca-ES", "MMM yyyy", "mar\u00E7 2005"],
		["ca-ES", "d MMMM MMMM", "4 de mar\u00E7 mar\u00E7"],
		["ca-ES", "MMMM MMMM d", "de mar\u00E7 de mar\u00E7 4"],
		["ca-ES", "d. MMMM", "4. de mar\u00E7"],
		["ca-ES", "d/MMMM", "4/de mar\u00E7"],
		["ca-ES", "dMMMM", "4de mar\u00E7"],
		["ca-ES", "MMMMd", "de mar\u00E74"],
		["ca-ES", "MMMMdd", "de mar\u00E704"],
		["ca-ES", "d\u00A0MMMM", "4\u00A0de mar\u00E7"],
		["ar-SA", "MMMM yyyy", "\u0645\u062D\u0631\u0645 1426"],
		["ar-SA", "yyyy MMMM", "1426 \u0645\u062D\u0631\u0645"],
		["ar-SA", "d MMMM", "23 \u0645\u062D\u0631\u0645"],
		["ar-SA", "MMMM d", "\u0645\u062D\u0631\u0645 23"],
		["ar-SA", "MMMM dd", "\u0645\u062D\u0631\u0645 23"],
		["ar-SA", "dd MMMM yyyy", "23 \u0645\u062D\u0631\u0645 1426"],
		["ar-SA", "MMMM yyyy d", "\u0645\u062D\u0631\u0645 1426 23"],
		["ar-SA", "d yyyy MMMM", "23 1426 \u0645\u062D\u0631\u0645"],
		["ar-SA", "MMMM 'x' d", "\u0645\u062D\u0631\u0645 x 23"],
		["ar-SA", "'d' MMMM", "d \u0645\u062D\u0631\u0645"],
		["ar-SA", "MMMM 'd'", "\u0645\u062D\u0631\u0645 d"],
		["ar-SA", "d MMM", "23 \u0645\u062D\u0631\u0645"],
		["ar-SA", "MMM d", "\u0645\u062D\u0631\u0645 23"],
		["ar-SA", "MMM yyyy", "\u0645\u062D\u0631\u0645 1426"],
		["ar-SA", "d MMMM MMMM", "23 \u0645\u062D\u0631\u0645 \u0645\u062D\u0631\u0645"],
		["ar-SA", "MMMM MMMM d", "\u0645\u062D\u0631\u0645 \u0645\u062D\u0631\u0645 23"],
		["ar-SA", "d. MMMM", "23. \u0645\u062D\u0631\u0645"],
		["ar-SA", "d/MMMM", "23/\u0645\u062D\u0631\u0645"],
		["ar-SA", "dMMMM", "23\u0645\u062D\u0631\u0645"],
		["ar-SA", "MMMMd", "\u0645\u062D\u0631\u064523"],
		["ar-SA", "MMMMdd", "\u0645\u062D\u0631\u064523"],
		["ar-SA", "d\u00A0MMMM", "23\u00A0\u0645\u062D\u0631\u0645"],
		["es-PE", "MMMM yyyy", "Marzo 2005"],
		["es-PE", "yyyy MMMM", "2005 Marzo"],
		["es-PE", "d MMMM", "4 marzo"],
		["es-PE", "MMMM d", "marzo 4"],
		["es-PE", "MMMM dd", "marzo 04"],
		["es-PE", "dd MMMM yyyy", "04 marzo 2005"],
		["es-PE", "MMMM yyyy d", "Marzo 2005 4"],
		["es-PE", "d yyyy MMMM", "4 2005 Marzo"],
		["es-PE", "MMMM 'x' d", "marzo x 4"],
		["es-PE", "'d' MMMM", "d Marzo"],
		["es-PE", "MMMM 'd'", "Marzo d"],
		["es-PE", "d MMM", "4 mar."],
		["es-PE", "MMM d", "mar. 4"],
		["es-PE", "MMM yyyy", "Mar. 2005"],
		["es-PE", "d MMMM MMMM", "4 marzo Marzo"],
		["es-PE", "MMMM MMMM d", "marzo marzo 4"],
		["es-PE", "d. MMMM", "4. marzo"],
		["es-PE", "d/MMMM", "4/marzo"],
		["es-PE", "dMMMM", "4marzo"],
		["es-PE", "MMMMd", "marzo4"],
		["es-PE", "MMMMdd", "marzo04"],
		["es-PE", "d\u00A0MMMM", "4\u00A0marzo"],
		["ru-RU", "MMMM M d", "\u043C\u0430\u0440\u0442\u0430 3 4"],
		["ru-RU", "MMMM MMM d", "\u043C\u0430\u0440\u0442\u0430 \u043C\u0430\u0440 4"],
		["ru-RU", "MMM MMMM d", "\u043C\u0430\u0440 \u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "MMMM EEEE d", "\u041C\u0430\u0440\u0442 \u043F\u044F\u0442\u043D\u0438\u0446\u0430 4"],
		["ru-RU", "d EEEE MMMM", "4 \u043F\u044F\u0442\u043D\u0438\u0446\u0430 \u041C\u0430\u0440\u0442"],
		["ru-RU", "d M MMMM", "4 3 \u041C\u0430\u0440\u0442"],
		["ru-RU", "d MMM MMMM", "4 \u043C\u0430\u0440 \u041C\u0430\u0440\u0442"],
		["ru-RU", "dd MMMM", "04 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "EEEE d MMMM", "\u043F\u044F\u0442\u043D\u0438\u0446\u0430 4 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM G d", "\u041C\u0430\u0440\u0442 \u043D\u0430\u0448\u0430 \u044D\u0440\u0430 4"],
		["ru-RU", "d G MMMM", "4 \u043D\u0430\u0448\u0430 \u044D\u0440\u0430 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM Q d", "\u043C\u0430\u0440\u0442\u0430  4"],
		["ru-RU", "d Q MMMM", "4  \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM 'yy' d", "\u043C\u0430\u0440\u0442\u0430 yy 4"],
		["ru-RU", "d 'yy' MMMM", "4 yy \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM MMMM MMMM d", "\u043C\u0430\u0440\u0442\u0430 \u043C\u0430\u0440\u0442\u0430 \u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "d MMMM MMMM MMMM", "4 \u043C\u0430\u0440\u0442\u0430 \u041C\u0430\u0440\u0442 \u041C\u0430\u0440\u0442"],
		["ru-RU", "d MMMM d", "4 \u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "MMMM d MMMM", "\u043C\u0430\u0440\u0442\u0430 4 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM a d", "\u041C\u0430\u0440\u0442  4"],
		["ru-RU", "d a MMMM", "4  \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM z d", "\u041C\u0430\u0440\u0442  4"],
		["ru-RU", "MMMM E d", "\u041C\u0430\u0440\u0442 \u041F\u0442 4"],
		["ru-RU", "d E MMMM", "4 \u041F\u0442 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM yy d", "\u041C\u0430\u0440\u0442 05 4"],
		["ru-RU", "d yy MMMM", "4 05 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM M", "\u041C\u0430\u0440\u0442 3"],
		["ru-RU", "d MMMM yyyy MMMM", "4 \u043C\u0430\u0440\u0442\u0430 2005 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM yyyy d MMMM", "\u041C\u0430\u0440\u0442 2005 4 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM MMMM", "\u041C\u0430\u0440\u0442 \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM MM dd", "\u043C\u0430\u0440\u0442\u0430 03 04"],
		["ru-RU", "MMM MMM d", "\u043C\u0430\u0440 \u043C\u0430\u0440 4"],
		["ru-RU", "d MMM MMM", "4 \u043C\u0430\u0440 \u043C\u0430\u0440"],
		["ru-RU", "M MMMM d", "3 \u043C\u0430\u0440\u0442\u0430 4"],
		["ru-RU", "d. 'x' MMMM", "4. x \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "d ' MMMM", "4  MMMM"],
		["ru-RU", "MMMM ''d", "\u043C\u0430\u0440\u0442\u0430 '4"],
		["ru-RU", "MMMM - d", "\u043C\u0430\u0440\u0442\u0430 - 4"],
		["ru-RU", "d1MMMM", "41\u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM1d", "\u043C\u0430\u0440\u0442\u043014"],
		["ru-RU", "d d MMMM", "4 4 \u043C\u0430\u0440\u0442\u0430"],
		["ru-RU", "MMMM S d", "\u041C\u0430\u0440\u0442  4"],
		["ru-RU", "d S MMMM", "4  \u041C\u0430\u0440\u0442"],
		["ru-RU", "MMMM K d", "\u041C\u0430\u0440\u0442 1 4"],
		["ru-RU", "MMMM m d", "\u041C\u0430\u0440\u0442 6 4"],
		["ca-ES", "MMMM M d", "de mar\u00E7 3 4"],
		["ca-ES", "MMMM MMM d", "de mar\u00E7 de mar\u00E7 4"],
		["ca-ES", "MMM MMMM d", "de mar\u00E7 de mar\u00E7 4"],
		["ca-ES", "MMMM EEEE d", "mar\u00E7 divendres 4"],
		["ca-ES", "d EEEE MMMM", "4 divendres mar\u00E7"],
		["ca-ES", "d M MMMM", "4 3 mar\u00E7"],
		["ca-ES", "d MMM MMMM", "4 de mar\u00E7 mar\u00E7"],
		["ca-ES", "dd MMMM", "04 de mar\u00E7"],
		["ca-ES", "EEEE d MMMM", "divendres 4 de mar\u00E7"],
		["ca-ES", "MMMM G d", "mar\u00E7 dC 4"],
		["ca-ES", "d G MMMM", "4 dC mar\u00E7"],
		["ca-ES", "MMMM Q d", "de mar\u00E7  4"],
		["ca-ES", "d Q MMMM", "4  de mar\u00E7"],
		["ca-ES", "MMMM 'yy' d", "de mar\u00E7 yy 4"],
		["ca-ES", "d 'yy' MMMM", "4 yy de mar\u00E7"],
		["ca-ES", "MMMM MMMM MMMM d", "de mar\u00E7 de mar\u00E7 de mar\u00E7 4"],
		["ca-ES", "d MMMM MMMM MMMM", "4 de mar\u00E7 mar\u00E7 mar\u00E7"],
		["ca-ES", "d MMMM d", "4 de mar\u00E7 4"],
		["ca-ES", "MMMM d MMMM", "de mar\u00E7 4 de mar\u00E7"],
		["ca-ES", "MMMM a d", "mar\u00E7 a.\u00A0m. 4"],
		["ca-ES", "d a MMMM", "4 a.\u00A0m. mar\u00E7"],
		["ca-ES", "MMMM z d", "mar\u00E7  4"],
		["ca-ES", "MMMM E d", "mar\u00E7 dv. 4"],
		["ca-ES", "d E MMMM", "4 dv. mar\u00E7"],
		["ca-ES", "MMMM yy d", "mar\u00E7 05 4"],
		["ca-ES", "d yy MMMM", "4 05 mar\u00E7"],
		["ca-ES", "MMMM M", "mar\u00E7 3"],
		["ca-ES", "d MMMM yyyy MMMM", "4 de mar\u00E7 2005 mar\u00E7"],
		["ca-ES", "MMMM yyyy d MMMM", "mar\u00E7 2005 4 de mar\u00E7"],
		["ca-ES", "MMMM MMMM", "mar\u00E7 mar\u00E7"],
		["ca-ES", "MMMM MM dd", "de mar\u00E7 03 04"],
		["ca-ES", "MMM MMM d", "de mar\u00E7 de mar\u00E7 4"],
		["ca-ES", "d MMM MMM", "4 de mar\u00E7 mar\u00E7"],
		["ca-ES", "M MMMM d", "3 de mar\u00E7 4"],
		["ca-ES", "d. 'x' MMMM", "4. x de mar\u00E7"],
		["ca-ES", "d ' MMMM", "4  MMMM"],
		["ca-ES", "MMMM ''d", "de mar\u00E7 '4"],
		["ca-ES", "MMMM - d", "de mar\u00E7 - 4"],
		["ca-ES", "d1MMMM", "41de mar\u00E7"],
		["ca-ES", "MMMM1d", "de mar\u00E714"],
		["ca-ES", "d d MMMM", "4 4 de mar\u00E7"],
		["ca-ES", "MMMM S d", "mar\u00E7  4"],
		["ca-ES", "d S MMMM", "4  mar\u00E7"],
		["ca-ES", "MMMM K d", "mar\u00E7 1 4"],
		["ca-ES", "MMMM m d", "mar\u00E7 6 4"],
		["ru-RU", "h:mm a", "1:06"],
		["ru-RU", "H:mm a", "1:06"],
		["ru-RU", "a h", " 1"],
		["ru-RU", "h 'o''clock' a", "1"]
	];

	private var first:Date;
	private var second:Date;

	public function setup():Void
	{
		first = new Date(2005, 2, 4, 1, 6, 7);
		second = new Date(2013, 10, 25, 13, 45, 56);
	}

	private function assertStatus(expected:LastOperationStatus, formatter:DateTimeFormatter, message:String = null):Void
	{
		Assert.equals(expected, formatter.lastOperationStatus, message);
	}

	private function assertNullRejected(parameter:String, call:Void->Void):Void
	{
		try
		{
			call();
			Assert.fail(parameter + " was accepted as null");
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
			Assert.equals("Error #2007: Parameter " + parameter + " must be non-null.", error.message);
		}
	}

	private function write(pattern:String, date:Date, locale:String = "en-US"):String
	{
		var formatter = new DateTimeFormatter(locale);
		formatter.setDateTimePattern(pattern);
		return formatter.format(date);
	}

	public function test_getAvailableLocaleIDNames()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var names = DateTimeFormatter.getAvailableLocaleIDNames();
		for (row in LOCALES)
		{
			Assert.isTrue(names.indexOf(row[0]) >= 0, row[0]);
		}
		Assert.equals(-1, names.indexOf("xx-YY"));
		Assert.isFalse(names.fixed);
	}

	public function test_format_locales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in LOCALES)
		{
			var formatter = new DateTimeFormatter(row[0]);
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			Assert.equals(row[0], formatter.actualLocaleIDName);
			Assert.equals(row[1], formatter.getDateTimePattern(), row[0]);
			Assert.equals(row[2], formatter.format(first), row[0]);
			Assert.equals(row[3], formatter.format(second), row[0]);
			formatter.setDateTimeStyles(DateTimeStyle.SHORT, DateTimeStyle.SHORT);
			Assert.equals(row[4], formatter.getDateTimePattern(), row[0]);
			Assert.equals(row[5], formatter.format(first), row[0]);
			Assert.equals(row[6], formatter.format(second), row[0]);
		}
	}

	public function test_getMonthNames()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in LOCALES)
		{
			var formatter = new DateTimeFormatter(row[0]);
			Assert.equals(row[7], formatter.getMonthNames().join("|"));
			Assert.equals(row[7], formatter.getMonthNames(DateTimeNameStyle.FULL, DateTimeNameContext.STANDALONE).join("|"));
			Assert.equals(row[8], formatter.getMonthNames(DateTimeNameStyle.FULL, DateTimeNameContext.FORMAT).join("|"));
			for (context in [DateTimeNameContext.STANDALONE, DateTimeNameContext.FORMAT])
			{
				Assert.equals(row[9], formatter.getMonthNames(DateTimeNameStyle.LONG_ABBREVIATION, context).join("|"));
				Assert.equals(row[9], formatter.getMonthNames(DateTimeNameStyle.SHORT_ABBREVIATION, context).join("|"));
			}
		}
	}

	public function test_getWeekdayNames()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in LOCALES)
		{
			var formatter = new DateTimeFormatter(row[0]);
			Assert.equals(row[10], formatter.getWeekdayNames().join("|"));
			for (context in [DateTimeNameContext.STANDALONE, DateTimeNameContext.FORMAT])
			{
				Assert.equals(row[10], formatter.getWeekdayNames(DateTimeNameStyle.FULL, context).join("|"));
				Assert.equals(row[11], formatter.getWeekdayNames(DateTimeNameStyle.LONG_ABBREVIATION, context).join("|"));
				Assert.equals(row[12], formatter.getWeekdayNames(DateTimeNameStyle.SHORT_ABBREVIATION, context).join("|"));
			}
		}
	}

	public function test_names_areCopies()
	{
		var formatter = new DateTimeFormatter("en-US");
		var months = formatter.getMonthNames();
		Assert.isFalse(months.fixed);
		months[0] = "x";
		Assert.equals("January", formatter.getMonthNames()[0]);
		var days = formatter.getWeekdayNames();
		Assert.isFalse(days.fixed);
		days[0] = "x";
		Assert.equals("Sunday", formatter.getWeekdayNames()[0]);
	}

	public function test_getFirstWeekday()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in LOCALES)
		{
			Assert.equals(Std.parseInt(row[13]), new DateTimeFormatter(row[0]).getFirstWeekday(), row[0]);
		}
	}

	public function test_setDateTimePattern()
	{
		for (row in PATTERNS)
		{
			var formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.NONE);
			formatter.setDateTimePattern(row.pattern);
			assertStatus(row.status, formatter, row.pattern);
			Assert.equals(row.text, formatter.getDateTimePattern(), row.pattern);
			var style = row.status == LastOperationStatus.PATTERN_SYNTAX_ERROR ? DateTimeStyle.SHORT : DateTimeStyle.CUSTOM;
			Assert.equals(style, formatter.getDateStyle(), row.pattern);
			Assert.equals(row.status == LastOperationStatus.PATTERN_SYNTAX_ERROR ? DateTimeStyle.NONE : DateTimeStyle.CUSTOM, formatter.getTimeStyle(),
				row.pattern);
			Assert.equals(row.first, formatter.format(first), row.pattern);
			assertStatus(LastOperationStatus.NO_ERROR, formatter, row.pattern);
			Assert.equals(row.second, formatter.format(second), row.pattern);
		}
	}

	public function test_setDateTimePattern_inLocales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in IN_LOCALES)
		{
			Assert.equals(row[2], write(row[1], first, row[0]), row[0] + " " + row[1]);
		}
	}

	public function test_setDateTimePattern_severalFaults()
	{
		// the pattern, the status and the pattern that is kept
		for (line in [
			"J|patternSyntaxError|M/d/yyyy", "JK|patternSyntaxError|M/d/yyyy", "J'abc|patternSyntaxError|M/d/yyyy", "JQ|patternSyntaxError|M/d/yyyy",
			"Qj|patternSyntaxError|M/d/yyyy", "QK|unsupportedError|QK", "Q'abc|unsupportedError|Q'abc'", "'abc|usingFallbackWarning|'abc'",
			"QMMMMMMMM|unsupportedError|QMMMM", "KQ|unsupportedError|KQ", "K|usingFallbackWarning|K", "QKJ|patternSyntaxError|M/d/yyyy",
			"yyyyC K|patternSyntaxError|M/d/yyyy", "C'abc|patternSyntaxError|M/d/yyyy"
		])
		{
			var parts = line.split("|");
			var formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.NONE);
			formatter.setDateTimePattern(parts[0]);
			Assert.equals(parts[1], "" + formatter.lastOperationStatus, parts[0]);
			Assert.equals(parts[2], formatter.getDateTimePattern(), parts[0]);
		}
	}

	public function test_format_withoutMeridiems()
	{
		// German has no words for the time of the day: the text before one goes with it, but not after a part of a date
		for (line in [
			"h a a|3", "a a|", "a, a|", "h 'x' a a|3", "h a a a|3", "a h a| 3", "aa|", "h a-a|3", "a|", "-a|", "- a a|", "yyyy a a|2005 ",
			"h a yyyy a|3 2005 ", "h: a: a|3", "'x' a|", "'x' a h| 3", "yyyy 'x' a|2005 x ", "yyyy a 'x' a|2005 ", "EEEE a|Freitag ", "a yyyy a| 2005 ",
			"a, yyyy|, 2005", "'x'yyyy'y'a|x2005y", "- h a yyyy - a|- 3 2005 - ", "Q a| ", "x a|Freitag, 18. März 2005 15:00:00", "- Q a|-  ",
			"yyyy Q a|2005  ", "h Q a|3  ", "h S a|3", "yyyy S a|2005 ", "- S a|", "h a S a|3", "-yyyy-h-a|-2005-3", "M a|3 ", "h 'x'|3 x", "a 'x'| x",
			"a 'x' yyyy| x 2005"
		])
		{
			var parts = line.split("|");
			var formatter = new DateTimeFormatter("de-DE");
			formatter.setDateTimePattern(parts[0]);
			Assert.equals(parts[1], formatter.format(new Date(2005, 2, 18, 15, 0, 0)), parts[0]);
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
		}
	}

	public function test_format_symbols()
	{
		// the characters beside the letters are text, as any other
		var formatter = new DateTimeFormatter("en-US");
		var other = new DateTimeFormatter("de-DE");
		for (symbols in ["@", "[", "`", "{", "@[`{|}~", "\u00E4"])
		{
			formatter.setDateTimePattern(symbols + "yyyy" + symbols + "MMMM");
			other.setDateTimePattern(symbols + "MMMM" + symbols);
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			Assert.equals(symbols + "2005" + symbols + "March", formatter.format(new Date(2005, 2, 18, 15, 0, 0)));
			Assert.equals(symbols + "M\u00E4rz" + symbols, other.format(new Date(2005, 2, 18, 15, 0, 0)));
		}
	}

	public function test_format_calendars()
	{
		// for three dates the long and the short style, and four patterns
		var dates = [
			new Date(2005, 2, 18, 12, 0, 0),
			new Date(2010, 10, 15, 12, 0, 0),
			new Date(2024, 7, 1, 12, 0, 0)
		];
		var lines = [
			"ar-SA|08/\u0635\u0641\u0631/1426|08/02/26|\u0627\u0644\u062c\u0645\u0639\u0629 8 \u0635\u0641\u0631 1426|\u0627\u0644"
			+ "\u062c\u0645\u0639\u0629 8 \u0635\u0641\u0631 26|\u0635\u0641\u0631|\u0635\u0641\u0631",
			"ar-SA|09/\u0630\u0648\u00a0\u0627\u0644\u062d\u062c\u0629/1431|09/12/31|\u0627\u0644\u0625\u062b\u0646\u064a\u0646 9 "
			+ "\u0630\u0648\u00a0\u0627\u0644\u062d\u062c\u0629 1431|\u0627\u0644\u0625\u062b\u0646\u064a\u0646 9 \u0630\u0648\u00a0"
			+ "\u0627\u0644\u062d\u062c\u0629 31|\u0630\u0648\u00a0\u0627\u0644\u062d\u062c\u0629|\u0630\u0648\u00a0\u0627\u0644\u062d"
			+ "\u062c\u0629",
			"ar-SA|26/\u0645\u062d\u0631\u0645/1446|26/01/46|\u0627\u0644\u062e\u0645\u064a\u0633 26 \u0645\u062d\u0631\u0645 1446|"
			+ "\u0627\u0644\u062e\u0645\u064a\u0633 26 \u0645\u062d\u0631\u0645 46|\u0645\u062d\u0631\u0645|\u0645\u062d\u0631\u0645",
			"th-TH|18 \u0e21\u0e35\u0e19\u0e32\u0e04\u0e21 2548|18/3/2548|\u0e28\u0e38\u0e01\u0e23\u0e4c 18 \u0e21\u0e35\u0e19\u0e32"
			+ "\u0e04\u0e21 2548|\u0e28. 18 \u0e21\u0e35.\u0e04. 48|\u0e21\u0e35\u0e19\u0e32\u0e04\u0e21|\u0e21\u0e35.\u0e04.",
			"th-TH|15 \u0e1e\u0e24\u0e28\u0e08\u0e34\u0e01\u0e32\u0e22\u0e19 2553|15/11/2553|\u0e08\u0e31\u0e19\u0e17\u0e23\u0e4c 15 "
			+ "\u0e1e\u0e24\u0e28\u0e08\u0e34\u0e01\u0e32\u0e22\u0e19 2553|\u0e08. 15 \u0e1e.\u0e22. 53|\u0e1e\u0e24\u0e28\u0e08\u0e34"
			+ "\u0e01\u0e32\u0e22\u0e19|\u0e1e.\u0e22.",
			"th-TH|1 \u0e2a\u0e34\u0e07\u0e2b\u0e32\u0e04\u0e21 2567|1/8/2567|\u0e1e\u0e24\u0e2b\u0e31\u0e2a\u0e1a\u0e14\u0e35 1 "
			+ "\u0e2a\u0e34\u0e07\u0e2b\u0e32\u0e04\u0e21 2567|\u0e1e\u0e24. 1 \u0e2a.\u0e04. 67|\u0e2a\u0e34\u0e07\u0e2b\u0e32\u0e04"
			+ "\u0e21|\u0e2a.\u0e04.",
			"fa-IR|\u062c\u0645\u0639\u0647, 28 \u0627\u0633\u0641\u0646\u062f 1383|28/12/1383|\u062c\u0645\u0639\u0647 28 \u0627"
			+ "\u0633\u0641\u0646\u062f 1383|\u062c\u0645\u0639\u0647 28 \u0627\u0633\u0641\u0646\u062f 83|\u0627\u0633\u0641\u0646"
			+ "\u062f|\u0627\u0633\u0641\u0646\u062f",
			"fa-IR|\u062f\u0648\u0634\u0646\u0628\u0647, 24 \u0622\u0628\u0627\u0646 1389|24/08/1389|\u062f\u0648\u0634\u0646\u0628"
			+ "\u0647 24 \u0622\u0628\u0627\u0646 1389|\u062f\u0648\u0634\u0646\u0628\u0647 24 \u0622\u0628\u0627\u0646 89|\u0622\u0628"
			+ "\u0627\u0646|\u0622\u0628\u0627\u0646",
			"fa-IR|\u067e\u0646\u062c\u0634\u0646\u0628\u0647, 11 \u0645\u0631\u062f\u0627\u062f 1403|11/05/1403|\u067e\u0646\u062c"
			+ "\u0634\u0646\u0628\u0647 11 \u0645\u0631\u062f\u0627\u062f 1403|\u067e\u0646\u062c\u0634\u0646\u0628\u0647 11 \u0645"
			+ "\u0631\u062f\u0627\u062f 03|\u0645\u0631\u062f\u0627\u062f|\u0645\u0631\u062f\u0627\u062f",
			"ps-AF|28 \u0643\u0628 1383|1383/12/28|\u062c\u0645\u0639\u0647 28 \u0643\u0628 1383|\u062c\u0645\u0639\u0647 28 \u0643"
			+ "\u0628 83|\u0643\u0628|\u0643\u0628",
			"ps-AF|24 \u0644\u0693\u0645 1389|1389/8/24|\u062f\u0648\u0634\u0646\u0628\u0647 24 \u0644\u0693\u0645 1389|\u062f\u0648"
			+ "\u0634\u0646\u0628\u0647 24 \u0644\u0693\u0645 89|\u0644\u0693\u0645|\u0644\u0693\u0645",
			"ps-AF|11 \u0632\u0645\u0631\u06cc 1403|1403/5/11|\u067e\u0646\u062c\u0634\u0646\u0628\u0647 11 \u0632\u0645\u0631\u06cc "
			+ "1403|\u067e\u0646\u062c\u0634\u0646\u0628\u0647 11 \u0632\u0645\u0631\u06cc 03|\u0632\u0645\u0631\u06cc|\u0632\u0645"
			+ "\u0631\u06cc",
			"uz-Arab-AF|\u062c\u0645\u0639\u0647 28 \u062d\u0648\u062a 1383|28/12 1383|\u062c\u0645\u0639\u0647 28 \u062d\u0648\u062a"
			+ " 1383|\u062c. 28 \u062d\u0648\u062a 83|\u062d\u0648\u062a|\u062d\u0648\u062a",
			"uz-Arab-AF|\u062f\u0648\u0634\u0646\u0628\u0647 24 \u0639\u0642\u0631\u0628 1389|24/08 1389|\u062f\u0648\u0634\u0646"
			+ "\u0628\u0647 24 \u0639\u0642\u0631\u0628 1389|\u062f. 24 \u0639\u0642\u0631\u0628 89|\u0639\u0642\u0631\u0628|\u0639"
			+ "\u0642\u0631\u0628",
			"uz-Arab-AF|\u067e\u0646\u062c\u0634\u0646\u0628\u0647 11 \u0627\u0633\u062f 1403|11/05 1403|\u067e\u0646\u062c\u0634"
			+ "\u0646\u0628\u0647 11 \u0627\u0633\u062f 1403|\u067e. 11 \u0627\u0633\u062f 03|\u0627\u0633\u062f|\u0627\u0633\u062f"
		];
		var patterns = ["EEEE d MMMM yyyy", "EEE d MMM yy", "MMMM", "MMM"];
		for (i in 0...lines.length)
		{
			var parts = lines[i].split("|");
			var date = dates[i % 3];
			var formatter = new DateTimeFormatter(parts[0], DateTimeStyle.LONG, DateTimeStyle.NONE);
			Assert.equals(parts[1], formatter.format(date), parts[0]);
			formatter.setDateTimeStyles(DateTimeStyle.SHORT, DateTimeStyle.NONE);
			Assert.equals(parts[2], formatter.format(date), parts[0]);
			for (k in 0...patterns.length)
			{
				formatter.setDateTimePattern(patterns[k]);
				Assert.equals(parts[3 + k], formatter.format(date), parts[0] + " " + patterns[k]);
			}
		}
	}

	public function test_setDateTimePattern_null()
	{
		var formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.SHORT);
		#if flash
		assertNullRejected("pattern", function() formatter.setDateTimePattern(null));
		#else
		// OpenFL throws no error, as it never has
		formatter.setDateTimePattern(null);
		assertStatus(LastOperationStatus.PATTERN_SYNTAX_ERROR, formatter);
		#end
		Assert.equals("M/d/yyyy h:mm a", formatter.getDateTimePattern());
	}

	private function repeat(text:String, times:Int):String
	{
		return [for (i in 0...times) text].join("");
	}

	public function test_setDateTimePattern_length()
	{
		var formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.NONE);
		formatter.setDateTimePattern(repeat("-", 256));
		assertStatus(LastOperationStatus.PATTERN_SYNTAX_ERROR, formatter);
		Assert.equals("M/d/yyyy", formatter.getDateTimePattern());
		formatter.setDateTimePattern(repeat("-", 255));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals(255, formatter.format(first).length);
		formatter.setDateTimePattern(repeat("-", 240) + "EEEE MMMM");
		Assert.equals(repeat("-", 240) + "Monday November", formatter.format(second));
		formatter.setDateTimePattern(repeat("-", 240) + "EEEE' 'MMMM");
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals(repeat("-", 240) + "Friday March", formatter.format(first));
		var long = new Date(2005, 8, 21, 13, 45, 56);
		formatter.setDateTimePattern(repeat("-", 232) + "EEEE yyyy HH:mm:ss");
		Assert.equals(repeat("-", 232) + "Wednesday 2005 13:45:56", formatter.format(long));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		formatter.setDateTimePattern(repeat("-", 233) + "EEEE yyyy HH:mm:ss");
		Assert.equals("", formatter.format(long));
		assertStatus(LastOperationStatus.BUFFER_OVERFLOW_ERROR, formatter);
	}

	public function test_format_hours()
	{
		var texts = [
			for (hour in [0, 1, 11, 12, 13, 23]) write("h hh K KK H HH k kk a", new Date(2010, 6, 18, hour, 30, 5))
		];
		Assert.equals("12 12 12 12 0 00 0 00 AM", texts[0]);
		Assert.equals("1 01 1 01 1 01 1 01 AM", texts[1]);
		Assert.equals("11 11 11 11 11 11 11 11 AM", texts[2]);
		Assert.equals("12 12 12 12 12 12 12 12 PM", texts[3]);
		Assert.equals("1 01 1 01 13 13 13 13 PM", texts[4]);
		Assert.equals("11 11 11 11 23 23 23 23 PM", texts[5]);
	}

	public function test_format_shortYear()
	{
		Assert.equals("00 2000 2000", write("yy yyy yyyyy", new Date(2000, 0, 1, 12, 0, 0)));
		Assert.equals("09 2009 2009", write("yy yyy yyyyy", new Date(2009, 0, 1, 12, 0, 0)));
	}

	public function test_format_null()
	{
		var formatter = new DateTimeFormatter("en-US");
		assertNullRejected("dateTime", function() formatter.format(null));
		assertNullRejected("dateTime", function() formatter.formatUTC(null));
	}

	#if !(neko || hl)
	// a date of Neko and HashLink is always one
	public function test_format_noDate()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		var formatter = new DateTimeFormatter("en-US");
		var date = Date.fromTime(Math.NaN);
		Assert.equals("", formatter.format(date));
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals("", formatter.formatUTC(date));
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.setDateTimePattern("Q");
		Assert.equals("", formatter.format(date));
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.setDateTimePattern("'x' HH:mm:ss h a");
		Assert.equals("x 00:00:00 12 AM", formatter.format(date));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
	}
	#end

	public function test_formatUTC()
	{
		var formatter = new DateTimeFormatter("en-US");
		Assert.equals("Thursday, January 1, 1970 12:00:00 AM", formatter.formatUTC(Date.fromTime(0)));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("Friday, March 18, 2005 1:58:31 AM", formatter.formatUTC(Date.fromTime(1111111111000.0)));
		formatter.setDateTimePattern("yyyy-MM-dd HH:mm:ss EEE");
		Assert.equals("2001-09-09 01:46:40 Sun", formatter.formatUTC(Date.fromTime(1000000000000.0)));
		Assert.equals("1999-12-31 23:59:59 Fri", formatter.formatUTC(Date.fromTime(946684799000.0)));
		Assert.equals("2000-02-29 12:00:00 Tue", formatter.formatUTC(Date.fromTime(951825600000.0)));
	}

	#if !(neko || hl)
	public function test_formatUTC_years()
	{
		var formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.SHORT);
		for (date in [
			{time: -11644473600000.0, text: "1/1/1601 12:00 AM"},
			{time: -11644473601000.0, text: ""},
			{time: 910670515199000.0, text: "12/31/30827 11:59 PM"},
			{time: 910670515200000.0, text: ""}
		])
		{
			Assert.equals(date.text, formatter.formatUTC(Date.fromTime(date.time)), "" + date.time);
			assertStatus(date.text == "" ? LastOperationStatus.ILLEGAL_ARGUMENT_ERROR : LastOperationStatus.NO_ERROR, formatter);
		}
		// a time has no year
		formatter.setDateTimeStyles(DateTimeStyle.NONE, DateTimeStyle.SHORT);
		Assert.equals("11:59 PM", formatter.formatUTC(Date.fromTime(-11644473601000.0)));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
	}
	#end

	/**
		Whether the target has dates of any year. Those of Neko go from 1970 to
		2038.
	**/
	private function canHold(time:Float):Bool
	{
		return Date.fromTime(time).getTime() == time && #if neko time >= 0 #else true #end;
	}

	private function assertCalendar(locale:String, calendar:String, dates:Array<{date:String, time:Float, text:String}>):Void
	{
		var formatter = new DateTimeFormatter(locale);
		formatter.setDateTimePattern("yyyy-M-d yy");
		for (date in dates)
		{
			#if !flash
			var parts = date.date.split("-").map(Std.parseInt);
			var day = new DateCalendar(calendar, parts[0], parts[1], parts[2]);
			Assert.equals(date.text != "", day.valid, date.date);
			if (day.valid) Assert.equals(date.text.split(" ")[0], day.year + "-" + day.month + "-" + day.day, date.date);
			#end
			if (!canHold(date.time)) continue;
			Assert.equals(date.text, formatter.formatUTC(Date.fromTime(date.time)), locale + " " + date.date);
			assertStatus(date.text == "" ? LastOperationStatus.ILLEGAL_ARGUMENT_ERROR : LastOperationStatus.NO_ERROR, formatter);
		}
	}

	#if !flash
	public function test_calendar_lastYears()
	{
		// what AIR can write goes from 1601 to 30827, and to 9999 in the Persian calendar
		for (row in [
			{calendar: "G", from: 1601, to: 30827},
			{calendar: "B", from: 1601, to: 30827},
			{calendar: "P", from: 1601, to: 9999}
		])
		{
			Assert.isFalse(new DateCalendar(row.calendar, row.from - 1, 12, 31).valid);
			Assert.isTrue(new DateCalendar(row.calendar, row.from, 1, 1).valid);
			Assert.isTrue(new DateCalendar(row.calendar, row.to, 12, 31).valid);
			Assert.isFalse(new DateCalendar(row.calendar, row.to + 1, 1, 1).valid);
		}
	}
	#end

	public function test_formatUTC_hijri()
	{
		assertCalendar("ar-SA", "H", [
			{date: "1900-4-29", time: -2198750400000.0, text: ""},
			{date: "1900-4-30", time: -2198664000000.0, text: "1318-1-1 18"},
			{date: "1901-1-20", time: -2175768000000.0, text: "1318-9-29 18"},
			{date: "1901-1-21", time: -2175681600000.0, text: "1318-10-1 18"},
			{date: "1901-2-19", time: -2173176000000.0, text: "1318-10-30 18"},
			{date: "1901-2-20", time: -2173089600000.0, text: "1318-11-1 18"},
			{date: "1901-3-20", time: -2170670400000.0, text: "1318-11-29 18"},
			{date: "1901-3-21", time: -2170584000000.0, text: "1318-12-1 18"},
			{date: "1901-4-18", time: -2168164800000.0, text: "1318-12-29 18"},
			{date: "1901-4-19", time: -2168078400000.0, text: "1319-1-1 19"},
			{date: "1901-5-18", time: -2165572800000.0, text: "1319-1-30 19"},
			{date: "1901-5-19", time: -2165486400000.0, text: "1319-2-1 19"},
			{date: "1901-6-16", time: -2163067200000.0, text: "1319-2-29 19"},
			{date: "1901-6-17", time: -2162980800000.0, text: "1319-3-1 19"},
			{date: "1901-7-15", time: -2160561600000.0, text: "1319-3-29 19"},
			{date: "1901-7-16", time: -2160475200000.0, text: "1319-4-1 19"},
			{date: "1901-8-14", time: -2157969600000.0, text: "1319-4-30 19"},
			{date: "1901-8-15", time: -2157883200000.0, text: "1319-5-1 19"},
			{date: "1901-9-12", time: -2155464000000.0, text: "1319-5-29 19"},
			{date: "1901-9-13", time: -2155377600000.0, text: "1319-6-1 19"},
			{date: "1901-10-12", time: -2152872000000.0, text: "1319-6-30 19"},
			{date: "1901-10-13", time: -2152785600000.0, text: "1319-7-1 19"},
			{date: "1901-11-11", time: -2150280000000.0, text: "1319-7-30 19"},
			{date: "1901-11-12", time: -2150193600000.0, text: "1319-8-1 19"},
			{date: "1901-12-11", time: -2147688000000.0, text: "1319-8-30 19"},
			{date: "1901-12-12", time: -2147601600000.0, text: "1319-9-1 19"},
			{date: "2005-1-11", time: 1105444800000.0, text: "1425-11-30 25"},
			{date: "2005-1-12", time: 1105531200000.0, text: "1425-12-1 25"},
			{date: "2005-2-9", time: 1107950400000.0, text: "1425-12-29 25"},
			{date: "2005-2-10", time: 1108036800000.0, text: "1426-1-1 26"},
			{date: "2005-3-10", time: 1110456000000.0, text: "1426-1-29 26"},
			{date: "2005-3-11", time: 1110542400000.0, text: "1426-2-1 26"},
			{date: "2005-4-9", time: 1113048000000.0, text: "1426-2-30 26"},
			{date: "2005-4-10", time: 1113134400000.0, text: "1426-3-1 26"},
			{date: "2005-5-8", time: 1115553600000.0, text: "1426-3-29 26"},
			{date: "2005-5-9", time: 1115640000000.0, text: "1426-4-1 26"},
			{date: "2005-6-7", time: 1118145600000.0, text: "1426-4-30 26"},
			{date: "2005-6-8", time: 1118232000000.0, text: "1426-5-1 26"},
			{date: "2005-7-6", time: 1120651200000.0, text: "1426-5-29 26"},
			{date: "2005-7-7", time: 1120737600000.0, text: "1426-6-1 26"},
			{date: "2005-8-5", time: 1123243200000.0, text: "1426-6-30 26"},
			{date: "2005-8-6", time: 1123329600000.0, text: "1426-7-1 26"},
			{date: "2005-9-4", time: 1125835200000.0, text: "1426-7-30 26"},
			{date: "2005-9-5", time: 1125921600000.0, text: "1426-8-1 26"},
			{date: "2005-10-3", time: 1128340800000.0, text: "1426-8-29 26"},
			{date: "2005-10-4", time: 1128427200000.0, text: "1426-9-1 26"},
			{date: "2005-11-2", time: 1130932800000.0, text: "1426-9-30 26"},
			{date: "2005-11-3", time: 1131019200000.0, text: "1426-10-1 26"},
			{date: "2005-12-2", time: 1133524800000.0, text: "1426-10-30 26"},
			{date: "2005-12-3", time: 1133611200000.0, text: "1426-11-1 26"},
			{date: "2024-1-12", time: 1705060800000.0, text: "1445-6-30 45"},
			{date: "2024-1-13", time: 1705147200000.0, text: "1445-7-1 45"},
			{date: "2024-2-10", time: 1707566400000.0, text: "1445-7-29 45"},
			{date: "2024-2-11", time: 1707652800000.0, text: "1445-8-1 45"},
			{date: "2024-3-10", time: 1710072000000.0, text: "1445-8-29 45"},
			{date: "2024-3-11", time: 1710158400000.0, text: "1445-9-1 45"},
			{date: "2024-4-9", time: 1712664000000.0, text: "1445-9-30 45"},
			{date: "2024-4-10", time: 1712750400000.0, text: "1445-10-1 45"},
			{date: "2024-5-8", time: 1715169600000.0, text: "1445-10-29 45"},
			{date: "2024-5-9", time: 1715256000000.0, text: "1445-11-1 45"},
			{date: "2024-6-6", time: 1717675200000.0, text: "1445-11-29 45"},
			{date: "2024-6-7", time: 1717761600000.0, text: "1445-12-1 45"},
			{date: "2024-7-6", time: 1720267200000.0, text: "1445-12-30 45"},
			{date: "2024-7-7", time: 1720353600000.0, text: "1446-1-1 46"},
			{date: "2024-8-4", time: 1722772800000.0, text: "1446-1-29 46"},
			{date: "2024-8-5", time: 1722859200000.0, text: "1446-2-1 46"},
			{date: "2024-9-3", time: 1725364800000.0, text: "1446-2-30 46"},
			{date: "2024-9-4", time: 1725451200000.0, text: "1446-3-1 46"},
			{date: "2024-10-3", time: 1727956800000.0, text: "1446-3-30 46"},
			{date: "2024-10-4", time: 1728043200000.0, text: "1446-4-1 46"},
			{date: "2024-11-2", time: 1730548800000.0, text: "1446-4-30 46"},
			{date: "2024-11-3", time: 1730635200000.0, text: "1446-5-1 46"},
			{date: "2024-12-1", time: 1733054400000.0, text: "1446-5-29 46"},
			{date: "2024-12-2", time: 1733140800000.0, text: "1446-6-1 46"},
			{date: "2077-11-16", time: 3404289600000.0, text: "1500-12-30 00"},
			{date: "2077-11-17", time: 3404376000000.0, text: ""}
		]);
	}

	public function test_formatUTC_persian()
	{
		assertCalendar("fa-IR", "P", [
			{date: "1601-1-1", time: -11644430400000.0, text: "979-10-11 79"},
			{date: "1995-3-20", time: 795700800000.0, text: "1373-12-29 73"},
			{date: "1995-3-21", time: 795787200000.0, text: "1374-1-1 74"},
			{date: "1996-3-19", time: 827236800000.0, text: "1374-12-29 74"},
			{date: "1996-3-20", time: 827323200000.0, text: "1375-1-1 75"},
			{date: "1997-3-20", time: 858859200000.0, text: "1375-12-30 75"},
			{date: "1997-3-21", time: 858945600000.0, text: "1376-1-1 76"},
			{date: "1998-3-20", time: 890395200000.0, text: "1376-12-29 76"},
			{date: "1998-3-21", time: 890481600000.0, text: "1377-1-1 77"},
			{date: "1999-3-20", time: 921931200000.0, text: "1377-12-29 77"},
			{date: "1999-3-21", time: 922017600000.0, text: "1378-1-1 78"},
			{date: "2000-3-19", time: 953467200000.0, text: "1378-12-29 78"},
			{date: "2000-3-20", time: 953553600000.0, text: "1379-1-1 79"},
			{date: "2001-3-20", time: 985089600000.0, text: "1379-12-30 79"},
			{date: "2001-3-21", time: 985176000000.0, text: "1380-1-1 80"},
			{date: "2002-3-20", time: 1016625600000.0, text: "1380-12-29 80"},
			{date: "2002-3-21", time: 1016712000000.0, text: "1381-1-1 81"},
			{date: "2003-3-20", time: 1048161600000.0, text: "1381-12-29 81"},
			{date: "2003-3-21", time: 1048248000000.0, text: "1382-1-1 82"},
			{date: "2004-3-19", time: 1079697600000.0, text: "1382-12-29 82"},
			{date: "2004-3-20", time: 1079784000000.0, text: "1383-1-1 83"},
			{date: "2005-3-20", time: 1111320000000.0, text: "1383-12-30 83"},
			{date: "2005-3-21", time: 1111406400000.0, text: "1384-1-1 84"},
			{date: "2006-3-20", time: 1142856000000.0, text: "1384-12-29 84"},
			{date: "2006-3-21", time: 1142942400000.0, text: "1385-1-1 85"},
			{date: "2007-3-20", time: 1174392000000.0, text: "1385-12-29 85"},
			{date: "2007-3-21", time: 1174478400000.0, text: "1386-1-1 86"},
			{date: "2008-3-19", time: 1205928000000.0, text: "1386-12-29 86"},
			{date: "2008-3-20", time: 1206014400000.0, text: "1387-1-1 87"},
			{date: "2009-3-20", time: 1237550400000.0, text: "1387-12-30 87"},
			{date: "2009-3-21", time: 1237636800000.0, text: "1388-1-1 88"},
			{date: "2010-3-20", time: 1269086400000.0, text: "1388-12-29 88"},
			{date: "2010-3-21", time: 1269172800000.0, text: "1389-1-1 89"},
			{date: "2011-3-20", time: 1300622400000.0, text: "1389-12-29 89"},
			{date: "2011-3-21", time: 1300708800000.0, text: "1390-1-1 90"},
			{date: "2012-3-19", time: 1332158400000.0, text: "1390-12-29 90"},
			{date: "2012-3-20", time: 1332244800000.0, text: "1391-1-1 91"},
			{date: "2013-3-20", time: 1363780800000.0, text: "1391-12-30 91"},
			{date: "2013-3-21", time: 1363867200000.0, text: "1392-1-1 92"},
			{date: "2014-3-20", time: 1395316800000.0, text: "1392-12-29 92"},
			{date: "2014-3-21", time: 1395403200000.0, text: "1393-1-1 93"},
			{date: "2015-3-20", time: 1426852800000.0, text: "1393-12-29 93"},
			{date: "2015-3-21", time: 1426939200000.0, text: "1394-1-1 94"},
			{date: "2016-3-19", time: 1458388800000.0, text: "1394-12-29 94"},
			{date: "2016-3-20", time: 1458475200000.0, text: "1395-1-1 95"},
			{date: "2017-3-20", time: 1490011200000.0, text: "1395-12-30 95"},
			{date: "2017-3-21", time: 1490097600000.0, text: "1396-1-1 96"},
			{date: "2018-3-20", time: 1521547200000.0, text: "1396-12-29 96"},
			{date: "2018-3-21", time: 1521633600000.0, text: "1397-1-1 97"},
			{date: "2019-3-20", time: 1553083200000.0, text: "1397-12-29 97"},
			{date: "2019-3-21", time: 1553169600000.0, text: "1398-1-1 98"},
			{date: "2020-3-19", time: 1584619200000.0, text: "1398-12-29 98"},
			{date: "2020-3-20", time: 1584705600000.0, text: "1399-1-1 99"},
			{date: "2021-3-20", time: 1616241600000.0, text: "1399-12-30 99"},
			{date: "2021-3-21", time: 1616328000000.0, text: "1400-1-1 00"},
			{date: "2022-3-20", time: 1647777600000.0, text: "1400-12-29 00"},
			{date: "2022-3-21", time: 1647864000000.0, text: "1401-1-1 01"},
			{date: "2023-3-20", time: 1679313600000.0, text: "1401-12-29 01"},
			{date: "2023-3-21", time: 1679400000000.0, text: "1402-1-1 02"},
			{date: "2024-2-20", time: 1708430400000.0, text: "1402-12-1 02"},
			{date: "2024-3-19", time: 1710849600000.0, text: "1402-12-29 02"},
			{date: "2024-3-20", time: 1710936000000.0, text: "1403-1-1 03"},
			{date: "2024-8-22", time: 1724328000000.0, text: "1403-6-1 03"},
			{date: "2024-9-19", time: 1726747200000.0, text: "1403-6-29 03"},
			{date: "2024-9-20", time: 1726833600000.0, text: "1403-6-30 03"},
			{date: "2024-9-21", time: 1726920000000.0, text: "1403-6-31 03"},
			{date: "2024-9-22", time: 1727006400000.0, text: "1403-7-1 03"},
			{date: "2024-10-20", time: 1729425600000.0, text: "1403-7-29 03"},
			{date: "2024-10-21", time: 1729512000000.0, text: "1403-7-30 03"},
			{date: "2024-10-22", time: 1729598400000.0, text: "1403-8-1 03"},
			{date: "2024-11-19", time: 1732017600000.0, text: "1403-8-29 03"},
			{date: "2024-11-20", time: 1732104000000.0, text: "1403-8-30 03"},
			{date: "2025-3-20", time: 1742472000000.0, text: "1403-12-30 03"},
			{date: "2025-3-21", time: 1742558400000.0, text: "1404-1-1 04"},
			{date: "2026-3-20", time: 1774008000000.0, text: "1404-12-29 04"},
			{date: "2026-3-21", time: 1774094400000.0, text: "1405-1-1 05"},
			{date: "2027-3-20", time: 1805544000000.0, text: "1405-12-29 05"},
			{date: "2027-3-21", time: 1805630400000.0, text: "1406-1-1 06"},
			{date: "2028-3-19", time: 1837080000000.0, text: "1406-12-29 06"},
			{date: "2028-3-20", time: 1837166400000.0, text: "1407-1-1 07"},
			{date: "2029-3-19", time: 1868616000000.0, text: "1407-12-29 07"},
			{date: "2029-3-20", time: 1868702400000.0, text: "1408-1-1 08"},
			{date: "2030-3-20", time: 1900238400000.0, text: "1408-12-30 08"},
			{date: "2030-3-21", time: 1900324800000.0, text: "1409-1-1 09"}
		]);
	}

	public function test_formatUTC_buddhist()
	{
		assertCalendar("th-TH", "B", [
			{date: "1601-1-1", time: -11644430400000.0, text: "2144-1-1 44"},
			{date: "1999-12-31", time: 946641600000.0, text: "2542-12-31 42"},
			{date: "2005-3-4", time: 1109937600000.0, text: "2548-3-4 48"}
		]);
	}

	public function test_new_styles()
	{
		var formatter = new DateTimeFormatter("en-US");
		Assert.equals(DateTimeStyle.LONG, formatter.getDateStyle());
		Assert.equals(DateTimeStyle.LONG, formatter.getTimeStyle());
		Assert.equals("en-US", formatter.requestedLocaleIDName);
		formatter = new DateTimeFormatter("en-US", DateTimeStyle.NONE, DateTimeStyle.SHORT);
		Assert.equals("h:mm a", formatter.getDateTimePattern());
		Assert.equals("1:45 PM", formatter.format(second));
		formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.NONE);
		Assert.equals("M/d/yyyy", formatter.getDateTimePattern());
		Assert.equals("11/25/2013", formatter.format(second));
		formatter = new DateTimeFormatter("en-US", DateTimeStyle.NONE, DateTimeStyle.NONE);
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("", formatter.getDateTimePattern());
		Assert.equals("", formatter.format(second));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		formatter = new DateTimeFormatter("en-US", DateTimeStyle.MEDIUM, DateTimeStyle.SHORT);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);
		Assert.equals("Monday, November 25, 2013 1:45 PM", formatter.format(second));
		formatter = new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.MEDIUM);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);
		Assert.equals("11/25/2013 1:45:56 PM", formatter.format(second));
	}

	public function test_new_custom()
	{
		#if flash
		assertNullRejected("Constructor Failed", function() new DateTimeFormatter("en-US", DateTimeStyle.CUSTOM, DateTimeStyle.SHORT));
		assertNullRejected("Constructor Failed", function() new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.CUSTOM));
		assertNullRejected("requestedLocaleIDName", function() new DateTimeFormatter(null));
		#else
		// OpenFL throws no error, as it never has. A program may ask for a style of its own before it gives
		// the pattern
		var usual = new DateTimeFormatter("en-US");

		for (formatter in [
			new DateTimeFormatter("en-US", DateTimeStyle.CUSTOM, DateTimeStyle.SHORT),
			new DateTimeFormatter("en-US", DateTimeStyle.SHORT, DateTimeStyle.CUSTOM),
			new DateTimeFormatter("en-US", DateTimeStyle.CUSTOM, DateTimeStyle.CUSTOM)
		])
		{
			Assert.equals("en-US", formatter.requestedLocaleIDName);
			Assert.equals(usual.format(first), formatter.format(first));
			formatter.setDateTimePattern("yyyy");
			Assert.equals("2013", formatter.format(second));
			Assert.equals(DateTimeStyle.CUSTOM, formatter.getDateStyle());
		}

		var formatter = new DateTimeFormatter(null);
		Assert.isNull(formatter.requestedLocaleIDName);
		Assert.equals("en-US", formatter.actualLocaleIDName);
		Assert.equals(usual.format(first), formatter.format(first));
		#end
	}

	public function test_new_locale()
	{
		var usual = new DateTimeFormatter(LocaleID.DEFAULT);
		assertStatus(LastOperationStatus.NO_ERROR, usual);
		var formatter = new DateTimeFormatter("xx");
		assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, formatter);
		Assert.equals("xx", formatter.requestedLocaleIDName);
		Assert.equals(usual.actualLocaleIDName, formatter.actualLocaleIDName);
		Assert.equals(usual.format(first), formatter.format(first));
		formatter = new DateTimeFormatter("xx", DateTimeStyle.MEDIUM, DateTimeStyle.SHORT);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);
		formatter = new DateTimeFormatter("de-ZZ");
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);
		Assert.equals("de-DE", formatter.actualLocaleIDName);
		formatter = new DateTimeFormatter("DE_de");
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("de-DE", formatter.requestedLocaleIDName);
	}

	public function test_setDateTimeStyles()
	{
		var formatter = new DateTimeFormatter("en-US", DateTimeStyle.MEDIUM, DateTimeStyle.SHORT);
		formatter.setDateTimeStyles(DateTimeStyle.CUSTOM, DateTimeStyle.SHORT);
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.setDateTimeStyles(DateTimeStyle.SHORT, DateTimeStyle.CUSTOM);
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals(DateTimeStyle.MEDIUM, formatter.getDateStyle());
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals(DateTimeStyle.SHORT, formatter.getTimeStyle());
		formatter.setDateTimePattern("d");
		formatter.setDateTimeStyles(DateTimeStyle.SHORT, DateTimeStyle.MEDIUM);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);
		Assert.equals(DateTimeStyle.SHORT, formatter.getDateStyle());
		Assert.equals(DateTimeStyle.MEDIUM, formatter.getTimeStyle());
		Assert.equals("M/d/yyyy h:mm:ss a", formatter.getDateTimePattern());
		formatter.setDateTimeStyles(DateTimeStyle.SHORT, DateTimeStyle.SHORT);
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
	}

	public function test_lastOperationStatus()
	{
		var formatter = new DateTimeFormatter("en-US");
		var calls:Array<Void->Void> = [
			function() formatter.getDateStyle(),
			function() formatter.getTimeStyle(),
			function() formatter.getDateTimePattern(),
			function() formatter.getFirstWeekday(),
			function() formatter.getMonthNames(),
			function() formatter.getWeekdayNames(),
			function() formatter.format(first),
			function() formatter.formatUTC(first)
		];
		for (call in calls)
		{
			formatter.setDateTimePattern("j");
			assertStatus(LastOperationStatus.PATTERN_SYNTAX_ERROR, formatter);
			call();
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
		}
	}
	#end
}

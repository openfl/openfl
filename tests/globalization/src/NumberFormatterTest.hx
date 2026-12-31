package;

import openfl.errors.TypeError;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
import openfl.globalization.NationalDigitsType;
import openfl.globalization.NumberFormatter;
import openfl.system.Capabilities;
#if lime
import lime.system.Locale;
#end
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 on Windows gives.
**/
class NumberFormatterTest extends Test
{
	private static inline var NOT_FOUND:Int = 0x7fffffff;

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

	public function test_getAvailableLocaleIDNames()
	{
		var names = NumberFormatter.getAvailableLocaleIDNames();
		for (name in ["en-US", "de-DE", "fr-FR", "es-ES", "ja-JP", "ar-EG", "zh-CN", "pt-BR", "sr-Latn-RS", "en-150", "es-419"])
		{
			Assert.isTrue(names.indexOf(name) >= 0, name);
		}
		Assert.equals(-1, names.indexOf("xx-YY"));
		Assert.isFalse(names.fixed);
		names.push("mine");
		Assert.equals(-1, NumberFormatter.getAvailableLocaleIDNames().indexOf("mine"));
	}

	public function test_getAvailableLocaleIDNames_areUsedAsTheyAre()
	{
		var names = NumberFormatter.getAvailableLocaleIDNames();
		var i = 0;
		while (i < names.length)
		{
			Assert.equals(names[i], new NumberFormatter(names[i]).actualLocaleIDName);
			i += 25;
		}
	}

	#if !(js && html5)
	// a browser has its own data

	private static var LOCALES:Array<String> = [
		// name, separators, grouping pattern, negative format, digits, -1234567.891
		"en-US|.|,|3;*|1|48|-1,234,567.89",
		"en-GB|.|,|3;*|1|48|-1,234,567.89",
		"en-IN|.|,|3;2;*|1|48|-12,34,567.89",
		"de-DE|,|.|3;*|1|48|-1.234.567,89",
		"de-AT|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"de-CH|.|\u2019|3;*|1|48|-1\u2019234\u2019567.89",
		"fr-FR|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"fr-BE|,|.|3;*|1|48|-1.234.567,89",
		"es-ES|,|.|3;*|1|48|-1.234.567,89",
		"es-MX|.|,|3;*|1|48|-1,234,567.89",
		"it-IT|,|.|3;*|1|48|-1.234.567,89",
		"pt-BR|,|.|3;*|1|48|-1.234.567,89",
		"pt-PT|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"nl-NL|,|.|3;*|1|48|-1.234.567,89",
		"sv-SE|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"pl-PL|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"ru-RU|,|\u00A0|3;*|1|48|-1\u00A0234\u00A0567,89",
		"tr-TR|,|.|3;*|1|48|-1.234.567,89",
		"he-IL|.|,|3;*|1|48|-1,234,567.89",
		"ar-SA|.|,|3;*|1|1632|-\u0661,\u0662\u0663\u0664,\u0665\u0666\u0667.\u0668\u0669",
		"fa-IR|/|,|3;*|3|1776|\u06F1,\u06F2\u06F3\u06F4,\u06F5\u06F6\u06F7/\u06F8\u06F9-",
		"hi-IN|.|,|3;2;*|1|48|-12,34,567.89",
		"bn-BD|.|,|3;2;*|1|2534|-\u09E7\u09E8,\u09E9\u09EA,\u09EB\u09EC\u09ED.\u09EE\u09EF",
		"km-KH|.|,|3;*|2|6112|- \u17E1,\u17E2\u17E3\u17E4,\u17E5\u17E6\u17E7.\u17E8\u17E9",
		"th-TH|.|,|3;*|1|48|-1,234,567.89",
		"ja-JP|.|,|3;*|1|48|-1,234,567.89",
		"ko-KR|.|,|3;*|1|48|-1,234,567.89",
		"zh-CN|.|,|3;*|1|48|-1,234,567.89",
		"sr-Latn-RS|,|.|3;*|1|48|-1.234.567,89",
		"zu-ZA|.|,|3;*|1|48|-1,234,567.89"
	];

	public function test_locales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (line in LOCALES)
		{
			var expected = line.split("|");
			var formatter = new NumberFormatter(expected[0]);
			var actual:Array<String> = [
				formatter.actualLocaleIDName,
				formatter.decimalSeparator,
				formatter.groupingSeparator,
				formatter.groupingPattern,
				Std.string(formatter.negativeNumberFormat),
				Std.string((cast formatter.digitsType : UInt)),
				formatter.formatNumber(-1234567.891)
			];
			Assert.equals(line, actual.join("|"));
			Assert.equals("-", formatter.negativeSymbol);
			Assert.equals(2, formatter.fractionalDigits);
			Assert.isTrue(formatter.leadingZero && formatter.trailingZeros && formatter.useGrouping);
		}
	}

	public function test_fractionalDigits_ofLocales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		Assert.equals(3, new NumberFormatter("nqo-GN").fractionalDigits);
	}
	#else
	public function test_locales_ofBrowser()
	{
		Assert.equals("-1,234,567.89", new NumberFormatter("en-US").formatNumber(-1234567.891));
		Assert.equals("-1.234.567,89", new NumberFormatter("de-DE").formatNumber(-1234567.891));
		Assert.equals("-12,34,567.89", new NumberFormatter("en-IN").formatNumber(-1234567.891));
		Assert.equals("3;2;*", new NumberFormatter("en-IN").groupingPattern);
		Assert.equals("3;*", new NumberFormatter("de-DE").groupingPattern);
		// the browser's sign for Swedish is U+2212, Flash's is always the same
		var swedish = new NumberFormatter("sv-SE");
		Assert.equals("-1\u00A0234\u00A0567,89", swedish.formatNumber(-1234567.891));
		Assert.equals(1, swedish.negativeNumberFormat);
		var arabic = new NumberFormatter("ar-EG");
		Assert.isTrue(arabic.digitsType == NationalDigitsType.ARABIC_INDIC);
		Assert.equals("-\u0661\u066C\u0662\u0663\u0664\u066B\u0665\u0660", arabic.formatNumber(-1234.5));
		// numbers of four digits are not grouped in Spanish, larger ones are
		Assert.equals("3;*", new NumberFormatter("es-ES").groupingPattern);
	}
	#end

	public function test_new()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.equals("en-US", formatter.requestedLocaleIDName);
		Assert.equals("en-US", formatter.actualLocaleIDName);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_new_nameInAnotherForm()
	{
		var formatter = new NumberFormatter("EN_us");
		Assert.equals("en-US", formatter.requestedLocaleIDName);
		Assert.equals("en-US", formatter.actualLocaleIDName);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_new_defaultLocale()
	{
		for (name in [LocaleID.DEFAULT, ""])
		{
			var formatter = new NumberFormatter(name);
			Assert.equals(name, formatter.requestedLocaleIDName);
			Assert.isTrue(NumberFormatter.getAvailableLocaleIDNames().indexOf(formatter.actualLocaleIDName) >= 0);
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		}
	}

	#if (lime && !flash && !(js && html5))
	public function test_new_defaultLocale_ofSystem()
	{
		var usual = Locale.currentLocale;
		// one in the form that Linux has, one with a region there is no data for, and two of no language
		for (line in ["de-DE|de-DE", "fr|fr-FR", "de_AT.UTF-8|de-AT", "sr-Latn-US|sr-Latn-RS", "xx-YY|en-US", "C|en-US"])
		{
			var parts = line.split("|");
			Locale.currentLocale = parts[0];
			for (name in [LocaleID.DEFAULT, ""])
			{
				var formatter = new NumberFormatter(name);
				Assert.equals(parts[1], formatter.actualLocaleIDName);
				Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			}
		}
		Locale.currentLocale = null;
		Assert.equals(new NumberFormatter(Capabilities.language).actualLocaleIDName, new NumberFormatter(LocaleID.DEFAULT).actualLocaleIDName);
		Locale.currentLocale = usual;
	}
	#end

	public function test_new_unknownRegion()
	{
		var formatter = new NumberFormatter("de-YY");
		Assert.equals("de-YY", formatter.requestedLocaleIDName);
		Assert.equals("de-DE", formatter.actualLocaleIDName);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.USING_FALLBACK_WARNING);
		Assert.equals("1.234,50", formatter.formatNumber(1234.5));
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	#if !(js && html5)
	public function test_new_likelyLocales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		assertActualNames([
			"uz-AF|uz-Arab-AF", "pa-PK|pa-Arab-PK", "az|az-Latn-AZ", "az-Cyrl|az-Cyrl-AZ", "shi|shi", "en-us-!|en-US", "en-Latn-US|en-US",
			"sd|sd", "EN-US@|en-US"
		], LastOperationStatus.NO_ERROR);
		// a region that Flash has no data for
		assertActualNames([
			"de-AA|de-DE", "sr-Latn-US|sr-Latn-RS", "sr-Cyrl-US|sr-Cyrl-RS", "sr-US|sr-Cyrl-RS", "az-Cyrl-US|az-Cyrl-AZ",
			"az-US|az-Latn-AZ", "zh-US|zh-CN", "zh-Hant-US|zh-HK", "uz-US|uz-Cyrl-UZ", "pa-Arab-US|pa-Arab-PK", "pa-US|pa-IN",
			"mn-Mong-US|mn-Mong-CN", "mn-US|mn-MN", "tzm-US|tzm-Latn-DZ", "tzm-Tfng-US|tzm-Tfng-MA", "sd-US|sd-Arab-PK", "agq-US|agq-CM",
			"eo-US|eo-001", "pap-US|pap-029", "lrc-US|lrc-IQ", "ff-Latn-US|ff-Latn-BF", "chr-Cher-ZZ|chr-Cher-US", "lkt-ZZ|lkt-US",
			"shi-US|shi", "vai-US|vai", "ff-US|ff", "en-Latn-ZZ|en-US"
		], LastOperationStatus.USING_FALLBACK_WARNING);
		// a script that is not the language's own
		assertActualNames([
			"az-IR|en-US", "ku-TR|en-US", "ha-SD|en-US", "de-Cyrl|en-US", "en-Cyrl-US|en-US", "zh-Latn-US|en-US", "ff-Adlm-US|en-US",
			"en-US;a=b|en-US", "!x|en-US"
		], LastOperationStatus.USING_DEFAULT_WARNING);
	}

	private function assertActualNames(names:Array<String>, status:LastOperationStatus):Void
	{
		for (line in names)
		{
			var parts = line.split("|");
			var formatter = new NumberFormatter(parts[0]);
			Assert.equals(parts[1], formatter.actualLocaleIDName, line);
			Assert.isTrue(formatter.lastOperationStatus == status, line);
		}
	}
	#end

	public function test_new_unknownLocale()
	{
		var usual = new NumberFormatter(LocaleID.DEFAULT).actualLocaleIDName;
		for (name in ["xx-YY", "de-Xxxx", "en-US-x"])
		{
			var formatter = new NumberFormatter(name);
			Assert.equals(usual, formatter.actualLocaleIDName);
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.USING_DEFAULT_WARNING, name);
		}
		Assert.equals("xx-YY", new NumberFormatter("XX-yy").requestedLocaleIDName);
	}

	public function test_new_nearestLocale()
	{
		// the region or script that is left out is the likely one
		Assert.equals("de", new NumberFormatter("de").requestedLocaleIDName);
		#if !(js && html5)
		Assert.equals("de-DE", new NumberFormatter("de").actualLocaleIDName);
		Assert.equals("de-DE", new NumberFormatter("de-Latn").actualLocaleIDName);
		Assert.equals("de-CH", new NumberFormatter("de-Latn-CH").actualLocaleIDName);
		Assert.equals("zh-TW", new NumberFormatter("zh-Hant").actualLocaleIDName);
		Assert.equals("zh-HK", new NumberFormatter("zh-Hant-HK").actualLocaleIDName);
		Assert.equals("pa-Arab-PK", new NumberFormatter("pa-PK").actualLocaleIDName);
		Assert.equals("uz-Cyrl-UZ", new NumberFormatter("uz").actualLocaleIDName);
		Assert.equals("ca-ES-VALENCIA", new NumberFormatter("ca-ES-valencia").actualLocaleIDName);
		Assert.equals("no", new NumberFormatter("no-NO").actualLocaleIDName);
		#end
	}

	public function test_new_null()
	{
		assertNullRejected("requestedLocaleIDName", function() new NumberFormatter(null));
	}

	public function test_formatNumber()
	{
		var formatter = new NumberFormatter("en-US");
		var expected:Array<Dynamic> = [
			0, "0.00",
			1, "1.00",
			-1, "-1.00",
			0.5, "0.50",
			-0.5, "-0.50",
			0.125, "0.13",
			0.375, "0.38",
			0.05, "0.05",
			999.995, "1,000.00",
			999.5, "999.50",
			1234.5, "1,234.50",
			12345, "12,345.00",
			123456789, "123,456,789.00",
			0.999, "1.00",
			1.0000001, "1.00",
			1e-7, "0.00",
			1e15, "1,000,000,000,000,000.00",
			9007199254740992.0, "9,007,199,254,740,992.00",
			1e20, "100,000,000,000,000,000,000.00",
			1.5e21, "1,500,000,000,000,000,000,000.00",
			1e22, "10,000,000,000,000,000,000,000.00",
			123456789012345680.0, "123,456,789,012,345,680.00"
		];
		var i = 0;
		while (i < expected.length)
		{
			var value:Float = expected[i];
			Assert.equals(expected[i + 1], formatter.formatNumber(value));
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			i += 2;
		}
	}

	public function test_formatNumber_roundsInDecimal()
	{
		// the nearest binary numbers are below 1.005 and 2.675
		var formatter = new NumberFormatter("en-US");
		Assert.equals("1.01", formatter.formatNumber(1.005));
		Assert.equals("2.68", formatter.formatNumber(2.675));
		formatter.fractionalDigits = 0;
		Assert.equals("1", formatter.formatNumber(0.5));
		Assert.equals("2", formatter.formatNumber(1.5));
		Assert.equals("3", formatter.formatNumber(2.5));
		Assert.equals("-1", formatter.formatNumber(-0.5));
		Assert.equals("0", formatter.formatNumber(0.45));
		formatter.fractionalDigits = 8;
		Assert.equals("1.00000001", formatter.formatNumber(1.000000005));
		Assert.equals("0.00000001", formatter.formatNumber(4.9999e-9));
	}

	public function test_formatNumber_ninthDigit()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.fractionalDigits = 9;
		var expected:Array<Dynamic> = [
			0.0009765625, "0.000976563",
			0.0029296875, "0.002929688",
			1.0009765625, "1.000976563",
			0.00048828125, "0.000488281",
			0.00146484375, "0.001464844",
			5e-10, "0.000000001",
			4.9e-10, "0.000000000",
			1.4999e-9, "0.000000001",
			2.5e-9, "0.000000003",
			0.1234567895, "0.123456789",
			1000000000000000.1, "1,000,000,000,000,000.125000000",
			123456.7890625, "123,456.789062500",
			4503599627370495.5, "4,503,599,627,370,495.500000000"
		];
		var i = 0;
		while (i < expected.length)
		{
			var value:Float = expected[i];
			Assert.equals(expected[i + 1], formatter.formatNumber(value));
			i += 2;
		}
	}

	public function test_formatNumber_signOfZero()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.equals("0.00", formatter.formatNumber(-1 / Math.POSITIVE_INFINITY));
		Assert.equals("0.00", formatter.formatNumber(-0.004));
		Assert.equals("-0.01", formatter.formatNumber(-0.005));
		formatter.negativeNumberFormat = 0;
		Assert.equals("0.00", formatter.formatNumber(-0.001));
		Assert.equals("(0.01)", formatter.formatNumber(-0.01));
	}

	public function test_formatNumber_notFinite()
	{
		var formatter = new NumberFormatter("en-US");
		for (format in 0...5)
		{
			formatter.negativeNumberFormat = format;
			Assert.equals("NaN", formatter.formatNumber(Math.NaN));
			Assert.equals("\u221E", formatter.formatNumber(Math.POSITIVE_INFINITY));
			Assert.equals("-\u221E", formatter.formatNumber(Math.NEGATIVE_INFINITY));
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		}
		// NaN alone leaves the status as it was
		formatter.negativeSymbol = "";
		formatter.formatNumber(Math.NaN);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.UNSUPPORTED_ERROR);
		formatter.formatNumber(Math.POSITIVE_INFINITY);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_formatNumber_largest()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.useGrouping = false;
		formatter.fractionalDigits = 0;
		Assert.equals("10000000000000000159028911097599180468360808563945281389781327557747838772170381060813469985856815104",
			formatter.formatNumber(1e100));
		Assert.equals("17976931348623157081452742373170435679807056752584499659891747680315726078002853876058955863276687817154045895"
			+ "35143824642343213268894641827684675467035375169860499105765512820762454900903893289440758685084551339423045832"
			+ "36903222948165808559332123348274797826204144723168738177180919299881250404026184124858368", formatter.formatNumber(1.7976931348623157e308));
	}

	public function test_formatInt()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.equals("0.00", formatter.formatInt(0));
		Assert.equals("999.00", formatter.formatInt(999));
		Assert.equals("1,000.00", formatter.formatInt(1000));
		Assert.equals("2,147,483,647.00", formatter.formatInt(2147483647));
		Assert.equals("-2,147,483,648.00", formatter.formatInt(-2147483648));
		formatter.fractionalDigits = 0;
		Assert.equals("5", formatter.formatInt(5));
	}

	public function test_formatUint()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.equals("0.00", formatter.formatUint(0));
		Assert.equals("1,000.00", formatter.formatUint(1000));
		Assert.equals("4,294,967,295.00", formatter.formatUint(0xFFFFFFFF));
	}

	public function test_formatNumber_fails()
	{
		// digits in a separator could not be told from the number's own
		for (separator in ["5", "a5", "5a", "12", "0", "9"])
		{
			var formatter = new NumberFormatter("en-US");
			formatter.decimalSeparator = separator;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals("-1234567.891000000", formatter.formatNumber(-1234567.891));
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
			formatter = new NumberFormatter("en-US");
			formatter.groupingSeparator = separator;
			formatter.digitsType = NationalDigitsType.THAI;
			formatter.negativeNumberFormat = 0;
			Assert.equals("-1234.500000000", formatter.formatNumber(-1234.5));
			Assert.equals("0.000000000", formatter.formatNumber(0));
			Assert.equals("-0.000000000", formatter.formatNumber(-1 / Math.POSITIVE_INFINITY));
			Assert.equals("-0.000000000", formatter.formatNumber(-1e-10));
		}
	}

	public function test_decimalSeparator()
	{
		var formatter = new NumberFormatter("en-US");
		for (separator in [",", "abc", " ", "-", "\u066B"])
		{
			formatter.decimalSeparator = separator;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(separator, formatter.decimalSeparator);
			Assert.equals("-1,234,567" + separator + "89", formatter.formatNumber(-1234567.891));
		}
		for (separator in ["", "abcd", "\u066B\u066B\u066B\u066B"])
		{
			formatter.decimalSeparator = separator;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
			Assert.equals("\u066B", formatter.decimalSeparator);
		}
		formatter.fractionalDigits = 0;
		assertNullRejected("value", function() formatter.decimalSeparator = null);
		Assert.equals("\u066B", formatter.decimalSeparator);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_decimalSeparator_beyondBasicPlane()
	{
		// such a character counts as two
		var separator = "\u{10000}";
		var formatter = new NumberFormatter("en-US");
		formatter.decimalSeparator = separator + separator;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
		Assert.equals(".", formatter.decimalSeparator);
		for (text in [separator + ",", "\uFFFF\uFFFF\uFFFF"])
		{
			formatter.decimalSeparator = text;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals("1" + text + "50", formatter.formatNumber(1.5));
		}
	}

	public function test_groupingSeparator()
	{
		var formatter = new NumberFormatter("en-US");
		for (separator in ["", ".", "abc", " ", "\u2019"])
		{
			formatter.groupingSeparator = separator;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(separator, formatter.groupingSeparator);
			Assert.equals("-1" + separator + "234" + separator + "567.89", formatter.formatNumber(-1234567.891));
		}
		formatter.groupingSeparator = "abcd";
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
		Assert.equals("\u2019", formatter.groupingSeparator);
		assertNullRejected("value", function() formatter.groupingSeparator = null);
		Assert.equals("\u2019", formatter.groupingSeparator);
	}

	public function test_groupingPattern()
	{
		var formatter = new NumberFormatter("en-US");
		var expected = [
			"3;*", "-1,234,567.89",
			"3", "-1234,567.89",
			"3;2;*", "-12,34,567.89",
			"3;2", "-12,34,567.89",
			"*", "-1234567.89",
			"1;2;3;*", "-1,234,56,7.89",
			"1;2", "-1234,56,7.89",
			"2;*", "-1,23,45,67.89",
			"4;*", "-123,4567.89",
			"9;*", "-1234567.89",
			"1;2;3;4;*", "-1,234,56,7.89"
		];
		var i = 0;
		while (i < expected.length)
		{
			formatter.groupingPattern = expected[i];
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(expected[i], formatter.groupingPattern);
			Assert.equals(expected[i + 1], formatter.formatNumber(-1234567.891));
			i += 2;
		}
	}

	public function test_groupingPattern_invalid()
	{
		var formatter = new NumberFormatter("en-US");
		for (pattern in [
			"", "3;0", "0", "0;*", "10;*", "3;2;1;4;5;*", "abc", "3;a", "3,2", " 3;*", "3;*;", "3;;2", ";", "3;", "3;*;2", "-3", "32;*", "*;3", "**", "3*"
		])
		{
			formatter.groupingPattern = pattern;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, pattern);
			Assert.equals("3;*", formatter.groupingPattern);
		}
		assertNullRejected("value", function() formatter.groupingPattern = null);
		Assert.equals("3;*", formatter.groupingPattern);
	}

	public function test_groupingPattern_tooManySizes()
	{
		var formatter = new NumberFormatter("en-US");
		for (pattern in ["1;2;3;4", "1;2;3;4;5", "3;3;3;3;3"])
		{
			formatter.groupingPattern = pattern;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			formatter.useGrouping = true;
			Assert.equals("-139.680000000", formatter.formatNumber(-139.68));
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
			formatter.useGrouping = false;
			Assert.equals("-139.68", formatter.formatNumber(-139.68));
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		}
	}

	public function test_negativeNumberFormat()
	{
		var formatter = new NumberFormatter("en-US");
		var expected = ["(1,234.50)", "-1,234.50", "- 1,234.50", "1,234.50-", "1,234.50 -"];
		for (i in 0...expected.length)
		{
			formatter.negativeNumberFormat = i;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(i, formatter.negativeNumberFormat);
			Assert.equals(expected[i], formatter.formatNumber(-1234.5));
			Assert.equals("1,234.50", formatter.formatNumber(1234.5));
			Assert.equals(-1234.5, formatter.parseNumber(expected[i]));
		}
		for (value in [5, 100])
		{
			formatter.negativeNumberFormat = value;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.INVALID_ATTR_VALUE);
			Assert.equals(4, formatter.negativeNumberFormat);
		}
		formatter.negativeNumberFormat = 0xFFFFFFFF;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
		Assert.equals(4, formatter.negativeNumberFormat);
	}

	public function test_negativeSymbol()
	{
		var formatter = new NumberFormatter("en-US");
		for (symbol in ["", "-", "~"])
		{
			formatter.negativeSymbol = symbol;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.UNSUPPORTED_ERROR);
			Assert.equals("-", formatter.negativeSymbol);
		}
		formatter.useGrouping = true;
		assertNullRejected("value", function() formatter.negativeSymbol = null);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_digitsType()
	{
		var formatter = new NumberFormatter("en-US");
		var expected:Map<Int, String> = [
			0x0030 => "0123456789",
			0x0660 => "\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669",
			0x0966 => "\u0966\u0967\u0968\u0969\u096A\u096B\u096C\u096D\u096E\u096F",
			0xFF10 => "\uFF10\uFF11\uFF12\uFF13\uFF14\uFF15\uFF16\uFF17\uFF18\uFF19"
		];
		formatter.useGrouping = false;
		formatter.fractionalDigits = 0;
		for (type in expected.keys())
		{
			formatter.digitsType = cast type;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(type, (cast formatter.digitsType : Int));
			Assert.equals("1" == expected.get(type).charAt(1) ? "1023456789" : swapFirstTwo(expected.get(type)), formatter.formatNumber(1023456789));
			Assert.equals(1023456789, formatter.parseNumber(formatter.formatNumber(1023456789)));
		}
	}

	private function swapFirstTwo(digits:String):String
	{
		var size = Std.int(digits.length / 10);
		return digits.substr(size, size) + digits.substr(0, size) + digits.substr(size * 2);
	}

	public function test_digitsType_anyNumber()
	{
		// a value that is no zero is taken for one
		var formatter = new NumberFormatter("en-US");
		formatter.digitsType = cast 0x31;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.equals("-2,345,678.9:", formatter.formatNumber(-1234567.89));
		formatter.digitsType = cast 0xFFFFFFFF;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
		Assert.equals(0x31, (cast formatter.digitsType : Int));
		formatter.digitsType = cast 0;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.equals(0, (cast formatter.digitsType : Int));
	}

	public function test_fractionalDigits()
	{
		var formatter = new NumberFormatter("en-US");
		var expected = ["-1,234,568", "-1,234,567.9", "-1,234,567.89", "-1,234,567.891", "-1,234,567.8910"];
		for (i in 0...expected.length)
		{
			formatter.fractionalDigits = i;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(i, formatter.fractionalDigits);
			Assert.equals(expected[i], formatter.formatNumber(-1234567.891));
		}
		formatter.fractionalDigits = -1;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
		Assert.equals(4, formatter.fractionalDigits);
		formatter.fractionalDigits = 9;
		Assert.equals("0.333333333", formatter.formatNumber(1 / 3));
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		formatter.fractionalDigits = 10;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.equals(10, formatter.fractionalDigits);
		Assert.equals("1000.666666667", formatter.formatNumber(1000 + 2 / 3));
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
	}

	public function test_fractionalDigits_large()
	{
		// 16 bits of the number are kept
		for (line in [
			[32767, 32767], [32768, -32768], [65535, -1], [65536, 0], [65537, 1], [65545, 9], [100000, -31072], [0x7FFFFFFF, -1]
		])
		{
			var formatter = new NumberFormatter("en-US");
			formatter.fractionalDigits = line[0];
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(line[1], formatter.fractionalDigits);
			var digits = line[1], isUsable = digits >= 0 && digits <= 9;
			var expected = digits == 0 ? "1,235" : digits == 1 ? "1,234.6" : digits == 9 ? "1,234.567890000" : "1234.567890000";
			Assert.equals(expected, formatter.formatNumber(1234.56789));
			Assert.isTrue(formatter.lastOperationStatus == (isUsable ? LastOperationStatus.NO_ERROR : LastOperationStatus.ILLEGAL_ARGUMENT_ERROR));
		}
		// but the sign is looked at before that
		for (digits in [-32769, -65535, -65536, -2147483648])
		{
			var formatter = new NumberFormatter("en-US");
			formatter.fractionalDigits = digits;
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.ILLEGAL_ARGUMENT_ERROR);
			Assert.equals(2, formatter.fractionalDigits);
		}
	}

	public function test_leadingZero()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.negativeSymbol = "";
		formatter.leadingZero = false;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.isFalse(formatter.leadingZero);
		formatter.fractionalDigits = 3;
		Assert.equals(".000", formatter.formatNumber(0));
		Assert.equals(".500", formatter.formatNumber(0.5));
		Assert.equals("-.500", formatter.formatNumber(-0.5));
		Assert.equals("1.000", formatter.formatNumber(1));
		Assert.equals("100.000", formatter.formatNumber(100));
		formatter.fractionalDigits = 0;
		Assert.equals("0", formatter.formatNumber(0));
		Assert.equals("0", formatter.formatNumber(0.4));
		Assert.equals("1", formatter.formatNumber(0.5));
	}

	public function test_trailingZeros()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.negativeSymbol = "";
		formatter.trailingZeros = false;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.isFalse(formatter.trailingZeros);
		formatter.fractionalDigits = 3;
		Assert.equals("0", formatter.formatNumber(0));
		Assert.equals("1.5", formatter.formatNumber(1.5));
		Assert.equals("1.235", formatter.formatNumber(1.2345));
		Assert.equals("1", formatter.formatNumber(1.0001));
		Assert.equals("10.1", formatter.formatNumber(10.1));
		Assert.equals("100", formatter.formatNumber(100));
		formatter.leadingZero = false;
		Assert.equals("0", formatter.formatNumber(0));
		Assert.equals("0", formatter.formatNumber(0.0001));
		Assert.equals("-.5", formatter.formatNumber(-0.5));
		Assert.equals(".001", formatter.formatNumber(0.001));
	}

	public function test_useGrouping()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.negativeSymbol = "";
		formatter.useGrouping = false;
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
		Assert.isFalse(formatter.useGrouping);
		Assert.equals("-1234567.89", formatter.formatNumber(-1234567.891));
		// a grouped number can still be read
		Assert.equals(1234.5, formatter.parseNumber("1,234.5"));
	}

	private static var NUMBERS_IN_TEXTS:Array<Dynamic> = [
		// text, number found, its place, the text as one number
		"0", 0, 0, 1, 0,
		"-5", -5, 0, 2, -5,
		"+5", 5, 1, 2, null,
		"- 5", -5, 0, 3, -5,
		"-  5", 5, 3, 4, null,
		"5-", 5, 0, 1, null,
		"(5)", 5, 1, 2, null,
		"(-5)", -5, 1, 3, null,
		"--5", -5, 1, 3, null,
		"1234", 1234, 0, 4, 1234,
		"1,234", 1234, 0, 5, 1234,
		"1,2,3,4", 1234, 0, 7, 1234,
		"1,,234", 1, 0, 1, null,
		",123", 123, 1, 4, null,
		"123,", 123, 0, 3, null,
		"1.5", 1.5, 0, 3, 1.5,
		".5", 0.5, 0, 2, 0.5,
		"5.", 5, 0, 2, 5,
		"-.5", -0.5, 0, 3, -0.5,
		"1.2.3", 1.2, 0, 3, null,
		"1.234,5", 1.234, 0, 5, null,
		"1,234.56", 1234.56, 0, 8, 1234.56,
		"1e5", 1, 0, 1, null,
		"0x10", 0, 0, 1, null,
		"12abc34", 12, 0, 2, null,
		"abc -12 def", -12, 4, 7, null,
		"abc-12def", -12, 3, 6, null,
		"  12  ", 12, 2, 4, 12,
		"\t12", 12, 1, 3, null,
		"12\n", 12, 0, 2, null,
		"$12.50 USD", 12.5, 1, 6, null,
		"Order 1,234.50 now", 1234.5, 6, 14, null,
		"1 234", 1, 0, 1, null,
		"00012", 12, 0, 5, 12,
		"0.0000001", 1e-7, 0, 9, 1e-7,
		"1. ", 1, 0, 2, 1,
		"12-34", 12, 0, 2, null,
		"-1-", -1, 0, 2, null
	];

	public function test_parse()
	{
		var formatter = new NumberFormatter("en-US");
		var i = 0;
		while (i < NUMBERS_IN_TEXTS.length)
		{
			var text:String = NUMBERS_IN_TEXTS[i];
			var value:Float = NUMBERS_IN_TEXTS[i + 1];
			var result = formatter.parse(text);
			Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.floatEquals(value, result.value);
			Assert.equals(NUMBERS_IN_TEXTS[i + 2], result.startIndex, text);
			Assert.equals(NUMBERS_IN_TEXTS[i + 3], result.endIndex, text);

			var number = formatter.parseNumber(text);
			if (NUMBERS_IN_TEXTS[i + 4] == null)
			{
				Assert.isTrue(Math.isNaN(number), text);
				Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.PARSE_ERROR);
			}
			else
			{
				Assert.floatEquals(value, number);
				Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.NO_ERROR);
			}
			i += 5;
		}
	}

	public function test_parse_noNumber()
	{
		var formatter = new NumberFormatter("en-US");
		for (text in ["", " ", ".", ",", "-", "-.", "abc", "NaN", "Infinity", "\u221E", "(", "()"])
		{
			var status = text == "" ? LastOperationStatus.ILLEGAL_ARGUMENT_ERROR : LastOperationStatus.PARSE_ERROR;
			formatter.useGrouping = true;
			var result = formatter.parse(text);
			Assert.isTrue(Math.isNaN(result.value));
			Assert.equals(NOT_FOUND, result.startIndex);
			Assert.equals(NOT_FOUND, result.endIndex);
			Assert.isTrue(formatter.lastOperationStatus == status, text);
			formatter.useGrouping = true;
			Assert.isTrue(Math.isNaN(formatter.parseNumber(text)));
			Assert.isTrue(formatter.lastOperationStatus == status, text);
		}
	}

	public function test_parse_negativeFormats()
	{
		// how much of each text is the number, format by format
		var expected:Map<String, Array<String>> = [
			"(5)" => ["(5)", "5", "5", "5", "5"],
			"( 5 )" => ["( 5 )", "5", "5", "5", "5"],
			"-5" => ["5", "-5", "-5", "5", "5"],
			"- 5" => ["5", "- 5", "- 5", "5", "5"],
			"5-" => ["5", "5", "5", "5-", "5-"],
			"5 -" => ["5", "5", "5", "5 -", "5 -"],
			"5  -" => ["5", "5", "5", "5", "5"],
			"5)" => ["5", "5", "5", "5", "5"],
			"(5" => ["5", "5", "5", "5", "5"]
		];
		var formatter = new NumberFormatter("en-US");
		for (text in expected.keys())
		{
			for (format in 0...5)
			{
				formatter.negativeNumberFormat = format;
				var number = expected.get(text)[format];
				var result = formatter.parse(text);
				Assert.equals(number, text.substring(result.startIndex, result.endIndex));
				Assert.equals(number == "5" ? 5 : -5, result.value);
				var whole = formatter.parseNumber(text);
				Assert.isTrue(number == text ? whole == result.value : Math.isNaN(whole));
			}
		}
	}

	public function test_parse_otherCharacters()
	{
		var formatter = new NumberFormatter("en-US");
		var expected:Map<String, Float> = [
			"\u0661\u0662\u0663.\u0665" => 123.5,
			"\uFF11\uFF12" => 12,
			"\uFF11\uFF0C\uFF12\uFF13\uFF14\uFF0E\uFF15" => 1234.5,
			"\u06F1" => 1,
			"1\u0662" => 12,
			"\u22125" => -5,
			"\uFE635" => -5,
			"\uFF0D5" => -5,
			"-\u00A05" => -5,
			"\u30005\u2003" => 5,
			"\u202A5\u202C" => 5
		];
		for (text in expected.keys())
		{
			Assert.equals(expected.get(text), formatter.parseNumber(text));
			Assert.equals(expected.get(text), formatter.parse(text).value);
		}
		for (text in ["\u20135", "-\u200F5", "5\u200E", "\uFEFF5", "-\t5", "\u202A\u202A5"])
		{
			Assert.isTrue(Math.isNaN(formatter.parseNumber(text)));
			Assert.equals(5, formatter.parse(text).value);
		}
	}

	public function test_parse_digitsBeyondBasicPlane()
	{
		// the Osmanya digits
		var formatter = new NumberFormatter("en-US");
		formatter.digitsType = NationalDigitsType.OSMANYA;
		var text = formatter.formatNumber(1234.5);
		Assert.equals(1234.5, formatter.parseNumber(text));
		var result = formatter.parse("a" + text + "b");
		Assert.equals(1234.5, result.value);
		Assert.equals(text, ("a" + text + "b").substring(result.startIndex, result.endIndex));
	}

	public function test_parse_separators()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.decimalSeparator = ",";
		formatter.groupingSeparator = "\u00A0";
		Assert.equals(1234.5, formatter.parseNumber("1\u00A0234,5"));
		// any space will do
		Assert.equals(1234.5, formatter.parseNumber("1 234,5"));
		Assert.equals(1234.5, formatter.parseNumber("1\u202F234,5"));
		Assert.equals(12, formatter.parseNumber("12 "));
		Assert.isTrue(Math.isNaN(formatter.parseNumber("1.234,5")));
		Assert.isTrue(Math.isNaN(formatter.parseNumber("1  234")));

		formatter.groupingSeparator = "ab";
		formatter.decimalSeparator = "cd";
		Assert.equals(1234.5, formatter.parseNumber("1ab234cd5"));
		Assert.isTrue(Math.isNaN(formatter.parseNumber("1a234")));
		Assert.isTrue(Math.isNaN(formatter.parseNumber("1c5")));

		// the same text for both divides groups
		formatter.groupingSeparator = ".";
		formatter.decimalSeparator = ".";
		Assert.equals(12345, formatter.parseNumber("1.234.5"));

		formatter.groupingSeparator = "";
		Assert.equals(1.5, formatter.parseNumber("1.5"));
		Assert.isTrue(Math.isNaN(formatter.parseNumber("1,234.5")));

		formatter.groupingSeparator = "-";
		Assert.equals(-1234.5, formatter.parseNumber("-1-234.5"));
	}

	public function test_parse_likeFlash()
	{
		// a negative format, a type of digits, or the two separators; the text; and what Flash reads: the number, the
		// part of the text that is the number, and what parseNumber() gives
		for (line in [
			"n0|1:|1|1|", "n0|1/|1|1|", "n0|00|0|00|0", "n0|1,0|10|1,0|10", "n0|1,05|105|1,05|105", "n0|1,005.0|1005|1,005.0|1005",
			"n0|.05|0.05|.05|0.05", "n0|.0|0|.0|0", "n0|5.|5|5.|5", "n0|5,|5|5|", "n0|(5|5|5|", "n0|(5 |5|5|", "n0|5 (|5|5|",
			"n0|5 -|5|5|", "n0|- 5|5|5|", "n0|( 5)|-5|( 5)|-5", "n0|(5 )|-5|(5 )|-5", "n0|( 5 )|-5|( 5 )|-5", "n0|-|||", "n0|- |||",
			"n0|(|||", "n0|\u202d5|5|\u202d5|5", "n0|\u202e5|5|5|", "n0|\u202a5|5|\u202a5|5", "n0|\u20295|5|5|", "n0|5\u202d|5|5\u202d|5",
			"n0|\u20005|5|5|5", "n0|5\u200a|5|5|5", "n0|\u200b5|5|5|", "n0|5\u200b|5|5|", "n0|\u1fff5|5|5|", "n0|-\u202d5|5|\u202d5|",
			"n0|\u202d-5|5|5|", "n0|\uff08\uff15\uff09|-5|\uff08\uff15\uff09|-5", "n1|- 5|-5|- 5|-5", "n1|-\u202d5|5|\u202d5|",
			"n1|\u202d-5|-5|\u202d-5|-5", "n1|\uff0d5|-5|\uff0d5|-5", "n1|5 -|5|5|", "n1|-|||", "n1|- |||", "n4|5 -|-5|5 -|-5",
			"n4|5 |5|5|5", "n4|5 (|5|5|", "n4|- 5|5|5|", "d65|BC|12|BC|12", "d65|J|9|J|9", "d65|K|||", "d65|@|||", "d65|\uff21|0|\uff21|0",
			"d65|1:|1|1|", "d9312|\u2460\u2461|1|\u2460\u2461|1", "d9312|\u2469|9|\u2469|9", "d9312|\u246a|||", "s! ,|1!5|1.5|1!5|1.5",
			"s! ,|1\uff015|1.5|1\uff015|1.5", "s! ,|1.5|1|1|", "s! ,|1 |1|1|1", "s~ ,|1~5|1.5|1~5|1.5", "s~ ,|1\uff5e5|1.5|1\uff5e5|1.5",
			"s. !|1!5|15|1!5|15", "s. !|1\uff015|15|1\uff015|15", "sab ,|1ab5|1.5|1ab5|1.5", "sab ,|1a5|1|1|", "sab ,|1a|1|1|",
			"sab ,|1ab|1|1ab|1", "sab ,|ab5|0.5|ab5|0.5", "sab ,|a|||", "s. ab|1ab5|15|1ab5|15", "s. ab|1a5|1|1|", "s. ab|1a|1|1|",
			"s. ab|1ab|1|1|", "s. ab|ab5|5|5|", "s  ,|1 5|1.5|1 5|1.5", "s  ,|1\u00a05|1.5|1\u00a05|1.5", "s  ,|1\u20095|1|1|",
			"s  ,|1 |1|1 |1", "s.  |1 5|15|1 5|15", "s.  |1 |1|1|1", "s.  |1\u30005|15|1\u30005|15", "s\uff01 ,|1!5|1.5|1!5|1.5",
			"s\uff01 ,|1\uff015|1.5|1\uff015|1.5"
		])
		{
			var parts = line.split("|");
			var setting = parts[0].substr(1);
			var formatter = new NumberFormatter("en-US");
			switch (parts[0].charAt(0))
			{
				case "n":
					formatter.negativeNumberFormat = Std.parseInt(setting);
				case "d":
					var zero:Int = Std.parseInt(setting);
					formatter.digitsType = cast zero;
				default:
					var space = setting.indexOf(" ", 1);
					formatter.decimalSeparator = setting.substr(0, space);
					formatter.groupingSeparator = setting.substr(space + 1);
			}
			var result = formatter.parse(parts[1]);
			Assert.equals(parts[2], Math.isNaN(result.value) ? "" : "" + result.value, line);
			if (parts[2] != "") Assert.equals(parts[3], parts[1].substring(result.startIndex, result.endIndex), line);
			var number = formatter.parseNumber(parts[1]);
			Assert.equals(parts[4], Math.isNaN(number) ? "" : "" + number, line);
		}
	}

	public function test_parse_long()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.isTrue(Math.abs(formatter.parseNumber("99999999999999999999") / 1e20 - 1) < 1e-15);
		Assert.isTrue(Math.abs(formatter.parseNumber("123456789012345678901234567890") / 1.2345678901234568e29 - 1) < 1e-15);
		Assert.isTrue(Math.abs(formatter.parseNumber("0.1234567890123456789") - 0.12345678901234568) < 1e-15);
		Assert.equals(4294967296.0, formatter.parseNumber("4294967296"));
		// as in AIR 32 more digits after the point than a Float can scale are no number
		Assert.isTrue(Math.abs(formatter.parseNumber("1." + StringTools.rpad("", "5", 308)) - 1.5555555555555556) < 1e-15);
		Assert.isTrue(Math.isNaN(formatter.parseNumber("0." + StringTools.rpad("", "5", 400))));
		Assert.equals(3, formatter.parseNumber("3." + StringTools.rpad("", "0", 400)));
	}

	public function test_parse_minusZero()
	{
		var formatter = new NumberFormatter("en-US");
		Assert.equals(Math.NEGATIVE_INFINITY, 1 / formatter.parseNumber("-0"));
		Assert.equals(Math.POSITIVE_INFINITY, 1 / formatter.parseNumber("0"));
	}

	public function test_parse_null()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.negativeSymbol = "";
		assertNullRejected("parseString", function() formatter.parse(null));
		assertNullRejected("parseString", function() formatter.parseNumber(null));
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.UNSUPPORTED_ERROR);
	}

	public function test_lastOperationStatus_ofReading()
	{
		var formatter = new NumberFormatter("en-US");
		formatter.negativeSymbol = "";
		var read:Array<Dynamic> = [
			formatter.actualLocaleIDName, formatter.decimalSeparator, formatter.digitsType, formatter.fractionalDigits, formatter.groupingPattern,
			formatter.groupingSeparator, formatter.leadingZero, formatter.negativeNumberFormat, formatter.negativeSymbol, formatter.requestedLocaleIDName,
			formatter.trailingZeros, formatter.useGrouping
		];
		Assert.equals(12, read.length);
		Assert.isTrue(formatter.lastOperationStatus == LastOperationStatus.UNSUPPORTED_ERROR);
	}
}

package;

import openfl.errors.TypeError;
import openfl.globalization.CurrencyFormatter;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 on Windows gives.
**/
class CurrencyFormatterTest extends Test
{
	/**
		In a browser the locale's data is the browser's own, so the tests set
		what they are about.
	**/
	private function createFormatter(negativeFormat:Int = 0, positiveFormat:Int = 0):CurrencyFormatter
	{
		var formatter = new CurrencyFormatter("en-US");
		formatter.negativeCurrencyFormat = negativeFormat;
		formatter.positiveCurrencyFormat = positiveFormat;
		return formatter;
	}

	private function assertStatus(status:LastOperationStatus, formatter:CurrencyFormatter, ?message:String, ?position:haxe.PosInfos):Void
	{
		Assert.isTrue(formatter.lastOperationStatus == status, message, position);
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

	#if !(js && html5)
	private static var LOCALES:Array<String> = [
		// name, separators, grouping pattern, negative and positive format, fractional digits, digits, currency, -1234567.891 and 1234567.891
		"en-US|.|,|3;*|0|0|2|48|USD|$|(USD1,234,567.89)|$1,234,567.89",
		"en-GB|.|,|3;*|1|0|2|48|GBP|\u00A3|-GBP1,234,567.89|\u00A31,234,567.89",
		"en-IN|.|,|3;2;*|12|2|2|48|INR|\u20B9|INR -12,34,567.89|\u20B9 12,34,567.89",
		"de-DE|,|.|3;*|8|3|2|48|EUR|\u20AC|-1.234.567,89 EUR|1.234.567,89 \u20AC",
		"de-AT|,|.|3;*|9|2|2|48|EUR|\u20AC|-EUR 1.234.567,89|\u20AC 1.234.567,89",
		"de-CH|.|\u2019|3;*|2|2|2|48|CHF|CHF|CHF-1\u2019234\u2019567.89|CHF 1\u2019234\u2019567.89",
		"fr-FR|,|\u00A0|3;*|8|3|2|48|EUR|\u20AC|-1\u00A0234\u00A0567,89 EUR|1\u00A0234\u00A0567,89 \u20AC",
		"fr-CA|,|\u00A0|3;*|15|3|2|48|CAD|$|(1\u00A0234\u00A0567,89 CAD)|1\u00A0234\u00A0567,89 $",
		"es-ES|,|.|3;*|8|3|2|48|EUR|\u20AC|-1.234.567,89 EUR|1.234.567,89 \u20AC",
		"es-MX|.|,|3;*|1|0|2|48|MXN|$|-MXN1,234,567.89|$1,234,567.89",
		"es-CL|,|.|3;*|2|0|0|48|CLP|$|CLP-1.234.568|$1.234.568",
		"it-IT|,|.|3;*|8|3|2|48|EUR|\u20AC|-1.234.567,89 EUR|1.234.567,89 \u20AC",
		"pt-BR|,|.|3;*|9|2|2|48|BRL|R$|-BRL 1.234.567,89|R$ 1.234.567,89",
		"pt-PT|,|\u00A0|3;*|8|3|2|48|EUR|\u20AC|-1\u00A0234\u00A0567,89 EUR|1\u00A0234\u00A0567,89 \u20AC",
		"nl-NL|,|.|3;*|12|2|2|48|EUR|\u20AC|EUR -1.234.567,89|\u20AC 1.234.567,89",
		"sv-SE|,|\u00A0|3;*|8|3|2|48|SEK|kr|-1\u00A0234\u00A0567,89 SEK|1\u00A0234\u00A0567,89 kr",
		"da-DK|,|.|3;*|8|3|2|48|DKK|kr.|-1.234.567,89 DKK|1.234.567,89 kr.",
		"nb-NO|,|\u00A0|3;*|9|2|2|48|NOK|kr|-NOK 1\u00A0234\u00A0567,89|kr 1\u00A0234\u00A0567,89",
		"pl-PL|,|\u00A0|3;*|8|3|2|48|PLN|z\u0142|-1\u00A0234\u00A0567,89 PLN|1\u00A0234\u00A0567,89 z\u0142",
		"cs-CZ|,|\u00A0|3;*|8|3|2|48|CZK|K\u010D|-1\u00A0234\u00A0567,89 CZK|1\u00A0234\u00A0567,89 K\u010D",
		"hu-HU|,|\u00A0|3;*|8|3|2|48|HUF|Ft|-1\u00A0234\u00A0567,89 HUF|1\u00A0234\u00A0567,89 Ft",
		"ru-RU|,|\u00A0|3;*|8|3|2|48|RUB|\u20BD|-1\u00A0234\u00A0567,89 RUB|1\u00A0234\u00A0567,89 \u20BD",
		"bg-BG|,|\u00A0|3;*|8|3|2|48|BGN|\u043B\u0432.|-1\u00A0234\u00A0567,89 BGN|1\u00A0234\u00A0567,89 \u043B\u0432.",
		"tr-TR|,|.|3;*|1|0|2|48|TRY|\u20BA|-TRY1.234.567,89|\u20BA1.234.567,89",
		"he-IL|.|,|3;*|2|2|2|48|ILS|\u20AA|ILS-1,234,567.89|\u20AA 1,234,567.89",
		"ar-SA|.|,|3;*|8|3|2|1632|SAR|\u0631.\u0633.\u200F|-\u0661,\u0662\u0663\u0664,\u0665\u0666\u0667.\u0668\u0669 SAR|\u0661,\u0662\u0663\u0664,\u0665\u0666\u0667.\u0668\u0669 \u0631.\u0633.\u200F",
		"ar-KW|.|,|3;*|8|3|3|1632|KWD|\u062F.\u0643.\u200F|-\u0661,\u0662\u0663\u0664,\u0665\u0666\u0667.\u0668\u0669\u0661 KWD|\u0661,\u0662\u0663\u0664,\u0665\u0666\u0667.\u0668\u0669\u0661 \u062F.\u0643.\u200F",
		"fa-IR|/|,|3;*|6|1|2|1776|IRR|\u0631\u064A\u0627\u0644|\u06F1,\u06F2\u06F3\u06F4,\u06F5\u06F6\u06F7/\u06F8\u06F9-IRR|\u06F1,\u06F2\u06F3\u06F4,\u06F5\u06F6\u06F7/\u06F8\u06F9\u0631\u064A\u0627\u0644",
		"hi-IN|.|,|3;2;*|12|0|2|48|INR|\u20B9|INR -12,34,567.89|\u20B912,34,567.89",
		"mr-IN|`|,|3;2;*|12|0|2|48|INR|\u20B9|INR -12,34,567`89|\u20B912,34,567`89",
		"bn-BD|.|,|3;2;*|5|1|2|2534|BDT|\u09F3|-\u09E7\u09E8,\u09E9\u09EA,\u09EB\u09EC\u09ED.\u09EE\u09EFBDT|\u09E7\u09E8,\u09E9\u09EA,\u09EB\u09EC\u09ED.\u09EE\u09EF\u09F3",
		"th-TH|.|,|3;*|1|0|2|48|THB|\u0E3F|-THB1,234,567.89|\u0E3F1,234,567.89",
		"vi-VN|,|.|3;*|8|3|2|48|VND|\u20AB|-1.234.567,89 VND|1.234.567,89 \u20AB",
		"ja-JP|.|,|3;*|1|0|0|48|JPY|\u00A5|-JPY1,234,568|\u00A51,234,568",
		"ko-KR|.|,|3;*|1|0|0|48|KRW|\u20A9|-KRW1,234,568|\u20A91,234,568",
		"zh-CN|.|,|3;*|2|0|2|48|CNY|\u00A5|CNY-1,234,567.89|\u00A51,234,567.89",
		"zh-TW|.|,|3;*|1|0|2|48|TWD|NT$|-TWD1,234,567.89|NT$1,234,567.89",
		"sr-Latn-RS|,|.|3;*|8|3|0|48|RSD|RSD|-1.234.568 RSD|1.234.568 RSD",
		"en-150|.|,|3;*|8|3|2|48|XDR|XDR|-1,234,567.89 XDR|1,234,567.89 XDR",
		"es-419|.|,|3;*|1|0|2|48|XDR|XDR|-XDR1,234,567.89|XDR1,234,567.89"
	];

	public function test_locales()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (line in LOCALES)
		{
			var formatter = new CurrencyFormatter(line.split("|")[0]);
			var actual:Array<String> = [
				formatter.actualLocaleIDName,
				formatter.decimalSeparator,
				formatter.groupingSeparator,
				formatter.groupingPattern,
				Std.string(formatter.negativeCurrencyFormat),
				Std.string(formatter.positiveCurrencyFormat),
				Std.string(formatter.fractionalDigits),
				Std.string(formatter.digitsType),
				formatter.currencyISOCode,
				formatter.currencySymbol,
				formatter.format(-1234567.891),
				formatter.format(1234567.891, true)
			];
			Assert.equals(line, actual.join("|"));
			Assert.equals("-", formatter.negativeSymbol);
			Assert.isTrue(formatter.leadingZero && formatter.trailingZeros && formatter.useGrouping);
		}
	}
	#else
	public function test_locales_ofBrowser()
	{
		var formatter = new CurrencyFormatter("en-US");
		Assert.equals("USD", formatter.currencyISOCode);
		Assert.equals("$", formatter.currencySymbol);
		Assert.equals("$1,234.50", formatter.format(1234.5, true));
		// Windows writes ($1,234.50)
		Assert.equals("-$1,234.50", formatter.format(-1234.5, true));

		formatter = new CurrencyFormatter("de-DE");
		Assert.equals("EUR", formatter.currencyISOCode);
		Assert.equals("\u20AC", formatter.currencySymbol);
		Assert.equals("-1.234,50 EUR", formatter.format(-1234.5));
		Assert.equals("1.234,50 \u20AC", formatter.format(1234.5, true));

		formatter = new CurrencyFormatter("ja-JP");
		Assert.equals("JPY", formatter.currencyISOCode);
		Assert.equals(0, formatter.fractionalDigits);
		Assert.equals("JPY1,235", formatter.format(1234.5));

		formatter = new CurrencyFormatter("ar-KW");
		Assert.equals("KWD", formatter.currencyISOCode);
		Assert.equals(3, formatter.fractionalDigits);

		formatter = new CurrencyFormatter("nl-NL");
		Assert.equals("\u20AC -1.234,50", formatter.format(-1234.5, true));

		// a language stands for the region it is most likely from
		Assert.equals("BRL", new CurrencyFormatter("pt").currencyISOCode);
		Assert.equals("TWD", new CurrencyFormatter("zh-Hant").currencyISOCode);
		// a region without money of its own
		Assert.equals("XDR", new CurrencyFormatter("es-419").currencyISOCode);
	}
	#end

	public function test_getAvailableLocaleIDNames()
	{
		var names = CurrencyFormatter.getAvailableLocaleIDNames();
		for (name in ["en-US", "de-DE", "ja-JP", "ar-EG"])
		{
			Assert.isTrue(names.indexOf(name) >= 0, name);
		}
		Assert.equals(-1, names.indexOf("xx-YY"));
		Assert.isFalse(names.fixed);
	}

	public function test_new()
	{
		var formatter = new CurrencyFormatter("EN_us");
		Assert.equals("en-US", formatter.requestedLocaleIDName);
		Assert.equals("en-US", formatter.actualLocaleIDName);
		assertStatus(LastOperationStatus.NO_ERROR, formatter);

		formatter = new CurrencyFormatter("de-YY");
		Assert.equals("de-YY", formatter.requestedLocaleIDName);
		Assert.equals("de-DE", formatter.actualLocaleIDName);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, formatter);

		formatter = new CurrencyFormatter("xx-YY");
		Assert.equals(new CurrencyFormatter(LocaleID.DEFAULT).actualLocaleIDName, formatter.actualLocaleIDName);
		assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, formatter);

		assertNullRejected("requestedLocaleIDName", function() new CurrencyFormatter(null));
	}

	public function test_format()
	{
		var formatter = createFormatter();
		var expected:Array<Dynamic> = [
			0, "0.00",
			-0.001, "0.00",
			0.005, "0.01",
			1.005, "1.01",
			1e10, "10,000,000,000.00",
			1e21, "1,000,000,000,000,000,000,000.00",
			123456789012345680.0, "123,456,789,012,345,680.00"
		];
		var i = 0;
		while (i < expected.length)
		{
			Assert.equals("USD" + expected[i + 1], formatter.format(expected[i]));
			Assert.equals("USD" + expected[i + 1], formatter.format(expected[i], false));
			Assert.equals("$" + expected[i + 1], formatter.format(expected[i], true));
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			i += 2;
		}
		Assert.equals("(USD0.01)", formatter.format(-0.005));
		Assert.equals("($0.01)", formatter.format(-0.005, true));
	}

	public function test_format_notFinite()
	{
		var formatter = createFormatter();
		Assert.equals("NaN", formatter.format(Math.NaN));
		Assert.equals("NaN", formatter.format(Math.NaN, true));
		Assert.equals("\u221E", formatter.format(Math.POSITIVE_INFINITY, true));
		Assert.equals("-\u221E", formatter.format(Math.NEGATIVE_INFINITY));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		formatter.negativeSymbol = "";
		formatter.format(Math.NaN);
		assertStatus(LastOperationStatus.UNSUPPORTED_ERROR, formatter);
	}

	public function test_format_fails()
	{
		var formatter = createFormatter();
		formatter.fractionalDigits = 10;
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("-1234.500000000", formatter.format(-1234.5));
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals("1234.500000000", formatter.format(1234.5, true));

		// a digit in the symbol matters only where the symbol is written
		formatter = createFormatter();
		formatter.setCurrency("EUR", "5");
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("(EUR1,234.50)", formatter.format(-1234.5));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals("1234.500000000", formatter.format(1234.5, true));
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
	}

	public function test_negativeCurrencyFormat()
	{
		var formatter = createFormatter();
		var expected = [
			"($1,234.50)", "-$1,234.50", "$-1,234.50", "$1,234.50-", "(1,234.50$)", "-1,234.50$", "1,234.50-$", "1,234.50$-", "-1,234.50 $", "-$ 1,234.50",
			"1,234.50 $-", "$ 1,234.50-", "$ -1,234.50", "1,234.50- $", "($ 1,234.50)", "(1,234.50 $)"
		];
		for (i in 0...expected.length)
		{
			formatter.negativeCurrencyFormat = i;
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			Assert.equals(i, formatter.negativeCurrencyFormat);
			Assert.equals(expected[i], formatter.format(-1234.5, true));
			Assert.equals(expected[i].split("$").join("USD"), formatter.format(-1234.5));
			Assert.equals("$1,234.50", formatter.format(1234.5, true));
			var result = formatter.parse(expected[i]);
			Assert.equals(-1234.5, result.value);
			Assert.equals("$", result.currencyString);
		}
		for (value in [16, 17, 100])
		{
			formatter.negativeCurrencyFormat = value;
			assertStatus(LastOperationStatus.INVALID_ATTR_VALUE, formatter);
			Assert.equals(15, formatter.negativeCurrencyFormat);
		}
		formatter.negativeCurrencyFormat = 0xFFFFFFFF;
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals(15, formatter.negativeCurrencyFormat);
	}

	public function test_positiveCurrencyFormat()
	{
		var formatter = createFormatter();
		var expected = ["$1,234.50", "1,234.50$", "$ 1,234.50", "1,234.50 $"];
		for (i in 0...expected.length)
		{
			formatter.positiveCurrencyFormat = i;
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			Assert.equals(i, formatter.positiveCurrencyFormat);
			Assert.equals(expected[i], formatter.format(1234.5, true));
			Assert.equals(expected[i].split("$").join("USD"), formatter.format(1234.5));
			Assert.equals("($1,234.50)", formatter.format(-1234.5, true));
			var result = formatter.parse(expected[i]);
			Assert.equals(1234.5, result.value);
			Assert.equals("$", result.currencyString);
		}
		for (value in [4, 5, 100])
		{
			formatter.positiveCurrencyFormat = value;
			assertStatus(LastOperationStatus.INVALID_ATTR_VALUE, formatter);
			Assert.equals(3, formatter.positiveCurrencyFormat);
		}
		formatter.positiveCurrencyFormat = 0xFFFFFFFF;
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals(3, formatter.positiveCurrencyFormat);
	}

	public function test_setCurrency()
	{
		for (symbol in ["\u20AC", "", "-", " ", "a long symbol"])
		{
			var formatter = createFormatter();
			formatter.setCurrency("EUR", symbol);
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			Assert.equals("EUR", formatter.currencyISOCode);
			Assert.equals(symbol, formatter.currencySymbol);
			Assert.equals("(EUR1,234.50)", formatter.format(-1234.5));
			Assert.equals(symbol + "1,234.50", formatter.format(1234.5, true));
		}
		for (code in ["eur", "EURO", "EU", "", "123", "E1R", "\u00C9AB", " EU", "EUr"])
		{
			var formatter = createFormatter();
			formatter.setCurrency(code, "x");
			assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter, code);
			Assert.equals("USD", formatter.currencyISOCode);
			Assert.equals("$", formatter.currencySymbol);
		}
	}

	public function test_setCurrency_keepsFractionalDigits()
	{
		var formatter = createFormatter();
		formatter.setCurrency("JPY", "\u00A5");
		Assert.equals(2, formatter.fractionalDigits);
		Assert.equals("\u00A51,234.50", formatter.format(1234.5, true));
	}

	public function test_setCurrency_null()
	{
		var formatter = createFormatter();
		assertNullRejected("currencyISOCode", function() formatter.setCurrency(null, "x"));
		assertNullRejected("currencyISOCode", function() formatter.setCurrency(null, null));
		assertNullRejected("currencySymbol", function() formatter.setCurrency("EUR", null));
		Assert.equals("USD", formatter.currencyISOCode);
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
	}

	public function test_formattingWithCurrencySymbolIsSafe()
	{
		var formatter = createFormatter();
		formatter.negativeSymbol = "";
		Assert.isTrue(formatter.formattingWithCurrencySymbolIsSafe("USD"));
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		for (code in ["usd", "EUR", "", "US"])
		{
			Assert.isFalse(formatter.formattingWithCurrencySymbolIsSafe(code));
		}
		formatter.setCurrency("CAD", "$");
		Assert.isFalse(formatter.formattingWithCurrencySymbolIsSafe("USD"));
		Assert.isTrue(formatter.formattingWithCurrencySymbolIsSafe("CAD"));
		assertNullRejected("requestedISOCode", function() formatter.formattingWithCurrencySymbolIsSafe(null));
	}

	private static var TEXTS:Array<String> = [
		"($5)", "-$5", "$-5", "$5-", "(5$)", "-5$", "5-$", "5$-", "-5 $", "-$ 5", "5 $-", "$ 5-", "$ -5", "5- $", "($ 5)", "(5 $)", "$5", "5", "-5", "(5)", "5-",
		"5$", "5 $", "$ 5"
	];

	// which of the texts are amounts in each negative format, and what is read
	private static var NEGATIVES:Array<String> = [
		"($5)=-5$|($ 5)=-5$|$5=5$|5=5|(5)=-5|$ 5=5$",
		"-$5=-5$|-$ 5=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"$-5=-5$|$ -5=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"$5-=-5$|$ 5-=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"(5$)=-5$|(5 $)=-5$|$5=5$|5=5|(5)=-5|$ 5=5$",
		"-5$=-5$|-5 $=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"5-$=-5$|5- $=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"5$-=-5$|5 $-=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"-5$=-5$|-5 $=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"-$5=-5$|-$ 5=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"5$-=-5$|5 $-=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"$5-=-5$|$ 5-=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"$-5=-5$|$ -5=-5$|$5=5$|5=5|-5=-5|$ 5=5$",
		"5-$=-5$|5- $=-5$|$5=5$|5=5|5-=-5|$ 5=5$",
		"($5)=-5$|($ 5)=-5$|$5=5$|5=5|(5)=-5|$ 5=5$",
		"(5$)=-5$|(5 $)=-5$|$5=5$|5=5|(5)=-5|$ 5=5$"
	];

	public function test_parse_negativeFormats()
	{
		for (i in 0...NEGATIVES.length)
		{
			assertParsed(NEGATIVES[i], TEXTS, createFormatter(i));
		}
	}

	private static var POSITIVES:Array<String> = [
		"$5=5$|$ 5=5$|5=5|($5)=-5$|USD5=5USD|USD 5=5USD",
		"5$=5$|5 $=5$|5=5|($5)=-5$|5USD=5USD|5 EUR=5EUR",
		"$5=5$|$ 5=5$|5=5|($5)=-5$|USD5=5USD|USD 5=5USD",
		"5$=5$|5 $=5$|5=5|($5)=-5$|5USD=5USD|5 EUR=5EUR"
	];

	public function test_parse_positiveFormats()
	{
		var texts = ["$5", "5$", "$ 5", "5 $", "5", "($5)", "(5$)", "USD5", "5USD", "USD 5", "5 EUR", "$5$"];
		for (i in 0...POSITIVES.length)
		{
			assertParsed(POSITIVES[i], texts, createFormatter(0, i));
		}
	}

	private function assertParsed(expected:String, texts:Array<String>, formatter:CurrencyFormatter):Void
	{
		var actual:Array<String> = [];
		for (text in texts)
		{
			var result = formatter.parse(text);
			if (Math.isNaN(result.value))
			{
				Assert.equals("", result.currencyString);
				assertStatus(LastOperationStatus.PARSE_ERROR, formatter, text);
			}
			else
			{
				actual.push(text + "=" + result.value + result.currencyString);
				assertStatus(LastOperationStatus.NO_ERROR, formatter, text);
			}
		}
		Assert.equals(expected, actual.join("|"));
	}

	public function test_parse_currencies()
	{
		var formatter = createFormatter();
		var expected = [
			"$  5", "$ ",
			"(USD 5)", "USD",
			"EUR5", "EUR",
			"\u20AC5", "\u20AC",
			"abc5", "abc",
			"a b 5", "a b",
			"pay $5", "pay $",
			"$$5", "$$",
			" $5 ", "$",
			"Rs. 5", "Rs.",
			"$- 5", "$-",
			"(-$5)", "-$",
			"(($5)", "($",
			"$\u00A05", "$",
			"\t$5", "\t$",
			"%5", "%",
			"\u202A$5\u202A", "$"
		];
		var i = 0;
		while (i < expected.length)
		{
			var result = formatter.parse(expected[i]);
			Assert.equals(5, Math.abs(result.value));
			Assert.equals(expected[i + 1], result.currencyString);
			assertStatus(LastOperationStatus.NO_ERROR, formatter);
			i += 2;
		}
		// a full stop before the digits is the number's
		Assert.equals(0.5, formatter.parse("kr.5").value);
		Assert.equals("kr", formatter.parse("kr.5").currencyString);
		Assert.equals(-1234.56, formatter.parse("($1,234.56)").value);
		Assert.equals(15, formatter.parse("\u06615").value);
	}

	public function test_parse_signsInCurrency()
	{
		// the text, the negative and the positive format, and what Flash reads
		for (line in [
			"($55|0|0|", "$55)|0|0|", "x$5|1|0|5 x$", "x$5|1|1|", "5$x|1|1|5 $x", "5x|5|1|5 x", "--$5|1|0|-5 -$", "-($5|1|0|-5 ($", "--5$|5|1|",
			"-5$-|5|1|", "5$--|7|1|-5 $-", "$5--|3|0|", "\u202A|1|0|", "\u202A|0|0|", "$ - 5|2|0|5 $ -"
		])
		{
			var parts = line.split("|");
			var formatter = createFormatter();
			formatter.negativeCurrencyFormat = Std.parseInt(parts[1]);
			formatter.positiveCurrencyFormat = Std.parseInt(parts[2]);
			var result = formatter.parse(parts[0]);
			Assert.equals(parts[3], Math.isNaN(result.value) ? "" : result.value + " " + result.currencyString, line);
		}
	}

	public function test_parse_spaces()
	{
		// the negative and the positive format, the text, and what Flash reads
		for (line in [
			"4|0|$5  )|", "4|0|(5  $|", "4|0|(5  x|", "4|0|(5  )|-5  ", "4|0|(5$ )|", "4|0|(5x )|", "4|0|(5$)|-5 $", "4|0|(5 $)|-5 $",
			"1|0|-$  5|", "1|0|--  5|", "1|0|-x  5|", "1|0|-x 5|-5 x", "1|0|- $5|", "1|0|-  5|", "9|0|- $5|", "9|0|-$ 5|-5 $",
			"9|0|-$  5|", "7|0|5  $|", "7|0|5  x|", "7|0|5  -|-5  ", "7|0|5   -|", "7|0|5$ -|", "7|0|5x -|", "7|0|5x-|-5 x",
			"7|0| 5  -|-5  ", "10|0|5  -|-5  ", "10|0|5   -|", "3|0|$5$|", "3|0|$5(|", "3|0|$5-|-5 $", "3|0|$ 5-|-5 $", "2|0|$--5|-5 $-",
			"2|0|$(-5|-5 $(", "2|0|x--5|-5 x-", "2|0|$-5|-5 $", "2|0|$- 5|5 $-", "0|0|(  5)|", "0|0|( $5)|", "0|0|($ 5)|-5 $", "0|0|(5$)|",
			"14|0|(  5)|", "14|0|($ 5)|-5 $", "6|0|5-  $|-5  $", "6|0|5-  x|-5  x", "6|0|5- $|-5 $", "6|0|5-$|-5 $", "13|0|5-  x|-5  x",
			"5|0|-5  $|-5  $", "5|0|-5 $|-5 $", "8|0|-5$|-5 $", "12|0|$ -5|-5 $", "12|0|$ --5|-5 $ -", "11|0|$5 -|", "15|0|(5$)|-5 $",
			"13|0|5- C $|-5 C $", "6|0|5- C $|-5 C $", "6|0|5-C $|", "13|0|5-C $|",
			"1|1|5$|5 $", "1|1|5 $|5 $", "1|2|$ 5|5 $", "1|3|5  $|5  $", "1|3|5 x|5 x", "1|2|x  5|5 x "
		])
		{
			var parts = line.split("|");
			var formatter = createFormatter();
			formatter.negativeCurrencyFormat = Std.parseInt(parts[0]);
			formatter.positiveCurrencyFormat = Std.parseInt(parts[1]);
			var result = formatter.parse(parts[2]);
			Assert.equals(parts[3], Math.isNaN(result.value) ? "" : result.value + " " + result.currencyString, line);
		}
	}

	public function test_parse_noAmount()
	{
		var formatter = createFormatter();
		for (text in [
			"5USD", "$1,234.56 now", "12abc34", "$", "abc", "-", "$1.2.3", "$1,,2", "- $5", "$(5)", "(5)$", "$5)", "($5", "a5b", "5 5", "$5\n", "\u221E", "NaN",
			"1e5", "$1 2", "\u2212$5", "()", "( )", "($)"
		])
		{
			var result = formatter.parse(text);
			Assert.isTrue(Math.isNaN(result.value), text);
			Assert.equals("", result.currencyString);
			assertStatus(LastOperationStatus.PARSE_ERROR, formatter, text);
		}
		for (text in ["", " ", "\u00A0\u2003"])
		{
			var result = formatter.parse(text);
			Assert.isTrue(Math.isNaN(result.value));
			Assert.equals("", result.currencyString);
			assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		}
		assertNullRejected("value", function() formatter.parse(null));
	}

	public function test_numberProperties()
	{
		var formatter = createFormatter();
		formatter.decimalSeparator = ",";
		formatter.groupingSeparator = ".";
		formatter.groupingPattern = "3;2;*";
		formatter.digitsType = 0x0660;
		formatter.fractionalDigits = 1;
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.equals(",", formatter.decimalSeparator);
		Assert.equals(".", formatter.groupingSeparator);
		Assert.equals("3;2;*", formatter.groupingPattern);
		Assert.equals(0x0660, formatter.digitsType);
		Assert.equals(1, formatter.fractionalDigits);
		Assert.equals("$\u0661\u0662.\u0663\u0664.\u0665\u0666\u0667,\u0669", formatter.format(1234567.891, true));
		Assert.equals(1234567.9, formatter.parse("$12.34.567,9").value);

		formatter.negativeSymbol = "~";
		assertStatus(LastOperationStatus.UNSUPPORTED_ERROR, formatter);
		Assert.equals("-", formatter.negativeSymbol);

		formatter.digitsType = 0x30;
		formatter.useGrouping = false;
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.isFalse(formatter.useGrouping);
		Assert.equals("$1234567,9", formatter.format(1234567.891, true));
	}

	public function test_numberProperties_invalid()
	{
		var formatter = createFormatter();
		formatter.decimalSeparator = "";
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.useGrouping = true;
		formatter.groupingSeparator = "abcd";
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.useGrouping = true;
		formatter.groupingPattern = "10;*";
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.useGrouping = true;
		formatter.fractionalDigits = -1;
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		formatter.useGrouping = true;
		formatter.digitsType = 0xFFFFFFFF;
		assertStatus(LastOperationStatus.ILLEGAL_ARGUMENT_ERROR, formatter);
		Assert.equals("(USD1,234,567.89)", formatter.format(-1234567.891));

		assertNullRejected("value", function() formatter.decimalSeparator = null);
		assertNullRejected("value", function() formatter.groupingSeparator = null);
		assertNullRejected("value", function() formatter.groupingPattern = null);
		assertNullRejected("value", function() formatter.negativeSymbol = null);
		Assert.equals("(USD1,234,567.89)", formatter.format(-1234567.891));
	}

	public function test_zeros()
	{
		var formatter = createFormatter();
		formatter.negativeSymbol = "";
		formatter.trailingZeros = false;
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.isFalse(formatter.trailingZeros);
		Assert.equals("USD1.5", formatter.format(1.5));
		Assert.equals("(USD2)", formatter.format(-2));
		Assert.equals("USD0", formatter.format(0));
		formatter.negativeSymbol = "";
		formatter.leadingZero = false;
		assertStatus(LastOperationStatus.NO_ERROR, formatter);
		Assert.isFalse(formatter.leadingZero);
		Assert.equals("(USD.5)", formatter.format(-0.5));
		Assert.equals("USD0", formatter.format(0));
		formatter.trailingZeros = true;
		Assert.equals("USD.50", formatter.format(0.5));
		Assert.equals("USD.00", formatter.format(0));
	}
}

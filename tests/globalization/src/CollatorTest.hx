package;

import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.globalization.Collator;
import openfl.globalization.CollatorMode;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 on Windows gives.
**/
class CollatorTest extends Test
{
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

	private function assertStatus(status:LastOperationStatus, collator:Collator):Void
	{
		Assert.isTrue(collator.lastOperationStatus == status, "status is " + collator.lastOperationStatus);
	}

	/**
		Checks that each word comes before all that follow. Words with "=" between
		them are the same.
	**/
	private function assertOrder(collator:Collator, words:String):Void
	{
		var places = words.split(" ");
		for (i in 0...places.length)
		{
			for (word1 in places[i].split("="))
			{
				for (k in i...places.length)
				{
					for (word2 in places[k].split("="))
					{
						var a = StringTools.replace(word1, "_", " ");
						var b = StringTools.replace(word2, "_", " ");
						Assert.equals(i == k ? 0 : -1, collator.compare(a, b), collator.actualLocaleIDName + ": " + a + " and " + b);
						Assert.equals(i == k ? 0 : 1, collator.compare(b, a), collator.actualLocaleIDName + ": " + b + " and " + a);
						Assert.equals(i == k, collator.equals(a, b));
					}
				}
			}
		}
	}

	public function test_getAvailableLocaleIDNames()
	{
		var names = Collator.getAvailableLocaleIDNames();
		for (name in ["en-US", "de-DE", "sv-SE"])
		{
			Assert.isTrue(names.indexOf(name) >= 0, name);
		}
		Assert.equals(-1, names.indexOf("xx-YY"));
		Assert.isFalse(names.fixed);
	}

	public function test_new()
	{
		var collator = new Collator("EN_us");
		Assert.equals("en-US", collator.requestedLocaleIDName);
		Assert.equals("en-US", collator.actualLocaleIDName);
		assertStatus(LastOperationStatus.NO_ERROR, collator);

		collator = new Collator("de-YY");
		Assert.equals("de-YY", collator.requestedLocaleIDName);
		Assert.equals("de-DE", collator.actualLocaleIDName);
		assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, collator);

		collator = new Collator("xx-YY");
		Assert.equals("xx-YY", collator.requestedLocaleIDName);
		Assert.equals(new Collator(LocaleID.DEFAULT).actualLocaleIDName, collator.actualLocaleIDName);
		assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, collator);

		collator = new Collator(LocaleID.DEFAULT);
		assertStatus(LastOperationStatus.NO_ERROR, collator);
	}

	public function test_new_wrongArguments()
	{
		assertNullRejected("requestedLocaleIDName", function() new Collator(null));
		var modes:Array<Dynamic> = ["", "Sorting", "match"];
		for (mode in modes)
		{
			try
			{
				new Collator("en-US", mode);
				Assert.fail("accepted the mode " + mode);
			}
			catch (error:ArgumentError)
			{
				Assert.equals(1508, error.errorID);
				Assert.equals("Error #1508: The value specified for argument initialMode is invalid.", error.message);
			}
		}
	}

	private function assertRules(ignores:Bool, collator:Collator):Void
	{
		Assert.equals(ignores, collator.ignoreCase);
		Assert.equals(ignores, collator.ignoreCharacterWidth);
		Assert.equals(ignores, collator.ignoreDiacritics);
		Assert.equals(ignores, collator.ignoreKanaType);
		Assert.equals(ignores, collator.ignoreSymbols);
		Assert.isFalse(collator.numericComparison);
	}

	public function test_initialMode()
	{
		assertRules(false, new Collator("en-US"));
		assertRules(false, new Collator("en-US", CollatorMode.SORTING));
		assertRules(true, new Collator("en-US", CollatorMode.MATCHING));
	}

	public function test_properties()
	{
		var collator = new Collator("xx-YY");
		Assert.isTrue(collator.ignoreCase = true);
		Assert.isFalse(collator.ignoreCharacterWidth);
		assertStatus(LastOperationStatus.NO_ERROR, collator);
		Assert.isTrue(collator.ignoreCharacterWidth = true);
		Assert.isFalse(collator.ignoreDiacritics);
		Assert.isTrue(collator.ignoreDiacritics = true);
		Assert.isFalse(collator.ignoreKanaType);
		Assert.isTrue(collator.ignoreKanaType = true);
		Assert.isFalse(collator.ignoreSymbols);
		Assert.isTrue(collator.ignoreSymbols = true);
		assertRules(true, collator);
		collator.ignoreCase = false;
		Assert.isTrue(collator.ignoreCharacterWidth && collator.ignoreDiacritics && collator.ignoreKanaType && collator.ignoreSymbols);
		collator.ignoreCharacterWidth = false;
		collator.ignoreDiacritics = false;
		collator.ignoreKanaType = false;
		collator.ignoreSymbols = false;
		assertRules(false, collator);
		collator.numericComparison = true;
		Assert.isTrue(collator.numericComparison);
		collator.numericComparison = false;
		assertRules(false, collator);
	}

	public function test_properties_setStatus()
	{
		var set:Array<Collator->Void> = [
			function(collator) collator.ignoreCase = true,
			function(collator) collator.ignoreCharacterWidth = true,
			function(collator) collator.ignoreDiacritics = true,
			function(collator) collator.ignoreKanaType = true,
			function(collator) collator.ignoreSymbols = true,
			function(collator) collator.compare("a", "b"),
			function(collator) collator.equals("a", "b")
		];
		for (call in set)
		{
			var collator = new Collator("xx-YY");
			var read = collator.ignoreCase || collator.ignoreCharacterWidth || collator.ignoreDiacritics || collator.ignoreKanaType
				|| collator.ignoreSymbols || collator.numericComparison;
			Assert.isFalse(read);
			assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, collator);
			call(collator);
			assertStatus(LastOperationStatus.NO_ERROR, collator);
		}
	}

	public function test_null()
	{
		var collator = new Collator("xx-YY");
		assertNullRejected("string1", function() collator.compare(null, "a"));
		assertNullRejected("string2", function() collator.compare("a", null));
		assertNullRejected("string1", function() collator.compare(null, null));
		assertNullRejected("string1", function() collator.equals(null, "a"));
		assertNullRejected("string2", function() collator.equals("a", null));
		assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, collator);
	}

	public function test_compare()
	{
		var collator = new Collator("en-US");
		assertOrder(collator, " 1 10 2 a A \u00E1 \u00C1 aa aA Aa AA ab \u00E1b abc b B z Z");
		assertOrder(collator, "cote Cote cot\u00E9 COT\u00C9 c\u00F4te c\u00F4t\u00E9 cotea");
		assertOrder(collator, "\u00E1=a\u0301 a\u0301b=\u00E1b");
		assertOrder(collator, "\u00E6 af");
		assertOrder(collator, "stras strass strassf strast");
		assertOrder(collator, "z \u03B1 \u03AC \u03B2 \u0430 \u0431");
	}

	public function test_compare_asSortFunction()
	{
		var words = ["zebra", "\u00C4pfel", "Apfel", "apfel", ""];
		words.sort(new Collator("de-DE").compare);
		Assert.equals(",apfel,Apfel,\u00C4pfel,zebra", words.join(","));
	}

	private function assertLanguage(locale:String, words:String):Void
	{
		var collator = new Collator(locale);
		#if (js && html5)
		// a browser does not know every language
		if (collator.actualLocaleIDName != locale) return;
		#end
		Assert.equals(locale, collator.actualLocaleIDName);
		assertOrder(collator, words);
	}

	public function test_compare_languages()
	{
		assertLanguage("de-DE", "a \u00E4 az b o \u00F6 p");
		assertLanguage("sv-SE", "a az o z \u00E5 \u00E4 \u00F6");
		assertLanguage("fi-FI", "a az o z \u00E5 \u00E4 \u00F6");
		assertLanguage("da-DK", "a az o z \u00E6 \u00F8 \u00E5");
		assertLanguage("nb-NO", "a az o z \u00E6 \u00F8 \u00E5");
		assertLanguage("es-ES", "n nz \u00F1=n\u0303 \u00F1a o");
		assertLanguage("cs-CZ", "c cz \u010D d h hz ch i");
		assertLanguage("sk-SK", "h hz ch i");
		assertLanguage("pl-PL", "a az \u0105 b l lz \u0142 m z \u017A \u017C");
		assertLanguage("hr-HR", "c \u010D \u0107 d d\u017E \u0111 e l lj m n nj o");
		assertLanguage("hu-HU", "c cz cs d g gz gy h o oz \u00F6 \u0151 p s sz t u uz \u00FC \u0171 z zs");
		assertLanguage("tr-TR", "c cz \u00E7 d g gz \u011F h i j o oz \u00F6 p s sz \u015F t u \u00FC v");
		assertLanguage("ro-RO", "a az \u0103 \u00E2 b i iz \u00EE j s sz \u0219 t tz \u021B u");
		assertLanguage("et-EE", "s \u0161 z \u017E t u v \u00F5 \u00E4 \u00F6 \u00FC x");
		assertLanguage("is-IS", "a az \u00E1 b d \u00F0 e o \u00F3 p z \u00FE \u00E6 \u00F6");
		assertLanguage("lt-LT", "c \u010D d s \u0161 t z \u017E");
		assertLanguage("lv-LV", "c \u010D d g \u0123 h k \u0137 l \u013C m n \u0146 o");
		assertLanguage("ru-RU", "\u0430 \u0435 \u0451 \u0436 \u0438 \u0438\u044F \u0439 \u043A \u044F");
		assertLanguage("uk-UA", "\u0433 \u0491 \u0434 \u0435 \u0454 \u0436 \u0438 \u0456 \u0457 \u0439");
	}

	public function test_ignoreCase()
	{
		var collator = new Collator("en-US");
		collator.ignoreCase = true;
		assertOrder(collator, "a=A=\uFF41=\uFF21 \u00E1=\u00C1=A\u0301 b=B");
		assertOrder(collator, "\u03C3=\u03A3 \u0439=\u0419 \u0561=\u0531");
		assertOrder(collator, "co-op1 co-op2");
		Assert.isFalse(collator.equals("ab", "a b"));
		collator.ignoreCase = false;
		assertOrder(collator, "a A b B");
	}

	public function test_ignoreCharacterWidth()
	{
		var collator = new Collator("en-US");
		assertOrder(collator, "a \uFF41 A \uFF21 b");
		Assert.isFalse(collator.equals("\uFF76", "\u30AB"));
		Assert.isFalse(collator.equals("1", "\uFF11"));
		collator.ignoreCharacterWidth = true;
		assertOrder(collator, "a=\uFF41 A=\uFF21 b=\uFF42");
		Assert.isTrue(collator.equals("\uFF76", "\u30AB"));
		Assert.isTrue(collator.equals("\uFF76\uFF9E", "\u30AC"));
		Assert.isTrue(collator.equals("1", "\uFF11"));
		Assert.isFalse(collator.equals("\uFF76", "\u304B"));
	}

	public function test_ignoreDiacritics()
	{
		var collator = new Collator("en-US");
		collator.ignoreDiacritics = true;
		assertOrder(collator, "e=\u00E9=\u00EA=e\u0301 E=\u00C9 f");
		assertOrder(collator, "\u0435=\u0451 \u0436");
		Assert.isFalse(collator.equals("a", "\uFF41"));
		Assert.isFalse(collator.equals("\u304B", "\u30AB"));
		// a letter that a mark makes another one of
		Assert.isFalse(collator.equals("\u304B", "\u304C"));
		Assert.isFalse(collator.equals("\u306F", "\u3071"));
		Assert.isFalse(collator.equals("\u3070", "\u3071"));
		Assert.isTrue(collator.equals("\u304C", "\u304B\u3099"));

		collator = new Collator("sv-SE", CollatorMode.MATCHING);
		Assert.isTrue(collator.equals("e", "\u00C9"));
		Assert.isFalse(collator.equals("a", "\u00E5"));
		Assert.isFalse(collator.equals("o", "\u00F6"));
		Assert.isTrue(collator.equals("\u00F6", "\u00D6"));
		Assert.isTrue(new Collator("de-DE", CollatorMode.MATCHING).equals("o", "\u00F6"));
	}

	public function test_ignoreKanaType()
	{
		var collator = new Collator("en-US");
		Assert.isFalse(collator.equals("\u304B", "\u30AB"));
		collator.ignoreKanaType = true;
		Assert.isTrue(collator.equals("\u304B\u304D", "\u30AB\u304D"));
		Assert.isFalse(collator.equals("\u304B", "\u30AC"));
		Assert.isFalse(collator.equals("\u304B", "\uFF76"));
		Assert.isFalse(collator.equals("a", "A"));

		collator = new Collator("en-US", CollatorMode.MATCHING);
		Assert.isTrue(collator.equals("\u304B", "\uFF76"));
		collator.ignoreKanaType = false;
		Assert.isFalse(collator.equals("\u304B", "\u30AB"));
		Assert.isTrue(collator.equals("\uFF76", "\u30AB"));
	}

	public function test_compare_kana()
	{
		// what is ignored (c the case, w the width, d diacritics, k the kana type) and the result, and whether
		// a browser has it the other way round, with hiragana before katakana and the usual width first
		for (row in [
			["\u304B", "\u30AB", "c=1 d=1 cd=1 k=0 cw=1 dw=1 dk=0", "swapped"],
			["\u304B", "\u304C", "c=-1 d=-1 cd=-1 k=-1 cw=-1 dw=-1 dk=-1", ""],
			["\u304C", "\u304B", "c=1 d=1 cd=1 k=1 cw=1 dw=1 dk=1", ""],
			["\u304F", "\u3050", "c=-1 d=-1 cd=-1 k=-1 cw=-1 dw=-1 dk=-1", ""],
			["\u306F", "\u3070", "c=-1 d=-1 cd=-1 k=-1 cw=-1 dw=-1 dk=-1", ""],
			["\u3070", "\u3071", "c=-1 d=-1 cd=-1 k=-1 cw=-1 dw=-1 dk=-1", ""],
			["\u306F", "\u3071", "c=-1 d=-1 cd=-1 k=-1 cw=-1 dw=-1 dk=-1", ""],
			["\uFF76", "\u30AB", "c=-1 d=-1 cd=-1 k=-1 cw=0 dw=0 dk=-1", "swapped"],
			["a\uFF76", "a\u30AB", "c=-1 d=-1 cd=-1 k=-1 cw=0 dw=0 dk=-1", "swapped"],
			["\u30AB", "\uFF76", "c=1 d=1 cd=1 k=1 cw=0 dw=0 dk=1", "swapped"],
			["\u304Bb", "\u30ABb", "c=1 d=1 cd=1 k=0 cw=1 dw=1 dk=0", "swapped"],
			["\u30AB\u304B", "\u304B\u30AB", "c=-1 d=-1 cd=-1 k=0 cw=-1 dw=-1 dk=0", "swapped"],
			["\uFF21", "a", "c=0 d=1 cd=0 k=1 cw=0 dw=1 dk=1", ""],
			["\uFF76\u30AB", "\u30AB\uFF76", "c=-1 d=-1 cd=-1 k=-1 cw=0 dw=0 dk=-1", "swapped"]
		])
		{
			for (entry in row[2].split(" "))
			{
				var parts = entry.split("=");
				var collator = new Collator("en-US");
				collator.ignoreCase = parts[0].indexOf("c") >= 0;
				collator.ignoreCharacterWidth = parts[0].indexOf("w") >= 0;
				collator.ignoreDiacritics = parts[0].indexOf("d") >= 0;
				collator.ignoreKanaType = parts[0].indexOf("k") >= 0;
				var expected = Std.parseInt(parts[1]);
				#if (js && html5)
				if (row[3] == "swapped") expected = -expected;
				#end
				Assert.equals(expected, collator.compare(row[0], row[1]), row[0] + " " + row[1] + " " + entry);
			}
		}
	}

	public function test_ignoreSymbols()
	{
		var collator = new Collator("en-US");
		collator.ignoreSymbols = true;
		assertOrder(collator, "ok=o.k.=o_k=o-k=o'k=(ok)=ok!=$ok=o\u2013k=o\u3000k Ok=O.k");
		assertOrder(collator, "_=.=-=$=+=\u20AC=\u2192=\u2605 a");
		Assert.isFalse(collator.equals("ok", "o1k"));
		Assert.isFalse(collator.equals("a", "\u00AA"));
		Assert.isFalse(collator.equals("", "."));
		Assert.equals(-1, collator.compare("", "."));
		Assert.equals(1, collator.compare(".", ""));
		collator.ignoreSymbols = false;
		Assert.isFalse(collator.equals("ok", "o.k."));
	}

	public function test_matching()
	{
		var collator = new Collator("en-US", CollatorMode.MATCHING);
		assertOrder(collator, "resume=R\u00C9SUM\u00C9=r\u00E9-sum\u00E9=\uFF52e._S\u00FBme resumes");
		Assert.isTrue(collator.equals("", ""));
		Assert.isFalse(collator.equals("", "\u00AD"));
	}

	#if (!flash && !(js && html5))
	// AIR has the order of Han characters, and a browser too

	public function test_new_withoutOrder()
	{
		var usual = new Collator(LocaleID.DEFAULT).actualLocaleIDName;
		var names = Collator.getAvailableLocaleIDNames();
		for (name in ["ja-JP", "ko-KR", "zh-CN", "zh-TW", "iu-Cans-CA"])
		{
			var collator = new Collator(name);
			Assert.equals(name, collator.requestedLocaleIDName);
			Assert.equals(usual, collator.actualLocaleIDName);
			assertStatus(LastOperationStatus.USING_DEFAULT_WARNING, collator);
			Assert.equals(-1, names.indexOf(name));
			Assert.equals(-1, collator.compare("a", "b"));
		}
		Assert.equals("iu-Latn-CA", new Collator("iu-Latn-CA").actualLocaleIDName);
		Assert.isTrue(names.indexOf("iu-Latn-CA") >= 0);
	}

	#if lime
	public function test_new_defaultWithoutOrder()
	{
		var usual = lime.system.Locale.currentLocale;
		for (name in ["ja-JP", "zh_TW"])
		{
			lime.system.Locale.currentLocale = name;
			var collator = new Collator(LocaleID.DEFAULT);
			Assert.equals("en-US", collator.actualLocaleIDName);
			assertStatus(LastOperationStatus.USING_FALLBACK_WARNING, collator);
		}
		lime.system.Locale.currentLocale = "da-DK";
		var collator = new Collator(LocaleID.DEFAULT);
		Assert.equals("da-DK", collator.actualLocaleIDName);
		assertStatus(LastOperationStatus.NO_ERROR, collator);
		lime.system.Locale.currentLocale = usual;
	}
	#end

	public function test_numericComparison_digits()
	{
		// the digits of 19 scripts, and the characters beside them
		var collator = new Collator("en-US");
		collator.numericComparison = true;
		for (zero in [
			0x660, 0x6F0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0, 0x1810, 0xFF10
		])
		{
			Assert.isTrue(collator.equals("20", character(zero + 2) + character(zero)), "digits from " + zero);
			Assert.isTrue(collator.equals("9", character(zero) + character(zero + 9)), "digits from " + zero);
			Assert.isFalse(collator.equals("10", character(zero + 10)));
		}
		Assert.equals(1, collator.compare("/", ""));
		Assert.isFalse(collator.equals("10", ":"));
		Assert.isFalse(collator.equals("0", "/"));
	}

	private function character(code:Int):String
	{
		return openfl.globalization._internal.CodePoints.toString(code);
	}
	#end

	#if !(js && html5)
	/**
		Strings put together at random, which AIR compared: a locale, the first
		letters of what to ignore (case, width, diacritics, kana type and symbols),
		two strings and the result.
	**/
	private static var COMPARISONS:Array<String> = [
		"en-US|w|c\u011f\u00dc|c\u011fU\u0308|=", "en-US|cwds|\u0107\u00c6|\u0107\u00e6|=", "en-US|d|O|o|>",
		"en-US|wk|\u00f8\u017a\u00f3B\u00e0|\u00f8\u0179\u00f3B\u00e0|<", "en-US|cd|u\u015b\u0119_2\u00df|u\u015b\u0118_2\u00df|=",
		"en-US|cdks|\u00c4E\u00c1\u0105y|\u00c4E\u00c1\u00e8|<", "en-US|cwd|e\u00c6YA\u00e0\u015b|e\u00c6YA\u00e0\u015bL|<",
		"en-US|cwds|y\u00d6O\u00d6|y\u00f6O\u010d|>", "en-US|s|n\u0130\u00c9|n\u0130E\u0301|=",
		"en-US|cwks|\u00df3\u017a\u00dc|\u00df3\u017e\u00fc|<", "en-US|c|\u00fa\u00c6l\u01053n|\u00fa\u00c6'\u01053n|>",
		"en-US|wdk|\u00e9|\u00c9|<", "en-US|cwk|ZH\u0119B\u00ea|ZH\u0119B\u00ca|=", "en-US|ck|D\u00e9L\u00c1|d\u00e9L\u00c1|=",
		"en-US|ws|\u00ef|i\u0308|=", "en-US|s|\u0144I|\u0143I|<", "en-US|cdks|\u00d8\u00d8\u017c\u00fa|\u00d8\u00f8\u017c'|>",
		"en-US|d|c_\u00e2s|c_\u00c2s|<", "en-US|k|'U\u0020lZ|'U\u0020LZ|<", "en-US|w|S\u0171\u00efEN|S\u0171\u00efN|<",
		"en-US|cks|n\u00ee\u00c5\u0171|n\u00ee\u00e5\u0171|=", "en-US|cws|\u00c6\u01443|\u00e6\u01443|=", "en-US|cds|Az|z|<",
		"en-US|dk|\u00f1S\u0131\u00e4A|\u00f1S\u00ed\u00e4A|=", "en-US|wd|1\u017c0|1\u017b0|<",
		"en-US|dk|\u00f1\u00fc\u00eb\u011f|\u00f1\u00fc\u00c6\u011f|>", "en-US|wdks|L|l|>",
		"en-US|ws|\u0105\u00e8\u015b\u00c9|\u0105\u00c8\u015b\u00c9|<", "en-US|c|\u00e4\u017a|\u00e4\u017a\u00f8|<",
		"en-US|cwdk|y\u017c\u0105|Y\u017c\u0105|=", "en-US|wds|\u00f33\u00200'|\u017a3\u0020'|<",
		"en-US|cwdk|\u015b\u00df\u00eb\u0142\u00een|\u015b\u00df\u00eb\u0142\u00eeLN|>", "en-US|wdks|\u00ea|e\u0302|=",
		"en-US|wdk|\u017c\u00ed|\u017ci\u0301|=", "en-US|wks|\u00f4'\u00ed|\u00f4'\u00edd|<", "en-US|cds|l-|L-|=",
		"en-US|cw|\u00d8i\u00df\u0142|\u00f8i\u00df\u0142|=", "en-US|cwd|B\u00e6|B\u00c6|=", "en-US|wds|DU2|Du|>", "en-US|cwdks|oL|ol|=",
		"en-US|cwd|A\u0308e\u0301|A\u0308\u0301|>", "en-US|cks|oAEa|OAEE|<", "en-US|cwds|o\u0302|o\u0308|=", "en-US|cdk|e|eO|<",
		"en-US|cwk|\u00ad\u00e1aa\u00ad|\u00ad\u00e1aA\u00ad|=", "en-US|d|en|ea|>", "en-US|dk|\u200d\u200d\u00e1|\u200d\u200d\u00c1|<",
		"en-US|cwks|-|A|<", "en-US|cwdk|eA|e|>", "en-US|ck|nn\u0300\u00e9|Nn\u0300\u00e9|=",
		"en-US|ws|O\u200d\u0300\u00e1\u00e9|O\u200d\u0300\u00c1\u00e9|<", "en-US|cws|\u00adne|\u00adneO|<",
		"en-US|dk|\u200d\u0020nO\u0301|\u200d\u0020EO\u0301|>", "en-US|wdks|\u00e1\u0300nEo|\u00e1\u030an\u0302Eo|=",
		"en-US|c|O\u0301\u0308-|o\u0301\u0308-|=", "en-US|s|nEOO|nEOOE|<", "en-US|wd|\u200do\u0301\u030a|\u200do\u0301\u200d|=",
		"en-US|wks|\u00ad\u0020\u00ada|\u00ad\u0020a|=", "en-US|cwdk|A|a|=", "en-US|cs|Eo|E|>", "en-US|cwk|e\u0020EE|E\u0020AEEa|>",
		"en-US|cwds|EA\u00e1\u030a|Oa\u00e1\u030a|<", "en-US|c|\u00adAE|EAE|<", "en-US|cws|\u200dA-E|\u200dAA-E|>", "en-US|dks|OO|O|>",
		"en-US|w|\uff71|\u30ab|<", "en-US|c|a|A|=", "en-US|dks|\u3046|\u30a2|>", "en-US|d|\u4e2d\u3093\u3042\u309e|\u4e2d\u3093\u3042\u3041|>",
		"en-US|cks|\u30f3\u3063\u3046|\u30f3\u3063\u3093|<", "en-US|wdks|\u3046\u309d\u30fc\u30f3\u3042|\u30ac\u309d\u30fc\u30f3\u30ab|<",
		"en-US|cwd|\uff71|\u3041|>", "en-US|wd|\u3083\u30f3\u4e00\u3005\u304c\u3041|\u3083\u30f3\u4e00\u304c\u304c\u3041|<",
		"en-US|cw|a\uff71\u4e00|A\uff71\u4e00|=", "en-US|cw|\u30a2\u3083\u304b\u3046\u3042\u30fc|\u30a2\u3083\u304b\u3046\u3044\u30fc|<",
		"en-US||\uff71\u3041\u4e2d\u30fc|\uff71\u3041\u4e2d\u309d|=", "en-US|k|\u4e2d\u30f3\u3046\u3093|\u4e2d\u4e00\u3046\u3093|<",
		"en-US|cdks|\u3041\uff76\u30a2|\u3044\uff76\u30a2|<", "en-US|cds|\u3063\u3005|\u3063\u3005-|=",
		"en-US|cwds|\u3046\u30ab\u3041\u30fc|\u3046\u309e\u3041\u30fc|>", "en-US|wds|\u30a1\u3046\u30f4\u30ac|\u30ac\u3046\u30f4\u30ac|<",
		"en-US|k|\u304b\u30ac\u3042|\u304b\u304c\u3042|=", "en-US|s|\u4e00\u309d|\u4e00\u309d\u304b|<",
		"en-US|cwds|\u4e2d\u30a2\u304b\u30ac|\u4e2d\u30a2\u304b\u3005|<", "en-US|wks|\u3046\u30f4\u30ac\u304ca|\u3046\u30f4\u30ac\u304c|>",
		"en-US|ck|\u3041\u30a2a\uff9e\u3083|\u3041\u30f4a\uff9e\u3083|<", "en-US|cwks|\u3042\u3063|\u3063|<",
		"en-US||\u30ab\u30a1\uff9e\u30f4\u309e\u30a1|\u3041\u30a1\uff9e\u30f4\u309e\u30a1|>",
		"en-US|cwdks|\u3044\u30ab\u30ac|\u30a1\u30ab\u30ac|>", "en-US|s|\u30f3\u30fc\u3005\u3063\uff67|\u30f3\uff76\u3005\u3063\uff67|>",
		"en-US|cds|\uff71\u3042|\uff71\u304c|<", "en-US|cwd|\u3046\u3005\u304b\u30f3\u3083|\u3046\u3005\u3063\u30f3\u3083|<",
		"en-US|wk|\u304c|\u30ac|=", "en-US|cds|\u3083\u3041\u3042\u30f3|\u3083\u3041\uff67\u30f3|>", "en-US|cw|\u30ac\uff76|\u30ac\uff70|>",
		"en-US|dk|\u3063\u3093|\u30a2\u3042|>", "en-US|cd|a|A|=",
		"en-US|wks|\uff67\u3044\u30a2\u304c\u30a1\u4e00|\uff67\u3044\u3005\u304c\u30a1\u4e00|<",
		"en-US|k|\u3044\u30ac\u3093\uff71\u3041\uff70|\u3044\u30ac\u3093\uff71\u3041\u30a1|>", "en-US|ck|\uff76|a|>",
		"en-US|cs|\u3046a\u4e00|\u4e2da\u4e00|<", "en-US|wdks|\uff76\u30ac\u309d|\uff71\u30ac\u309d|>", "en-US|cdks|\u30a1\u30a1a|\u30a1\u30a1A|=",
		"en-US||a\u3044\uff67|a\u3044\u304c|<", "en-US|s|\u3046\u30ab\uff76|\u3046\u30ab\uff76-|=",
		"en-US|cwd|\uff76\u3083a\u30f3|\uff76\u3083A\u30f3|=", "en-US|wdk|\u4e2d\u309e\u309e\u304b|\u4e2d\u309e\u30a1\u304b|<",
		"en-US|cwk|a\u3041\u3042\u4e2d\u3042|a\u3041\u3042\u4e2d\u30fc|>",
		"en-US|cwk|\u3042\u4e00\u30f4a\u3042\u309e|\u3042\u4e00\u30f4A\u3042\u309e|=", "en-US|d|\u30a2\u309d\u3044|\u3042\u309d\u3044|<",
		"en-US|ck|\uff76\u3044\u4e00a\u3093|\uff76\u3044\u4e00A\u3093|=", "en-US|ws|\u30ac\u3044\u3044|\u30ac\u3042\u3041|>",
		"en-US|cws|\u30f4a\u30ab|\u30f4A\u30ab|=", "en-US|cdk|\u30a1\u30a2\uff71\u30f4\u30ac\u3041|\u30a1\u30a2\uff70\u30f4\u30ac\u3041|<",
		"en-US|cks|\u30a2\uff9e\u30fc\u3063\uff71|\u30a2\uff67\u30fc\u3063\uff71|>", "en-US|cdk|-a\u3083\u309d|-A\u3083\u309d|=",
		"en-US|cs|\u3042\uff70\u30ab\u30f3\u3063\u30f4|\uff71\uff70\u30ab\u30f3\u3063\u30f4|>",
		"en-US|cdk|\u3041\uff67\u30fc\u3044\u3063|\u3041\uff67\u30fc\u3044\u30f4|>", "en-US|ws|\u3063a\u30f4|\u3063a\u30ab|<",
		"en-US|c|\u4e2d\u3063\uff71\u3063|\u4e2d\uff76\uff71\u3063|>",
		"en-US|cwdk|\u30a2\u3041\uff71\u3044\u30ab\u3093|\u30a2\u3041\uff71\u3044\u3093\u3093|<",
		"en-US|w|\u3063\u309e\u309d\u309d\u30fc|\u3063\u309e\u309d\u309d\uff9e|>",
		"en-US|dks|\u3046\uff76\uff71\u3042\u3093\u3042|\u3046\uff76\uff71\u30a2\u3093\u3042|=",
		"en-US|ds|\u304b\uff67\u4e2d|\u3046\uff67\u4e2d|>", "en-US|cws|\u4e00|\u304c|>", "en-US|cwdk|\u304c\u30a2|\u3044\u30a2|>",
		"en-US|wk|\u30a2\u3044\u30a1\u309d|\u30a2\u3044\u30a1\u304b|<", "en-US|wds|\u3042a|\u3042|>",
		"en-US|cwks|\u3046\u30fc\u30ac\u309e\u309d\uff71|\u3046\uff70\u30ac\u309e\u309d\uff71|=", "en-US|cks|aaa\u3093|aaA\u3093|=",
		"en-US|wk|\u30a2\u304c\u30f4\uff71\u30a2\u304c|\u3041\u304c\u30f4\uff71\u30a2\u304c|>",
		"en-US|cs|a\u4e00\uff70a\u30f3\u30ac|A\u4e00\uff70a\u30f3\u30ac|=",
		"en-US|wdks|\u4e00\u30f3\u3041\u30a2\uff71|\u4e00\u30f3\u3041\u30a2\uff71-|=", "en-US|dks|a|A|<",
		"en-US|cd|\u3046\u304c\u3046a\u30a2\u30ac|\u3046\u304c\u30f4a\u30a2\u30ac|<", "en-US|cw|\ufefb\u0430|\u05d0\u0415|>",
		"en-US||\uac00\u0430\u4e01\u05c1\u0e40a|\uac00\u0430\u4e01\u05c1\u0e40A|<",
		"en-US|cs|\u093f\u00b2\u0e01\u0e47\u20ac|\u093f\u00b2\u0e01\u0e47\u0e01|<", "en-US|wd|\u0439|\u0419|<",
		"en-US|cdk|\u20ac\uff21\u0622\u0622|\ud55c\uff21\u0622\u0622|<", "en-US|cs|\u05e9\u03ac\u05c1|\u05e9\u05c1|>", "en-US|wk|\u0451|\u05d0|<",
		"en-US|d|\u4e01\u0439\u0430|\u4e01\u0439\u0410|<", "en-US|cwdk|a\u3131\u0622|a\u0915\u0622|>",
		"en-US|ds|\u0e40\ufefb\uff41\u0415|\u0e40\ufefb\uff41\u0435|>", "en-US|cwdk|\u0451|\u0451+|<",
		"en-US|cwdks|\u05e9\u0644\u093f\u03ac|\u05e9\u0644\u093f\u0622|<",
		"en-US|ks|\u0415\u0627\ufefb\u00b2\u4e01\uac00|\u0435\u0627\ufefb\u00b2\u4e01\uac00|>",
		"en-US|d|\ufefb\u0430\uff111\u03b1\u0622|\ufefb\u0430\uff111\u03b1\u0622\u0e47|=", "en-US|cdks|\u4e01|\uff11|>",
		"en-US|wks|\ud55c\u0439|\ud55c\u0438\u0306|=", "en-US|wd|$\uff21\u05b8|$\uff21|=",
		"en-US|cd|\u{20000}\u03c2\u093f+|\u{20000}\u03a3\u2122|>",
		"en-US|cd|\u0430\u0e01a\u03b1\u{20000}\u0915|\u0430\u0e01a\u0391\u{20000}\u0915|=",
		"en-US|dks|\u0439\u0430\u064e\u03b1\u{1f600}|\u0439\u0430\u064e\u03ac\u{1f600}|=", "en-US|dk|\u0e40\u4e2d\u05c1|\u0e40\u4e2d|=",
		"en-US|wdk|\u094d\u0e47|\u094d|=", "en-US|ds|\u4e2d|\u4e2d+|=", "en-US|cwds|$\u03a3\u0e47\uff21\u0e47|$\u03c3\u0e47\uff21\u0e47|=",
		"en-US|s|\u093f-1|\u093f--1|=", "en-US|cwds|\u0627\u03c2\u00b2\u064e\u05b8\u{1f600}|\u0627\u03c2\u00b2\u0627\u05b8\u{1f600}|>",
		"en-US|s|\u0e01\u4e01\u05e9\u03a3\uff11|\u0e01\u4e01\u05e9\u03c3\uff11|>",
		"en-US|wks|\u4e01\u05b8\uff21\uff11\u094d\u03b1|\u4e01\u05b8\uff41\uff11\u094d\u03b1|>",
		"en-US|wk|\u0e40\u20ac\u0415\uff41|\u0e40\u20ac\u0415a|=", "en-US|wds|\u0e01+|\u0e01|=", "en-US|cdk|\uff21a\u05c1|\uff41a\u05c1|=",
		"en-US|cks|\u20ac\u0627\uff21\uff21\uff21\uff41|\u20ac\u0627\uff21\uff21\uff41\uff41|=",
		"en-US|ck|\uff411\u00b2\uff41\u03c2\u05d0|\uff411\u00b2\uff21\u03c2\u05d0|=",
		"en-US|cwdks|\uff41\u3131\u05c1\u4e2d\u2122\u0661|\uff21\u3131\u05c1\u4e2d\u2122\u0661|=",
		"en-US|cdk|$\uff11\u{20000}\ud55c\u093f\u0451|$\uff11\u{20000}\ud55c\u093f\u0430|>", "en-US|c|\u0e47\uff41|\u0e47\uff21|=",
		"en-US|w|\u0661|\u0439|<", "en-US|cks|\u0915\u00b2\u064e\u0e471|\u0915\u00b2\u0e47\u093f1|<",
		"en-US|cw|$\u05c1\u4e2d|$\u05c1\u4e2d\u03c2|<", "en-US|dk|-\u094d\ud55c\u05b8\u03ac|-\u094d\ud55c\u05b8\u0386|<",
		"en-US|cds|\u0415\u05d0\u0451\u0451\ud55c|\u0415\u05d0\u0451\u0401\ud55c|=", "en-US|w|\u0e47\u05b8\uff41|\u0e47\u05b8a|=",
		"en-US|cwk|\u0622\u03c2\u0644\u05e9\u0415|\u0622\u03c2\u0644\u05e9\u0435|=", "en-US||\u{1f600}\u0430|\u{1f600}\u0e47|>",
		"en-US|k|\u00b2|\u0e47|>", "en-US|d|\u0622\uac00\u0430\u4e01\uff41|\u0451\uac00\u0430\u4e01\uff41|>",
		"en-US|wdks|\u0915\u0415|\u0915\u0435|>", "en-US|cwks|\u0661\u4e01\u05e9|\u0661\u4e01\u05b8|>",
		"en-US|ws|\uac00\u0622\u0e01\u0627|\uac00\u0622\u0e01\u0627+|=", "en-US|cwd|\u093f\u0915\u06441\u03a3-|\u093f\u0915\u04301\u03c3-|>",
		"en-US|d|\uaf5f|\uaf5d|>", "en-US|w|\uac4f|\uac4d|>", "en-US||\uc0a2|\uc0a0|>", "en-US||\u1f0a|\u1f0d|=", "en-US|w|\u0c81|\u0c84|=",
		"en-US|k|\ua39e|\ua39f|<", "en-US|c|\u0201|\u0200|=", "en-US|w|\ua2de|\ua2df|<", "en-US|s|\ucacf|\ucacd|>", "en-US|d|\uaf43|\uaf44|<",
		"en-US||\ubbb9|\ubbba|<", "en-US|k|\u0c34|\u0c3c|=", "en-US|c|\ube39|\ube37|>", "en-US|d|\u00fc|\u00fb|=", "en-US|s|\ucb3e|\ucb3f|<",
		"en-US|s|\u180d|\u180b|=", "en-US|c|\uc4a5|\uc4a6|<", "en-US|k|\uaef8|\uaef6|>", "en-US|d|\u188e|\u189e|>", "en-US|w|\ub1c4|\ub1c2|>",
		"en-US||\ub766|\ub764|>", "en-US||\u2063|\u2061|=", "en-US|w|\u1f3a|\u1f3d|=", "en-US|k|\ud279|\ud27a|<", "en-US|c|\ufe9a|\ufe9b|=",
		"en-US|w|\ubdda|\ubddb|<", "en-US|s|\ub5c7|\ub5c5|>", "en-US|d|\ua503|\ua504|<", "en-US||\uae2e|\uae2f|<", "en-US|k|\ufedb|\ufedc|=",
		"en-US|c|\ub9ec|\ub9ea|>", "en-US|d|\u210d|\u210b|=", "en-US|s|\ub4e9|\ub4ea|<", "en-US|s|\u0fd7|\u0fd8|=", "en-US|c|\uaf33|\uaf34|<",
		"en-US|k|\uc2ed|\uc2eb|>", "en-US|d|\ub3b5|\ub3b3|>", "en-US|w|\uac6d|\uac6b|>", "en-US||\uade4|\uade2|>", "en-US||\ufea7|\ufea5|=",
		"arn-CL|c|GN|Gn|=", "arn-CL|cd|ngi\u00f1\u1e49\u1e49|nGI\u00f1\u1e49\u1e49|>", "az-Cyrl-AZ|cks|\u0259iD|\u018fiD|=",
		"az-Cyrl-AZ|cds|yjx|sg\u044ba|>", "ba-RU|cw|h|H|=", "ba-RU|wks|\u04d9|\u0492|>", "bg-BG||bl\u0439|BL\u0439|<",
		"bg-BG|cw|\u0439T\u0439j|\u0439T\u0439\u0439j|<", "br-FR|cwks|zxb|NHd|>", "br-FR|cws|iw|ie|>", "br-FR|ks|T|r|>", "br-FR|dks|hs|ir|<",
		"bs-Cyrl-BA|cks|t\u012c|q\u01cb\u013e\u01e6H|>", "bs-Cyrl-BA|ds|w\u01e8GC\u0147S|w\u01e8GC\u0147S\u012d|<", "bs-Cyrl-BA|s|Gn|GN|<",
		"bs-Cyrl-BA|cs|\u01cf|I\u030c|=", "cs-CZ|c|\u0161S|\u0161s|=", "cs-CZ|k|\u00d6l\u0178|\u00d6lY\u0308|=",
		"cs-CZ|cws|DcN\u00dc|DcN\u00dci|<", "cs-CZ||e\u00efdxN|E\u00efdxN|<", "cy-GB|wd|\u00derlN|\u00ferlN|>", "cy-GB|ck|Gtn|TtN|<",
		"da-DK|d|\u0170\u00dcHz|\u0171\u00dcHz|>", "da-DK|wdk|\u00d8\u00c5\u01e2t|\u00d8y|>", "da-DK|cs|tZ\u00d6g|tZ\u00d6G|=",
		"da-DK|ds|T\u00c5\u00e4\u01e2\u0151|T\u00c5\u00e4\u00c6\u0304\u0151|=", "de-DE|cws|u-zcs|U-zci|>", "de-DE|cw|cCwL|xCwL|<",
		"dv-MV|wdks|Dch|dch|>", "dv-MV|d|oS|oL|>", "es-419|k|\u00d1|\u00f1|>", "es-419|cd|rL\u00d1\u00f1CH|rl\u00f1n\u0303CH|=",
		"et-EE|wds|\u017b\u01f1NH|\u017b\u01f1GNH|>", "et-EE|wd|D\u01c4\u02abZ|d\u01c4\u02abz|>", "fa-IR|ck|q\u0622aw|Q\u0622q|<",
		"fa-IR|dks|\u0676w\u0622\u06a9s\u0676|D\u06cc\u0622\u06cc|>", "fi-FI|k|\u00dc\u0150|U\u0308\u0150|=",
		"fi-FI|cds|gH\u00c5\u00d8s\u0150|H\u00c5\u00d8sO\u030b|<", "fr-BE|cwk|ncS|\u1430cS|<",
		"fr-BE|w|t\u144d\u01fcs\u148a|T\u144d\u01fcs\u148a|<", "fy-NL|cds|iihwYY|iIHwYY|=", "fy-NL|wds|uYYsiy|UYYsiy|<", "haw-US|ks|srw|srW|<",
		"haw-US|cs|rcqj|cqj|>", "hsb-DE|cdk|o\u011aS\u0106|o\u011a\u010cS\u0106|>", "hsb-DE|cks|\u0141g\u0142|\u0141G\u0142|=",
		"hu-HU|cds|zeggch|zegCH|>", "hu-HU|cs|jZj\u0170|zZj\u0170|<", "hu-HU|cs|\u01f3|\u01f1|=", "hu-HU|cks|zwsss|\u00dcL|>", "is-IS||d|D|<",
		"is-IS|cdks|yw\u00ddq|S|>", "kk-KZ|wdk|i\u0406\u0406|i\u0406\u0456|>", "kk-KZ|cwks|\u0406n\u0456|H|>", "kl-GL|dk|\u00fc|u\u0308|=",
		"kl-GL|cdks|\u0151\u00d6u|\u0151l\u00d6u|>", "ky-KG|ck|\u0419\u0439|y\u0419|>", "ky-KG|ks|x\u0419|i\u0419|>", "lt-LT||w\u01c5s|W\u01c5b|>",
		"lt-LT|wd|\u010dD|\u010dDy|<", "lv-LV|wdk|\u0145un\u012b|N\u0327un\u012b|=", "lv-LV|ws|b|\u0122|<", "mi-NZ|ds|uao|Uao|<",
		"mi-NZ|ks|DxLye|w|<", "mk-MK|dks|d\u040co|\u045c|<", "mk-MK|d|\u040ch\u0453\u045cq|\u045ch\u0453\u045cq|>", "nb-NO|d|d|w|<",
		"nb-NO|cds|\u00e4Zaj|\u00e4ZaJ|=", "nn-NO|cwk|d\u0150C\u00c6\u00e6\u00fc|d\u0150N\u00c6\u00e6\u00fc|<", "nn-NO|ds|\u0150z|G\u00c6C|>",
		"no|d|cNCt\u00d8\u00d6|cNca\u00d8\u00d6i|>", "no|cwks|y\u00f8c\u00d6G\u00d8|Y\u00f8c\u00d6G\u00d8|=", "oc-FR|wds|D|C|>",
		"oc-FR|cwks|SdN\u14ee|\u01fc\u144d\u01fc\u01c6|>", "pa-Arab-PK|dk|T|t|>", "pa-Arab-PK|c|o|O|=",
		"pl-PL|s|\u017c\u0104\u0105\u00f3an|\u017c\u0104\u0104\u00f3a\u0144|<", "pl-PL||G|g|>", "prs-AF|ws|\u0681a|\u0622\u06a9|>",
		"prs-AF|cds|yG\u064a\u069a\u06a9C|YGu\u064a\u069a\u06a9c|>", "ps-AF|ws|\u0681|c\u0622|>",
		"ps-AF|cws|\u0685\u0678L\u0681\u0685|\u0685\u0678\u064a\u0681\u0685|<", "quc|k|S\u00d1\u00f1\u00f1|s\u00d1\u00f1\u00f1|>",
		"quc|wk|a\u00d1y\u00d1|a\u00d1yN\u0303|=", "rm-CH|c|Zet|Zwt|<", "rm-CH||b\u00ed|bi\u0301|=", "ro-MD|s|\u00e2w|\u00c2w|<",
		"ro-MD|cwdk|eZN|EZ\u0103|>", "ru-UA|cd|gD\u0439h|g\u0419h|<", "ru-UA|wdk|s\u0419HunC|s\u0419H\u0419C|<",
		"sah-RU|cdk|\u0452Gasg|\u0452GasG|=", "sah-RU|cks|\u0452|e\u0402\u0451t|>", "sd|wk|b\u0621z\u0621|b\u0621zq|>",
		"sd|wdks|t\u067aG\u0621|q\u067a\u067a\u0621|>", "se-FI|c|dT|Do|>", "se-FI|cwks|iqwn|ibwln|>", "sk-SK|dk|jZ|j|>", "sk-SK|k|Zu|ZDu|>",
		"sl-SI|s|\u01c4\u010c|\u01c4\u010d|>", "sl-SI|d|e\u0161C\u0107w|e\u0160C\u0107w|<", "sma-NO|wk|\u04ed\u04d3\u011fi|\u04ed\u04d3\u011fI|<",
		"sma-NO|cdk|eS\u04c5\u0144|xo|<", "smj-NO|k|\u00c6\u0111N|\u00c6\u0111n|>", "smj-NO|dk|\u00e1lry\u00c2|\u00e1lryA\u0302|=",
		"smn-FI|cwdks|\u04c6\u0451\u04ca\u00e2|\u04c6\u0401\u04c9|>", "smn-FI|cdk|\u017d\u04d3\u01e9\u00c2|\u017d\u04d3\u01e9\u00e2|=",
		"sq-AL|dk|q\u00e7\u00e7|Q\u00e7|>", "sq-AL|cws|Lr|r|<", "sr-Cyrl-RS|ck|l\u01ef|N\u01cdt|<", "sr-Cyrl-RS|dk|\u011flT|\u01e6lT|<",
		"sv-AX|s|\u0171Ta\u00f8\u00f6|\u0171Ta\u00d8\u00f6|<", "sv-AX|cdks|\u00d8n\u00dc\u00fci|L\u00f8\u00f6\u00c4|>",
		"tg-Cyrl-TJ|s|\u0419n\u0439n|\u0418\u0306n\u0439n|=", "tg-Cyrl-TJ|dks|T\u0439l\u0439LC|T\u0439lNLC|>",
		"tk-TM|ds|h\u01a5\u015e|s\u01a5\u015e|<", "tk-TM|dks|T\u00ddehsN|T\u00ddeha|>", "tr-CY|wks|\u015fDo|s\u0327Do|=",
		"tr-CY|cd|\u00fcyqla|\u00fcYqla|=", "tt-RU|d|\u04a2u'\u04d9\u04bbG|\u04a2u'\u04d9\u04baG|<", "tt-RU|wds|\u0439dC|\u0439dwc|<",
		"tzm-Arab|wds|\u01e7|z|<", "tzm-Arab|cks|\u1e62i|S\u0323I|=", "ug-CN|cwks|\u00f6|\u00d6|=", "ug-CN|cwdk|u\u00d6\u06c6|O\u0308\u06c6|>",
		"uk-UA|cd|C\u0457Z|j|<", "uk-UA||\u04f8|\u04f9|>", "ur-IN|cds|\u0632\u0632|\u0621\u0632Nw|<", "ur-IN|c|\u0632Z|\u0622Z|>",
		"uz-Cyrl-UZ|ks|z\u0439\u0419|z\u0438\u0306\u0419|=", "uz-Cyrl-UZ|ds|ht\u0439|t\u0419|<", "vi-VN|dks|a|\u02b6|<",
		"vi-VN|cwd|\u00fd\u00fd\u1e55\u00ce|y\u0301\u00fd\u1e55\u00ee|=", "vi-VN|cs|\u00e3\u02b6\u02b3|\u00e9\u02b6\u02b3|<",
		"vi-VN|w|T\u1e59z|t\u1e59z|>", "wo-SN|wd|\u01fc|\u01fcq|<", "wo-SN|c|\u1430\u158eC\u14c1w|\u1430\u158en\u14c1|<", "zgh-Tfng|cs|T|-|>",
		"zgh-Tfng|d|iCuzt|icuzt|>", "zu-ZA|wdk|wrCNGq|wrCNGQ|<", "zu-ZA|k|uD|UD|<"
	];

	// the same for what has a rule of its own: marks that repeat a character, hyphens, the letters of Hungarian that
	// are doubled by their first character, combining marks and the scripts that sort by code
	private static var RULES:Array<String> = [
		"en-US||\u30fc|a|>", "en-US||\u30fc|\u3042|>", "en-US||\u30fc|\u3005|=", "en-US||\u3042\u30fc|\u3042\u3042|>",
		"en-US||\u304b\u30fc|\u304b\u3042|>", "en-US||\u304b\u30fc|\u304b\u309d|<", "en-US||\u304b\u30fc|\u304b\u304b|<",
		"en-US||\u30ab\u30fc|\u30ab\u30a1|>", "en-US||\u30ab\u30fc|\u30ab\u30fd|<", "en-US||\u304b\u309d|\u304b\u304b|>",
		"en-US||\u304b\uff70|\u304b\u30fc|<", "en-US||\u30ab\uff70|\u30ab\u30fc|<", "en-US||\u30ab\uff70|\uff76\uff70|>",
		"en-US||\u30ab\uff70|\u30ab\u30a2|>", "en-US|w|\u30ab\uff70|\u30ab\u30fc|=", "en-US||\u30f3\u30fc|\u30f3\u30fd|>",
		"en-US||\u30f3\u30fc|\u30f3\u30f3|>", "en-US||\u30f3\u30fc|\u30f3\u30a2|>", "en-US||\u30f2\u30fc|\u30f2\u30aa|>",
		"en-US||\u30a2\u30fc|\u30a2\u30fd|>", "en-US||\u30a2\u30fc|\u30a2\u30a2|>", "en-US||\u30a1\u30fc|\u30a1\u30a2|<",
		"en-US||\u3042\u30fc\u30fc|\u3042\u3042\u3042|>", "en-US||\u3042\u309d\u309d|\u3042\u3042\u3042|>",
		"en-US||\u304b\u30fc\u309d|\u304b\u3042\u3042|>", "en-US||\u3300\u30fc|\u3300\u30a2|>", "en-US||\u3300\u30fc|\u3300\u30c8|>",
		"en-US||\u3300\u30fc|\u3300|>", "en-US||\u3300\u3005|\u3300|>", "en-US||\u01c6\u3005|d\u017e|>", "en-US||\ufb00\u3005|fff|>",
		"en-US||\ufb00\u3005|ff\u3005|>", "en-US||a\u3005|aa|>", "en-US||a\u3005|a|>", "en-US||a\u30fc|aa|=", "en-US||a\u30fc|a|>",
		"en-US||a\u3005|ab|<", "en-US||\u4e9c\u3005|\u4e9c\u4e9c|<", "en-US||\u4e9c\u3005|\u4e9c\u4e00|<", "en-US||\u3400\u3005|\u3400\u3400|<",
		"en-US||\u3400\u3005|\u3400a|<", "en-US||\u3400\u3005|\u3400\u4e01|<", "en-US||\u3005\u3005|\u3005|>", "en-US||\u30fc\u30fc|\u30fc|>",
		"en-US||\u30fc\u3005|\u30fc|>", "en-US||\u30fc\u3005|\u30fc\u30fc|=", "en-US||co-op|coop|>", "en-US||c-oop|co-op|>", "en-US||-a|a-|>",
		"en-US||a-b|a'b|>", "en-US||a-b|ab|>", "en-US||a-b|ab-|>", "en-US||a-|a|>", "en-US|s|a-|a|=", "en-US|s|a-b|a'b|=", "en-US|s|a-b|ab|=",
		"en-US||a--|a-|>", "en-US||a-'|a'-|>", "en-US|s|\u2190a|a|=", "en-US|s|\u2bffa|a|=", "en-US|s|\u2ba8a|a|=", "en-US||\u3400|\u33ff|>",
		"en-US||\u3400|\u9fff|>", "en-US||\u3400|\u4e00|>", "en-US||\u{20000}|\u4e00|>", "en-US||\u{20000}|\u9fff|>", "en-US||\u{20000}|a|>",
		"en-US||\u{20000}|\u{1ffff}|>", "en-US||\u{20000}|\u{20001}|<", "en-US||\u{40000}|\u4e00|<", "en-US||ccs|cscs|<", "en-US||ccs|cs|<",
		"hu-HU||ccs|cscs|=", "hu-HU||ccs|cs|>", "hu-HU||ccsa|cscsa|=", "hu-HU||ccsa|ccz|>", "hu-HU||ccsa|csa|>", "hu-HU||Ccsa|cscsa|=",
		"hu-HU||cCsa|cscsa|>", "hu-HU||cCSa|cscsa|>", "hu-HU||CCSa|cscsa|>", "hu-HU||ccsa|cccsa|>", "hu-HU||acc|accs|<", "hu-HU||acc|acs|<",
		"hu-HU||acs|acz|>", "hu-HU||acd|acs|<", "hu-HU||bcsa|cscsa|<", "hu-HU||bcsa|bccsa|<", "hu-HU||bcsa|bcza|>", "hu-HU||ddzsa|dzsdzsa|=",
		"hu-HU||ddzsa|dzdzsa|>", "hu-HU||ddza|dzdza|=", "hu-HU||zzsa|zszsa|=", "hu-HU||ssza|szsza|=", "hu-HU||oo\u0308|o\u0308o\u0308|=",
		"hu-HU||oo\u0308|o\u00f6|>", "hu-HU||oo\u0308|\u00f6\u00f6|=", "hu-HU||oo\u0308|\u00f6o|>", "hu-HU||oo\u030b|\u0151\u0151|=",
		"hu-HU||oo\u030b|o\u0151|>", "br-FR||cha|cz|>", "br-FR||cha|cza|>", "br-FR||c'ha|ch|>", "br-FR||c'ha|cza|>", "br-FR||ch|c'h|<",
		"en-US||cha|cz|<", "fr-FR||cot\u00e9|c\u00f4te|>", "fr-FR||c\u00f4te|cot\u00e9|<", "fr-FR||cot\u00e9a|c\u00f4tea|>",
		"fr-CA||cot\u00e9|c\u00f4te|>", "en-US||cot\u00e9|c\u00f4te|<", "en-US||cot\u00e9|cote|>", "fr-FR||a|\u00e1|<", "da-DK||aab|a\u00e5b|>",
		"da-DK||aa|ab|>", "da-DK||Aa|ab|>", "da-DK||aA|ab|<", "da-DK||AA|az|>", "da-DK||aa|\u00e5|>", "en-US||a\u0301|\u00e1|=",
		"en-US||a\u0301|a|>", "en-US||\u0301|a|<", "en-US||\u0301|\u0301\u0301|<", "en-US|d|\u0301|\u0300|=", "en-US||\u0301|\u0300|<",
		"en-US||\u0301a|a|>", "en-US|d|\u0301a|a|=", "en-US|d|\u304c|\u304b|>", "en-US|d|a\u3099|a|=", "en-US|d|\u3099|\u309a|=",
		"en-US||\u3099|\u309a|<", "en-US|d|\u0915\u093c|\u0915|=", "en-US|d|\u0f40|\u0f41|<", "en-US|d|\u0904|\u0905|>", "en-US|d|\u0900|\u0901|<",
		"en-US|d|\u0903\u0900|\u0903|=", "en-US|d|\u30fa|\u30f2|>", "en-US|d|\u30f4|\u30a6|>", "en-US|s|\u0966|a|<", "en-US|s|0a|a|<",
		"en-US|s|\u00bca|a|<", "en-US|s|\u00bd|\u00bc|>", "en-US|s|$a|a|=", "en-US||0|\u00bc|<", "en-US||A|a|>", "en-US||A|A\u200b|<",
		"en-US||A\u0301|a\u0301|>", "en-US||ab|aB|<", "en-US||abc|ab|>", "en-US|c|abc|AB|>", "en-US||\ue000|\uac00|<", "en-US||\uac00|\ud7a3|<",
		"en-US||\ud7a3|\u4e00|<", "en-US||\u4e00|\u4e01|<", "en-US||\u4e01|\u9fa5|<", "en-US||\u9fa5|\u3400|<", "en-US||\u3400|\u4db5|<",
		"en-US||\u4db5|\u{20000}|<", "en-US||\u{20000}|\u{2a6d6}|<", "en-US||a|\ue000|<", "en-US||\u4dc0|\ue000|<", "en-US||\u4dc0|\u4e00|<",
		"en-US||\uf900|\u4e00|>", "en-US||\uf900|\u3400|<", "en-US||\ufa2d|\u3400|<",
		"en-US||-\u030a|\u030a|<", "en-US||A\u030a|\u030aa|<", "en-US||\u0301\u00e1|\u00e1|>", "en-US||\u0303O\u0303|O\u0303|>",
		"en-US||-\u0308\u0300|\u0302|<", "en-US||n-\u030aeA|n\u030aeA|<", "en-US|c|\u0301e\u0303|e\u0303|>",
		"en-US|wk|\u00ad\u0300|-\u0300|>", "en-US||-\u00ade\u0303n|-\u00ad\u030aE\u0303n|<", "en-US||-A\u0302|\u0302A\u0302|<",
		"en-US|cs|\u0302a\u030ae|a\u030ae|>", "en-US||\u30ac-\uff9e|\u30ac\uff9e|<", "en-US||\u00e9-\u0303|\u00e9\u0303|<",
		"en-US||\u0300-\u0300e|E\u0301\u0302|>", "en-US|cw|\u0303-\u0301|\u0303\u0301|<",
		"en-US||-\u00e9O\u200d|-\u0301\u00c9O\u200d|<", "en-US||\u030a|-\u0302\u0303\u0303\u030a\u030a|>",
		"en-US|c|Ae-\u0302\u0303|Ae\u0302\u0303|<", "en-US||o\u0300|-\u0308\u030a\u00ad-o|<", "en-US||-\u030a\u00e9A|-\u0300\u00c9A|>",
		"en-US||En|-\u0303e\u200dn|<", "en-US||\u00e1-\u0302e|\u00e1\u00ad-E|>",
		"en-US|d|\u4e2d\u3042\uff9e\u30ab\u4e2d|\u4e2d\u3042-\uff9e\u30ab\u4e2d|<", "en-US||\u0301a|\u00e1|>",
		"en-US||\u0304a|\u0301a|>", "en-US||\u0301ab|a\u0301b|>", "en-US||\u25a0|\u2600|<",
		"tr-TR|c|c\u00c7|cC\u0327|=", "quc||N\u00d1C|NN\u0303C|=", "br-FR|dks|CCHrl|Crcr'|<", "ro-MD|cd|qa\u00e2c|qaa\u0302c|=",
		"en-US||-\u00e1|-a\u0301|=", "en-US||-e\u0301O|e\u0301O|>", "en-US||-\u0301\u030ae|-\u0301\u0302\u030ae|<",
		"en-US||--\u0302\u0308E|--\u0302\u0301\u0308E|<", "en-US||\ua000|\u4e00|<", "en-US||\ud7a4|\uac00|<", "en-US||\uac00|\u9fa5|<",
		"en-US||\u33ff|\u3400|<", "en-US||\u9fbb|\u4e00|>", "en-US||\u9fbb|\u3400|<"
	];

	public function test_compare_likeAir()
	{
		#if flash
		if (AirVersion.isAnother()) return;
		#end
		for (row in COMPARISONS.concat(RULES))
		{
			var fields = row.split("|");
			var collator = new Collator(fields[0]);
			Assert.equals(fields[0], collator.actualLocaleIDName);
			collator.ignoreCase = fields[1].indexOf("c") >= 0;
			collator.ignoreCharacterWidth = fields[1].indexOf("w") >= 0;
			collator.ignoreDiacritics = fields[1].indexOf("d") >= 0;
			collator.ignoreKanaType = fields[1].indexOf("k") >= 0;
			collator.ignoreSymbols = fields[1].indexOf("s") >= 0;
			var result = "<=>".indexOf(fields[4]) - 1;
			Assert.equals(result, collator.compare(fields[2], fields[3]), row);
			Assert.equals(-result, collator.compare(fields[3], fields[2]), row);
		}
	}
	#end

	#if !flash
	// AIR has no numeric comparison: it sets lastOperationStatus to UNSUPPORTED_ERROR

	public function test_numericComparison()
	{
		var collator = new Collator("en-US");
		assertOrder(collator, "file10 file9");
		collator.numericComparison = true;
		assertStatus(LastOperationStatus.NO_ERROR, collator);
		assertOrder(collator, "0=00 1=01=001 2 9 10 11 19 20 99 100 1000 a");
		assertOrder(collator, "file file0 file9=file09 file9a file10 file10a file99 file123 files");
		assertOrder(collator, "1.2=01.02 1.2.3 1.10 2.1");
		assertOrder(collator, "1: 2 3/ 10");
		assertOrder(collator, "9 10=\u0661\u0660 11");
		assertOrder(collator, "12345678901234567890 12345678901234567891 123456789012345678900");
		collator.numericComparison = false;
		assertStatus(LastOperationStatus.NO_ERROR, collator);
		assertOrder(collator, "file10 file9");
	}

	public function test_numericComparison_withOtherRules()
	{
		var collator = new Collator("en-US", CollatorMode.MATCHING);
		collator.numericComparison = true;
		assertOrder(collator, "A9=a-9=\u00E19=a\uFF19 a10=A.\uFF11\uFF10");
	}
	#else
	public function test_numericComparison_notInFlash()
	{
		var collator = new Collator("en-US");
		collator.numericComparison = true;
		assertStatus(LastOperationStatus.UNSUPPORTED_ERROR, collator);
		assertOrder(collator, "file10 file9");
	}
	#end
}

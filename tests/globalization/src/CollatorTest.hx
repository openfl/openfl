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

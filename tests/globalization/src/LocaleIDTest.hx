package;

import openfl.errors.TypeError;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
import openfl.Vector;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 gives.
**/
class LocaleIDTest extends Test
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

	public function test_default()
	{
		Assert.equals("i-default", LocaleID.DEFAULT);
	}

	public function test_new()
	{
		var locale = new LocaleID("en-US");
		Assert.equals("en-US", locale.name);
		Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR);
		#if flash
		assertNullRejected("name", function() new LocaleID(null));
		#else
		// OpenFL throws no error, as it never has. There is nothing to know of it
		locale = new LocaleID(null);
		Assert.isNull(locale.name);
		Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.ERROR_CODE_UNKNOWN);
		Assert.equals("", locale.getLanguage());
		Assert.equals("", locale.getVariant());
		Assert.isFalse(locale.isRightToLeft());
		#end
	}

	private static var NAMES:Array<String> = [
		// name given, name, language, region, script, variant; a guessed part is in brackets
		"en-US|en-US|en|US|(Latn)|",
		"en|en|en|(US)|(Latn)|",
		"EN_us|en-US|en|US|(Latn)|",
		"de|de|de|(DE)|(Latn)|",
		"zh_TW|zh-TW|zh|TW|(Hant)|",
		"zh_Hant_TW|zh-Hant-TW|zh|TW|Hant|",
		"ZH-hant-tw|zh-Hant-TW|zh|TW|Hant|",
		"zh-CN|zh-CN|zh|CN|(Hans)|",
		"zh-Hant|zh-Hant|zh|(TW)|Hant|",
		"xx-YY|xx-YY|xx|YY|()|",
		"xx-abcd-yy|xx-Abcd-YY|xx|YY|Abcd|",
		"xy|xy|xy|()|()|",
		"es-419|es-419|es|419|(Latn)|",
		"ca_ES_valencia|ca-ES-VALENCIA|ca|ES|(Latn)|VALENCIA",
		"en-US-posix-foo|en-US-POSIX-FOO|en|US|(Latn)|POSIX-FOO",
		"sl-rozaj|sl-ROZAJ|sl|(SI)|(Latn)|ROZAJ",
		// a region of three letters is none
		"en-USA|en-USA|en|(US)|(Latn)|USA",
		"eng-US|eng-US|eng|US|()|",
		// what follows the name is left as it is
		"en US|en US|en|(US)|(Latn)|",
		"en_US.UTF-8|en-US.UTF-8|en|US|(Latn)|",
		"en--US|en--US|en|(US)|(Latn)|",
		"en-US-|en-US-|en|US|(Latn)|",
		"-en|-EN||EN|()|",
		"|||()|()|",
		"-Latn|-Latn||()|Latn|",
		"@ab=cd|@ab=cd||()|()|",
		"de-DE@collation=phonebook|de-DE@collation=phonebook|de|DE|(Latn)|",
		// a comma before a keyword is a semicolon, one after what cannot be read stays
		"en-US,de-DE;q=0.8|en-US;de-DE;q=0.8|en|US|(Latn)|",
		"fr-CH, fr;q=0.9, en|fr-CH; fr;q=0.9, en|fr|CH|(Latn)|",
		"en@ab=cd,ef=gh|en@ab=cd;ef=gh|en|(US)|(Latn)|",
		"en;ab,cd|en;ab;cd|en|(US)|(Latn)|",
		"en,|en;|en|(US)|(Latn)|",
		"en,,|en;,|en|(US)|(Latn)|",
		"en-,ab|en-,ab|en|(US)|(Latn)|",
		"en ,ab|en ,ab|en|(US)|(Latn)|",
		// names that cannot be read
		"en-US,a=bc|en-us;a=bc|en-us;a=bc|us|()|",
		"en@a,bc|en@a,bc|en@a,bc|()|()|",
		"a,bc|a,bc|a,bc|()|()|",
		",|;|;|()|()|",
		"i-default|i-default|i-default|()|()|",
		"i-klingon|i-klingon|i-klingon|()|()|",
		"en-1|en-1|en-1|()|()|",
		"en-US1|en-us1|en-us1|()|()|",
		"de-DE-1996|de-de-1996|de-de-1996|de|()|",
		"x-private|x-private|x-private|()|()|",
		"en-US-x-private|en-us-x-private|en-us-x-private|us|()|",
		"-|-|-|()|()|",
		"--US|--us|--us|()|()|",
		"@|@|@|()|()|",
		"de-DE@x|de-de@x|de-de@x|de|()|"
	];

	public function test_parts()
	{
		for (line in NAMES)
		{
			var name = line.split("|")[0];
			var locale = new LocaleID(name);
			var actual = [name, locale.name, locale.getLanguage()];
			Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR);
			actual.push(bracket(locale.getRegion(), locale));
			actual.push(bracket(locale.getScript(), locale));
			actual.push(locale.getVariant());
			Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR);
			Assert.equals(line, actual.join("|"));
		}
	}

	private function bracket(part:String, locale:LocaleID):String
	{
		if (locale.lastOperationStatus == LastOperationStatus.USING_FALLBACK_WARNING) return "(" + part + ")";
		Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR);
		return part;
	}

	public function test_getScript_byRegion()
	{
		var expected:Map<String, String> = [
			"mn-MN" => "Cyrl",
			"mn-CN" => "Mong",
			"az-AZ" => "Latn",
			"az-IR" => "Arab",
			"ha-NG" => "Latn",
			"ha-SD" => "Arab",
			"pa-IN" => "Guru",
			"pa-PK" => "Arab",
			"uz-UZ" => "Cyrl",
			"uz-AF" => "Arab",
			"ku-IQ" => "Arab",
			"ku-TR" => "Latn",
			"zh-SG" => "Hans",
			"zh-HK" => "Hant",
			"zh-MO" => "Hant",
			"ja-JP" => "Jpan",
			"ko-KR" => "Kore",
			"ru-RU" => "Cyrl",
			"el-GR" => "Grek",
			"hi-IN" => "Deva"
		];
		for (name in expected.keys())
		{
			Assert.equals(expected.get(name), new LocaleID(name).getScript(), name);
		}
	}

	public function test_getRegion_byScript()
	{
		var expected:Map<String, String> = [
			"zh" => "CN",
			"zh-Hans" => "CN",
			"zh-Hant" => "TW",
			"az-Arab" => "IR",
			"az-Latn" => "AZ",
			"ku" => "IQ",
			"ku-Latn" => "TR",
			"mn-Mong" => "CN",
			"pa-Arab" => "PK",
			"uz-Arab" => "AF",
			"en" => "US",
			"pt" => "BR",
			"ar" => "SA",
			"yi" => ""
		];
		for (name in expected.keys())
		{
			Assert.equals(expected.get(name), new LocaleID(name).getRegion(), name);
		}
	}

	public function test_isRightToLeft()
	{
		for (name in ["ar", "ar-EG", "he-IL", "fa", "ur-PK", "dv-MV", "syr-SY", "yi", "pa-PK", "en-Arab", "ug-CN"])
		{
			var locale = new LocaleID(name);
			Assert.isTrue(locale.isRightToLeft(), name);
			Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR);
		}
		for (name in ["en-US", "pa-IN", "ar-Latn", "ja", "ku-TR", "xx", "", "i-default", "nqo"])
		{
			Assert.isFalse(new LocaleID(name).isRightToLeft(), name);
		}
	}

	public function test_getKeysAndValues()
	{
		var expected:Map<String, String> = [
			"de-DE" => "",
			"de-DE@" => "",
			"de-DE@collation=phonebook" => "collation=phonebook",
			"de@collation=phonebook;calendar=gregorian" => "calendar=gregorian,collation=phonebook",
			"de-DE@Collation=PhoneBook" => "collation=PhoneBook",
			"de-DE@collation=phonebook;" => "collation=phonebook",
			"fr-FR@ab=cd_ef;gh" => "ab=cd-ef,gh=",
			"fr-FR@ab=1;ab=2" => "ab=1",
			"@ab=cd" => "ab=cd",
			"@ab" => "ab=",
			"fr@gh;ab=cd" => "ab=cd,gh=",
			"fr,ab=cd,ef=gh" => "ab=cd,ef=gh",
			"fr@ab=c,d;ef=gh" => "ab=c,d=,ef=gh",
			"en-US,de;q=0.8" => "de=,q=0",
			// a keyword of one letter spoils the name
			"de-DE@a=b" => "",
			"de@a=b=c" => ""
		];
		for (name in expected.keys())
		{
			var locale = new LocaleID(name);
			locale.getRegion();
			var object:Dynamic = locale.getKeysAndValues();
			var isValueMissing = name == "fr-FR@ab=cd_ef;gh" || name == "@ab";
			Assert.isTrue(locale.lastOperationStatus == (isValueMissing ? LastOperationStatus.UNEXPECTED_TOKEN : LastOperationStatus.NO_ERROR), name);
			var pairs = [for (key in Reflect.fields(object)) key + "=" + Reflect.field(object, key)];
			pairs.sort(Reflect.compare);
			Assert.equals(expected.get(name), pairs.join(","), name);
		}
		Assert.equals("de-DE@collation=PhoneBook", new LocaleID("DE_de@Collation=PhoneBook").name);
		Assert.equals("fr-FR@ab=cd-ef;gh", new LocaleID("fr-FR@ab=cd_ef;gh").name);
	}

	public function test_getKeysAndValues_oddNames()
	{
		// a name, the same as Flash writes it, and its keywords
		for (line in [
			"EN-us;Collation=B|en-US;collation=B|collation=B",
			"EN-us;A=B|en-us;a=b|",
			"en;NU|en;nu|nu=",
			"en;NU=1;CA=2;NU=5;CO=7|en;nu=1;CA=2;NU=5;CO=7|CA=2,CO=7,NU=5,nu=1",
			"EN-us@A=B;!c=D;e=F|en-us@a=b;!c=d;e=f|",
			"EN-us@!A=1|en-US@!A=1|",
			"EN-us@Collation=B;!c=D;eg=F|en-US@collation=B;!c=D;eg=F|collation=B",
			"EN-us@Collation=1;nu=2;NU=3;collation=4|en-US@collation=1;nu=2;NU=3;collation=4|NU=3,collation=1,nu=2",
			"EN-us@Collation=B;;nu=1|en-US@collation=B;;nu=1|collation=B",
			"EN-us@Collation=B;1=2;nu=1|en-US@collation=B;1=2;nu=1|1=2,collation=B,nu=1",
			"EN-us@Collation=B; nu=1|en-US@collation=B; nu=1|collation=B",
			"EN@Collation=B@nu=D|en@collation=B@nu=D|collation=B",
			"EN;nu=1@collation=2|en;nu=1@collation=2|nu=1",
			"en@NU=;CA=2;NU=3|en@nu=;CA=2;NU=3|nu=",
			"en@NU=a-b;CA=a@b;CO=3|en@nu=a-b;CA=a@b;CO=3|CA=a,CO=3,nu=a-b",
			"en@NU=1 ;CA=2|en@nu=1 ;CA=2|nu=1",
			"en@NU=1;C=2;CO=3|en@nu=1;C=2;CO=3|C=2,CO=3,nu=1",
			"en@nu=1;CA;CO=3;KN=4|en@nu=1;CA;CO=3;KN=4|CA=,CO=3,KN=4,nu=1",
			"en@nu=a;CA=1|en@nu=a;CA=1|CA=1,nu=a",
			"en@nu=ab;CA=1|en@nu=ab;ca=1|ca=1,nu=ab",
			"en@nu=1;CA=1|en@nu=1;CA=1|CA=1,nu=1",
			"en@nu=12;CA=1|en@nu=12;ca=1|ca=1,nu=12",
			"en@nu=ABC;CA=1|en@nu=ABC;ca=1|ca=1,nu=ABC",
			"en@nu=a-b;CA=1|en@nu=a-b;CA=1|CA=1,nu=a-b",
			"en@nu=abcd1;CA=1|en@nu=abcd1;ca=1|ca=1,nu=abcd1",
			"en@nu=1abcd;CA=1|en@nu=1abcd;CA=1|CA=1,nu=1abcd",
			"en@nu=a1;CA=1|en@nu=a1;CA=1|CA=1,nu=a1",
			"en@nu=ab1c;CA=1|en@nu=ab1c;ca=1|ca=1,nu=ab1c",
			"en@NU=ab;C1=ab;CA=1|en@nu=ab;C1=ab;CA=1|C1=ab,CA=1,nu=ab",
			";NU=1|;nu=1|nu=1",
			"_US;NU=1|-US;nu=1|nu=1",
			";|;|",
			"_;NU=1|-;nu=1|",
			"en@nu=abcdef;CA=1;CO=2|en@nu=abcdef;ca=1;CO=2|CO=2,ca=1,nu=abcdef",
			"en@nu=abcdef;CA=abcdef;CO=abcdef;KN=3|en@nu=abcdef;ca=abcdef;co=abcdef;kn=3|ca=abcdef,co=abcdef,kn=3,nu=abcdef",
			"en@nu=1;CA=abcdef;CO=2;KN=3|en@nu=1;CA=abcdef;CO=2;KN=3|CA=abcdef,CO=2,KN=3,nu=1",
			"en@nu=abcdef@CA=abcdef;CO=2|en@nu=abcdef@CA=abcdef;CO=2",
			"en@nu;CA=abcdef;CO=1|en@nu;CA=abcdef;CO=1"
		])
		{
			var parts = line.split("|");
			var locale = new LocaleID(parts[0]);
			Assert.equals(parts[1], locale.name);
			if (parts.length < 3) continue;
			var object:Dynamic = locale.getKeysAndValues();
			var pairs = [for (key in Reflect.fields(object)) key + "=" + Reflect.field(object, key)];
			pairs.sort(Reflect.compare);
			Assert.equals(parts[2], pairs.join(","), line);
		}
	}

	public function test_getKeysAndValues_status()
	{
		// a repeated keyword has the value it had first
		for (name in ["de@nu;ca=b;nu=a", "de@ca=a;nu;co=1;nu=2", "de@co;nu=1;co", "de@ca=b;nu"])
		{
			var locale = new LocaleID(name);
			locale.getKeysAndValues();
			Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.UNEXPECTED_TOKEN, name);
		}
		for (name in ["de@nu;ca=b", "de@co=x;ca;co=1", "de@co=x;ca;co=1@nu", "de"])
		{
			var locale = new LocaleID(name);
			locale.getKeysAndValues();
			Assert.isTrue(locale.lastOperationStatus == LastOperationStatus.NO_ERROR, name);
		}
	}

	public function test_getKeysAndValues_isNewEachTime()
	{
		var locale = new LocaleID("de@collation=phonebook");
		Reflect.setField(locale.getKeysAndValues(), "collation", "other");
		Assert.equals("phonebook", Reflect.field(locale.getKeysAndValues(), "collation"));
	}

	private static var PREFERENCES:Array<String> = [
		// wanted, had, result
		"fr-FR|en-US,fr-FR|fr-FR",
		"fr-FR|en-US,fr|fr",
		"fr|en-US,fr-FR|fr-FR",
		"fr|en-US,fr-CA,fr-FR|fr-FR,fr-CA",
		"fr-CA|en-US,fr-FR,fr|fr-FR,fr",
		"fr-CA,de-DE|en-US,de-DE,fr-FR|fr-FR,de-DE",
		"de-DE,fr-CA|en-US,fr-FR,de-DE|de-DE,fr-FR",
		"fr-CA,de-DE|en-US,fr-CA,de|fr-CA,de",
		"xx|en-US,fr-FR|",
		"xx|en-US,xx|xx",
		"zh|zh-TW,zh-CN,zh-HK|zh-CN",
		"zh-Hant|zh-CN,zh-TW,zh-HK|zh-TW,zh-HK",
		"zh-HK|zh-Hans,zh-Hant|zh-Hant",
		"zh-TW|zh|",
		"sr-Latn|sr-Cyrl-RS,sr-Latn-RS,sr|sr-Latn-RS",
		"pt-PT|pt,pt-BR|pt-BR,pt",
		"en-GB,en-US|en-US,en-GB|en-GB,en-US",
		"en-GB,en-US|en-US,en|en-US,en",
		"en-GB,en|en-US|en-US",
		"en-US,en-US|en-US,en-US|en-US,en-US",
		"en-GB,fr-CA|en-US,en-AU,fr-FR,fr-BE|en-US,en-AU,fr-FR,fr-BE",
		"en-US|en_US,en-us,EN|en_US,en-us,EN",
		"de-DE@collation=phonebook|de-DE,de-DE@collation=phonebook|de-DE@collation=phonebook,de-DE",
		"ca-ES-VALENCIA|ca-ES,ca|ca-ES,ca",
		"ca-ES|ca-ES-VALENCIA|ca-ES-VALENCIA",
		"i-default|fr-FR,en-US|",
		"no|nb-NO,nn-NO|",
		"es-MX|es-419,es-ES,es|es-419,es-ES,es"
	];

	public function test_determinePreferredLocales()
	{
		for (line in PREFERENCES)
		{
			var parts = line.split("|");
			var preferred = LocaleID.determinePreferredLocales(split(parts[0]), split(parts[1]));
			Assert.equals(parts[2], preferred.join(","), line);
			Assert.isFalse(preferred.fixed);
		}
	}

	private static var PREFERENCES_WITH_KEYWORD:Array<String> = [
		// keyword, wanted, had, result
		"collation|fr|fr,fr-FR|fr-FR,fr",
		"userinterface|fr|fr-FR,fr|fr,fr-FR",
		"userinterface|fr-BE|fr,fr-CH|fr-CH,fr",
		"collation|fr-CH|fr,fr-BE|fr-BE,fr",
		"collation|fr|fr-FR-FOO,fr|fr-FR-FOO,fr",
		"collation|fr-CA|fr-CH,fr-FR|fr-FR,fr-CH",
		"userinterface|fr-CH,fr|fr,fr-FR|fr,fr-FR",
		"collation|fr|fr-VALENCIA,fr|fr,fr-VALENCIA",
		"userinterface|fr,fr-CH|fr-FR,fr-CH|fr-FR,fr-CH",
		"userinterface|fr|fr-FR,fr-VALENCIA|fr-VALENCIA,fr-FR",
		"UserInterface|fr|fr@collation=a,fr|fr,fr@collation=a",
		"userinterface|zh-HK,en,zh-CN|zh,zh-TW|zh-TW,zh",
		"collation|fr-BE,fr|fr-CA,fr-VALENCIA|fr-VALENCIA,fr-CA",
		"userinterface|fr@collation=a|fr,fr@collation=a|fr@collation=a,fr",
		"collation|fr@collation=a|fr-FR,fr@collation=a|fr-FR,fr@collation=a",
		"x|fr-BE,fr,fr-BE|fr-BE,fr-FR@calendar=c|fr-BE,fr-FR@calendar=c",
		"collation|fr-CA@collation=a|fr-CA-FOO@collation=a,fr-CA|fr-CA,fr-CA-FOO@collation=a",
		"userinterface|fr-BE,fr-VALENCIA|fr-CH,fr,fr-FR|fr,fr-CH,fr-FR",
		"calendar|fr-FR-FOO,fr-FR@calendar=c|fr-Latn,fr-FR@calendar=c,fr-FR|fr-FR@calendar=c,fr-FR,fr-Latn",
		"collation|fr-FR-FOO,fr-CA@collation=b|fr,fr-CA@collation=b|fr,fr-CA@collation=b",
		"calendar|fr-CA@collation=a;calendar=c|fr-CA@collation=a,fr-CA@calendar=c|fr-CA@calendar=c,fr-CA@collation=a",
		"userinterface|fr-FR@userinterface=x|fr-FR-FOO@userinterface=x,fr-FR|fr-FR,fr-FR-FOO@userinterface=x"
	];

	public function test_determinePreferredLocales_keyword()
	{
		for (line in PREFERENCES_WITH_KEYWORD)
		{
			var parts = line.split("|");
			var preferred = LocaleID.determinePreferredLocales(split(parts[1]), split(parts[2]), parts[0]);
			Assert.equals(parts[3], preferred.join(","), line);
		}
	}

	public function test_determinePreferredLocales_emptyLists()
	{
		var some = split("en-US,fr-FR");
		var none = new Vector<String>();
		Assert.equals(0, LocaleID.determinePreferredLocales(none, some).length);
		Assert.equals(0, LocaleID.determinePreferredLocales(some, none).length);
		// an empty name is a name
		Assert.equals("en-US,", LocaleID.determinePreferredLocales(split("en,"), split("en-US,")).join(","));
	}

	public function test_determinePreferredLocales_null()
	{
		var some = split("en-US,fr-FR");
		assertNullRejected("want", function() LocaleID.determinePreferredLocales(null, some));
		assertNullRejected("have", function() LocaleID.determinePreferredLocales(some, null));
		assertNullRejected("want", function() LocaleID.determinePreferredLocales(null, null));

		var withNull = new Vector<String>();
		withNull.push(null);
		withNull.push("en");
		Assert.equals("en-US", LocaleID.determinePreferredLocales(withNull, some).join(","));
		Assert.equals("en", LocaleID.determinePreferredLocales(some, withNull).join(","));
	}

	public function test_determinePreferredLocales_leavesArguments()
	{
		var want = split("fr,en");
		var have = split("en-US,fr-FR,de");
		LocaleID.determinePreferredLocales(want, have);
		Assert.equals("fr,en", want.join(","));
		Assert.equals("en-US,fr-FR,de", have.join(","));
	}

	private function split(text:String):Vector<String>
	{
		var vector = new Vector<String>();
		for (item in text.split(","))
		{
			vector.push(item);
		}
		return vector;
	}
}

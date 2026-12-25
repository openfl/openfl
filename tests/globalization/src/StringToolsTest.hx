package;

import openfl.errors.TypeError;
import openfl.globalization.LastOperationStatus;
import openfl.globalization.LocaleID;
import openfl.globalization.StringTools as LocaleStringTools;
import utest.Assert;
import utest.Test;

/**
	The expected values are what AIR 32 on Windows gives.
**/
class StringToolsTest extends Test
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

	public function test_getAvailableLocaleIDNames()
	{
		var names = LocaleStringTools.getAvailableLocaleIDNames();
		for (name in ["en-US", "de-DE", "tr-TR"])
		{
			Assert.isTrue(names.indexOf(name) >= 0, name);
		}
		Assert.equals(-1, names.indexOf("xx-YY"));
		Assert.isFalse(names.fixed);
	}

	public function test_new()
	{
		var tools = new LocaleStringTools("EN_us");
		Assert.equals("en-US", tools.requestedLocaleIDName);
		Assert.equals("en-US", tools.actualLocaleIDName);
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.NO_ERROR);

		tools = new LocaleStringTools("tr-YY");
		Assert.equals("tr-TR", tools.actualLocaleIDName);
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.USING_FALLBACK_WARNING);

		tools = new LocaleStringTools("xx-YY");
		Assert.equals("xx-YY", tools.requestedLocaleIDName);
		Assert.equals(new LocaleStringTools(LocaleID.DEFAULT).actualLocaleIDName, tools.actualLocaleIDName);
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.USING_DEFAULT_WARNING);

		assertNullRejected("requestedLocaleIDName", function() new LocaleStringTools(null));
	}

	private static var PAIRS:Array<String> = [
		// upper case, lower case
		"ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz",
		"\u00C0\u00D6\u00D8\u00DE", "\u00E0\u00F6\u00F8\u00FE",
		"\u0100\u012E\u0132\u0136\u0139\u0147\u014A\u0176\u0178\u0179\u017D", "\u0101\u012F\u0133\u0137\u013A\u0148\u014B\u0177\u00FF\u017A\u017E",
		"\u0181\u01CD\u01F6\u0218\u023A", "\u0253\u01CE\u0195\u0219\u2C65",
		"\u0386\u0388\u038C\u038E\u0391\u03A1\u03A3\u03A9", "\u03AC\u03AD\u03CC\u03CD\u03B1\u03C1\u03C3\u03C9",
		"\u0400\u040F\u0410\u042F\u0460\u04C0\u04D0", "\u0450\u045F\u0430\u044F\u0461\u04CF\u04D1",
		"\u0531\u0556", "\u0561\u0586",
		"\u10A0\u10C5", "\u2D00\u2D25",
		"\u1E00\u1EA0\u1EFE", "\u1E01\u1EA1\u1EFF",
		"\u2160\u24B6\uFF21\uFF3A", "\u2170\u24D0\uFF41\uFF5A"
	];

	public function test_case()
	{
		var tools = new LocaleStringTools("en-US");
		var i = 0;
		while (i < PAIRS.length)
		{
			Assert.equals(PAIRS[i + 1], tools.toLowerCase(PAIRS[i]));
			Assert.equals(PAIRS[i], tools.toUpperCase(PAIRS[i + 1]));
			Assert.equals(PAIRS[i], tools.toUpperCase(PAIRS[i]));
			Assert.equals(PAIRS[i + 1], tools.toLowerCase(PAIRS[i + 1]));
			i += 2;
		}
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_case_oneWay()
	{
		var tools = new LocaleStringTools("en-US");
		Assert.equals("SS", tools.toUpperCase("\u00DF"));
		Assert.equals("STRASSE", tools.toUpperCase("Stra\u00DFe"));
		Assert.equals("\u00DF", tools.toLowerCase("\u1E9E"));
		Assert.equals("\u039C", tools.toUpperCase("\u00B5"));
		Assert.equals("I", tools.toUpperCase("\u0131"));
		Assert.equals("S", tools.toUpperCase("\u017F"));
		Assert.equals("\u01C4", tools.toUpperCase("\u01C5"));
		Assert.equals("\u01C6", tools.toLowerCase("\u01C5"));
		Assert.equals("\u03A3", tools.toUpperCase("\u03C2"));
		Assert.equals("\u03C9", tools.toLowerCase("\u2126"));
		Assert.equals("k", tools.toLowerCase("\u212A"));
		Assert.equals("\u00E5", tools.toLowerCase("\u212B"));
	}

	public function test_case_ofNoLetters()
	{
		var tools = new LocaleStringTools("en-US");
		for (text in ["", " 0123456789 .,;-_@[]{}`~\n", "\u3042\u4E2D\uAC00\u05D0\u0627", "\u00D7\u00F7\u00AA\u0138", "\u0301",
			"\x7F\u0080\u07FF\u0800\uFFFF\u{10000}\u{10FFFF}"
		])
		{
			Assert.equals(text, tools.toLowerCase(text));
			Assert.equals(text, tools.toUpperCase(text));
		}
		Assert.equals("a1\u4E2D z", tools.toLowerCase("A1\u4E2D Z"));
		Assert.equals("E\u0301", tools.toUpperCase("e\u0301"));
	}

	public function test_case_beyondBasicPlane()
	{
		// the first and last letters of Deseret, and an emoji
		var upper = character(0x10400) + character(0x10427);
		var lower = character(0x10428) + character(0x1044F);
		var tools = new LocaleStringTools("en-US");
		Assert.equals(lower, tools.toLowerCase(upper));
		Assert.equals(upper, tools.toUpperCase(lower));
		Assert.equals("A" + character(0x1F600), tools.toUpperCase("a" + character(0x1F600)));
	}

	#if neko
	public function test_case_ofCutCharacter()
	{
		// a string of bytes can end inside a character
		var tools = new LocaleStringTools("en-US");
		Assert.equals("A", tools.toUpperCase("a" + "\u00E9".substr(0, 1)).substr(0, 1));
		Assert.equals("A", tools.toUpperCase("a" + "\u4E2D".substr(0, 2)).substr(0, 1));
	}
	#end

	private function character(code:Int):String
	{
		#if neko
		var text = "";
		for (byte in [0xF0 | (code >> 18), 0x80 | ((code >> 12) & 0x3F), 0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F)])
		{
			text += String.fromCharCode(byte);
		}
		return text;
		#elseif hl
		return String.fromCharCode(code);
		#else
		return String.fromCharCode(0xD800 + ((code - 0x10000) >> 10)) + String.fromCharCode(0xDC00 + ((code - 0x10000) & 0x3FF));
		#end
	}

	public function test_turkish()
	{
		for (name in ["tr-TR", "tr", "az-Latn-AZ"])
		{
			var tools = new LocaleStringTools(name);
			Assert.equals("\u0131i", tools.toLowerCase("I\u0130"), name);
			Assert.equals("I\u0130", tools.toUpperCase("\u0131i"), name);
			Assert.equals("DI\u015E \u0130\u015E", tools.toUpperCase("d\u0131\u015F i\u015F"));
			Assert.equals("SS", tools.toUpperCase("\u00DF"));
		}
		for (name in ["en-US", "de-DE"])
		{
			var tools = new LocaleStringTools(name);
			Assert.equals("i", tools.toLowerCase("I"));
			Assert.equals("I", tools.toUpperCase("i"));
		}
	}

	#if !(js && html5)
	// a browser knows more of each language

	public function test_case_oneCharacterForOne()
	{
		var tools = new LocaleStringTools("en-US");
		Assert.equals("i", tools.toLowerCase("\u0130"));
		Assert.equals("\u03C3\u03BF\u03C6\u03BF\u03C3", tools.toLowerCase("\u03A3\u039F\u03A6\u039F\u03A3"));
		for (text in ["\uFB01", "\u0149", "\u01F0", "\u1E96", "\u0390"])
		{
			Assert.equals(text, tools.toUpperCase(text));
		}
		tools = new LocaleStringTools("lt-LT");
		Assert.equals("\u00EC", tools.toLowerCase("\u00CC"));
		tools = new LocaleStringTools("el-GR");
		Assert.equals("\u0386", tools.toUpperCase("\u03AC"));
	}
	#else
	public function test_case_ofBrowser()
	{
		var tools = new LocaleStringTools("en-US");
		Assert.equals("\u03C3\u03BF\u03C6\u03BF\u03C2", tools.toLowerCase("\u03A3\u039F\u03A6\u039F\u03A3"));
		Assert.equals("FI", tools.toUpperCase("\uFB01"));
		Assert.equals("\u0391", new LocaleStringTools("el-GR").toUpperCase("\u03AC"));
	}
	#end

	public function test_lastOperationStatus()
	{
		var tools = new LocaleStringTools("xx-YY");
		tools.toLowerCase("A");
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.NO_ERROR);
		tools = new LocaleStringTools("xx-YY");
		tools.toUpperCase("A");
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.NO_ERROR);
	}

	public function test_null()
	{
		var tools = new LocaleStringTools("xx-YY");
		assertNullRejected("s", function() tools.toLowerCase(null));
		assertNullRejected("s", function() tools.toUpperCase(null));
		Assert.isTrue(tools.lastOperationStatus == LastOperationStatus.USING_DEFAULT_WARNING);
	}
}
